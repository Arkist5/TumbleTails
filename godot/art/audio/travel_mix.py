"""Small workbench shared by the five sets of stage sounds.

The inputs are the locally recorded raw_*.mp3 effects in the sound lab.
No service access. The game uses just the prints in audio/ and loads no
Python. Mono spot effects are placed by the game, stereo beds by the mix.
"""

import json
import subprocess
import tempfile
from fractions import Fraction
from pathlib import Path

import numpy as np
from make_castle import shape
from make_sounds import RATE, band, high, low, noise, norm, pink, ring, t, tone
from scipy.io import wavfile
from scipy.signal import fftconvolve, resample_poly


def pitch(x, speed):
    """Change the speed of the original performance without looping it."""
    if speed == 1:
        return x
    ratio = Fraction(float(speed)).limit_denominator(440)
    return resample_poly(x, ratio.denominator, ratio.numerator)


def fade(x, front=0.001, back=0.025):
    a, b = min(round(RATE * front), len(x)), min(round(RATE * back), len(x))
    if a:
        x[:a] *= np.sin(np.linspace(0.0, np.pi / 2.0, a)) ** 2
    if b:
        x[-b:] *= np.cos(np.linspace(0.0, np.pi / 2.0, b)) ** 2
    return x


class Library:
    def __init__(self, folder, ffmpeg):
        self.folder = Path(folder)
        self.ffmpeg = ffmpeg
        self._takes = {}

    def _load(self, name):
        if name in self._takes:
            return self._takes[name]
        path = self.folder / ("raw_" + name + ".mp3")
        buf = subprocess.check_output(
            [self.ffmpeg, "-v", "error", "-i", str(path), "-ar", str(RATE), "-ac", "1", "-f", "s16le", "-"]
        )
        self._takes[name] = np.frombuffer(buf, dtype="<i2").astype(float) / 32768
        return self._takes[name]

    def __call__(self, name, speed=1.0, start=0.0, end=None, attack=0.00038, release=0.04):
        full = self._load(name)
        first, last = round(start * RATE), (len(full) if end is None else round(end * RATE))
        return norm(fade(pitch(full[first:last].copy(), speed), attack, release))


def note(midi):
    return 440 * 2 ** ((midi - 69) / 12.0)


def chink(f, size=0.31, woody=False):
    """Ceramic or wooden key, with a brief hammer attack."""
    s = 3.95 * size
    partials = (
        [(1.0, 1.0, 0.94), (2.79, 0.64, 0.36), (5.36, 0.24, 0.19), (1.99, 0.15, 0.52)]
        if woody
        else [
            (1.0, 1.0, 1.0),
            (2.01, 0.34, 0.53),
            (3.006, 0.15, 0.46),
            (5.84, 0.19, 0.32),
            (6.87, 0.11, 0.17),
        ]
    )
    sound = ring([(f * r, a, size * d) for r, a, d in partials if r * f < 17000], s)
    hit = low(noise(s), 4400) * np.exp(-t(s) * 122)
    return norm(fade(sound + 0.61 * hit, 0.0005))


def keys(notes, gap=0.081, size=0.197, wood=False, lift=0.96):
    return stack(*[(gap * i, lift**i, chink(note(n), size, wood)) for i, n in enumerate(notes)])


def pluck(f, size=0.113):
    s = size * 4.3
    x = t(s)
    strike = np.exp(-x * 49.0)
    out = tone(f * (1 + 0.045 * strike), s)
    out += 0.51 * tone(2.003 * f, s) + 0.31 * tone(3.012 * f, s) + 0.15 * tone(4.015 * f, s)
    return norm(out * shape(s, 0.0017, size) + 0.58 * band(noise(s), 750, 4600) * strike)


def glide(a, b, s, depth=0.22, curve=1.0):
    u = t(s) / s
    f = a * (b / a) ** (u**curve)
    wave = tone(f, s) + depth * tone(2.005 * f, s) + 0.05 * tone(3.001 * f, s)
    return norm(wave * np.sin(np.pi * u) ** 0.76)


def swish(s=0.34, f=1700, rise=0.4):
    x = t(s) / s
    mask = np.sin(np.pi * x) ** 1.411
    mix = norm(band(pink(s), 170, f)) * (1.0 - rise * x)
    mix += norm(band(noise(s), f * 0.8, f * 2.5)) * (0.15 + rise * x)
    return norm(mix * mask)


