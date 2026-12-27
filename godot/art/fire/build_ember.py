"""Models Emberforge from levels/fire/fire_layout.json.
Run: blender -b --factory-startup -P godot/art/fire/build_ember.py -- godot/levels/fire [fast]
Writes meshes/ember.glb, one mesh for each floor. Vertex colour: r open to the sky, g stuff
(0 basalt, 0.2 iron, 0.4 copper, 0.6 brass, 0.8 wood and leather, 1 glowing), b tone. See shaders/forge.gdshader."""
import json
import math
import os
import sys
import time

import bpy
import numpy as np

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "../arena"))
from kit import *  # noqa: F403
import ruins_parts as parts

OUT = sys.argv[sys.argv.index("--") + 1]
FAST = "fast" in sys.argv
LAYOUT = json.load(open(OUT + "/fire_layout.json"))
IRON, COPPER, BRASS, WOOD, HOT = 0.2, 0.4, 0.6, 0.8, 1.0
DEEP = -2.7
STARTED = time.time()


def say(*words):
    print("[%5.1fs]" % (time.time() - STARTED), *words, flush=True)


def ink(stuff, tone=0.5, ao=1.0):
    return (ao, stuff, tone)


def brick(kit, at, size, stuff, tone=0.5, spin=None, bevel=0.03, seed=1, step=0.5, chips=0, rough=0.004):
    block(kit, at, size, spin, bevel, seed, step, chips, rough, tone, stuff)


def turned(kit, profile, at, stuff, tone=0.5, sides=24, spin=np.eye(3)):
    lathe(kit, profile, sides, ink(stuff, tone), shape=lambda v, a, k: v @ np.asarray(spin).T + np.asarray(at))


def ball(kit, at, radius, stuff, tone=0.5, sides=12, squash=(1, 1, 1)):
    rows = 7
    arc = [(math.sin(math.pi * i / rows), -math.cos(math.pi * i / rows)) for i in range(rows + 1)]
    lathe(kit, arc, sides, ink(stuff, tone), shape=lambda v, a, k: v * radius * np.asarray(squash) + np.asarray(at))


def hoop(kit, at, radius, thick, stuff, tone=0.5, spin=np.eye(3), count=30, sides=8):
    loop = [np.asarray(spin) @ np.array([math.cos(a) * radius, math.sin(a) * radius, 0]) + np.asarray(at) for a in np.linspace(0, TAU, count + 1)]
    tube(kit, loop, thick, sides, ink(stuff, tone), caps=False)


def pipe(kit, points, radius, stuff=COPPER, tone=0.6, flanges=True, sides=12):
    """A bent pipe: corners are rounded, joints get a collar."""
    points = [np.asarray(p, float) for p in points]
    path = [points[0]]
    for a, b, c in zip(points, points[1:], points[2:]):
        cut = min(0.55, np.linalg.norm(b - a) * 0.45, np.linalg.norm(c - b) * 0.45)
        start, end = b + (a - b) / np.linalg.norm(a - b) * cut, b + (c - b) / np.linalg.norm(c - b) * cut
        path += [(1 - t) ** 2 * start + 2 * t * (1 - t) * b + t * t * end for t in np.linspace(0, 1, 7)]
        if flanges:
            for spot, way in ((start, b - a), (end, c - b)):
                way = way / np.linalg.norm(way)
                tube(kit, [spot - way * 0.05, spot + way * 0.05], radius * 1.35, sides, ink(BRASS, 0.6))
    tube(kit, path + [points[-1]], radius, sides, ink(stuff, tone))


def chain(kit, start, end, size=0.13, stuff=IRON, tone=0.7):
    start, end = np.asarray(start, float), np.asarray(end, float)
    way = end - start
    total = np.linalg.norm(way)
    way /= total
    side = np.cross(way, [0.3, 0.1, 1.0])
    side /= np.linalg.norm(side)
    other = np.cross(way, side)
    count = int(total / (size * 2.1))
    for k in range(count):
        middle = start + way * total * (k + 0.5) / count
        flat = side if k % 2 else other
        loop = [middle + way * math.sin(a) * size * 1.35 + flat * math.cos(a) * size * 0.72 for a in np.linspace(0, TAU, 11)]
        tube(kit, loop, size * 0.24, 5, ink(stuff, tone), caps=False)


def rivets(kit, a, b, y, out, gap=0.55, size=0.045):
    a, b = np.asarray(a, float), np.asarray(b, float)
    count = max(2, int(np.linalg.norm(b - a) / gap))
    for k in range(count):
        p = a + (b - a) * (k + 0.5) / count + out
        ball(kit, (p[0], y, p[1]), size, BRASS, 0.75, 7)


# ---------------------------------------------------------------- floors
def outline(chunk):
    return ccw(np.array(chunk["poly"], float))


def neighbour(a, b, chunk):
    middle = (a + b) / 2
    out = np.array([(b - a)[1], -(b - a)[0]])
    probe = middle + out / np.linalg.norm(out) * 0.2
    for other in LAYOUT["chunks"]:
        if other is not chunk and inside(outline(other), probe[None])[0]:
            return other["y"]
    return None


