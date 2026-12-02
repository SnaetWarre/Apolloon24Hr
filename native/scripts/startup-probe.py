"""Temporary startup probe: launches the desktop app and prints startup marks (ms after spawn)."""
import os, subprocess, sys, tempfile, threading, time, statistics, shutil

BIN = sys.argv[1]
ROUNDS = int(sys.argv[2]) if len(sys.argv) > 2 else 5
STAGES = ["main", "server_db_open", "server_listening", "health_ok", "state_connected", "frame_first", "frame_ready", "frame_content"]

def kill_all():
    if os.name == "nt":
        subprocess.run(["taskkill", "/F", "/IM", os.path.basename(BIN)], capture_output=True)
    else:
        subprocess.run(["pkill", "-f", "apolloon-native"], capture_output=True)

def launch(slow):
    data = tempfile.mkdtemp(prefix="apolloon-probe-")
    with open(os.path.join(data, ".env"), "w") as f:
        f.write("PORT=5191\n")
    env = dict(os.environ, APOLLOON_STARTUP_TRACE="1", APOLLOON_LATENCY_TRACE="1", APOLLOON_UPDATE_CHECK="0",
               CLUSTER_ENABLED="true", APOLLOON_NATIVE_DATA=os.path.join(data, "app.db"))
    if slow:
        env["APOLLOON_PROBE_SLOW"] = "1"
    marks, other = {}, []
    t0 = time.time() * 1e6
    proc = subprocess.Popen([BIN], env=env, stdout=subprocess.DEVNULL, stderr=subprocess.PIPE, stdin=subprocess.DEVNULL)
    done = threading.Event()
    def read():
        for raw in proc.stderr:
            line = raw.decode(errors="replace").strip()
            parts = line.split()
            if len(parts) >= 3 and parts[0] == "APOLLOON_STARTUP":
                marks.setdefault(parts[1], (int(parts[2]) - t0) / 1000)
                if parts[1] == "frame_content":
                    done.set()
            elif not line.startswith("APOLLOON_LATENCY") and len(other) < 15:
                other.append(line)
    threading.Thread(target=read, daemon=True).start()
    done.wait(8)
    time.sleep(0.3)
    proc.kill()
    proc.wait()
    kill_all()
    time.sleep(1.0)
    shutil.rmtree(data, ignore_errors=True)
    return marks, other

def show(label, marks):
    print(f"{label:12s} " + " ".join(f"{s}:{marks[s]:.0f}" for s in STAGES if s in marks), flush=True)

kill_all()
results = {"base": [], "head": []}
for i in range(ROUNDS + 1):
    for mode in ["base", "head"] if i % 2 == 0 else ["head", "base"]:
        marks, other = launch(mode == "base")
        show(("cold " if i == 0 else "") + mode, marks)
        if i == 0 and other:
            print("  stderr:", " | ".join(other), flush=True)
        if i > 0:
            results[mode].append(marks)
print("\nmedian (min-max) over", ROUNDS, "warm runs, ms after spawn")
for stage in STAGES:
    row = []
    for mode in ["base", "head"]:
        vals = [m[stage] for m in results[mode] if stage in m]
        row.append(f"{statistics.median(vals):7.0f} ({min(vals):.0f}-{max(vals):.0f}) n={len(vals)}" if vals else "      -")
    print(f"{stage:17s} base {row[0]:28s} head {row[1]}")
