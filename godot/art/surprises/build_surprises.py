"""Models what falls from the sky once a round: a giant bath duck, and a piñata on balloons with its sweets.
Run: blender -b --factory-startup -P godot/art/surprises/build_surprises.py -- godot/surprises [fast]
Writes meshes/surprises.glb for toys/toy.gdshader: vertex colour is the paint with shade baked in, uv is (roughness, fluff)."""
import math
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, "../toys"))
from build_toys import *  # noqa: F403
from build_toys import ALONG_Z, BLACK, CLOTH, CREAM, FAST, NAVY, OUT, PAINT, RUBBER, WHITE, ball, star, ink, lathe_c, sdf
from kit import *  # noqa: F403
import bpy
import numpy as np

GLOSS, PAPER, CARD, FOILED = (0.15, 0.0), (0.8, 0.15), (0.9, 0.3), (0.2, 0.0)
HOT, TURQ, SUN, TANG, PLUM = ink("ff3d8b"), ink("12c4c0"), ink("ffd21f"), ink("ff7a1c"), ink("8a45dd")
BROWN = ink("a8733f")


def unit(v):
    v = np.asarray(v, float)
    return v / np.linalg.norm(v)


def facing(way, up=(0, 1, 0)):
    """A basis whose +z looks along way."""
    z = unit(way)
    x = unit(np.cross(up, z))
    return np.stack([x, np.cross(z, x), z], 1)


def mix(a, b, t):
    return a + (b - a) * np.asarray(t)[..., None]


class Big:
    """An sdf sculpt written in metres but carved small, where the sculpting tools behave."""

    def __init__(self, scale):
        self.k, self.s = scale, sdf.Sculpt()

    def ball(self, c, r, k=0.1, cut=False, rot=None):
        shape = sdf.ball(np.asarray(c, float) * self.k, np.asarray(r, float) * self.k, rot)
        self.s.cut(shape, k * self.k) if cut else self.s.add(shape, "x", k * self.k)

    def tube(self, pts, r, k=0.1, flat=None, cut=False, rot=None):
        shape = sdf.tube(np.asarray(pts, float) * self.k, np.asarray(r, float) * self.k, flat, rot)
        self.s.cut(shape, k * self.k) if cut else self.s.add(shape, "x", k * self.k)

    def hit(self, start, way):
        """The first point of the skin along a ray, in metres."""
        p, way = np.asarray(start, float) * self.k, unit(way)
        for _ in range(140):
            p = p + way * np.clip(self.s(p[None])[0], -0.02, 0.2) * 0.8
        return p / self.k

    def mesh(self, kit, h, colour_at, stuff, bend=None):
        v, q = self.s.mesh(h * self.k * (1.5 if FAST else 1.0))
        v = v / self.k
        f = np.vstack([q[:, [0, 1, 2]], q[:, [0, 2, 3]]])
        n = np.cross(v[f[:, 1]] - v[f[:, 0]], v[f[:, 2]] - v[f[:, 0]])
        if np.sum(n * (v[f].mean(1) - v.mean(0))) < 0:
            f = f[:, ::-1]
        c = colour_at(v)
        kit.add(bend(v) if bend else v, f, (1, 1, 1), stuff)
        kit.c[-1][:] = c


# ---------------------------------------------------------------- the duck
def wing(kit, body, s, colour_at):
    """A wing pressed out of the duck's own side: a plump shoulder that ends in three feathers."""
    mid = np.array([-0.1, 0.92])  # z, y
    edge = np.array([(0.5, 0.93), (0.36, 1.13), (0.02, 1.23), (-0.4, 1.25), (-0.9, 1.3), (-0.66, 1.08), (-0.86, 0.97), (-0.6, 0.83), (-0.7, 0.66), (-0.34, 0.6), (0.06, 0.62), (0.36, 0.74)]) - mid
    n = len(edge)
    ring, share = [], []
    for i in range(n):
        a, b, c, d = (edge[(i + k) % n] for k in (-1, 0, 1, 2))
        # Tips and notches stay tight, the shoulder stays round.
        pull = 0.12 if i in (4, 5, 6, 7) else 0.4
        for q in np.linspace(0, 1, 9, endpoint=False):
            m0, m1 = (c - a) * pull, (d - b) * pull
            ring.append(b * (2 * q**3 - 3 * q**2 + 1) + m0 * (q**3 - 2 * q**2 + q) + c * (3 * q**2 - 2 * q**3) + m1 * (q**3 - q**2))
            near = [abs(i + q - k) for k in (5, 7)]
            share.append(max(0.0, 1 - min(near) / 0.55))
    ring, share = np.array(ring), np.array(share)
    rows = np.array([0.0005, 0.18, 0.36, 0.52, 0.66, 0.78, 0.87, 0.94, 0.98, 1.0, 1.015])
    v = []
    for r in rows:
        spot = mid + ring * r
        p = np.stack([np.full(len(ring), s * 1.6), spot[:, 1], spot[:, 0]], -1) * body.k
        for _ in range(70):
            p[:, 0] -= s * np.clip(body.s(p), -0.02, 0.2) * 0.8
        out = sdf.gradient(body.s, p)
        aft = smooth(0.2, 0.75, -spot[:, 0])
        high = (0.12 + 0.05 * aft) * max(0.0, 1 - min(r, 1) ** 4) ** 0.5 - (0.03 if r > 1 else 0.0)
        high = high - 0.085 * share ** 1.5 * smooth(0.3, 0.85, r) * (r <= 1) * (1 - smooth(0.93, 1.0, r))
        v.append(p / body.k + out * high[:, None])
    v = np.vstack(v)
    m = len(ring)
    f = []
    for i in range(len(rows) - 1):
        for j in range(m):
            k = (j + 1) % m
            a, b, d, e = i * m + j, i * m + k, (i + 1) * m + k, (i + 1) * m + j
            f += [(a, b, d), (a, d, e)]
    f = np.array(f)
    nrm = np.cross(v[f[:, 1]] - v[f[:, 0]], v[f[:, 2]] - v[f[:, 0]])
    if nrm[:, 0].sum() * s < 0:
        f = f[:, ::-1]
    kit.add(v, f, (1, 1, 1), GLOSS)
    kit.c[-1][:] = colour_at(v)