def edges(kit, chunk, index):
    """A riveted iron band along every open edge, so where the floor ends is never in doubt."""
    poly = outline(chunk)
    y = chunk["y"]
    for k in range(len(poly)):
        a, b = poly[k], poly[(k + 1) % len(poly)]
        near = neighbour(a, b, chunk)
        if near is not None and near >= y - 0.01:
            continue
        way = (b - a) / np.linalg.norm(b - a)
        out = np.array([way[1], -way[0]])
        long = np.linalg.norm(b - a)
        yaw = math.atan2(-way[1], way[0])
        parts_of = max(1, round(long / 1.9))
        for n in range(parts_of):
            m = a + way * long * (n + 0.5) / parts_of - out * 0.10
            brick(kit, (m[0], y - 0.11, m[1]), (long / parts_of - 0.02, 0.26, 0.24), IRON, 0.75 + 0.2 * (n % 2), turn(yaw), 0.035, 40 + index * 9 + n)
        rivets(kit, a, b, y - 0.10, out * 0.03, 0.42, 0.04)
        rivets(kit, a, b, y + 0.02, -out * 0.10, 0.84, 0.035)


def porthole(kit, at, radius, yaw=0.0):
    """A round furnace window in a wall, glowing behind bars."""
    spin = turn(yaw)
    at = np.asarray(at, float)
    flat = spin @ turn(0, math.pi / 2)
    turned(kit, [(0, 0.03), (radius, 0.03), (radius, -0.1)][::-1], at, HOT, 0.42, 20, flat)
    hoop(kit, at + spin @ np.array([0, 0, 0.05]), radius * 1.08, 0.085, BRASS, 0.6, spin, 24)
    for x in (-0.5, 0.0, 0.5):
        half = math.sqrt(1 - x * x) * radius
        tube(kit, [at + spin @ np.array([x * radius, s * half, 0.08]) for s in (-1, 1)], 0.04, 6, ink(IRON, 0.5))


def floor(kit, chunk, index):
    poly = outline(chunk)
    y = chunk["y"]
    seed = 300 + index * 17
    if chunk["id"] == "catwalk":
        x0, x1 = poly[:, 0].min(), poly[:, 0].max()
        z0, z1 = poly[:, 1].min(), poly[:, 1].max()
        r = rng(4)
        x = x0
        n = 0
        while x < x1 - 0.05:
            w = min(0.52, x1 - x)
            brick(kit, (x + w / 2, y - 0.06, (z0 + z1) / 2), (w - 0.035, 0.12, z1 - z0 - 0.04), WOOD, r.uniform(0.2, 0.7), turn(r.normal(0, 0.006)), 0.025, n, 0.6)
            x += w
            n += 1
        for z in (z0 + 0.08, z1 - 0.08):
            brick(kit, ((x0 + x1) / 2, y - 0.2, z), (x1 - x0, 0.26, 0.16), IRON, 0.7, None, 0.03, 9, 1.0)
            rivets(kit, (x0, z), (x1, z), y - 0.2, np.array([0, 0.09 if z > -6.5 else -0.09]), 0.5)
        for x in (-6.0, 6.0):
            chain(kit, (x, y - 0.1, z0 + 0.05), (x * 1.04, 8.6, z0 - 0.7), 0.13)
            hoop(kit, (x, y + 0.05, z0 + 0.05), 0.13, 0.04, BRASS, 0.7)
        return
    if chunk["id"] == "core":
        centre = np.array([0.0, LAYOUT["hammer"]["z"]])
        cells_ = []
        for ring, (r0, r1, count) in enumerate([(0.0, 1.62, 1), (1.62, 1.86, 24), (1.86, 3.0, 12), (3.0, 4.2, 16), (4.2, 5.4, 20), (5.4, 7.4, 24)]):
            if count == 1:
                arc = [centre + r1 * np.array([math.cos(a), math.sin(a)]) for a in np.linspace(0, TAU, 24, endpoint=False)]
                cells_.append((clip_to(arc, poly), ring))
                continue
            for k in range(count):
                a0, a1 = [TAU * (k + s + ring * 0.37) / count for s in (0, 1)]
                arc = np.linspace(a0, a1, 5)
                far = [centre + r1 * np.array([math.cos(a), math.sin(a)]) for a in arc]
                near = [centre + r0 * np.array([math.cos(a), math.sin(a)]) for a in arc[::-1]]
                cell = clip_to(far + near, poly)
                if len(cell) >= 3 and abs(area(cell)) > 0.05:
                    cells_.append((np.array(cell), ring))
        for k, (cell, ring) in enumerate(cells_):
            before = kit.n
            slab(kit, cell, y, 0.34, seed + k, chip=0.1 if ring != 1 else 0.0, tilt=0.004, bevel=0.045)
            if ring == 1 and kit.n > before:
                kit.c[-1][:, 1] = BRASS
                kit.c[-1][:, 2] = 0.55
    elif chunk["id"] in ("west_outer", "east_outer", "front"):
        # Iron decks: big riveted plates instead of stone.
        r = rng(seed)
        lo, hi = poly.min(0), poly.max(0)
        rows = max(2, round((hi[1] - lo[1]) / 1.5))
        deep = (hi[1] - lo[1]) / rows
        for row in range(rows):
            x = lo[0] - (0.9 if row % 2 else 0.0)
            while x < hi[0]:
                box = [(x, lo[1] + row * deep), (x + 1.8, lo[1] + row * deep), (x + 1.8, lo[1] + (row + 1) * deep), (x, lo[1] + (row + 1) * deep)]
                cell = clip_to([np.array(p) for p in box], poly)
                x += 1.8
                if len(cell) < 3 or abs(area(cell)) < 0.06:
                    continue
                cell = ccw(cell)
                slab(kit, cell, y, 0.3, seed + row * 9 + int(x * 3), gap=0.022, bevel=0.03, tilt=0.0, chip=0.0, tint=r.uniform(0.45, 0.95))
                kit.c[-1][:, 1] = IRON
                middle = cell.mean(0)
                if abs(area(cell)) > 0.7:
                    for p in cell:
                        q = p + (middle - p) / np.linalg.norm(middle - p) * 0.2
                        ball(kit, (q[0], y + 0.005, q[1]), 0.045, IRON, 1.0, 7, (1, 0.6, 1))
    else:
        for k, cell in enumerate(flagstones(poly, 1.3 if y > 1 else 1.18, seed)):
            slab(kit, cell, y, 0.34, seed + k, chip=0.3, tilt=0.007)
    edges(kit, chunk, index)
    for k in range(len(poly)):
        a, b = poly[k], poly[(k + 1) % len(poly)]
        near = neighbour(a, b, chunk)
        low = near is not None and near >= y - 0.01
        wall(kit, a, b, y - 0.3, -1.2, 1000 + index * 40 + k, course=0.62 if low else 0.5, length=1.7 if low else 1.15, step=0.55 if low else 0.36, chips=1, out=-0.05 if low else 0.0)
    cliff(kit, poly, -1.1, DEEP, 50 + index, taper=0.86, spacing=0.45, rise=0.4, lumps=0.25)


