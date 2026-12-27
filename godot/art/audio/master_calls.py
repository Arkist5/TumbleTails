"""Set in-points, out-points and level for local announcer takes.

Run python art/audio/master_calls.py <take folder> from godot/. The takes are
named say_trip_*.mp3, say_castle_*.mp3 and say_map_*.mp3. The original MP3s
go straight into the game, with start/end/gain held in the audio catalogue.
No re-encoding or network access. Requires NumPy, SciPy and FFmpeg.
"""
from argparse import ArgumentParser
import json
from pathlib import Path
import shutil
import subprocess

import numpy as np
from scipy.signal import fftconvolve

HZ = 44100
AUDIO = Path(__file__).resolve().parents[2] / "audio"


def trim(source, ffmpeg, target=.205):
    pcm = subprocess.check_output([ffmpeg, "-v", "error", "-i", source, "-ar", str(HZ),
                                   "-ac", "1", "-f", "f32le", "-"])
    take = np.frombuffer(pcm, dtype="<f4").astype(float)
    peak = abs(take).max()
    if not .08 < peak < 1.05 or len(take) < HZ // 5:
        raise ValueError(f"Check {source.stem} before adding")
    # Include the quiet consonants. Give the engine a little extra space
    # after the last syllable, especially for an S or a trailing T.
    edges = np.flatnonzero(abs(take) > peak * .009)
    begin = max(0., edges[0] / HZ - .044)
    end = min(len(take) / HZ, edges[-1] / HZ + .086)
    window = np.ones(int(.30 * HZ)) / int(.30 * HZ)
    level = np.sqrt(fftconvolve(take ** 2, window).max())
    gain = min(target / level, .915 / peak)
    print(f"{source.stem:34} {begin:.3f} + {end-begin:.3f} s  "
          f"level {20*np.log10(level*gain):5.1f} dB  peak {20*np.log10(peak*gain):5.1f} dB")
    return {"gain": round(gain, 4), "start": round(begin, 4), "end": round(end, 4)}


def main():
    parser = ArgumentParser()
    parser.add_argument("folder", type=Path)
    parser.add_argument("--ffmpeg", default="ffmpeg")
    parser.add_argument("--check", action="store_true")
    args = parser.parse_args()
    path = AUDIO / "sounds.json"
    sounds = json.loads(path.read_text(encoding="utf8"))
    for source in sorted(args.folder.glob("say_*.mp3")):
        target = AUDIO / source.name
        if target.exists() and source.read_bytes() != target.read_bytes():
            raise ValueError(f"Another take of {source.stem} already in the game")
        sounds[source.stem] = trim(source, args.ffmpeg)
        if not args.check and not target.exists():
            shutil.copyfile(source, target)
    if not args.check:
        path.write_text(json.dumps(sounds, indent=1), encoding="utf8", newline="\n")


if __name__ == "__main__":
    main()
