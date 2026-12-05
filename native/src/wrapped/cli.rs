//! CLI commands for Apolloon Wrapped: `wrapped cards`, `wrapped from-export`, `wrapped mail`.
use crate::{
    db::{Result, now},
    server, startup,
    wrapped::{
        export::{ExportRace, ExportRunner, find_export_runner, read_race_export, write_export_database},
        mail::{SmtpServer, WrappedMailInput, send_wrapped_mails},
        manifest::{
            WrappedCard, WrappedManifestEntry, mailable_cards, merge_manifest, read_manifest,
            write_manifest,
        },
        statistics::{
            WrappedInput, WrappedLapInput, WrappedRegistration, WrappedRunnerInput,
            brussels_moment, build_wrapped, format_lap_time, format_time_of_day,
            wrapped_file_names,
        },
    },
};
use chrono::Datelike;
use serde::{Deserialize, Serialize};
use std::{
    collections::{BTreeMap, HashMap, HashSet},
    env,
    fs,
    io::{self, BufRead, Write},
    path::{Path, PathBuf},
    process::{Command, Stdio},
    sync::{Arc, Mutex},
    time::Duration,
};

const MAIL_TEXT_FILE: &str = "mail.txt";
const DEFAULT_MAIL_TEXT: &str = "Onderwerp: 24u Wrapped

Hey,

Wat we op de laatste 24 urenloop gedaan hebben, is ongezien.

Als organisatie hadden we het zotte idee om 1111 toeren te lopen. Het begon eigenlijk als grap, want we wisten dat we daarvoor gemiddeld 1:17.7 per toer moesten lopen.

Maar jij en de rest van het team hebben dat gewoon volledig omver geblazen.

1115 toeren, bijna 580 kilometer.

Dat is allemaal aan jullie te danken. We zijn zo trots op iedereen.

Hieronder zie je hoeveel van die toeren van jou waren. Deel ze zeker op je socials!

Volgend jaar staan we er opnieuw, en dan willen we nog zottere records breken. Zien we jou daar terug?
";

pub fn cli(args: &[String]) -> Result<()> {
    let Some((command, rest)) = args.split_first() else {
        return Err(
            "Gebruik: wrapped cards --db=<backup.sqlite> | wrapped from-export --xlsx=<bestand.xlsx> --runner=<naam of nummer> | wrapped mail [--test | --send]"
                .into(),
        );
    };
    let options = parse_options(rest);
    match command.as_str() {
        "cards" => make_cards(&options),
        "from-export" => remake_from_export(&options),
        "mail" => run_mail(&options),
        _ => Err(
            "Gebruik: wrapped cards --db=<backup.sqlite> | wrapped from-export --xlsx=<bestand.xlsx> --runner=<naam of nummer> | wrapped mail [--test | --send]"
                .into(),
        ),
    }
}

fn parse_options(args: &[String]) -> BTreeMap<String, String> {
    let mut map = BTreeMap::new();
    for arg in args {
        let stripped = arg.strip_prefix("--").unwrap_or(arg);
        if let Some((key, value)) = stripped.split_once('=') {
            map.insert(key.to_string(), value.to_string());
        } else {
            map.insert(stripped.to_string(), "true".to_string());
        }
    }
    map
}

#[derive(Serialize)]
#[serde(rename_all = "camelCase")]
struct RenderJob {
    url: String,
    out_dir: String,
    runners: Vec<RenderRunner>,
}

#[derive(Serialize)]
#[serde(rename_all = "camelCase")]
struct RenderRunner {
    runner_id: String,
    name: String,
    file_name: String,
}

#[derive(Deserialize)]
#[serde(rename_all = "camelCase")]
struct RenderOutcome {
    made: BTreeMap<String, Vec<String>>,
    failed: Vec<String>,
}

