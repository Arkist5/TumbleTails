"""Royal Rumpus foley. Run python art/audio/make_castle.py from godot/.
No external recordings. The little king chirps up a fifth for a catch,
down a fourth for an interception. The alarm shares the score's A and E.
"""
import json
from pathlib import Path

import numpy as np
from scipy.io import wavfile
from scipy.signal import fftconvolve
from make_sounds import (
    RATE, band, bubble, env, high, low, noise, norm, pink, ring, rng, room,
    t, tone, wind,
)


def blank(s):
    return np.zeros(int(s * RATE))


def put(track, at, note):
    i = round(RATE * at)
    n = min(len(note), len(track) - i)
    if n > 0:
        track[i:i + n] += note[:n]


def shape(s, a, d):
    return (1 - np.exp(-t(s) / a)) * np.exp(-t(s) / d)


def thump(f, d):
    s = d * 5.0
    body = tone(f * (1 + 1.35 * np.exp(-52 * t(s))), s)
    return (body + 0.62 * norm(low(pink(s), f * 6))) * shape(s, .002, d)


def bell(f):
    s = 1.12
    bronze = [(f * ratio, a, d) for (ratio, a, d) in (
        (.5, .38, .33), (1, 1., .34), (1.196, .16, .115), (1.5, .19, .23),
        (2.005, .70, .37), (2.56, .19, .11), (3.221, .23, .21), (4.17, .28, .1))]
    strike = .93 * band(noise(s), 400, 5300) * np.exp(-t(s) * 147)
    return ring(bronze, s) * (1 - np.exp(-t(s) * 706)) + strike


def brass(f, length):
    """A small horn, the bright partials bloom only when the player blows hard."""
    s = length + 0.06
    breath = env(s, [(0, 0), (.032, 1), (.063, .81), (.13, .85), (length, .72), (s, 0)])
    hz = f * (1 - .09 * np.exp(-t(s) * 69) + .006 * tone(5.4, s))
    partials = sum(
        gain * tone(p * hz, s) * breath ** (p * .58)
        for p, gain in enumerate([.84, 1, .8, .59, .55, .46, .36, .21, .1, .08, .045], 1)
    )
    return .8 * partials + breath * .08 * band(noise(s), 400, 3200)


def alarm():
    main = blank(2.5)
    for i, (at, hz) in enumerate(((0, 880), (.20, 659.26), (.40, 880), (.80, 880), (1, 659.26), (1.20, 880))):
        put(main, at, .52 * bell(hz))
        put(main, at + .012, .40 * thump(83, .067))
        length = .14 if i % 3 < 2 else (.28 if i == 2 else .49)
        put(main, at + .013, .70 * brass(hz / 4, length))
        put(main, at + .024, .42 * brass(hz / 2.997, length))
    return room(main, .65, .29, 5200)


def syrup(s, depth, drops):
    """Turbulence underneath a field of big, viscous air pockets."""
    out = .55 * norm(wind(s, depth, 1)) + .5 * norm(low(pink(s), 217))
    for at in rng.uniform(0, s, drops):
        f = rng.uniform(70, 346)
        put(out, at, rng.uniform(.06, .39) * bubble(f, rng.uniform(.039, .144)))
    return out


def rush():
    s = 2.68
    x = syrup(s, 110 + 570 * (t(s) / s) ** 1.3, 174)
    for at in (0, .25, .5, .68, 1.1, 1.3, 1.42, 1.78, 2.0, 2.2):
        put(x, at, .52 * bubble(103 + 65 * at, .17))
    return x * env(s, [(0, 0), (.18, .5), (.78, .31), (2.26, 1), (s, 0)])


def wave():
    s = 1.84
    x = syrup(s, 1950 * np.exp(-t(s) * 2) + 171, 232)
    x += .4 * norm(wind(s, 1460 + 912 * tone(2.77, s), 1))
    x *= env(s, [(0, 0), (.12, 1), (.67, .45), (.86, .7), (s, 0)])
    put(x, .08, .7 * thump(78, .21))
    for at in rng.uniform(.64, 1.56, 54):
        put(x, at, .16 * bubble(rng.uniform(320, 965), .056))
    return room(x, .36, .12)


def wood(f, s=.235):
    out = ring([(f, 1, .046), (f * 1.61, .42, .025), (f * 2.7, .36, .035),
                (f * 4.16, .29, .021)], s)
    return out + .51 * band(noise(s), 800, 4900) * np.exp(-t(s) * 148)


