//! The local server as a child process (`apolloon-native --server`), as electron/main.ts forks
//! it: output to `server.log`, restarted with a back-off when it stops unexpectedly, and a
//! start that reports why it failed.
use super::startup_error::StartupFailure;
use std::collections::BTreeMap;
use std::io::{BufRead, Read, Write};
use std::path::{Path, PathBuf};
use std::process::{Child, Command, Stdio};
use std::sync::{Arc, Mutex, OnceLock};
use std::time::{Duration, Instant};

const SERVER_LOG_MAX_BYTES: u64 = 5 * 1024 * 1024;

static LOG: OnceLock<Mutex<Option<(PathBuf, std::fs::File)>>> = OnceLock::new();

pub fn timestamp() -> String {
    chrono::DateTime::from_timestamp_millis(crate::db::now())
        .map(|t| t.to_rfc3339_opts(chrono::SecondsFormat::Millis, true))
        .unwrap_or_default()
}

/// Opens `server.log`, started over once it grows past a few MB.
pub fn open_log(path: &Path) {
    let too_large = std::fs::metadata(path)
        .map(|m| m.len() > SERVER_LOG_MAX_BYTES)
        .unwrap_or(false);
    let _ = path.parent().map(std::fs::create_dir_all);
    let file = std::fs::OpenOptions::new()
        .create(true)
        .write(true)
        .append(!too_large)
        .truncate(too_large)
        .open(path);
    match file {
        Ok(file) => {
            *LOG.get_or_init(|| Mutex::new(None)).lock().unwrap() = Some((path.to_path_buf(), file))
        }
        Err(error) => eprintln!("Server log unavailable: {error}"),
    }
}

pub fn log_path() -> Option<PathBuf> {
    LOG.get()?.lock().ok()?.as_ref().map(|(p, _)| p.clone())
}

fn write_log(bytes: &[u8]) {
    if let Some(lock) = LOG.get() {
        if let Some((_, file)) = lock.lock().unwrap().as_mut() {
            let _ = file.write_all(bytes);
        }
    }
}

/// Lines from the desktop app itself, among the server's.
pub fn desktop_log(message: &str) {
    let _ = writeln!(std::io::stdout().lock(), "{message}");
    write_log(format!("[desktop {}] {message}\n", timestamp()).as_bytes());
}

/// The last lines of a log file; empty when there is none yet.
pub fn read_log_tail(path: &Path, lines: usize) -> String {
    let Ok(mut file) = std::fs::File::open(path) else {
        return String::new();
    };
    let size = file.metadata().map(|m| m.len()).unwrap_or(0);
    let length = size.min(16 * 1024);
    use std::io::Seek;
    let _ = file.seek(std::io::SeekFrom::Start(size - length));
    let mut buffer = Vec::new();
    let _ = file.read_to_end(&mut buffer);
    let text = String::from_utf8_lossy(&buffer);
    let all: Vec<&str> = text.lines().collect();
    all[all.len().saturating_sub(lines)..]
        .join("\n")
        .trim()
        .to_string()
}

/// Delay before the next restart, doubling while it keeps crashing right after starting.
pub fn next_delay(previous: Duration, ran_for: Duration) -> Duration {
    if ran_for < Duration::from_secs(30) {
        (previous * 2).min(Duration::from_secs(30))
    } else {
        Duration::from_secs(1)
    }
}

#[derive(Default)]
struct Inner {
    child: Option<Child>,
    lifeline: Option<std::process::ChildStdin>,
    generation: u64,
    exit: Option<Option<i32>>,
    quitting: bool,
    error_tail: String,
    /// The launched server has not yet said it listens; asking it before then stalls on Windows.
    awaiting_listen: bool,
}

#[derive(Clone, Default)]
pub struct Supervisor {
    inner: Arc<Mutex<Inner>>,
}

/// The server prints this line once its port accepts connections.
pub const LISTENING_LINE: &str = "Apolloon Rust http://";

/// The window opens the moment the server says it listens.
const HEALTH_RETRY: Duration = Duration::from_millis(5);

impl Supervisor {
    /// Starts the server and keeps it running until `stop` or `drop_server`.
    pub fn launch(&self, env: BTreeMap<String, String>, data_dir: PathBuf) -> Result<(), String> {
        self.launch_with(env, data_dir, Duration::from_secs(1))
    }

