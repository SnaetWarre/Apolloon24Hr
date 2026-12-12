//! Wachtrij interactions as the Electron app had them: a click next to a dialog closes it, cards
//! drag between and within the lanes from anywhere (the name too), the name opens the profile,
//! arrows move a focused card, and a double click on Naar wachtrij moves one runner.
use super::*;
use rune::{Env, Runtime};
use std::sync::{Arc, Mutex};

fn update(rt: &mut Runtime<State>, predicate: impl Fn(&State) -> bool) {
    let deadline = Instant::now() + Duration::from_secs(5);
    while !predicate(&rt.state) {
        assert!(
            Instant::now() < deadline,
            "UI did not settle: {}",
            rt.state.error
        );
        rt.update_if(|state, tx| super::super::poll(state, 0.0, tx));
        rt.frame(1.0 / 60.0);
        std::thread::sleep(Duration::from_millis(10));
    }
}
fn at(rt: &mut Runtime<State>, key: &str) -> (f32, f32) {
    rt.frame(1.0 / 60.0);
    rt.find(key)
        .unwrap_or_else(|| panic!("Missing UI control {key}"))
}
fn click(rt: &mut Runtime<State>, key: &str) {
    let (x, y) = at(rt, key);
    rt.pointer_down(x, y);
    rt.pointer_up(x, y);
    rt.frame(1.0 / 60.0);
}
/// Next to any dialog: the window's top-left corner.
fn click_backdrop(rt: &mut Runtime<State>) {
    rt.frame(1.0 / 60.0);
    rt.pointer_down(8.0, 8.0);
    rt.pointer_up(8.0, 8.0);
    rt.frame(1.0 / 60.0);
}
fn drag(rt: &mut Runtime<State>, from: (f32, f32), to: (f32, f32)) {
    rt.pointer_down(from.0, from.1);
    for i in 1..=8 {
        let k = i as f32 / 8.0;
        rt.pointer_move(from.0 + (to.0 - from.0) * k, from.1 + (to.1 - from.1) * k);
        rt.frame(1.0 / 60.0);
    }
    rt.pointer_up(to.0, to.1);
    rt.frame(1.0 / 60.0);
}
fn start(names: &[(&str, &str)]) -> (Runtime<State>, Arc<Mutex<crate::db::Db>>) {
    let db = Arc::new(Mutex::new(
        crate::db::Db::open(std::path::Path::new(":memory:")).unwrap(),
    ));
    for (name, status) in names {
        db.lock()
            .unwrap()
            .mutation("runners.create", &json!({"name":name,"status":status}))
            .unwrap();
    }
    let socket = std::net::TcpListener::bind(("127.0.0.1", 0)).unwrap();
    let port = socket.local_addr().unwrap().port();
    drop(socket);
    std::mem::forget(crate::server::start(db.clone(), port).unwrap());
    let mut state = init_with_url(format!("http://127.0.0.1:{port}"));
    state.page = 1;
    let mut rt = Runtime::new(
        state,
        view,
        (1366.0, 768.0),
        Env {
            system_dark: false,
            scale: 1.0,
        },
    );
    rt.frame(0.0);
    let n = names.len();
    update(&mut rt, move |s| {
        s.connected && runners(s).len() >= n && !s.busy
    });
    (rt, db)
}
fn id_of(s: &State, name: &str) -> String {
    runners(s)
        .into_iter()
        .find(|r| st(r, "name") == name)
        .map(|r| st(r, "id").to_string())
        .unwrap()
}
fn waiting_names(s: &State) -> Vec<String> {
    waiting(s)
        .iter()
        .map(|r| st(r, "name").to_string())
        .collect()
}
fn status_of(s: &State, name: &str) -> String {
    runners(s)
        .into_iter()
        .find(|r| st(r, "name") == name)
        .map(|r| st(r, "status").to_string())
        .unwrap()
}
fn db_status(db: &Arc<Mutex<crate::db::Db>>, name: &str) -> String {
    let row = db
        .lock()
        .unwrap()
        .one("SELECT status FROM runners WHERE name=?", &[json!(name)])
        .unwrap();
    row["status"].as_str().unwrap().to_string()
}

