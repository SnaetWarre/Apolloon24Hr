use super::export::{find_export_runner, read_race_export};
use super::mail::{SmtpServer, WrappedMailInput, send_wrapped_mails};
use super::manifest::{WrappedCard, merge_manifest, read_manifest, write_manifest};
use super::statistics::{
    WrappedInput, WrappedLapInput, WrappedRegistration, WrappedRunner, WrappedRunnerInput,
    build_wrapped, format_time_of_day, split_name, wrapped_file_names,
};
use chrono::{TimeZone, Utc};
use chrono_tz::Europe::Brussels;
use rust_xlsxwriter::{ExcelDateTime, Format, Workbook};
use std::collections::{BTreeMap, HashSet};
use std::fs;
use std::io::{BufRead, BufReader, Write};
use std::net::TcpListener;
use std::path::{Path, PathBuf};
use std::sync::{
    Arc, Mutex,
    atomic::{AtomicBool, Ordering},
};
use std::thread;
use std::time::{Duration, SystemTime, UNIX_EPOCH};

const DAY_MS: f64 = 24.0 * 60.0 * 60.0 * 1000.0;
const MINUTE: i64 = 60_000;

// 20:00 Tuesday to 20:00 Wednesday in Brussels (UTC+2 in September).
fn race_start_sept() -> i64 {
    Utc.with_ymd_and_hms(2026, 9, 22, 18, 0, 0)
        .unwrap()
        .timestamp_millis()
}

// 20:00 in Brussels on the evening the 2026 race started.
fn race_start_oct() -> i64 {
    Utc.with_ymd_and_hms(2026, 10, 17, 18, 0, 0)
        .unwrap()
        .timestamp_millis()
}

fn temp_dir(prefix: &str) -> PathBuf {
    static COUNTER: std::sync::atomic::AtomicU64 = std::sync::atomic::AtomicU64::new(0);
    let n = COUNTER.fetch_add(1, Ordering::Relaxed);
    let nanos = SystemTime::now()
        .duration_since(UNIX_EPOCH)
        .unwrap()
        .as_nanos();
    let dir = std::env::temp_dir().join(format!("{prefix}-{nanos}-{n}"));
    fs::create_dir_all(&dir).unwrap();
    dir
}

fn runner(id: &str, name: &str) -> WrappedRunnerInput {
    let digits: String = id.chars().filter(|c| c.is_ascii_digit()).collect();
    WrappedRunnerInput {
        id: id.into(),
        runner_number: if digits.is_empty() {
            None
        } else {
            Some(digits)
        },
        name: name.into(),
    }
}

fn lap(
    counter: &mut i64,
    runner_id: &str,
    finished_at: i64,
    duration_ms: i64,
    source: &str,
) -> WrappedLapInput {
    *counter += 1;
    WrappedLapInput {
        id: format!("lap-{counter}"),
        runner_id: runner_id.into(),
        lap_number: *counter,
        started_at: finished_at - duration_ms,
        finished_at,
        duration_ms,
        source: source.into(),
        created_at: finished_at,
    }
}

fn build_race() -> Vec<WrappedRunner> {
    let start = race_start_sept();
    let runners = vec![
        runner("r1", "Anna Fast"),
        runner("r2", "Bert Night"),
        runner("r3", "Cas Once"),
        runner("r4", "Dirk Never"),
    ];
    let mut n = 0;
    let laps = vec![
        // Anna: three laps back to back at 20:00, one of them a double press, and the fastest real lap.
        lap(&mut n, "r1", start + 2 * MINUTE, 75_000, "handoff"),
        lap(&mut n, "r1", start + 2 * MINUTE + 1_300, 1_300, "handoff"),
        lap(&mut n, "r1", start + 4 * MINUTE, 70_000, "handoff"),
        // Bert: two night laps (01:xx Brussels), one of them a guessed split half that is "faster" than Anna's.
        lap(
            &mut n,
            "r2",
            start + (5 * 60 + 10) * MINUTE,
            90_000,
            "handoff",
        ),
        lap(
            &mut n,
            "r2",
            start + (5 * 60 + 12) * MINUTE,
            60_000,
            "split",
        ),
        // Cas: one lap in the afternoon, a forgotten handoff that took 12 minutes.
        lap(&mut n, "r3", start + 20 * 60 * MINUTE, 12 * MINUTE, "handoff"),
    ];
    let mut registrations = BTreeMap::new();
    registrations.insert(
        "r1".into(),
        WrappedRegistration {
            email: "anna@example.be".into(),
            ..Default::default()
        },
    );
    registrations.insert(
        "r2".into(),
        WrappedRegistration {
            email: "///".into(),
            ..Default::default()
        },
    );
    registrations.insert(
        "r3".into(),
        WrappedRegistration {
            email: "cas@example.be".into(),
            reuse_consent: "Nee".into(),
            ..Default::default()
        },
    );
    build_wrapped(&WrappedInput {
        runners: &runners,
        laps: &laps,
        registrations: &registrations,
        race_started_at: Some(start),
    })
}

fn by_id<'a>(runners: &'a [WrappedRunner], id: &str) -> &'a WrappedRunner {
    runners.iter().find(|r| r.runner_id == id).unwrap()
}

