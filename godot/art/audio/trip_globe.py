"""The snow globe: Flurry's voice, snow, glass and the announcer's nine calls.

Run python art/audio/trip_globe.py <take folder> from godot/. Takes are local
ElevenLabs recordings as raw 16-bit PCM: effects in stereo at 44.1 kHz, say_*
in mono at 24 kHz. Only NumPy and SciPy are needed. No network, no credits.
"""
import json
from pathlib import Path
import sys
import wave

import numpy as np
from scipy.signal import butter, fftconvolve, resample_poly, sosfilt

HZ = 44100
AUDIO = Path(__file__).resolve().parents[2]/"audio"
# name in the game: take, playback speed (lower is a bigger animal), longest seconds, level
PRINTS = {
    "flurry_greet": ("greet", .86, 2.6, .17), "flurry_growl": ("growl", .84, 1.3, .15),
    "flurry_heave": ("heave", .88, 1.0, .14), "flurry_dizzy": ("dizzy", .88, 2.0, .15),
    "flurry_ouch": ("ouch", .88, .9, .16), "flurry_happy": ("happy", .88, 2.7, .17),
    "flurry_slide": ("slide", .92, 1.6, .16), "snow_splat_1": ("splat", 1., .7, .15),
    "snow_splat_2": ("splat", .86, .8, .15), "snow_burst": ("bigsplat", .92, 1.4, .19),
    "snow_scoop": ("scoop", 1., 1., .16), "snow_launch_1": ("launch", 1., .8, .17),
    "snow_launch_2": ("launch", .9, .85, .17), "globe_tip": ("tip", .95, 2.6, .16),
    "globe_shake": ("shake", .92, 3., .19),
}


# Measured against Bobbin's court, so Flurry isn't the shy one.
GAIN = {"flurry": 1.26, "globe": 1.24, "snow": 1.16, "amb": .74}


def save(name, pcm):
    pcm = np.asarray(pcm)
    with wave.open(str(AUDIO/(name+".wav")), "wb") as f:
        f.setnchannels(1 if pcm.ndim == 1 else 2)
        f.setsampwidth(2)
        f.setframerate(HZ)
        f.writeframes((np.clip(pcm, -.98, .98)*32767).astype("<i2").tobytes())
    return {"gain": GAIN.get(name.split("_")[0], 1.0), "start": 0, "end": round(len(pcm)/HZ, 5)}


def effect(take, speed, longest, level):
    x = take.mean(1)
    x = resample_poly(x, 1000, round(1000*speed)) if speed != 1 else x
    x = sosfilt(butter(2, 45, "high", fs=HZ, output="sos"), x)
    loud = np.flatnonzero(abs(x) > abs(x).max()*.02)
    x = x[max(0, loud[0]-int(.006*HZ)):min(loud[-1]+int(.05*HZ), loud[0]+int(longest*HZ))].copy()
    x[:int(.003*HZ)] *= np.linspace(0, 1, int(.003*HZ))
    tail = min(len(x)//3, int(.16*HZ))
    x[-tail:] *= np.linspace(1, 0, tail)**1.5
    power = fftconvolve(x**2, np.ones(4410)/4410, "same").max()**.5
    x *= level/power
    # Round off the odd spike in place of turning the whole take down.
    return np.where(abs(x) > .6, np.sign(x)*(.6+.32*np.tanh((abs(x)-.6)/.32)), x)


def bed(take, seconds=19.0, blend=2.4):
    n, k = int(seconds*HZ), int(blend*HZ)
    x = take[int(.6*HZ):int(.6*HZ)+n+k]
    assert len(x) == n+k
    ramp = np.sqrt(np.linspace(0, 1, k))[:, None]
    out = x[:n].copy()
    out[:k] = x[:k]*ramp + x[n:]*ramp[::-1]
    return out*(.042/np.sqrt((out**2).mean()))


def call(take):
    x = resample_poly(take, 147, 80)
    edge = np.flatnonzero(abs(x) > abs(x).max()*.009)
    x = x[max(0, edge[0]-int(.044*HZ)):edge[-1]+int(.086*HZ)]
    level = fftconvolve(x**2, np.ones(13230)/13230, "same").max()**.5
    return x*min(.205/level, .915/abs(x).max())


def main():
    folder = Path(sys.argv[1])
    path = AUDIO/"sounds.json"
    sounds = json.loads(path.read_text(encoding="utf8"))

    def raw(name):
        return np.fromfile(folder/(name+".pcm"), "<i2").astype(float)/32768

    for name, (take, *how) in PRINTS.items():
        sounds[name] = save(name, effect(raw(take).reshape(-1, 2), *how))
    sounds["amb_snowglobe"] = save("amb_snowglobe", bed(raw("amb").reshape(-1, 2)))
    for f in sorted(folder.glob("say_*.pcm")):
        name = f.stem if "map_" in f.stem else f.stem.replace("say_", "say_trip_")
        sounds[name] = save(name, call(raw(f.stem)))
    path.write_text(json.dumps(sounds, indent=1), encoding="utf8", newline="\n")
    print(len(PRINTS)+1, "sounds,", len(list(folder.glob("say_*.pcm"))), "calls")


if __name__ == "__main__":
    main()