fn make_cards(options: &BTreeMap<String, String>) -> Result<()> {
    let db_arg = options
        .get("db")
        .ok_or("Geef de backup mee: --db=<pad naar apolloon-….sqlite of app.db>")?;
    let source_db = PathBuf::from(db_arg);
    if !source_db.exists() {
        return Err(format!("Bestand niet gevonden: {}", source_db.display()));
    }

    let temp_dir = create_private_temp_dir("apolloon-wrapped")?;
    let result = make_cards_in(&source_db, &temp_dir, options);
    let _ = fs::remove_dir_all(&temp_dir);
    result
}

fn make_cards_in(
    source_db: &Path,
    temp_dir: &Path,
    options: &BTreeMap<String, String>,
) -> Result<()> {
    let copy_db = temp_dir.join("app.db");
    for suffix in ["", "-wal", "-shm"] {
        let src = PathBuf::from(format!("{}{suffix}", source_db.display()));
        if src.exists() {
            let dst = PathBuf::from(format!("{}{suffix}", copy_db.display()));
            fs::copy(&src, &dst).map_err(|e| e.to_string())?;
        }
    }

    let db = startup::open(&copy_db)?;
    let race = db.race()?;
    let db_runners = db.runners()?;
    let history = db.history()?;
    let registrations_val = db.registrations()?;

    let race_started_at = race["raceStartedAt"].as_i64();
    let race_finished_at = race["raceFinishedAt"].as_i64();
    if race_finished_at.is_none() && options.get("force").map(String::as_str) != Some("true") {
        return Err(
            "De race is in deze backup nog niet afgesloten, dus de cijfers zijn misschien niet definitief.\nNeem een backup van na het afsluiten, of voeg --force toe om toch kaarten te maken."
                .into(),
        );
    }

    let runners: Vec<WrappedRunnerInput> = db_runners
        .iter()
        .filter_map(|r| {
            Some(WrappedRunnerInput {
                id: r["id"].as_str()?.to_string(),
                runner_number: r["runnerNumber"].as_str().map(String::from),
                name: r["name"].as_str()?.to_string(),
            })
        })
        .collect();

    let laps: Vec<WrappedLapInput> = history["laps"]
        .as_array()
        .into_iter()
        .flatten()
        .filter_map(|l| {
            Some(WrappedLapInput {
                id: l["id"].as_str()?.to_string(),
                runner_id: l["runnerId"].as_str()?.to_string(),
                lap_number: l["lapNumber"].as_i64().unwrap_or(0),
                started_at: l["startedAt"].as_i64()?,
                finished_at: l["finishedAt"].as_i64()?,
                duration_ms: l["durationMs"].as_i64()?,
                source: l["source"].as_str().unwrap_or("handoff").to_string(),
                created_at: l["createdAt"].as_i64().unwrap_or(0),
            })
        })
        .collect();

    let mut registrations: BTreeMap<String, WrappedRegistration> = BTreeMap::new();
    if let Some(obj) = registrations_val.as_object() {
        for (id, value) in obj {
            if let Ok(reg) = serde_json::from_value::<WrappedRegistration>(value.clone()) {
                registrations.insert(id.clone(), reg);
            }
        }
    }

    let year = brussels_moment(race_finished_at.or(race_started_at).unwrap_or_else(now)).year();
    let out = output_folder(year, options);
    let wrapped = build_wrapped(&WrappedInput {
        runners: &runners,
        laps: &laps,
        registrations: &registrations,
        race_started_at,
    });
    let file_names = wrapped_file_names(
        &wrapped
            .iter()
            .map(|r| (r.runner_id.clone(), r.runner_number.clone(), r.name.clone()))
            .collect::<Vec<_>>(),
    );

    let only: Option<HashSet<String>> = options.get("only").map(|raw| {
        raw.split(',')
            .map(|s| s.trim().to_string())
            .filter(|s| !s.is_empty())
            .collect()
    });
    let chosen: Vec<_> = wrapped
        .into_iter()
        .filter(|runner| match &only {
            Some(set) => {
                set.contains(&runner.runner_id)
                    || runner
                        .runner_number
                        .as_ref()
                        .is_some_and(|num| set.contains(num))
            }
            None => true,
        })
        .collect();

    if chosen.is_empty() {
        return Err(if only.is_some() {
            "Geen loper met rondes gevonden voor --only."
        } else {
            "Niemand liep een ronde."
        }
        .into());
    }

    fs::create_dir_all(&out).map_err(|e| e.to_string())?;
    println!("Wrapped maken voor {} lopers in {}", chosen.len(), out.display());

    let (port, _server) = server::start_local(Arc::new(Mutex::new(db)))?;
    let job = RenderJob {
        url: format!("http://127.0.0.1:{port}"),
        out_dir: out.to_string_lossy().into_owned(),
        runners: chosen
            .iter()
            .map(|r| RenderRunner {
                runner_id: r.runner_id.clone(),
                name: r.name.clone(),
                file_name: file_names[&r.runner_id].clone(),
            })
            .collect(),
    };

    let outcome = run_playwright_renderer(&job)?;
    let made: Vec<WrappedCard> = chosen
        .iter()
        .filter_map(|runner| {
            let files = outcome.made.get(&runner.runner_id)?.clone();
            Some(WrappedCard {
                runner_id: runner.runner_id.clone(),
                runner_number: runner.runner_number.clone(),
                name: runner.name.clone(),
                email: runner.email.clone(),
                email_valid: runner.email_valid,
                refused_contact: runner.refused_contact,
                files,
            })
        })
        .collect();

    let previous = read_manifest(&out);
    let match_identity = options
        .get("match-runner-identity")
        .map(String::as_str)
        == Some("true");
    let merged = merge_manifest(previous.as_ref(), &made, now(), match_identity)?;
    write_manifest(&out, &merged)?;

    let text_file = out.join(MAIL_TEXT_FILE);
    if !text_file.exists() {
        fs::write(&text_file, DEFAULT_MAIL_TEXT).map_err(|e| e.to_string())?;
    }

    println!("\n\nWrapped gemaakt voor {} lopers in {}", made.len(), out.display());
    if !outcome.failed.is_empty() {
        println!("Mislukt ({}):\n  {}", outcome.failed.len(), outcome.failed.join("\n  "));
    }
    println!(
        "Pas de mail aan in {} en kijk wie hem krijgt met: npm run wrapped:mail -- --out=\"{}\"",
        text_file.display(),
        out.display()
    );
    Ok(())
}

