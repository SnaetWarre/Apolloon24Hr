//! Linked laptops: majority voting, the replicated log, joining a group, passing writes made on
//! any laptop to the leader, and the status the screens show. Port of server/cluster.ts,
//! consensus.ts, raft.ts, peers.ts, clock.ts and server/db/{replication,forwarded-writes,merge}.ts.
//!
//! Peers talk JSON over plain HTTP (`/api/cluster/*`) instead of the reference's WebSocket; the
//! messages and their meaning are the same, the bytes are not (mixed TS/Rust groups are not a goal).
pub mod clock;
mod join;
mod key;
pub(crate) use key::beacon_proof;
pub mod log;
mod maintenance;
mod membership;
mod probe;
mod raft;
pub mod routes;
mod split;
mod write;
#[cfg(test)]
pub(crate) mod tests;

use crate::db::{Db, Result};
use log::Member;
use serde_json::{Value, json};
use std::{
    collections::HashMap,
    sync::{
        Arc, Condvar, Mutex, OnceLock, Weak,
        atomic::{AtomicBool, Ordering},
    },
    time::{Duration, Instant},
};

pub const APP_VERSION: &str = env!("APOLLOON_PEER_VERSION");
pub const SCHEMA_VERSION: i64 = 17;

pub const NO_LEADER_MESSAGE: &str = "Niet opgeslagen: er zijn te weinig laptops bereikbaar. Controleer of de andere laptops aan staan en aan het netwerk hangen.";
pub const REMOVED_MESSAGE: &str = "Niet opgeslagen: deze laptop is uit de groep gehaald. Klik in Beheer › Systeem & herstel op Opnieuw koppelen.";
pub const NOT_CONFIRMED_MESSAGE: &str = "Niet bevestigd: deze wijziging staat nog niet op een tweede laptop. Controleer of de andere laptops aan staan en probeer opnieuw.";
const BUSY_MESSAGE: &str = "Deze laptop wordt al gekoppeld of bijgewerkt. Probeer het zo opnieuw.";
/// Presses on the Timing screen, refused on a laptop while Timing is open on another one.
const TIMING_PRESSES: [&str; 4] = [
    "race.startNext",
    "race.handoff",
    "race.undoLastHandoff",
    "race.finish",
];

#[derive(Clone, Debug)]
pub struct Config {
    pub self_url: String,
    /// The port of an address taken from the network adapters; such an address follows them.
    /// `None` when the address was set by hand.
    pub adapter_port: Option<u16>,
    pub name: String,
    pub heartbeat: Duration,
    pub election_timeout: Duration,
    pub commit_timeout: Duration,
    /// How long a write may wait while the laptops choose a new leader.
    pub write_deadline: Duration,
    pub maintenance: Duration,
    /// The Timing laptop without a majority this long goes on alone by itself.
    pub auto_alone_after: Duration,
    /// A laptop silent this long can be taken out of the group.
    pub removable_after: Duration,
    /// A laptop silent this long is listed in Beheer › Activiteit, so a short hiccup stays out of it.
    pub unreachable_listed_after: Duration,
    pub auto_link: bool,
}
fn env_ms(key: &str, default: u64) -> Duration {
    Duration::from_millis(
        std::env::var(key)
            .ok()
            .and_then(|v| v.parse().ok())
            .filter(|v| *v > 0)
            .unwrap_or(default),
    )
}
impl Config {
    /// `CLUSTER_ENABLED=true` turns linking on, as in the reference.
    pub fn from_env(port: u16) -> Option<Self> {
        if std::env::var("CLUSTER_ENABLED").as_deref() != Ok("true") {
            return None;
        }
        let fixed = std::env::var("CLUSTER_SELF_URL").ok();
        Some(Self {
            adapter_port: fixed.is_none().then_some(port),
            self_url: fixed
                .unwrap_or_else(|| crate::host::info(port)["url"].as_str().unwrap_or("").into()),
            name: crate::host::name(),
            heartbeat: env_ms("CLUSTER_HEARTBEAT_MS", 150),
            election_timeout: env_ms("CLUSTER_ELECTION_TIMEOUT_MS", 1_500),
            commit_timeout: env_ms("CLUSTER_COMMIT_TIMEOUT_MS", 4_000),
            write_deadline: env_ms("CLUSTER_WRITE_DEADLINE_MS", 12_000),
            maintenance: Duration::from_secs(5),
            auto_alone_after: env_ms("CLUSTER_AUTO_ALONE_MS", 15_000),
            removable_after: env_ms("CLUSTER_REMOVABLE_AFTER_MS", 30_000),
            unreachable_listed_after: Duration::from_secs(5),
            auto_link: std::env::var("CLUSTER_AUTO_LINK").as_deref() != Ok("false"),
        })
    }
    /// Short timings for in-process tests.
    #[cfg(test)]
    pub fn test(self_url: String, name: &str) -> Self {
        Self {
            self_url,
            adapter_port: None,
            name: name.into(),
            heartbeat: Duration::from_millis(40),
            election_timeout: Duration::from_millis(500),
            commit_timeout: Duration::from_millis(3_000),
            write_deadline: Duration::from_millis(8_000),
            maintenance: Duration::from_millis(300),
            auto_alone_after: Duration::from_secs(3_600),
            removable_after: Duration::from_millis(800),
            unreachable_listed_after: Duration::from_millis(300),
            auto_link: false,
        }
    }
}