def cover(kit, data):
    w, h, d = data["size"]
    at = np.array([data["x"], data["y"], data["z"]])
    spin = turn(data["yaw"])
    put = lambda p: at + spin @ np.asarray(p, float)
    if data["id"] == "anvil":
        brick(kit, put([0, 0.10, 0]), (2.05, 0.24, 1.4), IRON, 0.35, spin, 0.05, 1, 0.3)
        brick(kit, put([0, 0.37, 0]), (1.45, 0.4, 1.0), IRON, 0.45, spin, 0.09, 2, 0.3)
        brick(kit, put([-0.05, h - 0.2, 0]), (2.3, 0.4, 1.42), IRON, 1.0, spin, 0.05, 3, 0.25)
        kit.uv[-1][:, 0] = np.maximum(kit.uv[-1][:, 0], 0.35)
        horn = [put([1.0, h - 0.19, 0]), put([1.25, h - 0.18, 0]), put([1.5, h - 0.15, 0]), put([1.72, h - 0.09, 0])]
        tube(kit, horn, [0.5, 0.4, 0.24, 0.07], 14, ink(IRON, 0.95), (0.4, 0), squash=0.42)
        for x in (-0.8, 0.8):
            for z in (-0.5, 0.5):
                ball(kit, put([x * 1.12, 0.22, z * 1.14]), 0.06, BRASS, 0.7, 8)
    elif data["id"] == "crate":
        for row in range(4):
            for z in (-1, 1):
                brick(kit, put([0, h * (row + 0.5) / 4, z * (d / 2 - 0.06)]), (w - 0.04, h / 4 - 0.02, 0.1), WOOD, 0.35 + 0.13 * row, spin, 0.02, row + 3, 0.5)
            for x in (-1, 1):
                brick(kit, put([x * (w / 2 - 0.06), h * (row + 0.5) / 4, 0]), (0.1, h / 4 - 0.02, d - 0.16), WOOD, 0.75 - 0.13 * row, spin, 0.02, row + 13, 0.5)
        for k in range(5):
            brick(kit, put([(k - 2) * w / 5, h - 0.03, 0]), (w / 5 - 0.02, 0.07, d - 0.02), WOOD, 0.4 + 0.1 * (k % 3), spin, 0.02, k + 23, 0.5)
        for x in (-1, 1):
            for z in (-1, 1):
                brick(kit, put([x * (w / 2 - 0.06), h / 2, z * (d / 2 - 0.06)]), (0.17, h + 0.02, 0.17), IRON, 0.8, spin, 0.03, 33, 0.6)
                ball(kit, put([x * (w / 2 - 0.02), h - 0.12, z * (d / 2 + 0.02)]), 0.05, BRASS, 0.8, 8)
    else:
        for row in range(3):
            along = row % 2 == 0
            for k in range(3):
                size = (w / 3 - 0.03, h / 3 - 0.02, d) if along else (w, h / 3 - 0.02, d / 3 - 0.03)
                spot = [(k - 1) * w / 3, h * (row + 0.5) / 3, 0] if along else [0, h * (row + 0.5) / 3, (k - 1) * d / 3]
                brick(kit, put(spot), size, BRASS if (k + row) % 3 else COPPER, 0.4 + 0.12 * k, spin, 0.06, row * 3 + k, 0.4)