#[test]
fn a_click_next_to_a_dialog_or_escape_closes_it() {
    let (mut rt, _db) = start(&[]);
    rt.update_if(|s, _| {
        s.queue_page.dialog = Some(Dialog::Call("12 Fien".into(), "0470 12 34 56".into()));
        true
    });
    // A click on the dialog itself keeps it.
    click(&mut rt, "call-qr");
    assert!(rt.state.queue_page.dialog.is_some());
    click_backdrop(&mut rt);
    assert!(
        rt.state.queue_page.dialog.is_none(),
        "Bellen stays open after a click next to it"
    );

    click(&mut rt, "queue-search");
    assert!(matches!(
        rt.state.queue_page.dialog,
        Some(Dialog::Search(_))
    ));
    click_backdrop(&mut rt);
    assert!(
        rt.state.queue_page.dialog.is_none(),
        "Loper zoeken stays open after a click next to it"
    );

    click(&mut rt, "queue-search");
    rt.key(rune::Key::Escape.into());
    rt.frame(1.0 / 60.0);
    assert!(
        rt.state.queue_page.dialog.is_none(),
        "Escape leaves Loper zoeken open"
    );

    // An empty Nieuwe loper closes outright.
    click(&mut rt, "queue-add");
    click_backdrop(&mut rt);
    assert!(
        rt.state.queue_page.dialog.is_none(),
        "an empty Nieuwe loper stays open"
    );
}

#[test]
fn a_click_next_to_a_half_filled_new_runner_asks_before_losing_it() {
    let (mut rt, _db) = start(&[]);
    click(&mut rt, "queue-add");
    rt.update_if(|s, _| {
        add_mut(s).name = TextEdit::new("Half Ingevuld");
        true
    });
    click_backdrop(&mut rt);
    let confirm =
        |s: &State| matches!(&s.queue_page.dialog, Some(Dialog::Add(a)) if a.confirm_close);
    assert!(confirm(&rt.state), "the draft was not guarded");
    // Next to the question: back to the form, the draft intact.
    click_backdrop(&mut rt);
    assert!(!confirm(&rt.state));
    assert_eq!(add_mut(&mut rt.state).name.text, "Half Ingevuld");
    rt.key(rune::Key::Escape.into());
    rt.frame(1.0 / 60.0);
    assert!(confirm(&rt.state), "Escape skips the question");
    click(&mut rt, "add-close-confirm");
    assert!(rt.state.queue_page.dialog.is_none());
}

#[test]
fn dragging_a_card_reorders_the_queue_and_it_persists() {
    let (mut rt, db) = start(&[("Anna", "waiting"), ("Bram", "waiting"), ("Cas", "waiting")]);
    assert_eq!(waiting_names(&rt.state), ["Anna", "Bram", "Cas"]);
    let (cas, anna) = (id_of(&rt.state, "Cas"), id_of(&rt.state, "Anna"));
    // Grabbed by the name, which is also the profile button.
    let from = at(&mut rt, &format!("queue-identity-{cas}"));
    let to = at(&mut rt, &format!("queue-row-{anna}"));
    drag(&mut rt, from, to);
    assert!(
        rt.state.profile.is_none() && rt.state.pending_profile.is_none(),
        "the drag opened the profile"
    );
    update(&mut rt, |s| {
        waiting_names(s) == ["Cas", "Anna", "Bram"] && !s.busy
    });
    let order: Vec<String> = db
        .lock()
        .unwrap()
        .rows(
            "SELECT name FROM runners WHERE status='waiting' ORDER BY queue_index",
            &[],
        )
        .unwrap()
        .iter()
        .map(|r| r["name"].as_str().unwrap().to_string())
        .collect();
    assert_eq!(order, ["Cas", "Anna", "Bram"]);
}

#[test]
fn a_card_drops_on_an_empty_lane_and_back() {
    let (mut rt, db) = start(&[("Dirk", "warming_up")]);
    let dirk = id_of(&rt.state, "Dirk");
    let from = at(&mut rt, &format!("queue-identity-{dirk}"));
    let lane = at(&mut rt, "lane-rows-waiting");
    drag(&mut rt, from, lane);
    update(&mut rt, |s| status_of(s, "Dirk") == "waiting" && !s.busy);
    assert_eq!(db_status(&db, "Dirk"), "waiting");
    let from = at(&mut rt, &format!("queue-handle-{dirk}"));
    let lane = at(&mut rt, "lane-rows-warming_up");
    drag(&mut rt, from, lane);
    update(&mut rt, |s| status_of(s, "Dirk") == "warming_up" && !s.busy);
    assert_eq!(db_status(&db, "Dirk"), "warming_up");
}