def crumble(s, count):
    """A whole biscuit breaking into successively smaller bits."""
    x = blank(s)
    for j in range(count):
        q = rng.uniform(0, 1)
        grain = rng.uniform(.009, .068)
        centre = rng.uniform(780, 4800)
        dry = norm(band(noise(grain), .6 * centre, 1.85 * centre))
        bite = .35 * ring([(centre, 1, .003),
                           (centre * 1.7, .4, .002)], grain)
        put(x, s * q, (dry + bite) * shape(grain, .0008, .17 * grain) * rng.uniform(.1, 1.0))
    return x


def crack():
    s = .36
    x = crumble(s, 92) * np.exp(-t(s) * 8)
    for at, f in [(0, 839), (.035, 1247), (.049, 723), (.095, 1754)]:
        put(x, at, rng.uniform(.1, .4) * wood(f * rng.uniform(.88, 1.2), .082))
    put(x, .026, .59 * thump(162, .037))
    return room(x, .17, .16)


def biscuit():
    x = blank(.98)
    put(x, 0, .85 * crack())
    put(x, .034, .87 * thump(68, .15))
    put(x, .08, .73 * low(pink(.75), 820) * np.exp(-t(.75) * 4))
    for dt in (0, .07, .12, .21, .34, .48, .64):
        put(x, dt, .64 * np.exp(-3 * dt) * crack())
    for at in rng.uniform(.102, .71, 15):
        put(x, at, .22 * bubble(rng.uniform(168, 349), .086))
    return room(x, .46, .21)


def tremor():
    s = 1.735
    x = .7 * norm(low(pink(s), 160)) + .3 * crumble(s, 535)
    for at in (0, .27, .62, .87, 1.1, 1.28, 1.4, 1.48, 1.55):
        put(x, at, .47 * crack())
    return x * env(s, [(0, .6), (.35, .32), (1.52, 1), (s, .73)])


def ratchet():
    x = blank(.69)
    for i in range(10):
        at = .63 * (i / 10) ** .72
        put(x, at, .61 * wood(525 + 30 * i))
        put(x, at + .012, .47 * wood(235 - 7 * i))
    put(x, .58, .7 * thump(155, .048))
    return x


def roller():
    s = .9
    x = norm(wind(s, 370 + 95 * tone(8.15, s), 1))
    x *= .71 + .28 * tone(15, s)
    for at in np.arange(.0, .9, .068):
        put(x, at, .42 * wood(rng.uniform(152, 240), .116))
    return x * env(s, [(0, .23), (.09, 1), (.49, .63), (.69, .4), (s, 0)])


def wooden_hit():
    x = blank(.46)
    put(x, 0, .72 * wood(292))
    put(x, .007, .23 * wood(670))
    put(x, .017, thump(92, .09))
    put(x, .113, .48 * wood(373))
    put(x, .21, .21 * wood(227))
    return room(x, .41, .22)


def charge():
    s = .52
    hiss = norm(wind(s, 580 + 3330 * (t(s) / s) ** 2, 1))
    squeak = tone(188 + 383 * (t(s) / s) ** 1.4, s)
    x = (.6 * hiss + .24 * squeak) * env(s, [(0, 0), (.29, .72), (.473, 1), (s, 0)])
    put(x, 0, .45 * wood(420))
    return x


def cannon():
    s = .68
    pop = tone(71 + 570 * np.exp(-t(s) * 21), s) * shape(s, .002, .082)
    air = norm(wind(s, 140 + 2220 * np.exp(-t(s) * 5), 1)) * shape(s, .024, .19)
    x = 1.6 * air + .94 * pop
    put(x, 0, .43 * wood(280))
    put(x, .01, .77 * thump(92, .121))
    return room(x, .3, .19)


def cream():
    s = .58
    x = norm(band(noise(s), 380, 7300)) * shape(s, .001, .026)
    x += 1.4 * norm(wind(s, 770 + 710 * tone(9, s), 1)) * shape(s, .01, .118)
    for at in rng.uniform(.012, .42, 57):
        put(x, at, rng.uniform(.12, .49) * bubble(rng.uniform(210, 910), rng.uniform(.023, .063)) * np.exp(-5 * at))
    put(x, .016, .51 * thump(126, .058))
    return x


