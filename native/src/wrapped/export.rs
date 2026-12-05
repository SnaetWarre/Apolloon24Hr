//! Read an exported Excel race workbook (`Analyse > Exporteren > Excel`) back into runners/laps
//! and write a temporary SQLite database for rebuilding a single runner's Wrapped cards.
use crate::{
    db::Result,
    wrapped::statistics::{
        WrappedLapInput, WrappedRegistration, WrappedRunnerInput, brussels_offset_ms,
    },
};
use calamine::{Data, Reader, open_workbook_auto};
use rusqlite::params;
use std::{
    cmp::Ordering,
    collections::BTreeMap,
    path::Path,
};

const DAY_MS: f64 = 86_400_000.0;
const LAP_HEADERS: [&str; 5] = ["Binnen", "Nummer", "Naam", "Ronde", "Rondetijd"];
const RUNNER_SHEET: &str = "Lopers";

#[derive(Debug, Clone)]
pub struct ExportRunner {
    pub id: String,
    pub runner_number: Option<String>,
    pub name: String,
    pub registration: Option<WrappedRegistration>,
}

#[derive(Debug, Clone)]
pub struct ExportRace {
    pub runners: Vec<ExportRunner>,
    pub laps: Vec<WrappedLapInput>,
    pub registrations: BTreeMap<String, WrappedRegistration>,
    pub race_started_at: i64,
    pub race_finished_at: i64,
}

pub fn read_race_export(file: &Path) -> Result<ExportRace> {
    let mut workbook = open_workbook_auto(file)
        .map_err(|e| format!("Het Excel-bestand kon niet gelezen worden: {e}"))?;

    let lap_range = workbook.worksheet_range("Rondes").map_err(|e| {
        if e.to_string().to_lowercase().contains("cannot find")
            || !workbook.sheet_names().iter().any(|s| s == "Rondes")
        {
            "Het bestand heeft geen blad \"Rondes\". Is dit de export van Analyse › Exporteren › Excel?"
                .to_string()
        } else {
            format!("Het Excel-bestand kon niet gelezen worden: {e}")
        }
    })?;

    let lap_rows: Vec<&[Data]> = lap_range.rows().collect();
    let cols = columns(&lap_rows, "Rondes", &LAP_HEADERS)?;
    let (finished_col, number_col, name_col, lap_col, duration_col) =
        (cols[0], cols[1], cols[2], cols[3], cols[4]);

    let mut by_key: BTreeMap<String, ExportRunner> = BTreeMap::new();
    let mut laps: Vec<WrappedLapInput> = Vec::new();

    for (index, row) in lap_rows.iter().skip(1).enumerate() {
        let runner_number = runner_number_of(row.get(number_col));
        let runner_name = cell_text(row.get(name_col));
        let finished_at = moment_ms(row.get(finished_col));
        let duration_ms = duration_of(row.get(duration_col));
        let (Some(finished_at), Some(duration_ms)) = (finished_at, duration_ms) else {
            continue;
        };
        if runner_name.is_empty() {
            continue;
        }
        let runner = runner_for(&mut by_key, runner_number, &runner_name);
        let started_at = finished_at - duration_ms;
        let lap_number = whole(row.get(lap_col)).unwrap_or((index + 1) as i64);
        laps.push(WrappedLapInput {
            id: format!("{}-{index}", runner.id),
            runner_id: runner.id.clone(),
            lap_number,
            started_at,
            finished_at,
            duration_ms,
            source: "handoff".into(),
            created_at: finished_at,
        });
    }

    if laps.is_empty() {
        return Err("Het blad \"Rondes\" heeft geen rondes met een tijd.".into());
    }

    if workbook.sheet_names().iter().any(|s| s == RUNNER_SHEET)
        && let Ok(runner_range) = workbook.worksheet_range(RUNNER_SHEET)
    {
        add_registrations(&runner_range.rows().collect::<Vec<_>>(), &mut by_key);
    }

    let mut runners: Vec<ExportRunner> = by_key.into_values().collect();
    runners.sort_by(compare_runners);
    let mut registrations = BTreeMap::new();
    for runner in &runners {
        if let Some(reg) = &runner.registration {
            registrations.insert(runner.id.clone(), reg.clone());
        }
    }

    laps.sort_by_key(|lap| lap.finished_at);
    let race_started_at = laps.iter().map(|lap| lap.started_at).min().unwrap_or(0);
    let race_finished_at = laps.iter().map(|lap| lap.finished_at).max().unwrap_or(0);

    Ok(ExportRace {
        runners,
        laps,
        registrations,
        race_started_at,
        race_finished_at,
    })
}

