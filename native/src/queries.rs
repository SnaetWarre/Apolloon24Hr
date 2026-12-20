//! Read contracts shared by the native operator UI and LAN clients.
use crate::db::{Db, Result, parse_labels};
use serde_json::{Value, json};
const HISTORY_LAPS: &str =
    "SELECT l.id,l.runner_id AS runnerId,r.runner_number AS runnerNumber,r.name AS runnerName,
    l.lap_number AS lapNumber,l.started_at AS startedAt,l.finished_at AS finishedAt,
    l.duration_ms AS durationMs,l.source,l.created_at AS createdAt,l.labels_json AS labels
    FROM laps l JOIN runners r ON r.id=l.runner_id";
const HISTORY_EVENTS: &str = "SELECT id,type,message,occurred_at AS occurredAt,runner_id AS runnerId,
    runner_number AS runnerNumber,runner_name AS runnerName,created_at AS createdAt FROM race_events";
impl Db {
    pub fn history(&self) -> Result<Value> {
        self.history_scope("full", None, 0)
    }

    pub fn history_scope(&self, scope: &str, runner: Option<&str>, limit: usize) -> Result<Value> {
        let mut args = Vec::new();
        let (filter, limit_sql, runner_id, reported_limit) = match scope {
            "full" => ("", "", None, None),
            "recent" => {
                let limit = limit.clamp(1, 1000);
                args.push(json!(limit));
                ("", " LIMIT ?", None, Some(limit))
            }
            "runner" => {
                let id = runner
                    .filter(|id| !id.is_empty())
                    .ok_or("Loper ontbreekt")?;
                args.push(json!(id));
                if limit == 0 { (" WHERE l.runner_id=?", "", Some(id), None) } else {
                let limit = limit.clamp(1, 1000);
                args.push(json!(limit));
                (" WHERE l.runner_id=?", " LIMIT ?", Some(id), Some(limit))
                }
            }
            _ => return Err("Onbekende geschiedenisselectie".into()),
        };
        let mut laps = self.rows(
            &format!(
                "{HISTORY_LAPS}{filter}
             ORDER BY l.finished_at DESC,l.rowid DESC{limit_sql}"
            ),
            &args,
        )?;
        for lap in &mut laps {
            lap["labels"] = parse_labels(&lap["labels"]);
        }
        let events = if runner_id.is_some() {
            Vec::new()
        } else {
            self.rows(
                &format!("{HISTORY_EVENTS} ORDER BY occurred_at DESC,rowid DESC LIMIT ?"),
                &[json!(
                    reported_limit.map(|n| n.min(100) as i64).unwrap_or(-1)
                )],
            )?
        };
        Ok(
            json!({"scope":scope,"runnerId":runner_id,"limit":reported_limit,"laps":laps,"events":events,"revision":self.revision}),
        )
    }
    pub(crate) fn history_rows(
        &self,
        table: &str,
        rowids: &std::collections::BTreeSet<i64>,
    ) -> Result<Vec<Value>> {
        let (select, rowid) = match table {
            "laps" => (HISTORY_LAPS, "l.rowid"),
            "race_events" => (HISTORY_EVENTS, "rowid"),
            "runners" => (
                "SELECT id,name,runner_number AS runnerNumber FROM runners",
                "rowid",
            ),
            _ => return Err("Onbekende geschiedenistabel".into()),
        };
        let select = select.replacen("SELECT ", &format!("SELECT {rowid} AS _rowid,"), 1);
        let ids: Vec<_> = rowids.iter().map(|id| json!(id)).collect();
        let mut result = Vec::new();
        for chunk in ids.chunks(500) {
            let placeholders = vec!["?"; chunk.len()].join(",");
            let mut rows = self.rows(
                &format!("{select} WHERE {rowid} IN ({placeholders})"),
                chunk,
            )?;
            if table == "laps" {
                for row in &mut rows {
                    row["labels"] = parse_labels(&row["labels"]);
                }
            }
            result.extend(rows);
        }
        Ok(result)
    }
    pub fn registrations(&self) -> Result<Value> {
        let mut output = serde_json::Map::new();
        for row in self.rows(
            "SELECT id,registration_json FROM runners WHERE registration_json IS NOT NULL",
            &[],
        )? {
            let Some(raw) = row["registration_json"].as_str() else {
                continue;
            };
            let Ok(mut registration) = serde_json::from_str::<Value>(raw) else {
                continue;
            };
            if !registration.is_object() {
                continue;
            }
            let string_fields = [
                "submittedAt",
                "email",
                "phone",
                "studyPhase",
                "estimatedLaps",
                "estimatedPace",
                "maxLapsPerBlock",
                "reuseConsent",
                "flexibility",
                "remarks",
            ];
            if string_fields
                .iter()
                .any(|key| !registration[key].is_string())
                || ["availableHours", "categories"].iter().any(|key| {
                    registration[key]
                        .as_array()
                        .is_none_or(|v| v.iter().any(|s| !s.is_string()))
                })
            {
                continue;
            }
            if registration.get("fastestLap").is_none() {
                registration["fastestLap"] = json!("");
            }
            if !registration["fastestLap"].is_string() {
                continue;
            }
            output.insert(row["id"].as_str().unwrap().into(), registration);
        }
        Ok(Value::Object(output))
    }
    pub fn activity(&self, input: &Value) -> Result<Value> {
        use unicode_normalization::UnicodeNormalization;
        let fold = |text: &str| {
            text.nfd()
                .filter(|c| !('\u{0300}'..='\u{036f}').contains(c))
                .collect::<String>()
                .to_lowercase()
        };
        let needle = fold(input["search"].as_str().unwrap_or("").trim());
        let limit = input["limit"].as_u64().unwrap_or(200).clamp(1, 500) as usize;
        let before = &input["before"];
        let mut cursor = (
            json!(before["occurredAt"].as_i64().unwrap_or(9_007_199_254_740_991)),
            json!(before["id"].as_str().unwrap_or("")),
        );
        // Read newest first in pages and stop once the page is full: this runs under the
        // database lock, and the log grows all race long.
        let page = if needle.is_empty() { limit } else { 500 };
        let mut rows = Vec::new();
        loop {
            let chunk=self.rows("SELECT id,occurred_at AS occurredAt,action,summary,origin FROM activity_log WHERE (occurred_at,id)<(?,?) AND (? OR action NOT IN ('runners.setStatus','runners.reorder')) ORDER BY occurred_at DESC,id DESC LIMIT ?",&[cursor.0.clone(),cursor.1.clone(),json!(input["queueMoves"].as_bool().unwrap_or(true)),json!(page)])?;
            let done = chunk.len() < page;
            if let Some(last) = chunk.last() {
                cursor = (last["occurredAt"].clone(), last["id"].clone());
            }
            rows.extend(chunk.into_iter().filter(|r| {
                needle.is_empty()
                    || fold(r["summary"].as_str().unwrap_or("")).contains(&needle)
                    || fold(r["origin"].as_str().unwrap_or("")).contains(&needle)
            }));
            if done || rows.len() >= limit {
                break;
            }
        }
        rows.truncate(limit);
        Ok(json!(rows))
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    #[test]
    fn activity_cursor_keeps_rows_with_the_same_timestamp_and_filters_before_limit() {
        let db = Db::open(std::path::Path::new(":memory:")).unwrap();
        for (id, action, summary) in [
            ("a", "runners.update", "Zoë gewijzigd"),
            ("b", "runners.setStatus", "Zoë klaar"),
            ("c", "runners.update", "Céline gewijzigd"),
        ] {
            db.exec(
                "INSERT INTO activity_log VALUES(?,1000,?,?, 'Timing')",
                &[json!(id), json!(action), json!(summary)],
            )
            .unwrap();
        }
        let first = db.activity(&json!({"limit":1})).unwrap();
        assert_eq!(first[0]["id"], "c");
        let next = db
            .activity(&json!({"limit":2,"before":{"occurredAt":1000,"id":"c"}}))
            .unwrap();
        assert_eq!(next[0]["id"], "b");
        assert_eq!(next[1]["id"], "a");
        let zoe = db
            .activity(&json!({"limit":1,"queueMoves":false,"search":"ZOE"}))
            .unwrap();
        assert_eq!(zoe[0]["id"], "a");
    }
    #[test]
    fn activity_pages_match_the_full_scan() {
        use unicode_normalization::UnicodeNormalization;
        // The reading before paging: the whole log, filtered and cut in Rust.
        let full = |db: &Db, input: &Value| {
            let fold = |text: &str| text.nfd().filter(|c| !('\u{0300}'..='\u{036f}').contains(c)).collect::<String>().to_lowercase();
            let needle = fold(input["search"].as_str().unwrap_or("").trim());
            let limit = input["limit"].as_u64().unwrap_or(200).clamp(1, 500) as usize;
            let before = &input["before"];
            let mut rows=db.rows("SELECT id,occurred_at AS occurredAt,action,summary,origin FROM activity_log WHERE (occurred_at,id)<(?,?) AND (? OR action NOT IN ('runners.setStatus','runners.reorder')) ORDER BY occurred_at DESC,id DESC",&[json!(before["occurredAt"].as_i64().unwrap_or(9_007_199_254_740_991)),json!(before["id"].as_str().unwrap_or("")),json!(input["queueMoves"].as_bool().unwrap_or(true))]).unwrap();
            rows.retain(|r| needle.is_empty() || fold(r["summary"].as_str().unwrap_or("")).contains(&needle) || fold(r["origin"].as_str().unwrap_or("")).contains(&needle));
            rows.truncate(limit);
            json!(rows)
        };
        let db = Db::open(std::path::Path::new(":memory:")).unwrap();
        let actions = ["runners.update", "runners.setStatus", "race.handoff", "runners.reorder"];
        for i in 0..2400u64 {
            // Bursts share a timestamp, so pages split inside them; ids are not in time order.
            let summary = if i % 97 == 0 { format!("Zoë {i} klaar") } else { format!("Loper {} gewijzigd", i % 300) };
            let origin = if i % 13 == 0 { "Beheer · Élise" } else { "Timing" };
            db.exec("INSERT INTO activity_log VALUES(?,?,?,?,?)", &[json!(format!("{:04x}", (i * 7919) % 65521)), json!((i / 7) as i64 * 1000), json!(actions[(i % 4) as usize]), json!(summary), json!(origin)]).unwrap();
        }
        let mut checked = 0;
        for search in ["", "zoe", "ELISE", "loper 1", "gewijzigd", "nothing like this"] {
            for queue in [true, false] {
                for limit in [1, 7, 200, 500, 900] {
                    let mut input = json!({"limit":limit,"search":search,"queueMoves":queue});
                    for _ in 0..4 {
                        let expected = full(&db, &input);
                        assert_eq!(db.activity(&input).unwrap(), expected, "{input}");
                        checked += 1;
                        let Some(last) = expected.as_array().unwrap().last() else { break };
                        input["before"] = json!({"occurredAt":last["occurredAt"],"id":last["id"]});
                    }
                }
            }
        }
        assert!(checked > 150);
    }
    #[test]
    #[ignore = "activity.list lock-hold measurement"]
    fn activity_list_lock_hold() {
        use std::sync::{Arc, Mutex};
        use std::time::{Duration, Instant};
        for size in [5_000, 10_000, 20_000] {
            let path = std::env::temp_dir().join(format!("activity-bench-{}-{size}.db", std::process::id()));
            let _ = std::fs::remove_file(&path);
            let db = Db::open(&path).unwrap();
            db.conn.execute_batch("BEGIN").unwrap();
            for i in 0..size {
                let action = ["runners.update", "runners.setStatus", "race.handoff", "runners.reorder"][i % 4];
                db.exec("INSERT INTO activity_log VALUES(?,?,?,?,?)", &[json!(format!("act-{i:06}")), json!(i as i64 * 1000), json!(action), json!(format!("Loper {} gewijzigd door Céline", i % 300)), json!("Timing · 192.168.1.20")]).unwrap();
            }
            db.conn.execute_batch("COMMIT").unwrap();
            let db = Arc::new(Mutex::new(db));
            for (label, input) in [("list", json!({"limit":200,"queueMoves":true})), ("list-no-queue", json!({"limit":200,"queueMoves":false})), ("search", json!({"limit":200,"search":"loper 7"}))] {
                let hold = (0..10).map(|_| {
                    let db = db.lock().unwrap();
                    let start = Instant::now();
                    std::hint::black_box(db.activity(&input).unwrap());
                    start.elapsed()
                }).max().unwrap();
                // A Timing press arriving while the panel refreshes waits for the lock.
                let reader = { let db = db.clone(); let input = input.clone(); std::thread::spawn(move || for _ in 0..20 { std::hint::black_box(db.lock().unwrap().activity(&input).unwrap()); }) };
                let mut waits = Vec::new();
                loop {
                    let start = Instant::now();
                    drop(db.lock().unwrap());
                    waits.push(start.elapsed());
                    if reader.is_finished() {
                        break;
                    }
                    std::thread::sleep(Duration::from_millis(3));
                }
                reader.join().unwrap();
                waits.sort();
                println!("rows={size} {label}: hold max {:.2} ms, press wait p50 {:.2} ms max {:.2} ms", hold.as_secs_f64()*1e3, waits[waits.len()/2].as_secs_f64()*1e3, waits.last().unwrap().as_secs_f64()*1e3);
            }
            drop(db);
            for suffix in ["", "-wal", "-shm"] {
                let _ = std::fs::remove_file(format!("{}{suffix}", path.display()));
            }
        }
    }
    #[test]
    fn malformed_historical_labels_are_ignored_and_missing_fields_are_expanded() {
        let labels = crate::db::parse_labels(&json!(
            r##"[null,{}, {"id":"x","name":"Team","color":"#fff","icon":"T","kind":"group"}]"##
        ));
        assert_eq!(labels.as_array().unwrap().len(), 1);
        assert!(labels[0]["imageUrl"].is_null());
        assert!(labels[0]["targetLaps"].is_null());
        assert!(labels[0]["sortOrder"].is_null());
        assert_eq!(crate::db::parse_labels(&json!("damaged JSON")), json!([]));
    }
}
