//! Apolloon Wrapped statistics: lap counts, rankings, runner types, formatting, and file names.
use chrono::{DateTime, Offset, TimeZone, Timelike};
use chrono_tz::Europe::Brussels;
use serde::{Deserialize, Serialize};
use std::collections::{BTreeMap, HashMap, HashSet};

pub const MIN_LAP_MS: i64 = 20_000;
pub const MAX_PLAUSIBLE_LAP_MS: i64 = 600_000;
pub const LAP_METERS: usize = 520;
const HOUR_MS: i64 = 3_600_000;

#[derive(Debug, Clone, PartialEq, Eq)]
pub struct WrappedRunnerType {
    pub kind: &'static str,
    pub title: &'static str,
    pub text: String,
    pub hours: Option<(u32, u32)>,
}

#[derive(Debug, Clone, PartialEq, Eq)]
pub struct FastestLap {
    pub number: usize,
    pub finished_at: i64,
    pub place: usize,
}

#[derive(Debug, Clone, PartialEq, Eq)]
pub struct WrappedRunner {
    pub runner_id: String,
    pub runner_number: Option<String>,
    pub name: String,
    pub first_name: String,
    pub last_name: String,
    pub email: String,
    pub email_valid: bool,
    pub refused_contact: bool,
    pub runner_type: WrappedRunnerType,
    pub laps: usize,
    pub meters: usize,
    pub laps_beaten_percent: usize,
    pub fastest_lap_ms: Option<i64>,
    pub average_lap_ms: Option<i64>,
    pub fastest_lap: Option<FastestLap>,
    pub laps_per_hour: [usize; 24],
}

#[derive(Debug, Clone)]
pub struct WrappedRunnerInput {
    pub id: String,
    pub runner_number: Option<String>,
    pub name: String,
}

#[derive(Debug, Clone)]
pub struct WrappedLapInput {
    pub id: String,
    pub runner_id: String,
    pub lap_number: i64,
    pub started_at: i64,
    pub finished_at: i64,
    pub duration_ms: i64,
    pub source: String,
    pub created_at: i64,
}

#[derive(Debug, Clone, Default, Serialize, Deserialize, PartialEq, Eq)]
#[serde(rename_all = "camelCase")]
pub struct WrappedRegistration {
    #[serde(default)]
    pub submitted_at: String,
    #[serde(default)]
    pub email: String,
    #[serde(default)]
    pub phone: String,
    #[serde(default)]
    pub study_phase: String,
    #[serde(default)]
    pub estimated_laps: String,
    #[serde(default)]
    pub estimated_pace: String,
    #[serde(default)]
    pub max_laps_per_block: String,
    #[serde(default)]
    pub available_hours: Vec<String>,
    #[serde(default)]
    pub reuse_consent: String,
    #[serde(default)]
    pub flexibility: String,
    #[serde(default)]
    pub remarks: String,
    #[serde(default)]
    pub categories: Vec<String>,
    #[serde(default)]
    pub fastest_lap: String,
}

pub struct WrappedInput<'a> {
    pub runners: &'a [WrappedRunnerInput],
    pub laps: &'a [WrappedLapInput],
    pub registrations: &'a BTreeMap<String, WrappedRegistration>,
    pub race_started_at: Option<i64>,
}

struct RunnerStats<'a> {
    runner: &'a WrappedRunnerInput,
    lap_list: Vec<&'a WrappedLapInput>,
    measured: Vec<i64>,
    fastest: Option<(usize, &'a WrappedLapInput)>,
    average_ms: Option<i64>,
}

pub fn brussels_moment(millis: i64) -> DateTime<chrono_tz::Tz> {
    Brussels
        .timestamp_millis_opt(millis)
        .single()
        .unwrap_or_else(|| Brussels.timestamp_millis_opt(0).unwrap())
}