// =========================================================================
// Parity tests for tests/wrapped.test.ts
// =========================================================================

#[test]
fn wrapped_only_runners_with_a_lap_get_a_card_and_every_lap_counts() {
    let runners = build_race();
    let ids: Vec<&str> = runners.iter().map(|r| r.runner_id.as_str()).collect();
    assert_eq!(ids, vec!["r1", "r2", "r3"]);
    assert_eq!(by_id(&runners, "r1").laps, 3);
    assert_eq!(by_id(&runners, "r2").laps, 2);
}

#[test]
fn wrapped_lap_times_skip_double_presses_split_halves_and_forgotten_handoffs() {
    let runners = build_race();
    let anna = by_id(&runners, "r1");
    assert_eq!(anna.fastest_lap_ms, Some(70_000));
    assert_eq!(anna.average_lap_ms, Some(72_500));
    assert_eq!(by_id(&runners, "r2").fastest_lap_ms, Some(90_000));
    assert_eq!(by_id(&runners, "r3").fastest_lap_ms, None);
    assert_eq!(by_id(&runners, "r3").average_lap_ms, None);
}

#[test]
fn wrapped_names_distance_and_share_of_runners_with_fewer_laps() {
    let runners = build_race();
    let anna = by_id(&runners, "r1");
    assert_eq!((anna.first_name.as_str(), anna.last_name.as_str()), ("Anna", "Fast"));
    assert_eq!(anna.meters, 1560);
    assert_eq!(anna.laps_beaten_percent, 66);
    assert_eq!(by_id(&runners, "r2").laps_beaten_percent, 33);
    assert_eq!(by_id(&runners, "r3").laps_beaten_percent, 0);
    assert_eq!(
        split_name("  Jan  Van den Bossche "),
        ("Jan".to_string(), "Van den Bossche".to_string())
    );
    assert_eq!(split_name("Cher"), ("Cher".to_string(), "".to_string()));
}

#[test]
fn wrapped_fastest_lap_number_time_and_place() {
    let start = race_start_sept();
    let runners = build_race();
    let anna_fastest = by_id(&runners, "r1").fastest_lap.as_ref().unwrap();
    assert_eq!(anna_fastest.number, 3);
    assert_eq!(anna_fastest.finished_at, start + 4 * MINUTE);
    assert_eq!(anna_fastest.place, 1);
    assert_eq!(
        by_id(&runners, "r2").fastest_lap.as_ref().map(|f| f.place),
        Some(2)
    );
    assert!(by_id(&runners, "r3").fastest_lap.is_none());
    assert_eq!(
        format_time_of_day(start + (7 * 60 + 41) * MINUTE),
        "03:41 's nachts"
    );
    assert_eq!(
        format_time_of_day(start + 15 * 60 * MINUTE),
        "11:00 's ochtends"
    );
}

#[test]
fn wrapped_laps_per_hour_count_from_race_start() {
    let runners = build_race();
    assert_eq!(by_id(&runners, "r1").laps_per_hour.len(), 24);
    assert_eq!(by_id(&runners, "r1").laps_per_hour[0], 3);
    assert_eq!(by_id(&runners, "r2").laps_per_hour[5], 2);
    assert_eq!(by_id(&runners, "r3").laps_per_hour[20], 1);
}

#[test]
fn wrapped_mail_addresses_and_refused_contact() {
    let runners = build_race();
    assert!(by_id(&runners, "r1").email_valid);
    assert!(!by_id(&runners, "r2").email_valid);
    assert_eq!(by_id(&runners, "r2").email, "///");
    assert!(by_id(&runners, "r3").refused_contact);
    assert!(!by_id(&runners, "r1").refused_contact);
}

#[test]
fn wrapped_runner_types_night_owl_and_team_player() {
    let runners = build_race();
    let bert = by_id(&runners, "r2");
    assert_eq!(bert.runner_type.title, "Nachtuil");
    assert_eq!(
        bert.runner_type.text,
        "Al je 2 rondes waren tussen 00:00 en 06:00"
    );
    let hours = bert.runner_type.hours.unwrap();
    assert_eq!(hours, (0, 6));
    assert_eq!(by_id(&runners, "r1").runner_type.title, "Teamspeler");
    assert_eq!(by_id(&runners, "r3").runner_type.title, "Teamspeler");
}