def duck():
    kit = Kit()
    b = Big(0.2)
    b.ball((0, 0.66, -0.12), (1.13, 0.9, 1.26))
    b.ball((0, 0.72, 0.42), (0.96, 0.76, 0.84), 0.3)
    # The broad flat back people bounce on.
    b.ball((0, 0.9, -0.55), (0.92, 0.66, 0.8), 0.2)
    b.tube([(0, 1.0, -0.88), (0, 1.2, -1.2), (0, 1.53, -1.4)], [0.33, 0.22, 0.11], 0.4, (1.3, 1, 1))
    b.tube([(0, 1.2, 0.5), (0, 1.75, 0.6)], [0.52, 0.5], 0.3)
    head = np.array([0, 2.04, 0.62])
    b.ball(head, (0.68, 0.64, 0.66), 0.16)
    yellow, deep, blush = ink("ffbf00"), ink("f58f00"), ink("ff8a3c")

    def rubber(v):
        c = mix(deep, yellow, smooth(-0.05, 0.6, v[:, 1]))
        for s in (1, -1):
            away = np.linalg.norm((v - (s * 0.5, 1.84, 1.0)) * (1, 1.25, 1), axis=1)
            c = c + (blush - c) * (0.6 * smooth(0.24, 0.05, away))[:, None]
        return c

    def sit(v):
        # A flat bottom with a soft edge.
        v = v.copy()
        k = 0.16
        h = np.maximum(k - np.abs(v[:, 1]), 0) / k
        v[:, 1] = np.maximum(np.maximum(v[:, 1], 0) + h * h * k * 0.25 - k * 0.25, 0)
        return v
    b.mesh(kit, 0.079, rubber, GLOSS, sit)
    print("  back of the duck, height at z:", [(z, round(float(b.hit((0, 2.6, z), (0, -1, 0))[1]) - 0.04, 2)) for z in (-0.2, -0.4, -0.6, -0.8, -1.0)])
    for s in (1, -1):
        wing(kit, b, s, rubber)
    ring = [b.hit((3 * math.cos(a), 0.46, 3 * math.sin(a)), (-math.cos(a), 0, -math.sin(a))) for a in np.linspace(0, TAU, 73)]
    tube(kit, np.array(ring) - (0, 0.036, 0), 0.017, 6, ink("ffd84a"), GLOSS, caps=False)

    # The bill: a broad upper lip that turns up at the end, and a lower one tucked in under it.
    bill = Big(0.3)
    bill.ball((0, 1.93, 1.2), (0.36, 0.17, 0.3))
    bill.ball((0, 1.9, 1.38), (0.37, 0.085, 0.2), 0.12, rot=sdf.turn(-14))
    orange, red = ink("ff6a12"), ink("e8430a")
    bill.mesh(kit, 0.047, lambda v: mix(red, orange, smooth(1.8, 1.95, v[:, 1])), GLOSS)
    low = Big(0.3)
    low.ball((0, 1.79, 1.2), (0.3, 0.115, 0.27))
    low.mesh(kit, 0.042, lambda v: np.broadcast_to(ink("e2480c"), v.shape), GLOSS)
    smile = []
    for a in np.linspace(-1.5, 1.5, 21):
        lift = 0.115 * (abs(a) / 1.5) ** 3
        p = np.array([0.405 * math.sin(a), 1.82 + lift, 1.2 + 0.3 * math.cos(a)])
        smile.append(p)
    tube(kit, smile, [0.012] + [0.022] * 19 + [0.012], 8, ink("7a1c08"), GLOSS)
    for s in (1, -1):
        ball(kit, (s * 0.1, 2.075, 1.31), (0.03, 0.014, 0.04), ink("8a2408"), GLOSS, 12, 6)
    # Eyes.
    for s in (1, -1):
        way = unit((s * 0.47, 0.2, 0.86))
        at = b.hit(head + way * 1.6, -way)
        basis = facing(way) @ turn(0, 0, s * -0.1)
        put = lambda x, y, z: at + basis @ np.array([x, y, z])
        ball(kit, put(0, 0, -0.03), (0.175, 0.235, 0.085), WHITE, GLOSS, 30, 16, basis)
        ball(kit, put(-s * 0.03, -0.015, 0.012), (0.122, 0.172, 0.065), ink("141226"), (0.1, 0), 28, 14, basis)
        ball(kit, put(-s * 0.03 + 0.045, 0.07, 0.055), (0.045, 0.055, 0.024), WHITE, (0.1, 0), 14, 8, basis)
        ball(kit, put(-s * 0.03 - 0.045, -0.085, 0.052), (0.022, 0.026, 0.018), WHITE, (0.1, 0), 10, 6, basis)
        brow = []
        for x, y in ((-0.11, 0.29), (0.0, 0.34), (0.12, 0.3)):
            far = unit(put(s * x - s * 0.01, y, 0) - head)
            brow.append(b.hit(head + far * 1.5, -far) + far * 0.012)
        tube(kit, *sdf.spline(brow, [0.016, 0.032, 0.016]), 8, ink("c4690a"), GLOSS)
    # The sailor's cap, over one eye.
    cap = Kit()
    blue, band = ink("1f3a8a"), ink("fffaf0")
    lathe_c(cap, [(0.3, -0.06, band), (0.335, -0.05, band), (0.345, 0.0, band), (0.345, 0.08, band), (0.33, 0.105, band), (0.32, 0.11, blue), (0.4, 0.14, blue), (0.455, 0.185, blue), (0.46, 0.215, blue),
                  (0.43, 0.25, blue), (0.34, 0.268, blue), (0.2, 0.275, blue), (0.0005, 0.278, blue)], 40, (0.6, 0.35))
    tube(cap, [(0.35 * math.cos(a), 0.026, 0.35 * math.sin(a)) for a in np.linspace(0, TAU, 41)], 0.013, 6, ink("e8323c"), CLOTH, caps=False)
    ball(cap, (0, 0.3, 0), (0.07, 0.055, 0.07), ink("e8323c"), (0.8, 0.6), 16, 10)
    star(cap, (0, 0.035, 0.345), 0.075, ink("ffc928"), np.eye(3), 0.022, FOILED)
    for s in (1, -1):
        tail = [(s * 0.03, 0.03, -0.34), (s * 0.07, -0.08, -0.43), (s * 0.12, -0.24, -0.47), (s * 0.13, -0.36, -0.53)]
        tube(cap, tail, [0.03, 0.045, 0.05, 0.055], 8, blue, CLOTH, squash=0.3)
    kit.merge(cap, turn(0.12, -0.1, -0.24), head + (0.15, 0.555, -0.06))
    return {"duck": kit}


