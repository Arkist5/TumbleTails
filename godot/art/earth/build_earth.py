"""Models Rumblestone Rise from levels/earth/rumble_layout.json.
Run: blender -b --factory-startup -P godot/art/earth/build_earth.py -- godot/levels/earth [fast]
Writes meshes/earth.glb: six columns, their plants, the stone giant, and the country round the mountain.

Stone vertex colour: r open to the sky, g moss, b tone. UV.x worn edge, UV.y what it is: 0 rock, 0.5 crystal, 1 moss lip."""
import json
import math
import os
import sys
import time

import bpy
import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, "../arena"))
from kit import *  # noqa: F403
import ruins_parts as parts

OUT = sys.argv[sys.argv.index("--") + 1]
FAST = "fast" in sys.argv
LAYOUT = json.load(open(OUT + "/rumble_layout.json"))
R = LAYOUT["radius"]
WIDE = R * math.sqrt(3)
DEEP = -12.0
VARIANTS = 6
STARTED = time.time()
CRYSTAL = 0.5
LIP = 1.0

GREEN = np.array([[0.16, 0.36, 0.08], [0.24, 0.46, 0.10], [0.11, 0.29, 0.09], [0.33, 0.52, 0.12]])
PINE = np.array([[0.06, 0.20, 0.09], [0.09, 0.27, 0.10], [0.15, 0.34, 0.11]])
BLOSSOM = np.array([[0.95, 0.72, 0.74], [0.98, 0.86, 0.84], [0.90, 0.56, 0.62], [1.0, 0.93, 0.90]])
PETALS = [(1.0, 0.94, 0.86), (1.0, 0.78, 0.20), (0.95, 0.52, 0.60), (0.70, 0.60, 0.95)]


def say(*words):
    print("[%5.1fs]" % (time.time() - STARTED), *words, flush=True)


def hex_ring(radius, per=6, round_by=0.12):
    """Outline of a hexagon with a corner at the back, its corners softly rounded."""
    corners = np.array([[math.sin(TAU * i / 6), -math.cos(TAU * i / 6)] for i in range(6)]) * radius
    out = []
    for i in range(6):
        a, b = corners[i], corners[(i + 1) % 6]
        for t in np.linspace(round_by, 1 - round_by, per):
            out.append(a + (b - a) * t)
    return ccw(np.array(out))


def loft(kit, rings, colour, uv_x, uv_y, cap=None):
    """Joins rings of the same length from the top down."""
    m = len(rings[0])
    v = np.vstack(rings)
    wear = np.concatenate([np.full(m, w) for w in uv_x])
    faces = []
    for k in range(len(rings) - 1):
        for i in range(m):
            j = (i + 1) % m
            a, b, c, d = k * m + i, k * m + j, (k + 1) * m + j, (k + 1) * m + i
            faces += [(a, b, c), (a, c, d)] if (i + k) % 2 else [(a, b, d), (b, c, d)]
    if cap is not None:
        v = np.vstack([v, [cap]])
        wear = np.append(wear, 0.0)
        faces += [((i + 1) % m, i, len(v) - 1) for i in range(m)]
    kit.add(v, faces, colour, np.stack([wear, np.full(len(v), uv_y)], -1))


