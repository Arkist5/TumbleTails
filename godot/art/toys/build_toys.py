"""Models the toys that drop in during a round.
Run: blender -b --factory-startup -P godot/art/toys/build_toys.py -- godot/toys [fast]
Writes meshes/toys.glb. Every toy is in its own hand: origin where the paw holds it, +Y along the handle,
+Z the way it points. Vertex colour is the paint with shade baked in; uv is (roughness, fluff).
See toys/toy.gdshader."""
import math
import os
import sys

import bpy
import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, "../arena"))
sys.path.insert(0, os.path.join(HERE, "../animals"))
from kit import *  # noqa: F403
import sdf

OUT = sys.argv[sys.argv.index("--") + 1]
FAST = "fast" in sys.argv

RUBBER, PAINT, FELT, CLOTH, FOIL = (0.3, 0.0), (0.42, 0.0), (0.92, 0.8), (0.85, 0.5), (0.26, 0.0)


def ink(text):
    """Linear colour from a web hex."""
    c = np.array([int(text[i:i + 2], 16) / 255 for i in (0, 2, 4)])
    return np.where(c <= 0.04045, c / 12.92, ((c + 0.055) / 1.055) ** 2.4)


RED, CORAL, YELLOW, CREAM, WHITE = ink("e8323c"), ink("ff6a5a"), ink("ffc928"), ink("fff1d6"), ink("fffaf0")
TEAL, NAVY, WOOD, ORANGE, PINK = ink("17b3ab"), ink("22356b"), ink("c98a4e"), ink("ff8a24"), ink("ff7fa8")
SKY, STEEL, BLACK, PURPLE, MINT = ink("4cb7f0"), ink("c9d3dc"), ink("15131c"), ink("8d5be8"), ink("7fdfae")


def paint(kit, first, colours):
    """Colour each vertex added since `first` parts ago."""
    at = 0
    colours = np.asarray(colours, float)
    for i in range(first, len(kit.c)):
        n = len(kit.c[i])
        kit.c[i][:] = colours[at:at + n]
        at += n


def lathe_c(kit, rows, sides=36, stuff=RUBBER, shape=None, basis=None, at=(0, 0, 0)):
    """rows: (radius, height, colour) from the bottom up."""
    own = Kit()
    lathe(own, [(r, y) for r, y, _ in rows], sides, (1, 1, 1), stuff, shape)
    own.c[0][:] = np.repeat(np.array([c for _, _, c in rows]), sides, 0)
    kit.merge(own, np.eye(3) if basis is None else basis, at)


def rounded(r, low, high, soft, colour, steps=5):
    """Rows of a cylinder with soft edges."""
    out = [(0.0005, low, colour)]
    for i in range(steps + 1):
        a = math.pi / 2 * i / steps
        out.append((r - soft + soft * math.sin(a), low + soft - soft * math.cos(a), colour))
    for i in range(steps + 1):
        a = math.pi / 2 * i / steps
        out.append((r - soft + soft * math.cos(a), high - soft + soft * math.sin(a), colour))
    return out + [(0.0005, high, colour)]


def ball(kit, at, size, colour, stuff=RUBBER, sides=20, rows=10, basis=None):
    size = np.broadcast_to(np.asarray(size, float), 3)
    own = Kit()
    lathe(own, [(max(0.0005, math.sin(math.pi * i / rows)), -math.cos(math.pi * i / rows)) for i in range(rows + 1)], sides, colour, stuff)
    own.v[0] = own.v[0] * size
    kit.merge(own, np.eye(3) if basis is None else basis, at)


def star(kit, at, r, colour, basis, thick=0.012, stuff=PAINT, points=5):
    """A puffy star lying in x,y of its basis, facing +z."""
    n = points * 2
    ring = [(math.sin(TAU * i / n) * (r if i % 2 == 0 else r * 0.52), math.cos(TAU * i / n) * (r if i % 2 == 0 else r * 0.52)) for i in range(n)]
    v = [(x, y, 0) for x, y in ring] + [(x * 0.86, y * 0.86, thick) for x, y in ring] + [(0, 0, thick * 1.5)]
    f = []
    for i in range(n):
        j = (i + 1) % n
        f += [(i, i + n, j + n), (i, j + n, j), (i + n, 2 * n, j + n)]
    own = Kit()
    own.add(v, f, colour, stuff)
    kit.merge(own, basis, at)


def stitch_loop(kit, path, colour, r=0.0075, fill=0.55, count=None, close=True):
    """Fat hand stitches along a line."""
    path = np.asarray(path, float)
    if close:
        path = np.vstack([path, path[:1]])
    gaps = np.r_[0, np.cumsum(np.linalg.norm(np.diff(path, axis=0), axis=1))]
    count = count or max(3, int(gaps[-1] / 0.07))
    where = lambda s: np.array([np.interp(s, gaps, path[:, k]) for k in range(3)])
    for i in range(count):
        a, b = gaps[-1] * (i + 0.5 - fill / 2) / count, gaps[-1] * (i + 0.5 + fill / 2) / count
        p = [where(a + (b - a) * t) for t in (0, 0.2, 0.5, 0.8, 1)]
        tube(kit, p, [r * 0.55, r, r * 1.1, r, r * 0.55], 6, colour, CLOTH)


def clay(kit, sculpt, h, colour_at, stuff):
    """Meshes an sdf sculpt. colour_at(points) -> colours."""
    v, q = sculpt.mesh(h * (1.6 if FAST else 1.0))
    f = np.vstack([q[:, [0, 1, 2]], q[:, [0, 2, 3]]])
    # Outward, whichever way the voxels were walked.
    n = np.cross(v[f[:, 1]] - v[f[:, 0]], v[f[:, 2]] - v[f[:, 0]])
    if np.sum(n * (v[f].mean(1) - v.mean(0))) < 0:
        f = f[:, ::-1]
    kit.add(v, f, (1, 1, 1), stuff)
    kit.c[-1][:] = colour_at(v)


ALONG_Z = np.array([[1, 0, 0], [0, 0, -1], [0, 1, 0]], float)  # a lathe's +y becomes +z