# ---------------------------------------------------------------- the piñata
class Limb:
    """A bent, oval, tapering tube: where paper gets glued on."""

    def __init__(self, path, wide, tall=None, up=(0, 1, 0), power=2.0):
        self.path = np.asarray(path, float)
        n = len(self.path)
        self.t = np.linspace(0, 1, n)
        self.wide = np.broadcast_to(np.asarray(wide, float), n)
        self.tall = self.wide if tall is None else np.broadcast_to(np.asarray(tall, float), n)
        self.up, self.power = np.asarray(up, float), power
        self.long = np.sum(np.linalg.norm(np.diff(self.path, axis=0), axis=1))

    def at(self, t, a, out=0.0):
        t, a = np.broadcast_arrays(np.asarray(t, float), np.asarray(a, float))
        t = np.clip(t, 0, 1)
        lerp = lambda q, u: np.stack([np.interp(u, self.t, q[:, k]) for k in range(3)], -1)
        mid = lerp(self.path, t)
        ahead = lerp(self.path, np.minimum(t + 0.03, 1)) - lerp(self.path, np.maximum(t - 0.03, 0))
        ahead /= np.linalg.norm(ahead, axis=-1, keepdims=True)
        side = np.cross(np.broadcast_to(self.up, ahead.shape), ahead)
        side /= np.linalg.norm(side, axis=-1, keepdims=True)
        up = np.cross(ahead, side)
        w, h = np.interp(t, self.t, self.wide), np.interp(t, self.t, self.tall)
        c, s = np.cos(a), np.sin(a)
        e = 2 / self.power
        c, s = np.sign(c) * np.abs(c) ** e, np.sign(s) * np.abs(s) ** e
        return mid + side * ((w + out) * c)[..., None] + up * ((h + out) * s)[..., None]


def skin(kit, limb, colour, lo=0.0, hi=1.0, a0=0.0, a1=TAU, rows=14, sides=28, card=False, torn=0.0, seed=1):
    """The cardboard under the paper; card=True gives it a brown inside and a torn edge."""
    dice = np.random.default_rng(seed)
    ts = np.linspace(lo, hi, rows + 1)
    left, right = dice.uniform(-torn, torn, rows + 1), dice.uniform(-torn, torn, rows + 1)
    layers = [(0.0, colour), (-0.022, BROWN)] if card else [(0.0, colour)]
    v, c, f = [], [], []
    m = sides + 1
    for out, dye in layers:
        for i, t in enumerate(ts):
            a = np.linspace(a0 + left[i], a1 + right[i], m)
            bite = dice.uniform(0, torn * 0.12, m) if i in (0, rows) and torn else 0.0
            v.append(limb.at(t + (bite if i == 0 else -bite if i == rows else 0.0), a, out))
            c.append(np.broadcast_to(dye * (0.86 + 0.14 * (i % 2)) if dye is BROWN else dye, (m, 3)))
    n = (rows + 1) * m
    for i in range(rows):
        for j in range(sides):
            a, b, d, e = i * m + j, i * m + j + 1, (i + 1) * m + j + 1, (i + 1) * m + j
            f += [(a, b, d), (a, d, e)]
            if card:
                f += [(n + a, n + d, n + b), (n + a, n + e, n + d)]
    v = np.vstack(v)
    if card:
        rim = [(i, 0) for i in range(rows, -1, -1)] + [(0, j) for j in range(1, m)] + [(i, m - 1) for i in range(1, rows + 1)] + [(rows, j) for j in range(m - 2, -1, -1)]
        for (i, j), (k, l) in zip(rim, rim[1:]):
            p, q = i * m + j, k * m + l
            f += [(p, n + p, n + q), (p, n + q, q)]
    f = np.array(f)
    outward = np.cross(v[f[:, 1]] - v[f[:, 0]], v[f[:, 2]] - v[f[:, 0]])[0::4 if card else 2]
    mid = limb.at(np.array([(lo + hi) / 2]), np.array([0.0]))[0] * 0
    middle = np.stack([np.interp((lo + hi) / 2, limb.t, limb.path[:, k]) for k in range(3)])
    if np.sum(outward * (v[f[0::4 if card else 2, 0]] - middle)) < 0:
        f = f[:, ::-1]
    kit.add(v, f, (1, 1, 1), CARD if card else PAPER)
    kit.c[-1][:] = np.vstack(c)