def drum(kit, top, bottom, radius, seed, step=0.42, per=6, cap=False):
    """One joint of a basalt column: flat faces, a rounded rim, a few chips and the odd flute."""
    r = rng(seed)
    ring = hex_ring(radius, per)
    away = ring / np.linalg.norm(ring, axis=1, keepdims=True)
    shift = r.normal(0, 0.012, 2)
    tone = r.uniform()
    count = max(1, int((top - bottom) / step))
    levels = [(top, 0.13, 0.5), (top - 0.03, 0.05, 1.0), (top - 0.1, 0.0, 0.9)]
    levels += [(top - 0.1 - (top - bottom - 0.2) * k / (count + 1), 0.0, 0.0) for k in range(1, count + 1)]
    levels += [(bottom + 0.1, 0.0, 0.5), (bottom + 0.03, 0.05, 0.6), (bottom, 0.14, 0.0)]
    rings, wears = [], []
    for y, inset, wear in levels:
        p = np.stack([ring[:, 0], np.full(len(ring), y), ring[:, 1]], -1)
        bump = noise(p, 1.1, seed) * 0.035 + noise(p * [1, 0.35, 1], 3.4, seed + 1) * 0.02
        near, _ = cells(p, 0.8, seed)
        chip = smooth(0.34, 0.1, near) * 0.12
        out = bump - chip - inset
        p[:, 0] += away[:, 0] * np.minimum(out, 0.015) + shift[0]
        p[:, 2] += away[:, 1] * np.minimum(out, 0.015) + shift[1]
        rings.append(p)
        wears.append(wear)
    loft(kit, rings, (1, 0, tone), wears, 0.0, [0, top, 0] if cap else None)


def crystal(kit, at, way, length, girth, seed, uv_y=CRYSTAL):
    way = np.asarray(way, float) / np.linalg.norm(way)
    side = np.cross(way, [0.31, 0.77, 0.55])
    side /= np.linalg.norm(side)
    up = np.cross(side, way)
    v = []
    for t, g in ((-0.15, 0.8), (0.72, 1.0)):
        for i in range(6):
            a = TAU * i / 6 + seed
            v.append(np.asarray(at) + way * length * t + (side * math.cos(a) + up * math.sin(a)) * girth * g)
    v.append(np.asarray(at) + way * length)
    f = []
    for i in range(6):
        j = (i + 1) % 6
        # Each face has its own corners, so the facets stay sharp.
        f += [(i, j, 6 + j), (i, 6 + j, 6 + i), (6 + i, 6 + j, 12)]
    v = np.array(v)
    sharp = np.array([v[k] for tri in f for k in tri])
    kit.add(sharp, np.arange(len(sharp)).reshape(-1, 3)[:, ::-1] if np.dot(np.cross(v[f[0][1]] - v[f[0][0]], v[f[0][2]] - v[f[0][0]]), v[f[0][0]] - np.asarray(at) - way * np.dot(v[f[0][0]] - np.asarray(at), way)) < 0 else np.arange(len(sharp)).reshape(-1, 3), (1, 0, 0.5), (0, uv_y))
    share = np.array([0.35 + 0.65 * max(0.0, np.dot(p - np.asarray(at), way) / length) for p in sharp])
    kit.c[-1][:, 0] = share


def cluster(kit, face, y, seed, size=1.0):
    """Crystals that have grown out of a crack in one side."""
    r = rng(seed)
    a = TAU * (face + 0.5) / 6
    out = np.array([math.sin(a), 0, -math.cos(a)])
    side = np.array([-out[2], 0, out[0]])
    middle = out * (WIDE / 2 - 0.1) + side * r.uniform(-0.45, 0.45) + np.array([0, y, 0])
    for k in range(int(r.integers(4, 7))):
        spot = middle + side * r.normal(0, 0.17) * size + np.array([0, r.normal(0, 0.13), 0]) * size
        way = out * 0.75 + side * r.normal(0, 0.45) + np.array([0, r.uniform(0.2, 1.0), 0])
        crystal(kit, spot, way, r.uniform(0.28, 0.55) * size, r.uniform(0.05, 0.095) * size, r.uniform(0, 1))


