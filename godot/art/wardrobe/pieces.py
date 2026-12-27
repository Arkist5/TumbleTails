"""Everything in the wardrobe. Each function returns {node name: parts}. Hats are sewn on a standard
skull centred on the origin, S big; the game stretches that skull onto each animal's own."""
import math

import numpy as np

from sdf import turn, unit, v3
from tailor import *

S = v3(0.416, 0.333, 0.372)
OVAL = (1.056, 0.944)
ALL = {}


def piece(f):
    ALL[f.__name__] = f
    return f


def skull(lift, low, high=None, count=12):
    """The skull's own outline, lifted, from height high down to low."""
    r, h = 0.394 + lift, 0.333 + lift
    a = np.linspace(math.acos(min(1.0, (high or h) / h)), math.acos(low / h), count)
    return [(r * math.sin(t), h * math.cos(t)) for t in a]


def at_skull(lift, y):
    return (0.394 + lift) * math.sqrt(max(0.0, 1 - (y / (0.333 + lift)) ** 2))


def on(p, n, tilt=0.0):
    """Frame matrix for something pinned on a surface."""
    return frame(unit(n)) @ turn(z=tilt)


def pinned(part, p, n, tilt=0.0, lift=0.0):
    return part.move(np.asarray(p) + unit(n) * lift, on(p, n, tilt))


def tilted(parts, x=0.0, y=0.0, z=0.0, at=(0, 0, 0)):
    m = turn(x, y, z)
    for q in parts:
        q.move(at, m)
    return parts


# --- hats ----------------------------------------------------------------------------------------

@piece
def wizard():
    blue, gold = "4b3fb5", "ffc93c"

    def bent(p):
        t = np.clip((p[:, 1] - 0.36) / 0.62, 0, 1.2)
        p[:, 0] += 0.20 * t ** 2.2 + 0.018 * np.sin(p[:, 1] * 26) * np.clip(t * 4, 0, 1)
        p[:, 2] -= 0.10 * t ** 1.6
        p[:, 1] -= 0.13 * t ** 2.5
        return p
    sway = lambda p: np.clip((p[:, 1] - 0.36) / 0.60, 0, 1)
    line = smooth([(0.006, 0.985), (0.040, 0.90), (0.074, 0.78), (0.128, 0.62), (0.186, 0.46), (0.236, 0.33), (0.262, 0.245)])
    cone = lathe(slab(line, 0.018), blue, 34, oval=OVAL).swaying(sway)
    brim = lathe(slab(smooth([(0.245, 0.250), (0.30, 0.232), (0.40, 0.212), (0.505, 0.215)]), 0.020), blue, 52, oval=OVAL,
                 warp=lambda p, a: p + np.stack([0 * a, (0.030 * np.sin(a * 3 + 0.6) - 0.012) * np.clip((np.hypot(p[:, 0], p[:, 2]) - 0.26) / 0.24, 0, 1), 0 * a], -1),
                 trim=lambda a, r, y: r - 0.482, trim_color=gold)
    band = ring((0, 0.288, 0), (0.262 * OVAL[0], 0.262 * OVAL[1]), 0.024, "e2456f", squash=1.5, around=40)
    parts = [cone, brim, band]
    m = on((0, 0, 0), (0, 0.45, 1))
    path = rounded([(-0.052, -0.042), (0.052, -0.042), (0.052, 0.042), (-0.052, 0.042)], 2)
    c = v3(0, 0.292, 0.272)
    parts.append(sweep([c + m @ v3(x, y, 0) for x, y in [*path, path[0], path[1]]], 0.0125, gold, 8, 1, kind=METAL))
    for y, a, size in ((0.45, 24, 0.050), (0.56, -34, 0.040), (0.43, -72, 0.036), (0.40, 82, 0.046), (0.62, 40, 0.030), (0.50, 170, 0.052), (0.42, 128, 0.036), (0.56, 215, 0.036), (0.72, -5, 0.028)):
        a = math.radians(a)
        r = float(np.interp(y, [q[1] for q in line][::-1], [q[0] for q in line][::-1])) + 0.009
        p, n = v3(math.sin(a) * r * OVAL[0], y, math.cos(a) * r * OVAL[1]), v3(math.sin(a), 0.36, math.cos(a))
        parts.append(pinned(pillow(star(size, 0.48, soft=1), 0.020, gold, 2), p, n, a * 20).swaying(sway))
    for q in parts[:1] + parts[4:]:
        q.warp(bent)
    return dict(hat=parts)


@piece
def pirate():
    black, gold, bone = "2f2b45", "ffc648", "fff4dd"
    crown = lathe(slab(smooth([(0.004, 0.545), (0.12, 0.535), (0.215, 0.475), (0.262, 0.36), (0.285, 0.20)]), 0.022), black, 36, oval=OVAL)
    parts = [crown]

    def panel(front):
        us, vs = np.linspace(-1, 1, 33), np.linspace(0, 1, 9)
        q = []
        for side in (1, -1):
            for v in vs:
                for u in us:
                    top = 0.355 * max(0.0, 1 - abs(u) ** 2.3) + 0.055
                    x = 0.545 * u
                    z = 0.335 * math.sqrt(max(0.0, 1 - 0.93 * u * u)) + 0.045 * v * (1 - u * u) + 0.012 * side + 0.005
                    q.append((x, 0.165 + 0.075 * u * u + v * top * (1.0 if front else 0.86), z if front else -z))
        q = np.array(q)
        w, h = len(us), len(vs)
        faces = [(i * w + j, i * w + j + 1, (i + 1) * w + j + 1, (i + 1) * w + j) for i in range(h - 1) for j in range(w - 1)]
        back = [tuple(i + w * h for i in f[::-1]) for f in faces]
        rim = [*range(w), *[(i + 1) * w - 1 for i in range(1, h)], *[(h - 1) * w + j for j in range(w - 2, -1, -1)], *[i * w for i in range(h - 2, 0, -1)]]
        edge = [(rim[k], rim[(k + 1) % len(rim)], rim[(k + 1) % len(rim)] + w * h, rim[k] + w * h)[::-1] for k in range(len(rim))]
        n, faces = right_way(q, [*faces, *back, *edge], v3(0, 0.3, 0))
        cloth = Part(q, n, faces, black)
        line = 0.5 * (q[(h - 1) * w:h * w] + q[(h - 1) * w + w * h:])
        return [cloth, sweep(line[::2], 0.020, gold, 8, 2, kind=GLOSS)]
    parts += panel(True) + panel(False)
    # A felt skull with button eyes, on crossed bones.
    face = v3(0, 0.375, 0.408)
    out = v3(0, -0.10, 1)
    m = on(face, out)
    for s in (1, -1):
        a, b = face + m @ v3(-0.125 * s, -0.080, 0.006), face + m @ v3(0.125 * s, 0.055, 0.006)
        parts.append(sweep([a, (a + b) / 2, b], 0.0165, bone, 8, 2))
        for end, sign in ((a, -1), (b, 1)):
            for k in (1, -1):
                parts.append(ball(end + m @ v3(0.012 * s * sign, 0.017 * k, 0), 0.023, bone, None, 6, 8))
    head = closed_spline([(0, 0.088), (0.066, 0.066), (0.084, 0.010), (0.058, -0.034), (0.045, -0.076), (0, -0.084), (-0.045, -0.076), (-0.058, -0.034), (-0.084, 0.010), (-0.066, 0.066)], 3)
    parts.append(pillow(head, 0.052, bone, 4).move(face + m @ v3(0, 0.004, 0.022), m))
    for s in (1, -1):
        parts.append(ball(face + m @ v3(0.032 * s, 0.004, 0.046), (0.021, 0.025, 0.012), "2f2b45", m, 7, 12, kind=GLOSS))
    parts.append(ball(face + m @ v3(0, -0.028, 0.046), (0.009, 0.011, 0.008), "2f2b45", m, 5, 8))
    # A feather that nods.
    stem = [v3(0.30, 0.36, -0.10), v3(0.36, 0.52, -0.14), v3(0.45, 0.63, -0.20), v3(0.57, 0.66, -0.27), v3(0.64, 0.60, -0.31)]
    plume = sweep(stem, (0.022, 0.060, 0.076, 0.060, 0.012), "ff5a5f", 14, 6, 0.30, out=(0.3, 0.2, 1), trim=lambda s, d, a: 0.012 - np.abs(np.sin(a)) * 0.05, trim_color="ffc2b0")
    plume.sway = np.clip((plume.p[:, 0] - 0.30) / 0.34, 0, 1)
    parts.append(plume)
    patch = pillow(egg(0.108, 0.112, 26, pull=-0.12), 0.050, "2f2b45", 4, border=0.012, border_color="57507a").move((0.187, -0.002, 0.050), turn(y=14))
    strap = [sweep([(0.280, 0.050, 0.022), (0.318, 0.105, -0.085), (0.338, 0.200, -0.215)], 0.0135, "2f2b45", 6, 4, 0.6),
             sweep([(0.105, 0.075, 0.062), (0.00, 0.150, 0.052), (-0.16, 0.215, -0.005), (-0.31, 0.265, -0.13)], 0.0135, "2f2b45", 6, 4, 0.6)]
    return {"hat": parts, "patch@eyes": [patch, *strap]}