pub fn find_export_runner<'a>(runners: &'a [ExportRunner], query: &str) -> Result<&'a ExportRunner> {
    let wanted = query.trim().to_lowercase();
    let exact: Vec<&ExportRunner> = runners
        .iter()
        .filter(|runner| {
            runner
                .runner_number
                .as_deref()
                .unwrap_or("")
                .to_lowercase()
                == wanted
                || runner.name.to_lowercase() == wanted
        })
        .collect();
    if exact.len() == 1 {
        return Ok(exact[0]);
    }
    let partial: Vec<&ExportRunner> = if !exact.is_empty() {
        exact
    } else {
        runners
            .iter()
            .filter(|runner| runner.name.to_lowercase().contains(&wanted))
            .collect()
    };
    if partial.len() == 1 {
        return Ok(partial[0]);
    }
    let format_list = |items: &[&ExportRunner]| {
        items
            .iter()
            .map(|r| match &r.runner_number {
                Some(num) => format!("{num} {}", r.name),
                None => r.name.clone(),
            })
            .collect::<Vec<_>>()
            .join(", ")
    };
    if partial.is_empty() {
        let all: Vec<&ExportRunner> = runners.iter().collect();
        return Err(format!(
            "Geen loper \"{query}\" in het bestand. Er zaten {} lopers in:\n  {}",
            runners.len(),
            format_list(&all)
        ));
    }
    Err(format!(
        "\"{query}\" past bij meer lopers: {}. Geef het nummer mee.",
        format_list(&partial)
    ))
}

pub fn write_export_database(file: &Path, race: &ExportRace) -> Result<()> {
    let mut conn = rusqlite::Connection::open(file).map_err(|e| e.to_string())?;
    conn.execute_batch(include_str!("../schema.sql"))
        .map_err(|e| e.to_string())?;
    let tx = conn.transaction().map_err(|e| e.to_string())?;
    tx.execute_batch("PRAGMA user_version = 17; INSERT INTO settings VALUES ('schema_version', '17')")
        .map_err(|e| e.to_string())?;
    {
        let mut insert_runner = tx
            .prepare(
                "INSERT INTO runners (id, name, runner_number, registration_source, registration_json, created_at, updated_at)
                 VALUES (?1, ?2, ?3, ?4, ?5, ?6, ?7)",
            )
            .map_err(|e| e.to_string())?;
        for runner in &race.runners {
            let source = if runner.registration.is_some() {
                "import"
            } else {
                "manual"
            };
            let reg_json = runner
                .registration
                .as_ref()
                .map(serde_json::to_string)
                .transpose()
                .map_err(|e| e.to_string())?;
            insert_runner
                .execute(params![
                    runner.id,
                    runner.name,
                    runner.runner_number,
                    source,
                    reg_json,
                    race.race_started_at,
                    race.race_started_at,
                ])
                .map_err(|e| e.to_string())?;
        }

        let mut insert_lap = tx
            .prepare(
                "INSERT INTO laps (id, runner_id, lap_number, started_at, finished_at, duration_ms, source, created_at)
                 VALUES (?1, ?2, ?3, ?4, ?5, ?6, ?7, ?8)",
            )
            .map_err(|e| e.to_string())?;
        for lap in &race.laps {
            insert_lap
                .execute(params![
                    lap.id,
                    lap.runner_id,
                    lap.lap_number,
                    lap.started_at,
                    lap.finished_at,
                    lap.duration_ms,
                    lap.source,
                    lap.created_at,
                ])
                .map_err(|e| e.to_string())?;
        }
    }
    tx.execute(
        "INSERT INTO race_state (id, race_started_at, race_finished_at) VALUES (1, ?1, ?2)",
        params![race.race_started_at, race.race_finished_at],
    )
    .map_err(|e| e.to_string())?;
    tx.commit().map_err(|e| e.to_string())?;
    Ok(())
}