def moss_lip(kit, seed):
    """Thick moss rolled over the edge of the top, hanging lower in some places than others."""
    r = rng(seed)
    ring = hex_ring(R, 11, 0.05)
    m = len(ring)
    away = ring / np.linalg.norm(ring, axis=1, keepdims=True)
    flat = np.stack([ring[:, 0], np.full(m, seed * 3.1), ring[:, 1]], -1)
    lush = smooth(-0.35, 0.5, fbm(flat, 0.8, 3, seed))
    hang = 0.07 + 0.42 * lush ** 2 + 0.12 * np.abs(noise(flat, 4.5, seed + 2)) * lush
    wide = 0.13 + 0.24 * lush + 0.07 * noise(flat, 3.0, seed + 3)
    rows = []
    for inset, y in ((1.0, 0.004), (0.72, 0.022), (0.35, 0.034), (0.08, 0.022)):
        q = ring - away * (wide * inset + 0.03)[:, None]
        rows.append(np.stack([q[:, 0], np.full(m, y) + 0.008 * noise(flat, 6, seed + int(inset * 10)), q[:, 1]], -1))
    for share in (0.12, 0.55, 1.0):
        q = ring - away * (0.012 + 0.05 * share)
        rows.append(np.stack([q[:, 0], -hang * share, q[:, 1]], -1))
    loft(kit, rows, (1, 1, r.uniform()), [0] * len(rows), LIP)


def tuft(kit, at, seed, tall=1.0):
    r = rng(seed)
    for k in range(6):
        a = r.uniform(0, TAU)
        out = np.array([math.cos(a), 0, math.sin(a)])
        side = np.array([-out[2], 0, out[0]])
        h = r.uniform(0.12, 0.25) * tall
        root = np.asarray(at) + out * r.uniform(0.0, 0.07)
        w = r.uniform(0.013, 0.02)
        lean = r.uniform(0.04, 0.11)
        base = GREEN[r.integers(len(GREEN))] * r.uniform(0.9, 1.35)
        v, c, uv = [], [], []
        for t in (0.0, 0.5):
            p = root + out * lean * t * t * 1.5 + np.array([0, h * t, 0])
            for s in (-1, 1):
                v.append(p + side * s * w * (1 - t * 0.5))
                c.append(base * (0.45 + 0.6 * t))
                uv.append((t * 0.6, k / 6))
        v.append(root + out * lean * 1.5 + np.array([0, h, 0]))
        c.append(base * 1.25)
        uv.append((1, k / 6))
        kit.add(v, [(0, 1, 3), (0, 3, 2), (2, 3, 4)])
        kit.c[-1], kit.uv[-1] = np.clip(np.array(c), 0, 1), np.array(uv)


def flower(kit, at, seed, colour):
    r = rng(seed)
    h = r.uniform(0.14, 0.26)
    at = np.asarray(at, float)
    tip = at + np.array([r.normal(0, 0.03), h, r.normal(0, 0.03)])
    side = np.array([0.008, 0, 0])
    kit.add([at - side, at + side, tip + side, tip - side], [(0, 1, 2), (0, 2, 3)], (0.2, 0.4, 0.1))
    kit.uv[-1] = np.array([(0, 0.5), (0, 0.5), (0.9, 0.5), (0.9, 0.5)])
    size = r.uniform(0.045, 0.07)
    v = [tip + [0, 0.012, 0]]
    c = [np.array([1.0, 0.72, 0.16])]
    for k in range(10):
        a = TAU * k / 10
        d = size * (1.0 if k % 2 == 0 else 0.45)
        v.append(tip + np.array([math.cos(a) * d, 0.018 if k % 2 == 0 else 0, math.sin(a) * d]))
        c.append(np.array(colour))
    kit.add(v, [(0, 1 + (k + 1) % 10, 1 + k) for k in range(10)])
    kit.c[-1], kit.uv[-1] = np.array(c), np.full((11, 2), (0.9, 0.5))