/// What Beheer says besides the live state (cluster.ts rejoinedNotice / followError).
#[derive(Default)]
struct Notes {
    rejoined: Option<String>,
    follow_error: Option<String>,
    auto_link_failure: Option<(String, u32, String)>,
}

pub struct Node {
    pub(crate) db: Arc<Mutex<Db>>,
    pub(crate) cfg: Config,
    pub(crate) host_id: String,
    self_url: Mutex<String>,
    raft: Mutex<raft::State>,
    /// Signalled when another laptop answered or this laptop's role changed, so a write waiting
    /// for the majority looks again at once.
    raft_changed: Condvar,
    notes: Mutex<Notes>,
    /// Test hook: a pulled network cable. Requests to and from other laptops fail.
    pub isolated: AtomicBool,
    /// Test hook: how long this laptop's own copy of a Timing press takes to reach its disk.
    #[cfg(test)]
    pub slow_disk: Mutex<Duration>,
    stopped: AtomicBool,
    started: Instant,
    clock: clock::Samples,
    client: OnceLock<reqwest::blocking::Client>,
    discovery: Mutex<Option<Arc<crate::discovery::Discovery>>>,
    weak: Weak<Node>,
    /// Since when this laptop, leading, has not heard from each other laptop.
    silent_since: Mutex<HashMap<String, Instant>>,
    /// Held by the one write the leader is adding to the log (lock order: writing, raft, db).
    writing: Mutex<()>,
    /// The group keys this laptop holds, newest first (see `key`).
    keys: Mutex<Vec<String>>,
}

/// An answer from another laptop: its HTTP status and JSON body.
pub(crate) struct Answer {
    pub status: u16,
    pub body: Value,
    pub epoch: Option<i64>,
}

