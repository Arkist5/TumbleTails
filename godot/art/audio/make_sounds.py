"""Makes the element levels' sounds from nothing but maths, so they can be rebuilt and belong to us.
python art/audio/make_sounds.py   (from the godot folder; needs numpy and scipy)
Writes audio/<name>.wav and adds each to audio/sounds.json."""
import json
import sys
import numpy as np
from scipy.io import wavfile
from scipy.signal import butter, sosfilt, fftconvolve

RATE = 44100
rng = np.random.default_rng(24)


def t(s): return np.arange(int(s * RATE)) / RATE
def noise(s): return rng.standard_normal(int(s * RATE))


def pink(s):
    n = int(s * RATE)
    spectrum = np.fft.rfft(rng.standard_normal(n))
    f = np.fft.rfftfreq(n, 1 / RATE)
    return norm(np.fft.irfft(spectrum / np.sqrt(np.maximum(f, 25)), n))


def norm(x): return x / (np.abs(x).max() + 1e-9)


def band(x, low, high, order=2):
    return sosfilt(butter(order, [low, high], "band", fs=RATE, output="sos"), x)


def low(x, f, order=2): return sosfilt(butter(order, f, "low", fs=RATE, output="sos"), x)
def high(x, f, order=2): return sosfilt(butter(order, f, "high", fs=RATE, output="sos"), x)


def sweep_band(x, centre, width=0.7):
    """A band that glides: state-variable filter with the centre given for every sample."""
    out = np.zeros_like(x)
    lo = bd = 0.0
    f = 2 * np.sin(np.pi * np.minimum(centre, RATE / 7) / RATE)
    for i in range(len(x)):
        lo += f[i] * bd
        bd += f[i] * (x[i] - lo - width * bd)
        out[i] = bd
    return out


def env(s, points):
    at, level = zip(*points)
    return np.interp(t(s), at, level)


def tone(freq, s):
    freq = np.broadcast_to(freq, int(s * RATE))
    return np.sin(2 * np.pi * np.cumsum(freq) / RATE)


def ring(partials, s):
    """[frequency, loudness, seconds to die away]"""
    return sum(a * np.sin(2 * np.pi * f * t(s) + rng.uniform(0, 6)) * np.exp(-t(s) / d) for f, a, d in partials)


def room(x, seconds=0.5, wet=0.18, dark=3500):
    tail = low(noise(seconds), dark) * np.exp(-t(seconds) * 6.9 / seconds)
    full = fftconvolve(x, tail / np.sqrt((tail ** 2).sum()))
    dry = np.concatenate([x, np.zeros(len(full) - len(x))])
    return dry + wet * full


def grains(s, rate, make):
    out = np.zeros(int(s * RATE) + RATE)
    for at in np.sort(rng.uniform(0, s, int(s * rate))):
        g = make()
        i = int(at * RATE)
        out[i:i + len(g)] += g[:len(out) - i]
    return out[:int(s * RATE)]


def wind(s, centres, depth):
    return sweep_band(pink(s), centres) * depth


def crackle():
    n = rng.uniform(0.002, 0.012)
    return noise(n) * np.exp(-t(n) / (n / 4)) * rng.pareto(2.2) * 0.25


def bubble(f0, s=0.09):
    return tone(f0 * (1 + 1.6 * t(s) / s), s) * np.sin(np.pi * np.clip(t(s) / s, 0, 1)) ** 0.7


MADE = {}


def sound(level):
    def keep(fn):
        MADE[fn.__name__] = (fn, level)
        return fn
    return keep


# ---- wind
def _gust(s, top):
    c = env(s, [(0, 220), (s * .35, top), (s * .6, top * .8), (s, 240)]) * (1 + 0.12 * np.sin(2 * np.pi * 3.1 * t(s)))
    body = wind(s, c, env(s, [(0, 0), (s * .3, 1), (s * .6, .8), (s, 0)]))
    whistle = sweep_band(noise(s), c * 2.6, 0.06) * env(s, [(0, 0), (s * .35, .05), (s, 0)])
    return low(body, 5000) + whistle
