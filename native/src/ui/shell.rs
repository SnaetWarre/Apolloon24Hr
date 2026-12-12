//! Operator shell from src/components/Sidebar.tsx, PageHeader.tsx and ThemeSwitch.tsx
//! (styles: src/styles/shell.css), plus the operator theme choice (src/app/theme.ts).
use super::*;
use std::cell::{Cell, RefCell};
use std::collections::HashMap;

/// localStorage key and values shared with the React renderer.
pub(super) const THEME_KEY: &str = "apolloon.theme";

// ---------- Theme persistence ----------

/// The stored choice, else the system preference (browser) or dark (desktop default).
pub(super) fn initial_dark() -> bool {
    if cfg!(test) {
        return true;
    }
    #[cfg(target_arch = "wasm32")]
    {
        let window = web_sys::window();
        let stored = window
            .as_ref()
            .and_then(|w| w.local_storage().ok().flatten())
            .and_then(|s| s.get_item(THEME_KEY).ok().flatten());
        match stored.as_deref() {
            Some("light") => return false,
            Some("dark") => return true,
            _ => {}
        }
        return window
            .and_then(|w| w.match_media("(prefers-color-scheme: dark)").ok().flatten())
            .is_some_and(|m| m.matches());
    }
    #[cfg(not(target_arch = "wasm32"))]
    {
        match std::env::var("APOLLOON_NATIVE_THEME")
            .ok()
            .or_else(|| theme_file().and_then(|p| std::fs::read_to_string(p).ok()))
        {
            Some(v) if v.trim() == "light" => false,
            _ => true,
        }
    }
}

#[cfg(not(target_arch = "wasm32"))]
fn theme_file() -> Option<std::path::PathBuf> {
    if let Some(p) = std::env::var_os("APOLLOON_NATIVE_THEME_FILE") {
        return Some(p.into());
    }
    let base = std::env::var_os("XDG_CONFIG_HOME")
        .map(std::path::PathBuf::from)
        .or_else(|| std::env::var_os("APPDATA").map(std::path::PathBuf::from))
        .or_else(|| std::env::var_os("HOME").map(|h| std::path::Path::new(&h).join(".config")))?;
    Some(base.join("apolloon").join(THEME_KEY))
}

pub(super) fn set_dark(s: &mut State, dark: bool) {
    s.dark = dark;
    if cfg!(test) || s.fixture {
        return;
    }
    let value = if dark { "dark" } else { "light" };
    #[cfg(target_arch = "wasm32")]
    if let Some(storage) = web_sys::window().and_then(|w| w.local_storage().ok().flatten()) {
        let _ = storage.set_item(THEME_KEY, value);
    }
    #[cfg(not(target_arch = "wasm32"))]
    if let Some(path) = theme_file() {
        if let Some(dir) = path.parent() {
            let _ = std::fs::create_dir_all(dir);
        }
        let _ = std::fs::write(path, value);
    }
}

// ---------- Icons (geometry from src/components/Icon.tsx and ThemeSwitch.tsx) ----------