pub fn brussels_offset_ms(at_ms: i64) -> i64 {
    DateTime::from_timestamp_millis(at_ms)
        .map(|d| d.with_timezone(&Brussels).offset().fix().local_minus_utc() as i64 * 1000)
        .unwrap_or(0)
}

pub fn build_wrapped(input: &WrappedInput<'_>) -> Vec<WrappedRunner> {
    let mut sorted_laps: Vec<&WrappedLapInput> = input.laps.iter().collect();
    sorted_laps.sort_by_key(|lap| lap.finished_at);

    let mut laps_by_runner: HashMap<&str, Vec<&WrappedLapInput>> = HashMap::new();
    for lap in sorted_laps {
        laps_by_runner
            .entry(lap.runner_id.as_str())
            .or_default()
            .push(lap);
    }

    let stats: Vec<RunnerStats<'_>> = input
        .runners
        .iter()
        .filter_map(|runner| {
            let lap_list = laps_by_runner.remove(runner.id.as_str())?;
            if lap_list.is_empty() {
                return None;
            }
            Some(runner_stats(runner, lap_list))
        })
        .collect();

    if stats.is_empty() {
        return Vec::new();
    }

    let lap_values: Vec<(&str, i64)> = stats
        .iter()
        .map(|entry| (entry.runner.id.as_str(), entry.lap_list.len() as i64))
        .collect();
    let lap_ranks = ranks(&lap_values);

    let timed_values: Vec<(&str, i64)> = stats
        .iter()
        .filter_map(|entry| {
            entry
                .fastest
                .map(|(_, lap)| (entry.runner.id.as_str(), -lap.duration_ms))
        })
        .collect();
    let fastest_ranks = ranks(&timed_values);
    let timed_count = timed_values.len();

    let first_hour = input
        .race_started_at
        .or_else(|| input.laps.iter().map(|lap| lap.started_at).min())
        .unwrap_or(0)
        .div_euclid(HOUR_MS)
        * HOUR_MS;

    stats
        .iter()
        .map(|entry| {
            let runner = entry.runner;
            let count = entry.lap_list.len();
            let fewer = stats
                .iter()
                .filter(|other| other.lap_list.len() < count)
                .count();
            let registration = input.registrations.get(&runner.id);
            let email = registration
                .map(|r| r.email.trim().to_string())
                .unwrap_or_default();
            let email_valid = is_valid_email(&email);
            let refused_contact = registration
                .map(|r| is_refused_contact(&r.reuse_consent))
                .unwrap_or(false);
            let (first_name, last_name) = split_name(&runner.name);

            let mut laps_per_hour = [0usize; 24];
            for lap in &entry.lap_list {
                let hour = (lap.finished_at - first_hour)
                    .div_euclid(HOUR_MS)
                    .clamp(0, 23) as usize;
                laps_per_hour[hour] += 1;
            }

            let lap_place = lap_ranks[runner.id.as_str()];
            let fastest_rank = entry
                .fastest
                .map(|_| (fastest_ranks[runner.id.as_str()], timed_count));

            WrappedRunner {
                runner_id: runner.id.clone(),
                runner_number: runner.runner_number.clone(),
                name: runner.name.clone(),
                first_name,
                last_name,
                email,
                email_valid,
                refused_contact,
                runner_type: compute_runner_type(
                    entry,
                    lap_place,
                    stats.len(),
                    fewer,
                    fastest_rank,
                ),
                laps: count,
                meters: count * LAP_METERS,
                laps_beaten_percent: (100 * fewer) / stats.len(),
                fastest_lap_ms: entry.fastest.map(|(_, lap)| lap.duration_ms),
                average_lap_ms: entry.average_ms,
                fastest_lap: entry.fastest.map(|(index, lap)| FastestLap {
                    number: index + 1,
                    finished_at: lap.finished_at,
                    place: fastest_ranks[runner.id.as_str()],
                }),
                laps_per_hour,
            }
        })
        .collect()
}