fn run_playwright_renderer(job: &RenderJob) -> Result<RenderOutcome> {
    let script = env::var_os("APOLLOON_WRAPPED_RENDERER")
        .map(PathBuf::from)
        .unwrap_or_else(|| PathBuf::from("native/scripts/render-wrapped-cards.mjs"));
    let mut child = Command::new("node")
        .arg(&script)
        .stdin(Stdio::piped())
        .stdout(Stdio::piped())
        .stderr(Stdio::inherit())
        .spawn()
        .map_err(|e| format!("Kon Playwright-renderer ({}) niet starten: {e}", script.display()))?;

    if let Some(mut stdin) = child.stdin.take() {
        let payload = serde_json::to_vec(job).map_err(|e| e.to_string())?;
        stdin.write_all(&payload).map_err(|e| e.to_string())?;
    }

    let output = child.wait_with_output().map_err(|e| e.to_string())?;
    if !output.status.success() {
        return Err(format!("Playwright-renderer stopte met {}", output.status));
    }
    serde_json::from_slice(&output.stdout)
        .map_err(|e| format!("Ongeldige uitvoer van Playwright-renderer: {e}"))
}

fn remake_from_export(options: &BTreeMap<String, String>) -> Result<()> {
    let file = options
        .get("xlsx")
        .ok_or("Geef het Excel-bestand mee: --xlsx=<apolloon-race.xlsx>")?;
    let runner_query = options
        .get("runner")
        .ok_or("Geef de loper mee: --runner=<naam of nummer>, zoals op zijn kaart staat.")?;
    let xlsx = PathBuf::from(file);
    if !xlsx.exists() {
        return Err(format!("Bestand niet gevonden: {}", xlsx.display()));
    }

    let race = read_race_export(&xlsx)?;
    let runner = find_export_runner(&race.runners, runner_query)?.clone();
    print_export_race(&xlsx, &race, &runner)?;

    let temp_dir = create_private_temp_dir("apolloon-wrapped-export")?;
    let db_path = temp_dir.join("app.db");
    let result = (|| {
        write_export_database(&db_path, &race)?;
        println!();
        let mut card_opts = BTreeMap::new();
        card_opts.insert("db".into(), db_path.to_string_lossy().into_owned());
        card_opts.insert("only".into(), runner.id.clone());
        card_opts.insert("match-runner-identity".into(), "true".into());
        if let Some(out) = options.get("out") {
            card_opts.insert("out".into(), out.clone());
        }
        make_cards(&card_opts)
    })();
    let _ = fs::remove_dir_all(&temp_dir);
    result
}

