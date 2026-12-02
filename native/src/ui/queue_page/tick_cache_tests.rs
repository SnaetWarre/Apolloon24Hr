use super::*;
use rune::{Env, Runtime};

fn state() -> State {
    let mut s = init_with_url("http://127.0.0.1:0".into());
    s.page = 1;
    s.connected = true;
    s.clock = 0;
    s.snapshot = json!({"runners":[
        {"id":"a","name":"Alpha","runnerNumber":"1","status":"waiting","statusSince":0,"queueIndex":0,"lapCount":3,"estimatedPace":"1:10"},
        {"id":"b","name":"Beta","runnerNumber":"2","status":"warming_up","statusSince":0},
        {"id":"c","name":"Gamma","status":"registered"}
    ]});
    s.queue_page.registrations = json!({"c":{"availableHours":["00-12u","12-24u"],"phone":"0123456789"}});
    s
}

fn full(s: &State, _: &mut Cx<State>) -> El {
    col().key("queue-page").pb(24.0)
        .child(board(s))
        .child(available_now(s).mt(12.0))
}

fn runtime(s: State, view: fn(&State, &mut Cx<State>) -> El) -> Runtime<State> {
    Runtime::new(s, view, (1366.0, 1080.0), Env { system_dark: false, scale: 1.0 })
}

fn output(rt: &mut Runtime<State>) -> Vec<u8> {
    for _ in 0..3 { rt.frame(1.0); }
    serde_json::to_vec(&rt.elements().iter().map(|e| json!([
        e.key,e.role,e.label,e.text,e.target,format!("{:?}",e.fill),format!("{:?}",e.text_color)
    ])).collect::<Vec<_>>()).unwrap()
}

#[test]
fn ticks_cards_orders_and_boundaries_match_full_rebuild_byte_for_byte() {
    let edits: Vec<fn(&mut State)> = vec![
        |s| s.clock = 59_999,
        |s| s.clock = 60_000,
        |s| s.clock = 599_999,
        |s| s.clock = 600_000,
        |s| s.clock = 3_599_999,
        |s| s.clock = 3_600_000,
        |s| { s.snapshot["runners"][0]["name"] = json!("Changed"); s.snapshot["runners"][0]["labels"] = json!([{"name":"Team","color":"#ffffff"}]); },
        |s| { s.snapshot["runners"][1]["status"] = json!("waiting"); s.snapshot["runners"][1]["queueIndex"] = json!(-1); },
        |s| { s.snapshot["runners"].as_array_mut().unwrap().swap(0, 1); s.queue_page.filter = TextEdit::new("Alpha"); },
        |s| { s.queue_page.filter = TextEdit::new(""); s.dark = !s.dark; s.connected = false; },
        |s| { s.snapshot["runners"][0]["status"] = json!("ran"); s.queue_page.ran_open = true; },
        |s| s.clock = 35_999_999,
        |s| s.clock = 36_000_000,
        |s| { s.clock += 3_600_000; s.queue_page.available_search = TextEdit::new("Gamma"); },
        |s| s.snapshot = json!({"error":"unavailable"}),
        |s| s.snapshot = Value::Null,
    ];
    let mut cached = runtime(state(), |s, _| page(s));
    assert_eq!(output(&mut cached), output(&mut runtime(state(), full)));
    for (at, edit) in edits.iter().enumerate() {
        cached.update(|s, _| { edit(s); crate::ui::live_clock::publish(s); });
        let mut fresh = state();
        for edit in &edits[..=at] { edit(&mut fresh); }
        let actual: Vec<Value> = serde_json::from_slice(&output(&mut cached)).unwrap();
        let expected: Vec<Value> = serde_json::from_slice(&output(&mut runtime(fresh, full))).unwrap();
        assert_eq!(actual.len(), expected.len(), "edit {at}");
        for (index, (a, b)) in actual.iter().zip(&expected).enumerate() {
            assert_eq!(a, b, "edit {at}, element {index}");
        }
    }
}

#[test]
fn unchanged_ticks_reuse_queue_order_and_data_changes_replace_it() {
    let mut s = state();
    let positions = board_data(&s).positions;
    for now in [100, 999, 1000, 59_999, 60_000, 600_000] {
        s.clock = now;
        assert!(std::rc::Rc::ptr_eq(&positions, &board_data(&s).positions));
    }
    s.snapshot["runners"][0]["name"] = json!("Changed");
    assert!(!std::rc::Rc::ptr_eq(&positions, &board_data(&s).positions));
    s.snapshot = Value::Null;
    assert!(board_data(&s).positions.is_empty());
}