#[test]
fn wrapped_runner_types_sprinter_kilometervreter_and_metronoom() {
    let start = race_start_sept();
    let ids = ["sprint", "many", "steady", "a", "b", "c", "d", "e", "f", "g"];
    let mut at = start;
    let mut n = 0;
    let mut laps = Vec::new();
    for id in ids {
        let durations: &[i64] = match id {
            "sprint" => &[60_000, 70_000, 80_000],
            "many" => &[80_000, 90_000, 100_000, 80_000, 90_000, 100_000],
            "steady" => &[85_000, 86_000, 87_500],
            _ => &[80_000, 90_000, 100_000],
        };
        for &ms in durations {
            at += ms;
            laps.push(lap(&mut n, id, at, ms, "handoff"));
        }
    }
    let runner_inputs: Vec<WrappedRunnerInput> = ids.iter().map(|id| runner(id, id)).collect();
    let empty_regs = BTreeMap::new();
    let runners = build_wrapped(&WrappedInput {
        runners: &runner_inputs,
        laps: &laps,
        registrations: &empty_regs,
        race_started_at: Some(start),
    });
    assert_eq!(by_id(&runners, "sprint").runner_type.title, "Sprinter");
    assert_eq!(by_id(&runners, "many").runner_type.title, "Kilometervreter");
    assert_eq!(
        by_id(&runners, "many").runner_type.text,
        "Niemand liep meer rondes dan jij"
    );
    assert_eq!(by_id(&runners, "steady").runner_type.title, "Metronoom");
    assert_eq!(
        by_id(&runners, "steady").runner_type.text,
        "Je rondes lagen nooit meer dan 3 seconden uit elkaar"
    );
    assert_eq!(by_id(&runners, "a").runner_type.title, "Teamspeler");
}

#[test]
fn wrapped_runner_types_tie_at_edge_of_top_10_percent_is_no_kilometervreter() {
    let start = race_start_sept();
    let ids = [
        "a", "b", "c", "d", "e", "f", "g", "h", "i", "j", "k", "l", "m", "n", "o", "p", "q",
        "first", "second", "third",
    ];
    let mut at = start;
    let mut n = 0;
    let mut laps = Vec::new();
    for (idx, id) in ids.iter().enumerate() {
        let count = match *id {
            "first" => 8,
            "second" | "third" => 6,
            _ => 1,
        };
        for _ in 0..count {
            at += 90_000;
            laps.push(lap(&mut n, id, at, 70_000 + (idx as i64) * 1_000, "handoff"));
        }
    }
    let runner_inputs: Vec<WrappedRunnerInput> = ids.iter().map(|id| runner(id, id)).collect();
    let empty_regs = BTreeMap::new();
    let runners = build_wrapped(&WrappedInput {
        runners: &runner_inputs,
        laps: &laps,
        registrations: &empty_regs,
        race_started_at: Some(start),
    });
    assert_eq!(by_id(&runners, "first").runner_type.title, "Kilometervreter");
    assert_ne!(by_id(&runners, "second").runner_type.title, "Kilometervreter");
    assert_ne!(by_id(&runners, "third").runner_type.title, "Kilometervreter");
}

#[test]
fn wrapped_file_names_sort_by_number_safe_on_windows_and_never_collide() {
    let names = wrapped_file_names(&[
        ("a".into(), Some("12".into()), "Jan Peeters".into()),
        ("b".into(), None, "Jo: \"de snelle\"?".into()),
        ("c".into(), None, "Jo de snelle".into()),
    ]);
    assert_eq!(names.get("a").map(String::as_str), Some("0012 - Jan Peeters"));
    assert_eq!(names.get("b").map(String::as_str), Some("Jo de snelle"));
    assert_eq!(names.get("c").map(String::as_str), Some("Jo de snelle (2)"));
}

// =========================================================================
// Parity tests for tests/wrapped-from-export.test.ts
// =========================================================================

#[derive(Clone)]
struct SourceLap {
    number: Option<u32>,
    name: &'static str,
    lap: u32,
    finished_at: i64,
    duration_ms: i64,
}

fn source_laps() -> Vec<SourceLap> {
    let start = race_start_oct();
    vec![
        SourceLap { number: Some(12), name: "Jan Peeters", lap: 1, finished_at: start + 1 * MINUTE, duration_ms: 100_000 },
        SourceLap { number: Some(12), name: "Jan Peeters", lap: 2, finished_at: start + 3 * MINUTE, duration_ms: 93_507 },
        SourceLap { number: Some(12), name: "Jan Peeters", lap: 3, finished_at: start + 4 * MINUTE, duration_ms: 15_000 },
        SourceLap { number: Some(12), name: "Jan Peeters", lap: 4, finished_at: start + 16 * MINUTE, duration_ms: 660_000 },
        SourceLap { number: Some(12), name: "Jan Peeters", lap: 5, finished_at: start + 18 * MINUTE, duration_ms: 101_000 },
        SourceLap { number: Some(12), name: "Jan Peeters", lap: 6, finished_at: start + 20 * MINUTE, duration_ms: 99_999 },
        SourceLap { number: Some(7), name: "Lotte Peeters", lap: 1, finished_at: start + 21 * MINUTE, duration_ms: 110_000 },
        SourceLap { number: Some(7), name: "Lotte Peeters", lap: 2, finished_at: start + 23 * MINUTE, duration_ms: 112_000 },
        SourceLap { number: Some(7), name: "Lotte Peeters", lap: 3, finished_at: start + 25 * MINUTE, duration_ms: 111_000 },
        SourceLap { number: Some(7), name: "Lotte Peeters", lap: 4, finished_at: start + 27 * MINUTE, duration_ms: 109_000 },
    ]
}

