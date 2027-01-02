"""Partitur von Mourntoll. Erzeugt neue Mischungen außerhalb der Spielquellen."""

import struct
import tempfile
from collections import defaultdict
from pathlib import Path

from synth import mix

# General-MIDI-Programm, Panorama, relative Lautstärke für die eigene Synthese
PARTS = {
    "Ruf": (42, 0, 1.05),
    "Cello": (42, 0.18, 0.88),
    "Bass": (43, -0.04, 0.74),
    "Laute": (24, 0.39, 0.43),
    "Querfloete": (73, -0.17, 1.24),
    "Bratsche": (41, -0.27, 0.77),
    "Streicher": (48, 0.17, 0.58),
    "Geigen": (40, -0.48, 0.57),
    "Horn": (60, 0.25, 0.84),
    "Chor": (52, 0.09, 0.58),
    "Trommel": (47, -0.14, 1.32),
    "Metall": (11, 0.34, 0.38),
    "Pizzicato": (45, -0.27, 0.74),
    "Zweite Geigen": (40, 0.45, 0.47),
}

# Bass und drei Oberstimmen als MIDI-Notennummern
D = (38, 53, 57, 62)
C = (36, 52, 55, 60)
B = (34, 50, 53, 57)
G = (31, 50, 55, 58)
F = (41, 53, 57, 60)
S = (33, 52, 57, 62)
E = (40, 52, 55, 60)
H = (34, 53, 58, 62)
J = (36, 55, 60, 64)
DM = (38, 57, 62, 65)
K = (43, 55, 58, 62)


class Score:
    def __init__(self, title: str, bars: int, tempo: int = 80, meter: int = 4):
        self.title = title
        self.tempo = tempo
        self.meter = meter
        self.length = bars * meter
        self.tracks = defaultdict(list)

    def note(self, part: str, beat: float, key: int, duration: float, velocity: int):
        if key:
            self.tracks[part].append((beat, key, duration, velocity))

    def line(self, part, beat, notes, velocity):
        """Paar aus MIDI-Ton und Vierteln. Ton 0 lässt eine Pause."""
        for key, duration in notes:
            self.note(part, beat, key, duration * 0.946, velocity)
            beat += duration

    def call(self, part, beat, root=62, velocity=76, stretch=1):
        for start, offset, duration, accent in [
            (0, 0, 1.5, 0),
            (1.5, -2, 0.5, -10),
            (2, -5, 1, -2),
            (3, 2, 1, 4),
            (4, 0, 1.45 if self.meter == 3 else 2.6, -6),
        ]:
            self.note(
                part,
                beat + stretch * start,
                root + offset,
                duration * 0.95 * stretch,
                velocity + accent,
            )

    def bow(self, chord, t, d, v, part="Streicher"):
        for i, n in enumerate(chord[1:]):
            self.note(part, t + i * 0.025, n, d - 0.11 - i * 0.025, v - i * 2)

    def strings(self, chord, t, d, v):
        self.note("Bass", t, chord[0], d - 0.13, v)
        self.bow(chord, t, d, v - 6)

    def arpeggio(self, chord, t, v, count=8):
        for i, j in enumerate([0, 2, 1, 3, 2, 1, 3, 2][:count]):
            self.note(
                "Laute",
                t + i * 0.5,
                chord[j] + (12 if j == 0 else 0),
                0.8 if i == 0 else 0.44,
                v + [6, -4, 0, 2, -2, -7, 4, -2][i],
            )

    def midi(self) -> bytes:
        def chunk(tag, data):
            return tag + struct.pack(">I", len(data)) + data

        def track(name, events, setup=()):
            previous = 0
            data = bytearray(b"\x00\xff\x03" + vlq(len(name)) + name.encode("ascii"))
            for message in sorted(setup):
                data += b"\x00" + message
            for t, event in sorted(events):
                tick = round(t * 480)
                data += vlq(tick - previous) + event
                previous = tick
            return chunk(b"MTrk", data + vlq(self.length * 480 - previous) + b"\xff\x2f\x00")

        mid = chunk(b"MThd", struct.pack(">HHH", 1, len(self.tracks) + 1, 480))
        mid += track(
            self.title,
            [
                (0, b"\xff\x51\x03" + round(60e6 / self.tempo).to_bytes(3, "big")),
                (0, bytes([255, 88, 4, self.meter, 2, 24, 8])),
                (0, bytes([255, 89, 2, 255, 1])),  # d-Moll
            ],
        )
        for index, (part, notes) in enumerate(self.tracks.items()):
            program, pan, gain = PARTS[part]
            channel = 9 if part == "Trommel" else index + int(index >= 9)
            setup = [
                bytes([192 + channel, program]),
                bytes([176 + channel, 10, round(64 + pan * 63)]),
                bytes([176 + channel, 7, round(95 * gain)]),
            ]
            events = []
            ends = {}
            for start, n, d, v in sorted(notes):
                if start < ends.get(n, 0):
                    raise ValueError(f"{self.title}, {part}: doppelte Note {n} bei {start}")
                ends[n] = start + d
                events.extend(
                    [
                        (start, bytes([144 + channel, n, v])),
                        (start + d, bytes([128 + channel, n, 0])),
                    ]
                )
            # Controller vor dem ersten Anschlag auf demselben Tick ausgeben.
            mid += track(part, events, setup)
        return mid