fn print_export_race(xlsx: &Path, race: &ExportRace, runner: &ExportRunner) -> Result<()> {
    let name = xlsx
        .file_name()
        .and_then(|n| n.to_str())
        .unwrap_or("apolloon-race.xlsx");
    println!(
        "{name}: {} lopers, {} rondes, {} tot {}",
        race.runners.len(),
        race.laps.len(),
        format_short_brussels(race.race_started_at),
        format_short_brussels(race.race_finished_at),
    );

    let runner_inputs = race.runner_inputs();
    let wrapped = build_wrapped(&WrappedInput {
        runners: &runner_inputs,
        laps: &race.laps,
        registrations: &race.registrations,
        race_started_at: Some(race.race_started_at),
    });
    let entry = wrapped
        .iter()
        .find(|each| each.runner_id == runner.id)
        .ok_or_else(|| format!("{} heeft geen enkele ronde in het bestand.", runner.name))?;

    let prefix = entry
        .runner_number
        .as_deref()
        .map(|n| format!("{n} "))
        .unwrap_or_default();
    println!("\nGekozen: {prefix}{}", entry.name);
    println!("  {:<16}{}", "Rondes", entry.laps);
    println!(
        "  {:<16}{}",
        "Snelste ronde",
        entry
            .fastest_lap_ms
            .map(format_lap_time)
            .unwrap_or_else(|| "— (geen meetbare ronde)".into())
    );
    println!(
        "  {:<16}{}",
        "Gemiddelde",
        entry
            .average_lap_ms
            .map(format_lap_time)
            .unwrap_or_else(|| "— (geen meetbare ronde)".into())
    );
    println!("  {:<16}{} m", "Afstand", grouped_number(entry.meters));
    println!("  {:<16}{}% van alle lopers", "Meer dan", entry.laps_beaten_percent);
    println!("  {:<16}{}", "Looptype", entry.runner_type.title);
    if let Some(fastest) = &entry.fastest_lap {
        println!(
            "  {:<16}ronde {}, om {}, #{}",
            "Snelste was",
            fastest.number,
            format_time_of_day(fastest.finished_at),
            fastest.place
        );
    }
    println!(
        "\nLet op: het Excel-bestand zegt niet welke rondes gemeten zijn. Rondes onder 20 seconden en boven\n\
         10 minuten tellen niet mee voor de snelste en de gemiddelde ronde, maar een gesplitste ronde kan\n\
         op deze kaart wel als snelle ronde opduiken. Vergelijk de cijfers hierboven met de oude kaart."
    );
    Ok(())
}