fn write_and_read_workbook(
    laps: &[SourceLap],
    lopers: &[(Option<u32>, &str, &str, &str, &str)],
) -> super::export::ExportRace {
    let folder = temp_dir("wrapped-export");
    let file = folder.join("apolloon-race.xlsx");
    let mut wb = Workbook::new();
    let bold = Format::new().set_bold();
    let dt_fmt = Format::new().set_num_format("dd/mm/yyyy hh:mm:ss");
    let dur_fmt = Format::new().set_num_format("[m]:ss.000");

    let ws = wb.add_worksheet();
    ws.set_name("Rondes").unwrap();
    for (col, title) in ["Binnen", "Nummer", "Naam", "Ronde", "Rondetijd"]
        .iter()
        .enumerate()
    {
        ws.write_string_with_format(0, col as u16, *title, &bold)
            .unwrap();
    }
    for (row_idx, lap) in laps.iter().enumerate() {
        let r = (row_idx + 1) as u32;
        let local = Utc
            .timestamp_millis_opt(lap.finished_at)
            .single()
            .unwrap()
            .with_timezone(&Brussels)
            .naive_local();
        let edt = ExcelDateTime::from_ymd(
            local.format("%Y").to_string().parse().unwrap(),
            local.format("%m").to_string().parse().unwrap(),
            local.format("%d").to_string().parse().unwrap(),
        )
        .unwrap()
        .and_hms_milli(
            local.format("%H").to_string().parse().unwrap(),
            local.format("%M").to_string().parse().unwrap(),
            local.format("%S").to_string().parse().unwrap(),
            local.and_utc().timestamp_subsec_millis() as u16,
        )
        .unwrap();
        ws.write_datetime_with_format(r, 0, &edt, &dt_fmt).unwrap();
        if let Some(num) = lap.number {
            ws.write_number(r, 1, num as f64).unwrap();
        }
        ws.write_string(r, 2, lap.name).unwrap();
        ws.write_number(r, 3, lap.lap as f64).unwrap();
        ws.write_number_with_format(r, 4, (lap.duration_ms as f64) / DAY_MS, &dur_fmt)
            .unwrap();
    }

    if !lopers.is_empty() {
        let lws = wb.add_worksheet();
        lws.set_name("Lopers").unwrap();
        for (col, title) in [
            "Nummer",
            "Naam",
            "E-mail",
            "Toestemming gegevens",
            "Ingeschreven op",
        ]
        .iter()
        .enumerate()
        {
            lws.write_string_with_format(0, col as u16, *title, &bold)
                .unwrap();
        }
        for (row_idx, l) in lopers.iter().enumerate() {
            let r = (row_idx + 1) as u32;
            if let Some(num) = l.0 {
                lws.write_number(r, 0, num as f64).unwrap();
            }
            lws.write_string(r, 1, l.1).unwrap();
            lws.write_string(r, 2, l.2).unwrap();
            lws.write_string(r, 3, l.3).unwrap();
            lws.write_string(r, 4, l.4).unwrap();
        }
    }

    wb.save(&file).unwrap();
    let result = read_race_export(&file);
    let _ = fs::remove_dir_all(&folder);
    result.unwrap()
}

#[test]
fn wrapped_export_numbers_survive_roundtrip() {
    let source = source_laps();
    let race = write_and_read_workbook(
        &source,
        &[
            (Some(12), "Jan Peeters", "jan@example.com", "Ja", "01/09/2026"),
            (
                Some(7),
                "Lotte Peeters",
                "lotte@example.com",
                "Nee, liever niet",
                "02/09/2026",
            ),
        ],
    );

    let runner_id = |num: &str| {
        race.runners
            .iter()
            .find(|r| r.runner_number.as_deref() == Some(num))
            .unwrap()
            .id
            .clone()
    };
    let original_laps: Vec<WrappedLapInput> = source
        .iter()
        .enumerate()
        .map(|(i, lap)| WrappedLapInput {
            id: format!("original-{i}"),
            runner_id: runner_id(&lap.number.unwrap().to_string()),
            lap_number: lap.lap as i64,
            started_at: lap.finished_at - lap.duration_ms,
            finished_at: lap.finished_at,
            duration_ms: lap.duration_ms,
            source: "handoff".into(),
            created_at: lap.finished_at,
        })
        .collect();
    let runner_inputs: Vec<WrappedRunnerInput> = race
        .runners
        .iter()
        .map(|r| WrappedRunnerInput {
            id: r.id.clone(),
            runner_number: r.runner_number.clone(),
            name: r.name.clone(),
        })
        .collect();

    let expected = build_wrapped(&WrappedInput {
        runners: &runner_inputs,
        laps: &original_laps,
        registrations: &race.registrations,
        race_started_at: Some(race.race_started_at),
    });
    let actual = build_wrapped(&WrappedInput {
        runners: &runner_inputs,
        laps: &race.laps,
        registrations: &race.registrations,
        race_started_at: Some(race.race_started_at),
    });
    assert_eq!(actual, expected);

    let jan = actual
        .iter()
        .find(|r| r.runner_number.as_deref() == Some("12"))
        .unwrap();
    assert_eq!(jan.laps, 6);
    assert_eq!(jan.fastest_lap_ms, Some(93_507));
    assert_eq!(
        jan.average_lap_ms,
        Some(((100_000 + 93_507 + 101_000 + 99_999) as f64 / 4.0).round() as i64)
    );
    assert_eq!(jan.meters, 6 * 520);
    assert_eq!(jan.email, "jan@example.com");
    assert!(!jan.refused_contact);
    assert_eq!(jan.fastest_lap.as_ref().map(|f| f.number), Some(2));

    let lotte = actual
        .iter()
        .find(|r| r.runner_number.as_deref() == Some("7"))
        .unwrap();
    assert!(lotte.refused_contact);
}

