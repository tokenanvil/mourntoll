"""CPU-Zeit der Release-App und GPU-Auslastung des gesamten Macs messen."""

import os
import re
import shutil
import statistics
import subprocess
import sys
import tempfile
import threading
import time
from pathlib import Path


def cpu_seconds(pid):
    value = subprocess.check_output(["ps", "-p", str(pid), "-o", "time="], text=True)
    minutes, seconds = value.strip().split(":")
    return 60 * int(minutes) + float(seconds)


def sample_gpu(stop, samples):
    while not stop.wait(0.2):
        data = subprocess.check_output(["ioreg", "-r", "-c", "IOAccelerator", "-d", "1"])
        match = re.search(rb'"Device Utilization %"=(\d+)', data)
        if match:
            samples.append(int(match[1]))


def report(game):
    samples = []
    stop = threading.Event()
    sampler = threading.Thread(target=sample_gpu, args=(stop, samples))
    sampler.start()
    completed = 0
    try:
        for line in game.stderr:
            if line.startswith("BEGIN "):
                start = time.monotonic()
                cpu = cpu_seconds(game.pid)
                first = len(samples)
            elif line.startswith("END "):
                elapsed = time.monotonic() - start
                load = 100 * (cpu_seconds(game.pid) - cpu) / elapsed
                readings = samples[first:]
                gpu = f"{statistics.mean(readings):.1f} %" if readings else "nicht verfügbar"
                print(f"{line[4:].strip()}  CPU {load:.1f} %  GPU gesamt {gpu}", flush=True)
                completed += 1
            else:
                print(line.rstrip(), flush=True)
        if game.wait() or completed != 12:
            raise SystemExit("Messlauf unvollständig. Das Spielfenster muss sichtbar bleiben.")
    finally:
        stop.set()
        sampler.join()


def measure(source, home):
    app = home / "Mourntoll.app"
    shutil.copytree(source, app)
    probe = home / "measure.gd"
    shutil.copyfile(Path(__file__).with_name(probe.name), probe)
    override = app / "Contents/Resources/override.cfg"
    override.write_text(f'[autoload]\nProbe="*{probe}"\n', encoding="utf-8")
    env = dict(os.environ, HOME=str(home), CFFIXED_USER_HOME=str(home))
    command = [app / "Contents/MacOS/Mourntoll", "--audio-driver", "Dummy"]
    with subprocess.Popen(command, env=env, stderr=subprocess.PIPE, text=True) as game:
        timeout = threading.Timer(105, game.terminate)
        timeout.start()
        try:
            report(game)
        finally:
            timeout.cancel()
            if game.poll() is None:
                game.terminate()


if __name__ == "__main__":
    source = Path(sys.argv[1]) if len(sys.argv) > 1 else Path("build/Mourntoll.app")
    with tempfile.TemporaryDirectory(dir="/private/tmp", prefix="mourntoll-") as work:
        measure(source, Path(work))