impl ExportRace {
    pub fn runner_inputs(&self) -> Vec<WrappedRunnerInput> {
        self.runners
            .iter()
            .map(|r| WrappedRunnerInput {
                id: r.id.clone(),
                runner_number: r.runner_number.clone(),
                name: r.name.clone(),
            })
            .collect()
    }
}

fn columns(rows: &[&[Data]], sheet: &str, titles: &[&str]) -> Result<Vec<usize>> {
    let header: Vec<String> = rows
        .first()
        .map(|row| row.iter().map(|c| cell_text(Some(c)).to_lowercase()).collect())
        .unwrap_or_default();
    titles
        .iter()
        .map(|title| {
            header
                .iter()
                .position(|h| h == &title.to_lowercase())
                .ok_or_else(|| format!("Het blad \"{sheet}\" heeft geen kolom \"{title}\"."))
        })
        .collect()
}

fn add_registrations(rows: &[&[Data]], by_key: &mut BTreeMap<String, ExportRunner>) {
    let header: Vec<String> = rows
        .first()
        .map(|row| row.iter().map(|c| cell_text(Some(c)).to_lowercase()).collect())
        .unwrap_or_default();
    let col = |title: &str| header.iter().position(|h| h == &title.to_lowercase());
    let number_col = col("Nummer");
    let name_col = col("Naam");
    let submitted_at_col = col("Ingeschreven op");
    let email_col = col("E-mail");
    let phone_col = col("Telefoon");
    let study_phase_col = col("Studiefase");
    let estimated_laps_col = col("Geschatte rondes");
    let estimated_pace_col = col("Geschat tempo");
    let fastest_lap_col = col("Snelste ronde (opgegeven)");
    let max_laps_col = col("Max rondes per blok");
    let available_hours_col = col("Beschikbare uren");
    let flexibility_col = col("Flexibiliteit");
    let categories_col = col("Categorieën");
    let reuse_consent_col = col("Toestemming gegevens");
    let remarks_col = col("Opmerkingen");

    let cell = |row: &[Data], idx: Option<usize>| idx.map(|i| cell_text(row.get(i))).unwrap_or_default();

    for row in rows.iter().skip(1) {
        let runner_number = number_col.and_then(|i| runner_number_of(row.get(i)));
        let runner_name = cell(row, name_col);
        if runner_name.is_empty() {
            continue;
        }
        let key = runner_key(runner_number.as_deref(), &runner_name);
        let Some(runner) = by_key.get_mut(&key) else {
            continue;
        };
        runner.registration = Some(WrappedRegistration {
            submitted_at: cell(row, submitted_at_col),
            email: cell(row, email_col),
            phone: cell(row, phone_col),
            study_phase: cell(row, study_phase_col),
            estimated_laps: cell(row, estimated_laps_col),
            estimated_pace: cell(row, estimated_pace_col),
            max_laps_per_block: cell(row, max_laps_col),
            available_hours: split_list(&cell(row, available_hours_col)),
            reuse_consent: cell(row, reuse_consent_col),
            flexibility: cell(row, flexibility_col),
            remarks: cell(row, remarks_col),
            categories: split_list(&cell(row, categories_col)),
            fastest_lap: cell(row, fastest_lap_col),
        });
    }
}

fn runner_for<'a>(
    by_key: &'a mut BTreeMap<String, ExportRunner>,
    runner_number: Option<String>,
    name: &str,
) -> &'a ExportRunner {
    let key = runner_key(runner_number.as_deref(), name);
    by_key.entry(key.clone()).or_insert_with(|| ExportRunner {
        id: format!("export-{}", percent_encode(&key)),
        runner_number,
        name: name.trim().to_string(),
        registration: None,
    })
}