@piece
def chef():
    white = "fffaf0"
    band = lathe(slab([(0.275, 0.475), (0.279, 0.40), (0.283, 0.30), (0.287, 0.195)], 0.024), white, 40, oval=OVAL,
                 trim=lambda a, r, y: np.where(r > 0.27, 0.012 - np.abs(y - 0.235), -0.1), trim_color="ff7a68")
    puff = smooth([(0.262, 0.44), (0.345, 0.485), (0.398, 0.585), (0.385, 0.70), (0.27, 0.775), (0.12, 0.79), (0.002, 0.785)])

    def pleats(p, a):
        r = np.hypot(p[:, 0], p[:, 2])
        k = np.clip((p[:, 1] - 0.44) / 0.08, 0, 1) * np.clip((0.80 - p[:, 1]) / 0.05, 0.25, 1)
        big = 1 + 0.085 * k * (np.abs(np.sin(a * 5.5 + 0.3)) - 0.5) + 0.05 * k * np.sin(a * 2 + 1)
        p[:, 0] *= big
        p[:, 2] *= big
        t = np.clip((p[:, 1] - 0.45) / 0.35, 0, 1)
        p[:, 0] += 0.085 * t
        p[:, 1] -= 0.10 * t * np.clip(p[:, 0] / 0.4, -0.3, 1)
        return p
    top = lathe(puff[::-1], white, 77, closed=False, oval=OVAL, warp=pleats).swaying(lambda p: (p[:, 1] - 0.45) / 0.33 * 0.75)
    p, n = around_ring(0.300, 0.448, OVAL)
    return dict(hat=[band, top, sewn(p, n, "e9d9c4")])


@piece
def crown():
    gold = "ffc02e"
    r0 = 0.300
    count, tips = 80, 5

    def tall(a):
        k = np.abs(np.mod(a / TAU * tips + 0.5, 1) - 0.5) * 2
        return 0.125 + 0.165 * (1 - k) ** 1.15

    def shaped(p, a):
        v = np.clip((p[:, 1] - 0.22) / 0.10, 0, 1)
        p[:, 1] += v * (tall(a) - 0.10)
        out = 1 + 0.22 * np.clip(p[:, 1] - 0.24, 0, 1)
        return p * np.stack([out, np.ones(len(p)), out], -1)
    wall = lathe(slab([(r0, 0.20), (r0, 0.235), (r0, 0.265), (r0, 0.295), (r0, 0.32)], 0.026), gold, count, oval=OVAL, warp=shaped, kind=METAL)
    parts = [wall]
    parts.append(fluffy((0, 0.205, 0), (0.322 * OVAL[0], 0.322 * OVAL[1]), 0.050, "fff8ee"))
    for i in range(11):
        a = i / 11 * TAU + 0.28
        p = v3(math.sin(a) * 0.366 * OVAL[0], 0.205 + 0.020 * (-1) ** i, math.cos(a) * 0.366 * OVAL[1])
        parts.append(pinned(ball((0, 0, 0), (0.011, 0.021, 0.008), "3a3350", None, 6, 8), p, (math.sin(a), 0, math.cos(a)), lift=0.006))
    for i in range(tips):
        a = i / tips * TAU
        for k, y, size, color in ((0, 0.532, 0.034, "ffd65c"), (0, 0.335, 0.040, ("e8344f", "2f8fe8", "33b872", "2f8fe8", "33b872")[i])):
            r = (r0 + 0.012) * (1 + 0.22 * (y - 0.24)) * (1.0 if size < 0.035 else 1.02)
            p = v3(math.sin(a) * r * OVAL[0], y, math.cos(a) * r * OVAL[1])
            shape = size if size < 0.035 else (0.033, 0.044, 0.018)
            parts.append(pinned(ball((0, 0, 0), shape, color, None, 9, 14, kind=METAL if size < 0.035 else GLOSS), p, (math.sin(a), 0, math.cos(a)), lift=0.0 if size < 0.035 else 0.006))
    puff = smooth([(0.285, 0.26), (0.300, 0.335), (0.265, 0.42), (0.16, 0.455), (0.03, 0.435), (0.002, 0.43)])
    parts.append(lathe(puff[::-1], "c2274f", 40, closed=False, oval=OVAL, warp=lambda p, a: p * np.stack([1 + 0.05 * np.cos(a * 5), 1 + 0 * a, 1 + 0.05 * np.cos(a * 5)], -1)))
    return dict(hat=parts)


@piece
def viking():
    steel, brass = "aebfd2", "f0a93a"
    dome = lathe(slab(skull(0.052, 0.115, count=16), 0.022), steel, 44, oval=OVAL, kind=METAL)
    parts = [dome]
    y = 0.135
    r = at_skull(0.062, y)
    parts.append(ring((0, y, 0), (r * OVAL[0], r * OVAL[1]), 0.030, brass, squash=1.45, kind=METAL, around=48))
    for turn_ in (0, math.pi / 2):
        arc = [(math.sin(t) * (0.394 + 0.064), math.cos(t) * (0.333 + 0.064)) for t in np.linspace(-1.20, 1.20, 13)]
        parts.append(sweep([(x * OVAL[0] if turn_ else 0, h, 0 if turn_ else x * OVAL[1]) for x, h in arc], 0.030, brass, 8, 2, 0.55, out=[(q[0] * bool(turn_), q[1], q[0] * (not turn_)) for q in spline(arc_3(arc), 0.01, 2)[0]], kind=METAL))
    parts.append(ball((0, 0.405, 0), (0.050, 0.034, 0.050), brass, None, 8, 14, kind=METAL))
    for i in range(12):
        a = (i + 0.5) / 12 * TAU
        parts.append(ball((math.sin(a) * (r + 0.026) * OVAL[0], y, math.cos(a) * (r + 0.026) * OVAL[1]), 0.0165, "ffd98a", None, 6, 9, kind=METAL))
    for s in (1, -1):
        horn = sweep([(0.385, 0.185, 0.02), (0.505, 0.215, 0.02), (0.605, 0.310, 0.025), (0.640, 0.450, 0.045), (0.610, 0.560, 0.075)],
                     (0.082, 0.078, 0.064, 0.042, 0.010), "fff0d2", 16, 6, trim=lambda t, d, a: np.minimum((t - 0.80) * 0.4, 0.4), trim_color="c98d5a", kind=GLOSS)
        cuff = sweep([(0.375, 0.183, 0.02), (0.415, 0.190, 0.02)], (0.098, 0.096), brass, 18, 2, kind=METAL)
        parts += [horn, cuff] if s > 0 else [horn.flip(), cuff.flip()]
    return dict(hat=parts)


