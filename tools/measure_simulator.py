"""Run against a booted, idle test simulator with a Debug build. Use its UDID."""
from pathlib import Path
import statistics
import subprocess
import sys
import tempfile
import time

device, bundle = sys.argv[1:]
app = "com.coulsonz.ParentStrength"


def sim(*args):
    return subprocess.check_output(["xcrun", "simctl", *args], text=True).strip()


def sample(workout):
    args = ["-demo", "workout", "-demoAt", "280"] if workout else []
    # simctl resolves its stdout path inside the simulated filesystem.
    tmp = Path.home() / "Library/Developer/CoreSimulator/Devices" / device / "data/tmp"
    with tempfile.NamedTemporaryFile(dir=tmp) as file:
        log = Path(file.name)
        start = time.time()
        pid = sim("launch", "--stdout=/private/tmp/" + log.name, device, app,
                  "-measureHome", "YES", *args).split()[-1]
        try:
            for _ in range(300):
                _, marker, timestamp = log.read_text().partition("Root appeared at ")
                if marker and "\n" in timestamp:
                    break
                time.sleep(0.02)
            else:
                raise RuntimeError("Missing Debug RootView launch marker")
            ms = round(1000 * (float(timestamp.split()[0]) - start))
            rss = []
            for _ in range(20 if workout else 6):
                time.sleep(0.5)
                kib = int(subprocess.check_output(["ps", "-o", "rss=", "-p", pid]))
                rss.append(round(kib / 1024, 1))
            print("workout" if workout else "home", ms, "ms, RSS MiB", rss, flush=True)
            return ms
        finally:
            sim("terminate", device, app)
            time.sleep(0.5)


sim("install", device, bundle)
print("Home median ms", statistics.median(sample(False) for _ in range(5)), flush=True)
sample(True)
