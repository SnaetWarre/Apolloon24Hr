//! Timing's keys and questions against the real HTTP server: Space never repeats or leaks
//! through a question, a click beside a question or Escape answers Annuleer, and the final
//! finish step starts on Annuleer.
use super::*;
use rune::{Env, Runtime};
use std::sync::{Arc, Mutex};

fn update(rt: &mut Runtime<State>, predicate: impl Fn(&State) -> bool) {
    let deadline = Instant::now() + Duration::from_secs(15);
    while !predicate(&rt.state) {
        assert!(
            Instant::now() < deadline,
            "UI did not settle: {}",
            rt.state.error
        );
        rt.update_if(|state, tx| poll(state, 0.0, tx));
        rt.frame(1.0 / 60.0);
        std::thread::sleep(Duration::from_millis(10));
    }
}
fn click(rt: &mut Runtime<State>, key: &str) {
    rt.frame(1.0 / 60.0);
    let (x, y) = rt
        .find(key)
        .unwrap_or_else(|| panic!("Missing UI control {key}"));
    rt.pointer_down(x, y);
    rt.pointer_up(x, y);
    rt.frame(1.0 / 60.0);
}
/// A click on the dimmed page beside the question.
fn click_beside(rt: &mut Runtime<State>) {
    rt.frame(1.0 / 60.0);
    rt.pointer_down(40.0, 700.0);
    rt.pointer_up(40.0, 700.0);
    rt.frame(1.0 / 60.0);
}
fn key(rt: &mut Runtime<State>, key: rune::Key) {
    rt.key(key.into());
    rt.frame(1.0 / 60.0);
}
fn space() -> rune::Key {
    rune::Key::Text(" ".into())
}
fn laps(db: &Arc<Mutex<crate::db::Db>>) -> usize {
    db.lock().unwrap().history().unwrap()["laps"]
        .as_array()
        .unwrap()
        .len()
}

/// Timing with runner A on the track and B waiting.
fn running() -> (
    Runtime<State>,
    Arc<Mutex<crate::db::Db>>,
    crate::server::ServerHandle,
    Value,
    Value,
) {
    let mut db = crate::db::Db::open(std::path::Path::new(":memory:")).unwrap();
    let a = db
        .mutation("runners.create", &json!({"name":"A","status":"waiting"}))
        .unwrap()["id"]
        .clone();
    let b = db
        .mutation("runners.create", &json!({"name":"B","status":"waiting"}))
        .unwrap()["id"]
        .clone();
    let socket = std::net::TcpListener::bind(("127.0.0.1", 0)).unwrap();
    let port = socket.local_addr().unwrap().port();
    drop(socket);
    let db = Arc::new(Mutex::new(db));
    let host = crate::server::start(db.clone(), port).unwrap();
    let state = init_with_url(format!("http://127.0.0.1:{port}"));
    let mut rt = Runtime::new(
        state,
        view,
        (1366.0, 768.0),
        Env {
            system_dark: true,
            scale: 1.0,
        },
    );
    rt.on_key = Some(on_key);
    rt.frame(0.0);
    update(&mut rt, |s| s.connected);
    click(&mut rt, "nav-2");
    key(&mut rt, space());
    update(&mut rt, |s| {
        !s.busy && s.snapshot["race"]["activeRunnerId"] == a
    });
    (rt, db, host, a, b)
}