fn runner_stats<'a>(
    runner: &'a WrappedRunnerInput,
    lap_list: Vec<&'a WrappedLapInput>,
) -> RunnerStats<'a> {
    let mut measured = Vec::new();
    let mut fastest: Option<(usize, &'a WrappedLapInput)> = None;
    for (index, lap) in lap_list.iter().enumerate() {
        if lap.source != "split" && (MIN_LAP_MS..=MAX_PLAUSIBLE_LAP_MS).contains(&lap.duration_ms) {
            measured.push(lap.duration_ms);
            if fastest.is_none_or(|(_, best)| lap.duration_ms < best.duration_ms) {
                fastest = Some((index, *lap));
            }
        }
    }
    let average_ms = (!measured.is_empty()).then(|| {
        let sum: i64 = measured.iter().sum();
        let len = measured.len() as i64;
        (sum + len / 2) / len
    });
    RunnerStats {
        runner,
        lap_list,
        measured,
        fastest,
        average_ms,
    }
}

fn compute_runner_type(
    entry: &RunnerStats<'_>,
    lap_place: usize,
    total_runners: usize,
    fewer: usize,
    fastest_rank: Option<(usize, usize)>,
) -> WrappedRunnerType {
    if let Some((place, timed)) = fastest_rank
        && timed >= 5
        && place <= timed.div_ceil(10).max(1)
    {
        return WrappedRunnerType {
            kind: "sprinter",
            title: "Sprinter",
            text: "Je snelste ronde hoort bij de snelste 10% van de 24 uur".into(),
            hours: None,
        };
    }
    if total_runners >= 5 && fewer * 10 >= total_runners * 9 {
        let more = lap_place - 1;
        let text = if more == 0 {
            "Niemand liep meer rondes dan jij".into()
        } else {
            format!(
                "Maar {more} {} meer rondes dan jij",
                if more == 1 {
                    "loper liep"
                } else {
                    "lopers liepen"
                }
            )
        };
        return WrappedRunnerType {
            kind: "kilometervreter",
            title: "Kilometervreter",
            text,
            hours: None,
        };
    }
    if entry.measured.len() >= 3 {
        let spread = entry.measured.iter().max().unwrap() - entry.measured.iter().min().unwrap();
        if spread <= 4_000 {
            return WrappedRunnerType {
                kind: "metronoom",
                title: "Metronoom",
                text: format!(
                    "Je rondes lagen nooit meer dan {} seconden uit elkaar",
                    ((spread + 500) / 1000).max(1)
                ),
                hours: None,
            };
        }
    }
    let lap_count = entry.lap_list.len();
    for (kind, title, from, to) in [
        ("nachtuil", "Nachtuil", 0u32, 6u32),
        ("vroege_vogel", "Vroege vogel", 6u32, 10u32),
    ] {
        let count = entry
            .lap_list
            .iter()
            .filter(|lap| (from..to).contains(&brussels_moment(lap.finished_at).hour()))
            .count();
        if count * 2 >= lap_count {
            let window = format!("tussen {from:02}:00 en {to:02}:00");
            let text = if count == lap_count {
                if lap_count == 1 {
                    format!("Je ronde was {window}")
                } else {
                    format!("Al je {lap_count} rondes waren {window}")
                }
            } else {
                format!(
                    "{count} van je {lap_count} rondes {} {window}",
                    if count == 1 { "was" } else { "waren" }
                )
            };
            return WrappedRunnerType {
                kind,
                title,
                text,
                hours: Some((from, to)),
            };
        }
    }
    WrappedRunnerType {
        kind: "teamspeler",
        title: "Teamspeler",
        text: "Elke ronde telt, en jij liep ze voor het team".into(),
        hours: None,
    }
}

fn ranks<'a>(values: &[(&'a str, i64)]) -> HashMap<&'a str, usize> {
    values
        .iter()
        .map(|&(id, value)| {
            let place = 1 + values.iter().filter(|&&(_, other)| other > value).count();
            (id, place)
        })
        .collect()
}

