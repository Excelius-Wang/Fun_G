"""Four tunes for Greystone on a piano alone, to choose from before anything is arranged.
Usage: sketch.py <lamp|bowls|shore|late> <out.m4a|out.ogg>, or sketch.py check to look for clashes without playing.
The theme they answer is in docs/design/greystone.md. Recordings: VCSL Grand Piano, Kawai, CC0,
fetched by ../scene-kit/sound/get.py; SOUND_RAW says where if not there."""
import re
import subprocess
import sys
from pathlib import Path

import numpy as np
from scipy.ndimage import map_coordinates

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "scene-kit/sound"))
from lib import RAW, SR, band, read, room, wet

STEP = dict(zip("C Db D Eb E F Gb G Ab A Bb B C# D# F# G# A#".split(), [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 1, 3, 6, 8, 10]))


def midi(n):
    m = re.fullmatch(r"([A-G][b#]?)(\d)", n)
    return STEP[m[1]] + 12 * (int(m[2]) + 1)


# A bar is: melody "note:beats", r is a rest. Chords "beat bass | notes under the tune".
# A second name after + is played softly together with the melody note.
TUNES = {
    # The shape C A C F climbs a step each time it comes back, then sinks home and stops one note short.
    "lamp": dict(beat=60 / 84, swing=0.5, shift=0, hand="roll", bars=[
        ("C5:1.5 A4:.5 C5:1 F5:1", "0 F2 | A3 D4 G4"),
        ("E5:2 C5:1.5 r:.5", "0 A2 | G3 C4 E4"),
        ("D5:1.5 Bb4:.5 D5:1 G5:1", "0 Bb2 | F3 C4 D4"),
        ("F5:1 E5:1 C5:2", "0 C3 | Bb3 D4 F4 ; 1 C3 | Bb3 E4 G4"),
        ("F5:1.5 D5:.5 F5:1 A5:1", "0 D3 | F3 A3 C4"),
        ("G5:1.5 E5:.5 C5:2", "0 A2 | G3 C4 E4 ; 2 D3 | F#3 C4 Eb4"),
        ("D5:1 F5:.5 D5:.5 C5:1 A4:1", "0 G2 | F3 A3 D4 ; 2 C3 | Bb3 D4 E4"),
        ("G4:2.5 r:.5 A4:.5 Bb4:.5", "0 C3 | Bb3 D4 F4"),
        ("C5:1.5 A4:.5 C5+A4:1 F5+A4:1", "0 F2 | A3 D4 G4"),
        ("E5+C5:1 F5:.5 E5:.5 C5:1.5 r:.5", "0 A2 | G3 C4 E4"),
        ("D5:1.5 Bb4:.5 D5+Bb4:1 G5+D5:1", "0 Bb2 | F3 C4 D4"),
        ("F5+D5:1 E5:1 C5:1 C5:.5 D5:.5", "0 C3 | Bb3 D4 F4 ; 1 C3 | Bb3 E4 G4"),
        ("F5:1.5 D5:.5 F5+C5:1 C6+F5:1", "0 D3 | F3 A3 C4"),
        ("A5+E5:1 G5:.5 E5:.5 C5:1 D5:.5 E5:.5", "0 A2 | G3 C4 E4 ; 2 D3 | F#3 A3 C4"),
        ("D5:1 F5:.5 A5:.5 G5+Bb4:1 F5:1", "0 G2 | F3 A3 D4 ; 2 C3 | Bb3 D4 F4"),
        ("E5:4", "0 Bb2 | A3 D4 F4")]),
    # One short figure with a skip in it, said again a step higher each bar, as people talk over a counter.
    "bowls": dict(beat=60 / 90, swing=0.6, shift=-2, hand="comp", bars=[
        ("E5:1 D5:.5 E5:1 G4:1.5", "0 C3 | E3 B3 D4"),
        ("B4:1 C5:.5 D5:1 G#4:1.5", "0 B2 | A3 D4 F4 ; 2 E2 | G#3 D4 E4"),
        ("C5:1 D5:.5 E5:1 A4:1.5", "0 A2 | G3 C4 E4"),
        ("D5:1 E5:.5 F5:1 Bb4:1.5", "0 G2 | F3 Bb3 D4 ; 2 C3 | Bb3 D4 F4"),
        ("A5:1.5 G5:.5 E5:1 C5:1", "0 F2 | A3 C4 E4"),
        ("G5:1.5 E5:.5 C#5:1 E5:1", "0 E2 | G3 B3 D4 ; 2 A2 | G3 C#4 E4"),
        ("F5:1 E5:.5 D5:1 A4:1.5", "0 D3 | F3 A3 C4 ; 2 G2 | F3 A3 C4"),
        ("G4:2.5 r:1 D5:.5", "0 C3 | E3 A3 D4"),
        ("E5:1 D5:.5 E5:1 G5:1.5", "0 C3 | E3 B3 D4"),
        ("B4:1 C5:.5 D5:1 G#4:1.5", "0 B2 | A3 D4 F4 ; 2 E2 | G#3 D4 E4"),
        ("C5:1 D5:.5 E5:1 A5+E5:1.5", "0 A2 | G3 C4 E4"),
        ("G5:1 F5:.5 D5:1 Bb4:1.5", "0 G2 | F3 Bb3 D4 ; 2 C3 | Bb3 D4 F4"),
        ("A5+E5:1 C6:.5 A5:.5 G5+C5:1 E5:1", "0 F2 | A3 C4 E4"),
        ("G5:1.5 E5:.5 C#5:1 E5:1", "0 E2 | G3 B3 D4 ; 2 A2 | G3 C#4 E4"),
        ("F5+A4:1 E5:.5 D5:1 E5:1.5", "0 D3 | F3 A3 C4 ; 2 G2 | F3 A3 D4"),
        ("r:.5 D5:.5 E5:3", "0 G2 | F3 A3 D4")]),
    # A wide reach up and a slow way back, over a left hand that rocks like water.
    "shore": dict(beat=60 / 74, swing=0.5, shift=0, hand="wave", bars=[
        ("G4:1 Eb5:2 D5:1", "0 C3 | G3 Bb3 Eb4"),
        ("C5:1.5 Bb4:.5 C5:2", "0 Ab2 | Eb3 G3 C4"),
        ("G4:1 Bb4:1 Eb5:1.5 F5:.5", "0 G2 | Eb3 Bb3 Eb4"),
        ("F5:1 Eb5:1 D5:2", "0 Bb2 | F3 Bb3 Eb4 ; 2 Bb2 | F3 Bb3 D4"),
        ("G4:1 Eb5:2 D5:1", "0 C3 | G3 Bb3 Eb4"),
        ("C5:1 D5:.5 Eb5:.5 G5:2", "0 Ab2 | Eb3 G3 C4"),
        ("Ab5:1.5 G5:.5 F5:1 C5:1", "0 F2 | Eb3 Ab3 C4"),
        ("Eb5:1 F5:2 r:1", "0 Bb2 | Ab3 C4 Eb4"),
        ("G4:1 Eb5+G4:2 D5:1", "0 C3 | G3 Bb3 Eb4"),
        ("C5+Eb4:1.5 D5:.5 Eb5:2", "0 Ab2 | Eb3 G3 C4"),
        ("Bb4:1 G5+Bb4:2 F5:1", "0 G2 | Eb3 Bb3 Eb4"),
        ("Eb5:1 D5:1 F5+Bb4:2", "0 Bb2 | F3 Bb3 Eb4 ; 1 Bb2 | F3 Bb3 D4"),
        ("G5:1 C6+Eb5:2 Bb5:1", "0 C3 | G3 Bb3 Eb4"),
        ("C6+Eb5:1.5 Bb5:.5 G5+C5:2", "0 Ab2 | Eb3 G3 C4"),
        ("Ab5+C5:1 G5:.5 F5:.5 Eb5:1 C5:1", "0 F2 | Eb3 Ab3 C4"),
        ("Eb5:1 F5:3", "0 Bb2 | Ab3 C4 Eb4")]),
    # The same knock, twice on one note, evening after evening. Few notes, long gaps, and the last word is not said.
    "late": dict(beat=60 / 66, swing=0.5, shift=0, hand="still", bars=[
        ("B4:.5 B4:1.5 A4:1 G4:1", "0 G2 | D3 B3"),
        ("D4:3 r:1", "0 C3 | E3 G3"),
        ("E4:.5 E4:1.5 G4:1 A4:1", "0 A2 | E3 C4"),
        ("B4:3 r:1", "0 E2 | G3 D4"),
        ("B4:.5 B4:1.5 A4:1 G4:1", "0 C3 | E3 G3 B3"),
        ("E4:3 r:1", "0 A2 | E3 G3 C4"),
        ("E4:.5 E4:1.5 G4:1 B4:1", "0 C3 | E3 G3 B3"),
        ("A4:3 r:1", "0 D3 | G3 A3 D4 ; 2 D3 | F#3 A3 D4"),
        ("D5:.5 D5:1.5 B4:1 A4:1", "0 B2 | D3 G3 D4"),
        ("G4:3 r:1", "0 C3 | E3 G3 D4"),
        ("C5:.5 C5:1.5 B4:1 G4:1", "0 A2 | E3 G3 C4"),
        ("A4:3 r:1", "0 D3 | G3 A3 C4 ; 2 D3 | F#3 A3 C4"),
        ("B4:.5 B4:1.5 A4:1 G4:1", "0 G2 | D3 B3 D4"),
        ("D5:3 r:1", "0 E2 | G3 B3 D4"),
        ("E4:.5 E4:1.5 G4:1 B4:1", "0 A2 | E3 G3 C4"),
        ("A4:4", "0 C3 | E3 G3 D4")]),
}