#[test]
fn wrapped_export_brussels_winter_time_roundtrips() {
    let winter = Utc
        .with_ymd_and_hms(2026, 12, 1, 6, 30, 0)
        .unwrap()
        .timestamp_millis();
    let race = write_and_read_workbook(
        &[SourceLap {
            number: Some(3),
            name: "Noor",
            lap: 1,
            finished_at: winter,
            duration_ms: 95_000,
        }],
        &[],
    );
    assert_eq!(race.laps[0].finished_at, winter);
    assert_eq!(race.laps[0].started_at, winter - 95_000);
    assert_eq!(race.race_started_at, winter - 95_000);
    assert_eq!(race.race_finished_at, winter);
}

#[test]
fn wrapped_export_find_runner_by_number_or_name() {
    let race = write_and_read_workbook(&source_laps(), &[]);
    assert_eq!(find_export_runner(&race.runners, "12").unwrap().name, "Jan Peeters");
    assert_eq!(
        find_export_runner(&race.runners, "jan peeters")
            .unwrap()
            .runner_number
            .as_deref(),
        Some("12")
    );
    assert_eq!(
        find_export_runner(&race.runners, "lotte")
            .unwrap()
            .runner_number
            .as_deref(),
        Some("7")
    );
    let err_missing = find_export_runner(&race.runners, "Jurian").unwrap_err();
    assert!(err_missing.contains("Geen loper \"Jurian\""));
    let err_ambig = find_export_runner(&race.runners, "peeters").unwrap_err();
    assert!(err_ambig.contains("meer lopers"));
}

#[test]
fn wrapped_export_unnumbered_runners_keep_separate_laps_and_registrations() {
    let src = source_laps();
    let race = write_and_read_workbook(
        &[
            SourceLap { number: None, name: "Alice", ..src[0].clone() },
            SourceLap { number: None, name: "Bob", ..src[1].clone() },
        ],
        &[
            (None, "Alice", "alice@example.be", "Ja", ""),
            (None, "Bob", "bob@example.be", "Nee", ""),
        ],
    );
    assert_eq!(race.runners.len(), 2);
    for r in &race.runners {
        assert!(r.runner_number.is_none());
        assert_eq!(race.laps.iter().filter(|l| l.runner_id == r.id).count(), 1);
        let reg = r.registration.as_ref().unwrap();
        assert_eq!(reg.email, format!("{}@example.be", r.name.to_lowercase()));
        assert_eq!(reg.reuse_consent, if r.name == "Bob" { "Nee" } else { "Ja" });
    }
}

#[test]
fn wrapped_export_punctuation_in_unnumbered_names_does_not_collide() {
    let src = source_laps();
    let race = write_and_read_workbook(
        &[
            SourceLap { number: None, name: "Anne-Marie", ..src[0].clone() },
            SourceLap { number: None, name: "Anne Marie", ..src[1].clone() },
        ],
        &[],
    );
    let runner_ids: HashSet<&str> = race.runners.iter().map(|r| r.id.as_str()).collect();
    let lap_runner_ids: HashSet<&str> = race.laps.iter().map(|l| l.runner_id.as_str()).collect();
    assert_eq!(runner_ids.len(), 2);
    assert_eq!(lap_runner_ids.len(), 2);
}

// =========================================================================
// Parity tests for tests/wrapped-mail.test.ts
// =========================================================================

#[derive(Clone, Debug)]
struct ReceivedMail {
    to: Vec<String>,
    raw: String,
}

struct FakeGmail {
    received: Arc<Mutex<Vec<ReceivedMail>>>,
    smtp: SmtpServer,
    stop: Arc<AtomicBool>,
    handle: Option<thread::JoinHandle<()>>,
}

impl FakeGmail {
    fn start(quota: usize) -> Self {
        let listener = TcpListener::bind("127.0.0.1:0").unwrap();
        let port = listener.local_addr().unwrap().port();
        listener.set_nonblocking(true).unwrap();
        let received: Arc<Mutex<Vec<ReceivedMail>>> = Arc::new(Mutex::new(Vec::new()));
        let stop = Arc::new(AtomicBool::new(false));
        let recv_clone = Arc::clone(&received);
        let stop_clone = Arc::clone(&stop);

        let handle = thread::spawn(move || {
            while !stop_clone.load(Ordering::Relaxed) {
                match listener.accept() {
                    Ok((mut stream, _)) => {
                        stream.set_nonblocking(false).ok();
                        handle_smtp_connection(&mut stream, &recv_clone, quota);
                    }
                    Err(e) if e.kind() == std::io::ErrorKind::WouldBlock => {
                        thread::sleep(std::time::Duration::from_millis(5));
                    }
                    Err(_) => break,
                }
            }
        });

        Self {
            received,
            smtp: SmtpServer {
                host: "127.0.0.1".into(),
                port,
                secure: false,
                reject_unauthorized: false,
            },
            stop,
            handle: Some(handle),
        }
    }

