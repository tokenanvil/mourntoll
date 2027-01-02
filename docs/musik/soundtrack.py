"""AAC-Fassung und samplegenaue Spielkopie für Godot 4.8 erzeugen."""

import argparse
import json
import subprocess
import wave
from pathlib import Path

import numpy as np

RATE = 44100


def encode(source: Path, target: Path):
    subprocess.run(
        [
            "ffmpeg", "-v", "error", "-n", "-i", str(source), "-vn",
            "-af", f"aresample={RATE}:osf=s16:dither_method=triangular:filter_size=64",
            "-ac", "2", "-c:a", "aac", "-profile:a", "aac_low", "-b:a", "256k", str(target),
        ],
        check=True,
    )


def game_loop(source: Path, target: Path):
    info = subprocess.check_output(
        [
            "ffprobe", "-v", "error", "-select_streams", "a", "-of", "json",
            "-show_entries", "stream=codec_name,profile,sample_rate,time_base,channels,duration_ts,bit_rate",
            str(source),
        ]
    )
    (track,) = json.loads(info)["streams"]
    if (
        track["codec_name"] != "aac"
        or track["profile"] != "LC"
        or int(track["sample_rate"]) != RATE
        or track["time_base"] != f"1/{RATE}"
        or track["channels"] != 2
        or abs(int(track["bit_rate"]) - 256000) > 5000
    ):
        raise ValueError(f"{source} muss AAC-LC mit 256 kbit/s, 44,1 kHz und Stereo enthalten.")
    # Der M4A-Container gibt die Nutzlänge ohne Vorlauf und Füllsamples an.
    pcm = subprocess.check_output(
        ["ffmpeg", "-v", "error", "-xerror", "-i", str(source), "-f", "s16le", "-"]
    )
    if len(pcm) != 4 * track["duration_ts"] or len(pcm) < 4 * 96:
        raise ValueError(f"Unerwartete PCM-Länge für {source}")
    samples = np.frombuffer(pcm, dtype="<i2").reshape(-1, 2).copy()
    # Den kleinen Versatz nach AAC über die letzten gut 2 ms ausgleichen.
    tail = samples[-96:].astype(float)
    ramp = np.sin(np.linspace(0, np.pi / 2, len(tail))) ** 2
    tail += ramp[:, None] * (samples[0] - tail[-1])
    if tail.max() > 32767 or tail.min() < -32768:
        raise ValueError(f"Übersteuerung am Schleifenende von {source}")
    samples[-96:] = tail.round()
    with target.open("xb") as file, wave.open(file, "wb") as stream:
        stream.setparams((2, 2, RATE, 0, "NONE", ""))
        stream.writeframes(samples.tobytes())
        # Godot liest an loop_end bereits das erste Stereopaar der Wiederholung.
        stream.writeframes(samples[0].tobytes())
    return len(samples)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("source", type=Path)
    parser.add_argument("target", type=Path)
    args = parser.parse_args()
    match (args.source.suffix, args.target.suffix):
        case (".wav", ".m4a"):
            encode(args.source, args.target)
        case (".m4a", ".wav"):
            print("loop_end =", game_loop(args.source, args.target))
        case _:
            parser.error("WAV nach M4A oder M4A nach WAV angeben.")