fn runner_key(runner_number: Option<&str>, name: &str) -> String {
    match runner_number {
        Some(num) if !num.is_empty() => format!("#{num}"),
        _ => format!("name:{}", name.trim().to_lowercase()),
    }
}

fn percent_encode(input: &str) -> String {
    let mut out = String::with_capacity(input.len());
    for byte in input.bytes() {
        match byte {
            b'A'..=b'Z' | b'a'..=b'z' | b'0'..=b'9' | b'-' | b'_' | b'.' | b'!' | b'~' | b'*' | b'\'' | b'(' | b')' => {
                out.push(byte as char);
            }
            _ => {
                out.push_str(&format!("%{byte:02X}"));
            }
        }
    }
    out
}

fn compare_runners(a: &ExportRunner, b: &ExportRunner) -> Ordering {
    match (&a.runner_number, &b.runner_number) {
        (Some(na), Some(nb)) => match (na.parse::<u64>(), nb.parse::<u64>()) {
            (Ok(ia), Ok(ib)) => ia.cmp(&ib),
            _ => na.to_lowercase().cmp(&nb.to_lowercase()),
        },
        (Some(_), None) => Ordering::Less,
        (None, Some(_)) => Ordering::Greater,
        (None, None) => a.name.to_lowercase().cmp(&b.name.to_lowercase()),
    }
}

fn cell_text(cell: Option<&Data>) -> String {
    let raw = match cell {
        None | Some(Data::Empty) => return String::new(),
        Some(Data::String(s)) => s.clone(),
        Some(Data::Int(i)) => i.to_string(),
        Some(Data::Float(f)) => {
            if f.fract() == 0.0 && f.is_finite() {
                format!("{}", *f as i64)
            } else {
                f.to_string()
            }
        }
        Some(Data::Bool(b)) => b.to_string(),
        Some(other) => other.to_string(),
    };
    raw.split_whitespace().collect::<Vec<_>>().join(" ")
}

fn whole(cell: Option<&Data>) -> Option<i64> {
    match cell? {
        Data::Int(i) => Some(*i),
        Data::Float(f) if f.is_finite() && f.fract() == 0.0 => Some(*f as i64),
        Data::String(s) => s.trim().parse::<i64>().ok(),
        _ => None,
    }
}

fn runner_number_of(cell: Option<&Data>) -> Option<String> {
    if let Some(n) = whole(cell) {
        return Some(n.to_string());
    }
    let text = cell_text(cell);
    (!text.is_empty()).then_some(text)
}

fn split_list(value: &str) -> Vec<String> {
    if value.is_empty() {
        return Vec::new();
    }
    value
        .split([',', ';'])
        .map(str::trim)
        .filter(|s| !s.is_empty())
        .map(String::from)
        .collect()
}

fn wall_clock_ms(wall: i64) -> i64 {
    let mut guess = wall - brussels_offset_ms(wall);
    guess = wall - brussels_offset_ms(guess);
    let refined = wall - brussels_offset_ms(guess);
    ((refined as f64) / 1000.0).round() as i64 * 1000
}

fn moment_ms(cell: Option<&Data>) -> Option<i64> {
    let serial = match cell? {
        Data::DateTime(dt) => dt.as_f64(),
        Data::Float(f) if f.is_finite() => *f,
        Data::Int(i) => *i as f64,
        _ => return None,
    };
    Some(wall_clock_ms(((serial - 25569.0) * DAY_MS).round() as i64))
}

fn duration_of(cell: Option<&Data>) -> Option<i64> {
    let fraction = match cell? {
        Data::DateTime(dt) => dt.as_f64(),
        Data::Float(f) if f.is_finite() && *f >= 0.0 => *f,
        Data::Int(i) if *i >= 0 => *i as f64,
        _ => return None,
    };
    if fraction < 0.0 {
        return None;
    }
    Some((fraction * DAY_MS).round() as i64)
}