def arc_3(arc):
    return [(x, y, 0) for x, y in arc]


@piece
def bubble():
    big, low = 0.655, -0.400
    c = v3(0, 0.075, 0.015)
    r = math.sqrt(big ** 2 - low ** 2)
    a = np.linspace(0.0, math.pi - math.acos(-low / big), 22)
    glass = lathe([(big * math.sin(t), big * math.cos(t)) for t in a], "cfefff", 48, closed=False, kind=GLOSS).move(c)
    y = c[1] + low
    parts = [ring((0, y, c[2]), r, 0.052, "f7f9ff", around=48, sides=12, squash=1.05, kind=GLOSS),
             ring((0, y - 0.052, c[2]), r - 0.020, 0.040, "ff7a3d", around=48, sides=10, kind=GLOSS)]
    for i in range(8):
        t = (i + 0.5) / 8 * TAU
        parts.append(ball((math.sin(t) * (r + 0.048), y, c[2] + math.cos(t) * (r + 0.048)), 0.020, "9fb4cc", None, 6, 10, kind=METAL))
    for s in (1, -1):
        d = unit(v3(s, 0.10, 0))
        p = c + d * (big - 0.012)
        parts.append(pinned(lathe(slab(smooth([(0.002, 0.050), (0.060, 0.044), (0.088, 0.022), (0.094, -0.012)]), 0.016), "f7f9ff", 24, kind=GLOSS).move((0, 0, 0), turn(x=90)), p, d))
        parts.append(ball(p - d * 0.004, (0.030, 0.086, 0.086), "e3e9f4", None, 9, 18, kind=GLOSS))
        parts.append(ball(p + d * 0.052, (0.022, 0.034, 0.034), "ff7a3d", None, 8, 12, kind=GLOSS))
    base = c + unit(v3(1, 0.32, 0)) * (big - 0.012)
    parts.append(sweep([base, base + v3(0.018, 0.13, 0), base + v3(0.022, 0.26, 0)], (0.013, 0.009, 0.007), "9fb4cc", 8, 3, kind=METAL))
    parts.append(ball(base + v3(0.022, 0.285, 0), 0.036, "ff3f5a", None, 10, 14, kind=GLOW))
    return {"hat": parts, "glass": [glass]}


@piece
def party():
    pink, sun = "ff5d9e", "ffe04a"
    line = [(0.004, 0.86), (0.045, 0.75), (0.095, 0.61), (0.148, 0.46), (0.200, 0.31), (0.212, 0.275)]
    # One candy stripe that winds three times round; the seam is doubled so it meets itself.
    cone = lathe(slab(line, 0.014), pink, 41, arc=(0.0, TAU * 0.99999), stripe=0.20, trim_color=sun, grain=lambda a, r, y: y + a / TAU * 0.20)
    parts = [cone, fluffy((0, 0.285, 0), 0.215, 0.030, "7ce0ff", seed=5, around=44), pompom((0, 0.875, 0), 0.066, "7ce0ff")]
    for y, a, color in ((0.44, 10, "44c9b0"), (0.56, 60, "ffffff"), (0.46, 100, "ffffff"), (0.60, -30, "44c9b0"), (0.42, -55, "ffffff"), (0.52, 180, "44c9b0"), (0.40, 215, "ffffff"), (0.44, 145, "ffffff")):
        a = math.radians(a)
        r = float(np.interp(y, [q[1] for q in line][::-1], [q[0] for q in line][::-1])) + 0.008
        parts.append(pinned(ball((0, 0, 0), (0.021, 0.021, 0.008), color, None, 6, 12), (math.sin(a) * r, y, math.cos(a) * r), (math.sin(a), 0.36, math.cos(a))))
    return dict(hat=tilted(parts, x=-3, z=-13, at=(0.055, 0.045, 0.0)))


@piece
def frog():
    green, light = "6fc93f", "c9f08a"
    lift = 0.060
    count, rows = 64, 26
    p, open_ = [], []
    for side in (1, -1):
        k = lift + 0.013 * side
        for i in range(rows):
            for j in range(count):
                a = j / count * TAU
                # The hem runs from above the brows down behind the cheeks.
                front = max(0.0, math.cos(a))
                hem = -0.215 + 0.415 * front ** 0.55 if front > 0 else -0.215
                y = (0.333 + k) * math.cos(i / (rows - 1) * math.acos(hem / (0.333 + k)))
                jowl = 0.055 * max(0.0, -y) / 0.2
                r = (0.394 + k + jowl) * math.sqrt(max(0.0, 1 - (y / (0.333 + k + 0.10 * (y < 0))) ** 2))
                p.append((math.sin(a) * r * OVAL[0], y, math.cos(a) * r * OVAL[1]))
    p = np.array(p)
    m = rows * count
    faces = lattice(rows, count, True) + [tuple(i + m for i in f[::-1]) for f in lattice(rows, count, True)]
    last = (rows - 1) * count
    faces += [(last + j, last + (j + 1) % count, last + (j + 1) % count + m, last + j + m) for j in range(count)]
    n, faces = right_way(p[:m], lattice(rows, count, True), v3(0, 0, 0))
    inner = [tuple(i + m for i in f[::-1]) for f in faces]
    rim = [(last + j, last + (j + 1) % count, last + (j + 1) % count + m, last + j + m) for j in range(count)]
    both = np.concatenate([n, -n])
    hood = Part(p, both, [*faces, *inner, *rim], green, KNIT, grain=p[:, 1])
    hem = 0.5 * (p[last:last + count] + p[last + m:])
    parts = [hood, sweep([*hem[::2], hem[0]], 0.026, light, 8, 2, kind=KNIT)]
    for s in (1, -1):
        c = v3(0.190 * s, 0.395, 0.165)
        parts.append(ball(c, (0.118, 0.112, 0.105), green, None, 14, 20, kind=KNIT))
        parts.append(ball(c + v3(0.010 * s, 0.018, 0.050), (0.083, 0.083, 0.070), "ffffff", turn(y=8 * s), 12, 20, kind=GLOSS))
        parts.append(ball(c + v3(0.004 * s, 0.022, 0.106), (0.043, 0.050, 0.022), "262338", turn(y=8 * s, x=-6), 9, 16, kind=GLOSS))
        parts.append(ball(c + v3(0.020 * s, 0.044, 0.127), 0.013, "ffffff", None, 6, 8, kind=GLOSS))
        q, k = v3(0.335 * s, 0.215, 0.255), v3(0.75 * s, 0.35, 0.60)
        parts.append(pinned(ball((0, 0, 0), (0.040, 0.030, 0.010), "ff8f9a", None, 6, 14), q, k, lift=-0.004))
    t = np.linspace(-1, 1, 11)
    parts.append(sweep([(x * 0.135, 0.268 + 0.045 * x * x, 0.352 - 0.05 * x * x) for x in t], 0.0085, "3d7d26", 6, 2))
    return dict(hat=parts)