    fn received(&self) -> Vec<ReceivedMail> {
        self.received.lock().unwrap().clone()
    }
}

impl Drop for FakeGmail {
    fn drop(&mut self) {
        self.stop.store(true, Ordering::Relaxed);
        let _ = std::net::TcpStream::connect(("127.0.0.1", self.smtp.port));
        if let Some(h) = self.handle.take() {
            let _ = h.join();
        }
    }
}

fn decode_base64(input: &str) -> Vec<u8> {
    let mut out = Vec::new();
    let mut buf: u32 = 0;
    let mut bits: u8 = 0;
    for b in input.bytes() {
        let val = match b {
            b'A'..=b'Z' => b - b'A',
            b'a'..=b'z' => b - b'a' + 26,
            b'0'..=b'9' => b - b'0' + 52,
            b'+' => 62,
            b'/' => 63,
            b'=' | b'\r' | b'\n' | b' ' => continue,
            _ => continue,
        };
        buf = (buf << 6) | (val as u32);
        bits += 6;
        if bits >= 8 {
            bits -= 8;
            out.push(((buf >> bits) & 0xff) as u8);
        }
    }
    out
}

fn handle_smtp_connection(
    stream: &mut std::net::TcpStream,
    received: &Arc<Mutex<Vec<ReceivedMail>>>,
    quota: usize,
) {
    let reader_stream = stream.try_clone().unwrap();
    let mut reader = BufReader::new(reader_stream);
    let _ = stream.write_all(b"220 fake-gmail ESMTP\r\n");

    let mut authed = false;
    let mut rcpt_to: Vec<String> = Vec::new();
    let mut line = String::new();

    loop {
        line.clear();
        if reader.read_line(&mut line).unwrap_or(0) == 0 {
            break;
        }
        let trimmed = line.trim_end_matches(&['\r', '\n'][..]);
        let upper = trimmed.to_uppercase();

        if upper.starts_with("EHLO") || upper.starts_with("HELO") {
            let _ = stream.write_all(b"250-fake-gmail\r\n250 AUTH PLAIN LOGIN\r\n");
        } else if upper.starts_with("AUTH PLAIN") {
            let b64 = trimmed.strip_prefix("AUTH PLAIN").or_else(|| trimmed.strip_prefix("auth plain")).unwrap_or("").trim().to_string();
            let payload = if b64.is_empty() {
                let _ = stream.write_all(b"334 \r\n");
                let mut next = String::new();
                let _ = reader.read_line(&mut next);
                next.trim().to_string()
            } else {
                b64
            };
            let decoded = decode_base64(&payload);
            let parts: Vec<&[u8]> = decoded.split(|&b| b == 0).collect();
            let password = parts.last().copied().unwrap_or(b"");
            if password == b"app-wachtwoord" {
                authed = true;
                let _ = stream.write_all(b"235 2.7.0 Authentication successful\r\n");
            } else {
                let _ = stream.write_all(b"535 5.7.8 Invalid login\r\n");
            }
        } else if upper.starts_with("MAIL FROM:") {
            if !authed {
                let _ = stream.write_all(b"530 Authentication required\r\n");
                continue;
            }
            rcpt_to.clear();
            let _ = stream.write_all(b"250 OK\r\n");
        } else if upper.starts_with("RCPT TO:") {
            let addr = trimmed[8..]
                .trim()
                .trim_start_matches('<')
                .trim_end_matches('>')
                .to_string();
            // Gmail's answers for a full inbox and for an address that does not exist.
            if addr.starts_with("vol@") {
                let _ = stream.write_all(b"552-5.2.2 The email account that you tried to reach is over quota.\r\n552 5.2.2 https://support.google.com/mail/?p=OverQuotaPerm a640c23a62f3a-ab7d0c9b4d1si - gsmtp\r\n");
                continue;
            }
            if addr.starts_with("weg@") {
                let _ = stream.write_all(b"550-5.1.1 The email account that you tried to reach does not exist.\r\n550 5.1.1 https://support.google.com/mail/?p=NoSuchUser 5b1f17b1804b1-43cfe4535sm1 - gsmtp\r\n");
                continue;
            }
            rcpt_to.push(addr);
            let _ = stream.write_all(b"250 OK\r\n");
        } else if upper == "DATA" {
            let _ = stream.write_all(b"354 End data with <CR><LF>.<CR><LF>\r\n");
            let mut raw = String::new();
            loop {
                let mut data_line = String::new();
                if reader.read_line(&mut data_line).unwrap_or(0) == 0 {
                    break;
                }
                if data_line == ".\r\n" || data_line == ".\n" {
                    break;
                }
                raw.push_str(&data_line);
            }
            let mut guard = received.lock().unwrap();
            if guard.len() >= quota {
                let _ = stream.write_all(b"550 Daily user sending quota exceeded\r\n");
            } else {
                guard.push(ReceivedMail {
                    to: rcpt_to.clone(),
                    raw,
                });
                let _ = stream.write_all(b"250 OK\r\n");
            }
        } else if upper == "RSET" {
            rcpt_to.clear();
            let _ = stream.write_all(b"250 OK\r\n");
        } else if upper == "NOOP" {
            let _ = stream.write_all(b"250 OK\r\n");
        } else if upper == "QUIT" {
            let _ = stream.write_all(b"221 Bye\r\n");
            break;
        } else {
            let _ = stream.write_all(b"250 OK\r\n");
        }
    }
}