#[test]
fn only_mounted_intersecting_queue_rows_supply_clock_deadlines() {
    let mut s = state();
    let runner = s.snapshot["runners"][0].clone();
    assert!(tick_cache::clock_visible(&s, &runner), "first layout is conservative");
    s.queue_page.rects.insert("lane-waiting".into(), [100.0, 200.0, 400.0, 300.0]);
    for rect in [[110.0, 250.0, 380.0, 53.0], [110.0, 490.0, 380.0, 53.0]] {
        s.queue_page.rects.insert("row-a".into(), rect);
        assert!(tick_cache::clock_visible(&s, &runner));
    }
    for rect in [[110.0, 500.0, 380.0, 53.0], [110.0, 140.0, 380.0, 53.0], [501.0, 250.0, 380.0, 53.0]] {
        s.queue_page.rects.insert("row-a".into(), rect);
        assert!(!tick_cache::clock_visible(&s, &runner));
    }
    s.queue_page.filter = TextEdit::new("no matching runner");
    assert!(board_data(&s).waiting.is_empty());
    assert!(board_data(&s).warming.is_empty());
    s.snapshot = Value::Null;
    assert!(board_data(&s).waiting.is_empty());
}

thread_local! { static VIEWS: std::cell::Cell<u32> = const { std::cell::Cell::new(0) }; }
fn counted(s: &State, cx: &mut Cx<State>) -> El {
    VIEWS.with(|v| v.set(v.get() + 1));
    crate::ui::view(s, cx)
}

#[test]
fn the_card_in_hand_follows_the_pointer_without_a_rebuild() {
    let mut s = state();
    s.fixture = true;
    let mut rt = runtime(s, counted);
    for _ in 0..3 { rt.frame(1.0 / 60.0); }
    let (x, y) = rt.find("queue-handle-a").expect("handle");
    rt.pointer_down(x, y);
    rt.frame(1.0 / 60.0);
    rt.pointer_move(x + 1.0, y + 12.0);
    rt.frame(1.0 / 60.0);
    rt.frame(1.0 / 60.0);
    let first = rt.find("queue-drag-card").expect("the card in hand");
    let before = VIEWS.with(|v| v.get());
    for step in 1..=5 {
        rt.pointer_move(x + 1.0 + step as f32, y + 12.0 + step as f32);
        rt.frame(1.0 / 60.0);
    }
    let last = rt.find("queue-drag-card").expect("the card in hand");
    assert_eq!(VIEWS.with(|v| v.get()), before, "moving over the same spot rebuilds nothing");
    assert!(rt.live_only_warnings().is_empty(), "{:?}", rt.live_only_warnings());
    assert!((last.0 - first.0 - 5.0).abs() < 0.5 && (last.1 - first.1 - 5.0).abs() < 0.5, "{first:?} -> {last:?}");
}

#[test]
fn a_runner_drags_from_the_name_as_well_as_the_handle() {
    let mut s = state();
    s.fixture = true;
    let mut rt = runtime(s, crate::ui::view);
    for _ in 0..3 { rt.frame(1.0 / 60.0); }
    let (x, y) = rt.find("queue-identity-a").expect("name");
    rt.pointer_down(x, y);
    rt.frame(1.0 / 60.0);
    rt.pointer_move(x + 1.0, y + 12.0);
    rt.frame(1.0 / 60.0);
    assert!(rt.find("queue-drag-card").is_some(), "dragging the name picks the runner up");
    rt.pointer_up(x + 1.0, y + 12.0);
    rt.frame(1.0 / 60.0);
    assert!(rt.find("queue-drag-card").is_none());
}

#[test]
fn a_press_that_moves_too_far_for_a_click_picks_the_runner_up() {
    let mut s = state();
    s.fixture = true;
    let mut rt = runtime(s, crate::ui::view);
    for _ in 0..3 { rt.frame(1.0 / 60.0); }
    let (x, y) = rt.find("queue-identity-a").expect("name");
    rt.pointer_down(x, y);
    rt.frame(1.0 / 60.0);
    rt.pointer_move(x + 3.0, y + 3.0);
    rt.frame(1.0 / 60.0);
    assert!(rt.find("queue-drag-card").is_none(), "a press inside the click slop stays a click");
    rt.pointer_move(x + 5.0, y);
    rt.frame(1.0 / 60.0);
    assert!(rt.find("queue-drag-card").is_some(), "a press past the click slop is a drag");
    rt.pointer_up(x + 5.0, y);
    rt.frame(1.0 / 60.0);
}

#[test]
fn runner_rows_span_their_whole_lane() {
    let mut rt = runtime(state(), full);
    for _ in 0..3 { rt.frame(1.0); }
    let rect = |key: &str| rt.elements().into_iter().find(|e| e.key.as_deref() == Some(key)).map(|e| e.rect).expect(key);
    for (row, rows) in [("queue-row-a", "lane-rows-waiting"), ("queue-row-b", "lane-rows-warming_up")] {
        let (row, rows) = (rect(row), rect(rows));
        assert!((row[0] - rows[0]).abs() < 0.5 && (row[2] - rows[2]).abs() < 0.5, "{row:?} inside {rows:?}");
    }
}