@piece
def santa():
    red, white = "c9121f", "fffaf2"
    path = [(0, 0.17, 0), (0.01, 0.30, -0.005), (0.045, 0.455, -0.03), (0.14, 0.590, -0.05), (0.275, 0.625, -0.05), (0.385, 0.545, -0.04), (0.440, 0.425, -0.025)]
    pts, rad = spline(path, (0.345, 0.318, 0.235, 0.158, 0.105, 0.065, 0.035), 5)
    # Rings are laid level at the brow and turn to follow the tail.
    around, P = 32, []
    along = unit(np.gradient(pts, axis=0))
    a = np.linspace(0, TAU, around, endpoint=False)
    for q, r, t, k in zip(pts, rad, along, np.linspace(0, 1, len(pts))):
        t = unit(t * min(1, k * 3) + v3(0, 1, 0) * max(0, 1 - k * 3))
        z = unit(np.cross(v3(1, 0, 0) if abs(t[0]) < 0.8 else v3(0, -1, 0), t))
        z = v3(0, 0, 1) - t * t[2]
        z = unit(z)
        x = np.cross(t, z)
        size = r * (1 + 0.035 * np.sin(k * 40) * min(1, k * 5))
        P.append(q + np.outer(np.sin(a) * size * (1 + 0.056 * (1 - k)), x) + np.outer(np.cos(a) * size * (1 - 0.056 * (1 - k)), z))
    p = np.concatenate(P)
    faces = lattice(len(pts), around, True)
    n = face_normals(p, faces)
    if ((p - np.repeat(pts, around, 0)) * n).sum() < 0:
        n, faces = -n, [f[::-1] for f in faces]
    cap = Part(p, n, faces, red)
    share = np.repeat(np.linspace(0, 1, len(pts)), around)
    cap.sway = np.clip((share - 0.35) / 0.65, 0, 1)
    parts = [cap, pompom((0.448, 0.385, -0.022), 0.082, white, 1.0), fluffy((0, 0.170, 0), (0.352 * OVAL[0], 0.352 * OVAL[1]), 0.062, white, turn(x=-3))]
    return dict(hat=tilted(parts, x=-4))


@piece
def mushroom():
    red, cream = "d42a1c", "fff3dc"
    line = smooth([(0.002, 0.655), (0.17, 0.635), (0.33, 0.545), (0.455, 0.395), (0.505, 0.265), (0.490, 0.205)], 5)
    top = lathe(line, red, 48, closed=False, oval=OVAL)
    under = lathe(smooth([(0.490, 0.205), (0.452, 0.190), (0.37, 0.215), (0.25, 0.225)], 3), cream, 72, closed=False, oval=OVAL, inward=True,
                  trim=lambda a, r, y: np.sin(a * 24) * r * 0.05, trim_color="e9c39a")
    parts = [top, under, ring((0, 0.215, 0), (0.300 * OVAL[0], 0.300 * OVAL[1]), 0.030, cream, squash=1.4)]
    r_of = lambda y: float(np.interp(y, [q[1] for q in line][::-1], [q[0] for q in line][::-1]))
    for y, a, size in ((0.615, 20, 0.085), (0.47, -28, 0.075), (0.40, 25, 0.062), (0.50, 78, 0.080), (0.355, 62, 0.040), (0.38, -75, 0.066), (0.545, -100, 0.070), (0.42, 128, 0.066),
                       (0.52, 172, 0.082), (0.36, 160, 0.044), (0.39, 208, 0.070), (0.34, 0, 0.040), (0.345, 262, 0.040), (0.46, 246, 0.050), (0.335, 100, 0.036)):
        a = math.radians(a)
        d = (r_of(y - 0.01) - r_of(y + 0.01)) / 0.02
        n = unit(v3(math.sin(a), d, math.cos(a)))
        parts.append(pinned(ball((0, 0, 0), (size, size * 0.92, 0.020), cream, None, 7, 18), (math.sin(a) * r_of(y) * OVAL[0], y, math.cos(a) * r_of(y) * OVAL[1]), n))
    for q in parts:
        q.swaying(lambda p: np.clip((p[:, 1] - 0.24) / 0.42, 0, 1) * 0.45)
    return dict(hat=tilted(parts, x=-7, z=5))


@piece
def propeller():
    colors = ("ff4f5e", "ffd23f", "3fb3ff", "5bd06a", "ff4f5e", "ffd23f", "3fb3ff", "5bd06a")
    line = skull(0.050, 0.155, count=8)
    parts = []
    for i, color in enumerate(colors):
        parts.append(lathe(slab(line, 0.018), color, 8, arc=(i / 8 * TAU, (i + 1) / 8 * TAU), oval=OVAL))
        t = i / 8 * TAU
        seam = np.array([(math.sin(t) * r * OVAL[0], y, math.cos(t) * r * OVAL[1]) for r, y in skull(0.060, 0.165, count=11)])
        parts.append(sewn(seam, seam * (1, 1.3, 1), "fff8e8", 0.020))
    y = 0.165
    r = at_skull(0.050, y)
    parts.append(ring((0, y, 0), (r * OVAL[0], r * OVAL[1]), 0.022, "2f6fe0", squash=1.4, around=44))
    # A stubby peak.
    peak = lathe(slab(smooth([(r - 0.03, y + 0.008), (r + 0.06, y), (r + 0.135, y - 0.022), (r + 0.175, y - 0.048)]), 0.022), "2f6fe0", 22, arc=(-0.92, 0.92), oval=OVAL,
                 warp=lambda p, a: middle_out(p, a, r))
    parts.append(peak)
    parts.append(ball((0, 0.392, 0), (0.046, 0.022, 0.046), "ffd23f", None, 7, 14, kind=GLOSS))
    parts.append(sweep([(0, 0.39, 0), (0, 0.44, 0), (0, 0.488, 0)], (0.016, 0.012, 0.012), "ffd98a", 8, 2, kind=METAL))
    blades = [ball((0, 0, 0), (0.030, 0.026, 0.030), "ff4f5e", None, 8, 12, kind=GLOSS)]
    for s in (1, -1):
        blade = pillow(closed_spline([(0.02, 0.014), (0.10, 0.042), (0.20, 0.050), (0.262, 0.020), (0.255, -0.024), (0.18, -0.040), (0.08, -0.028), (0.02, -0.014)], 3), 0.018, "ffd23f" if s > 0 else "3fb3ff", 3, kind=GLOSS)
        blade.move((0, 0, 0), turn(x=-90 + 24)).move((0, 0, 0), turn(y=0 if s > 0 else 180))
        blades.append(blade)
    return {"hat": parts, "spin": (tilted(blades, at=(0, 0.498, 0)), (0, 0.498, 0))}


def middle_out(p, a, r):
    """Peaks reach furthest at the middle and hug the cap at the ends."""
    now = np.hypot(p[:, 0] / OVAL[0], p[:, 2] / OVAL[1])
    keep = np.clip(1 - (np.abs(a) / 0.95) ** 2.6, 0.02, 1)
    want = r - 0.03 + (now - (r - 0.03)) * keep
    p[:, 0] *= want / now
    p[:, 2] *= want / now
    p[:, 1] -= 0.020 * (np.abs(a) / 0.92) ** 2
    return p