fn card(id: &str, email: &str, refused_contact: bool) -> WrappedCard {
    WrappedCard {
        runner_id: id.into(),
        runner_number: Some(id.into()),
        name: format!("Loper {id}"),
        email: email.into(),
        email_valid: email.contains('@'),
        refused_contact,
        files: vec![format!("{id} 1.png"), format!("{id} 2.png")],
    }
}

fn folder_with_cards(cards: Vec<WrappedCard>) -> PathBuf {
    let folder = temp_dir("apolloon-wrapped");
    for c in &cards {
        for f in &c.files {
            fs::write(folder.join(f), format!("png of {f}")).unwrap();
        }
    }
    let manifest = merge_manifest(None, &cards, 1, false).unwrap();
    write_manifest(&folder, &manifest).unwrap();
    folder
}

fn mail_input(folder: &Path, password: &str, test_only: bool) -> WrappedMailInput {
    WrappedMailInput {
        folder: folder.to_path_buf(),
        from: "apolloon@example.be".into(),
        password: password.into(),
        subject: "Jouw 24 Urenloop".into(),
        text: "Dank je om mee te lopen!\n\nDeel je kaart op Instagram.".into(),
        test_only,
    }
}

#[test]
fn wrapped_mail_each_runner_gets_pages_inline_and_skips_invalid_or_refused() {
    let mail = FakeGmail::start(usize::MAX);
    let folder = folder_with_cards(vec![
        card("1", "een@example.be", false),
        card("2", "///", false),
        card("3", "drie@example.be", true),
        card("4", "vier@example.be", false),
    ]);
    let result = send_wrapped_mails(
        &mail_input(&folder, "app-wachtwoord", false),
        &mail.smtp,
        Duration::ZERO,
        |_| {},
    )
    .unwrap();
    assert_eq!(result.sent, 2);
    assert_eq!(result.left, 0);
    assert!(result.failed.is_empty());
    assert!(result.stopped.is_none());

    let received = mail.received();
    let recipients: Vec<Vec<String>> = received.iter().map(|m| m.to.clone()).collect();
    assert_eq!(
        recipients,
        vec![vec!["een@example.be"], vec!["vier@example.be"]]
    );

    let raw = received[0].raw.replace("=\r\n", "");
    assert!(raw.contains("Content-ID: <wrapped-1>") || raw.contains("content-id: <wrapped-1>"));
    assert!(raw.contains("Content-ID: <wrapped-2>") || raw.contains("content-id: <wrapped-2>"));
    assert!(
        raw.contains("Content-ID: <apolloon-logo>") || raw.contains("content-id: <apolloon-logo>")
    );
    assert!(raw.contains("Open Instagram"));
    assert!(raw.contains("cid:wrapped-2"));
    assert!(raw.contains("filename=\"1 1.png\""));
    assert!(raw.contains("filename=\"1 2.png\""));

    let manifest = read_manifest(&folder).unwrap();
    let mailed: Vec<bool> = manifest.cards.iter().map(|c| c.sent_at.is_some()).collect();
    assert_eq!(mailed, vec![true, false, false, true]);
    let _ = fs::remove_dir_all(&folder);
}

#[test]
fn wrapped_mail_resumes_after_quota_stop() {
    let limited = FakeGmail::start(1);
    let folder = folder_with_cards(vec![
        card("1", "een@example.be", false),
        card("2", "twee@example.be", false),
        card("3", "drie@example.be", false),
    ]);
    let first = send_wrapped_mails(
        &mail_input(&folder, "app-wachtwoord", false),
        &limited.smtp,
        Duration::ZERO,
        |_| {},
    )
    .unwrap();
    assert_eq!(first.sent, 1);
    assert_eq!(first.left, 2);
    assert!(
        first
            .stopped
            .as_deref()
            .unwrap_or("")
            .contains("Gmail laat vandaag geen mails meer door")
    );
    drop(limited);

    let next = FakeGmail::start(usize::MAX);
    let second = send_wrapped_mails(
        &mail_input(&folder, "app-wachtwoord", false),
        &next.smtp,
        Duration::ZERO,
        |_| {},
    )
    .unwrap();
    assert_eq!(second.sent, 2);
    assert_eq!(second.left, 0);
    assert!(second.failed.is_empty());
    assert!(second.stopped.is_none());
    let next_to: Vec<String> = next.received().into_iter().map(|m| m.to[0].clone()).collect();
    assert_eq!(next_to, vec!["twee@example.be", "drie@example.be"]);

    // Making one card again keeps who was mailed, and the other cards.
    let prev = read_manifest(&folder);
    let remade = merge_manifest(prev.as_ref(), &[card("1", "een@example.be", false)], 2, false).unwrap();
    assert_eq!(remade.cards.len(), 3);
    assert!(remade.cards.iter().all(|c| c.sent_at.is_some()));
    let _ = fs::remove_dir_all(&folder);
}

