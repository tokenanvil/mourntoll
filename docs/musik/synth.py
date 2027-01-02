"""Eigene Instrumente und Raumantwort für die sechs Partituren."""

import math
import re
import subprocess
import wave
from pathlib import Path

import numpy as np

pi = np.pi
sr = 24000


def noise(rng, n, f, width):
    x = rng.standard_normal(n)
    y = np.fft.irfft(
        np.fft.rfft(x) * np.exp(-0.5 * ((np.fft.rfftfreq(n, 1 / sr) - f) / width) ** 2), n
    )
    return y / np.std(y)


def synth(rng, part: str, n: int, d: float, v: float) -> np.ndarray:
    """Monosignal für MIDI-Note n, Dauer d in Sekunden und Anschlag v."""
    f = 440 * 2 ** ((n - 69) / 12)
    pluck = part in ("Laute", "Pizzicato")
    flute = part == "Querfloete"
    choir = part == "Chor"
    horn = part == "Horn"
    drum = part == "Trommel"
    metal = part == "Metall"
    bass = part in ("Bass", "Cello", "Ruf")
    solo = part in ("Cello", "Ruf", "Bratsche")
    end = 0.75 if drum else (0.52 if choir or pluck else 0.23)
    t = np.arange(round(sr * (d + end))) / sr
    x = t / d
    foot = np.clip(1 - (t - d) / end, 0, 1) ** 2

    def ramp(r):
        return np.sin(np.minimum(1, t / r) * pi / 2) ** 2

    a = v / 80
    if drum:
        y = sum(
            np.sin(2 * pi * (h * t + 1.23 * (1 - np.exp(-35 * t)))) * amp * np.exp(-fall * t)
            for h, amp, fall in [
                (53, 1.3, 4),
                (81, 0.5, 6),
                (117, 0.42, 4.3),
                (160, 0.27, 11),
                (257, 0.11, 15),
            ]
        )
        y += noise(rng, len(t), 310, 320) * 0.40 * np.exp(-15 * t) + noise(
            rng, len(t), 2100, 1800
        ) * 0.05 * np.exp(-42 * t)
        return a**1.5 * y * foot * ramp(0.005)
    if pluck or metal:
        y = 0
        for h in range(1, 14):
            if metal:
                freq = f * [1, 1.378, 2.911, 4.05, 4.82, 5.1, 7.77, 9, 10, 11, 12, 13, 14][h - 1]
            else:
                freq = f * h * (1 + 0.00009 * h * h)
            if freq > 8800:
                break
            fall = (19 if metal else 4.8 if part == "Pizzicato" else 2.8) + h * 1.14
            y += (
                np.sin(
                    2 * pi * (freq * t + 0.014 * (1 - np.exp(-80 * t))) + rng.uniform(-0.45, 0.45)
                )
                * math.sin(0.88 * h)
                * np.exp(-fall * t)
                / (h**0.75)
            )
        y += noise(rng, len(t), 1500, 1100) * 0.1 * np.exp(-88 * t)
        return a**1.4 * y * foot * ramp(0.002) * (2.0 if metal else 2.75)
    # Leicht gegeneinander verstimmte Stimmen mit eigenem Vibrato.
    count = 1 if flute else 5 if choir else 2 if horn or solo else 4
    y = 0
    attack = min(d * 0.39, 0.34 if choir else 0.085 if flute else 0.14 if horn else 0.108)
    for k in range(count):
        vib = rng.uniform(4.5, 5.75)
        z = rng.uniform(0, 2 * pi)
        pitch = (k - (count - 1) * 0.5) * (0.0038 if choir else 0.0026) + rng.normal(0, 0.0007)
        phase = f * (t * (1 + pitch) - 0.0012 * (1 - np.exp(-22 * t)))
        phase += (
            f
            * (0.00006 if horn else 0.00019 if not flute else 0.00012)
            * np.sin(2 * pi * vib * t + z)
            * ramp(0.42)
        )
        phase += f * 0.00017 * np.sin(2 * pi * rng.uniform(0.56, 1.6) * t + z)
        phase += rng.uniform(0, 1)
        shape = np.zeros(4096, complex)
        for h in range(1, min(85, int(9200 / f))):
            hz = h * f

            def gauss(c, b, hz=hz):
                return math.exp(-0.5 * ((hz - c) / b) ** 2)

            if choir:
                amp = (
                    0.15 + 1.6 * gauss(520, 115) + 1.2 * gauss(960, 115) + 0.65 * gauss(2550, 190)
                ) / h**0.96
            elif flute:
                amp = (1, 0.24, 0.14, 0.045, 0.04, 0.016, 0.009, 0.006)[h - 1] if h < 9 else 0
            elif horn:
                amp = (
                    (0.55 + 1.4 * gauss(435, 185) + 0.46 * gauss(950, 300))
                    * math.exp(-hz / (1080 * a))
                    / h**0.66
                )
            else:
                amp = (
                    (
                        0.58
                        + 1.25 * gauss(240 if bass else 480, 115)
                        + 0.8 * gauss(680, 95)
                        + 0.6 * gauss(1060, 156)
                        + 1.2 * gauss(2280, 370)
                    )
                    * math.exp(-hz / (2750 * a))
                    / h**0.98
                )
            shape[h] = amp * rng.uniform(0.76, 1.17) * np.exp(1j * rng.uniform(-pi, pi))
        table = np.fft.irfft(shape, 4096)
        table /= np.std(table)
        u = phase * 4096
        idx = u.astype(int)
        y += ((1 - u + idx) * table[idx % 4096] + (u - idx) * table[(idx + 1) % 4096]) * (
            1 + 0.11 * np.sin(t * vib * 2 * pi + z) + 0.16 * np.sin(t * 4 + z)
        )
    y /= math.sqrt(count)
    if flute:
        y += noise(rng, len(t), 1650, 880) * (0.06 + 0.17 * np.exp(-14 * t))
    elif not horn and not choir:
        y += noise(rng, len(t), 2100, 1300) * (0.018 + 0.13 * np.exp(-24 * t))
    env = 0.79 + 0.23 * np.sin(np.minimum(x, 1) * pi) + 0.08 * np.sin(t * 6)
    return 0.69 * a**1.55 * y * ramp(attack) * env * foot