fn run_mail(options: &BTreeMap<String, String>) -> Result<()> {
    let year = brussels_moment(now()).year();
    let out = output_folder(year, options);
    let manifest = read_manifest(&out).ok_or_else(|| {
        format!(
            "Geen kaarten in {}. Maak ze eerst met npm run wrapped:cards, of geef --out mee.",
            out.display()
        )
    })?;
    let (subject, text) = read_mail_text(&out.join(MAIL_TEXT_FILE))?;

    let test_only = options.get("test").map(String::as_str) == Some("true");
    let to_mail = mailable_cards(&manifest);
    let label = |entry: &WrappedManifestEntry| match &entry.card.runner_number {
        Some(n) if !n.is_empty() => format!("{n} {}", entry.card.name),
        _ => entry.card.name.clone(),
    };
    let print_list = |title: &str, items: &[&WrappedManifestEntry], detail: &dyn Fn(&WrappedManifestEntry) -> String| {
        if !items.is_empty() && !test_only {
            let lines = items.iter().map(|c| detail(c)).collect::<Vec<_>>().join("\n  ");
            println!("\n{title} ({}):\n  {lines}", items.len());
        }
    };

    let mut counts: HashMap<String, usize> = HashMap::new();
    let mailed: Vec<&WrappedManifestEntry> = manifest
        .cards
        .iter()
        .filter(|c| c.card.email_valid && !c.card.refused_contact)
        .collect();
    for card in &mailed {
        *counts.entry(card.card.email.to_lowercase()).or_insert(0) += 1;
    }

    let mut sent: Vec<&WrappedManifestEntry> = manifest
        .cards
        .iter()
        .filter(|c| c.sent_at.is_some())
        .collect();
    sent.sort_by(|a, b| {
        a.sent_at
            .cmp(&b.sent_at)
            .then_with(|| a.card.files.first().cmp(&b.card.files.first()))
    });

    println!("Map: {}\nOnderwerp: {subject}", out.display());
    if test_only {
        let first_label = manifest
            .cards
            .first()
            .map(label)
            .unwrap_or_default();
        let from = options.get("from").map(String::as_str).unwrap_or("");
        println!(
            "\nTestmail: één mail met de Wrapped van {first_label}, alleen naar {from}. De lopers krijgen niets."
        );
    } else {
        println!(
            "\n{} lopers krijgen een mail; {} kregen hem al.",
            to_mail.len(),
            sent.len()
        );
    }

    print_list("Kregen hun Wrapped al", &sent, &|c| {
        format!("{}: {} ({})", label(c), c.card.email, format_short_brussels(c.sent_at.unwrap_or(0)))
    });
    print_list("Krijgen nog een mail", &to_mail, &|c| {
        format!("{}: {}", label(c), c.card.email)
    });
    let invalid: Vec<&WrappedManifestEntry> = manifest
        .cards
        .iter()
        .filter(|c| !c.card.email_valid)
        .collect();
    print_list(
        "Geen geldig e-mailadres, stuur hun beelden zelf door",
        &invalid,
        &|c| {
            let addr = if c.card.email.is_empty() {
                "(leeg)"
            } else {
                &c.card.email
            };
            format!("{}: {addr} → {}", label(c), c.card.files.join(", "))
        },
    );
    let refused: Vec<&WrappedManifestEntry> = manifest
        .cards
        .iter()
        .filter(|c| c.card.email_valid && c.card.refused_contact)
        .collect();
    print_list(
        "Willen niet meer gecontacteerd worden, krijgen geen mail",
        &refused,
        &|c| label(c),
    );
    let shared: Vec<&WrappedManifestEntry> = mailed
        .iter()
        .copied()
        .filter(|c| counts.get(&c.card.email.to_lowercase()).copied().unwrap_or(0) > 1)
        .collect();
    print_list(
        "Delen een e-mailadres met een andere loper (elk krijgt zijn eigen Wrapped)",
        &shared,
        &|c| format!("{}: {}", label(c), c.card.email),
    );
    let failed_prev: Vec<&WrappedManifestEntry> = manifest
        .cards
        .iter()
        .filter(|c| c.error.is_some() && c.sent_at.is_none())
        .collect();
    print_list("Vorige poging mislukt", &failed_prev, &|c| {
        format!("{}: {}", label(c), c.error.as_deref().unwrap_or(""))
    });

    if !test_only && options.get("send").map(String::as_str) != Some("true") {
        println!(
            "\nNu niets verstuurd. Eerst een testmail naar jezelf: --test --from=<gmail-adres>. Daarna iedereen: --send --from=<gmail-adres>."
        );
        return Ok(());
    }

    let from = options
        .get("from")
        .filter(|f| f.contains('@'))
        .ok_or("Geef het Gmail-adres mee: --from=<adres>")?
        .clone();

    if !test_only {
        if to_mail.is_empty() {
            println!("\nIedereen met een geldig adres kreeg zijn Wrapped al.");
            return Ok(());
        }
        let minutes = (to_mail.len() * 2).div_ceil(60);
        let answer = ask(
            &format!(
                "\n{} mails versturen vanaf {from}, ongeveer {minutes} minuten? Typ ja: ",
                to_mail.len()
            ),
            false,
        )?;
        if !answer.eq_ignore_ascii_case("ja") {
            println!("Niets verstuurd.");
            return Ok(());
        }
    }

    let password = match env::var("WRAPPED_GMAIL_PASSWORD") {
        Ok(value) => value,
        Err(_) => ask(
            "App-wachtwoord van Google (je ziet niet wat je typt, druk daarna op Enter): ",
            true,
        )?,
    };

    let smtp = test_server().unwrap_or_else(SmtpServer::gmail);
    let mail_input = WrappedMailInput {
        folder: out.clone(),
        from: from.clone(),
        password,
        subject,
        text,
        test_only,
    };

    let result = send_wrapped_mails(&mail_input, &smtp, Duration::from_secs(2), |progress| {
        let width = progress.total.to_string().len();
        let line = format!(
            "{:>width$}/{}  {} → {}",
            progress.done,
            progress.total,
            label(&progress.card),
            progress.to
        );
        if let Some(error) = progress.error {
            println!("  MISLUKT {line}: {error}");
        } else {
            println!("  verstuurd {line}");
        }
    })?;

    if test_only {
        println!("\nTestmail verstuurd naar {from}. Kijk of de beelden goed aankomen.");
    } else {
        println!(
            "\n{} verstuurd, {} over. De hele lijst van wie hem kreeg: npm run wrapped:mail -- --out=\"{}\"",
            result.sent,
            result.left,
            out.display()
        );
    }
    for failure in &result.failed {
        println!("  Mislukt: {}: {}", failure.name, failure.error);
    }
    if let Some(stopped) = result.stopped {
        return Err(format!(
            "{stopped}\nOpnieuw starten verstuurt alleen naar wie nog niets kreeg."
        ));
    }
    Ok(())
}