# ---------------------------------------------------------------- squeaky mallet
def mallet():
    grip, head = Kit(), Kit()
    rows = [(0.0005, -0.33, RED), (0.05, -0.325, RED), (0.07, -0.29, RED), (0.05, -0.25, RED), (0.046, -0.245, YELLOW)]
    for i in range(24):
        y = -0.24 + i * 0.045
        rows.append((0.048 + 0.004 * math.sin(i * 1.7), y, YELLOW if y > 0.14 or i % 4 < 2 else WHITE))
    rows += [(0.05, 0.86, YELLOW), (0.0005, 0.865, YELLOW)]
    lathe_c(grip, rows, 20, PAINT)
    # A barrel with concertina ends, like the ones that squeak.
    side = [(0.0005, 0.47, YELLOW), (0.25, 0.47, YELLOW), (0.285, 0.455, YELLOW), (0.3, 0.42, YELLOW), (0.285, 0.385, YELLOW), (0.24, 0.37, WHITE)]
    for i in range(3):
        z = 0.36 - i * 0.055
        side += [(0.275, z - 0.014, WHITE), (0.285, z - 0.022, WHITE), (0.275, z - 0.03, WHITE), (0.215, z - 0.055, CREAM)]
    side += [(0.262, 0.185, RED), (0.285, 0.16, RED), (0.295, 0.1, RED), (0.296, 0.052, RED), (0.302, 0.045, YELLOW), (0.306, 0.0, YELLOW)]
    rows = [(r, -z, c) for r, z, c in side] + [(r, z, c) for r, z, c in side[-2::-1]]
    lathe_c(head, rows, 44, RUBBER, basis=ALONG_Z)
    for way in (1, -1):
        basis = np.diag([way, 1, way]).astype(float)
        star(head, (0, 0, 0.47 * way), 0.17, RED, basis, 0.02)
    ball(head, (0, 0.3, 0), (0.05, 0.03, 0.05), WHITE)
    return {"mallet_grip": grip, "mallet_head": head}


# ---------------------------------------------------------------- boxing glove in a box
def crate_box(kit, size, colour, trim, soft=0.035):
    """A painted box, open at the front, with fat rounded trim on every edge."""
    x, y, z = np.asarray(size, float) / 2
    t = 0.03
    for at, s in (((0, 0, -z), (2 * x, 2 * y, t)), ((x, 0, 0), (t, 2 * y, 2 * z)), ((-x, 0, 0), (t, 2 * y, 2 * z)), ((0, y, 0), (2 * x, t, 2 * z)), ((0, -y, 0), (2 * x, t, 2 * z))):
        block(kit, at, s, bevel=0.012, chips=0, rough=0.0, step=0.12)
        kit.c[-1][:] = colour
        kit.uv[-1][:] = PAINT
    r = 0.03
    corners = [(a * x, b * y) for a, b in ((1, 1), (-1, 1), (-1, -1), (1, -1))]
    for i in range(4):
        a, b = corners[i], corners[(i + 1) % 4]
        for depth in (z, -z):
            tube(kit, [(*a, depth), (*b, depth)], r, 10, trim, PAINT)
        tube(kit, [(*a, -z), (*a, z)], r, 10, trim, PAINT)
        ball(kit, (*a, z), r * 1.35, YELLOW, PAINT, 12, 8)
        ball(kit, (*a, -z), r * 1.35, YELLOW, PAINT, 12, 8)


def glove():
    box, fist, coil = Kit(), Kit(), Kit()
    own = Kit()
    crate_box(own, (0.44, 0.44, 0.42), TEAL, RED)
    for basis, at in ((turn(math.pi / 2), (0.236, 0, 0)), (turn(-math.pi / 2), (-0.236, 0, 0)), (turn(0, -math.pi / 2), (0, 0.236, 0))):
        star(own, at, 0.13, YELLOW, basis, 0.014)
    # The crank that winds it.
    tube(own, [(0.22, -0.08, -0.05), (0.31, -0.08, -0.05), (0.32, -0.08, -0.05), (0.32, 0.03, -0.05), (0.32, 0.04, -0.05), (0.4, 0.04, -0.05)], 0.016, 8, STEEL, FOIL)
    ball(own, (0.42, 0.04, -0.05), 0.042, RED, PAINT, 14, 8)
    box.merge(own, np.eye(3), (0, 0.27, 0.12))
    lathe_c(box, [(0.0005, -0.14, RED), (0.05, -0.135, RED), (0.055, -0.1, RED), (0.045, 0.0, YELLOW), (0.05, 0.06, YELLOW)], 16, PAINT)
    turns, r = 7, 0.105
    path = [(r * math.cos(TAU * turns * t), r * math.sin(TAU * turns * t), t) for t in np.linspace(0, 1, turns * 14)]
    tube(coil, path, 0.02, 7, STEEL, FOIL)
    # z is the way it punches; the middle of the glove is its origin.
    s = sdf.Sculpt()
    s.add(sdf.ball((0, 0.01, 0.05), (0.235, 0.215, 0.225)), "fist")
    s.add(sdf.ball((0, -0.055, 0.1), (0.21, 0.15, 0.19)), "fist", 0.05)
    s.add(sdf.ball((0, 0, -0.13), (0.155, 0.15, 0.14)), "fist", 0.08)
    s.add(sdf.tube([(0.17, 0.09, -0.08), (0.245, 0.07, 0.04), (0.2, 0.02, 0.16)], [0.075, 0.09, 0.075]), "thumb", 0.015)
    s.cut(sdf.tube([(-0.2, -0.045, 0.29), (0, -0.05, 0.31), (0.2, -0.045, 0.29)], [0.016, 0.02, 0.016]), 0.02)
    clay(fist, s, 0.014, lambda v: np.broadcast_to(RED, v.shape), RUBBER)
    cuff = [(0.12, -0.3, WHITE), (0.165, -0.3, WHITE), (0.185, -0.28, WHITE), (0.18, -0.24, WHITE), (0.178, -0.19, WHITE), (0.186, -0.17, WHITE), (0.168, -0.15, WHITE), (0.12, -0.15, WHITE)]
    lathe_c(fist, [(0.0005, -0.3, WHITE)] + cuff + [(0.0005, -0.15, WHITE)], 28, RUBBER, basis=ALONG_Z)
    for i in range(3):
        x = -0.05 + 0.05 * i
        tube(fist, [(x - 0.022, 0.184, -0.255), (x, 0.192, -0.235), (x + 0.022, 0.184, -0.2)], 0.008, 6, NAVY, CLOTH)
    star(fist, (0, 0.215, 0.05), 0.09, YELLOW, turn(0, -math.pi / 2), 0.02)
    return {"glove_box": box, "glove_coil": coil, "glove_fist": fist}