@piece
def pancakes():
    parts = []
    y = 0.318
    for i, (x, z, r) in enumerate(((0, 0, 0.345), (0.022, -0.012, 0.325), (-0.018, 0.010, 0.335), (0.012, 0.004, 0.310))):
        rows = [(0.002, 0.036), (r * 0.55, 0.037), (r * 0.86, 0.034), (r * 0.97, 0.018), (r, 0.0), (r * 0.97, -0.018), (r * 0.86, -0.032), (r * 0.5, -0.034), (0.002, -0.034)]
        part = lathe(smooth(rows, 2), "f3bd6b", 34, closed=False, trim=lambda a, q, h, r=r: np.minimum(r * 0.90 - q + 0.008 * np.sin(a * 7), 0.2) - (np.abs(h) < 0.024) * 0.2,
                     trim_color="b96a2b", warp=lambda p, a, i=i: p * (1 + 0.018 * np.sin(a * 3 + i * 2)[:, None] * (1, 0, 1)))
        parts.append(part.move((x, y, z)))
        y += 0.066
    top = y - 0.028

    def drips(p, a):
        r = np.hypot(p[:, 0], p[:, 2])
        far = 1 + 0.10 * np.sin(a * 5 + 0.5) + 0.07 * np.sin(a * 3)
        fall = np.clip((r - 0.27) / 0.06, 0, 1) * np.clip(np.sin(a * 5 + 0.5) * 1.6, 0, 1) * (0.085 + 0.05 * np.sin(a * 3 + 1))
        p[:, 0] *= far
        p[:, 2] *= far
        p[:, 1] -= fall
        return p
    syrup = lathe(slab(smooth([(0.002, 0), (0.15, 0.002), (0.25, 0.0), (0.292, -0.010), (0.318, -0.034)]), 0.022), "a4501a", 50, warp=drips, kind=GLOSS).move((0.012, top + 0.012, 0.004))
    butter = ball((0.03, top + 0.048, 0.02), (0.090, 0.036, 0.090), "ffe88a", turn(y=28, z=-5), 10, 24, lambda p: np.sign(p) * np.abs(p) ** 0.45, kind=GLOSS)
    parts += [syrup, butter]
    for q in parts:
        q.swaying(lambda p: np.clip((p[:, 1] - 0.30) / 0.36, 0, 1) * 0.55)
    return dict(hat=parts)


# --- faces and necks -----------------------------------------------------------------------------

def arms(color, x=0.300, y=0.03, kind=GLOSS):
    q = [sweep([(x, y, 0.030), (x + 0.075, y + 0.005, -0.02), (x + 0.120, y + 0.008, -0.09), (x + 0.108, y + 0.008, -0.19)], (0.017, 0.016, 0.015, 0.012), color, 8, 4, kind=kind)]
    return [*q, q[0].flip()]


@piece
def stars():
    pink = "ff3f8e"
    parts = arms(pink)
    for s in (1, -1):
        m = turn(y=15 * s, x=-3)
        c = v3(0.196 * s, 0.004, 0.062)
        parts.append(pillow(star(0.178, 0.60, soft=2), 0.040, pink, 3, kind=GLOSS, flat=5).move(c, m @ turn(z=-6 * s)))
        lens = pillow(star(0.126, 0.62, soft=2), 0.030, "3a2c78", 3, kind=GLOSS, trim=lambda p, e: 0.020 - np.abs(p[:, 0] + p[:, 1] * 0.8 + 0.045), trim_color="8f7be8")
        parts.append(lens.move(c + m @ v3(0, 0, 0.012), m @ turn(z=-6 * s)))
    parts.append(sweep([(-0.075, 0.018, 0.084), (0, 0.030, 0.100), (0.075, 0.018, 0.084)], 0.018, pink, 8, 3, kind=GLOSS))
    return {"glasses@eyes": parts}


def moustache(color, size=1.0, curl=True, y=-0.055, z=0.026):
    parts = []
    path = [(0.004, 0.006, 0.012), (0.055, 0.012, 0.012), (0.115, -0.016, -0.004), (0.172, -0.012, -0.034), (0.205, 0.030, -0.056), (0.186, 0.062, -0.054), (0.160, 0.050, -0.044)]
    radii = (0.030, 0.043, 0.040, 0.028, 0.018, 0.013, 0.008)
    if not curl:
        path = [(0.004, 0.012, 0.012), (0.055, 0.010, 0.014), (0.115, -0.018, -0.002), (0.165, -0.062, -0.034)]
        radii = (0.034, 0.052, 0.048, 0.014)
    for s in (1, -1):
        q = sweep([v3(*p) * size * (s, 1, 1) + v3(0, y, z) for p in path], np.array(radii) * size, color, 12, 5, 0.8, kind=FLUFF)
        parts.append(q)
    return parts


@piece
def monocle():
    c = v3(0.187, -0.004, 0.058)
    m = turn(y=15, x=-3)
    gold = "ffc648"
    glass = [ring(c, 0.118, 0.0175, gold, m @ turn(x=90), 32, 8, kind=METAL), ball(c + m @ v3(0.02, 0.127, 0.0), 0.017, gold, None, 6, 10, kind=METAL)]
    shine = pillow([(-0.075, 0.020), (-0.055, 0.060), (0.0, 0.088), (-0.012, 0.070), (-0.042, 0.046), (-0.060, 0.016)], 0.006, "ffffff", 2, kind=GLOSS).move(c + m @ v3(0.008, 0, 0.004), m)
    glass.append(shine)
    chain = [c + m @ v3(0.116, -0.022, 0), v3(0.355, -0.13, 0.00), v3(0.402, -0.225, -0.10), v3(0.372, -0.290, -0.18)]
    path, _ = spline(chain, 0.01, 7)
    for i, p in enumerate(path[1:]):
        glass.append(ball(p, 0.0135, gold, None, 5, 7, kind=METAL))
    return {"glass@eyes": glass, "lip@nose": moustache("5b3423")}


@piece
def disguise():
    black, skin = "2b2838", "ff9f8a"
    parts = arms(black, 0.290, 0.02)
    for s in (1, -1):
        m = turn(y=13 * s, x=-3)
        c = v3(0.190 * s, 0.0, 0.060)
        parts.append(ring(c, 0.124, 0.024, black, m @ turn(x=90), 34, 10, kind=GLOSS))
        brow = [c + m @ v3(-0.115 * s, 0.150, 0.014), c + m @ v3(-0.03 * s, 0.186, 0.022), c + m @ v3(0.065 * s, 0.180, 0.012), c + m @ v3(0.145 * s, 0.138, -0.012)]
        parts.append(sweep(brow, (0.026, 0.040, 0.036, 0.014), "3b2a2f", 10, 5, kind=FLUFF))
    parts.append(sweep([(-0.075, 0.012, 0.082), (0, 0.022, 0.096), (0.075, 0.012, 0.082)], 0.020, black, 8, 3, kind=GLOSS))
    nose = [ball((0, 0.012, 0.060), (0.082, 0.078, 0.092), skin, None, 14, 22, kind=GLOSS), ball((0.052, -0.012, 0.034), (0.045, 0.042, 0.050), skin, None, 9, 14, kind=GLOSS), ball((-0.052, -0.012, 0.034), (0.045, 0.042, 0.050), skin, None, 9, 14, kind=GLOSS),
            sweep([(0, 0.05, 0.05), (0, 0.10, 0.012), (0, 0.13, -0.02)], (0.055, 0.042, 0.030), skin, 14, 4, kind=GLOSS)]
    return {"glasses@eyes": parts, "nose@nose": [*nose, *moustache("3b2a2f", 1.0, False, -0.070, 0.034)]}


@piece
def rednose():
    return {"nose@nose": [ball((0, 0.004, 0.050), (0.098, 0.094, 0.088), "f0101f", None, 18, 28, kind=GLOW)]}