#[test]
fn a_click_on_the_name_opens_the_profile() {
    let (mut rt, _db) = start(&[("Eva", "waiting")]);
    let eva = id_of(&rt.state, "Eva");
    click(&mut rt, &format!("queue-identity-{eva}"));
    update(&mut rt, |s| s.profile.is_some());
}

#[test]
fn arrows_move_a_focused_card() {
    let (mut rt, _db) = start(&[
        ("Fien", "waiting"),
        ("Gert", "waiting"),
        ("Hans", "warming_up"),
    ]);
    let fien = id_of(&rt.state, "Fien");
    click(&mut rt, &format!("queue-handle-{fien}"));
    rt.key(rune::Key::Down.into());
    update(&mut rt, |s| waiting_names(s) == ["Gert", "Fien"] && !s.busy);
    rt.key(rune::Key::Left.into());
    update(&mut rt, |s| status_of(s, "Fien") == "warming_up" && !s.busy);
    let hans = id_of(&rt.state, "Hans");
    click(&mut rt, &format!("queue-handle-{hans}"));
    rt.key(rune::Key::Right.into());
    update(&mut rt, |s| status_of(s, "Hans") == "waiting" && !s.busy);
}

#[test]
fn a_double_click_on_naar_wachtrij_moves_one_runner() {
    let (mut rt, _db) = start(&[("Ivo", "warming_up"), ("Jan", "warming_up")]);
    let first = runners(&rt.state)
        .into_iter()
        .filter(|r| st(r, "status") == "warming_up")
        .map(|r| st(r, "id").to_string())
        .collect::<Vec<_>>();
    let (x, y) = at(&mut rt, &format!("queue-advance-{}", first[0]));
    rt.pointer_down(x, y);
    rt.pointer_up(x, y);
    update(&mut rt, |s| waiting(s).len() == 1 && !s.busy);
    // The second click lands on the button of the runner who slid up under the mouse.
    let jan = format!("queue-advance-{}", first[1]);
    for _ in 0..10 {
        rt.frame(1.0 / 60.0);
    }
    let (jx, jy) = rt.find(&jan).unwrap();
    assert!(
        (jx - x).abs() < 8.0 && (jy - y).abs() < 8.0,
        "Jan did not slide up"
    );
    rt.pointer_down(x, y);
    rt.pointer_up(x, y);
    for _ in 0..20 {
        rt.update_if(|state, tx| super::super::poll(state, 0.0, tx));
        rt.frame(1.0 / 60.0);
    }
    assert_eq!(waiting(&rt.state).len(), 1);
}

#[test]
fn holding_a_card_at_the_bottom_of_a_lane_scrolls_it() {
    let names: Vec<String> = (0..20).map(|i| format!("Loper {i:02}")).collect();
    let runners: Vec<(&str, &str)> = names.iter().map(|n| (n.as_str(), "waiting")).collect();
    let (mut rt, _db) = start(&runners);
    let first = id_of(&rt.state, "Loper 00");
    let (x, y) = at(&mut rt, &format!("queue-handle-{first}"));
    let rows = rt.state.queue_page.rects["rows-waiting"];
    let bottom = rows[1] + rows[3] - 6.0;
    rt.pointer_down(x, y);
    for i in 1..=8 {
        rt.pointer_move(x, y + (bottom - y) * i as f32 / 8.0);
        rt.frame(1.0 / 60.0);
    }
    for _ in 0..30 {
        std::thread::sleep(Duration::from_millis(17));
        rt.frame(1.0 / 60.0);
    }
    assert!(
        rt.state.queue_page.lane_scroll[1].get()[0] > 40.0,
        "the lane did not scroll"
    );
    rt.pointer_up(x, bottom);
    rt.frame(1.0 / 60.0);
}