fn read_mail_text(file: &Path) -> Result<(String, String)> {
    if !file.exists() {
        return Err(format!(
            "{} ontbreekt. Maak de kaarten opnieuw, dan komt hij terug.",
            file.display()
        ));
    }
    let raw = fs::read_to_string(file)
        .map_err(|e| e.to_string())?
        .replace("\r\n", "\n");
    let mut lines = raw.split('\n');
    let first = lines.next().unwrap_or("").trim();
    let subject = first
        .get(..10)
        .filter(|prefix| prefix.eq_ignore_ascii_case("onderwerp:"))
        .map(|_| first[10..].trim().to_string())
        .filter(|s| !s.is_empty())
        .ok_or_else(|| format!("De eerste regel van {} moet \"Onderwerp: …\" zijn.", file.display()))?;
    let body = lines.collect::<Vec<_>>().join("\n").trim().to_string();
    Ok((subject, body))
}

fn output_folder(year: i32, options: &BTreeMap<String, String>) -> PathBuf {
    if let Some(out) = options.get("out") {
        return PathBuf::from(out);
    }
    let home = env::var_os("HOME")
        .or_else(|| env::var_os("USERPROFILE"))
        .map(PathBuf::from)
        .unwrap_or_else(|| PathBuf::from("."));
    let documents = home.join("Documents");
    let base = if documents.exists() { documents } else { home };
    base.join(format!("Apolloon Wrapped {year}"))
}

fn test_server() -> Option<SmtpServer> {
    let raw = env::var("WRAPPED_SMTP").ok()?;
    let (host, port) = raw.split_once(':')?;
    let port = port.parse::<u16>().ok()?;
    Some(SmtpServer {
        host: host.to_string(),
        port,
        secure: false,
        reject_unauthorized: false,
    })
}