impl Node {
    pub fn start(db: Arc<Mutex<Db>>, cfg: Config) -> Result<Arc<Self>> {
        let (host_id, keys) = {
            let db = db.lock().unwrap();
            let host_id = match log::setting(&db, "host_id") {
                Some(id) => id,
                None => {
                    let id = crate::db::id();
                    log::set_local(&db, "host_id", &id)?;
                    id
                }
            };
            if log::setting(&db, "replication_cluster_id").is_none() {
                log::set_local(&db, "replication_cluster_id", &host_id)?;
            }
            // The offset to a group's clock keeps the times of a race continuous. A laptop that is
            // alone and has no race yet has nothing to stay continuous with: it shows its own time.
            let alone = log::stored_members(&db).iter().all(|m| m.host_id == host_id);
            if alone && !Self::race_progress(&db).0 {
                if log::setting(&db, "cluster_clock_offset_ms").is_some() {
                    log::set_local(&db, "cluster_clock_offset_ms", "0")?;
                }
                clock::set_offset(0);
            } else if let Some(offset) =
                log::setting(&db, "cluster_clock_offset_ms").and_then(|v| v.parse().ok())
            {
                clock::set_offset(offset);
            }
            let cluster_id = log::setting(&db, "replication_cluster_id").unwrap_or_default();
            let keys = key::ensure(&db, &host_id, &cluster_id)?;
            (host_id, keys)
        };
        // reqwest's blocking client must be built outside an async runtime.
        let client = std::thread::spawn(|| {
            reqwest::blocking::Client::builder()
                .pool_max_idle_per_host(0)
                .connect_timeout(Duration::from_millis(500))
                .build()
        })
        .join()
        .map_err(|_| "HTTP-client kon niet starten".to_string())?
        .map_err(|e| e.to_string())?;
        let node = Arc::new_cyclic(|weak| Self {
            db,
            raft: Mutex::new(raft::State::new(&cfg)),
            raft_changed: Condvar::new(),
            self_url: Mutex::new(cfg.self_url.clone()),
            cfg,
            host_id,
            notes: Mutex::default(),
            isolated: AtomicBool::new(false),
            #[cfg(test)]
            slow_disk: Mutex::new(Duration::ZERO),
            stopped: AtomicBool::new(false),
            started: Instant::now(),
            clock: clock::Samples::default(),
            client: OnceLock::from(client),
            discovery: Mutex::new(None),
            weak: weak.clone(),
            silent_since: Mutex::default(),
            writing: Mutex::default(),
            keys: Mutex::new(keys),
        });
        node.start_raft();
        let weak = Arc::downgrade(&node);
        let every = node.cfg.maintenance;
        std::thread::spawn(move || {
            loop {
                std::thread::sleep(every);
                let Some(node) = weak.upgrade() else { break };
                if node.stopped.load(Ordering::Relaxed) {
                    break;
                }
                node.maintain();
            }
        });
        Ok(node)
    }
    pub fn set_discovery(&self, discovery: Arc<crate::discovery::Discovery>) {
        *self.discovery.lock().unwrap() = Some(discovery);
        self.announce_group_key();
    }
    /// Stops voting, replicating and answering; a laptop switched off.
    pub fn stop(&self) {
        self.stopped.store(true, Ordering::Relaxed);
        self.isolated.store(true, Ordering::Relaxed);
    }
    fn arc(&self) -> Arc<Node> {
        self.weak.upgrade().expect("node alive")
    }
    pub(crate) fn offline(&self) -> bool {
        self.isolated.load(Ordering::Relaxed) || self.stopped.load(Ordering::Relaxed)
    }

    // ---------- Peers ----------

    pub(crate) fn request(
        &self,
        method: reqwest::Method,
        url: &str,
        body: Option<&Value>,
        timeout: Duration,
    ) -> Result<Answer> {
        if self.offline() {
            return Err("isolated".into());
        }
        let body = match body {
            Some(body) => serde_json::to_vec(body).map_err(|e| e.to_string())?,
            None => Vec::new(),
        };
        let path = reqwest::Url::parse(url)
            .map(|u| match u.query() {
                Some(query) => format!("{}?{query}", u.path()),
                None => u.path().to_owned(),
            })
            .unwrap_or_default();
        let mut request = self
            .client
            .get()
            .ok_or("geen HTTP-client")?
            .request(method.clone(), url)
            .header("x-apolloon-app-version", APP_VERSION)
            .header("x-apolloon-schema-version", SCHEMA_VERSION.to_string())
            .header(key::HEADER, self.signatures(method.as_str(), &path, &body))
            .timeout(timeout);
        if method != reqwest::Method::GET {
            request = request
                .header("content-type", "application/json")
                .body(body);
        }
        let response = request.send().map_err(|e| e.to_string())?;
        let status = response.status().as_u16();
        let epoch = response
            .headers()
            .get("x-apolloon-epoch")
            .and_then(|v| v.to_str().ok())
            .and_then(|v| v.parse().ok());
        let body = response.json().unwrap_or(Value::Null);
        Ok(Answer {
            status,
            body,
            epoch,
        })
    }
    pub(crate) fn post(
        &self,
        url: &str,
        path: &str,
        body: &Value,
        timeout: Duration,
    ) -> Result<Answer> {
        self.request(
            reqwest::Method::POST,
            &format!("{url}{path}"),
            Some(body),
            timeout,
        )
    }
    pub(crate) fn fetch_status(&self, url: &str) -> Result<Value> {
        let answer = self.request(
            reqwest::Method::GET,
            &format!("{url}/api/cluster/status"),
            None,
            Duration::from_secs(3),
        )?;
        if answer.status != 200 || !answer.body.is_object() {
            return Err(format!("HTTP {}", answer.status));
        }
        Ok(answer.body)
    }