def vlq(n: int) -> bytes:
    if n < 0:
        raise ValueError("Note reicht über das Ende der Schleife hinaus")
    v = [n % 128]
    while n > 127:
        n >>= 7
        v.insert(0, 128 + n % 128)
    return bytes(v)


def ruf() -> Score:
    score = Score("ruf", 2)
    score.call("Querfloete", 0, 74)
    return score


def theme() -> Score:
    score = Score("theme", 30)
    score.call("Ruf", 0, 50, 89)
    score.line("Ruf", 8, [(53, 1.5), (52, 0.5), (48, 1), (55, 1), (53, 2), (52, 1), (48, 1)], 76)
    score.call("Ruf", 16, 50, 81)
    score.line("Bratsche", 6, [(57, 1), (60, 1), (62, 3), (60, 0.5), (58, 0.5), (57, 2.7)], 48)
    score.line("Bratsche", 21, [(57, 2), (53, 1), (55, 2), (58, 1), (62, 1), (60, 3)], 57)
    for i, ch in enumerate([D, B, F, C, B, DM, G, S, D, S]):
        if i:
            score.note("Bass", 4 * i, ch[0], 3.7, 46 + i * 2)
        if i > 1:
            score.bow(ch, i * 4, 4, 36 + 2 * i)
        if i >= 6:
            score.arpeggio(ch, i * 4, 48 + i, 6)
    score.call("Querfloete", 40, 74, 83)
    score.line(
        "Querfloete",
        47,
        [(69, 0.5), (72, 0.5), (77, 2.5), (76, 0.5), (72, 1), (74, 1.5), (72, 0.5), (69, 1.3)],
        76,
    )
    score.call("Querfloete", 56, 77, 80)
    score.line(
        "Querfloete",
        63,
        [(72, 0.5), (70, 0.5), (69, 2), (67, 1), (65, 1), (64, 1.5), (69, 0.5), (67, 1.4)],
        74,
    )
    for i, ch in enumerate([DM, J, F, G, H, C, D, S, F, E]):
        t = 40 + i * 4
        score.arpeggio(ch, t, 59 if i < 8 else 48)
        if i not in (0, 4):
            score.bow(ch, t, 4, 43)
        score.note("Cello", t, ch[0] + 12, 3.8, 53)
    score.line("Horn", 70, [(50, 2), (53, 2), (57, 1.5), (60, 0.5), (62, 3)], 59)
    for i, ch in enumerate([D, B, G, S, H, J, DM, S, D, D]):
        t = 80 + i * 4
        if i < 9:
            score.strings(ch, t, 4, 62 if i < 7 else 50)
        if i in (0, 2, 4, 5, 6):
            score.note("Trommel", t, 36, 1.8, 66 + i)
        if i in (1, 2, 3, 4, 5, 6, 7):
            score.note("Geigen", t, ch[3] + 12, 3.88, 51 + i)
    for t, v in [(80, 90), (96, 92), (108, 59)]:
        score.call("Ruf", t, 50, v)
        if t < 108:
            score.call("Horn", t, 62, v - 8)
    score.line("Bratsche", 86, [(57, 1.5), (58, 0.5), (62, 2), (65, 1), (64, 1), (61, 2.6)], 70)
    score.line("Geigen", 112, [(69, 2), (65, 2), (62, 1.6)], 40)
    return score