#[test]
fn a_short_lap_question_closes_on_escape_or_a_click_beside_it_without_saving() {
    let (mut rt, db, _host, a, b) = running();
    // Held Space: only the first press counts, the repeats ask nothing.
    rt.repeat_key(space().into());
    rt.frame(1.0 / 60.0);
    assert!(
        rt.state.timing_page.dialog.is_none(),
        "A key repeat is not a press"
    );

    key(&mut rt, space());
    assert!(matches!(
        rt.state.timing_page.dialog,
        Some(Dialog::ShortLap(_))
    ));
    // Space inside the question presses the focused Annuleer, never a second handoff.
    key(&mut rt, rune::Key::Escape);
    assert!(
        rt.state.timing_page.dialog.is_none(),
        "Escape answers Annuleer"
    );
    assert!(rt.find("timing-dialog-overlay").is_none());

    key(&mut rt, space());
    assert!(matches!(
        rt.state.timing_page.dialog,
        Some(Dialog::ShortLap(_))
    ));
    click_beside(&mut rt);
    assert!(
        rt.state.timing_page.dialog.is_none(),
        "A click beside the question answers Annuleer"
    );
    assert!(rt.state.timing_page.held.is_none());

    key(&mut rt, space());
    assert!(matches!(
        rt.state.timing_page.dialog,
        Some(Dialog::ShortLap(_))
    ));
    key(&mut rt, space());
    assert!(
        rt.state.timing_page.dialog.is_none(),
        "Space presses the focused Annuleer"
    );
    for _ in 0..10 {
        rt.update_if(|state, tx| poll(state, 0.0, tx));
        rt.frame(1.0 / 60.0);
    }
    assert_eq!(laps(&db), 0, "No dismissal saves a lap");
    assert_eq!(rt.state.snapshot["race"]["activeRunnerId"], a);

    // After the question, Space clocks again: Enter on the confirm still counts the lap.
    key(&mut rt, rune::Key::Enter);
    assert!(matches!(
        rt.state.timing_page.dialog,
        Some(Dialog::ShortLap(_))
    ));
    click(&mut rt, "timing-confirm");
    update(&mut rt, |s| {
        !s.busy && s.snapshot["race"]["activeRunnerId"] == b
    });
    assert_eq!(laps(&db), 1);
}

#[test]
fn space_clocks_while_a_timing_button_has_keyboard_focus() {
    let (mut rt, _db, _host, _a, _b) = running();
    // Tab to a button on the page: Space stays the timing key, as in the reference.
    rt.update(|_, tx| tx.focus("finish", true));
    rt.frame(1.0 / 60.0);
    key(&mut rt, space());
    assert!(
        matches!(rt.state.timing_page.dialog, Some(Dialog::ShortLap(_))),
        "Space reached the handoff, not Race beëindigen"
    );
    key(&mut rt, rune::Key::Escape);

    rt.update(|_, tx| tx.focus("undo", true));
    rt.frame(1.0 / 60.0);
    key(&mut rt, space());
    assert!(
        matches!(rt.state.timing_page.dialog, Some(Dialog::ShortLap(_))),
        "Space reached the handoff, not undo"
    );
}

#[test]
fn undo_and_finish_questions_close_beside_them_and_the_final_step_starts_on_annuleer() {
    let (mut rt, db, _host, a, _b) = running();
    click(&mut rt, "undo");
    assert!(matches!(
        rt.state.timing_page.dialog,
        Some(Dialog::Undo { .. })
    ));
    click_beside(&mut rt);
    assert!(rt.state.timing_page.dialog.is_none());
    assert_eq!(
        rt.state.snapshot["race"]["activeRunnerId"], a,
        "Nothing was undone"
    );

    click(&mut rt, "finish");
    assert!(matches!(
        rt.state.timing_page.dialog,
        Some(Dialog::Finish(1))
    ));
    assert!(
        rt.state.timing_page.finish_stop.is_some(),
        "The click stopped the clock"
    );
    key(&mut rt, rune::Key::Escape);
    assert!(rt.state.timing_page.dialog.is_none());
    assert!(
        rt.state.timing_page.finish_stop.is_none(),
        "Annuleer lets the clock run on"
    );

    click(&mut rt, "finish");
    // Return on the focused Verder goes to the final step, which starts on Annuleer.
    key(&mut rt, rune::Key::Enter);
    assert!(matches!(
        rt.state.timing_page.dialog,
        Some(Dialog::Finish(2))
    ));
    rt.frame(1.0 / 60.0);
    let focused = rt
        .elements()
        .into_iter()
        .find(|e| e.focused)
        .and_then(|e| e.key);
    assert_eq!(focused.as_deref(), Some("timing-cancel"));
    key(&mut rt, rune::Key::Enter);
    assert!(
        rt.state.timing_page.dialog.is_none(),
        "Return on the final step cancels"
    );
    for _ in 0..10 {
        rt.update_if(|state, tx| poll(state, 0.0, tx));
        rt.frame(1.0 / 60.0);
    }
    assert!(
        db.lock().unwrap().race().unwrap()["raceFinishedAt"].is_null(),
        "The race still runs"
    );
}