#[test]
fn quick_arrow_presses_move_one_place_per_settled_move() {
    let (mut rt, _db) = start(&[("Fien", "waiting"), ("Gert", "waiting"), ("Kim", "waiting")]);
    let fien = id_of(&rt.state, "Fien");
    click(&mut rt, &format!("queue-handle-{fien}"));
    // The second press comes while the first move is on its way: it would move from the old order.
    rt.key(rune::Key::Down.into());
    rt.key(rune::Key::Down.into());
    update(&mut rt, |s| {
        s.queue_page.pending.is_none() && s.queue_page.queued.is_empty() && !s.busy
    });
    update(&mut rt, |s| waiting_names(s) == ["Gert", "Fien", "Kim"]);
    rt.key(rune::Key::Down.into());
    update(&mut rt, |s| {
        waiting_names(s) == ["Gert", "Kim", "Fien"] && !s.busy
    });
}

#[test]
fn arrows_skip_runners_the_filter_hides() {
    let (mut rt, _db) = start(&[
        ("Fien A", "waiting"),
        ("Gert B", "waiting"),
        ("Kim A", "waiting"),
    ]);
    rt.update_if(|s, _| {
        s.queue_page.filter = TextEdit::new(" A");
        true
    });
    let kim = id_of(&rt.state, "Kim A");
    click(&mut rt, &format!("queue-handle-{kim}"));
    rt.key(rune::Key::Up.into());
    update(&mut rt, |s| {
        waiting_names(s) == ["Kim A", "Fien A", "Gert B"] && !s.busy
    });
}

#[test]
fn steady_clicks_slower_than_a_double_click_all_count() {
    let (mut rt, _db) = start(&[
        ("Ivo", "warming_up"),
        ("Jan", "warming_up"),
        ("Kas", "warming_up"),
    ]);
    let first = runners(&rt.state)
        .into_iter()
        .find(|r| st(r, "status") == "warming_up")
        .map(|r| st(r, "id").to_string())
        .unwrap();
    let (x, y) = at(&mut rt, &format!("queue-advance-{first}"));
    // At 0, 300 and 600 ms: the middle one is a double click's second, the last is not.
    let started = Instant::now();
    for ms in [0u64, 300, 600] {
        while started.elapsed() < Duration::from_millis(ms) {
            rt.update_if(|state, tx| super::super::poll(state, 0.0, tx));
            rt.frame(1.0 / 60.0);
            std::thread::sleep(Duration::from_millis(5));
        }
        rt.pointer_down(x, y);
        rt.pointer_up(x, y);
        rt.frame(1.0 / 60.0);
    }
    update(&mut rt, |s| waiting(s).len() == 2 && !s.busy);
    for _ in 0..20 {
        rt.update_if(|state, tx| super::super::poll(state, 0.0, tx));
        rt.frame(1.0 / 60.0);
    }
    assert_eq!(waiting(&rt.state).len(), 2);
}

#[test]
fn the_card_in_hand_stays_where_it_was_grabbed_and_escape_puts_it_back() {
    let (mut rt, _db) = start(&[("Anna", "waiting"), ("Bram", "waiting"), ("Cas", "waiting")]);
    let cas = id_of(&rt.state, "Cas");
    let anna = id_of(&rt.state, "Anna");
    let row = rt.state.queue_page.rects[&format!("row-{cas}")];
    let from = at(&mut rt, &format!("queue-identity-{cas}"));
    let to = at(&mut rt, &format!("queue-row-{anna}"));
    rt.pointer_down(from.0, from.1);
    for i in 1..=6 {
        let k = i as f32 / 6.0;
        rt.pointer_move(from.0 + (to.0 - from.0) * k, from.1 + (to.1 - from.1) * k);
        rt.frame(1.0 / 60.0);
    }
    // The card's corner sits where the row's corner was, moved as far as the pointer moved.
    let card = rt.state.queue_page.card_at.get();
    let want = [row[0] + to.0 - from.0, row[1] + to.1 - from.1];
    assert!(
        (card[0] - want[0]).abs() < 0.5 && (card[1] - want[1]).abs() < 0.5,
        "card at {card:?}, grabbed row corner would be at {want:?}"
    );
    assert!(rt.find("queue-drag-card").is_some(), "the card is in hand");
    assert!(rt.find(&format!("queue-gap-{anna}")).is_some(), "Anna's row opens a gap for the card");

    rt.key(rune::Key::Escape.into());
    rt.frame(1.0 / 60.0);
    rt.pointer_up(to.0, to.1);
    rt.frame(1.0 / 60.0);
    assert!(rt.state.queue_page.drag.is_none(), "Escape let go of the card");
    assert!(rt.find("queue-drag-card").is_none());
    assert!(rt.find(&format!("queue-gap-{anna}")).is_none(), "the gap closes");
    assert_eq!(rt.state.queue_page.toast.as_ref().map(|t| t.0.as_str()), Some(CANCELLED));
    assert!(!rt.state.busy && rt.state.queue_page.pending.is_none(), "nothing was sent");
    assert_eq!(waiting_names(&rt.state), ["Anna", "Bram", "Cas"]);
}