def score(tune):
    """Everything as (beat, midi, beats, loudness, part)."""
    t, out = TUNES[tune], []
    last = len(t["bars"]) - 1
    for b, (top, under) in enumerate(t["bars"]):
        at, grow = 0.0, (0.86 if b < 8 else 1.0) * (1.08 if b % 8 in (4, 5) else 1.0)
        for word in top.split():
            names, beats = word.split(":")
            if names != "r":
                first, *more = names.split("+")
                strong = 1.0 if beats and float(beats) >= 1 else 0.84
                out.append((b * 4 + at, midi(first) + t["shift"], float(beats), 0.92 * grow * strong, "top"))
                out += [(b * 4 + at, midi(m) + t["shift"], float(beats), 0.32 * grow, "with") for m in more]
            at += float(beats)
        assert at == 4, (tune, b + 1, at)
        parts = [p.split("|") for p in under.split(";")]
        starts = [float(p[0].split()[0]) for p in parts] + [4.0]
        for i, (head, notes) in enumerate(parts):
            s, e, low, up = starts[i], starts[i + 1], midi(head.split()[1]) + t["shift"], [midi(n) + t["shift"] for n in notes.split()]
            new = i == 0 or head.split()[1] != parts[i - 1][0].split()[1]
            put = lambda q, m, v: out.append((b * 4 + q, m, e - q, 0.55 * v * grow, "under"))   # well under the tune, which is what is being chosen
            if b == last:
                put(0, low, .5); [put(0.25 + .25 * k, m, .32) for k, m in enumerate(up)]
            elif t["hand"] == "roll":            # bass, then the chord opens like a hand
                if new:
                    put(s, low, .55)
                if e - s >= 3:
                    [put(s + .5 * (k + 1), m, .34) for k, m in enumerate(up)]
                    if b >= 8:
                        put(s + 2, low + 12 if low + 12 < min(up) else up[0], .30); put(s + 2.5, up[1], .28); put(s + 3, up[2], .28)
                elif e - s >= 2:
                    [put(s + .5 * (k + 1), m, .34) for k, m in enumerate(up)]
                else:
                    [put(s, m, .30) for m in up]
            elif t["hand"] == "still":           # a low note, then the rest of the chord once the tune has spoken
                if new:
                    put(s, low, .5)
                if b >= 8 and e - s > 2:
                    [put(s + .5 * (k + 1), m, .30) for k, m in enumerate(up)]; put(s + 2.5, up[1], .24)
                else:
                    [put(s + (2 if e - s > 2 else .5 if new else 0), m, .28) for m in up]
            elif t["hand"] == "comp":            # bass on the beat, chord just after it, as in a small cafe
                put(s, low, .58)
                [put(s + 1.5 if e - s > 2 else s + .5, m, .32) for m in up]
                if e - s > 2:
                    put(s + 2.5, low + 7, .36); [put(s + 3, m, .26) for m in up]
                elif b >= 8:
                    [put(s + 1.5, m, .22) for m in up[1:]]
            else:                                # up and down, eight to the bar
                line = [low, up[0], up[1], up[2], up[1], up[0]] if e - s <= 2 else [low, up[0], up[1], up[2], up[1], up[2], up[1], up[0]]
                for k in range(int((e - s) * 2)):
                    if k == 0 and not new:
                        put(s, up[0], .3)
                    else:
                        put(s + k / 2, line[k % len(line)], .52 if k == 0 else .29)
    return sorted(out)