# ---------------------------------------------------------------- bubble wand
def wand():
    kit = Kit()
    rows = []
    for i in range(33):
        y = -0.3 + i * 0.025
        rows.append((0.04 + 0.006 * math.sin(i * 1.57), y, PURPLE if (i // 3) % 2 else WHITE))
    lathe_c(kit, [(0.0005, -0.31, PURPLE)] + rows + [(0.0005, 0.505, PURPLE)], 16, RUBBER)
    ball(kit, (0, -0.33, 0), 0.062, YELLOW)
    ball(kit, (0, 0.5, 0), (0.06, 0.045, 0.06), YELLOW)
    # A ring the shape of a flower.
    ring = []
    for i in range(72):
        a = TAU * i / 72
        r = 0.27 + 0.035 * math.cos(a * 5)
        ring.append((math.sin(a) * r, 0.83 - math.cos(a) * r, 0))
    ring.append(ring[0])
    tube(kit, ring, 0.034, 12, PINK, RUBBER, caps=False)
    for i in range(5):
        a = TAU * i / 5
        ball(kit, (math.sin(a) * 0.318, 0.83 - math.cos(a) * 0.318, 0), 0.048, YELLOW, RUBBER, 14, 8)
    return {"wand": kit}


# ---------------------------------------------------------------- umbrella
def umbrella():
    pole, top = Kit(), Kit()
    hook = [(0, 0.98, 0), (0, 0.6, 0), (0, 0.2, 0), (0, -0.16, 0), (0, -0.2, 0)]
    tube(pole, hook, 0.022, 10, CREAM, PAINT)
    bend = [(0, -0.12, 0), (0, -0.2, 0)] + [(0, -0.24 - 0.085 * math.sin(a), 0.085 - 0.085 * math.cos(a)) for a in np.linspace(0.2, 3.3, 10)]
    tube(pole, bend, [0.034] * 11 + [0.04], 12, WOOD, PAINT)
    # The dome is scalloped cloth, two skins so it has an inside. Its origin is the crown.
    sides, rows, gores = 64, 9, 8
    wide = 0.86
    v, c = [], []
    for skin in (0, 1):
        for i in range(rows + 1):
            t = i / rows
            for j in range(sides):
                a = TAU * j / sides
                within = (j % (sides // gores)) / (sides / gores)
                sag = math.sin(within * math.pi)
                r = wide * math.sin(t * 1.25) / math.sin(1.25) * (1 - 0.055 * sag * t)
                y = -0.36 * (1 - math.cos(t * 1.25)) / (1 - math.cos(1.25)) + 0.055 * sag * t * t - (0.008 if skin else 0)
                v.append((r * math.cos(a), y, r * math.sin(a)))
                stripe = CORAL if (j // (sides // gores)) % 2 else TEAL
                c.append(YELLOW if t > 0.93 else stripe * (0.75 if skin else 1.0))
    f = []
    for skin in (0, 1):
        base = skin * (rows + 1) * sides
        for i in range(rows):
            for j in range(sides):
                k = (j + 1) % sides
                a, b, d, e = base + i * sides + j, base + i * sides + k, base + (i + 1) * sides + k, base + (i + 1) * sides + j
                f += [(a, b, d), (a, d, e)] if skin == 0 else [(a, d, b), (a, e, d)]
    top.add(v, f, (1, 1, 1), CLOTH)
    top.c[-1][:] = c
    for g in range(gores):
        a = TAU * g / gores
        rib = []
        for i in range(rows + 1):
            t = i / rows
            r = wide * math.sin(t * 1.25) / math.sin(1.25)
            rib.append((r * math.cos(a), -0.36 * (1 - math.cos(t * 1.25)) / (1 - math.cos(1.25)) + 0.004, r * math.sin(a)))
        tube(top, rib, 0.011, 6, YELLOW, CLOTH)
        ball(top, rib[-1], 0.03, RED, PAINT, 12, 8)
    lathe_c(top, [(0.05, -0.02, YELLOW), (0.045, 0.02, YELLOW), (0.02, 0.05, YELLOW), (0.016, 0.12, YELLOW), (0.0005, 0.14, YELLOW)], 14, PAINT)
    return {"umbrella_pole": pole, "umbrella_top": top}


# ---------------------------------------------------------------- rubber chicken
def chicken():
    kit = Kit()
    s = sdf.Sculpt()
    s.add(sdf.ball((0, 0.47, 0), (0.15, 0.23, 0.14)), "body")
    s.add(sdf.ball((0, 0.4, 0.035), (0.125, 0.14, 0.13)), "body", 0.06)
    s.add(sdf.tube([(0, 0.62, 0), (0, 0.8, 0.02), (0, 0.95, 0.03)], [0.09, 0.062, 0.07]), "body", 0.08)
    s.add(sdf.ball((0, 1.02, 0.045), (0.105, 0.115, 0.115)), "body", 0.05)
    s.add(sdf.ball((0, 0.33, -0.13), (0.07, 0.05, 0.1), sdf.turn(35)), "body", 0.07)
    s.both(lambda side: sdf.tube([(side * 0.12, 0.6, 0.02), (side * 0.215, 0.5, 0.0), (side * 0.2, 0.36, -0.02)], [0.05, 0.05, 0.022], (1, 1, 0.55)), "wing", 0.03)
    clay(kit, s, 0.0125, lambda v: YELLOW * np.clip(0.88 + 0.18 * noise(v, 9.0), 0.7, 1.05)[:, None], RUBBER)
    for side in (1, -1):
        tube(kit, [(side * 0.07, 0.3, 0.01), (side * 0.06, 0.15, 0.0), (side * 0.035, 0.0, 0.0), (side * 0.05, -0.12, 0.01)], [0.036, 0.026, 0.024, 0.026], 10, ORANGE, RUBBER)
        for toe in (-0.5, 0.0, 0.5):
            tube(kit, [(side * 0.05, -0.1, 0.01), (side * 0.05 + math.sin(toe) * 0.07, -0.18, 0.05), (side * 0.05 + math.sin(toe) * 0.12, -0.22, 0.09)], [0.024, 0.02, 0.013], 8, ORANGE, RUBBER)
        # Eyes that have seen things.
        ball(kit, (side * 0.062, 1.06, 0.105), (0.05, 0.056, 0.045), WHITE, RUBBER, 16, 10)
        ball(kit, (side * 0.062 - side * 0.008, 1.055, 0.142), 0.017, BLACK, RUBBER, 10, 6)
    beak = Kit()
    lathe_c(beak, [(0.05, 0.0, ORANGE), (0.047, 0.03, ORANGE), (0.032, 0.09, ORANGE), (0.012, 0.13, ORANGE), (0.0005, 0.137, ORANGE)], 12, RUBBER)
    for tip, y, size in ((-0.42, 1.0, 1.0), (0.5, 0.965, 0.8)):
        flat = beak.v[0] * np.array([1.1, 1.0, 0.55]) * size
        own = Kit()
        own.add(flat, beak.f[0], ORANGE, RUBBER)
        kit.merge(own, turn(0, math.pi / 2 + tip), (0, y, 0.13))
    ball(kit, (0, 0.985, 0.13), (0.036, 0.03, 0.03), ink("8a1020"))
    for i, (y, z, r) in enumerate(((1.13, 0.09, 0.036), (1.155, 0.045, 0.045), (1.14, -0.005, 0.038), (1.1, -0.045, 0.028))):
        ball(kit, (0, y, z), (0.02, r, r * 0.8), RED, RUBBER, 12, 8)
    ball(kit, (0, 0.92, 0.13), (0.018, 0.045, 0.026), RED, RUBBER, 12, 8)
    return {"chicken": kit}


# ---------------------------------------------------------------- cream pie
def swirl(v, a, row):
    r = np.hypot(v[:, 0], v[:, 2])
    lift = np.clip(r / 0.29, 0, 1)
    wave = np.cos(a * 7 + v[:, 1] * 26) * 0.022 * np.sin(np.clip(lift, 0, 1) * math.pi) ** 0.7
    v = v.copy()
    v[:, 0] += np.cos(a) * wave
    v[:, 2] += np.sin(a) * wave
    return v


def pie():
    tin, cream = Kit(), Kit()

    def crimp(v, a, row):
        out = v.copy()
        rim = np.where((row >= 3) & (row <= 6), 1.0, 0.25)[:, None]
        out[:, [0, 2]] *= 1 + 0.035 * np.cos(a * 22)[:, None] * rim
        return out
    lathe_c(tin, [(0.0005, 0.0, STEEL), (0.19, 0.0, STEEL), (0.21, 0.01, STEEL), (0.275, 0.09, STEEL), (0.315, 0.1, STEEL), (0.32, 0.108, STEEL), (0.31, 0.115, STEEL), (0.27, 0.105, WOOD), (0.0005, 0.1, WOOD)], 88, FOIL, crimp)
    crust = [(math.cos(a) * 0.272, 0.125 + 0.008 * math.sin(a * 16), math.sin(a) * 0.272) for a in np.linspace(0, TAU, 90)]
    tube(cream, crust, 0.026, 8, ink("e0a052"), CLOTH, caps=False)
    rows = [(0.25, 0.11), (0.262, 0.14), (0.25, 0.18), (0.215, 0.21), (0.2, 0.225), (0.19, 0.25), (0.15, 0.285), (0.125, 0.3), (0.11, 0.325), (0.07, 0.355), (0.035, 0.375), (0.0005, 0.385)]
    own = Kit()
    lathe(own, rows, 70, WHITE, (0.55, 0.2), swirl)
    cream.merge(own)
    ball(cream, (0.0, 0.405, 0.0), 0.05, RED, RUBBER, 16, 10)
    tube(cream, [(0, 0.44, 0), (0.012, 0.49, 0.0), (0.045, 0.53, 0.0)], 0.006, 6, ink("4d7a2c"), PAINT)
    return {"pie_tin": tin, "pie_cream": cream}


def splat():
    """Cream on a face. The head is a ball of radius one; Godot stretches it to fit whoever is wearing it."""
    kit = Kit()
    r = rng(5)
    s = sdf.Sculpt()
    spots = [((0, 0.02), 0.36), ((0.3, 0.2), 0.27), ((-0.32, 0.16), 0.28), ((0.05, 0.42), 0.26), ((0.27, -0.2), 0.24), ((-0.25, -0.22), 0.25), ((0.02, -0.36), 0.2), ((-0.5, -0.08), 0.18), ((0.52, 0.0), 0.17), ((-0.28, 0.44), 0.16), ((0.36, 0.48), 0.13)]
    spots += [((x, y), 0.09) for x, y in ((0.66, 0.26), (-0.62, 0.3), (0.5, -0.36), (-0.5, -0.42), (0.18, 0.7))]
    for (x, y), size in spots:
        z = math.sqrt(max(0.05, 1 - x * x - y * y))
        way = np.array([x, y, z])
        side = np.cross([0, 1, 0], way)
        side /= np.linalg.norm(side)
        s.add(sdf.ball(way * 1.0, (size, size, 0.12 + 0.12 * size), np.stack([side, np.cross(way, side), way], 1)), "cream", 0.09)
    for x, y, long in ((0.3, -0.3, 0.3), (-0.2, -0.36, 0.38), (0.05, -0.45, 0.26), (-0.52, -0.16, 0.2)):
        pts = []
        for t in np.linspace(0, 1, 4):
            yy = y - long * t
            pts.append(np.array([x, yy, math.sqrt(max(0.02, 1 - x * x - yy * yy))]) * 1.05)
        s.add(sdf.tube(pts, [0.07, 0.055, 0.05, 0.075]), "cream", 0.06)
    clay(kit, s, 0.034, lambda v: WHITE * np.clip(0.93 + 0.09 * noise(v, 5.0), 0.8, 1)[:, None], (0.5, 0.2))
    ball(kit, (0.06, 0.05, 1.2), 0.13, RED, RUBBER, 16, 10)
    return {"splat": kit}


# ---------------------------------------------------------------- whoopee cushion
def cushion():
    kit = Kit()

    def pinch(v, a, row):
        out = v.copy()
        edge = np.clip(np.hypot(v[:, 0], v[:, 2]) / 0.38, 0, 1) ** 5
        out[:, 1] += 0.012 * np.cos(a * 17) * edge
        return out
    side = [(0.0005, 0.0), (0.12, 0.004), (0.24, 0.018), (0.32, 0.05), (0.365, 0.085)]
    rim = [(0.4, 0.09), (0.415, 0.098), (0.4, 0.106)]
    rows = side + rim + [(0.365, 0.112), (0.32, 0.155), (0.24, 0.192), (0.12, 0.208), (0.0005, 0.2)]
    lathe_c(kit, [(r, y, ink("d93f77") if 0.088 < y < 0.11 else PINK) for r, y in rows], 68, RUBBER, pinch)
    # The neck everybody laughs at.
    neck = [(0.06, 0.3), (0.062, 0.4), (0.05, 0.46), (0.055, 0.52), (0.09, 0.575), (0.098, 0.585), (0.086, 0.58), (0.045, 0.52), (0.0005, 0.5)]
    own = Kit()
    lathe_c(own, [(r, y, ink("d93f77") if y > 0.56 else PINK * (0.45 if i > 6 else 1.0)) for i, (r, y) in enumerate(neck)], 22, RUBBER, basis=ALONG_Z)
    own.v[0] = own.v[0] * np.array([1.25, 0.7, 1])
    kit.merge(own, np.eye(3), (0, 0.1, 0))
    # A smug little face, so you know what it wants.
    top = lambda x, z: 0.2 + 0.012 - 0.55 * (x * x + z * z) ** 1.25
    for sx in (1, -1):
        arc = [(sx * 0.13 + 0.05 * math.cos(a), 0, 0.04 - 0.045 * math.sin(a)) for a in np.linspace(0.1, math.pi - 0.1, 8)]
        tube(kit, [(x, top(x, z), z) for x, _, z in arc], 0.013, 8, NAVY, PAINT)
        ball(kit, (sx * 0.21, top(0.21, 0.1) - 0.004, 0.11), (0.04, 0.012, 0.03), CORAL, PAINT, 14, 8)
    smile = [(0.1 * math.cos(a), 0, 0.09 + 0.06 * math.sin(a)) for a in np.linspace(0.15, math.pi - 0.15, 10)]
    tube(kit, [(x, top(x, z), z) for x, _, z in smile], 0.014, 8, NAVY, PAINT)
    return {"cushion": kit}


# ---------------------------------------------------------------- magnet
def slab_path(kit, path, colours, wide, thick, stuff, soft=0.03):
    """A bar with a rounded oblong section swept along a line in the x,z plane. One colour a point."""
    path = np.asarray(path, float)
    ring = []
    for cx, cy, a0 in ((wide - soft, thick - soft, 0), (-wide + soft, thick - soft, 90), (-wide + soft, -thick + soft, 180), (wide - soft, -thick + soft, 270)):
        for i in range(5):
            a = math.radians(a0 + 22.5 * i)
            ring.append((cx + soft * math.cos(a), cy + soft * math.sin(a)))
    ring = np.array(ring)
    n, m = len(path), len(ring)
    v, c = [], []
    for i, p in enumerate(path):
        t = path[min(i + 1, n - 1)] - path[max(i - 1, 0)]
        t /= np.linalg.norm(t)
        side = np.array([t[2], 0, -t[0]])
        for a, b in ring:
            v.append(p + side * a + np.array([0, b, 0]))
            c.append(colours[i])
    f = [(i * m + j, i * m + (j + 1) % m, (i + 1) * m + (j + 1) % m, (i + 1) * m + j) for i in range(n - 1) for j in range(m)]
    f = [t_ for q in f for t_ in ((q[0], q[1], q[2]), (q[0], q[2], q[3]))]
    for end, flip in ((0, False), (n - 1, True)):
        v.append(path[end])
        c.append(colours[end])
        for j in range(m):
            a, b = end * m + j, end * m + (j + 1) % m
            f.append((len(v) - 1, b, a) if not flip else (len(v) - 1, a, b))
    own = Kit()
    own.add(np.array(v), f, (1, 1, 1), stuff)
    normal = np.cross(own.v[0][f[0][1]] - own.v[0][f[0][0]], own.v[0][f[0][2]] - own.v[0][f[0][0]])
    if normal.dot(own.v[0][f[0][0]] - path[0]) < 0:
        own = Kit()
        own.add(np.array(v), [(a, d, b) for a, b, d in f], (1, 1, 1), stuff)
    own.c[0][:] = c
    kit.merge(own)


def magnet():
    """A horseshoe as big as a head, opening the way it points. The paw has the bend."""
    body, tips = Kit(), Kit()
    r = 0.27
    arc = [(r * math.cos(a), 0, 0.34 - r * math.sin(a)) for a in np.linspace(0, math.pi, 26)]
    leg = [(r, 0, z) for z in (0.66, 0.58, 0.5, 0.42)]
    path = leg + arc + [(-x, y, z) for x, y, z in leg[::-1]]
    slab_path(body, path, [RED] * len(path), 0.105, 0.115, PAINT, 0.045)
    for side in (1, -1):
        ends = [(side * r, 0, z) for z in (0.64, 0.68, 0.76, 0.83, 0.86)]
        slab_path(tips, ends, [WHITE, STEEL, STEEL, STEEL, WHITE], 0.112, 0.122, FOIL, 0.045)
        slab_path(body, [(side * r, 0, z) for z in (0.6, 0.63, 0.66)], [YELLOW] * 3, 0.118, 0.128, PAINT, 0.04)
    # A bolt of lightning on its back, and a handle with a wrist strap's worth of stitches.
    for up in (1, -1):
        bolt = [(0.05, 0.5), (-0.055, 0.27), (0.0, 0.27), (-0.04, 0.08), (0.075, 0.33), (0.015, 0.33)]
        own = Kit()
        v = [(x, 0, 0.36 - y * 0.42 - 0.12) for x, y in bolt] + [(x * 0.8, 0.018, 0.36 - (0.29 + (y - 0.29) * 0.86) * 0.42 - 0.12) for x, y in bolt]
        f = [(i, (i + 1) % 6, 6 + (i + 1) % 6) for i in range(6)] + [(i, 6 + (i + 1) % 6, 6 + i) for i in range(6)] + [(6, 7, 11), (7, 8, 11), (8, 9, 10), (8, 10, 11)]
        own.add(v, f, YELLOW, PAINT)
        own.add(v, [(a, c, b) for a, b, c in f], YELLOW, PAINT)
        body.merge(own, np.diag([1, up, up]).astype(float) if up > 0 else turn(0, 0) @ np.diag([-1.0, -1.0, 1.0]), (0, 0.112 * up, 0))
    lathe_c(body, [(0.0005, -0.13, NAVY), (0.05, -0.125, NAVY), (0.058, -0.09, NAVY), (0.045, -0.02, NAVY), (0.05, 0.05, NAVY), (0.07, 0.085, NAVY), (0.0005, 0.1, NAVY)], 18, RUBBER, basis=ALONG_Z)
    return {"magnet_body": body, "magnet_tips": tips}


def magnet_wave():
    """One crackling arc of pull, a metre across, facing +z. It is lit up by whoever draws it."""
    kit = Kit()
    path = []
    for i in range(33):
        a = math.radians(-62 + 124 * i / 32)
        jag = 0.05 * (1 if i % 4 == 1 else -1 if i % 4 == 3 else 0)
        path.append((0.5 * math.sin(a) * 1.15, jag, 0.5 * math.cos(a) - 0.5))
    tube(kit, path, [0.012 + 0.016 * math.sin(math.pi * i / 32) for i in range(33)], 6, YELLOW, PAINT)
    return {"magnet_wave": kit}


# ---------------------------------------------------------------- ride-on rocket
def rocket():
    """Lies along +z, nose first. Its origin is where a rider sits."""
    kit = Kit()
    rows = [(0.0005, -0.62, NAVY), (0.13, -0.61, NAVY), (0.155, -0.58, NAVY), (0.15, -0.54, NAVY)]
    rows += [(0.2, -0.5, RED), (0.255, -0.36, RED), (0.285, -0.18, RED), (0.292, -0.1, YELLOW), (0.295, -0.04, YELLOW), (0.296, 0.0, RED)]
    rows += [(0.295, 0.12, RED), (0.28, 0.3, RED), (0.268, 0.36, WHITE), (0.255, 0.42, WHITE), (0.22, 0.54, WHITE), (0.165, 0.67, WHITE), (0.1, 0.77, WHITE), (0.05, 0.815, WHITE), (0.0005, 0.83, WHITE)]
    lathe_c(kit, rows, 36, PAINT, basis=ALONG_Z)
    ball(kit, (0, 0, 0.85), 0.055, YELLOW, RUBBER)
    # Three fat fins, a saddle, handlebars, and a round window with somebody's grin painted by it.
    for a in (90, 210, 330):
        way = np.array([math.cos(math.radians(a)), math.sin(math.radians(a)), 0])
        fin = [way * 0.2 + np.array([0, 0, -0.2]), way * 0.36 + np.array([0, 0, -0.4]), way * 0.46 + np.array([0, 0, -0.62]), way * 0.44 + np.array([0, 0, -0.74])]
        tube(kit, fin, [0.05, 0.075, 0.07, 0.04], 10, TEAL, RUBBER)
        tube(kit, [way * 0.16 + np.array([0, 0, -0.52]), way * 0.32 + np.array([0, 0, -0.56]), way * 0.45 + np.array([0, 0, -0.68])], [0.045, 0.06, 0.05], 10, TEAL, RUBBER)
    own = Kit()
    ball(own, (0, 0, 0), (0.17, 0.06, 0.24), WOOD, FELT, 24, 12)
    kit.merge(own, np.eye(3), (0, 0.29, -0.08))
    stitch_loop(kit, [(0.135 * math.cos(a), 0.325, -0.08 + 0.2 * math.sin(a)) for a in np.linspace(0, TAU, 24)], CREAM, 0.009)
    tube(kit, [(0, 0.24, 0.3), (0, 0.4, 0.27), (0, 0.46, 0.25)], 0.024, 10, STEEL, FOIL)
    tube(kit, [(-0.24, 0.5, 0.2), (-0.12, 0.475, 0.25), (0, 0.47, 0.255), (0.12, 0.475, 0.25), (0.24, 0.5, 0.2)], 0.022, 10, STEEL, FOIL)
    for side in (1, -1):
        tube(kit, [(side * 0.17, 0.485, 0.23), (side * 0.29, 0.512, 0.175)], 0.036, 12, NAVY, RUBBER)
        ball(kit, (side * 0.3, 0.514, 0.17), 0.04, YELLOW, RUBBER, 12, 8)
        own = Kit()
        lathe_c(own, [(0.0005, 0.0, SKY), (0.07, 0.0, SKY), (0.072, 0.012, YELLOW), (0.095, 0.02, YELLOW), (0.1, 0.0, YELLOW)], 24, PAINT)
        kit.merge(own, turn(0, 0) @ np.array([[0, side, 0], [-side, 0, 0], [0, 0, 1]], float), (side * 0.283, 0.03, 0.18))
        star(kit, (side * 0.292, 0.0, -0.17), 0.085, WHITE, turn(side * math.pi / 2), 0.02)
    return {"rocket": kit}


def rocket_flame():
    """Out of the tail along -z, a metre long; whoever draws it stretches it."""
    kit = Kit()
    for size, colour in ((1.0, ORANGE), (0.66, YELLOW), (0.36, WHITE)):
        rows = [(0.0005, 0.0), (0.1, 0.0), (0.145, 0.1), (0.15, 0.2), (0.125, 0.38), (0.08, 0.6), (0.035, 0.82), (0.0005, 1.0)]
        lathe_c(kit, [(r * size ** 0.8, y * size - 0.004 * (1 - size), colour) for r, y in rows], 18, PAINT, basis=np.array([[1, 0, 0], [0, 0, 1], [0, -1, 0]], float))
    return {"rocket_flame": kit}


# ---------------------------------------------------------------- roller skate
def skate():
    """One of a pair, sole at y = 0.1, toe to +z. Its origin is on the floor under the ankle."""
    kit, wheels = Kit(), Kit()
    s = sdf.Sculpt()
    s.add(sdf.ball((0, 0.2, 0.06), (0.135, 0.1, 0.2)), "boot")
    s.add(sdf.tube([(0, 0.19, -0.05), (0, 0.29, -0.055)], [0.125, 0.128]), "boot", 0.05)
    s.cut(sdf.ball((0, 0.4, -0.055), (0.1, 0.12, 0.1)), 0.02)
    clay(kit, s, 0.013, lambda v: np.where((v[:, 2] > 0.14)[:, None], WHITE, SKY), RUBBER)
    ring = [(0.128 * math.cos(a), 0.315, -0.055 + 0.128 * math.sin(a)) for a in np.linspace(0, TAU, 30)]
    tube(kit, ring, 0.03, 10, YELLOW, RUBBER, caps=False)
    slab_path(kit, [(0, 0.115, -0.17), (0, 0.112, -0.05), (0, 0.112, 0.1), (0, 0.118, 0.25)], [RED] * 4, 0.115, 0.02, PAINT, 0.015)
    ball(kit, (0, 0.105, 0.275), (0.045, 0.045, 0.05), RED, RUBBER, 14, 8)
    for i in range(3):
        z = 0.05 + i * 0.045
        tube(kit, [(-0.055, 0.293 - i * 0.012, z), (0, 0.306 - i * 0.012, z + 0.008), (0.055, 0.293 - i * 0.012, z)], 0.011, 6, WHITE, CLOTH)
    star(kit, (0.137, 0.21, -0.03), 0.055, YELLOW, turn(math.pi / 2), 0.012)
    star(kit, (-0.137, 0.21, -0.03), 0.055, YELLOW, turn(-math.pi / 2), 0.012)
    across = np.array([[0, 1, 0], [-1, 0, 0], [0, 0, 1]], float)
    for x in (0.1, -0.1):
        own = Kit()
        lathe_c(own, [(0.0005, -0.036, YELLOW), (0.03, -0.036, YELLOW), (0.034, -0.03, YELLOW), (0.05, -0.034, PINK), (0.062, -0.022, PINK), (0.062, 0.022, PINK), (0.05, 0.034, PINK), (0.034, 0.03, YELLOW), (0.03, 0.036, YELLOW), (0.0005, 0.036, YELLOW)], 22, RUBBER)
        for i in range(5):
            a = TAU * i / 5
            ball(own, (0.022 * math.cos(a), 0.036, 0.022 * math.sin(a)), 0.008, NAVY, PAINT, 8, 5)
            ball(own, (0.022 * math.cos(a), -0.036, 0.022 * math.sin(a)), 0.008, NAVY, PAINT, 8, 5)
        wheels.merge(own, across, (x, 0, 0))
    tube(wheels, [(-0.1, 0, 0), (0.1, 0, 0)], 0.013, 8, STEEL, FOIL)
    return {"skate": kit, "skate_wheels": wheels}


# ---------------------------------------------------------------- freeze ray
def freezer():
    """A tin raygun. The paw has the grip; +z is where it points, the barrel sits above the paw."""
    kit, glow = Kit(), Kit()
    up = np.array([0, 0.17, 0])
    lathe_c(kit, [(0.0005, -0.27, NAVY), (0.05, -0.265, NAVY), (0.07, -0.24, NAVY), (0.13, -0.2, SKY), (0.165, -0.12, SKY), (0.175, -0.02, SKY), (0.165, 0.08, SKY), (0.13, 0.16, SKY), (0.09, 0.2, WHITE), (0.075, 0.22, WHITE), (0.07, 0.3, WHITE), (0.075, 0.46, WHITE), (0.085, 0.5, YELLOW), (0.12, 0.525, YELLOW), (0.125, 0.545, YELLOW), (0.1, 0.56, YELLOW), (0.06, 0.55, NAVY), (0.0005, 0.52, NAVY)], 36, FOIL, basis=ALONG_Z, at=up)
    for i, z in enumerate((0.27, 0.34, 0.41)):
        ring = [(0.115 * math.cos(a) * (1 - i * 0.12), 0.17 + 0.115 * math.sin(a) * (1 - i * 0.12), z) for a in np.linspace(0, TAU, 32)]
        tube(kit, ring, 0.02, 9, RED, RUBBER, caps=False)
    tube(kit, [(0, 0.08, -0.03), (0, 0.0, -0.015), (0, -0.1, -0.05), (0, -0.15, -0.075)], [0.062, 0.055, 0.058, 0.066], 14, RED, RUBBER)
    tube(kit, [(0, 0.03, 0.05), (0, -0.04, 0.085), (0, -0.06, 0.04), (0, -0.05, 0.0)], 0.014, 8, STEEL, FOIL)
    # A tank of snow on top, and a snowflake on each cheek.
    ball(glow, (0, 0.4, -0.04), (0.1, 0.1, 0.12), ink("bff2ff"), FOIL, 26, 14)
    lathe_c(kit, [(0.05, 0.3, YELLOW), (0.09, 0.32, YELLOW), (0.1, 0.34, YELLOW), (0.085, 0.35, YELLOW)], 24, PAINT, at=(0, 0, -0.04))
    ball(kit, (0, 0.505, -0.04), (0.035, 0.025, 0.035), YELLOW, PAINT, 14, 8)
    ball(glow, (0, 0.17, 0.55), (0.055, 0.055, 0.02), ink("bff2ff"), FOIL, 18, 8)
    for side in (1, -1):
        for i in range(3):
            a = math.pi * i / 3
            y, z = math.cos(a) * 0.075, math.sin(a) * 0.075
            tube(kit, [(side * 0.172, 0.17 + y, -0.03 + z), (side * 0.18, 0.17, -0.03), (side * 0.172, 0.17 - y, -0.03 - z)], 0.011, 6, WHITE, PAINT)
    for i in range(5):
        a = math.pi * (0.1 + 0.8 * i / 4)
        ball(kit, (0.17 * math.cos(a), 0.17 + 0.17 * math.sin(a), -0.12), 0.016, YELLOW, PAINT, 8, 6)
    for part in (kit, glow):
        part.v = [v * 1.3 for v in part.v]
    return {"freezer": kit, "freezer_glow": glow}


def ice():
    """A block to stand in: one metre wide, high and deep, its underside on the floor, knocked about a bit.
    And three sorts of bits for when it breaks."""
    out = {}
    r = rng(11)
    block_ = sdf.Sculpt()
    half, soft = 0.43, 0.07

    def cube(p):
        q = np.abs(p - np.array([0, 0.5, 0])) - half
        return np.linalg.norm(np.maximum(q, 0), axis=-1) + np.minimum(q.max(axis=-1), 0) - soft
    block_.add((cube, np.array([-0.52, -0.02, -0.52]), np.array([0.52, 1.02, 0.52])), "ice")
    kit = Kit()
    clay(kit, block_, 0.045, lambda v: np.broadcast_to(ink("d8f6ff"), v.shape), FOIL)
    v = kit.v[0]
    lump = noise(v, 3.1) - 0.5
    v += (v - np.array([0, 0.5, 0])) * (lump * 0.12)[:, None]
    v[:, 1] -= v[:, 1].min()
    out["ice"] = kit
    for i in range(3):
        kit = Kit()
        n = 7
        ring = [(math.cos(TAU * k / n + r.random() * 0.4), math.sin(TAU * k / n + r.random() * 0.4)) for k in range(n)]
        size = (0.2, 0.14, 0.1)[i]
        v = [(x * size, -size * 0.45 + r.random() * 0.02, y * size) for x, y in ring] + [(x * size * 0.75, size * 0.5 + r.random() * 0.03, y * size * 0.75) for x, y in ring] + [(0, -size * 0.55, 0), (0, size * 0.65, 0)]
        f = []
        for k in range(n):
            j = (k + 1) % n
            f += [(k, k + n, j + n), (k, j + n, j), (2 * n, k, j), (2 * n + 1, j + n, k + n)]
        kit.add(v, f, ink("d8f6ff"), FOIL)
        out["ice_bit_%d" % i] = kit
    return out


# ---------------------------------------------------------------- bowling ball and what it is for
def bowl():
    """A ball of radius 0.36 round its own middle."""
    kit = Kit()
    r = 0.36
    own = Kit()
    n, m = 56, 28
    lathe(own, [(max(0.0005, r * math.sin(math.pi * i / m)), -r * math.cos(math.pi * i / m)) for i in range(m + 1)], n, (1, 1, 1), (0.16, 0.0))
    v = own.v[0]
    swirl_ = np.sin(v[:, 0] * 9 + 2.2 * np.sin(v[:, 1] * 7 + v[:, 2] * 5) + v[:, 2] * 6)
    band = smooth(-0.25, 0.25, swirl_)[:, None]
    own.c[0][:] = PURPLE * 0.75 * (1 - band) + ink("ff5fa8") * band
    # Three finger holes with rims, and a sleepy face round the front of them.
    kit.merge(own)
    for a, b in ((-0.22, 1.18), (0.22, 1.18), (0.0, 0.8)):
        way = np.array([math.sin(a) * math.sin(b), math.cos(b), math.cos(a) * math.sin(b)])
        side = np.cross([0, 1, 0], way)
        side /= np.linalg.norm(side)
        up = np.cross(way, side)
        ring = [way * (r * 0.995) + (side * math.cos(t) + up * math.sin(t)) * 0.043 for t in np.linspace(0, TAU, 20)]
        tube(kit, ring, 0.012, 8, YELLOW, PAINT, caps=False)
        ball(kit, way * (r - 0.004), (0.04, 0.04, 0.012), BLACK, FELT, 16, 6, basis=np.stack([side, up, way], 1))
    star(kit, (0, 0, -r + 0.004), 0.16, YELLOW, turn(math.pi), 0.02, points=5)
    return {"bowl": kit}


# ---------------------------------------------------------------- the hanky it all comes down on
def chute():
    kit = Kit()
    gores, per, rows = 8, 8, 10
    sides = gores * per
    dyes = [CORAL, CREAM, SKY, YELLOW, MINT, CREAM, PINK, TEAL]
    wide, tall, base = 0.95, 0.72, 1.62
    v, c = [], []
    for skin in (0, 1):
        for i in range(rows + 1):
            t = i / rows
            for j in range(sides):
                a = TAU * j / sides
                puff = math.sin((j % per) / per * math.pi)
                b = t * 1.72
                r = wide * math.sin(b) * (1 + 0.05 * puff * t)
                y = base + tall * math.cos(b) + 0.05 * puff * t * t
                v.append((r * math.cos(a), y - 0.01 * skin, r * math.sin(a)))
                dye = dyes[(j // per) % gores]
                x, z = r * math.cos(a), r * math.sin(a)
                weave = dye
                if (j // per) % 2 == 0 and (math.sin(t * 34) * math.sin((j % per) / per * math.pi * 3) > 0.55):
                    weave = WHITE
                c.append(weave * (0.8 if skin else 1.0) if t < 0.94 else RED)
    f = []
    for skin in (0, 1):
        s = skin * (rows + 1) * sides
        for i in range(rows):
            for j in range(sides):
                k = (j + 1) % sides
                p, q, m, n = s + i * sides + j, s + i * sides + k, s + (i + 1) * sides + k, s + (i + 1) * sides + j
                f += [(p, q, m), (p, m, n)] if skin == 0 else [(p, m, q), (p, n, m)]
    kit.add(v, f, (1, 1, 1), CLOTH)
    kit.c[-1][:] = c
    for g in range(gores):
        a = TAU * g / gores
        seam = [(wide * math.sin(t * 1.72) * math.cos(a) * 1.005, base + tall * math.cos(t * 1.72) + 0.006, wide * math.sin(t * 1.72) * math.sin(a) * 1.005) for t in np.linspace(0.1, 0.98, 14)]
        stitch_loop(kit, seam, WHITE, 0.012, close=False, count=9)
        low = np.array(seam[-1])
        tube(kit, [low, low * [0.55, 1, 0.55] + [0, -0.38 * 1.0, 0], (0.02 * math.cos(a), 0.92, 0.02 * math.sin(a))], 0.009, 5, CREAM, CLOTH)
    ball(kit, (0, base + tall + 0.02, 0), (0.07, 0.05, 0.07), RED, FELT, 14, 8)
    ball(kit, (0, 0.92, 0), 0.05, RED, FELT, 14, 8)
    return {"chute": kit}


def main():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    objects = []
    total = 0
    for group in (mallet(), glove(), wand(), umbrella(), chicken(), pie(), splat(), cushion(), chute(), magnet(), magnet_wave(), rocket(), rocket_flame(), skate(), freezer(), ice(), bowl()):
        for name, kit in group.items():
            v, f, c, uv = kit.arrays()
            if name not in ("glove_coil", "magnet_wave", "rocket_flame", "ice"):
                open_ = ambient(v, vertex_normals(v, f), tree_of([kit]), 12 if FAST else 28, 0.5)
                at = 0
                for part in kit.c:
                    n = len(part)
                    part *= (0.5 + 0.5 * smooth(0.0, 0.85, open_[at:at + n]))[:, None]
                    at += n
            obj = to_object(name, kit, 42.0)
            objects.append(obj)
            total += len(obj.data.polygons)
            print("  %-16s %6d triangles" % (name, len(obj.data.polygons)), flush=True)
    print("triangles", total)
    export(OUT + "/meshes/toys.glb", objects)


if __name__ == "__main__":
    main()