def fringe(kit, limb, dyes, lo=0.0, hi=1.0, gap=0.05, a0=0.0, a1=TAU, wide=0.034, long=1.75, flare=0.03, per=1, seed=1, back=True, under=None):
    """Rows of cut tissue paper, each hanging over the next from lo toward hi."""
    dice = np.random.default_rng(seed)
    count = max(1, int(round((hi - lo) * limb.long / gap)))
    v, c, f, dyed = [], [], [], []
    for i in range(count):
        t0 = lo + (hi - lo) * i / count
        reach = (hi - lo) / count * long
        dye = dyes[(i // per) % len(dyes)]
        turn_ = limb.at(np.full(33, min(1, t0 + reach * 0.6)), np.linspace(a0, a1, 33))
        around = np.sum(np.linalg.norm(np.diff(turn_, axis=0), axis=1))
        tabs = max(5, int(around / wide))
        step = (a1 - a0) / tabs
        for j in range(tabs):
            a = a0 + step * (j + 0.5 * (i % 2) * (a1 - a0 > 6))
            size = dice.uniform(0.78, 1.18)
            slant = dice.uniform(-0.22, 0.22)
            lift = flare * dice.uniform(0.55, 1.5)
            wob = dice.uniform(-0.12, 0.12) * step
            tint = dye * dice.uniform(0.9, 1.1)
            base = len(v) * 6
            ts = np.array([t0, t0, t0 + reach * 0.55, t0 + reach * 0.55, t0 + reach * (size + slant), t0 + reach * (size - slant)])
            ang = np.array([a, a + step, a + step * 0.03 + wob * 0.4, a + step * 0.97 + wob * 0.4, a + step * 0.1 + wob, a + step * 0.9 + wob])
            over = np.maximum(ts - 1, 0) * limb.long
            p = limb.at(ts, ang, np.array([0.004, 0.004, 0.012 + lift * 0.3, 0.012 + lift * 0.3, 0.01 + lift, 0.01 + lift]))
            if over.any():
                end = unit(limb.path[-1] - limb.path[-2])
                p = p + end * over[:, None]
            v.append(p)
            dyed.append(np.broadcast_to(dye, (6, 3)))
            c.append(np.stack([tint * 0.5, tint * 0.5, tint * 0.92, tint * 0.92, np.minimum(tint * 1.12 + 0.03, 1), np.minimum(tint * 1.12 + 0.03, 1)]))
            quad = [(0, 1, 3), (0, 3, 2), (2, 3, 5), (2, 5, 4)]
            f += [tuple(base + k for k in tri) for tri in quad]
    v, c, f = np.vstack(v), np.vstack(c), np.array(f)
    if under is not None:
        # The card takes the colour of the paper over it, so no gap flashes.
        ground, own, dyed = kit.v[under], kit.c[under], np.vstack(dyed)
        half = len(ground) // 2 if kit.uv[under][0, 0] == CARD[0] else len(ground)
        near = np.argmin(((ground[:half, None] - v[None]) ** 2).sum(2), axis=1)
        own[:half] = dyed[near] * 0.72
    # Outward is away from the limb's own middle line.
    n = np.cross(v[f[:, 1]] - v[f[:, 0]], v[f[:, 2]] - v[f[:, 0]])
    near = np.argmin(np.linalg.norm(v[f].mean(1)[:, None] - limb.path[None], axis=2), axis=1)
    if np.sum(n * (v[f].mean(1) - limb.path[near])) < 0:
        f = f[:, ::-1]
    kit.add(v, f, (1, 1, 1), PAPER)
    kit.c[-1][:] = c
    if back:
        kit.add(v - 0.0, f[:, ::-1], (1, 1, 1), PAPER)
        kit.c[-1][:] = c * 0.6


def dome(n, power=2.4, floor=0.03):
    """Radii that round off at both ends."""
    return np.maximum((1 - np.abs(np.linspace(-1, 1, n)) ** power) ** (1 / 2.0), floor)


BANDS = [HOT, TURQ, SUN, TANG, PLUM]


def torso():
    z = 0.43 - 0.98 * (1 - np.cos(np.linspace(0, math.pi, 25))) / 2
    r = np.maximum(np.sqrt(np.clip(1 - np.abs((z + 0.06) / 0.49) ** 2.7, 0, 1)), 0.004)
    return Limb([(0, 0.01 - 0.02 * math.sin((q + 0.5) * 3), q) for q in z], 0.26 * r, 0.235 * r)


def leg(x, z, splay):
    return Limb([(x * 0.7, 0.0, z), (x * 0.95, -0.14, z + splay * 0.2), (x * 1.08, -0.34, z + splay * 0.7), (x * 1.14, -0.57, z + splay)], [0.07, 0.115, 0.104, 0.118], up=(0, 0, 1))


def neck():
    return Limb([(0, 0.6, 0.4), (0, 0.42, 0.37), (0, 0.24, 0.3), (0, 0.06, 0.2)], [0.13, 0.15, 0.175, 0.2], [0.13, 0.15, 0.17, 0.19], up=(0, 0, 1))


HEAD_A, HEAD_B = np.array([0, 0.55, 0.3]), np.array([0, 0.33, 0.84])


def head_limb():
    n = 21
    t = (1 - np.cos(np.linspace(0, math.pi, n))) / 2
    r = np.interp(t, [0, 0.06, 0.15, 0.3, 0.5, 0.65, 0.8, 0.92, 1.0], [0.02, 0.1, 0.155, 0.19, 0.178, 0.15, 0.158, 0.13, 0.0015])
    return Limb([HEAD_A + (HEAD_B - HEAD_A) * q for q in t], r, r * 0.98)


def ear(s):
    return Limb([(s * 0.1, 0.6, 0.33), (s * 0.16, 0.74, 0.31), (s * 0.24, 0.84, 0.3), (s * 0.31, 0.92, 0.33)], [0.055, 0.09, 0.08, 0.012], [0.03, 0.035, 0.03, 0.01], up=(0, 0, 1))


def ear_on(kit, s):
    limb = ear(s)
    turned = Limb(limb.path[::-1], limb.wide[::-1], limb.tall[::-1], up=(0, 0, 1))
    skin(kit, turned, HOT * 0.6, rows=8, sides=14)
    fringe(kit, turned, [HOT, HOT, TURQ, TURQ, SUN], gap=0.042, wide=0.03, flare=0.016, seed=20 + s, under=-1)
    ball(kit, limb.path[-1], 0.017, HOT, PAPER, 10, 6)
    # A smooth inside, facing forward.
    pts = [limb.at(t, 0.0) * 0.5 + limb.at(t, math.pi) * 0.5 + (0, 0, 0.034) for t in (0.2, 0.45, 0.7, 0.88)]
    tube(kit, pts, [0.03, 0.056, 0.046, 0.008], 10, ink("ffb3cd"), PAPER, squash=0.5)


def face_on(kit, sides=(1, -1), shallow=False):
    """Muzzle, grin and eyes on the head."""
    fwd = unit(HEAD_B - HEAD_A)
    basis = facing(fwd)
    at = lambda x, y, z: HEAD_A + basis @ np.array([x, y, z])
    for s in sides:
        # Goofy: one eye bigger than the other, looking different ways.
        big = 1.0 if s > 0 else 0.86
        way = unit(basis @ np.array([s * 0.5, 0.62, 0.72]))
        eb = facing(way)
        c = at(s * 0.098, 0.15, 0.235)
        deep = 0.03 if shallow else 0.075  # half a head is hollow: keep the eye out of it
        ball(kit, c + eb[:, 2] * (0.075 - deep) * big, np.array([0.088, 0.1, deep]) * big, WHITE, GLOSS, 22, 14, eb)
        look = np.array([-s * 0.024, -0.016 if s > 0 else 0.022, 0.056]) * big
        ball(kit, c + eb @ look, np.array([0.042, 0.05, 0.03]) * big, BLACK, GLOSS, 16, 10, eb)
        ball(kit, c + eb @ (look + (0.014, 0.018, 0.024)), 0.012, WHITE, GLOSS, 8, 6)
        lid = [c + eb @ (np.array([0.094 * math.cos(a), 0.106 * math.sin(a), 0.02]) * big) for a in np.linspace(0.25, math.pi - 0.25, 9)]
        tube(kit, lid, 0.014, 8, PLUM, PAPER)
        for k in (0.6, 1.2, 1.85, 2.5):
            root = np.array([0.09 * math.cos(k), 0.104 * math.sin(k), 0.03]) * big
            tip = np.array([0.132 * math.cos(k), 0.155 * math.sin(k), 0.066]) * big
            tube(kit, *sdf.spline([c + eb @ root, c + eb @ ((root + tip) / 2 + (0, -0.006, 0.012)), c + eb @ tip], [0.012, 0.012, 0.004]), 7, BLACK, PAPER)
        ball(kit, at(s * 0.056, 0.098, 0.545), (0.02, 0.026, 0.014), ink("a8416a"), PAPER, 10, 6, basis)


def grin(kit, a0=0.0, a1=1.0):
    """A wide toothy grin round the front of the muzzle."""
    basis = facing(HEAD_B - HEAD_A)
    limb = head_limb()

    def on(u, y, out):
        a = (u - 0.5) * 2.5
        r = 0.158
        return HEAD_A + basis @ np.array([(r + out) * math.sin(a), y + 0.055 * (2 * u - 1) ** 2, 0.43 + (r * 0.92 + out) * math.cos(a)])
    us = np.linspace(a0, a1, 17)
    v, f, c = [], [], []
    for u in us:
        pinch = max(0.12, 1 - abs(2 * u - 1) ** 3)
        for y in (0.036, 0.0, -0.036):
            v.append(on(u, -0.055 + y * pinch, 0.007))
            c.append(ink("fffdf5"))
    for i in range(len(us) - 1):
        for j in (0, 1):
            a, b, d, e = i * 3 + j, i * 3 + j + 1, i * 3 + j + 4, i * 3 + j + 3
            f += [(a, b, d), (a, d, e)]
    kit.add(v, f, (1, 1, 1), GLOSS)
    dark = ink("4a1030")
    edge = [on(u, -0.055 + 0.038 * max(0.12, 1 - abs(2 * u - 1) ** 3), 0.007) for u in us]
    under = [on(u, -0.055 - 0.038 * max(0.12, 1 - abs(2 * u - 1) ** 3), 0.007) for u in us]
    tube(kit, edge, 0.009, 6, dark, PAPER)
    tube(kit, under, 0.009, 6, dark, PAPER)
    for u in (0.17, 0.335, 0.5, 0.665, 0.83):
        if a0 <= u <= a1:
            tube(kit, [on(u, -0.055 + y, 0.009) for y in (0.034, 0.0, -0.034)], 0.0042, 5, dark, PAPER)


def head_on(kit):
    limb = head_limb()
    cream = ink("ffe9c4")
    skin(kit, limb, TURQ * 0.6, 0.0, 0.64, rows=14)
    skin(kit, limb, cream, 0.6, 1.0, rows=12, sides=32)
    # From the nose backwards, so the paper lies like fur.
    back = Limb(limb.path[::-1], limb.wide[::-1], limb.tall[::-1])
    back.t = 1 - limb.t[::-1]
    fringe(kit, back, [SUN, SUN, HOT, HOT, TURQ, TURQ, TURQ, PLUM, PLUM], 0.36, 0.97, gap=0.04, flare=0.02, wide=0.032, seed=5, under=-2)


def tufts(kit, roots, ways, long, wide, dyes, seed=1):
    """Loose curling ribbons of paper."""
    dice = np.random.default_rng(seed)
    for i, (p, w) in enumerate(zip(roots, ways)):
        w = unit(np.asarray(w) + dice.normal(0, 0.16, 3))
        side = unit(np.cross(w, dice.normal(0, 1, 3)))
        size = long * dice.uniform(0.75, 1.2)
        curl = unit(np.cross(side, w)) * size * dice.uniform(-0.3, 0.3)
        dye = dyes[i % len(dyes)] * dice.uniform(0.9, 1.1)
        v, c = [], []
        for t in (0, 0.4, 0.75, 1.0):
            m = np.asarray(p) + w * size * t + curl * t * t + np.array([0, -0.25, 0]) * size * t * t
            half = side * wide * 0.5 * (1 if t < 0.9 else 0.55)
            v += [m - half, m + half]
            c += [dye * (0.6 + 0.5 * t)] * 2
        f = [(0, 1, 3), (0, 3, 2), (2, 3, 5), (2, 5, 4), (4, 5, 7), (4, 7, 6)]
        for flip in (1, -1):
            kit.add(v, np.array(f)[:, ::flip], (1, 1, 1), PAPER)
            kit.c[-1][:] = np.clip(c, 0, 1)


def leg_on(kit, limb, dyes, seed, lo=0.0):
    skin(kit, limb, dyes[0] * 0.6, lo, 1.0, rows=8, sides=20)
    fringe(kit, limb, dyes, lo, 1.0, gap=0.055, wide=0.034, flare=0.022, long=1.5, seed=seed, under=-1)
    foot = limb.path[-1]
    own = Kit()
    lathe_c(own, [(0.0005, -0.045, PLUM), (0.08, -0.043, PLUM), (0.105, -0.03, PLUM), (0.112, 0.0, PLUM), (0.105, 0.03, PLUM)], 20, PAPER)
    kit.merge(own, np.eye(3), foot)


LEG_DYES = [TURQ, TURQ, SUN, SUN, TANG, TANG, HOT, HOT]


def pinata():
    kit = Kit()
    body = torso()
    skin(kit, body, HOT * 0.6, rows=20, sides=32)
    fringe(kit, body, BANDS, 0.015, 0.985, gap=0.047, flare=0.026, per=3, seed=3, under=-1)
    for i, (x, z, sp) in enumerate(((0.145, 0.24, 0.05), (-0.145, 0.24, 0.02), (0.145, -0.36, -0.02), (-0.145, -0.36, -0.05))):
        leg_on(kit, leg(x, z, sp), LEG_DYES, 7 + i, 0.12)
    n = neck()
    skin(kit, n, SUN * 0.6, rows=8, sides=24)
    fringe(kit, n, [PLUM, PLUM, TANG, TANG, SUN, SUN, TURQ], 0.1, 0.95, gap=0.05, flare=0.024, seed=4, under=-1)
    head_on(kit)
    face_on(kit)
    grin(kit)
    for s in (1, -1):
        ear_on(kit, s)
    # Mane, forelock and tail.
    spine = [np.array([0, y, z]) for y, z in ((0.72, 0.4), (0.7, 0.33), (0.64, 0.26), (0.55, 0.22), (0.46, 0.2), (0.37, 0.15), (0.29, 0.08))]
    roots, ways = [], []
    dice = np.random.default_rng(9)
    for i in range(66):
        u = dice.uniform(0, len(spine) - 1.001)
        k = int(u)
        roots.append(spine[k] + (spine[k + 1] - spine[k]) * (u - k) + (dice.uniform(-0.03, 0.03), 0, 0))
        lean = u / (len(spine) - 1)
        ways.append((dice.uniform(-0.5, 0.5), 1.0 - 0.3 * lean, 0.35 - 1.1 * lean))
    tufts(kit, roots, ways, 0.13, 0.03, [PLUM, HOT, PLUM, TURQ], 2)
    tail = [(0, 0.12, -0.5), (0, 0.17, -0.6), (0, 0.12, -0.68), (0, 0.02, -0.7)]
    pts, r = sdf.spline(tail, [0.034, 0.03, 0.026, 0.024])
    fringe(kit, Limb(pts, r, up=(1, 0, 0)), [SUN, TANG], gap=0.03, flare=0.012, wide=0.026, seed=6)
    tube(kit, pts, r, 10, SUN * 0.7, PAPER)
    tufts(kit, [tail[-1]] * 26, [(dice.uniform(-0.5, 0.5), -1, dice.uniform(-0.45, 0.35)) for _ in range(26)], 0.17, 0.032, [HOT, PLUM, TURQ, SUN], 3)
    # The loop it hangs by.
    loop = [(0, 0.2, 0.04), (0, 0.3, 0.05), (0, 0.4, 0.035), (0, 0.455, -0.04), (0, 0.4, -0.115), (0, 0.3, -0.13), (0, 0.2, -0.12)]
    pts, _ = sdf.spline(loop, 0.02)
    tube(kit, pts, 0.02, 8, ink("f2dcae"), PAPER)
    wind = []
    for i in range(121):
        u = i / 120 * (len(pts) - 1)
        k = min(int(u), len(pts) - 2)
        p = pts[k] + (pts[k + 1] - pts[k]) * (u - k)
        ahead = unit(pts[k + 1] - pts[k])
        side = np.array([1.0, 0, 0])
        a = i * 0.9
        wind.append(p + (side * math.cos(a) + np.cross(ahead, side) * math.sin(a)) * 0.018)
    tube(kit, wind, 0.009, 5, ink("d9a860"), PAPER, caps=False)
    return {"pinata": shrunk(kit)}


def shrunk(kit, by=0.95):
    kit.v = [v * by for v in kit.v]
    return kit


def centred(kit, basis=np.eye(3)):
    v, _, _, _ = kit.arrays()
    v = v @ np.asarray(basis).T
    out = Kit()
    out.merge(kit, basis, -(v.min(0) + v.max(0)) / 2)
    return out


def bits():
    head = Kit()
    limb = head_limb()
    cream = ink("ffe9c4")
    a0, a1 = -math.pi / 2, math.pi / 2
    skin(head, limb, TURQ * 0.6, 0.02, 0.64, a0, a1, 12, 14, True, 0.14, 3)
    skin(head, limb, cream, 0.6, 0.985, a0, a1, 10, 14, True, 0.05, 4)
    back = Limb(limb.path[::-1], limb.wide[::-1], limb.tall[::-1])
    back.t = 1 - limb.t[::-1]
    # Reversed, a limb's own left is on the other side.
    probe = back.at(np.array([0.5]), np.array([0.0]))[0, 0]
    b0, b1 = (a0, a1) if probe > 0 else (math.pi / 2, 3 * math.pi / 2)
    fringe(head, back, [SUN, SUN, HOT, HOT, TURQ, TURQ, TURQ, PLUM, PLUM], 0.36, 0.95, gap=0.04, a0=b0, a1=b1, flare=0.024, wide=0.032, seed=5, under=-2)
    face_on(head, (1,), True)
    grin(head, 0.5, 1.0)
    ear_on(head, 1)
    out = [centred(head)]
    body = torso()
    for lo, hi, a, b, seed in ((0.04, 0.56, -0.5, 2.1, 11), (0.44, 0.97, 1.3, 4.1, 12)):
        shell = Kit()
        skin(shell, body, HOT * 0.6, lo, hi, a, b, 9, 16, True, 0.16, seed)
        fringe(shell, body, BANDS, lo + 0.02, hi - 0.04, gap=0.047, a0=a + 0.08, a1=b - 0.08, flare=0.032, per=3, seed=seed, under=-1)
        out.append(centred(shell))
    limb = leg(0.0, 0.0, 0.0)
    one = Kit()
    leg_on(one, limb, LEG_DYES, 8, 0.14)
    skin(one, limb, TURQ * 0.6, 0.1, 0.4, 0, TAU, 4, 22, True, 0.5, 5)
    out.append(centred(one))
    lone = Kit()
    ear_on(lone, 1)
    out.append(centred(lone))
    return {"pinata_bit_%d" % (i + 1): shrunk(k) for i, k in enumerate(out)}


# ---------------------------------------------------------------- balloons
def balloons():
    kit = Kit()
    dyes = [ink("ff2f4f"), ink("1fa2ff"), ink("ffc814"), ink("35cf5a"), ink("b04dff")]
    spots = [((0.0, 2.62, -0.02), 1.0), ((0.5, 2.26, 0.08), 0.95), ((-0.5, 2.3, 0.02), 0.97), ((0.2, 2.03, 0.42), 0.9), ((-0.17, 2.08, -0.44), 0.92)]
    for dye, (c, size) in zip(dyes, spots):
        c = np.array(c)
        lean = unit(c - (0, 0.55, 0))
        side = unit(np.cross(lean, (0, 0, 1)))
        basis = np.stack([side, lean, np.cross(side, lean)], 1)
        own = Kit()
        rows = [(0.0005, -0.425, dye * 0.7), (0.045, -0.43, dye * 0.75), (0.02, -0.39, dye * 0.7)]
        for a in np.linspace(0.16, math.pi, 17):
            y = -math.cos(a)
            r = math.sin(a) * (1 - 0.13 * max(0.0, -y) ** 1.5)
            low = max(0.0, -y)
            rows.append((max(0.0005, 0.315 * r), 0.345 * y - 0.045 * low ** 4, dye * (1 - 0.18 * low) + 0.04 * max(0.0, y)))
        lathe_c(own, rows, 28, (0.1, 0.0))
        # A window's shine, painted on.
        for x, y, w, h in ((-0.42, 0.5, 0.05, 0.085), (-0.5, 0.18, 0.022, 0.032)):
            d = unit((x, y, 0.78))
            ball(own, d * (0.311, 0.341, 0.311), (w, h, 0.012), WHITE, (0.1, 0), 12, 6, facing(d / np.array([0.315, 0.345, 0.315])))
        spin = turn(-math.atan2(basis[0, 2], basis[2, 2]))
        kit.merge(own, basis * size @ spin, c)
        knot = c - lean * 0.42 * size
        pull = np.array([knot[0], 0, knot[2]])
        path = [knot, knot * 0.8 + pull * 0.05 + (0.02, 0, 0), knot * 0.52 - pull * 0.09, knot * 0.24 - pull * 0.04, (0, 0, 0)]
        pts, _ = sdf.spline(path, 0.01)
        tube(kit, pts, 0.0105, 6, ink("fff3dc"), CLOTH)
    ball(kit, (0, 0.05, 0), (0.035, 0.03, 0.035), HOT, CLOTH, 12, 8)
    for s in (1, -1):
        tube(kit, *sdf.spline([(0, 0.05, 0), (s * 0.08, 0.1, 0), (s * 0.13, 0.06, 0), (s * 0.08, 0.02, 0), (0, 0.05, 0)], [0.015, 0.025, 0.028, 0.025, 0.015]), 8, HOT, CLOTH, squash=0.5)
    return {"balloons": kit}


# ---------------------------------------------------------------- sweets
def swirled(kit, r, thick, dyes, turns, stuff, sides=40, rows=20, power=2.0, at=(0, 0, 0)):
    """A fat disc facing +z whose stripes wind out from the middle, on its own grid so they stay crisp."""
    v, c = [], []
    for i in range(rows + 1):
        y = 2 * i / rows - 1
        rr = max(0.0005, 1 - abs(y) ** 1.6)
        z = np.sign(y) * max(0.0, 1 - rr ** power) ** (1 / power)
        for j in range(sides):
            b = TAU * j / sides + turns * TAU * rr * (1 if y > 0 else -1)
            v.append((r * rr * math.cos(b), r * rr * math.sin(b), thick * z))
            c.append(dyes[int(j / sides * len(dyes)) % len(dyes)])
    f = []
    for i in range(rows):
        for j in range(sides):
            k = (j + 1) % sides
            a, b, d, e = i * sides + j, i * sides + k, (i + 1) * sides + k, (i + 1) * sides + j
            f += [(a, d, b), (a, e, d)]
    v, f = np.array(v), np.array(f)
    n = np.cross(v[f[:, 1]] - v[f[:, 0]], v[f[:, 2]] - v[f[:, 0]])
    if np.sum(n * v[f].mean(1)) < 0:
        f = f[:, ::-1]
    kit.add(v + np.asarray(at), f, (1, 1, 1), stuff)
    kit.c[-1][:] = c


def twist(kit, s, start, end, narrow, wide, dyes, stuff, folds=9, flat=0.75):
    """The pleated end of a wrapper, along x."""
    n = folds * 2
    rows = [(0.0, narrow * 1.5, 0.0), (0.18, narrow, 0.1), (0.55, wide * 0.72, 0.3), (1.0, wide, 0.42)]
    v, c = [], []
    for layer in (0, 1):
        for t, r, deep in rows:
            for j in range(n):
                a = TAU * j / n
                fold = 1 - deep * (j % 2)
                x = start + (end - start) * (t * (1.0 if j % 2 == 0 or t < 1 else 0.86)) - 0.006 * layer
                v.append((s * x, r * fold * math.cos(a) - 0.004 * layer, r * fold * math.sin(a) * flat))
                c.append(dyes[(j // 2) % len(dyes)] * (0.72 if j % 2 else 1.05) * (0.75 if layer else 1))
    m = len(rows)
    f = []
    for layer in (0, 1):
        for i in range(m - 1):
            for j in range(n):
                k = (j + 1) % n
                a, b, d, e = ((layer * m + i) * n + j, (layer * m + i) * n + k, (layer * m + i + 1) * n + k, (layer * m + i + 1) * n + j)
                tri = [(a, b, d), (a, d, e)]
                f += [t if (layer == 0) == (s > 0) else t[::-1] for t in tri]
    kit.add(v, f, (1, 1, 1), stuff)
    kit.c[-1][:] = np.clip(c, 0, 1)


def sweets():
    red, white = ink("f01f35"), ink("fff8f0")
    one = Kit()
    swirled(one, 0.098, 0.07, [red, white] * 5, 0.24, GLOSS, 40, 22)
    for s in (1, -1):
        twist(one, s, 0.085, 0.172, 0.026, 0.088, [red, white], GLOSS)
    two = Kit()
    gold, toffee = ink("ffa90f"), ink("8a4214")
    block(two, (0, 0, 0), (0.185, 0.135, 0.125), bevel=0.034, chips=0, rough=0.004, step=0.036, seed=4)
    v = two.v[-1]
    wave = np.sin(v[:, 0] * 130 + v[:, 1] * 60) * np.sin(v[:, 1] * 90 - v[:, 2] * 110)
    two.v[-1] = v * (1 + 0.022 * wave[:, None])
    two.c[-1][:] = mix(gold * 0.82, np.minimum(gold * 1.15, 1), smooth(-0.6, 0.6, wave))
    two.uv[-1][:] = FOILED
    lathe_c(two, [(0.1, -0.03, toffee), (0.1035, -0.026, toffee), (0.1035, 0.026, toffee), (0.1, 0.03, toffee)], 40, (0.35, 0), basis=np.array([[0, 1, 0], [1, 0, 0], [0, 0, -1]], float),
            shape=lambda v, a, row: np.stack([np.sign(np.cos(a)) * np.abs(np.cos(a)) ** 0.36 * 0.0705 * (1 + 0.012 * (row % 3 > 0)), v[:, 1], np.sign(np.sin(a)) * np.abs(np.sin(a)) ** 0.36 * 0.0655 * (1 + 0.012 * (row % 3 > 0))], -1))
    star(two, (0, 0, 0.0655), 0.036, ink("fff0b8"), np.eye(3), 0.01, FOILED)
    for s in (1, -1):
        twist(two, s, 0.082, 0.172, 0.03, 0.086, [gold], FOILED, 8)
    three = Kit()
    b = Big(1.0)
    b.ball((0, -0.045, 0), (0.078, 0.085, 0.062))
    b.ball((0, 0.07, 0.008), (0.07, 0.063, 0.058), 0.03)
    b.ball((0, 0.056, 0.058), (0.032, 0.026, 0.026), 0.014)
    b.ball((0, -0.05, 0.04), (0.05, 0.055, 0.035), 0.02)
    for s in (1, -1):
        b.ball((s * 0.05, 0.122, 0.0), (0.028, 0.028, 0.022), 0.02)
        b.ball((s * 0.064, 0.0, 0.042), (0.028, 0.027, 0.036), 0.022)
        b.ball((s * 0.058, -0.115, 0.05), (0.036, 0.04, 0.046), 0.022)
    lime, dark = ink("a6ff3c"), ink("0c9a1e")

    def gummy(v):
        # Light gathers at the bottom and the rims, as it does in a clear sweet.
        n = sdf.gradient(b.s, v)
        t = 0.42 - 0.5 * n[:, 1] - 0.35 * n[:, 2] + 0.35 * np.abs(n[:, 0])
        return mix(dark, lime, np.clip(t, 0, 1))
    b.mesh(three, 0.0131, gummy, (0.1, 0))
    for s in (1, -1):
        ball(three, (s * 0.026, 0.086, 0.058), (0.0085, 0.01, 0.007), ink("0b5a14"), GLOSS, 8, 6)
    ball(three, (0, 0.064, 0.083), (0.011, 0.008, 0.007), ink("0b5a14"), GLOSS, 8, 6)
    four = Kit()
    swirled(four, 0.108, 0.036, [ink("ff3d9a"), ink("fff4fa"), ink("ffb21f"), ink("fff4fa"), ink("28b8ff"), ink("fff4fa")], 0.85, GLOSS, 42, 26, 2.6, (0, 0.055, 0))
    for s in (1, -1):
        ball(four, (0, 0.055, s * 0.033), (0.017, 0.017, 0.007), ink("ff3d9a"), GLOSS, 14, 6)
    tube(four, [(0, -0.04, 0), (0, -0.1, 0), (0, -0.163, 0)], 0.0125, 10, WHITE, PAINT)
    for s in (1, -1):
        tube(four, *sdf.spline([(0, -0.064, 0.016), (s * 0.035, -0.042, 0.02), (s * 0.052, -0.064, 0.02), (s * 0.035, -0.086, 0.02), (0, -0.064, 0.016)], [0.006, 0.012, 0.014, 0.012, 0.006]), 6, ink("ff3d9a"), CLOTH)
    five = Kit()
    n, m = 60, 6
    v, c, f = [], [], []
    pink, deep = ink("ff5a4a"), ink("e01f4a")
    for side in (1, -1):
        for i in range(m + 1):
            t = i / m
            for j in range(n):
                a = TAU * j / n
                k = 0.5 + 0.5 * math.cos(5 * a)
                r = (0.1 + 0.062 * k ** 1.3) * math.sin(t * math.pi / 2)
                z = 0.052 * math.cos(t * math.pi / 2) ** 0.8 * (1 - 0.25 * (1 - k) * math.sin(t * math.pi / 2))
                v.append((r * math.sin(a), r * math.cos(a), side * z))
                c.append(mix(deep, pink, np.array(t ** 1.5)))
    for s in (0, 1):
        o = s * (m + 1) * n
        for i in range(m):
            for j in range(n):
                k = (j + 1) % n
                a, b2, d, e = o + i * n + j, o + i * n + k, o + (i + 1) * n + k, o + (i + 1) * n + j
                f += [(a, b2, d), (a, d, e)] if s == 0 else [(a, d, b2), (a, e, d)]
    v, c, f = np.array(v), np.array(c), np.array(f)
    five.add(v, f, (1, 1, 1), (0.3, 0))
    five.c[-1][:] = c
    dice = np.random.default_rng(5)
    nrm = vertex_normals(v, f)
    for tri in dice.choice(len(f), 190):
        w = dice.dirichlet((1, 1, 1))
        p, up = w @ v[f[tri]], unit(w @ nrm[f[tri]] + 1e-9)
        s = dice.uniform(0.006, 0.0095)
        basis = facing(up) @ turn(0, 0, dice.uniform(0, 6))
        q = [p + basis @ (np.array(o) * s) for o in ((1, 0, -0.2), (-0.5, 0.87, -0.2), (-0.5, -0.87, -0.2), (0.1, 0.1, 0.9))]
        five.add(q, [(0, 1, 3), (1, 2, 3), (2, 0, 3)], ink("fff2f0"), (0.2, 0))
    return {"candy_%d" % (i + 1): k for i, k in enumerate((one, two, three, four, five))}


# name: (how far shade reaches, how dark it gets, sharp angle)
SHADE = {"candy_3": (0.05, 0.12, 180), "candy_5": (0.05, 0.0, 70), "duck": (0.9, 0.5, 48), "pinata": (0.25, 0.55, 60), "balloons": (0.35, 0.3, 60), "candy": (0.06, 0.3, 40)}


def build():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    objects, total = [], 0
    for group in (duck(), pinata(), bits(), balloons(), sweets()):
        for name, kit in group.items():
            reach, dark, sharp = next(v for k, v in SHADE.items() if name.startswith(k))
            v, f, _, _ = kit.arrays()
            open_ = ambient(v, vertex_normals(v, f), tree_of([kit]), 10 if FAST else 22, reach)
            at = 0
            for part in kit.c:
                n = len(part)
                part *= (1 - dark + dark * smooth(0.0, 0.85, open_[at:at + n]))[:, None]
                at += n
            obj = to_object(name, kit, sharp, name not in ("duck", "candy_3", "candy_5"))
            objects.append(obj)
            total += len(f)
            lo, hi = v.min(0), v.max(0)
            print("  %-13s %6d triangles  size %.2f %.2f %.2f  x %.2f..%.2f  y %.2f..%.2f  z %.2f..%.2f" % (name, len(f), *(hi - lo), lo[0], hi[0], lo[1], hi[1], lo[2], hi[2]), flush=True)
    print("triangles", total)
    os.makedirs(OUT + "/meshes", exist_ok=True)
    export(OUT + "/surprises_new.glb", objects)
    os.replace(OUT + "/surprises_new.glb", OUT + "/meshes/surprises.glb")


build()