def village() -> Score:
    score = Score("village", 20, 75, 3)
    for t in (0, 24):
        score.line(
            "Querfloete",
            t,
            [
                (69, 1.5),
                (72, 0.5),
                (74, 0.75),
                (0, 0.25),
                (76, 0.5),
                (74, 0.25),
                (72, 0.25),
                (69, 1.3),
            ],
            76,
        )
        score.line(
            "Laute",
            t + 5.5,
            [
                (60, 0.5),
                (65, 0.5),
                (69, 0.5),
                (72, 0.75),
                (69, 0.25),
                (65, 0.5),
                (62, 0.5),
                (60, 1.1),
            ],
            82,
        )
        score.line(
            "Querfloete",
            t + 10,
            [(67, 0.5), (69, 0.5), (70, 0.5), (72, 0.5), (74, 1.5), (72, 0.5), (69, 1), (67, 1.7)],
            69,
        )
        score.line(
            "Laute",
            t + 16,
            [(55, 0.5), (57, 0.5), (60, 0.5), (65, 1.25), (64, 0.25), (60, 0.5), (57, 0.5)],
            78,
        )
        if t:
            score.call("Cello", t, 50, 73)
            score.call("Querfloete", t + 18, 74, 72)
        else:
            score.line(
                "Querfloete", t + 20, [(69, 0.5), (72, 0.5), (76, 1.5), (74, 0.5), (72, 0.68)], 66
            )
    for i, ch in enumerate([F, J, F, C, K, J, F, C, DM, J, F, C, H, C, D, S, H, G, D, S]):
        t = i * 3
        if i not in (2, 3, 6, 10, 11, 14, 16, 18, 19):
            score.arpeggio(ch, t, 62, 2 if i in (5, 13) else 4 if i in (1, 9) else 6)
        if i not in (8, 9, 19):
            score.note("Cello", t, ch[0] + (12 if i < 8 else 0), 2.6, 45 + i % 3 * 3)
        if i not in (1, 6, 8, 15):
            score.bow(ch, t, 3, 42 + i % 5)
    score.line(
        "Querfloete", 49, [(65, 0.75), (67, 0.25), (69, 1), (70, 0.67), (69, 0.33), (65, 1.4)], 64
    )
    score.line(
        "Laute", 54, [(50, 1), (57, 0.5), (62, 0.5), (65, 1), (64, 0.75), (60, 0.25), (57, 0.7)], 80
    )
    return score


def crypt() -> Score:
    score = Score("crypt", 20, 60, 3)
    for i in range(5):
        t = i * 12
        score.line(
            "Bass",
            t,
            [(38, 2), (45, 1), (41, 2), (43, 1), (40, 2), (34, 1), (33, 3)],
            64 + [1, 5, 2, 7, -4][i],
        )
        if i != 0:
            score.note("Cello", t, 50, 1.84, 55)
            score.line(
                "Cello",
                t + 2,
                [(57, 1), (53, 1.5), (52, 0.5), (50, 1), (48, 2), (50, 1), (45, 2.7)],
                55,
            )
        if i in (1, 2, 3):
            for j, ch in enumerate([D, H, C, S]):
                score.bow(ch, t + 3 * j, 3, 47 + (3 if i == 3 else 0), "Chor")
        if i in (1, 3):
            score.call("Bratsche", t, 62, 65 if i == 1 else 71)
        if i == 2:
            score.call("Bratsche", t, 62, 60, stretch=2)
        if i in (2, 3):
            score.line("Geigen", t, [(69, 5.75), (67, 3), (64, 3)], 48)
    score.line("Bratsche", 18, [(55, 2), (57, 1), (52, 2.8)], 46)
    score.line("Bratsche", 42, [(60, 2), (58, 1), (57, 2), (52, 1), (50, 2.9)], 52)
    return score


