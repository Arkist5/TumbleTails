"""Master the Adventure score from local stereo WAVs. No service calls.

Use Python 3 with NumPy and SciPy and a build of ffmpeg with LAME.
The seven named source recordings remain in the private audio lab.
The game needs only the distributed MP3s and sounds.json.
"""
from argparse import ArgumentParser
from dataclasses import dataclass
import json
from pathlib import Path
import re
import subprocess
import tempfile

import numpy as np
from scipy.io import wavfile
from scipy.ndimage import gaussian_filter1d, maximum_filter1d, uniform_filter1d
from scipy.signal import butter, sosfilt

SR = 48000
FADE = .9  # seconds of overlap in front/sound/bed.gd
AUDIO = Path(__file__).resolve().parents[2] / "audio"


@dataclass(frozen=True)
class Cue:
    source: str
    bpm: int
    pulses: int   # number of beats from the first entry to the same spot next time around
    entry: float
    level: float
    offset: float = .0

    @property
    def end(self):
        return self.entry + self.pulses * 60 / self.bpm + FADE


# Each starts at the head, then overlaps the return by two or three notes.
# The first waltz gets the four-bar music box introduction only once.
CUES = {
    "bakery": Cue("Pastry", 144, 32 * 4, 5.65, -14.6),
    "express": Cue("Express", 152, 36 * 4, .44, -14.6),
    "bay": Cue("Islander", 116, 40 * 4, 6.20, -14.5),
    "factory": Cue("Clockwork", 128, 32 * 4, 7.07, -14.8),
    "bobbin": Cue("Rosette", 168, 40 * 3, 4.25, -14.5),
    "starfall": Cue("Rosette", 168, 38 * 3, .71, -14.6, 48.177),
    "last_stand": Cue("Rosette", 168, 46 * 3, .75, -14.0, 91.91),
    "chart": Cue("Compass", 96, 22 * 4, 3.79, -15.9),
    "wish": Cue("Wish", 120, 24 * 4, 1.11, -15.7, 1.77),
}


def frame(t):
    return round(t * SR)


def cut(track, at, remove, overlap):
    # Assemble two parts of a repeated bar. Let both transients ring.
    a, b, width = frame(at), frame(at + remove), frame(overlap)
    t = np.linspace(0, np.pi * .5, width, dtype=np.float32)[:, None]
    middle = track[a:a + width] * np.cos(t) + track[b:b + width] * np.sin(t)
    return np.concatenate((track[:a], middle, track[b + width:]))


def ride(track, changes):
    # Work at control rate. Maintain the same gain across the stereo pair.
    t, db = zip(*changes)
    gain = 10 ** (np.interp(np.arange(len(track)) / SR, t, db) / 20)
    track *= gain.astype(np.float32)[:, None]