const ICONS: [(&str, &str); 9] = [
    (
        "panelLeft",
        r#"<rect x="3" y="3" width="18" height="18" rx="2"/><path d="M9 3v18"/>"#,
    ),
    (
        "copy",
        r#"<rect x="9" y="9" width="12" height="12" rx="2"/><path d="M5 15H4a2 2 0 0 1-2-2V4a2 2 0 0 1 2-2h9a2 2 0 0 1 2 2v1"/>"#,
    ),
    ("upload", r#"<path d="M12 16V4m-5 5 5-5 5 5M4 16v4h16v-4"/>"#),
    ("link", r#"<path d="M10 13a5 5 0 0 0 7.5.5l3-3a5 5 0 0 0-7-7L12 5m2 6a5 5 0 0 0-7.5-.5l-3 3a5 5 0 0 0 7 7L12 19"/>"#),
    ("check", r#"<path d="M20 6 9 17l-5-5"/>"#),
    ("arrowRight", r#"<path d="M5 12h14m-6-6 6 6-6 6"/>"#),
    (
        "sun",
        r#"<circle cx="12" cy="12" r="4"/><path d="M12 2.5v2M12 19.5v2M4.6 4.6l1.4 1.4M18 18l1.4 1.4M2.5 12h2M19.5 12h2M4.6 19.4 6 18M18 6l1.4-1.4"/>"#,
    ),
    (
        "moon",
        r#"<path d="M20 14.5A8 8 0 0 1 9.5 4a8 8 0 1 0 10.5 10.5Z"/>"#,
    ),
    (
        "download",
        r#"<path d="M12 3v12m0 0-4-4m4 4 4-4M4 21h16"/>"#,
    ),
];
/// Ink tones an icon is drawn in: 0 ink, 1 ink-2, 2 ink-3.
const INKS: [[&str; 3]; 2] = [
    ["#18181B", "#52525B", "#71717A"],
    ["#ECECEC", "#A3A3A3", "#8B8B8B"],
];

thread_local! {
    static ICON_CACHE: RefCell<HashMap<(&'static str, bool, usize), rune::Image>> = RefCell::new(HashMap::new());
    static COPIED: Cell<(u8, i64)> = const { Cell::new((0, i64::MIN / 2)) };
}

pub(super) fn load_icons(cache: &rune::ImageCache) {
    ICON_CACHE.with(|icons| {
        let mut icons = icons.borrow_mut();
        for (name, body) in ICONS {
            for dark in [false, true] {
                for (tone, color) in INKS[usize::from(dark)].iter().enumerate() {
                    let svg = format!(
                        r#"<svg xmlns="http://www.w3.org/2000/svg" width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="{color}" stroke-width="1.75" stroke-linecap="round" stroke-linejoin="round">{body}</svg>"#
                    );
                    icons.insert((name, dark, tone), cache.svg(svg.into_bytes(), 18.0, 3.0));
                }
            }
        }
    });
}

pub(super) fn icon(name: &'static str, dark: bool, tone: usize, size: f32) -> El {
    let el = rune::el().size(size, size);
    match ICON_CACHE.with(|i| i.borrow().get(&(name, dark, tone)).cloned()) {
        Some(image) => el.pixels(image.pixels()),
        None => el,
    }
}

fn copied(which: u8, s: &State) -> bool {
    let (w, at) = COPIED.with(Cell::get);
    w == which && s.clock - at < 1600
}

pub(super) fn clocks(s: &State, clock: &mut clock::Sample) {
    if s.snapshot["race"]["raceFinishedAt"].is_null() {
        if let Some(start) = s.snapshot["race"]["raceStartedAt"].as_i64() {
            clock.value(race_time(s).len());
            clock.live_bucket(start, 1000);
        }
    }
    let (_, at) = COPIED.with(Cell::get);
    clock.until(at + 1600);
    if let Some(status) = system_status(s) {
        clock.value(status.title);
        clock.value(status.detail);
    }
}
fn copy_host(which: u8) -> impl Fn(&mut State, &mut Tx) {
    move |s: &mut State, tx: &mut Tx| {
        if let Some(url) = s.snapshot["host"]["url"].as_str() {
            tx.copy(url);
            COPIED.with(|c| c.set((which, s.clock)));
        }
    }
}

// ---------- System status (src/lib/systemStatus.ts) ----------

#[derive(Clone, Copy, PartialEq, Debug)]
pub(super) enum Tone {
    Healthy,
    Warning,
    Error,
}
pub(super) struct SystemStatus {
    pub tone: Tone,
    pub title: &'static str,
    pub detail: String,
}

fn format_age(created: i64, now: i64) -> String {
    let minutes = ((now - created) / 60_000).max(0);
    match minutes {
        0 => "minder dan een minuut geleden".into(),
        1 => "1 minuut geleden".into(),
        2..=59 => format!("{minutes} minuten geleden"),
        _ if minutes / 60 == 1 => "1 uur geleden".into(),
        _ => format!("{} uur geleden", minutes / 60),
    }
}

/// None while the first status has not arrived (the row keeps its place).
pub(super) fn system_status(s: &State) -> Option<SystemStatus> {
    let b = &s.recovery["status"];
    if b.is_null() {
        if !s.connected && s.recovery.is_null() && s.snapshot.is_null() {
            return None;
        }
        if !s.connected {
            return Some(SystemStatus {
                tone: Tone::Error,
                title: "Serververbinding controleren",
                detail: "De systeemstatus kon niet worden vernieuwd".into(),
            });
        }
        return None;
    }
    let enabled = b["enabled"] == true;
    let interval = b["intervalMs"].as_i64().unwrap_or(300_000);
    let latest = b["latest"]["createdAt"].as_i64();
    let overdue = enabled && latest.is_none_or(|t| s.clock - t > interval * 3);
    let error = !b["lastError"].is_null() && b["lastError"] != false;
    let disk_low = b["diskLow"] == true;
    if !enabled || error || disk_low || overdue {
        return Some(SystemStatus {
            tone: if disk_low || error {
                Tone::Error
            } else {
                Tone::Warning
            },
            title: "Backup controleren",
            detail: if error {
                "Laatste backup is mislukt"
            } else if disk_low {
                "Vrije opslag zit onder de veiligheidsgrens"
            } else if !enabled {
                "Automatische backups zijn uitgeschakeld"
            } else {
                "Geen recente herstelbackup"
            }
            .into(),
        });
    }
    Some(SystemStatus {
        tone: Tone::Healthy,
        title: "Lokale opslag gezond",
        detail: latest
            .map(|t| format!("Backup {}", format_age(t, s.clock)))
            .unwrap_or_else(|| "Backupservice is actief".into()),
    })
}

pub(super) fn tone_colors(tone: Tone, dark: bool) -> (rune::Color, rune::Color, rune::Color) {
    let c = tok::tones(dark);
    match tone {
        Tone::Healthy => (c.go, c.go_wash, c.go_line),
        Tone::Warning => (c.warn, c.warn_wash, c.warn_line),
        Tone::Error => (c.stop, c.stop_wash, c.stop_line),
    }
}

/// The 7px status dot.
pub(super) fn dot(color: rune::Color) -> El {
    rune::el().size(7.0, 7.0).radius(3.5).fill(color)
}

// ---------- Sidebar ----------

const GROUPS: [(Option<&str>, &[usize]); 5] = [
    (None, &[0]),
    (Some("Wedstrijd"), &[1, 2]),
    (Some("Opvolgen"), &[3, 4]),
    (Some("Publieksschermen"), &[5, 6, 7]),
    (Some("Systeem"), &[8]),
];

const SIDEBAR_EXPANDED_W: f32 = 224.0;
const SIDEBAR_COLLAPSED_W: f32 = 60.0;
/// Leading margin of macOS's close button in window points (`Titlebar::mac_chrome`).
const MAC_TRAFFIC_LIGHTS_X: f32 = 16.0;

/// Collapsed sidebar width in view points. When macOS draws its traffic lights over the sidebar
/// (`traffic_lights_inset > 0.0`), mirror their leading margin on the trailing edge so the zoom
/// button stays clear of the content panel and the icon column centers under the middle button.
pub(super) fn collapsed_sidebar_width(traffic_lights_inset: f32, zoom: f32) -> f32 {
    if traffic_lights_inset > 0.0 {
        let margin = MAC_TRAFFIC_LIGHTS_X / zoom.max(0.5);
        (traffic_lights_inset + margin).max(SIDEBAR_COLLAPSED_W)
    } else {
        SIDEBAR_COLLAPSED_W
    }
}

/// Size of the collapsed rail's controls in view points.
#[derive(Clone, Copy, Debug, PartialEq)]
pub(super) struct Rail {
    pub item_w: f32,
    pub item_h: f32,
    pub icon: f32,
}

/// Collapsed rail controls. Under macOS's traffic lights they span the same width as the three
/// buttons, with larger icons, so the wider rail and its icons read as one column.
pub(super) fn rail(traffic_lights_inset: f32, zoom: f32) -> Rail {
    if traffic_lights_inset > 0.0 {
        let lights_w = traffic_lights_inset - MAC_TRAFFIC_LIGHTS_X / zoom.max(0.5);
        let item_w = lights_w.clamp(40.0, 60.0);
        Rail {
            item_w,
            item_h: if item_w >= 52.0 { 44.0 } else { 38.0 },
            icon: if item_w >= 52.0 { 24.0 } else { 21.0 },
        }
    } else {
        Rail {
            item_w: 40.0,
            item_h: 32.0,
            icon: 18.0,
        }
    }
}

/// Top padding for the sidebar in view points, keeping the top control clear of macOS's traffic
/// lights at any operator zoom.
pub(super) fn sidebar_top_padding(traffic_lights_inset: f32, zoom: f32) -> f32 {
    if traffic_lights_inset > 0.0 {
        (44.0 / zoom.max(0.5)).max(44.0)
    } else {
        18.0
    }
}

/// `traffic_lights_inset`: trailing edge of macOS's window buttons in view points, or 0 when
/// no traffic lights sit over the sidebar (full screen or other platforms).
pub(super) fn sidebar(s: &State, traffic_lights_inset: f32, zoom: f32) -> El {
    let c = tok::tones(s.dark);
    let collapsed = s.collapsed;
    let rail = rail(traffic_lights_inset, zoom);
    let toggle_label = if collapsed {
        "Zijbalk uitklappen"
    } else {
        "Zijbalk inklappen"
    };
    let toggle = row()
        .key("collapse")
        .role("button")
        .label(toggle_label)
        .expanded(!collapsed)
        .focusable(true)
        .press_on_return()
        .size(
            if collapsed { rail.item_w } else { 28.0 },
            if collapsed { rail.item_h } else { 28.0 },
        )
        .center()
        .radius(if collapsed { 8.0 } else { 6.0 })
        .hover(c.surface3)
        .press_brightness(0.95)
        .help(toggle_label)
        .help_keys([if cfg!(target_os = "macos") { rune::HelpKey::cmd() } else { rune::HelpKey::text("Ctrl") }, rune::HelpKey::text("B")])
        .help_side(if collapsed { rune::Side::Right } else { rune::Side::Bottom })
        .on_press(|s: &mut State, tx: &mut Tx| {
            s.collapsed = !s.collapsed;
            leave_keys_to_timing(tx);
        })
        .child(icon(
            "panelLeft",
            s.dark,
            2,
            if collapsed { rail.icon } else { 18.0 },
        ));
    let top = if collapsed {
        col().items_center().child(toggle)
    } else {
        row()
            .h(32.0)
            .center_y()
            .justify_between()
            .child(
                row()
                    .key("brand")
                    .role("link")
                    .label("Apolloon, naar het overzicht")
                    .focusable(true)
                    .press_on_return()
                    .h(32.0)
                    .px(8.0)
                    .center_y()
                    .radius(6.0)
                    .on_press(|s: &mut State, tx: &mut Tx| {
                        tx.instant();
                        s.page = 0;
                        s.confirm = None;
                        leave_keys_to_timing(tx);
                    })
                    .child(match s.icons.get(27 + usize::from(s.dark)) {
                        Some(image) => rune::el()
                            .size(92.0, 28.0)
                            .pixels_fit(image.pixels(), rune::SurfaceFit::Fit),
                        None => label("Apolloon", s.dark),
                    }),
            )
            .child(toggle)
    };
    let mut nav = col().gap(14.0).label("Hoofdnavigatie").role("navigation");
    if collapsed {
        nav = nav.items_center();
    }
    for (title, pages) in GROUPS {
        // Groups are told apart by space alone, as in Hex; the titles stay for screen readers.
        let mut group = col().gap(2.0);
        if let Some(title) = title {
            group = group.label(title).role("group");
        }
        for &i in pages {
            group = group.child(nav_link(s, i, rail));
        }
        nav = nav.child(group);
    }
    let mut side = col()
        .w(if collapsed {
            collapsed_sidebar_width(traffic_lights_inset, zoom)
        } else {
            SIDEBAR_EXPANDED_W
        })
        .h_full()
        .pt(sidebar_top_padding(traffic_lights_inset, zoom))
        .pb(14.0)
        .px(if collapsed { 8.0 } else { 12.0 })
        .gap(18.0)
        .scroll(ScrollSpec {
            stick_bottom: false,
        })
        .child(top)
        .child(nav)
        .child(col().grow(1.0).gap(0.0));
    if collapsed {
        side = side.items_center();
    }
    side.child(footer(s, rail))
}

/// A click leaves nothing focused, so Space and Enter go on to clock the handoff instead of
/// pressing the clicked control again. A control reached by keyboard keeps its focus.
pub(super) fn leave_keys_to_timing(tx: &mut Tx) {
    if !tx.by_keys() {
        tx.blur();
    }
}

fn nav_link(s: &State, i: usize, rail: Rail) -> El {
    let t = tok::theme(s.dark);
    let c = tok::tones(s.dark);
    let current = s.page == i;
    let mut link = row()
        .key(format!("nav-{i}"))
        .role("link")
        .label(PAGES[i])
        .focusable(true)
        .press_on_return()
        .h(32.0)
        .px(if s.collapsed { 0.0 } else { 10.0 })
        .gap(10.0)
        .center_y()
        .radius(6.0)
        .hover(if s.dark { c.surface2 } else { c.surface3 })
        .press_brightness(0.95)
        .on_press(move |s: &mut State, tx: &mut Tx| {
            tx.instant();
            s.page = i;
            s.confirm = None;
            leave_keys_to_timing(tx);
        });
    if s.collapsed {
        // The rail shows only icons: the page's name comes up beside it on hover.
        link = link.w(rail.item_w).h(rail.item_h).radius(8.0).center().help(PAGES[i]).help_side(rune::Side::Right);
    }
    // On the light window a white pill shows the page, as in Hex's light theme.
    if current {
        let on = if s.dark { c.surface3 } else { t.bg };
        link = link.fill(on).hover(on);
    }
    let image = i * 3 + if current { 2 } else { usize::from(s.dark) };
    if let Some(img) = s.icons.get(image) {
        let size = if s.collapsed { rail.icon } else { 18.0 };
        link = link.child(rune::el().size(size, size).pixels(img.pixels()));
    }
    if !s.collapsed {
        link =
            link.child(
                text(PAGES[i])
                    .font(tok::NAV)
                    .color(if current { t.text } else { c.ink2 }),
            );
    }
    link
}

fn sidebar_row(key: &str) -> El {
    row()
        .key(key.to_string())
        .min_w(0.0)
        .h(28.0)
        .px(8.0)
        .gap(8.0)
        .center_y()
        .radius(6.0)
}

fn footer(s: &State, rail: Rail) -> El {
    let t = tok::theme(s.dark);
    let c = tok::tones(s.dark);
    let mut footer = col().gap(2.0).pt(12.0);
    if s.collapsed {
        footer = footer.w_full().items_center();
    } else {
        footer = footer.w_full();
    }
    // System status: quiet when healthy, a coloured card with the reason otherwise.
    let status = system_status(s);
    let (title, detail, tone) = match &status {
        Some(st) => (
            if st.tone == Tone::Healthy {
                "Systeem in orde"
            } else {
                st.title
            },
            st.detail.clone(),
            Some(st.tone),
        ),
        None => ("Status laden…", String::new(), None),
    };
    let (dot_color, wash, line) = match tone {
        Some(tone) => tone_colors(tone, s.dark),
        None => (c.ink3, t.bg, t.bg),
    };
    let mut card = row()
        .key("system-status")
        .role(if tone == Some(Tone::Error) {
            "alert"
        } else {
            "link"
        })
        .label(if let Some(st) = &status {
            format!("{}: {}. Open Beheer voor details.", title, st.detail)
        } else {
            title.to_string()
        })
        .focusable(status.is_some())
        .press_on_return()
        .items_start()
        .gap(8.0)
        .py(6.0)
        .radius(6.0)
        .border(1.0, rune::Color::TRANSPARENT)
        .child(dot(dot_color).mt(if s.collapsed { 0.0 } else { 6.0 }));
    if s.collapsed {
        card = card.w(rail.item_w).py(8.0).center();
    } else {
        card = card.px(8.0).w_full();
    }
    if status.is_some() {
        card = card.on_press(|s: &mut State, tx: &mut Tx| {
            tx.instant();
            s.page = 8;
            s.confirm = None;
        });
    }
    let alarming = matches!(tone, Some(Tone::Warning | Tone::Error));
    if alarming {
        card = card.fill(wash).border(1.0, line).mb(4.0).pb(8.0);
    } else if status.is_some() {
        card = card.hover(c.surface3);
    }
    if !s.collapsed {
        let mut words = col().min_w(0.0).grow(1.0).child(
            text(title)
                .font(
                    rune::TextStyle::new(12.5, if status.is_some() { 500.0 } else { 400.0 })
                        .lh(18.75),
                )
                .color(if status.is_some() { t.text } else { c.ink3 }),
        );
        if alarming {
            words = words.child(
                text(detail)
                    .font(rune::TextStyle::new(12.5, 400.0).features("'tnum' 1").lh(18.75))
                    .color(c.ink2)
                    .wrap()
                    .min_w(0.0),
            );
        }
        card = card.child(words);
    }
    footer = footer.child(card);
    if !s.collapsed {
        let race = &s.snapshot["race"];
        let value = if race["raceStartedAt"].is_null() {
            "Niet gestart".to_string()
        } else if !race["raceFinishedAt"].is_null() {
            "Afgesloten".to_string()
        } else {
            race_time(s)
        };
        footer = footer.child(
            sidebar_row("race-clock")
                .child(
                    text("Race")
                        .font(type_::LABEL_REGULAR)
                        .color(c.ink3)
                        .grow(1.0),
                )
                .child(
                    if race["raceStartedAt"].is_null() || !race["raceFinishedAt"].is_null() {
                        text(value)
                    } else {
                        super::live_clock::race(s, value)
                    }
                    .font(type_::LABEL_REGULAR.features("'tnum' 1"))
                    .color(c.ink2),
                ),
        );
        if let Some(url) = s.snapshot["host"]["url"].as_str() {
            let shown = url
                .trim_start_matches("http://")
                .trim_start_matches("https://")
                .to_string();
            let done = copied(1, s);
            footer = footer.child(
                sidebar_row("host-address")
                    .role("button")
                    .label(format!("Adres voor andere laptops kopiëren: {shown}"))
                    .focusable(true)
                    .press_on_return()
                    .hover(c.surface3)
                    .on_press(copy_host(1))
                    .child(
                        text(if done {
                            "Gekopieerd".to_string()
                        } else {
                            shown
                        })
                        .font(type_::LABEL_REGULAR)
                        .color(c.ink2)
                        .truncate()
                        .min_w(0.0)
                        .grow(1.0),
                    )
                    .child(icon(if done { "check" } else { "copy" }, s.dark, 2, 14.0)),
            );
        }
    }
    footer.child(theme_switch(s, rail))
}

fn theme_switch(s: &State, rail: Rail) -> El {
    let t = tok::theme(s.dark);
    let c = tok::tones(s.dark);
    let mut group = if s.collapsed {
        col().w(rail.item_w.max(36.0))
    } else {
        row().w_full()
    }
    .key("theme")
    .role("radiogroup")
    .label("Thema")
    .mt(8.0)
    .gap(if s.collapsed { 2.0 } else { 0.0 })
    .padding(2.0)
    .radius(6.0)
    .border(1.0, t.card_border)
    .fill(c.surface2);
    for (dark, name, glyph) in [(false, "Licht", "sun"), (true, "Donker", "moon")] {
        let checked = s.dark == dark;
        let mut option = row()
            .key(format!("theme-{}", if dark { "dark" } else { "light" }))
            .role("radio")
            .label(name)
            .checked(checked)
            .focusable(checked)
            .press_on_return()
            .grow(1.0)
            .h(26.0)
            .center()
            .radius(5.0)
            .on_press(move |s: &mut State| set_dark(s, dark))
            .child(icon(glyph, s.dark, if checked { 0 } else { 2 }, 14.0));
        if checked {
            option = option.fill(t.card).border(1.0, c.line2);
        }
        group = group.child(option);
    }
    group
}

// ---------- Page header ----------

/// Context next to the title (`PageHeader` meta). Pages without one return None.
pub(super) fn header_meta(s: &State) -> Option<El> {
    let c = tok::tones(s.dark);
    let meta = |v: &str| Some(text(v.to_string()).font(type_::BODY).color(c.ink3));
    match s.page {
        0 if super::overview::show_welcome(s) => meta("Nog niet ingesteld"),
        3 => Some(super::analysis_page::header_meta(s)),
        2 => Some(
            text(format!("Rondes in de race: {}", super::timing_page::race_lap_total(s)))
                .font(rune::TextStyle::new(12.5, 400.0).features("'tnum' 1"))
                .color(c.ink3),
        ),
        4 => Some(header_tag(
            &if s.history["laps"].is_null() {
                "Live data laden".to_string()
            } else {
                format!("{} rondes live gekoppeld", laps(s).len())
            },
            false,
            true,
            s.dark,
        )),
        _ => None,
    }
}

/// `.header-tag`: a 22px pill (12px medium); `partial` is the amber variant, `live` adds the go dot.
pub(super) fn header_tag(value: &str, partial: bool, live: bool, dark: bool) -> El {
    let t = tok::theme(dark);
    let c = tok::tones(dark);
    let (fill, line, ink) = if partial {
        (c.warn_wash, c.warn_line, c.warn_ink)
    } else {
        (t.card, t.card_border, c.ink2)
    };
    let mut tag = row()
        .role("status")
        .h(22.0)
        .px(8.0)
        .gap(6.0)
        .center_y()
        .radius(11.0)
        .fill(fill)
        .border(1.0, line);
    if live {
        tag = tag.child(dot(c.go));
    }
    tag.child(
        text(value.to_string())
            .font(rune::TextStyle::new(12.0, 500.0).features("'tnum' 1"))
            .color(ink),
    )
}

/// Buttons on the right of the header (`PageHeader` actions). Page modules add theirs here.
pub(super) fn header_actions(s: &State) -> Vec<El> {
    match s.page {
        0 if !super::overview::show_welcome(s) && !s.snapshot["host"]["url"].is_null() => {
            let done = copied(2, s);
            vec![
                header_button(
                    "copy-address",
                    if done {
                        "Gekopieerd"
                    } else {
                        "Adres voor andere laptop kopiëren"
                    },
                    Some(if done { "check" } else { "copy" }),
                    s.dark,
                )
                .label("Adres voor andere laptop kopiëren")
                .on_press(copy_host(2)),
            ]
        }
        1 => super::queue_page::header_actions(s),
        2 => super::timing_page::header_actions(s),
        3 => super::analysis_page::header_actions(s),
        _ => Vec::new(),
    }
}

/// A page-header button: 34 high like every header control, 13px medium label, optional 15px leading icon.
pub(super) fn header_button(key: &str, label: &str, glyph: Option<&'static str>, dark: bool) -> El {
    let t = tok::theme(dark);
    let c = tok::tones(dark);
    let mut b = row()
        .key(key.to_string())
        .role("button")
        .label(label.to_string())
        .focusable(true)
        .press_on_return()
        .h(34.0)
        .px(12.0)
        .gap(8.0)
        .center_y()
        .radius(6.0)
        .fill(t.card)
        .border(1.0, c.line2)
        .hover(c.surface3);
    if !dark {
        b = b.shadow(1.0, 2.0, rune::oklcha(0.21, 0.006, 285.9, 0.05));
    }
    if let Some(g) = glyph {
        b = b.child(icon(g, dark, 0, 15.0));
    }
    b.child(
        text(label.to_string())
            .font(rune::TextStyle::new(13.0, 500.0).features("'tnum' 1"))
            .color(t.text),
    )
}

/// The thin page bar: title, meta and actions; 52 high with a bottom rule.
pub(super) fn header(s: &State) -> El {
    let t = tok::theme(s.dark);
    let mut bar = row()
        .key("page-header")
        .min_h(64.0)
        .px(30.0)
        .pt(14.0)
        .pb(4.0)
        .gap(14.0)
        .center_y()
        .child(
            text(PAGES[s.page])
                .font(type_::TITLE)
                .color(t.text)
                .role("heading")
                .level(1),
        );
    if let Some(meta) = header_meta(s) {
        bar = bar.child(meta.min_w(0.0).truncate());
    }
    let actions = header_actions(s);
    bar = bar.child(col().grow(1.0));
    if !actions.is_empty() {
        let mut group = row().gap(8.0).center_y();
        for a in actions {
            group = group.child(a);
        }
        bar = bar.child(group);
    }
    bar
}

// ---------- Overview helpers ----------

/// LiveDuration format="seconds": m:ss, or h:mm:ss past an hour.
pub(super) fn elapsed_seconds(ms: i64) -> String {
    duration(ms)
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn collapsed_sidebar_frames_macos_traffic_lights_symmetrically() {
        assert_eq!(collapsed_sidebar_width(0.0, 1.0), 60.0);
        // macOS 26 (close at 16, zoom ends at 76): 16 + 60 + 16 = 92 (center at 46).
        assert_eq!(collapsed_sidebar_width(76.0, 1.0), 92.0);
        // macOS 15 (close at 16, zoom ends at 68): 16 + 52 + 16 = 84 (center at 42).
        assert_eq!(collapsed_sidebar_width(68.0, 1.0), 84.0);
        // Operator zoom 125%: 76/1.25 + 16/1.25 = 73.6 view pt (= 92 window pt).
        assert!((collapsed_sidebar_width(76.0 / 1.25, 1.25) - 73.6).abs() < 1e-4);
        // Operator zoom 160%: 92/1.6 = 57.5, clamped to minimum 60 view pt.
        assert_eq!(collapsed_sidebar_width(76.0 / 1.6, 1.6), 60.0);
        // Operator zoom 80%: 76/0.8 + 16/0.8 = 115 view pt (= 92 window pt).
        assert!((collapsed_sidebar_width(76.0 / 0.8, 0.8) - 115.0).abs() < 1e-4);
    }

    #[test]
    fn collapsed_rail_controls_span_the_traffic_lights() {
        assert_eq!(rail(0.0, 1.0), Rail { item_w: 40.0, item_h: 32.0, icon: 18.0 });
        // macOS 26: buttons span 16..76, so controls are 60 wide with 24pt icons.
        assert_eq!(rail(76.0, 1.0), Rail { item_w: 60.0, item_h: 44.0, icon: 24.0 });
        // macOS 15: buttons span 16..68.
        assert_eq!(rail(68.0, 1.0), Rail { item_w: 52.0, item_h: 44.0, icon: 24.0 });
        // Operator zoom 160%: 60/1.6 = 37.5 view pt, kept at the 40pt minimum.
        assert_eq!(rail(76.0 / 1.6, 1.6).item_w, 40.0);
        // Every rail control fits inside the collapsed width at any zoom.
        for zoom in [0.8, 1.0, 1.25, 1.6] {
            let inset = 76.0 / zoom;
            assert!(rail(inset, zoom).item_w <= collapsed_sidebar_width(inset, zoom) - 16.0);
        }
    }

    #[test]
    fn sidebar_top_padding_clears_traffic_lights_across_zoom() {
        assert_eq!(sidebar_top_padding(0.0, 1.0), 18.0);
        assert_eq!(sidebar_top_padding(76.0, 1.0), 44.0);
        assert_eq!(sidebar_top_padding(76.0 / 1.25, 1.25), 44.0);
        assert!((sidebar_top_padding(76.0 / 0.8, 0.8) - 55.0).abs() < 1e-4);
    }

    #[test]
    fn collapsed_sidebar_layout_clears_traffic_lights_and_centers_icons() {
        fn shell_view(s: &State, cx: &mut Cx<State>) -> El {
            row()
                .w_full()
                .h_full()
                .child(sidebar(s, cx.titlebar_inset(), 1.0))
                .child(col().key("content-panel").grow(1.0).h_full())
        }

        let mut s = init_with_url(String::new());
        s.collapsed = true;
        let viewport_w = 1366.0;
        let mut rt = rune::Runtime::new(
            s,
            shell_view,
            (viewport_w, 768.0),
            rune::Env { system_dark: true, scale: 1.0 },
        );
        let inset = 76.0;
        rt.set_titlebar_inset(inset);
        rt.frame(0.0);

        let (panel_cx, _) = rt.find("content-panel").expect("content-panel center");
        let panel_left = 2.0 * panel_cx - viewport_w;
        assert!(
            (panel_left - 92.0).abs() < 0.5,
            "content panel starts at 92.0 (16pt clear of zoom button at 76.0), got {panel_left}"
        );

        let lights_center = (MAC_TRAFFIC_LIGHTS_X + inset) / 2.0;
        for key in ["collapse", "nav-0", "nav-1"] {
            let (center_x, _) = rt.find(key).expect("sidebar control center");
            assert!(
                (center_x - lights_center).abs() < 0.5,
                "{key} center x={center_x} should align with traffic lights center {lights_center}"
            );
        }

        // Full screen / no traffic lights: returns to the 60pt collapsed rail.
        rt.set_titlebar_inset(0.0);
        for _ in 0..60 {
            rt.frame(1.0 / 60.0);
        }
        let (panel_cx, _) = rt.find("content-panel").expect("content-panel center");
        let panel_left = 2.0 * panel_cx - viewport_w;
        assert!(
            (panel_left - 60.0).abs() < 0.5,
            "without traffic lights content panel starts at 60.0, got {panel_left}"
        );
    }
}