@piece
def bowtie():
    red, dot = "d61d3c", "fff4dd"
    c = v3(0, -0.045, 0.262)
    parts = [ring((0, 0.0, 0), (0.224, 0.204), 0.030, red, turn(x=8), 36, 8, squash=1.2)]
    dots = [(0.075, 0.030), (0.078, -0.036), (0.128, 0.0), (0.176, 0.058), (0.180, -0.056), (0.182, 0.004), (0.128, 0.068), (0.130, -0.068)]
    loop = closed_spline([(0.0, 0.022), (0.07, 0.056), (0.155, 0.108), (0.215, 0.098), (0.222, 0.0), (0.215, -0.098), (0.155, -0.108), (0.07, -0.056), (0.0, -0.022)], 4)
    for s in (1, -1):
        wing = pillow(loop, 0.088, red, 6, middle=(0.118, 0), flat=2.4)
        parts.append(wing.move(c, turn(y=9)) if s > 0 else wing.move(c, turn(y=9)).flip())
        for x, y in dots:
            z = 0.044 * max(0.0, 1 - ((abs(x - 0.125) / 0.105) ** 2.4 + (abs(y) / 0.102) ** 2.4)) ** 0.62
            b = ball(v3(x, y, z), (0.0165, 0.0165, 0.006), dot, None, 5, 10).move(c, turn(y=9))
            parts.append(b if s > 0 else b.flip())
    parts.append(ball(c + v3(0, 0, 0.010), (0.044, 0.054, 0.046), "c2203c", None, 10, 14))
    for q in parts[1:]:
        q.move(c * -0.22, None, 1.22)
    return {"tie@neck": parts}


@piece
def scarf():
    red, cream = "c4202c", "fff1d6"
    parts = []
    for y, tilt, r, tube, start in ((0.030, 6, 1.0, 0.070, 0.0), (-0.066, -4, 1.10, 0.062, 0.03)):
        q = ring((0, y, 0), (0.246 * r, 0.226 * r), tube, red, turn(x=tilt, z=tilt * 0.6), 60, 12, squash=0.86, kind=KNIT, trim_color=cream, stripe=0.148)
        parts.append(q)
    for path, radii in (([(0.105, -0.02, 0.262), (0.150, -0.12, 0.320), (0.165, -0.24, 0.345), (0.160, -0.365, 0.350)], (0.058, 0.074, 0.078, 0.080)),
                        ([(0.085, 0.00, -0.268), (0.135, -0.10, -0.330), (0.165, -0.24, -0.370), (0.175, -0.37, -0.385)], (0.056, 0.072, 0.076, 0.078))):
        front = path[0][2] > 0
        q = sweep(path, radii, red, 18, 7, 0.34, 3, out=(0.12, 0.2, 1 if front else -1), kind=KNIT, stripe=0.15, trim_color=cream)
        top, low = path[0][1], path[-1][1]
        sway = lambda p, top=top, low=low: np.clip((top - 0.02 - p[:, 1]) / (top - low), 0, 1)
        parts.append(q.swaying(sway))
        for i in range(6):
            x = path[-1][0] + (i - 2.5) * 0.027
            z = path[-1][2]
            f = sweep([(x, low - 0.012, z), (x + 0.004, low - 0.050, z), (x, low - 0.088, z)], (0.010, 0.013, 0.009), cream, 6, 2)
            f.sway[:] = 1.0
            parts.append(f)
    parts.append(ball((0.098, -0.030, 0.272), (0.076, 0.078, 0.060), red, turn(z=20), 10, 16, kind=KNIT))
    return {"scarf@neck": parts}


@piece
def medal():
    blue, gold = "2f7be8", "ffbf2e"
    parts = [ring((0, 0.004, 0), (0.220, 0.200), 0.020, blue, turn(x=6), 36, 8, squash=1.5)]
    c = v3(0, -0.262, 0.335)
    for s in (1, -1):
        parts.append(sweep([(0.150 * s, -0.030, 0.196), (0.100 * s, -0.115, 0.285), (0.022 * s, -0.200, 0.326)], 0.036, blue, 12, 5, 0.26, out=(0.25 * s, 0.35, 1),
                           trim=lambda t, d, a: 0.010 - np.abs(np.sin(a)) * 0.034 + 0.0, trim_color="ffffff"))
    disc = lathe(slab(smooth([(0.002, 0.0), (0.07, 0.0), (0.098, 0.004), (0.112, 0.0)]), 0.030), gold, 36, kind=METAL).move((0, 0, 0), turn(x=90))
    rim = ring((0, 0, 0.006), 0.107, 0.016, "ffd766", turn(x=90), 36, 8, kind=METAL)
    badge = pillow(star(0.070, 0.5, soft=1), 0.040, "fff0b0", 3, kind=METAL).move((0, 0, 0.018))
    loop = ring((0, 0.122, 0), 0.024, 0.009, gold, turn(y=90) @ turn(x=90), 14, 6, kind=METAL)
    tilt = turn(x=-8)
    hang = [q.move(c, tilt) for q in (disc, rim, badge, loop)]
    for q in hang:
        q.sway[:] = 0.42
    return {"medal@neck": parts + hang}


@piece
def donut():
    dough, icing = "f2b56b", "ff86b8"
    c, r, tube = v3(0, -0.015, 0.012), (0.365, 0.350), 0.112
    parts = [ring(c, r, tube, dough, turn(x=5), 60, 22, squash=0.92, kind=GLOSS)]

    def wavy(p, a, roll):
        middle = np.stack([np.sin(a) * r[0], 0 * a, np.cos(a) * r[1]], -1)
        return middle + (p - middle)
    # Icing: the same ring, a little fatter, whose edge wanders.
    low = lambda a: 0.10 + 0.15 * np.sin(a * 7 + 0.4) + 0.10 * np.sin(a * 11)
    rows = np.linspace(0, 1, 13)
    around = 72
    p, turns = [], np.linspace(0, TAU, around, endpoint=False)
    for t in rows:
        roll = low(turns) + t * (math.pi - low(turns) + 0.15)
        fat = tube + 0.015 * min(1.0, 4 * min(t, 1 - t) + 0.05)
        out = np.stack([np.sin(turns), 0 * turns, np.cos(turns)], -1)
        p.append(out * (r[0], 0, r[1]) + (out * np.cos(roll)[:, None] + np.outer(np.sin(roll), v3(0, 0.92, 0))) * fat)
    p = np.concatenate(p)
    middle = np.tile(np.stack([np.sin(turns) * r[0], 0 * turns, np.cos(turns) * r[1]], -1), (len(rows), 1))
    n, faces = turned(p, p - middle, lattice(len(rows), around, True))
    parts.append(Part(p, n, faces, icing, GLOSS).move(c, turn(x=5)))
    dice = np.random.default_rng(3)
    colors = ("ffffff", "ffe04a", "4fc3ff", "7be07a", "ff4f5e")
    for i in range(44):
        a = i / 44 * TAU + dice.uniform(-0.05, 0.05)
        roll = dice.uniform(0.55, 1.5)
        out = v3(math.sin(a), 0, math.cos(a))
        n = out * math.cos(roll) + v3(0, math.sin(roll), 0)
        q = out * (r[0], 0, r[1]) + n * (1, 0.92, 1) * (tube + 0.017)
        d = frame(n) @ turn(z=dice.uniform(0, 180)) @ v3(0.017, 0, 0)
        parts.append(sweep([q - d, q, q + d], 0.0082, colors[i % 5], 5, 1, caps=2, kind=GLOSS).move(c, turn(x=5)))
    return {"ring@neck": parts}


# --- backs ---------------------------------------------------------------------------------------