def kerb(kit, data):
    """A knee-high riveted iron lip with a brass cap."""
    w, h, d = data["size"]
    long, across = max(w, d), min(w, d)
    spin = turn(data["yaw"] + (math.pi / 2 if d > w else 0))
    at = np.array([data["x"], data["y"], data["z"]])
    count = round(long / 0.8)
    for k in range(count):
        x = (k + 0.5) * long / count - long / 2
        brick(kit, at + spin @ np.array([x, h * 0.42, 0]), (long / count - 0.03, h * 0.86, across * 0.7), IRON, 0.5 + 0.3 * (k % 2), spin, 0.03, k, 0.6)
        for side in (-1, 1):
            ball(kit, at + spin @ np.array([x, h * 0.45, side * across * 0.37]), 0.05, BRASS, 0.8, 8)
    tube(kit, [at + spin @ np.array([x, h * 0.9, 0]) for x in np.linspace(-long / 2, long / 2, 6)], 0.085, 10, ink(BRASS, 0.6))
    for x in (-long / 2, long / 2):
        ball(kit, at + spin @ np.array([x, h * 0.92, 0]), 0.15, BRASS, 0.8, 14)


# ---------------------------------------------------------------- behind and around
def star(points, inner=0.45):
    return [np.array([math.sin(a), math.cos(a)]) * (1 if k % 2 == 0 else inner) for k, a in enumerate(np.linspace(0, TAU, points * 2, endpoint=False))]


def heart():
    out = []
    for a in np.linspace(0, TAU, 26, endpoint=False):
        out.append(np.array([16 * math.sin(a) ** 3, 13 * math.cos(a) - 5 * math.cos(2 * a) - 2 * math.cos(3 * a) - math.cos(4 * a)]) / 17)
    return out


def mould(kit, at, shape, size, tone, spin):
    """A toy cast in a sand tray, still glowing."""
    at = np.asarray(at, float)
    brick(kit, at, (size * 2.7, size * 2.7, 0.3), IRON, 0.6, spin, 0.08, 3, 0.8)
    ring = np.array(shape) * size
    if area(ring) < 0:
        ring = ring[::-1]
    for z, scale, stuff in ((0.17, 1.12, BRASS), (0.22, 1.0, HOT)):
        flat = np.array([[p[0] * scale, p[1] * scale, z] for p in ring] + [[0, 0, z]])
        back = flat.copy()
        back[:, 2] -= 0.1
        n = len(ring)
        f = [(i, (i + 1) % n, n) for i in range(n)] + [t for i in range(n) for t in ((i, i + n + 1, (i + 1) % n), ((i + 1) % n, i + n + 1, (i + 1) % n + n + 1))]
        v = np.vstack([flat, back]) @ np.asarray(spin).T + at
        kit.add(v, f, ink(stuff, tone))