def arrange(path, cue):
    rate, raw = wavfile.read(path, mmap=True)
    assert rate == SR and raw.dtype == np.int16 and raw.ndim == 2 and raw.shape[1] == 2
    x = raw[frame(cue.offset):].astype(np.float32) / 32768.
    if cue.source == "Clockwork":
        # Eight bars less of the solo percussion, before the bass re-enters.
        x = cut(x, 42.18, 15., .3)
        ride(x, [(36.95, 0), (37.76, 3.6), (44.72, 3.6), (45.04, 0)])
    if cue.source == "Wish":
        # The celesta and the brushed interlude were very quiet on TV speakers.
        ride(x, [(0, 15), (1.35, 14), (1.61, 0), (32.66, 0), (34.91, 9.5)])
    assert len(x) >= frame(cue.end), path
    x = x[:min(frame(cue.end + .18), len(x))]
    cleaned = sosfilt(butter(2, 27., btype="highpass", fs=SR, output="sos"), x, axis=0).astype(np.float32)
    # A slow ride lifts quiet passages under the arena sounds but preserves
    # short changes in dynamics, especially the brass answering the strings.
    block = SR // 50
    window = cleaned[:len(cleaned) // block * block].reshape(-1, block * 2)
    energy = np.mean(window ** 2, axis=1)
    rms = 10 * np.log10(gaussian_filter1d(energy, 24.) + 1e-10)
    gain = np.clip(.43 * (np.median(rms) - rms), -2.9, 4.4)
    if cue.source == "Rosette" and cue.offset == 0:
        gain[:180] = np.maximum(gain[:180], 3.8)
    gain = gaussian_filter1d(gain, 15.)
    ride(cleaned, [(i / 50, d) for i, d in enumerate(gain)])
    for part, duration in ((cleaned, .006), (cleaned[::-1], .054)):
        part[:frame(duration)] *= np.linspace(0, 1, frame(duration), dtype=np.float32)[:, None]
    return cleaned


def match_level(track, gain_db):
    # Stereo-linked lookahead, with an early attack and gentler release.
    x = track * (10 ** (gain_db * .05))
    peak = maximum_filter1d(np.max(np.abs(x), axis=1), frame(.05))
    ceiling = .83
    reduce = np.minimum(1., ceiling / np.maximum(peak, 1e-8))
    smooth = uniform_filter1d(uniform_filter1d(reduce, frame(.023)), frame(.02))
    x *= smooth[:, None]
    assert np.max(np.abs(x)) < .85
    return np.round(x * 32767).astype(np.int16)


def meter(ffmpeg, path):
    take = subprocess.run([ffmpeg, "-hide_banner", "-i", path, "-af", "ebur128=peak=true",
                           "-f", "null", "-"], check=True, capture_output=True)
    report = take.stderr.decode("utf8", "replace").rsplit("Summary:", 1)[-1]
    return tuple(float(re.search(key + r":\s+([-\d.]+)", report)[1]) for key in ("I", "LRA", "Peak"))


def main():
    parser = ArgumentParser(description=__doc__)
    parser.add_argument("directory", type=Path)
    parser.add_argument("names", nargs="*")
    parser.add_argument("--ffmpeg", default="ffmpeg")
    parser.add_argument("--out", type=Path, default=AUDIO)
    parser.add_argument("--listens", type=Path)
    args = parser.parse_args()
    names = args.names or CUES
    args.out.mkdir(exist_ok=True, parents=True)
    index = args.out / "sounds.json"
    bank = json.loads(index.read_text(encoding="utf8")) if index.exists() else {}
    master_list = args.directory / "masters.json"
    stems = {}
    if master_list.is_file():
        stems = {rec["k"]: Path(rec["wav"]).name for rec in json.loads(master_list.read_text(encoding="utf8"))}
    if args.listens:
        args.listens.mkdir(exist_ok=True, parents=True)
    with tempfile.TemporaryDirectory() as tmp:
        wav = Path(tmp) / "print.wav"
        for name in names:
            cue = CUES[name]
            source = args.directory / stems.get(cue.source, cue.source + ".wav")
            track = arrange(source, cue)
            wavfile.write(wav, SR, track)
            loudness = meter(args.ffmpeg, wav)[0]
            track = match_level(track, cue.level - loudness)
            wavfile.write(wav, SR, track)
            key = "music_" + name
            mp3 = args.out / (key + ".mp3")
            subprocess.run([args.ffmpeg, "-v", "error", "-y", "-i", wav, "-map_metadata", "-1",
                            "-codec:a", "libmp3lame", "-q:a", "2", mp3], check=True)
            level, lra, peak = meter(args.ffmpeg, mp3)
            decoded = subprocess.check_output([args.ffmpeg, "-v", "error", "-i", mp3,
                                               "-f", "s16le", "-ar", str(SR), "-ac", "2", "-"])
            assert abs(len(decoded) // 4 - len(track)) <= 1152
            gain = round(10 ** ((cue.level - level) * .05), 3)
            bank[key] = dict(gain=gain, opening=0., start=cue.entry, end=round(cue.end, 5), bpm=cue.bpm)
            print(f"{key:17} {cue.end:7.3f}s {level:5} LUFS   LRA {lra:4}   peak {peak:5} dBTP   gain {gain}", flush=True)
            if args.listens:
                # What the game plays across one seam, starting six seconds before it.
                samples = np.frombuffer(decoded, dtype="<i2").reshape(-1, 2).astype(np.float32) / 32768.
                a, b = frame(cue.end - FADE), frame(cue.entry)
                n = min(frame(FADE), len(samples) - a)
                phase = np.linspace(0, np.pi / 2, n)[:, None]
                seam = samples[a:a+n] * np.cos(phase) + samples[b:b+n] * np.sin(phase)
                listening = np.concatenate((samples[a-frame(6):a], seam, samples[b+n:b+n+frame(6)]))
                wavfile.write(args.listens / (key + "_join.wav"), SR, listening.astype(np.float32))
                wavfile.write(args.listens / (key + ".wav"), SR, track)
    index.write_text(json.dumps(bank, indent=1), encoding="utf8", newline="\n")


if __name__ == "__main__":
    main()