    // ---------- The group ----------

    /// This laptop's address now. A laptop started before its network was up, or moved to another
    /// network, has another address than at startup; without any network the last one stands.
    pub fn self_url(&self) -> String {
        let mut url = self.self_url.lock().unwrap();
        if let Some(port) = self.cfg.adapter_port {
            let info = crate::host::info(port);
            if let Some(now) = info["url"].as_str().filter(|_| info["hostIpHint"] != "localhost") {
                if *url != now {
                    *url = now.to_owned();
                }
            }
        }
        url.clone()
    }
    #[cfg(test)]
    pub(crate) fn set_self_url(&self, url: &str) {
        *self.self_url.lock().unwrap() = url.to_owned();
    }
    /// Where a follower reaches the leader. The address the leader gives for itself can be an old
    /// one, so where its requests come from decides; an announcement counts only from there.
    pub(crate) fn leader_address(
        &self,
        host_id: &str,
        claimed: &str,
        remote: Option<std::net::IpAddr>,
    ) -> String {
        let announced: Vec<reqwest::Url> = self
            .group_beacons()
            .iter()
            .filter(|b| b["hostId"] == host_id)
            .filter_map(|b| reqwest::Url::parse(b["url"].as_str()?).ok())
            .collect();
        let Ok(mut url) = reqwest::Url::parse(claimed) else {
            return claimed.to_owned();
        };
        let ip = |url: &reqwest::Url| {
            let host = url.host_str()?;
            if host == "localhost" {
                return Some(std::net::IpAddr::from(std::net::Ipv4Addr::LOCALHOST));
            }
            let host = host.trim_matches(['[', ']']);
            host.parse::<std::net::IpAddr>().ok().map(|ip| ip.to_canonical())
        };
        let remote = remote.map(|ip| ip.to_canonical());
        let chosen = if announced.iter().any(|a| a.origin() == url.origin()) {
            None
        } else if let Some(a) = announced.iter().find(|a| remote.is_some() && ip(a) == remote) {
            Some(a.clone())
        } else if let (Some(remote), Some(_)) = (remote.filter(|r| Some(*r) != ip(&url)), ip(&url))
        {
            url.set_ip_host(remote).ok().map(|_| url)
        } else {
            None
        };
        chosen
            .and_then(|url| join::normalize_url(url.as_str()))
            .unwrap_or_else(|| claimed.to_owned())
    }