    fn launch_with(
        &self,
        env: BTreeMap<String, String>,
        data_dir: PathBuf,
        delay: Duration,
    ) -> Result<(), String> {
        let exe = std::env::current_exe().map_err(|e| e.to_string())?;
        let _ = std::fs::create_dir_all(&data_dir);
        let mut child = Command::new(exe)
            .arg("--server")
            .envs(&env)
            .env("APOLLOON_SUPERVISED", "1")
            .env("APOLLOON_WINDOW_PID", std::process::id().to_string())
            .stdin(Stdio::piped())
            .stdout(Stdio::piped())
            .stderr(Stdio::piped())
            .spawn()
            .map_err(|e| format!("Failed to start server: {e}"))?;
        write_log(
            format!(
                "\n--- server start {} ({}) ---\n",
                timestamp(),
                super::version()
            )
            .as_bytes(),
        );
        // The server ends when this pipe closes, also when the desktop app crashes (lifeline).
        let lifeline = child.stdin.take();
        let stdout = child.stdout.take();
        let stderr = child.stderr.take();
        let generation = {
            let mut inner = self.inner.lock().unwrap();
            inner.generation += 1;
            inner.exit = None;
            inner.awaiting_listen = true;
            inner.child = Some(child);
            inner.lifeline = lifeline;
            inner.generation
        };
        if let Some(out) = stdout {
            let inner = self.inner.clone();
            std::thread::spawn(move || {
                for line in std::io::BufReader::new(out)
                    .split(b'\n')
                    .map_while(Result::ok)
                {
                    if line.starts_with(LISTENING_LINE.as_bytes()) {
                        let mut inner = inner.lock().unwrap();
                        if inner.generation == generation {
                            inner.awaiting_listen = false;
                        }
                    }
                    let _ = writeln!(std::io::stdout().lock(), "{}", String::from_utf8_lossy(&line));
                    write_log(&[line.as_slice(), b"\n"].concat());
                }
            });
        }
        if let Some(err) = stderr {
            let inner = self.inner.clone();
            std::thread::spawn(move || {
                for line in std::io::BufReader::new(err)
                    .split(b'\n')
                    .map_while(Result::ok)
                {
                    eprintln!("{}", String::from_utf8_lossy(&line));
                    write_log(&[line.as_slice(), b"\n"].concat());
                    let mut inner = inner.lock().unwrap();
                    inner.error_tail.push_str(&String::from_utf8_lossy(&line));
                    inner.error_tail.push('\n');
                    let cut = inner.error_tail.len().saturating_sub(4000);
                    let cut = (cut..inner.error_tail.len())
                        .find(|i| inner.error_tail.is_char_boundary(*i))
                        .unwrap_or(0);
                    inner.error_tail.drain(..cut);
                }
            });
        }
        let this = self.clone();
        let started = Instant::now();
        std::thread::spawn(move || {
            loop {
                std::thread::sleep(Duration::from_millis(200));
                let mut inner = this.inner.lock().unwrap();
                if inner.generation != generation {
                    return;
                }
                let Some(child) = inner.child.as_mut() else {
                    return;
                };
                let Ok(Some(status)) = child.try_wait() else {
                    continue;
                };
                inner.exit = Some(status.code());
                inner.child = None;
                inner.lifeline = None;
                if inner.quitting {
                    return;
                }
                drop(inner);
                desktop_log(&format!(
                    "Server exited with code {:?}; restarting in {} ms",
                    status.code(),
                    delay.as_millis()
                ));
                std::thread::sleep(delay);
                let inner = this.inner.lock().unwrap();
                // A failed start that is being retried has replaced or dropped this server already.
                if inner.quitting || inner.generation != generation {
                    return;
                }
                drop(inner);
                if let Err(error) =
                    this.launch_with(env, data_dir, next_delay(delay, started.elapsed()))
                {
                    desktop_log(&error);
                }
                return;
            }
        });
        Ok(())
    }

    /// Waits until the server answers; says why when it stopped or did not answer in time.
    pub fn wait_for_server(
        &self,
        url: &str,
        port: u16,
        timeout: Duration,
    ) -> Result<(), StartupFailure> {
        let deadline = Instant::now() + timeout;
        let client = reqwest::blocking::Client::builder()
            .timeout(Duration::from_secs(1))
            .build()
            .map_err(|e| StartupFailure::Other {
                text: e.to_string(),
            })?;
        while Instant::now() < deadline {
            {
                let inner = self.inner.lock().unwrap();
                if let Some(code) = inner.exit {
                    return Err(StartupFailure::ServerExited {
                        exit_code: code,
                        error_output: inner.error_tail.clone(),
                        port,
                    });
                }
                // On Windows a connection to a port nobody listens on yet takes about 500 ms to fail.
                if inner.awaiting_listen {
                    drop(inner);
                    std::thread::sleep(HEALTH_RETRY);
                    continue;
                }
            }
            if client
                .get(format!("{url}/api/health"))
                .send()
                .is_ok_and(|r| r.status().is_success())
            {
                return Ok(());
            }
            std::thread::sleep(HEALTH_RETRY);
        }
        Err(StartupFailure::ServerTimeout {
            seconds: timeout.as_secs(),
            port,
        })
    }