def dragon():
    kit = Kit()
    z = -11.0
    v, f = parts.blob([
        (0, 3.2, z - 0.3, 3.2, 2.7, 1.7), (0, 2.2, z + 0.5, 2.7, 1.9, 1.5), (0, 3.05, z + 1.1, 1.45, 0.75, 1.2),
        (-2.2, 1.6, z + 0.2, 1.4, 1.3, 1.1), (2.2, 1.6, z + 0.2, 1.4, 1.3, 1.1), (0, 0.2, z + 0.2, 2.6, 1.1, 1.3),
        (-1.62, 4.35, z + 0.4, 0.95, 0.85, 0.85), (1.62, 4.35, z + 0.4, 0.95, 0.85, 0.85),
    ], 0.16, 0.5, 4)
    kit.add(v, f, ink(COPPER, 0.55))
    # The mouth is the furnace: a round door frame, a hot throat and blunt teeth.
    mouth = np.array([0, 1.25, z + 2.12])
    flat = turn(0, math.pi / 2)
    turned(kit, [(1.5, -0.25), (1.5, 0.0), (0.0, 0.0)], mouth - [0, 0, 0.02], HOT, 0.12, 32, flat)
    hoop(kit, mouth + [0, 0, 0.05], 1.6, 0.24, BRASS, 0.55, np.eye(3), 40, 12)
    hoop(kit, mouth + [0, 0, 0.12], 1.93, 0.13, IRON, 0.7, np.eye(3), 40, 8)
    for a in np.linspace(0, TAU, 12, endpoint=False):
        ball(kit, mouth + [math.cos(a) * 1.93, math.sin(a) * 1.93, 0.24], 0.085, BRASS, 0.8, 8)
    for x, side in ((-0.8, 1), (0.8, 1), (-0.27, -1), (0.27, -1)):
        root = math.sqrt(1.55**2 - x * x) * side
        tip = root - side * 0.62
        tube(kit, [mouth + [x, root, 0.12], mouth + [x, (root + tip) / 2, 0.15], mouth + [x, tip, 0.12]], [0.24, 0.23, 0.14], 12, (1, BRASS, 1.0), (0.5, 0))
    for side in (-1, 1):
        hoop(kit, (side * 0.62, 3.2, z + 2.18), 0.2, 0.085, BRASS, 0.6, turn(side * 0.25), 18, 8)
        ball(kit, (side * 0.62, 3.2, z + 2.08), 0.17, HOT, 0.15, 10)
        eye = np.array([side * 1.62, 3.95, z + 0.95])
        ball(kit, eye, 0.6, HOT, 1.0, 20)
        ball(kit, eye + [0, -0.12, 0.5], 0.2, IRON, 0.0, 12, (0.55, 1.35, 0.7))
        brow = [eye + [side * x, y, d] for x, y, d in ((-0.7, 0.98, 0.35), (-0.2, 1.05, 0.45), (0.4, 0.88, 0.35), (0.95, 0.5, 0.05))]
        tube(kit, brow, [0.13, 0.2, 0.2, 0.09], 10, ink(COPPER, 0.8))
        horn = [np.array([side * x, y, z + d]) for x, y, d in ((2.1, 5.0, 0.0), (2.7, 5.7, -0.1), (3.4, 6.1, -0.1), (4.1, 6.2, 0.1), (4.6, 6.6, 0.3))]
        tube(kit, horn, [0.5, 0.42, 0.33, 0.21, 0.04], 14, ink(BRASS, 0.65))
        for k in range(3):
            root = np.array([side * 3.1, 3.1 - k * 0.85, z + 0.1])
            tube(kit, [root, root + [side * 0.8, 0.3, -0.05], root + [side * 1.5, 0.75 - 0.1 * k, -0.2]], [0.38, 0.26, 0.03], 10, ink(COPPER, 0.35), squash=0.45)
        for k in range(4):
            ball(kit, (side * (0.95 + 0.42 * k), 5.35 - 0.12 * k * k, z + 0.75 - 0.1 * k), 0.08, BRASS, 0.8, 8)
    for k in range(5):
        y = 4.1 + k * 0.42
        brick(kit, (0, y, z + 1.3 - 0.33 * k), (0.55 - 0.05 * k, 0.36, 0.5), BRASS, 0.5, turn(0, -0.5 - 0.1 * k), 0.12, 60 + k, 0.4)
    v, f, c, uv = kit.arrays()
    big = Kit()
    big.add((v - [0, 0, z]) * 1.4 + [0, 0, z], f, c, uv)
    return big


def dragon_lid():
    """Closed at rest. Turns back about x to open."""
    kit = Kit()
    n, m = 10, 20
    axis = turn(0, 1.12)
    v = [axis @ (np.array([math.sin(p) * math.cos(a), math.cos(p), math.sin(p) * math.sin(a)]) * 0.94) for p in np.linspace(0, math.pi * 0.52, n) for a in np.linspace(0, TAU, m, endpoint=False)]
    f = [t for k in range(n - 1) for i in range(m) for t in ((k * m + i, k * m + (i + 1) % m, (k + 1) * m + (i + 1) % m), (k * m + i, (k + 1) * m + (i + 1) % m, (k + 1) * m + i))]
    kit.add(v, f, ink(COPPER, 0.75))
    rim = [axis @ np.array([math.cos(a) * 0.94, -0.05, math.sin(a) * 0.94]) for a in np.linspace(0, TAU, 25)]
    tube(kit, rim, 0.075, 7, ink(BRASS, 0.6), caps=False)
    return kit


def scenery():
    kit = Kit()
    # The hammer's frame: legs behind the catwalk, an arm reaching over, a steam cylinder.
    for x in (-6.9, 6.9):
        parts.spire(kit, x, -8.9, -0.4, 0.95, 70 + int(x), bottom=-3.0, sides=9, taper=0.8)
        brick(kit, (x, 4.2, -8.8), (0.62, 9.4, 0.62), IRON, 0.6, None, 0.07, 5, 1.2)
        for y in (0.4, 2.6, 4.8, 7.0):
            brick(kit, (x, y, -8.8), (0.82, 0.24, 0.82), BRASS, 0.5, None, 0.05, 6, 0.6)
    brick(kit, (0, 8.9, -8.8), (14.6, 0.7, 0.8), IRON, 0.7, None, 0.08, 7, 1.5)
    brick(kit, (0, 9.6, -4.8), (0.8, 0.7, 8.8), IRON, 0.6, None, 0.08, 8, 1.5)
    turned(kit, [(0.0, 8.2), (0.62, 8.2), (0.7, 8.35), (0.7, 8.6), (0.6, 8.7), (0.6, 10.4), (0.7, 10.5), (0.7, 10.8), (0.0, 10.9)], (0, 0, LAYOUT["hammer"]["z"]), COPPER, 0.6)
    # Toys fresh from the mould, cooling on ledges either side of the dragon.
    for x, shape, size, tone in ((-12.4, star(5), 0.95, 0.5), (12.6, heart(), 0.95, 0.4)):
        parts.spire(kit, x, -9.6, 1.1, 1.7, 90 + int(x), bottom=-3.0, taper=0.8)
        mould(kit, (x, 2.55, -9.3), shape, size, tone, turn(-0.12 * np.sign(x), -0.22))
    # Rock teeth in the lake.
    for x, z, top, r, s in ((-13.4, -4.6, 1.9, 1.5, 21), (-14.6, 1.4, 0.3, 1.3, 22), (13.6, -3.6, 2.6, 1.6, 23), (14.4, 2.4, 0.2, 1.3, 24), (-12.2, 7.6, -0.7, 1.0, 25), (12.8, 7.9, -0.8, 1.1, 26), (-8.2, 9.6, -0.9, 0.9, 27), (4.2, 10.4, -1.0, 0.8, 28)):
        parts.spire(kit, x, z, top, r, s, bottom=-3.4, taper=1.45)
    # Oil lamps on the outer teeth.
    for x, y, z in ((-13.4, 1.9, -4.5), (13.6, 2.6, -3.5)):
        tube(kit, [(x, y - 0.2, z), (x, y + 1.7, z)], 0.07, 8, ink(IRON, 0.6))
        ball(kit, (x, y + 1.95, z), 0.32, HOT, 0.95, 14)
        turned(kit, [(0.36, 2.02), (0.40, 2.1), (0.1, 2.4), (0.0, 2.42)], (x, y + 0.05, z), BRASS, 0.6, 14)
        turned(kit, [(0.0, 1.62), (0.26, 1.64), (0.22, 1.78)], (x, y, z), BRASS, 0.6, 14)
    return kit