#[test]
fn opening_the_add_question_keeps_the_form_mounted() {
    let (mut rt, _db) = start(&[("Anna", "waiting")]);
    rt.update(|s, _| open_add(s, false));
    rt.frame(1.0 / 60.0);
    let layer = rt.find("add-layer").expect("the add layer");
    let form = rt.find("add-dialog").expect("the form");
    rt.update(|s, _| add_mut(s).confirm_close = true);
    rt.frame(1.0 / 60.0);
    assert!(rt.find("add-close-dialog").is_some(), "the question shows");
    assert_eq!(rt.find("add-layer"), Some(layer));
    assert_eq!(rt.find("add-dialog"), Some(form), "the form stays where it was");
}

#[test]
fn the_drop_gap_stays_open_while_the_card_is_over_its_row() {
    let (mut rt, _db) = start(&[("Anna", "waiting"), ("Bram", "waiting"), ("Cas", "warming_up")]);
    let (anna, bram) = (id_of(&rt.state, "Anna"), id_of(&rt.state, "Bram"));
    rt.frame(1.0 / 60.0);
    let row = rt.state.queue_page.rects[&format!("row-{bram}")];
    let (x, y) = (row[0] + 30.0, row[1] + row[3] / 2.0);
    rt.pointer_down(x, y);
    rt.frame(1.0 / 60.0);
    let mut opened = false;
    for step in 1..=18 {
        let at = y - 4.0 * step as f32;
        rt.pointer_move(x, at);
        // The coordinator's walk: 4 px every 16 ms, a 400 ms pause at each checkpoint.
        let pause = [3, 8, 13, 18].contains(&step);
        for _ in 0..if pause { 25 } else { 1 } {
            rt.frame(1.0 / 60.0);
        }
        let over = rt.state.queue_page.drag.as_ref().and_then(|g| g.over.clone());
        let gap = rt.find(&format!("queue-gap-{anna}")).is_some();
        if over == Some(Drop::Before(anna.clone())) {
            opened = true;
            assert!(gap, "{} px up: over Anna but no gap", 4 * step);
            if pause {
                // What is drawn, not only laid out: the gap is there and Anna sits below it.
                let els = rt.elements();
                let el = |k: String| els.iter().find(|e| e.key.as_deref() == Some(&k) && !e.exiting).cloned();
                let g = el(format!("queue-gap-{anna}")).expect("gap drawn");
                let a = el(format!("queue-row-{anna}")).expect("Anna drawn");
                assert!(g.rect[3] > 20.0 && g.opacity > 0.9, "{} px up: gap drawn as {:?}", 4 * step, g.rect);
                assert!((a.rect[1] - a.target[1]).abs() < 0.5 && a.rect[1] >= g.rect[1] + 20.0,
                    "{} px up: Anna drawn at {:?}, laid out at {:?}, gap {:?}", 4 * step, a.rect, a.target, g.rect);
            }
        } else if opened {
            let a = rt.state.queue_page.rects[&format!("row-{anna}")];
            assert!(at < a[1], "{} px up: over {over:?} while still on Anna's row {a:?}", 4 * step);
        }
    }
    assert!(opened, "the gap never opened");
    rt.pointer_up(x, y - 72.0);
    update(&mut rt, |s| waiting_names(s) == ["Bram", "Anna"] && !s.busy);
}