@piece
def cape():
    red, gold = "cf1730", "ffbe2a"
    us, vs = np.linspace(-1, 1, 41), np.linspace(0, 1, 17)
    long = 0.52

    def spot(u, v, side):
        wide = 0.98 - 0.10 * v
        a = u * wide * 1.30
        r = 0.255 + 0.125 * v ** 0.8
        fold = 0.026 * v ** 1.2 * np.sin(u * 15.5) + 0.012 * v * np.sin(u * 7 + 1)
        shoulder = 0.055 * np.abs(u) ** 2 * (1 - v) ** 3
        k = r + fold + 0.007 * side
        hem = 0.030 * (1 - np.abs(u) ** 2.0) + 0.0
        return np.stack([np.sin(a) * k * (1.10 + 0.60 * v), 0.005 - v * (long + hem) + shoulder, -np.cos(a) * k * (0.96 + 0.18 * v)], -1)
    U, V = np.meshgrid(us, vs)
    U, V = U.ravel(), V.ravel()
    outer, inner = spot(U, V, 1), spot(U, V, -1)
    w, h = len(us), len(vs)
    faces = [(i * w + j, i * w + j + 1, (i + 1) * w + j + 1, (i + 1) * w + j) for i in range(h - 1) for j in range(w - 1)]
    m = w * h
    away = outer * (1, 0, 1)
    n, faces = turned(outer, away, faces)
    edge = np.minimum(np.minimum((1 - V) * long, (1 - np.abs(U)) * 0.42), 0.5)
    rim = [*range(w), *[(i + 1) * w - 1 for i in range(1, h)], *[(h - 1) * w + j for j in range(w - 2, -1, -1)], *[i * w for i in range(h - 2, 0, -1)]]
    side = [(rim[k], rim[(k + 1) % len(rim)], rim[(k + 1) % len(rim)] + m, rim[k] + m) for k in range(len(rim))]
    front = Part(outer, n, faces, red, trim=0.026 - edge, trim_color=gold, sway=V)
    lining = Part(np.concatenate([inner, outer]), np.concatenate([-n, -n]), [*[f[::-1] for f in faces], *side], "ffb52e", sway=np.concatenate([V, V]))
    parts = [front, lining]
    # Collar, clasps and a star sewn on the back.
    parts.append(ring((0, 0.012, 0), (0.244, 0.222), 0.038, red, turn(x=7), 40, 10, squash=1.1))
    for s in (1, -1):
        parts.append(ball((0.120 * s, -0.018, 0.232), (0.040, 0.040, 0.022), gold, turn(y=26 * s), 8, 16, kind=METAL))
    badge = pillow(star(0.130, 0.5, soft=1), 0.014, gold, 3)
    v = np.clip((-(badge.p[:, 1] - 0.235)) / long, 0, 1)
    u = np.clip(badge.p[:, 0] / 0.54, -1, 1)
    lift = badge.p[:, 2]
    flat = spot(u, v, 1)
    out = unit(flat * (1, 0, 1))
    badge.p = flat + out * (0.012 + np.maximum(lift, 0) * 1.2)[:, None]
    badge.n = out_of(badge.p, badge.faces, out)
    badge.sway = v
    parts.append(badge)
    return {"cape@neck": parts}


def wing_pair(make, hinge):
    """Two nodes that turn about their own hinges."""
    left = make()
    right = [q.flip() for q in left]
    h = v3(*hinge)
    for q in left:
        q.move(h)
    for q in right:
        q.move(h * (-1, 1, 1))
    return {"wing_L": (left, h), "wing_R": (right, h * (-1, 1, 1))}


def strap_pads(color):
    return [ball((0.075 * s, 0.0, -0.030), (0.055, 0.105, 0.040), color, None, 9, 14) for s in (1, -1)]


@piece
def butterfly():
    def make():
        top = closed_spline([(0.0, 0.03), (0.07, 0.19), (0.22, 0.38), (0.43, 0.46), (0.555, 0.385), (0.54, 0.235), (0.42, 0.10), (0.24, 0.015), (0.06, -0.01)], 4)
        low = closed_spline([(0.0, 0.0), (0.12, 0.035), (0.29, 0.02), (0.41, -0.085), (0.405, -0.225), (0.31, -0.305), (0.20, -0.255), (0.10, -0.13), (0.02, -0.04)], 4)
        parts = [pillow(low, 0.040, "ff9d2e", 5, border=0.045, border_color="3a2a5c", middle=(0.23, -0.11)).move((0.01, 0, 0.008)),
                 pillow(top, 0.044, "ff7a2e", 6, border=0.050, border_color="3a2a5c", middle=(0.30, 0.22)).move((0.01, 0, -0.010))]
        for x, y, r, color in ((0.30, 0.255, 0.082, "ffe27a"), (0.30, 0.255, 0.040, "4fc3ff"), (0.24, -0.115, 0.062, "ffe27a"), (0.24, -0.115, 0.030, "ff5d9e")):
            for z in (1, -1):
                base = (-0.010 if y > 0 else 0.008) + z * (0.021 if r > 0.05 else 0.028)
                parts.append(ball((x + 0.01, y, base), (r, r * 1.12, 0.010), color, None, 6, 18))
        for x, y, r in ((0.50, 0.385, 0.020), (0.525, 0.310, 0.017), (0.42, 0.425, 0.017), (0.375, -0.205, 0.016), (0.315, -0.268, 0.015)):
            for z in (1, -1):
                parts.append(ball((x + 0.01, y, (-0.010 if y > 0 else 0.008) + z * 0.012), (r, r, 0.012), "fff3da", None, 5, 10))
        for q in parts:
            q.move((0, 0, 0), turn(y=22) @ turn(z=-13), 1.46)
        return parts
    body = [*strap_pads("3a2a5c"), sweep([(0, 0.15, -0.055), (0, 0.03, -0.075), (0, -0.14, -0.055)], (0.034, 0.044, 0.022), "3a2a5c", 12, 4, kind=FLUFF)]
    return {"pack@back": body, **{k + "@back": v for k, v in wing_pair(make, (0.03, 0.03, -0.075)).items()}}


@piece
def bee():
    def make():
        parts = []
        for path, z, turn_ in (((0.40, 0.115), 0, 34), ((0.28, 0.085), 0.02, -14)):
            q = pillow(egg(path[1], path[0] / 2, 22, (0, path[0] / 2), 0.0) * (1, 1), 0.026, "d8f3ff", 5, border=0.016, border_color="8fc9ec", kind=GLOSS)
            parts.append(q.move((0, 0, z), turn(z=-(90 - turn_))))
            t = np.linspace(0.05, 0.85, 5)
            for s in (1, -1):
                for bend in (1, -1):
                    parts.append(sweep([(0.012 * bend * math.sin(k * 3) * 2.2, k * path[0], 0.0135 * s) for k in t], 0.0045, "8fc9ec", 5, 1, caps=1).move((0, 0, z), turn(z=-(90 - turn_))))
        for q in parts:
            q.move((0, 0, 0), turn(y=20) @ turn(z=3), 1.9)
        return parts
    # A stuffed bee's bottom, stripes and all.
    path = [(0, 0.115, -0.045), (0, 0.040, -0.125), (0, -0.085, -0.170), (0, -0.215, -0.165), (0, -0.290, -0.140)]
    tail = sweep(path, (0.105, 0.150, 0.165, 0.110, 0.030), "ffc928", 26, 9, stripe=0.142, trim_color="33283a", kind=FLUFF)
    sting = sweep([(0, -0.285, -0.142), (0, -0.345, -0.118)], (0.024, 0.004), "33283a", 10, 3, kind=GLOSS)
    return {"pack@back": [*strap_pads("33283a"), tail, sting], **{k + "@back": v for k, v in wing_pair(make, (0.045, 0.085, -0.115)).items()}}