def check(tune):
    """A half step across octaves held against the tune is what sounds wrong. Also how far the tune moves."""
    notes, bad = score(tune), []
    for a, m, l, _, p in notes:
        if p != "top":
            continue
        for a2, m2, l2, _, p2 in notes:
            both = min(a + l, a2 + l2) - max(a, a2)
            if p2 != "top" and both >= 0.5 and (m - m2) % 12 == 1 and m > m2 and l >= 1:
                bad.append("bar %d beat %.1f: %d over %d for %.1f" % (a // 4 + 1, a % 4 + 1, m, m2, both))
    top = [m for _, m, _, _, p in notes if p == "top"]
    jumps = np.abs(np.diff(top))
    print("%s: %d notes in the tune, range %d half steps, steps %d%%, skips %d%%, wider than a fifth %d; %.0f s; clashes: %s" % (
        tune, len(top), max(top) - min(top), 100 * np.mean(jumps <= 2), 100 * np.mean((jumps > 2) & (jumps <= 7)), (jumps > 7).sum(), 64 * TUNES[tune]["beat"], bad or "none"))


def pitch(a, guess):
    """Where the overtones of a recording line up best, in half steps from the guess."""
    x = a[int(0.1 * SR):int(0.1 * SR) + 2 ** 17].mean(1)
    x = np.abs(np.fft.rfft(x * np.hanning(len(x)), 2 ** 19))
    tries = np.arange(-0.4, 0.41, 0.01)
    f = 440 * 2 ** ((guess - 69 + tries[:, None]) / 12) * np.arange(1, 6)
    return tries[np.argmax((x[np.round(f * 2 ** 19 / SR).astype(int)] / np.sqrt(np.arange(1, 6))).sum(1))]


def piano(need):
    """The nearest recording of each note, one soft and one firm."""
    have = {}
    for f in sorted((RAW / "dust").glob("GPiano_sus_*.wav")):
        m = re.search(r"_([A-G]#?)(\d)_v(\d)_", f.name)
        have[STEP[m[1]] + 12 * (int(m[2]) + OCTAVE), int(m[3])] = f
    out = {}
    for m, v in need:
        near = min((k for k, layer in have if layer == v), key=lambda k: (abs(k - m), k))
        if (near, v) not in out:
            a = read(have[near, v])
            peak = np.abs(a).max()
            a = a[max(0, int(np.argmax(np.abs(a).max(1) > 0.05 * peak)) - 96):]
            out[near, v] = (a / np.sqrt((a[: SR] ** 2).mean()) * 0.1, pitch(a, near))
        out["for", m, v] = (near, v)
    return out


OCTAVE = 2   # the recordings call middle C C3, measured


def play(tune, path):
    t, notes = TUNES[tune], score(tune)
    rng = np.random.default_rng(1223)
    end = max(a + l for a, _, l, _, _ in notes)

    def when(b):
        whole, half = divmod(b, 1)
        half = half * 2 * t["swing"] if half <= .5 else t["swing"] + (half - .5) * 2 * (1 - t["swing"])
        lean = 0.10 * max(0, b % 32 - 29) + (0.18 * max(0, b - end + 5) ** 1.4 if b > end - 5 else 0)    # slows into the end of each half
        return (whole + half) * t["beat"] + 0.4 + (0.20 if b >= 32 else 0) + lean * t["beat"] * 0.5
    bank = piano({(m, 3 if p == "top" else 2) for _, m, _, _, p in notes})
    out = np.zeros((int((when(end) + 7) * SR), 2))
    for a, m, l, v, part in notes:
        near, layer = bank["for", m, 3 if part == "top" else 2]
        src, wrong = bank[near, layer]
        start = when(a) + rng.normal(0, 0.005) + (0.0 if part == "top" else 0.008)
        hold = when(a + l) - when(a) + (0.06 if part == "top" else 0.10) + (4.5 if a + l >= end else 0)
        n = int((hold + 0.35) * SR)
        x = np.arange(n) * 2 ** ((m - near - wrong) / 12)
        x = x[x < len(src) - 2]
        s = np.stack([map_coordinates(src[:, c], [x], order=3) for c in (0, 1)], 1)
        off = min(len(s), int(0.35 * SR))
        s[-off:] *= np.cos(np.linspace(0, np.pi / 2, off))[:, None] ** 2
        s = band(s, None, 2600 + 6500 * v, 1) * v * rng.uniform(0.93, 1.05)
        i = int(start * SR)
        out[i:i + len(s)] += s[: len(out) - i]
    out = out + 0.16 * wet(out, room(1.5, 5200, rng))[: len(out)]
    fade = int(2.0 * SR)
    out[-fade:] *= np.linspace(1, 0, fade)[:, None]
    code = ["-c:a", "aac", "-b:a", "192k", "-movflags", "+faststart"] if str(path).endswith(".m4a") else ["-c:a", "libvorbis", "-q:a", "6"]
    raw = (out / np.abs(out).max() * 0.5).astype(np.float32).tobytes()
    seen = subprocess.run(["ffmpeg", "-hide_banner", "-f", "f32le", "-ac", "2", "-ar", str(SR), "-i", "-", "-af", "ebur128=peak=true", "-f", "null", "-"], input=raw, capture_output=True).stderr.decode()
    lufs, peak = float(re.findall(r"I:\s+(-?[\d.]+) LUFS", seen)[-1]), float(re.findall(r"Peak:\s+(-?[\d.]+) dBFS", seen)[-1])
    gain = min(-19 - lufs, -1.5 - peak)
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "f32le", "-ac", "2", "-ar", str(SR), "-i", "-", "-af", "volume=%.2fdB" % gain, *code, "-map_metadata", "-1", str(path)], input=raw, check=True)
    print("%s: %.1f s, %.1f LUFS, peak %.1f dB, furthest shift %.1f half steps, recordings off by up to %.2f" % (
        path, len(out) / SR, lufs + gain, peak + gain, max(abs(k[1] - v[0]) for k, v in bank.items() if k[0] == "for"), max(abs(v[1]) for k, v in bank.items() if k[0] != "for")))


if __name__ == "__main__":
    if sys.argv[1] == "check":
        for name in TUNES:
            check(name)
    else:
        play(sys.argv[1], sys.argv[2])