def pipes():
    kit = Kit()
    for side in (-1, 1):
        pipe(kit, [(side * 2.9, 0.6, -10.4), (side * 5.0, 0.6, -10.1), (side * 5.0, 1.5, -8.2), (side * 8.6, 1.5, -8.0), (side * 8.6, 3.2, -8.0), (side * 11.8, 3.2, -8.8), (side * 11.8, 7.5, -10.5)], 0.27)
        pipe(kit, [(side * 4.6, 4.6, -11.4), (side * 6.8, 5.4, -12.0), (side * 9.0, 5.4, -12.6), (side * 9.0, 9.0, -13.0)], 0.36, tone=0.4)
        gauge = np.array([side * 8.6, 3.75, -7.75])
        ball(kit, gauge, 0.36, BRASS, 0.6, 16, (1, 1, 0.45))
        ball(kit, gauge + [0, 0, 0.09], 0.28, HOT, 0.9, 16, (1, 1, 0.35))
        tube(kit, [gauge + [0, 0, 0.2], gauge + [side * 0.16, 0.14, 0.2]], 0.025, 5, ink(IRON, 0.0))
    return kit


def cavern():
    """The inside of the volcano, with two slow lava falls."""
    kit = Kit()
    rows, cols = 30, 150
    v, stuff, tone = [], [], []
    for j in range(rows):
        y = -4 + 20.0 * j / (rows - 1)
        for i in range(cols):
            a = math.pi * (-0.10 + 1.20 * i / (cols - 1))
            grow = 1 + 0.10 * math.sin(j * 0.45) - 0.0009 * j * j
            v.append([math.cos(a) * 21.5 * grow, y, -3.0 - math.sin(a) * 15.5 * grow])
    v = np.array(v)
    near, far = cells(v * np.array([1, 0.6, 1]), 0.28, 5)
    push = (0.5 - near) * 2.6 + noise(v, 0.9, 3) * 0.6 - smooth(0.14, 0.0, far - near) * 0.7
    middle = np.array([0, 0, -3.0])
    away = v - middle
    away[:, 1] = 0
    away /= np.linalg.norm(away, axis=1, keepdims=True)
    v -= away * push[:, None]
    f = [t for j in range(rows - 1) for i in range(cols - 1) for t in ((j * cols + i, (j + 1) * cols + i, j * cols + i + 1), (j * cols + i + 1, (j + 1) * cols + i, (j + 1) * cols + i + 1))]
    kit.add(v, f, (0.55, 0, 0.1), (0.1, 0))
    for x, w, s in ((-11.6, 1.5, 1), (12.4, 1.2, 2)):
        r = rng(s)
        z = -3.0 - math.sqrt(max(0.0, 1 - (x / 21.5) ** 2)) * 15.5 + 3.6
        path = np.array([[x + 0.25 * math.sin(y * 1.1 + s), y, z + 0.5 * math.cos(y * 0.5)] for y in np.linspace(11, -3, 24)])
        tube(kit, path, w * 0.62 + 0.14 * np.sin(np.arange(24) * 1.3 + s), 14, ink(HOT, 0.30), squash=0.4)
    return kit


# ---------------------------------------------------------------- small and moving things
def grate():
    kit = Kit()
    turned(kit, [(0.0, 0.03), (0.92, 0.03), (0.94, 0.0)][::-1], (0, 0, 0), HOT, 0.7, 28)
    turned(kit, [(0.86, 0.02), (0.88, 0.075), (0.95, 0.09), (1.03, 0.075), (1.07, 0.0)][::-1], (0, 0, 0), IRON, 0.8, 32)
    for x in np.linspace(-0.7, 0.7, 7):
        half = math.sqrt(0.9**2 - x * x)
        brick(kit, (x, 0.055, 0), (0.095, 0.05, half * 2), IRON, 0.55, None, 0.02, 3, 1.0)
    brick(kit, (0, 0.062, 0), (1.76, 0.05, 0.11), IRON, 0.7, None, 0.02, 4, 1.0)
    for a in np.linspace(0, TAU, 8, endpoint=False):
        ball(kit, (math.cos(a) * 0.96, 0.085, math.sin(a) * 0.96), 0.045, BRASS, 0.8, 7)
    return kit