#[test]
fn wrapped_mail_wrong_password_stops_immediately() {
    let mail = FakeGmail::start(usize::MAX);
    let folder = folder_with_cards(vec![
        card("1", "een@example.be", false),
        card("2", "twee@example.be", false),
    ]);
    let result = send_wrapped_mails(
        &mail_input(&folder, "gewoon-wachtwoord", false),
        &mail.smtp,
        Duration::ZERO,
        |_| {},
    )
    .unwrap();
    assert_eq!(result.sent, 0);
    assert_eq!(result.left, 2);
    assert!(
        result
            .stopped
            .as_deref()
            .unwrap_or("")
            .contains("app-wachtwoord")
    );
    assert!(mail.received().is_empty());
    let _ = fs::remove_dir_all(&folder);
}

#[test]
fn wrapped_mail_test_only_goes_to_sender_and_marks_nobody() {
    let mail = FakeGmail::start(usize::MAX);
    let folder = folder_with_cards(vec![card("1", "een@example.be", false)]);
    let result = send_wrapped_mails(
        &mail_input(&folder, "app-wachtwoord", true),
        &mail.smtp,
        Duration::ZERO,
        |_| {},
    )
    .unwrap();
    assert_eq!(result.sent, 1);
    assert_eq!(mail.received()[0].to, vec!["apolloon@example.be"]);
    assert!(read_manifest(&folder).unwrap().cards[0].sent_at.is_none());
    let _ = fs::remove_dir_all(&folder);
}

#[test]
fn wrapped_manifest_excel_remake_preserves_original_id_and_mailing_history() {
    let mut original = card("original", "een@example.be", false);
    original.runner_number = Some("12".into());
    let mut previous = merge_manifest(None, &[original.clone()], 1, false).unwrap();
    previous.cards[0].sent_at = Some(123);
    let mut remade_card = original;
    remade_card.runner_id = "export-12".into();
    let remade = merge_manifest(Some(&previous), &[remade_card], 2, true).unwrap();
    assert_eq!(remade.cards.len(), 1);
    assert_eq!(remade.cards[0].card.runner_id, "original");
    assert_eq!(remade.cards[0].sent_at, Some(123));
}

#[test]
fn wrapped_mail_malformed_address_does_not_abort_batch() {
    let mail = FakeGmail::start(usize::MAX);
    let folder = folder_with_cards(vec![
        card("1", "bad..addr@example.be", false),
        card("2", "goed@example.be", false),
    ]);
    let result = send_wrapped_mails(
        &mail_input(&folder, "app-wachtwoord", false),
        &mail.smtp,
        Duration::ZERO,
        |_| {},
    )
    .unwrap();
    assert_eq!(result.sent, 1);
    assert_eq!(result.failed.len(), 1);
    assert!(result.stopped.is_none());
    let received = mail.received();
    assert_eq!(received.len(), 1);
    assert_eq!(received[0].to, vec!["goed@example.be"]);
    let manifest = read_manifest(&folder).unwrap();
    assert!(manifest.cards[0].error.is_some());
    assert!(manifest.cards[1].sent_at.is_some());
    let _ = fs::remove_dir_all(&folder);
}

#[test]
fn wrapped_manifest_excel_remake_matches_leading_zeroes() {
    let mut original = card("original", "een@example.be", false);
    original.runner_number = Some("0012".into());
    let mut previous = merge_manifest(None, &[original.clone()], 1, false).unwrap();
    previous.cards[0].sent_at = Some(123);
    let mut remade_card = original;
    remade_card.runner_id = "export-12".into();
    remade_card.runner_number = Some("12".into());
    let remade = merge_manifest(Some(&previous), &[remade_card], 2, true).unwrap();
    assert_eq!(remade.cards.len(), 1);
    assert_eq!(remade.cards[0].card.runner_id, "original");
    assert_eq!(remade.cards[0].sent_at, Some(123));
}

#[test]
fn wrapped_mail_one_full_or_unknown_inbox_does_not_stop_the_batch() {
    let mail = FakeGmail::start(usize::MAX);
    let folder = folder_with_cards(vec![
        card("1", "vol@example.be", false),
        card("2", "weg@example.be", false),
        card("3", "goed@example.be", false),
    ]);
    let result = send_wrapped_mails(
        &mail_input(&folder, "app-wachtwoord", false),
        &mail.smtp,
        Duration::ZERO,
        |_| {},
    )
    .unwrap();
    assert_eq!(result.stopped, None);
    assert_eq!(result.sent, 1);
    assert_eq!(result.failed.len(), 2);
    let received = mail.received();
    assert_eq!(received.len(), 1);
    assert_eq!(received[0].to, vec!["goed@example.be"]);
    let manifest = read_manifest(&folder).unwrap();
    assert!(manifest.cards[0].error.is_some());
    assert!(manifest.cards[1].error.is_some());
    assert!(manifest.cards[2].sent_at.is_some());
    let _ = fs::remove_dir_all(&folder);
}