    pub fn self_member(&self) -> Member {
        Member {
            host_id: self.host_id.clone(),
            url: self.self_url(),
            name: Some(self.cfg.name.clone()),
        }
    }
    pub fn cluster_id(&self) -> String {
        log::setting(&self.db.lock().unwrap(), "replication_cluster_id")
            .unwrap_or_else(|| self.host_id.clone())
    }
    /// The group from the replicated table; a laptop that never joined one is a group of one.
    pub fn members(&self) -> Vec<Member> {
        let mut stored = log::stored_members(&self.db.lock().unwrap());
        let beacons = self.group_beacons();
        for member in &mut stored {
            if let Some(url) = beacons
                .iter()
                .find(|b| b["hostId"] == member.host_id.as_str())
                .and_then(|b| b["url"].as_str())
            {
                member.url = url.to_owned();
            }
        }
        if stored.iter().any(|m| m.host_id == self.host_id) {
            stored
        } else {
            let mut all = vec![self.self_member()];
            all.extend(stored);
            all
        }
    }
    pub fn split(&self) -> Value {
        let split = log::json_setting(&self.db.lock().unwrap(), "cluster_split_json");
        if split["id"].is_string() {
            split
        } else {
            json!({"id":"","rank":0})
        }
    }
    fn timing(&self) -> Option<Value> {
        let timing = log::json_setting(&self.db.lock().unwrap(), "cluster_timing_json");
        timing["hostId"].is_string().then_some(timing)
    }
    fn removed(&self) -> Vec<String> {
        serde_json::from_value(log::json_setting(
            &self.db.lock().unwrap(),
            "cluster_removed_json",
        ))
        .unwrap_or_default()
    }