@sound(.13)
def gust_1(): return _gust(2.6, 900)
@sound(.13)
def gust_2(): return _gust(2.2, 1150)
@sound(.16)
def puff():
    s = .55
    return wind(s, env(s, [(0, 1500), (.08, 900), (s, 260)]), env(s, [(0, 0), (.02, 1), (.15, .6), (s, 0)])) + .5 * tone(env(s, [(0, 150), (.12, 60), (s, 45)]), s) * np.exp(-t(s) * 14)
@sound(.09)
def updraft():
    s = 1.0
    return wind(s, env(s, [(0, 350), (s, 1500)]), env(s, [(0, 0), (.3, 1), (s, 0)]))
@sound(.055)
def amb_wind():
    s = 12.
    c = 420 + 170 * np.sin(2 * np.pi * t(s) / 6) + 90 * np.sin(2 * np.pi * t(s) / 2.4)
    return wind(s, c, .65 + .35 * np.sin(2 * np.pi * t(s) / 4 + 1)) + .15 * high(low(pink(s), 6000), 1500)


# ---- fire
@sound(.15)
def flame_1():
    s = 1.3
    flutter = 1 + .5 * low(noise(s), 14) * 12
    roar = band(pink(s), 70, 900) * np.clip(flutter, .3, 1.8) + .25 * band(noise(s), 900, 4200) * np.clip(flutter, .2, 1.6)
    return roar * env(s, [(0, 0), (.06, 1), (.3, .85), (.9, .6), (s, 0)]) + .5 * grains(s, 40, crackle) * env(s, [(0, .3), (s, 0)])
@sound(.15)
def flame_2():
    s = 1.0
    roar = band(pink(s), 90, 1200) + .3 * band(noise(s), 1200, 5000)
    return roar * env(s, [(0, 0), (.04, 1), (.35, .6), (s, 0)]) + .6 * tone(env(s, [(0, 110), (.15, 55), (s, 40)]), s) * np.exp(-t(s) * 9)
@sound(.09)
def steam():
    s = .9
    return high(noise(s), 2500) * env(s, [(0, 0), (.03, 1), (.3, .5), (s, 0)])
@sound(.17)
def hammer():
    hit = ring([(182, 1, .5), (411, .7, .42), (733, .5, .3), (1187, .4, .22), (1930, .28, .14), (3110, .2, .08)], 1.4)
    thump = tone(env(1.4, [(0, 130), (.1, 48), (1.4, 40)]), 1.4) * np.exp(-t(1.4) * 11) * 1.8
    return room(hit * .55 + thump + high(noise(1.4), 1800) * np.exp(-t(1.4) * 90) * .6, .6, .22)
@sound(.15)
def lava():
    out = np.zeros(int(.8 * RATE))
    for at, f in ((0, 105), (.13, 150), (.25, 210), (.42, 170)):
        b = bubble(f, .16)
        i = int(at * RATE); out[i:i + len(b)] += b
    return out + .35 * band(noise(.8), 200, 900) * env(.8, [(0, 1), (.2, .2), (.8, 0)])
@sound(.06)
def amb_forge():
    s = 12.
    beat = np.zeros(int(s * RATE))
    for k in range(6):
        c = ring([(320, .5, .18), (870, .3, .1), (1510, .2, .07)], .5) * .35
        i = int((k * 2 + .6) * RATE); beat[i:i + len(c)] += c
    return band(pink(s), 50, 380) * (.8 + .2 * np.sin(2 * np.pi * t(s) / 3)) + .8 * grains(s, 26, crackle) + low(beat, 1800) * .35