pub fn is_valid_email(email: &str) -> bool {
    let mut parts = email.split('@');
    let Some(local) = parts.next() else {
        return false;
    };
    let Some(domain) = parts.next() else {
        return false;
    };
    parts.next().is_none()
        && !local.is_empty()
        && !domain.is_empty()
        && !local.chars().any(char::is_whitespace)
        && !domain.chars().any(char::is_whitespace)
}

pub fn is_refused_contact(consent: &str) -> bool {
    let trimmed = consent.trim_start();
    let Some(rest) = trimmed
        .get(..3)
        .filter(|prefix| prefix.eq_ignore_ascii_case("nee"))
        .map(|_| &trimmed[3..])
    else {
        return false;
    };
    rest.chars()
        .next()
        .is_none_or(|c| !(c.is_ascii_alphanumeric() || c == '_'))
}

pub fn split_name(name: &str) -> (String, String) {
    let mut parts = name.split_whitespace();
    let first = parts.next().unwrap_or("").to_string();
    let last = parts.collect::<Vec<_>>().join(" ");
    (first, last)
}

pub fn format_lap_time(ms: i64) -> String {
    let total_ms = ms.max(0);
    let tenths = (total_ms / 100) % 10;
    let total_seconds = total_ms / 1000;
    let hours = total_seconds / 3600;
    let minutes = (total_seconds % 3600) / 60;
    let seconds = total_seconds % 60;
    if hours > 0 {
        format!("{hours}:{minutes:02}:{seconds:02}.{tenths}")
    } else {
        format!("{minutes}:{seconds:02}.{tenths}")
    }
}

pub fn format_time_of_day(at: i64) -> String {
    let time = brussels_moment(at);
    let part = match time.hour() {
        0..=5 => "'s nachts",
        6..=11 => "'s ochtends",
        12..=17 => "'s middags",
        _ => "'s avonds",
    };
    format!("{} {part}", time.format("%H:%M"))
}

pub fn wrapped_file_names(runners: &[(String, Option<String>, String)]) -> BTreeMap<String, String> {
    let mut taken: HashSet<String> = HashSet::new();
    let mut result = BTreeMap::new();
    for (runner_id, runner_number, name) in runners {
        let base = wrapped_file_name(runner_id, runner_number.as_deref(), name);
        let mut candidate = base.clone();
        let mut copy = 2usize;
        while taken.contains(&candidate.to_lowercase()) {
            candidate = format!("{base} ({copy})");
            copy += 1;
        }
        taken.insert(candidate.to_lowercase());
        result.insert(runner_id.clone(), candidate);
    }
    result
}

fn wrapped_file_name(runner_id: &str, runner_number: Option<&str>, name: &str) -> String {
    let cleaned_name: String = name
        .chars()
        .filter(|&c| !matches!(c, '<' | '>' | ':' | '"' | '/' | '\\' | '|' | '?' | '*') && !c.is_control())
        .collect();
    let collapsed = cleaned_name
        .split_whitespace()
        .collect::<Vec<_>>()
        .join(" ");
    let trimmed = collapsed.trim_end_matches(['.', ' ']);

    let prefix = runner_number
        .map(str::trim)
        .filter(|s| !s.is_empty())
        .map(|number| {
            if number.chars().all(|c| c.is_ascii_digit()) {
                format!("{number:0>4}")
            } else {
                number
                    .chars()
                    .filter(|c| c.is_ascii_alphanumeric() || *c == '_' || *c == '-')
                    .collect()
            }
        })
        .unwrap_or_default();

    let label = if trimmed.is_empty() {
        runner_id
    } else {
        trimmed
    };
    let combined = if prefix.is_empty() {
        label.to_string()
    } else {
        format!("{prefix} - {label}")
    };
    combined.chars().take(116).collect()
}
