"""Reads any sound through ffmpeg and writes ogg or wav. Sounds are 48 kHz float arrays of shape (n, channels)."""
import os
import subprocess
from pathlib import Path

import numpy as np
from scipy.ndimage import map_coordinates
from scipy.signal import butter, fftconvolve, sosfilt

SR = 48000
HERE = Path(__file__).resolve().parent
RAW = Path(os.environ.get("SOUND_RAW", HERE / "raw"))   # what get.py downloads, not in git


def read(path, ch=2):
    raw = subprocess.run(["ffmpeg", "-v", "error", "-i", str(path), "-f", "f32le", "-ac", str(ch), "-ar", str(SR), "-"], capture_output=True, check=True).stdout
    return np.frombuffer(raw, np.float32).reshape(-1, ch).astype(float)


def write(path, a, q=5):
    a = np.asarray(a)
    a = a[:, None] if a.ndim == 1 else a
    code = ["-c:a", "libvorbis", "-q:a", str(q)] if str(path).endswith(".ogg") else []
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "f32le", "-ac", str(a.shape[1]), "-ar", str(SR), "-i", "-", *code, "-map_metadata", "-1", "-fflags", "+bitexact", str(path)], input=a.astype(np.float32).tobytes(), check=True)


def band(a, lo=None, hi=None, order=2):
    if lo:
        a = sosfilt(butter(order, lo, "high", fs=SR, output="sos"), a, axis=0)
    if hi:
        a = sosfilt(butter(order, hi, "low", fs=SR, output="sos"), a, axis=0)
    return a


def speed(a, ratio):
    """Plays a faster (ratio > 1) or slower, as a tape would."""
    at = np.arange(0, len(a) - 2, ratio)
    return np.stack([map_coordinates(a[:, c], [at], order=3) for c in range(a.shape[1])], 1)


def room(seconds, dark, rng, pre=0.02):
    """The echo of a place that is not there: noise that dies away, the high part first."""
    n = int(seconds * SR)
    t = np.arange(n) / SR
    out = np.zeros((n, 2))
    for lo, hi, life in ((120, 500, 1.0), (500, 2000, 0.8), (2000, dark, 0.45)):
        out += band(rng.standard_normal((n, 2)), lo, hi) * np.exp(-6.9 * t / (seconds * life))[:, None]
    out = np.concatenate([np.zeros((int(pre * SR), 2)), out])
    return out / np.sqrt((out ** 2).sum(0))


def wet(a, ir):
    return fftconvolve(a, ir, axes=0)