# ---- water
@sound(.12)
def jet():
    s = .9
    return band(noise(s), 500, 5200) * env(s, [(0, 0), (.04, 1), (.45, .7), (s, 0)]) + .5 * grains(s, 60, lambda: bubble(rng.uniform(400, 1300), .03) * .5) * env(s, [(0, 1), (s, 0)])
@sound(.11)
def whirl():
    s = 2.4
    turn = 1 + .45 * np.sin(2 * np.pi * np.cumsum(env(s, [(0, 1.4), (s, 5.5)])) / RATE)
    return sweep_band(pink(s), 500 * turn * env(s, [(0, .8), (s, 1.5)])) * env(s, [(0, 0), (.5, 1), (2, .9), (s, 0)]) * turn + .25 * grains(s, 30, lambda: bubble(rng.uniform(180, 520), .08))
@sound(.10)
def tide():
    s = 3.
    return low(pink(s) + .3 * noise(s), 2600) * env(s, [(0, 0), (1.3, 1), (1.7, .8), (s, 0)]) + .2 * grains(s, 22, lambda: bubble(rng.uniform(250, 800), .06))
@sound(.055)
def amb_tide():
    s = 12.
    swell = .55 + .45 * np.sin(2 * np.pi * t(s) / 6)
    return low(pink(s), 1900) * swell + .35 * band(noise(s), 1500, 5000) * swell ** 2 * .4 + band(pink(s), 150, 700) * .35


# ---- gravity
def _warp(a, b, s=1.1):
    f = np.geomspace(a, b, int(s * RATE))
    wob = 1 + .012 * np.sin(2 * np.pi * 6.5 * t(s))
    x = tone(f * wob, s) + .5 * tone(f * 1.5 * wob, s) + .3 * tone(f * 2.01 * wob, s)
    return room(x * env(s, [(0, 0), (.06, 1), (s * .7, .7), (s, 0)]), .9, .35)
@sound(.09)
def warp_up(): return _warp(170, 760)
@sound(.12)
def warp_down(): return _warp(520, 62)
@sound(.10)
def pull():
    s = 1.8
    f = env(s, [(0, 70), (s, 165)])
    hum = tone(f, s) + .6 * tone(f * 1.01, s) + .35 * tone(f * 3, s)
    return hum * env(s, [(0, 0), (.8, .8), (s - .05, 1), (s, 0)]) + .3 * sweep_band(noise(s), f * 14, .15) * env(s, [(0, 0), (s - .05, 1), (s, 0)])
@sound(.05)
def amb_space():
    s = 14.
    x = sum(a * tone(f * (1 + .0015 * np.sin(2 * np.pi * t(s) * k / 14)), s) * (.6 + .4 * np.sin(2 * np.pi * t(s) * k / 14 + p))
            for f, a, k, p in ((65.4, 1, 1, 0), (98, .7, 2, 1), (130.8, .5, 1, 2), (196, .3, 3, 3), (293.7, .16, 2, 4), (392, .1, 4, 5)))
    glints = np.zeros(int(s * RATE))
    for at, f in ((1.2, 1568), (4.7, 1175), (7.9, 1760), (11.1, 1319)):
        g = ring([(f, .1, .7), (f * 2.01, .03, .3)], 2.)
        i = int(at * RATE); glints[i:i + len(g)] += g
    return x + glints * 1.6 + .12 * low(pink(s), 500)


# ---- earth
@sound(.15)
def rumble():
    s = 2.0
    shake = 1 + .6 * low(noise(s), 18) * 10
    def pebble():
        n = rng.uniform(.01, .04)
        return band(noise(.05), 400, 2600)[:int(n * RATE)] * np.exp(-t(n) * 110)[:int(n * RATE)] * rng.uniform(.2, 1)
    return low(pink(s), 160) * np.clip(shake, .3, 2) * 1.3 * env(s, [(0, 0), (.25, 1), (1.4, .9), (s, 0)]) + .35 * grains(s, 45, pebble)