fn format_short_brussels(at: i64) -> String {
    brussels_moment(at).format("%d/%m/%Y %H:%M").to_string()
}

fn grouped_number(number: usize) -> String {
    let digits = number.to_string();
    if digits.len() < 4 {
        return digits;
    }
    let mut result = String::new();
    for (i, digit) in digits.chars().enumerate() {
        if i > 0 && (digits.len() - i).is_multiple_of(3) {
            result.push('.');
        }
        result.push(digit);
    }
    result
}

fn create_private_temp_dir(prefix: &str) -> Result<PathBuf> {
    let dir = env::temp_dir().join(format!("{prefix}-{}", uuid::Uuid::new_v4()));
    #[cfg(unix)]
    {
        use std::os::unix::fs::DirBuilderExt;
        fs::DirBuilder::new()
            .mode(0o700)
            .create(&dir)
            .map_err(|e| e.to_string())?;
    }
    #[cfg(not(unix))]
    {
        fs::create_dir(&dir).map_err(|e| e.to_string())?;
    }
    Ok(dir)
}

fn ask(question: &str, hidden: bool) -> Result<String> {
    print!("{question}");
    io::stdout().flush().map_err(|e| e.to_string())?;
    let mut line = String::new();

    #[cfg(any(unix, windows))]
    let guard = if hidden {
        EchoGuard::disable()
    } else {
        None
    };

    let read = io::stdin().lock().read_line(&mut line);

    #[cfg(any(unix, windows))]
    drop(guard);

    if hidden {
        println!();
    }
    match read {
        Ok(0) => Err("Gestopt. Er is niets verstuurd.".into()),
        Ok(_) => Ok(line.trim().to_string()),
        Err(_) => Err("Gestopt. Er is niets verstuurd.".into()),
    }
}

#[cfg(unix)]
struct EchoGuard {
    original: libc::termios,
}

#[cfg(unix)]
impl EchoGuard {
    fn disable() -> Option<Self> {
        unsafe {
            let mut termios: libc::termios = std::mem::zeroed();
            if libc::tcgetattr(libc::STDIN_FILENO, &mut termios) != 0 {
                return None;
            }
            let original = termios;
            termios.c_lflag &= !libc::ECHO;
            if libc::tcsetattr(libc::STDIN_FILENO, libc::TCSANOW, &termios) != 0 {
                return None;
            }
            Some(Self { original })
        }
    }
}

#[cfg(unix)]
impl Drop for EchoGuard {
    fn drop(&mut self) {
        unsafe {
            libc::tcsetattr(libc::STDIN_FILENO, libc::TCSANOW, &self.original);
        }
    }
}

#[cfg(windows)]
struct EchoGuard {
    handle: isize,
    original: u32,
}

#[cfg(windows)]
impl EchoGuard {
    fn disable() -> Option<Self> {
        const STD_INPUT_HANDLE: i32 = -10;
        const INVALID_HANDLE_VALUE: isize = -1;
        const ENABLE_ECHO_INPUT: u32 = 0x0004;
        unsafe extern "system" {
            fn GetStdHandle(n_std_handle: i32) -> isize;
            fn GetConsoleMode(h_console_handle: isize, lp_mode: *mut u32) -> i32;
            fn SetConsoleMode(h_console_handle: isize, dw_mode: u32) -> i32;
        }
        unsafe {
            let handle = GetStdHandle(STD_INPUT_HANDLE);
            if handle == 0 || handle == INVALID_HANDLE_VALUE {
                return None;
            }
            let mut original: u32 = 0;
            if GetConsoleMode(handle, &mut original) == 0 {
                return None;
            }
            if SetConsoleMode(handle, original & !ENABLE_ECHO_INPUT) == 0 {
                return None;
            }
            Some(Self { handle, original })
        }
    }
}

#[cfg(windows)]
impl Drop for EchoGuard {
    fn drop(&mut self) {
        unsafe extern "system" {
            fn SetConsoleMode(h_console_handle: isize, dw_mode: u32) -> i32;
        }
        unsafe {
            SetConsoleMode(self.handle, self.original);
        }
    }
}
