//! Modal dialogs outside Wachtrij and Timing: a click next to the Lopersprofiel closes it (as the
//! reference's `closeOnBackdrop`), unsaved edits still ask first, Escape dismisses, and a
//! confirmation dismissed with Escape or a click next to it cancels.
use super::*;
use rune::{Env, Key, Runtime};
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
fn press_at(rt: &mut Runtime<State>, x: f32, y: f32) {
    rt.frame(1.0 / 60.0);
    rt.pointer_down(x, y);
    rt.pointer_up(x, y);
    rt.frame(1.0 / 60.0);
}
fn click(rt: &mut Runtime<State>, key: &str) {
    rt.frame(1.0 / 60.0);
    let (x, y) = rt
        .find(key)
        .unwrap_or_else(|| panic!("Missing UI control {key}"));
    press_at(rt, x, y);
}
fn escape(rt: &mut Runtime<State>) {
    rt.key(Key::Escape.into());
    rt.frame(1.0 / 60.0);
}
/// Next to the sheet, on the dimmed backdrop.
fn backdrop(rt: &mut Runtime<State>) {
    press_at(rt, 12.0, 540.0);
}

fn profile() -> (
    Runtime<State>,
    Arc<Mutex<crate::db::Db>>,
    String,
    crate::server::ServerHandle,
) {
    let mut db = crate::db::Db::open(std::path::Path::new(":memory:")).unwrap();
    let id = db
        .mutation(
            "runners.create",
            &json!({"name":"Modal loper","status":"waiting"}),
        )
        .unwrap()["id"]
        .as_str()
        .unwrap()
        .to_owned();
    let db = Arc::new(Mutex::new(db));
    let socket = std::net::TcpListener::bind(("127.0.0.1", 0)).unwrap();
    let port = socket.local_addr().unwrap().port();
    drop(socket);
    let host = crate::server::start(db.clone(), port).unwrap();
    let mut state = init_with_url(format!("http://127.0.0.1:{port}"));
    state.page = 8;
    state.admin_section = 1;
    let mut rt = Runtime::new(
        state,
        view,
        (1366.0, 1080.0),
        Env {
            system_dark: false,
            scale: 1.0,
        },
    );
    rt.frame(0.0);
    update(&mut rt, |s| s.connected && !s.busy);
    (rt, db, id, host)
}
fn open(rt: &mut Runtime<State>, id: &str) {
    let id = id.to_owned();
    rt.update_if(move |s, _| {
        s.send("runners.profile", json!({"id": id}));
        true
    });
    update(rt, |s| !s.busy && s.profile.is_some());
    rt.frame(0.2);
}

#[test]
fn a_click_next_to_the_profile_closes_it_and_a_click_inside_does_not() {
    let (mut rt, _db, id, _host) = profile();
    open(&mut rt, &id);
    let ([x, y, _, _], _) = rt.presented("profile-dialog").expect("profile sheet");
    press_at(&mut rt, x + 6.0, y + 6.0);
    assert!(
        rt.state.profile.is_some(),
        "a click on the sheet's own padding keeps it open"
    );
    backdrop(&mut rt);
    assert!(
        rt.state.profile.is_none(),
        "a click next to the sheet closes it"
    );
    open(&mut rt, &id);
    escape(&mut rt);
    assert!(rt.state.profile.is_none(), "Escape closes it");
}

#[test]
fn a_click_next_to_an_edited_profile_asks_first_and_keeps_the_edit() {
    let (mut rt, db, id, _host) = profile();
    open(&mut rt, &id);
    click(&mut rt, "profile-name");
    rt.paste(" X");
    rt.frame(0.2);
    backdrop(&mut rt);
    assert!(
        rt.find("profile-discard").is_some(),
        "unsaved edits ask before closing"
    );
    // A click next to the question goes back to editing with the edit kept: it asks again.
    backdrop(&mut rt);
    assert!(
        rt.state.profile.is_some() && rt.find("profile-discard").is_none(),
        "back to editing"
    );
    backdrop(&mut rt);
    assert!(
        rt.find("profile-discard").is_some(),
        "the edit is still there"
    );
    escape(&mut rt);
    assert!(
        rt.state.profile.is_some() && rt.find("profile-discard").is_none(),
        "back to editing"
    );
    assert_eq!(
        db.lock().unwrap().runner(&id).unwrap()["name"],
        "Modal loper"
    );
    escape(&mut rt);
    assert!(
        rt.find("profile-discard").is_some(),
        "Escape asks the same question"
    );
    click(&mut rt, "profile-discard");
    assert!(rt.state.profile.is_none());
    assert_eq!(
        db.lock().unwrap().runner(&id).unwrap()["name"],
        "Modal loper"
    );
}

#[test]
fn a_dismissed_beheer_confirmation_cancels() {
    let (mut rt, db, id, _host) = profile();
    open(&mut rt, &id);
    click(&mut rt, "profile-queue-action");
    assert!(rt.state.admin.confirm.is_some());
    escape(&mut rt);
    assert!(rt.state.admin.confirm.is_none(), "Escape cancels");
    assert!(rt.state.profile.is_some(), "and leaves the profile open");
    click(&mut rt, "profile-queue-action");
    backdrop(&mut rt);
    assert!(
        rt.state.admin.confirm.is_none(),
        "a click next to it cancels"
    );
    assert!(rt.state.profile.is_some(), "and leaves the profile open");
    for _ in 0..20 {
        rt.update_if(|state, tx| poll(state, 0.0, tx));
        rt.frame(1.0 / 60.0);
    }
    assert_eq!(db.lock().unwrap().runner(&id).unwrap()["status"], "waiting");
}

#[test]
fn a_click_next_to_an_open_beheer_select_closes_it() {
    let (mut rt, _db, _id, _host) = profile();
    click(&mut rt, "admin-runner-hours");
    assert!(rt.state.admin.select.is_some(), "the select opens");
    backdrop(&mut rt);
    assert!(
        rt.state.admin.select.is_none(),
        "a click next to the list closes it"
    );
    click(&mut rt, "admin-runner-hours");
    escape(&mut rt);
    assert!(rt.state.admin.select.is_none(), "Escape closes it");
}

#[test]
fn escape_closes_only_the_topmost_layer() {
    let (mut rt, _db, id, _host) = profile();
    open(&mut rt, &id);
    let rid = id.clone();
    rt.update_if(move |s, _| {
        s.confirm = Some(Command {
            screen: String::new(),
            method: "runners.delete".into(),
            input: json!({"id": rid}),
        });
        true
    });
    rt.frame(0.2);
    assert!(rt.find("confirmation").is_some(), "the question shows");
    assert!(rt.find("profile-dialog").is_some(), "over the profile, which stays open under it");
    escape(&mut rt);
    assert!(rt.state.confirm.is_none(), "Escape closes the question");
    assert!(rt.state.profile.is_some(), "and only the question");
    rt.frame(0.2);
    click(&mut rt, "profile-queue-action");
    assert!(rt.state.admin.confirm.is_some());
    escape(&mut rt);
    assert!(rt.state.admin.confirm.is_none() && rt.state.profile.is_some(), "the Beheer question too");
    escape(&mut rt);
    assert!(rt.state.profile.is_none(), "the next Escape closes the profile");
}