    /// What this laptop is doing to its own data, if anything.
    pub fn busy(&self) -> Option<&'static str> {
        let st = self.raft.lock().unwrap();
        if st.joining {
            Some("joining")
        } else if st.copying.is_some() {
            Some("resyncing")
        } else {
            None
        }
    }

    fn electing_grace(&self) -> Duration {
        self.cfg.election_timeout * 5
    }
    fn group_state(&self, writable: bool, statuses: &[Value]) -> &'static str {
        if statuses.len() == 1 {
            return if writable { "solo" } else { "electing" };
        }
        if self.busy().is_some() {
            return "electing";
        }
        if !writable {
            let since = self
                .last_contact()
                .unwrap_or(self.started)
                .max(self.started);
            return if since.elapsed() < self.electing_grace() {
                "electing"
            } else {
                "no-majority"
            };
        }
        if statuses
            .iter()
            .all(|m| m["reachable"] == true && m["caughtUp"] == true)
        {
            "healthy"
        } else {
            "degraded"
        }
    }

    /// Facts about this laptop's race for linking: started (a lap, a start or an active first
    /// lap) and running (started and not finished). Stricter than the reference's ten-lap
    /// threshold: any lap or start counts, so a practice run is never silently merged away.
    fn race_progress(db: &Db) -> (bool, bool, i64, i64) {
        let row = db
            .one("SELECT active_started_at, race_started_at, race_finished_at, (SELECT COUNT(*) FROM laps) AS laps, (SELECT COUNT(*) FROM runners) AS runners FROM race_state WHERE id=1", &[])
            .unwrap_or_default();
        let laps = row["laps"].as_i64().unwrap_or(0);
        let started = !row["race_started_at"].is_null()
            || !row["active_started_at"].is_null()
            || !row["race_finished_at"].is_null()
            || laps > 0;
        (
            started,
            started && row["race_finished_at"].is_null(),
            laps,
            row["runners"].as_i64().unwrap_or(0),
        )
    }

    /// `/api/cluster/status`, and `cluster` in `/api/state`.
    pub fn status(&self) -> Value {
        let busy = self.busy();
        let (role, leader, view, term) = {
            let st = self.raft.lock().unwrap();
            (st.role, st.leader.clone(), self.view(&st), self.term())
        };
        let leader = if role == raft::Role::Leader { Some(self.self_member()) } else { leader };
        let writable = busy.is_none() && self.leader_alive();
        let group = self.members();
        let names = self.heard_names();
        let removable_after = self.cfg.removable_after.as_millis() as u64;
        let statuses: Vec<Value> = group
            .iter()
            .map(|member| {
                let is_self = member.host_id == self.host_id;
                let is_leader = leader.as_ref().is_some_and(|l| l.host_id == member.host_id);
                let seen = view.iter().find(|v| v.host_id == member.host_id);
                let reachable = is_self || if is_leader { writable } else { seen.is_some_and(|s| s.reachable) };
                json!({
                    "hostId": member.host_id,
                    "url": if is_self { self.self_url() } else { member.url.clone() },
                    "name": if is_self { Some(self.cfg.name.clone()) } else { names.get(&member.host_id).cloned().or(member.name.clone()) },
                    "self": is_self,
                    "leader": is_leader && writable,
                    "reachable": reachable,
                    "caughtUp": (is_leader && writable) || seen.is_some_and(|s| s.caught_up) || group.len() == 1,
                    "removable": writable && !is_self && !is_leader && seen.is_some_and(|s| !s.reachable && s.silent_ms >= removable_after),
                })
            })
            .collect();
        let state = self.group_state(writable, &statuses);
        let removed_from = if writable {
            None
        } else {
            self.removed_by(self.electing_grace())
        };
        let timing = self.timing().map(|timing| {
            let member = statuses.iter().find(|m| m["hostId"] == timing["hostId"]);
            json!({
                "hostId": timing["hostId"],
                "name": member.map(|m| m["name"].clone()).filter(|n| !n.is_null()).unwrap_or(timing["name"].clone()),
                "gen": timing["gen"],
                "self": timing["hostId"] == self.host_id.as_str(),
                "reachable": member.is_some_and(|m| m["self"] == true || (writable && m["reachable"] == true)),
            })
        });
        let nearby = self.nearby_groups(&group);
        let waiting = self.auto_link_waiting(&nearby);
        // Never the raft state while holding the notes: going on alone takes them the other way round.
        let resync_problem = self.raft.lock().unwrap().resync_problem.clone();
        let notes = self.notes.lock().unwrap();
        let last_error = notes.follow_error.clone().or(resync_problem);
        let notice = notes.rejoined.clone();
        drop(notes);
        let db = self.db.lock().unwrap();
        let (race_started, race_running, laps, runners) = Self::race_progress(&db);
        let changed = log::has_event_changes(&db) || runners > 0 || race_started;
        let head = log::head(&db).seq;
        drop(db);
        json!({
            "enabled": true,
            "hostId": self.host_id,
            "hostName": self.cfg.name,
            "clusterId": self.cluster_id(),
            "appVersion": APP_VERSION,
            "schemaVersion": SCHEMA_VERSION,
            "role": role.as_str(),
            "term": term,
            "state": state,
            "leader": if writable { leader.map(|l| json!(l)) } else { None },
            "majority": group.len() / 2 + 1,
            "writable": writable,
            "busy": busy,
            "selfUrl": self.self_url(),
            "logHead": head,
            "runners": runners,
            "changed": changed,
            "raceStarted": race_started,
            "raceRunning": race_running,
            "memberUrls": statuses.iter().filter(|m| m["self"] != true).map(|m| m["url"].clone()).collect::<Vec<_>>(),
            "members": statuses,
            "nearby": nearby,
            "autoLink": {"enabled": self.cfg.auto_link, "waiting": waiting, "linked": self.auto_link_notes(&statuses)},
            "removedFrom": removed_from.map(|m| json!({"url": m.url, "name": m.name})),
            "timing": timing,
            "split": self.split(),
            "laps": laps,
            "lastError": last_error,
            "notice": notice,
            "backup": null,
        })
    }

    /// Computer names heard on the network now, by host id.
    fn heard_names(&self) -> HashMap<String, String> {
        self.beacons()
            .into_iter()
            .filter_map(|b| {
                Some((
                    b["hostId"].as_str()?.to_owned(),
                    b["name"].as_str()?.to_owned(),
                ))
            })
            .collect()
    }
    /// Announcements signed with a key of this group: only those say where its laptops are.
    fn group_beacons(&self) -> Vec<Value> {
        let mut beacons = self.beacons();
        beacons.retain(|beacon| self.proves(beacon));
        beacons
    }
    fn beacons(&self) -> Vec<Value> {
        self.discovery
            .lock()
            .unwrap()
            .as_ref()
            .map(|d| d.nearby())
            .unwrap_or_default()
    }
}

pub(crate) fn short_url(url: &str) -> &str {
    url.trim_start_matches("http://")
        .trim_start_matches("https://")
}