def hammer():
    kit = Kit()
    brick(kit, (0, 0.16, 0), (2.05, 0.32, 1.5), IRON, 1.0, None, 0.07, 1, 0.3)
    kit.uv[-1][:, 0] = np.maximum(kit.uv[-1][:, 0], 0.4)
    brick(kit, (0, 0.72, 0), (1.8, 0.95, 1.32), COPPER, 0.55, None, 0.14, 2, 0.3)
    brick(kit, (0, 1.18, 0), (1.98, 0.2, 1.48), BRASS, 0.6, None, 0.06, 3, 0.4)
    # A paw print on the front, like the crest on everything the toymaker makes.
    for x, y, r in ((0, 0.62, 0.21), (-0.27, 0.84, 0.095), (-0.1, 0.97, 0.1), (0.1, 0.97, 0.1), (0.27, 0.84, 0.095)):
        ball(kit, (x, y, 0.655), r, BRASS, 0.9, 14, (1, 0.9, 0.35))
    turned(kit, [(0.55, 1.26), (0.55, 1.42), (0.36, 1.5), (0.27, 1.6), (0.27, 9.0)][::-1][::-1], (0, 0, 0), IRON, 0.95, 20)
    for y in (2.2, 3.4, 4.6):
        turned(kit, [(0.27, y - 0.07), (0.34, y - 0.05), (0.34, y + 0.05), (0.27, y + 0.07)], (0, 0, 0), BRASS, 0.7, 20)
    for x in (-0.72, 0.72):
        ball(kit, (x, 0.72, 0.64), 0.075, BRASS, 0.8, 9)
        ball(kit, (x, 0.4, 0.64), 0.075, BRASS, 0.8, 9)
        ball(kit, (x, 1.02, 0.64), 0.075, BRASS, 0.8, 9)
    return kit