def chirp(f, ratio, s):
    freq = f * (1 + (ratio - 1) * (t(s) / s) ** .68) * (1 + .018 * tone(22, s))
    sung = tone(freq, s) + .4 * tone(2 * freq, s) + .18 * tone(3 * freq, s)
    return (sung + .08 * band(noise(s), 700, 2300)) * np.sin(np.pi * t(s) / s) ** .62


def whoosh():
    s = .5
    x = norm(wind(s, 370 + 1330 * (t(s) / s), 1)) * shape(s, .043, .19)
    put(x, 0, .34 * thump(173, .054))
    put(x, .075, .12 * chirp(446, 1.65, .24))
    return x


def catch(intercept=False):
    x = blank(.55)
    put(x, 0, .79 * thump(132, .045))
    put(x, 0, .42 * cream())
    for i, f in enumerate((659, 494) if intercept else (440, 659)):
        put(x, .046 + i * .114, .38 * wood(f))
        put(x, .055 + i * .114, .29 * chirp(f * .86, 1.23, .122 + i * .05))
    return room(x, .22, .13)


def hiccup():
    x = blank(1.325)
    for at, f in [(0, 373), (.49, 440), (.88, 565)]:
        put(x, at, .47 * bubble(f * .34, .104))
        put(x, at + .033, .38 * chirp(f * .91, 1.6, .118))
    put(x, .96, .22 * charge())
    return x


def belch():
    s = .87
    bend = env(s, [(0, 150), (.067, 99), (.3, 74), (.36, 92), (.57, 78), (.74, 142), (s, 206)])
    hz = bend * (1 + .13 * tone(24, s) + .17 * norm(low(noise(s), 160)))
    voiced = sum(tone(i * hz, s) / i ** .55 for i in range(1, 30))
    throat = 1.03 * band(voiced, 279, 546) + .54 * band(voiced, 940, 1265)
    glug = .37 * norm(wind(s, 528 + 216 * tone(6.3, s), 1))
    x = .39 * voiced + throat + glug
    x *= env(s, [(0, 0), (.045, 1), (.22, .84), (.55, .62), (.72, .41), (s, 0)])
    for at in rng.uniform(.017, .63, 17):
        put(x, at, .21 * bubble(rng.uniform(120, 341), .088))
    put(x, 0, 1.03 * thump(78, .16))
    put(x, .66, .25 * chirp(320, 1.7, .165))
    return room(x, .28, .20)


# Peak 300 ms RMS before soft limiting. The pre-fire sounds stay audible
# even on a small TV. Breaking two sections at once shares a mixer gap.
TAKES = {
    "castle_alarm": (alarm, .208), "choc_rush": (rush, .137), "choc_wave": (wave, .158),
    "wafer_crack_1": (crack, .143), "wafer_crack_2": (crack, .149),
    "wafer_break_1": (biscuit, .205), "wafer_break_2": (biscuit, .196),
    "wafer_rattle": (tremor, .133), "pin_wind": (ratchet, .160), "pin_roll": (roller, .149),
    "pin_thump": (wooden_hit, .189), "cream_wind": (charge, .148), "cream_fire": (cannon, .189),
    "cream_splat_1": (cream, .184), "cream_splat_2": (cream, .172),
    "king_pass": (whoosh, .161), "king_catch": (catch, .171),
    "king_pick": (lambda: catch(True), .17), "king_hiccup": (hiccup, .145), "king_burp": (belch, .203),
}


def master(x, level):
    # Keep bass impact but allow a TV speaker some headroom.
    x = high(x, 39)
    edge = int(.012 * RATE)
    x[-edge:] *= np.linspace(1, 0, edge)
    x[:24] *= np.linspace(0, 1, 24)
    window = np.ones(int(.3 * RATE)) / int(.3 * RATE)
    loudest = np.sqrt(fftconvolve(x ** 2, window).max())
    x = .92 * np.tanh((level / .92 / loudest) * x)
    assert np.isfinite(x).all() and abs(x).max() > .2
    return (x * 32767).astype(np.int16)


def main():
    index = Path("audio/sounds.json")
    info = json.loads(index.read_text(encoding="utf8"))
    for name, (fn, level) in TAKES.items():
        track = master(fn(), level)
        wavfile.write(f"audio/{name}.wav", RATE, track)
        info[name] = {"gain": 1.0, "start": 0, "end": round(len(track) / RATE, 3)}
    index.write_text(json.dumps(info, indent=1), encoding="utf8", newline="\n")


if __name__ == "__main__":
    main()