    #[cfg(feature = "desktop")]
    pub fn pulse_window(&self) {
        if let Some(lifeline) = self.inner.lock().unwrap().lifeline.as_mut() {
            let _ = lifeline.write_all(b"h");
        }
    }

    /// Stops a server that failed to start, without the automatic restart, so a retry starts clean.
    pub fn drop_server(&self) {
        let mut inner = self.inner.lock().unwrap();
        inner.generation += 1;
        if let Some(mut lifeline) = inner.lifeline.take() {
            // EOF alone means the window died before it could shut down.
            let _ = lifeline.write_all(b"q");
        }
        if let Some(mut child) = inner.child.take() {
            let _ = child.kill();
            let _ = child.wait();
        }
        inner.exit = None;
        inner.error_tail.clear();
    }

    pub fn stop(&self) {
        self.inner.lock().unwrap().quitting = true;
        self.drop_server();
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    #[test]
    fn restarts_back_off_while_crashing_right_after_start() {
        let s = Duration::from_secs;
        assert_eq!(next_delay(s(1), s(2)), s(2));
        assert_eq!(next_delay(s(20), s(2)), s(30));
        assert_eq!(next_delay(s(16), s(60)), s(1));
    }
    #[test]
    fn log_tail_keeps_the_last_lines() {
        let path = std::env::temp_dir().join(format!("apolloon-tail-{}.log", std::process::id()));
        std::fs::write(
            &path,
            (1..=100).map(|i| format!("line {i}\n")).collect::<String>(),
        )
        .unwrap();
        assert_eq!(read_log_tail(&path, 2), "line 99\nline 100");
        assert_eq!(read_log_tail(&path.with_extension("missing"), 2), "");
        std::fs::remove_file(path).unwrap();
    }

    /// Runs twice: as the test, and as the server stand-in the test starts.
    #[test]
    fn the_server_keeps_running_when_it_prints_after_its_window_is_gone() {
        const STAND_IN: &str = "APOLLOON_TEST_PRINT_AFTER_WINDOW";
        if let Some(log) = std::env::var_os(STAND_IN) {
            exit_on_panic();
            keep_output(Path::new(&log));
            // The window is gone once its end of the output pipes closed.
            let _ = std::io::stdin().read(&mut [0]);
            eprintln!("Bijwerken vanaf de hoofdlaptop mislukt");
            std::process::exit(0);
        }
        let log = std::env::temp_dir().join(format!("apolloon-orphan-{}.log", uuid::Uuid::new_v4()));
        let mut child = Command::new(std::env::current_exe().unwrap())
            .args([
                "--exact",
                "desktop::supervisor::tests::the_server_keeps_running_when_it_prints_after_its_window_is_gone",
                "--nocapture",
            ])
            .env(STAND_IN, &log)
            .stdin(Stdio::piped())
            // The test harness reports on stdout; the pipe to the window is stderr here.
            .stdout(Stdio::null())
            .stderr(Stdio::piped())
            .spawn()
            .unwrap();
        drop(child.stderr.take());
        child.stdin.take().unwrap().write_all(b"x").unwrap();
        let status = child.wait().unwrap();
        assert!(status.success(), "the server ended with {status:?}");
        assert!(std::fs::read_to_string(&log).unwrap().contains("Bijwerken vanaf de hoofdlaptop mislukt"));
        std::fs::remove_file(log).unwrap();
    }

    /// Runs twice: as the test, and as the server stand-in the test starts.
    #[test]
    fn a_panic_under_the_database_lock_ends_the_server_process() {
        const STAND_IN: &str = "APOLLOON_TEST_PANIC_UNDER_LOCK";
        if std::env::var_os(STAND_IN).is_some() {
            exit_on_panic();
            let db = Arc::new(Mutex::new(
                crate::db::Db::open(Path::new(":memory:")).unwrap(),
            ));
            let held = db.clone();
            let _ = std::thread::spawn(move || {
                let _db = held.lock().unwrap();
                panic!("panic while the database lock is held");
            })
            .join();
            // Without the exit the process lives on with a lock nobody can take.
            assert!(db.lock().is_err());
            std::thread::sleep(Duration::from_secs(60));
            std::process::exit(0);
        }
        let mut child = Command::new(std::env::current_exe().unwrap())
            .args([
                "--exact",
                "desktop::supervisor::tests::a_panic_under_the_database_lock_ends_the_server_process",
            ])
            .env(STAND_IN, "1")
            .stdout(Stdio::null())
            .stderr(Stdio::null())
            .spawn()
            .unwrap();
        let deadline = Instant::now() + Duration::from_secs(20);
        let status = loop {
            if let Some(status) = child.try_wait().unwrap() {
                break status;
            }
            if Instant::now() > deadline {
                let _ = child.kill();
                panic!("the server kept running after the panic");
            }
            std::thread::sleep(Duration::from_millis(50));
        };
        // The supervisor restarts the server after any exit it did not ask for.
        assert!(!status.success());
    }

    /// Runs recover_window in a server stand-in, as follow_lifeline does once the window is
    /// lost: the server ends when it returns. `exe` is the path the lost window ran from.
    #[cfg(feature = "desktop")]
    fn recovering_server(test: &str, exe: &Path, data: &Path) -> std::process::Child {
        const STAND_IN: &str = "APOLLOON_TEST_RECOVER_WINDOW";
        if let Some(exe) = std::env::var_os(STAND_IN) {
            recover_window(Path::new(&exe), "1".into());
            std::process::exit(0);
        }
        Command::new(std::env::current_exe().unwrap())
            .args(["--exact", &format!("desktop::supervisor::tests::{test}")])
            .env(STAND_IN, exe)
            .env("APOLLOON_NATIVE_DATA", data.join("app.db"))
            .stdout(Stdio::null())
            .stderr(Stdio::null())
            .spawn()
            .unwrap()
    }

    #[cfg(feature = "desktop")]
    #[test]
    fn the_server_keeps_running_when_its_replacement_window_fails_to_start() {
        let dir = std::env::temp_dir().join(format!("apolloon-recover-{}", uuid::Uuid::new_v4()));
        let mut server = recovering_server(
            "the_server_keeps_running_when_its_replacement_window_fails_to_start",
            &dir.join("apolloon-native"),
            &dir,
        );
        std::thread::sleep(Duration::from_secs(3));
        let ended = server.try_wait().unwrap();
        let _ = server.kill();
        let _ = server.wait();
        let _ = std::fs::remove_dir_all(dir);
        assert_eq!(ended, None, "the server ended when its replacement window failed to start");
    }

    #[cfg(all(feature = "desktop", unix))]
    #[test]
    fn the_replacement_window_starts_from_the_updated_executable() {
        use std::os::unix::fs::PermissionsExt;
        let dir = std::env::temp_dir().join(format!("apolloon-recover-{}", uuid::Uuid::new_v4()));
        std::fs::create_dir_all(&dir).unwrap();
        let installed = dir.join("apolloon-native");
        std::fs::write(&installed, "#!/bin/sh\ntouch \"$0.started\"\n").unwrap();
        std::fs::set_permissions(&installed, std::fs::Permissions::from_mode(0o755)).unwrap();
        // Linux names the file the window ran from like this once an update replaced it.
        let mut server = recovering_server(
            "the_replacement_window_starts_from_the_updated_executable",
            &dir.join("apolloon-native (deleted)"),
            &dir,
        );
        let deadline = Instant::now() + Duration::from_secs(10);
        while server.try_wait().unwrap().is_none() && Instant::now() < deadline {
            std::thread::sleep(Duration::from_millis(50));
        }
        let _ = server.kill();
        let _ = server.wait();
        let started = dir.join("apolloon-native.started").exists();
        let _ = std::fs::remove_dir_all(dir);
        assert!(started, "the replacement window did not start from the updated executable");
    }
}

/// Ends the server process on any panic. A panic that only unwinds its own thread can leave the
/// database or cluster lock poisoned: the process stays up, answers nothing, and is never
/// restarted, because a restart follows an exit.
pub fn exit_on_panic() {
    let report = std::panic::take_hook();
    std::panic::set_hook(Box::new(move |info| {
        report(info);
        std::process::abort();
    }));
}

/// A normal close writes a quit signal. An unexpected window exit leaves the server running
/// while it restores the window, so browsers and race writes keep using the same SQLite.
pub fn follow_lifeline() {
    if std::env::var_os("APOLLOON_SUPERVISED").is_none() {
        return;
    }
    std::thread::spawn(|| {
        #[cfg(feature = "desktop")]
        if let Some(window) = std::env::var("APOLLOON_WINDOW_PID").ok()
            .and_then(|id| id.parse::<u32>().ok())
        {
            use super::window_watchdog::{ParentWindow, Signal, observe, parent_signals};
            let parent = ParentWindow::open(window);
            if observe(parent_signals(), || parent.terminate()) == Signal::Lost {
                keep_output(&server_log());
                if let Ok(exe) = std::env::current_exe() {
                    recover_window(&exe, window.to_string());
                }
            }
            std::process::exit(0);
        }
        let _ = std::io::copy(&mut std::io::stdin(), &mut std::io::sink());
        std::process::exit(0);
    });
}

/// The `server.log` the window shows, as it told the server at start.
#[cfg(feature = "desktop")]
fn server_log() -> std::path::PathBuf {
    std::env::var_os("APOLLOON_SERVER_LOG")
        .map(Into::into)
        .unwrap_or_else(|| super::paths().data.join("server.log"))
}

/// The lost window read this server's stdout and stderr; nobody does now. A print to a pipe
/// nobody reads fails, and a failed `eprintln!` panics, which ends the server mid-race. Its
/// output goes to the log file from here on.
#[cfg(any(test, feature = "desktop"))]
fn keep_output(log: &Path) {
    let Ok(file) = std::fs::OpenOptions::new().create(true).append(true).open(log) else {
        return;
    };
    #[cfg(unix)]
    {
        use std::os::fd::AsRawFd;
        // SAFETY: dup2 only swaps which file descriptors 1 and 2 refer to.
        unsafe {
            libc::dup2(file.as_raw_fd(), libc::STDOUT_FILENO);
            libc::dup2(file.as_raw_fd(), libc::STDERR_FILENO);
        }
    }
    #[cfg(windows)]
    {
        use std::os::windows::io::IntoRawHandle;
        #[link(name = "kernel32")]
        unsafe extern "system" {
            fn SetStdHandle(id: u32, handle: *mut std::ffi::c_void) -> i32;
        }
        const STD_OUTPUT_HANDLE: u32 = -11i32 as u32;
        const STD_ERROR_HANDLE: u32 = -12i32 as u32;
        // The handle stays open for the rest of the process; std reads it on every print.
        let handle = file.into_raw_handle();
        unsafe {
            SetStdHandle(STD_OUTPUT_HANDLE, handle);
            SetStdHandle(STD_ERROR_HANDLE, handle);
        }
    }
}

#[cfg(feature = "desktop")]
fn recover_window(exe: &Path, mut previous: String) {
    use super::window_watchdog::{attached_signals, observe};
    // After an in-place update Linux names the running file "apolloon-native (deleted)".
    // Start the installed one, as the update relaunch does.
    let exe = exe.with_file_name(if cfg!(windows) { "apolloon-native.exe" } else { "apolloon-native" });
    let mut last_error = String::new();
    let mut crashes = Vec::new();
    loop {
        let now = Instant::now();
        crashes.retain(|at: &Instant| now.duration_since(*at) < Duration::from_secs(60));
        crashes.push(now);
        let delay = if crashes.len() > 3 { 10_000 } else { 500 };
        std::thread::sleep(Duration::from_millis(delay));
        // The original process owned the redirected log pipes. Open a file for the replacement
        // so it can report errors even after those pipes close.
        let log = std::fs::OpenOptions::new()
            .create(true)
            .append(true)
            .open(server_log());
        let stderr = log.map(Stdio::from).unwrap_or_else(|_| Stdio::null());
        let child = Command::new(&exe)
            .env_remove("APOLLOON_SUPERVISED")
            .env_remove("APOLLOON_WINDOW_PID")
            .env("APOLLOON_ATTACHED_SERVER", std::process::id().to_string())
            .env("RUNE_RELAUNCH_AFTER", &previous)
            .stdin(Stdio::piped())
            .stdout(Stdio::piped())
            .stderr(stderr)
            .spawn();
        // The server must outlive a window that cannot start: it keeps serving the race and
        // tries again. Stderr may still be the lost window's pipe, so the note must not panic.
        let mut child = match child {
            Ok(child) => child,
            Err(error) => {
                if error.to_string() != last_error {
                    last_error = error.to_string();
                    let _ = writeln!(std::io::stderr(), "Replacement window did not start: {error}");
                }
                continue;
            }
        };
        previous = child.id().to_string();
        // Hold the pipe open while the server lives. If the server stops, the replacement
        // window can take ownership of a new server without closing.
        let _lifeline = child.stdin.take();
        if let Some(output) = child.stdout.take() {
            observe(attached_signals(output), || child.kill().is_ok());
        }
        match child.wait() {
            Ok(status) if status.success() => return,
            Ok(_) => {}
            Err(_) => return,
        }
    }
}