def bellows():
    base, bag, arm = Kit(), Kit(), Kit()
    brick(base, (0, 0.12, -0.2), (1.35, 0.24, 1.15), WOOD, 0.4, None, 0.05, 1, 0.4)
    for x in (-0.6, 0.6):
        brick(base, (x, 0.14, -0.2), (0.12, 0.29, 1.2), IRON, 0.8, None, 0.03, 2, 0.6)
    brick(base, (0, 0.4, 0.22), (0.3, 0.5, 0.2), IRON, 0.7, None, 0.05, 3, 0.4)
    turned(base, [(0.0, -0.2), (0.12, -0.2), (0.12, 0.2), (0.0, 0.2)], (0, 0.55, 0.22), BRASS, 0.8, 14, turn(0, math.pi / 2))
    pipe(base, [(0, 0.25, -0.7), (0, 0.25, -1.15), (0, -0.7, -1.25)], 0.13)
    fold = [(0.0, 0.0)]
    for k in range(4):
        fold += [(0.50, 0.02 + k * 0.19), (0.60, 0.11 + k * 0.19), (0.50, 0.19 + k * 0.19)]
    turned(bag, fold + [(0.52, 0.82), (0.52, 0.9), (0.0, 0.93)], (0, 0, -0.3), WOOD, 0.85, 24)
    bag.c[-1][:, 2] = np.where(np.arange(len(bag.c[-1])) // 24 % 3 == 2, 1.0, 0.55)
    turned(bag, [(0.54, 0.80), (0.56, 0.84), (0.56, 0.90), (0.5, 0.94), (0.0, 0.95)], (0, 0, -0.3), BRASS, 0.7, 24)
    tube(arm, [(0, -0.1, 0.35), (0, 0.6, 0.35), (0, 1.12, 0.35)], [0.08, 0.065, 0.06], 10, ink(IRON, 0.95))
    ball(arm, (0, 1.24, 0.35), 0.2, COPPER, 1.0, 18)
    hoop(arm, (0, 1.05, 0.35), 0.075, 0.035, BRASS, 0.8, turn(0, math.pi / 2), 14, 6)
    return {"bellows_base": base, "bellows_bag": bag, "bellows_arm": arm}


def barrel():
    kit = Kit()
    line = [(0.0, 0.03), (0.28, 0.03), (0.28, 0.0), (0.31, 0.0), (0.355, 0.2), (0.38, 0.47), (0.355, 0.74), (0.31, 0.94), (0.28, 0.94), (0.28, 0.9), (0.0, 0.9)]
    turned(kit, line, (0, 0, 0), WOOD, 0.5, 30)
    a = np.tile(np.arange(30), len(line))
    kit.c[-1][:, 2] = 0.3 + 0.5 * ((a // 3 * 7) % 5) / 5
    for y, r in ((0.16, 0.355), (0.34, 0.382), (0.60, 0.382), (0.78, 0.355)):
        turned(kit, [(r - 0.01, y - 0.045), (r + 0.012, y - 0.04), (r + 0.012, y + 0.04), (r - 0.01, y + 0.045)], (0, 0, 0), BRASS if y in (0.34, 0.60) else IRON, 0.75, 30)
    return kit


def coal():
    kit = Kit()
    v, f = parts.blob([(0, 0, 0, 0.36, 0.34, 0.35)], 0.05, 0.6, 1)
    near, far = cells(v, 4.2, 9)
    way = v / np.linalg.norm(v, axis=1, keepdims=True)
    v = way * (0.36 + (0.4 - near)[:, None] * 0.10)
    seam = smooth(0.13, 0.02, far - near)
    c = np.stack([np.ones(len(v)), np.where(seam > 0.45, 1.0, 0.0), np.where(seam > 0.45, 0.35, 0.05)], -1)
    kit.add(v, f)
    kit.c[-1] = c
    return kit


def crust():
    kit = Kit()
    ring = np.array([[math.cos(a) * r, math.sin(a) * r] for a, r in zip(np.linspace(0, TAU, 11, endpoint=False), (1.0, 0.9, 1.02, 0.94, 0.88, 1.0, 0.95, 1.03, 0.9, 0.97, 0.93))])
    for k, cell in enumerate(flagstones(ring, 0.78, 5)):
        slab(kit, cell, 0.0, 0.3, 80 + k, gap=0.02, chip=0.6, tilt=0.03)
    turned(kit, [(0.0, -0.3), (0.72, -0.28), (0.8, -0.2), (0.0, -0.17)], (0, 0, 0), HOT, 0.55, 20)
    return kit


def gear():
    kit = Kit()
    teeth = 14
    turned(kit, [(0.72, -0.1), (1.0, -0.1), (1.0, 0.1), (0.72, 0.1), (0.72, -0.1)], (0, 0, 0), BRASS, 0.4, 42, turn(0, math.pi / 2))
    for k in range(teeth):
        a = TAU * k / teeth
        brick(kit, (math.cos(a) * 1.08, math.sin(a) * 1.08, 0), (0.24, 0.22, 0.2), BRASS, 0.45, turn(0, 0, a), 0.03, k, 0.6)
    for k in range(5):
        a = TAU * k / 5
        brick(kit, (math.cos(a) * 0.42, math.sin(a) * 0.42, 0), (0.7, 0.14, 0.12), IRON, 0.7, turn(0, 0, a), 0.03, k, 0.6)
    ball(kit, (0, 0, 0), 0.2, COPPER, 0.7, 14, (1, 1, 0.8))
    return kit


def shade(kits, solids):
    tree = tree_of(solids)
    for kit in kits:
        v, f, c, uv = kit.arrays()
        ao = ambient(v, vertex_normals(v, f), tree, 7 if FAST else 16)
        kit.v, kit.f, kit.uv = [v], [f], [uv]
        kit.c = [np.stack([np.minimum(np.maximum(ao, 0.12), c[:, 0]), c[:, 1], c[:, 2]], -1)]


def main():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    floors = {}
    for i, chunk in enumerate(LAYOUT["chunks"]):
        kit = floors[chunk["id"]] = Kit()
        floor(kit, chunk, i)
        for data in LAYOUT["blocks"]:
            if data["chunk"] == chunk["id"]:
                cover(kit, data)
        for data in LAYOUT["rails"]:
            if data["chunk"] == chunk["id"]:
                kerb(kit, data)
    portholes = [("west", (-5.85, 1.35, 1.2), 0.42, -0.1), ("east", (6.0, 1.45, 0.86), 0.42, -0.1), ("west_outer", (-8.8, 1.2, 1.18), 0.36, 0.1), ("east_outer", (9.1, 1.9, 0.28), 0.4, 0.3), ("core", (-3.85, 0.42, 1.95), 0.0, 0.0)]
    for name, at, r, yaw in portholes:
        if r:
            porthole(floors[name], at, r, yaw)
    say("floors")
    back = {"scenery": scenery(), "pipes": pipes(), "dragon": dragon()}
    say("scenery")
    solid = list(floors.values())
    shade(solid + list(back.values()), solid + list(back.values()))
    say("shaded")
    small = {"grate": grate(), "hammer": hammer(), "barrel": barrel(), "coal": coal(), "crust": crust(), "gear": gear(), "dragon_lid": dragon_lid(), **bellows()}
    for name, kit in small.items():
        if name not in ("grate", "coal", "dragon_lid"):
            shade([kit], [kit])
    objects = [to_object(name, kit) for name, kit in {**floors, **back, **small}.items()]
    objects.append(to_object("cavern", cavern(), 60))
    total = 0
    for obj in objects:
        total += len(obj.data.polygons)
        if len(obj.data.polygons) > 9000:
            print("  %-22s %7d triangles" % (obj.name, len(obj.data.polygons)))
    say("triangles", total)
    export(OUT + "/meshes/ember.glb", objects)
    say("done")


if __name__ == "__main__":
    main()