@piece
def shell():
    green, dark, cream = "8a5a2f", "5b3a24", "ffe9b8"
    rx, ry, rz = 0.335, 0.345, 0.225
    count, rows = 48, 13
    p = []
    for i in range(rows):
        t = i / (rows - 1) * math.pi / 2
        for j in range(count):
            a = j / count * TAU
            p.append((math.sin(t) * math.sin(a) * rx, math.sin(t) * math.cos(a) * ry, -math.cos(t) * rz))
    p = np.array(p)
    n, faces = turned(p, p + v3(0, 0, -0.01), lattice(rows, count, True))
    parts = [Part(p, n, faces, dark)]
    rim = ring((0, 0, 0), (rx + 0.004, ry + 0.004), 0.040, cream, turn(x=90), 48, 10)
    parts.append(rim)
    belly = lathe(smooth([(0.002, 0.0), (0.2, 0.0), (0.325, 0.0)], 2), cream, 30, closed=False).move((0, 0, 0.012), turn(x=90))
    parts.append(belly)

    def plate(cx, cy, r, sides=6, spin=0.0, sx=1.0):
        q = [(cx + math.sin(spin + k / sides * TAU) * r * sx, cy + math.cos(spin + k / sides * TAU) * r) for k in range(sides)]
        part = pillow(rounded(q, 2), 0.050, "5fb84a", 5, border=0.022, border_color="3f8f3a", flat=4)
        x, y, lift = part.p[:, 0].copy(), part.p[:, 1].copy(), part.p[:, 2].copy()
        flat = np.sqrt(np.maximum(0.0, 1 - (x / rx) ** 2 - (y / ry) ** 2))
        base = np.stack([x, y, -flat * rz], -1)
        out = unit(base / np.array([rx * rx, ry * ry, rz * rz]))
        part.p = base + out * lift[:, None]
        # Laying it on the far side mirrored it.
        part.faces = [f[::-1] for f in part.faces]
        part.n, part.faces = right_way(part.p, part.faces, part.p.mean(0))
        return part
    parts.append(plate(0, 0.0, 0.112, 6, 0, 1.0))
    parts += [plate(0, 0.196, 0.092, 6, 0), plate(0, -0.196, 0.092, 6, 0)]
    for s in (1, -1):
        parts += [plate(0.178 * s, 0.100, 0.094, 6, 0, 0.92), plate(0.178 * s, -0.100, 0.094, 6, 0, 0.92)]
    for s in (1, -1):
        parts += [plate(0.135 * s, 0.262, 0.036, 6, 0), plate(0.135 * s, -0.262, 0.036, 6, 0), plate(0.275 * s, 0.0, 0.034, 6, 0)]
    for q in parts:
        q.move((0, -0.120, -0.078), turn(x=-6))
    return {"pack@back": parts}


@piece
def jetpack():
    coral, white, steel = "e8382a", "f7f9ff", "aebfd2"
    parts = [ball((0, 0.0, -0.040), (0.120, 0.165, 0.060), steel, None, 12, 20, lambda p: np.sign(p) * np.abs(p) ** 0.6, kind=METAL)]
    flames = []
    for s in (1, -1):
        x, z = 0.150 * s, -0.135
        can = [(0.002, 0.330), (0.045, 0.305), (0.085, 0.245), (0.108, 0.165), (0.112, 0.05), (0.112, 0.016), (0.112, 0.014), (0.112, -0.074), (0.112, -0.076), (0.112, -0.10), (0.104, -0.165), (0.080, -0.190)]
        parts.append(lathe(smooth(can, 3), coral, 28, closed=False, kind=GLOSS, trim=lambda a, r, y: np.minimum(0.045 - np.abs(y + 0.03), 0.2), trim_color=white).move((x, 0, z)))
        for y in (0.160, -0.145):
            parts.append(ring((x, y, z), 0.111 if y > 0 else 0.108, 0.013, "ffcf5a", None, 28, 6, kind=METAL))
        parts.append(lathe(slab(smooth([(0.045, -0.185), (0.062, -0.215), (0.098, -0.262)]), 0.016), steel, 24, kind=METAL).move((x, 0, z)))
        fin = pillow(closed_spline([(0.0, 0.03), (0.10, -0.03), (0.165, -0.155), (0.155, -0.215), (0.06, -0.165), (0.0, -0.150)], 4), 0.030, "ffcf5a", 4, middle=(0.06, -0.08), kind=GLOSS)
        fin.move((0.255, -0.02, z))
        parts.append(fin if s > 0 else fin.flip())
        flames.append(ball((x, -0.335, z), (0.066, 0.125, 0.066), "ff8a1e", None, 12, 16, lambda p: p * np.stack([1 - 0.45 * -p[:, 1] * (p[:, 1] < 0), 1 + 0 * p[:, 1], 1 - 0.45 * -p[:, 1] * (p[:, 1] < 0)], -1), kind=GLOW))
        flames.append(ball((x, -0.300, z), (0.074, 0.070, 0.074), "ffe04a", None, 8, 14, kind=GLOW))
    return {"pack@back": parts, "flame@back": (flames, (0, -0.215, -0.135))}


@piece
def key():
    brass = "ffbe3d"
    plate = lathe(slab(smooth([(0.002, 0.018), (0.07, 0.016), (0.105, 0.0)]), 0.018), brass, 28, kind=METAL).move((0, -0.02, -0.030), turn(x=-90))
    parts = [plate]
    for i in range(4):
        a = (i + 0.5) / 4 * TAU
        parts.append(ball((math.sin(a) * 0.078, -0.02 + math.cos(a) * 0.078, -0.044), 0.013, "ffe2a0", None, 6, 8, kind=METAL))
    turning = [sweep([(0, -0.02, -0.03), (0, -0.02, -0.12), (0, -0.02, -0.215)], (0.030, 0.026, 0.030), brass, 12, 3, kind=METAL),
               ball((0, -0.02, -0.225), (0.052, 0.052, 0.034), brass, None, 10, 16, kind=METAL)]
    for s in (1, -1):
        turning.append(ring((0.168 * s, -0.02, -0.225), (0.112, 0.128), 0.034, brass, turn(x=90), 32, 10, kind=METAL))
    for q in parts + turning:
        q.move((0, 0.01, 0), None, 1.38)
    return {"pack@back": parts, "spin@back": (turning, (0, -0.018, -0.31))}


@piece
def gift():
    """Not to wear: the box a new piece comes in. It stands on y = 0 and is one unit wide."""
    wrap, wrap_lid, gold, dot = "2fc9c0", "49ddd2", "ffc62e", "fff6dd"
    rows = [0.35, 0.65, 0.85, 0.93, 0.97, 0.99, 1.0]

    def brick(wide, deep, low, high, color, soft=2):
        outline = rounded([(-wide, -deep), (wide, -deep), (wide, deep), (-wide, deep)], soft)
        return pillow(outline, high - low, color, flat=22.0, rows=rows, middle=(0, 0)).move((0, (low + high) * 0.5, 0), turn(x=90))

    box = [brick(0.46, 0.46, 0.0, 0.70, wrap), brick(0.105, 0.475, -0.01, 0.70, gold, 1), brick(0.475, 0.105, -0.01, 0.70, gold, 1)]
    for turned_ in range(4):
        for x, y in ((0.27, 0.17), (-0.25, 0.30), (0.24, 0.47), (-0.28, 0.54), (-0.21, 0.10)):
            box.append(ball((x, y, 0.462), (0.045, 0.045, 0.014), dot, None, 6, 12).move((0, 0, 0), turn(y=90 * turned_)))
    lid = [brick(0.53, 0.53, 0.64, 0.82, wrap_lid), brick(0.115, 0.545, 0.63, 0.835, gold, 1), brick(0.545, 0.115, 0.63, 0.835, gold, 1)]
    loop = closed_spline([(0.0, 0.02), (0.09, 0.10), (0.22, 0.17), (0.33, 0.12), (0.33, 0.0), (0.22, -0.07), (0.09, -0.05), (0.0, -0.02)], 4)
    for angle in (0, 180, 90, 270):
        lid.append(pillow(loop, 0.15, gold, 6, middle=(0.19, 0.03), flat=2.2).move((0, 0.90, 0), turn(y=angle + 45, z=0)))
    lid.append(ball((0, 0.91, 0), (0.085, 0.075, 0.085), "ffb01a", None, 10, 14))
    return {"box@skull": box, "lid@skull": (lid, (0, 0.72, 0))}