def salt() -> Score:
    score = Score("salt", 16, 100)
    rests = [(3, 7), (0, 1, 6), (0, 1, 2, 5)]
    for i, ch in enumerate([D, H, G, S, D, J, G, S, D, C, H, G, DM, H, C, S]):
        t = i * 4
        for j, (part, n) in enumerate(
            [("Bratsche", ch[1]), ("Zweite Geigen", ch[2] + 12), ("Geigen", ch[3] + 12)]
        ):
            if i < j or i >= 15 - j or i in (3, 7, 11) or (i in (4, 8) and j > 0):
                continue
            for k in range(8):
                if k in rests[j]:
                    continue
                score.note(
                    part,
                    t + k * 0.5,
                    n,
                    0.22 + (k % 2) * 0.06,
                    50 + 5 * (k % 3) + 4 * (i // 8) - j * 3,
                )
        if i % 4 in (0, 2):
            score.note("Bass", t, ch[0], 3.24, 54)
        if i in (3, 7, 11, 15):
            for dt, n, v in [(0.5, 64, 61), (1.5, 62, 56)]:
                score.note("Metall", t + dt, n, 0.28, v)
    for t in (4, 20, 36, 52):
        first, second = ("Cello", "Pizzicato") if t in (4, 36) else ("Pizzicato", "Cello")
        score.line(first, t, [(62, 1.5), (60, 0.5), (57, 1)], 78)
        score.line(second, t + 3, [(64, 1), (62, 2)], 76)
    for t in (0, 16, 32, 48):
        score.line(
            "Pizzicato", t, [(38, 1), (50, 0.5), (53, 0.5), (57, 1), (53, 0.5), (52, 0.5)], 57
        )
    return score


def foundry() -> Score:
    score = Score("foundry", 18, 75)
    for i, ch in enumerate([D, D, B, C, D, G, S, S, D, B, G, S, D, C, H, G, D, S]):
        t = i * 4
        for j, (dt, d) in enumerate([(0, 0.82), (1, 0.34), (1.5, 0.36), (2, 0.81), (3, 0.78)]):
            n = ch[0] if j != 4 or i % 2 == 0 else ch[0] + 7
            score.note("Bass", t + dt, n, d, [75, 54, 60, 66, 59][j])
            score.note("Cello", t + dt, n + 12, d * 0.94, [62, 50, 51, 60, 55][j])
        if i not in (6, 7, 8, 9, 17):
            score.note("Trommel", t, 36, 1.2, 88 if i % 2 == 0 else 76)
            if i in (3, 5, 11, 13, 15):
                score.note("Trommel", t + 2.5, 36, 0.65, 68)
        if i in (4, 5, 10, 11, 12, 13, 14, 15, 16):
            score.bow(ch, t, 4, 50 + i)
    for t, v in [(8, 73), (24, 68), (40, 82), (48, 81), (56, 85)]:
        score.call("Bratsche", t, 62, v)
        if t >= 40:
            score.call("Geigen", t, 74, v - 6)
        if t >= 48:
            score.call("Zweite Geigen", t, 62, v - 10)
    score.line("Bratsche", 32, [(57, 2), (53, 1), (52, 1), (50, 3)], 61)
    return score


def bell() -> Score:
    score = Score("bell", 24)
    for i, ch in enumerate(
        [DM, J, H, G, D, C, H, S, D, J, F, G, B, C, S, S, DM, J, H, K, D, C, H, S]
    ):
        t = i * 4
        score.note("Bass", t, ch[0], 3.86, 73 if i < 8 or i >= 16 else 46)
        if i < 8 or i >= 16:
            score.bow(ch, t, 2.15, 61 if i < 16 else 68)
            score.bow(ch, t + 2.25, 1.72, 53 if i < 16 else 57)
            if i % 2 == 0 and i < 22:
                score.note("Trommel", t, 36, 1.65, 79)
        if 8 <= i < 16:
            score.bow(ch, t, 4, 49, "Chor")
        if i in (1, 3, 5, 7, 9, 11):
            score.note("Geigen", t, ch[3] + 12, 3.8, 58 if i < 8 else 43)
        if 14 <= i < 22:
            for j in range(6):
                score.note(
                    "Geigen", t + j * 2 / 3, ch[[2, 1, 3, 2, 3, 1][j]] + 12, 0.53, 52 + (j % 3) * 3
                )
                if i >= 16:
                    score.note("Zweite Geigen", t + j * 2 / 3, ch[[1, 2, 1, 3, 1, 2][j]], 0.56, 55)
    for t, v in [(0, 80), (16, 78), (32, 64), (48, 59), (64, 90), (80, 88)]:
        score.call("Cello", t, 50, v)
        if t not in (32, 48):
            score.call("Horn", t, 62, v + 3)
        if t >= 64:
            score.call("Bratsche", t, 62, v - 9)
    score.line("Horn", 8, [(58, 2), (60, 1.5), (62, 0.5), (67, 2.5), (65, 0.5), (62, 1)], 73)
    score.line("Horn", 24, [(62, 2), (65, 2), (64, 2), (61, 1.2)], 75)
    score.line("Bratsche", 39, [(57, 1), (60, 2), (65, 2), (62, 3.75)], 60)
    score.line("Horn", 56, [(52, 2), (57, 2), (60, 2), (64, 1.7)], 55)
    score.line("Horn", 72, [(65, 2), (67, 1), (69, 1), (70, 2), (69, 1), (65, 1)], 82)
    score.line("Cello", 88, [(46, 2), (50, 1), (53, 1), (52, 2), (45, 1.8)], 71)
    return score


def main():
    root = Path(tempfile.mkdtemp(prefix="mourntoll-musik-"))
    print(root, flush=True)
    for create in (ruf, theme, village, crypt, salt, foundry, bell):
        score = create()
        (root / (score.title + ".mid")).write_bytes(score.midi())
        if create != ruf:
            mix(root, score.title, score.tempo, score.length, score.tracks, PARTS)


if __name__ == "__main__":
    main()