def write(p, x):
    if np.max(abs(x)) >= 1:
        raise ValueError(f"Übersteuerung in {p}")
    with wave.open(str(p), "wb") as w:
        w.setparams((2, 2, sr, 0, "NONE", ""))
        w.writeframes((x * 32767).round().astype("<i2").tobytes())


def mix(base: Path, song: str, tempo: int, length: int, tracks, parts):
    rng = np.random.default_rng(1873)
    spb = 60 / tempo
    N = round(sr * length * spb)
    root = base / song
    root.mkdir(exist_ok=True)
    t = np.arange(N) / sr
    rt = {"crypt": 4.4, "foundry": 2.45, "bell": 3.3, "salt": 2.5, "theme": 3.2, "village": 1.9}[
        song
    ]
    halls = []
    # Separate frühe Reflexionen und Hallfahnen für beide Kanäle.
    for _ in range(2):
        ir = (
            noise(rng, N, 740, 1300)
            * np.exp(-6.9 * t / rt)
            * np.minimum(1, np.maximum(0, (t - 0.024) * 30))
        )
        ir *= 0.25 / np.linalg.norm(ir)
        for dt in [0.025, 0.044, 0.063, 0.089, 0.115]:
            ir[round(sr * (dt + 0.008 * rng.random()))] += 0.1
        halls.append(np.fft.rfft(ir))
    total = np.zeros((N, 2))
    names = []
    stem_peak = 0.0
    for index, (part, events) in enumerate(tracks.items()):
        _, pan, gain = parts[part]
        # Eine Sekunde Reserve für Ansatz und Ausklang der letzten Note.
        x = np.zeros(N + sr)
        for start, n, d, v in events:
            off = round((start * spb + rng.uniform(0.005, 0.032)) * sr)
            sound = synth(rng, part, n, d * spb, v + rng.uniform(-2, 2))
            x[off : off + len(sound)] += sound * gain
        # Ausklang umlegen. Die Faltung mit dem Hall ist bereits zyklisch.
        if song != "theme":
            x[: len(x) - N] += x[N:]
        x = x[:N]
        wet = 0.45 if part in ("Metall", "Trommel") else 1.17 if song == "crypt" else 0.79
        spec = np.fft.rfft(x)
        stereo = np.column_stack(
            [
                x * math.sqrt(1 + pan * p) + wet * np.fft.irfft(spec * hall, N)
                for p, hall in zip((-1, 1), halls)
            ]
        )
        if song == "theme":
            stereo *= np.minimum(1, (N / sr - t)[:, None] / 2) ** 2
        total += stereo
        name = root / (f"{index + 1:02} " + part)
        stem = stereo.astype("f")
        stem_peak = max(stem_peak, abs(stem).max())
        np.save(name, stem)
        names.append(name)
    peak = max(abs(total).max(), stem_peak)
    write(base / "intermediate.wav", total * 0.9 / peak)

    def ff(*args):
        return subprocess.run(
            ["ffmpeg", "-y", "-hide_banner", "-nostats", *map(str, args)],
            capture_output=True,
            check=True,
        ).stderr.decode()

    stats = ff("-i", base / "intermediate.wav", "-af", "ebur128=peak=true", "-f", "null", "-")
    (base / "intermediate.wav").unlink()
    levels = re.findall(r"I:\s+(-?[\d.]+) LUFS", stats)
    if not levels:
        raise ValueError(f"FFmpeg meldet keine integrierte Lautheit für {song}")
    level = float(levels[-1])
    target = -18.7 if song == "theme" else -21
    factor = min(0.915, 0.90 * 10 ** ((target - level) / 20)) / peak
    print(song, "LUFS", round(level + 20 * math.log10(factor * peak / 0.9), 1), flush=True)
    for name in names:
        stem = name.with_suffix(".npy")
        write(name.with_suffix(".wav"), np.load(stem) * factor)
        stem.unlink()
    write(base / (song + ".wav"), total * factor)
    ff(
        "-i",
        base / (song + ".wav"),
        "-ar",
        48000,
        "-c:a",
        "libmp3lame",
        "-b:a",
        "192k",
        base / (song + ".mp3"),
    )