def stack(*layers):
    """List of (offset in seconds, relative peak, wave)."""
    sounds = [(round(at * RATE), level, x) for at, level, x in layers]
    out = np.zeros(max(i + len(x) for i, _, x in sounds))
    for i, level, x in sounds:
        out[i : i + len(x)] += level * norm(x)
    return out


def rms(x):
    return float(np.sqrt(np.mean(x * x) + 1e-14))


def match(x, loud=0.1):
    return x * (loud / rms(x))


def tile(x, seconds, overlap=0.14):
    """Create a steadier undercurrent from a moving motor or train."""
    n = min(int(RATE * overlap), len(x) // 3)
    stride = len(x) - n
    cycle = x.copy()
    mix = np.linspace(0.0, np.pi * 0.5, n)
    cycle[:n] = x[-n:] * np.cos(mix) + x[:n] * np.sin(mix)
    return np.resize(cycle[:stride], int(seconds * RATE))


class Scene:
    """Stereo background assembled from several different local sources."""

    def __init__(self, seconds):
        self.data = np.zeros((int(seconds * RATE), 2))
        self.length = seconds

    def place(self, at, side, volume, source):
        start = round(at * RATE)
        left = min(len(source), len(self.data) - start)
        if left <= 0:
            return
        pan = np.pi / 4 * (side + 1.0)
        self.data[start : start + left] += norm(source)[:left, None] * volume * [np.cos(pan), np.sin(pan)]

    def bed(self, level, generator):
        for i in range(2):
            self.data[:, i] += match(generator(self.length)[: len(self.data)], level)

    def print(self, average=-29.0):
        out = np.column_stack([high(self.data[:, i], 43) for i in (0, 1)])
        out *= min(10 ** (average / 20) / rms(out), 0.74 / abs(out).max())
        return out


class Printing:
    def __init__(self, out, ffmpeg):
        self.out = Path(out)
        self.ffmpeg = ffmpeg
        self.out.mkdir(exist_ok=True, parents=True)
        self.book = self.out / "sounds.json"
        self.sounds = json.loads(self.book.read_text(encoding="utf8")) if self.book.exists() else {}

    def __call__(self, name, raw, level=0.17, cutoff=55):
        x = high(raw, cutoff)
        # Normalise by the busiest 300 ms. A short transient stays crisp,
        # and a low thump can't drive the tiny TV speakers into distortion.
        window = np.ones(int(RATE * 0.3)) / int(RATE * 0.3)
        loud = np.sqrt(fftconvolve(x * x, window).max())
        gain = min(level / loud, 1.77 / abs(x).max())
        x = 0.925 * np.tanh(x * gain / 0.925)
        end = np.flatnonzero(abs(x) > 0.003)[-1]
        x = fade(x[: end + round(RATE * 0.065)], 0.00037, 0.018)
        self._write(name, x, False)

    def ambience(self, name, x):
        self._write("amb_" + name, x, True)

    def _write(self, name, x, compressed):
        assert np.isfinite(x).all() and 0.02 <= abs(x).max() < 1.0 and len(x) > RATE * 0.035, name
        pcm = np.round(x * 32767).astype("<i2")
        path = self.out / (name + ".wav")
        if compressed:
            with tempfile.TemporaryDirectory() as tmp:
                source = Path(tmp) / "in.wav"
                wavfile.write(source, RATE, pcm)
                subprocess.run(
                    [
                        self.ffmpeg,
                        "-v",
                        "error",
                        "-y",
                        "-i",
                        source,
                        "-map_metadata",
                        "-1",
                        "-codec:a",
                        "libmp3lame",
                        "-q:a",
                        "3",
                        path.with_suffix(".mp3"),
                    ],
                    check=True,
                )
        else:
            wavfile.write(path, RATE, pcm)
        self.sounds[name] = {"gain": 1.0, "start": 0, "end": round(len(x) / RATE, 5)}
        print(
            f"{name:19s} {len(x) / RATE:6.3f} s    peak {20 * np.log10(abs(x).max()):5.1f}    "
            f"mean {20 * np.log10(rms(x)):5.1f} dB",
            flush=True,
        )

    def finish(self):
        self.book.write_text(json.dumps(self.sounds, indent=1), encoding="utf8", newline="\n")