/// Lists a change in the group in Beheer › Activiteit, inside the write that makes it.
fn activity(db: &Db, action: &str, summary: &str, origin: &str) -> Result<()> {
    db.exec(
        "INSERT INTO activity_log(id,occurred_at,action,summary,origin) VALUES(?,?,?,?,?)",
        &[
            json!(crate::db::id()),
            json!(crate::db::now()),
            json!(action),
            json!(summary),
            json!(origin),
        ],
    )?;
    Ok(())
}
fn automatic_origin(name: &str) -> String {
    format!("Vanzelf · laptop {name} ({})", crate::host::address())
}

/// The Timing laptop after an event (cluster.ts nextTiming): claim, take-over or release. Claims
/// and take-overs raise `gen`, so of two splits that meet again the one that took Timing last wins.
fn change_timing(db: &Db, event: &str, host_id: &str, name: Option<&str>) -> Result<()> {
    let current = log::json_setting(db, "cluster_timing_json");
    if let Some(next) = next_timing(&current, event, host_id, name) {
        log::set_replicated(db, "cluster_timing_json", &next)?;
    }
    Ok(())
}
fn next_timing(current: &Value, event: &str, host_id: &str, name: Option<&str>) -> Option<Value> {
    let generation = current["gen"].as_i64().unwrap_or(0);
    let holder = current["hostId"].as_str();
    if event == "release" {
        return (holder == Some(host_id))
            .then(|| json!({"hostId":null,"name":null,"gen":generation}));
    }
    if holder == Some(host_id) || (holder.is_some() && event == "claim") {
        return None;
    }
    Some(json!({"hostId":host_id,"name":name,"gen":generation + 1}))
}

impl Node {
    /// What opening Timing here saves: nothing when it is open here already, or elsewhere and not taken over.
    fn timing_claim(&self, take_over: bool) -> Option<Value> {
        let current = log::json_setting(&self.db.lock().unwrap(), "cluster_timing_json");
        let event = if take_over { "take-over" } else { "claim" };
        next_timing(&current, event, &self.host_id, Some(&self.cfg.name))?;
        if current["hostId"].is_null() && !self.leader_alive() {
            return None;
        }
        Some(json!({"hostId": self.host_id, "name": self.cfg.name, "takeOver": take_over}))
    }
    fn timing_name(&self, timing: &Value) -> String {
        timing["hostId"]
            .as_str()
            .and_then(|id| self.heard_names().get(id).cloned())
            .or_else(|| timing["name"].as_str().map(str::to_owned))
            .unwrap_or_else(|| "de Timing-laptop".into())
    }
    /// True while Timing is open on this laptop.
    pub(crate) fn times_here(&self) -> bool {
        self.timing()
            .is_some_and(|t| t["hostId"] == self.host_id.as_str())
    }
    /// Clocking here while Timing is open on another laptop is refused.
    fn assert_timing_here(&self) -> Result<()> {
        match self.timing() {
            Some(timing) if timing["hostId"] != self.host_id.as_str() => Err(format!(
                "Timing staat open op {}. Neem Timing over om hier te klokken.",
                self.timing_name(&timing)
            )),
            _ => Ok(()),
        }
    }
}

#[cfg(test)]
mod timing_tests {
    use serde_json::json;
    #[test]
    fn timing_is_claimed_once_taken_over_with_a_new_generation_and_released_by_its_holder() {
        let none = json!(null);
        let a = super::next_timing(&none, "claim", "a", Some("A")).unwrap();
        assert_eq!(a["gen"], 1);
        assert!(super::next_timing(&a, "claim", "b", None).is_none());
        let b = super::next_timing(&a, "take-over", "b", Some("B")).unwrap();
        assert_eq!(
            (b["hostId"].as_str(), b["gen"].as_i64()),
            (Some("b"), Some(2))
        );
        assert!(super::next_timing(&b, "release", "a", None).is_none());
        let released = super::next_timing(&b, "release", "b", None).unwrap();
        assert!(released["hostId"].is_null());
        assert_eq!(
            super::next_timing(&released, "claim", "c", None).unwrap()["gen"],
            3
        );
    }
}