@sound(.16)
def heave():
    s = .8
    return low(pink(s), 300) * env(s, [(0, 0), (.05, 1), (.3, .5), (s, 0)]) + tone(env(s, [(0, 48), (.12, 105), (s, 60)]), s) * np.exp(-t(s) * 7) + .3 * band(noise(s), 300, 1800) * env(s, [(0, 0), (.04, 1), (.25, .1), (s, 0)])
@sound(.10)
def rune(): return room(ring([(392, 1, .7), (588, .6, .6), (784, .4, .4), (1176, .2, .3)], 1.3), .8, .3)


@sound(.13)
def croak():
    """Two throaty ribbits: a buzz of quick pulses through a throat that opens."""
    def ribbit(s, f0, f1, rate):
        pulses = (0.5 + 0.5 * np.sin(2 * np.pi * rate * t(s))) ** 4
        voice = low(np.sign(tone(np.linspace(f0, f1, int(s * RATE)), s)), 2600) * pulses
        return (band(voice, 350, 900) + .7 * band(voice, 1100, 1900)) * env(s, [(0, 0), (.03, 1), (s * .8, .8), (s, 0)])
    return room(np.concatenate([ribbit(.2, 105, 135, 38), np.zeros(int(.05 * RATE)), ribbit(.28, 120, 190, 46)]), .35, .2)


@sound(.12)
def sizzle():
    s = .8
    return high(noise(s), 3200) * env(s, [(0, 0), (.01, 1), (.12, .5), (s, 0)]) * (.6 + .4 * low(noise(s), 40) / .02).clip(.1, 1.4) \
        + .5 * tone(np.linspace(520, 980, int(s * RATE)), s) * env(s, [(0, 0), (.02, .5), (.14, 0), (s, 0)])


@sound(.16)
def burst():
    """A star letting go: a soft boom with glitter falling out of it."""
    s = 1.6
    boom = tone(120 * np.exp(-t(s) * 3) + 38, s) * np.exp(-t(s) * 4)
    glitter = grains(s, 34, lambda: ring([(rng.choice([1318, 1568, 1976, 2349, 2637, 3136]), .25, .12)], .4))[:int(s * RATE)]
    return room(boom + .35 * low(noise(s), 1400) * np.exp(-t(s) * 9) + glitter * env(s, [(0, .2), (.15, 1), (s, 0)]), .9, .3)


def main():
    path = "audio/sounds.json"
    info = json.load(open(path, encoding="utf8"))
    for name, (fn, level) in MADE.items():
        # Recordings have replaced some of these; what is in the game stays unless asked for by name.
        if name in info and name not in sys.argv[1:]:
            continue
        x = fn()
        x = x - x.mean()
        if name.startswith("amb_"):
            # Beds crossfade into themselves, so only the level matters.
            edge = 1
        else:
            n = int(.012 * RATE)
            x[-n:] *= np.linspace(1, 0, n)
            x[:32] *= np.linspace(0, 1, 32)
        # The same targets as the recordings: beds by their average, the rest by their loudest third of a second.
        if name.startswith("amb_"):
            x = x * .09 / np.sqrt((x ** 2).mean())
        else:
            window = np.ones(int(.3 * RATE)) / int(.3 * RATE)
            loudest = np.sqrt(fftconvolve(x ** 2, window).max())
            x = x * .22 * np.clip(level / .14, .6, 1) / loudest
        x = np.tanh(x / .92) * .92
        wavfile.write("audio/%s.wav" % name, RATE, (x * 32767).astype(np.int16))
        info[name] = {"gain": 1.0, "start": 0, "end": round(len(x) / RATE, 3)}
        print("%-10s %.2f s  rms %.3f  peak %.2f" % (name, len(x) / RATE, np.sqrt((x ** 2).mean()), np.abs(x).max()))
    open(path, "w", encoding="utf8", newline="\n").write(json.dumps(info, indent=1))


if __name__ == "__main__":
    main()