def column(number):
    stone, plants = Kit(), Kit()
    r = rng(40 + number)
    # The top is dead level, whatever is carved or grows on it.
    y = 0.0
    tall = [0.5, 0.62, 0.42, 0.56, 0.48, 0.6][number]
    drum(stone, y, y - tall, R - 0.035, 50 + number, per=7, cap=True)
    v = stone.v[-1]
    v[-1] = [0, 0.0, 0]
    y -= tall
    k = 0
    while y > DEEP:
        tall = r.uniform(0.75, 1.55)
        drum(stone, y, y - tall, R - r.uniform(0.045, 0.11), 100 * number + k)
        y -= tall
        k += 1
    for face in r.permutation(6)[:4]:
        cluster(stone, int(face), r.uniform(-3.0, -0.75), int(r.integers(1 << 30)), r.uniform(0.9, 1.45))
    moss_lip(stone, 7 + number)
    # Plants keep to the rim and to one or two corners, so feet stay easy to read.
    for k in range(26):
        a = r.uniform(0, TAU) if k < 12 else TAU * (number * 0.37 + r.normal(0, 0.055))
        limit = R * math.cos(math.pi / 6) / math.cos((a % (TAU / 6)) - math.pi / 6)
        d = limit - r.uniform(0.09, 0.42) ** 1.2
        spot = np.array([math.sin(a) * d, 0.0, -math.cos(a) * d])
        if k % 4 == 3:
            flower(plants, spot, int(r.integers(1 << 30)), PETALS[(number + k // 12) % len(PETALS)])
        else:
            tuft(plants, spot, int(r.integers(1 << 30)))
    for k in range(5):
        face = int(r.integers(6))
        a = TAU * (face + 0.5) / 6
        out = np.array([math.sin(a), 0, -math.cos(a)])
        side = np.array([-out[2], 0, out[0]])
        start = out * (WIDE / 2 - 0.02) + side * r.uniform(-0.7, 0.7)
        for _ in range(2):
            parts.vine(plants, start + side * r.normal(0, 0.12), (0, -1, 0), out, r.uniform(0.5, 1.7), int(r.integers(1 << 30)), 0.8, 0.15)
    return stone, plants


def shade(kit, solids, rays, reach=1.6, moss=True):
    v, f, c, uv = kit.arrays()
    n = vertex_normals(v, f)
    ao = ambient(v, n, tree_of(solids), 6 if FAST else rays, reach)
    c = c.copy()
    c[:, 0] = np.where(uv[:, 1] == CRYSTAL, c[:, 0], np.minimum(c[:, 0], ao))
    if moss:
        up = smooth(0.2, 0.8, n[:, 1])
        c[:, 1] = np.maximum(c[:, 1], np.clip(up * smooth(-0.3, 0.3, fbm(v, 0.5, 3, 12)) + 0.35 * smooth(0.1, 0.6, fbm(v, 0.7, 3, 5)), 0, 1))
    kit.v, kit.f, kit.c, kit.uv = [v], [f], [c], [uv]


def plain_shade(kit):
    """The far columns are too small on screen for baked shade: only their joints and mossy tops matter."""
    v, f, c, uv = kit.arrays()
    n = vertex_normals(v, f)
    c = c.copy()
    c[:, 0] = np.clip(0.8 + 0.25 * n[:, 1], 0.45, 1.0)
    c[:, 1] = smooth(0.4, 0.9, n[:, 1]) * 0.9
    kit.v, kit.f, kit.c, kit.uv = [v], [f], [c], [uv]


def stack(kit, x, z, top, bottom, radius, seed, tint=None):
    """A plain hexagonal column for the mountain and the far country."""
    r = rng(seed)
    before = len(kit.v)
    y, k = top, 0
    while y > bottom:
        tall = r.uniform(1.6, 3.6) * max(1.0, radius / R) ** 1.4
        drum(kit, y, y - tall, radius - r.uniform(0.02, 0.1) * radius / R, seed * 31 + k, step=9.0, per=2, cap=k == 0)
        y -= tall
        k += 1
    for part in range(before, len(kit.v)):
        kit.v[part] = kit.v[part] + [x, 0, z]


def mountain():
    """What the garden stands on: the same columns, shorter with every ring, down into the cloud."""
    kit = Kit()
    r = rng(12)
    for q in range(-7, 8):
        for s in range(-7, 8):
            ring = max(abs(q), abs(s), abs(q + s))
            if ring < 4 or ring > 7:
                continue
            x, z = WIDE * (q + s / 2), 1.5 * R * s - 0.6
            top = -6.0 - (ring - 4) * 2.6 - r.uniform(0, 1.8)
            if r.uniform() < 0.1 * (ring - 4):
                continue
            stack(kit, x, z, top, top - 9.0, R * 0.985, 500 + (q + 9) * 40 + s)
    return kit


def giant():
    """The mountain itself, asleep at the back of its garden with grass for hair."""
    stone, line, eyes, hair = Kit(), Kit(), Kit(), Kit()
    both = lambda x, *rest: [(x, *rest), (-x, *rest[:-1], -rest[-1]) if len(rest) == 7 else (-x, *rest)]
    shapes = [(0, 0.2, 0, 5.2, 4.4, 3.2), (0, -2.6, 0.1, 6.4, 3.6, 3.6), (0, 2.6, -0.3, 4.1, 2.6, 2.6)]
    shapes += [(0, -0.35, 3.0, 1.15, 0.85, 0.8)]
    shapes += both(2.2, 1.95, 2.35, 1.7, 0.5, 0.75, 0.0, 0.16)
    shapes += both(2.55, -0.75, 2.35, 1.5, 1.05, 0.95)
    shapes += both(3.6, 4.1, -0.2, 1.05, 1.35, 0.7, 0.0, -0.45)
    shapes += [(0, -2.1, 2.7, 2.3, 0.75, 0.8)]
    v, f = parts.blob(shapes, 0.16, 0.5, 4)
    n = vertex_normals(v, f)
    near, far = cells(v, 0.5, 3)
    v = v + n * ((0.45 - near) * 0.22 - smooth(0.12, 0.0, far - near) * 0.10 + fbm(v, 1.4, 3, 5) * 0.07)[:, None]
    wear = np.clip(0.3 + 0.8 * noise(v, 1.0, 9), 0, 1) * 0.6
    stone.add(v, f, (1, 0.05, 0.62), np.stack([wear, np.zeros(len(v))], -1))
    tree = BVHTree.FromPolygons(v.tolist(), f.tolist())
    # Shoulders: the crag the head grows out of, seen once the back rim has gone.
    crag = [(math.cos(TAU * k / 11) * r0 * 5.6, math.sin(TAU * k / 11) * r0 * 3.9 - 0.4) for k, r0 in enumerate(rng(8).uniform(0.88, 1.12, 11))]
    cliff(stone, np.array(crag), -2.9, -25.0, 9, taper=1.25, lumps=0.7, spacing=0.8, rise=0.8, inset=0.0, tint=0.6)
    stone.uv[-1][:, 1] = 0.0

    def on_face(x, y):
        hit = tree.ray_cast(Vector((x, y, 9)), Vector((0, 0, -1)))[0]
        return np.array(hit) if hit is not None else None

    def carve(points, thick):
        path = [p for p in (on_face(x, y) for x, y in points) if p is not None]
        taper = np.sin(np.linspace(0.3, math.pi - 0.3, len(path))) ** 0.5
        tube(line, np.array(path) + [0, 0, -thick * 0.1], thick * taper, 8, (0.12, 0, 0.1))

    for side in (-1, 1):
        carve([(side * 2.1 + 1.0 * math.cos(t), 1.05 - 0.42 * math.sin(t)) for t in np.linspace(0.05, math.pi - 0.05, 17)], 0.13)
        middle = on_face(side * 2.1, 0.85)
        # An eye behind each lid. The look opens them by stretching them upward.
        ball = Kit()
        lathe(ball, [(0.0, -0.62), (0.4, -0.5), (0.66, -0.24), (0.74, 0.0), (0.66, 0.24), (0.4, 0.5), (0.0, 0.62)], 22, (1, 0, 0.5))
        bv, bf, _, _ = ball.arrays()
        spot = np.array([side * 2.1, 0.85, middle[2] - 0.12])
        eyes.add(bv * [1.0, 1.0, 0.42] + spot, bf, (1, 0, 0.5))
        eyes.uv[-1] = np.stack([(bv[:, 0]) / 0.74, bv[:, 1] / 0.62], -1)
    carve([(x, -1.62 - 0.35 * math.cos(x * 1.1)) for x in np.linspace(-1.5, 1.5, 21)], 0.10)
    r = rng(5)
    for k in range(1500):
        d = r.normal(size=3)
        x, z = r.uniform(-4.4, 4.4), r.uniform(-2.6, 1.7)
        hit = tree.ray_cast(Vector((x, 12, z)), Vector((0, -1, 0)))
        if hit[0] is None or hit[0][1] < 3.1 + 0.25 * max(z, 0) or hit[1][1] < 0.3:
            continue
        p = np.array(hit[0])
        way = np.array([d[0] * 0.6, 0.35 + abs(d[1]), 0.65 + d[2] * 0.4])
        parts.round_leaf(hair, p, way, np.array([0, 1.0, 0.3]) + d * 0.2, r.uniform(0.35, 0.75), r.uniform(0.13, 0.22), np.clip(GREEN[r.integers(len(GREEN))] * r.uniform(0.7, 1.35), 0, 1), 0.5, r.uniform())
    return stone, line, eyes, hair


def country(leaf):
    """Stacks of columns at the back and far off, some with trees, all standing in the valley."""
    near, far, wood = Kit(), Kit(), Kit()
    r = rng(77)
    groups = [  # x, z, top, columns, size, trees, blossom, near
        (-13.2, -12.4, 0.6, 7, 1.3, 1, True, True), (13.4, -12.6, 1.6, 7, 1.3, 1, False, True), (-17.5, -4.0, -3.4, 5, 1.15, 0, False, True), (17.8, -3.2, -3.0, 5, 1.15, 0, False, True),
        (-27, -30, -9, 7, 1.9, 2, False, False), (29, -36, -8, 7, 2.0, 2, True, False), (-46, -60, -4, 12, 2.6, 3, True, False), (52, -66, -2, 12, 2.8, 3, False, False),
        (-14, -92, -10, 10, 3.0, 3, False, False), (30, -112, -4, 12, 3.4, 3, False, False), (-84, -104, 2, 12, 3.8, 3, False, False),
        (-27, 4, -11, 5, 1.4, 1, False, False), (27.5, 5, -11, 5, 1.4, 1, True, False),
    ]
    for g, (x, z, top, count, size, trees, blossom, close) in enumerate(groups):
        kit = near if close else far
        spots = sorted(((q, s) for q in range(-3, 4) for s in range(-3, 4) if max(abs(q), abs(s), abs(q + s)) <= 2), key=lambda c: (max(abs(c[0]), abs(c[1]), abs(c[0] + c[1])), r.uniform()))[:count]
        planted = 0
        for k, (q, s) in enumerate(spots):
            ring = max(abs(q), abs(s), abs(q + s))
            cx, cz = x + size * math.sqrt(3) * (q + s / 2), z + size * 1.5 * s
            t = top - (ring * 1.1 + r.uniform(0, 1.4)) * size * 0.8
            stack(kit, cx, cz, t, t - (16 if close else 34), size * 0.985, 9000 + g * 60 + k)
            if planted < trees and (k == 0 or ring == 1):
                planted += 1
                tall = r.uniform(4.6, 6.2) * (0.95 if close else 0.85 * size ** 0.75)
                parts.tree(wood, leaf, (cx, t - 0.15, cz), tall, 300 + g * 7 + k, 2300 if close else 330, size=0.25 if close else 0.62 * size ** 0.7, palette=BLOSSOM if blossom else (GREEN if close else PINE), lean=(0.5 if x < 0 else -0.5, 0.2))
    return near, far, wood


def valley():
    """The green country far below: rolling hills, woods and a river, seen from above."""
    kit = Kit()
    nx, nz = (90, 70) if FAST else (190, 150)
    gx, gz = np.meshgrid(np.linspace(-230, 230, nx), np.linspace(-330, 60, nz))
    flat = np.stack([gx, gx * 0, gz], -1)
    river = np.abs(gx - 26 * np.sin(gz * 0.022 + 0.6) - 11 * np.sin(gz * 0.061) + 14)
    hills = fbm(flat, 0.012, 4, 3) * 16 + np.abs(fbm(flat, 0.02, 4, 8)) * 13
    away = smooth(6, 44, river)
    rise = smooth(-120, -330, gz) * 34 + smooth(90, 230, np.abs(gx)) * 26
    y = -46 + hills * (0.12 + 0.88 * away) + rise * away
    y = np.where(river < 5, -47.5, y)
    v = np.stack([gx, y, gz], -1).reshape(-1, 3)
    i = np.arange(nx * nz).reshape(nz, nx)
    a, b, c, d = i[:-1, :-1].ravel(), i[:-1, 1:].ravel(), i[1:, 1:].ravel(), i[1:, :-1].ravel()
    woods = smooth(0.02, 0.22, fbm(flat, 0.03, 4, 21)) * away
    kit.add(v, np.vstack([np.stack([a, c, b], -1), np.stack([a, d, c], -1)]))
    kit.c[-1] = np.stack([smooth(1.0, 13.0, river).ravel(), woods.ravel(), (0.5 + 0.5 * fbm(flat, 0.05, 3, 31)).ravel()], -1)
    return kit


def main():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    objects = []
    floor = parts.ground_plane(-60)
    for number in range(VARIANTS):
        stone, plants = column(number)
        shade(stone, [stone, floor], 14, 0.9, False)
        objects += [to_object("column%d" % number, stone, 40), to_object("plants%d" % number, plants, 180, False)]
        say("column", number, stone.n, plants.n)
    base = mountain()
    shade(base, [base], 10, 3.5)
    objects.append(to_object("mountain", base, 40))
    stone, line, eyes, hair = giant()
    shade(stone, [stone, line], 16, 2.2)
    objects += [to_object("giant", stone, 60), to_object("giant_line", line, 60), to_object("giant_eyes", eyes, 60), to_object("giant_hair", hair, 180, False)]
    say("giant", stone.n, hair.n)
    leaf = Kit()
    near, far, wood = country(leaf)
    shade(near, [near], 10, 3.0)
    plain_shade(far)
    objects += [to_object("near", near, 40), to_object("far", far, 40), to_object("wood", wood, 60), to_object("leaf", leaf, 180, False), to_object("valley", valley(), 180, False)]
    say("country", near.n, far.n, leaf.n)
    pot, ball = parts.pot_mesh(), parts.ball_mesh()
    for name, kit, sharp in [("pot", pot, 45), ("ball", ball, 60), ("bird", parts.bird_mesh(), 180), ("petal", parts.leaf_bit(), 180)] + [("shard%d" % i, k, 40) for i, k in enumerate(parts.shards())]:
        if name in ("pot", "ball"):
            v, f, c, uv = kit.arrays()
            c = c.copy()
            c[:, 0] = np.minimum(c[:, 0], ambient(v, vertex_normals(v, f), tree_of([kit, parts.ground_plane(-0.01) if name == "pot" else Kit()] if name == "pot" else [kit]), 12, 0.7))
            kit.v, kit.f, kit.c, kit.uv = [v], [f], [c], [uv]
        objects.append(to_object(name, kit, sharp))
    say("triangles", sum(len(o.data.polygons) for o in objects), {o.name: len(o.data.polygons) for o in objects if len(o.data.polygons) > 5000})
    export(OUT + "/meshes/earth.glb", objects)
    say("done")


main()
