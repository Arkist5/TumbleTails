"""Models Tidewhirl Temple from levels/water/layout.json with the ruins' building blocks.
Run: blender -b --factory-startup -P godot/art/water/build_water.py -- godot/levels/water
Writes meshes/water.glb. Colour is (ao, glass hue, tone) for stone and plain paint for made things."""
import json
import math
import os
import sys
import time

import bpy
import numpy as np

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "arena"))
from kit import *  # noqa: F403

OUT = sys.argv[sys.argv.index("--") + 1]
LAYOUT = json.load(open(OUT + "/layout.json"))
CHUNKS = LAYOUT["chunks"]
SOLID = CHUNKS + [dict(r, y=(r["y0"] + r["y1"]) / 2) for r in LAYOUT["ramps"]]
FOOT = -1.7
DEEP = -7.5
TEAL, AQUA, NAVY, CORAL, GOLD = 0.12, 0.42, 0.6, 0.78, 0.96
STARTED = time.time()


def say(*words):
    print("[%5.1fs]" % (time.time() - STARTED), *words, flush=True)


def hue(kit, value):
    kit.c[-1][:, 1] = value


def outline(chunk):
    return ccw(np.array(chunk["poly"], float))


def ball(kit, at, size, basis=np.eye(3), colour=(1, 0, 0.5), uv=(0, 0), sides=16, rows=10, shape=None):
    part = Kit()
    angles = np.linspace(-math.pi / 2, math.pi / 2, rows)
    lathe(part, [(max(math.cos(a), 0.001), math.sin(a)) for a in angles], sides, colour, uv)
    part.v[0] = part.v[0] * np.asarray(size)
    if shape is not None:
        part.v[0] = shape(part.v[0])
    kit.merge(part, basis, at)


def sector(centre, r0, r1, a0, a1, points=5):
    arc = np.linspace(a0, a1, points)
    return [centre + r1 * np.array([math.cos(a), math.sin(a)]) for a in arc] + [centre + r0 * np.array([math.cos(a), math.sin(a)]) for a in arc[::-1]]


def paving(kit, chunk, index):
    poly, top, seed = outline(chunk), chunk["y"], 100 + index * 13
    if chunk["id"] == "court":
        centre = np.array(LAYOUT["whirl"], float)
        # The whirl of glass in the middle says where the whirlpool opens.
        edges = [0.0, 0.42, 0.78, 1.14, 1.5, 1.86, 2.22, 2.55]
        for ring in range(len(edges) - 1):
            count = [6, 12, 18, 24, 30, 36, 36][ring]
            for k in range(count):
                a0, a1 = [TAU * (k + s) / count + ring * 0.21 for s in (0, 1)]
                turn_by = ((a0 / TAU * 4 + math.log(edges[ring] + 0.5) * 1.5) % 1.0)
                value = [AQUA, NAVY, TEAL, 0.0][int(turn_by * 4)] if ring < 6 else (GOLD if k % 6 == 0 else TEAL)
                if ring == 0:
                    value = GOLD
                slab(kit, sector(centre, max(edges[ring], 0.02), edges[ring + 1], a0, a1, 3), top, 0.12, seed + ring * 50 + k, gap=0.014, bevel=0.018, chip=0.0, tilt=0.004, spacing=0.4)
                hue(kit, value)
        for ring, (r0, r1, count) in enumerate([(2.55, 3.5, 15), (3.5, 4.7, 20), (4.7, 7.0, 26)]):
            for k in range(count):
                a0, a1 = [TAU * (k + s + ring * 0.37) / count for s in (0, 1)]
                cell = clip_to(sector(centre, r0, r1, a0, a1), poly)
                if len(cell) >= 3 and abs(area(cell)) > 0.1:
                    slab(kit, np.array(cell), top, 0.34, seed + 900 + ring * 40 + k, chip=0.15, tilt=0.006)
        return
    size = 1.0 if chunk["id"] == "sanctum" else 1.15
    for k, cell in enumerate(flagstones(poly, size, seed)):
        slab(kit, cell, top, 0.34, seed + k, chip=0.3)
        if chunk["id"] == "sanctum" and k % 5 == 0:
            hue(kit, TEAL)


def neighbour(a, b, chunk):
    middle = (a + b) / 2
    out = np.array([(b - a)[1], -(b - a)[0]])
    probe = middle + out / np.linalg.norm(out) * 0.15
    for other in SOLID:
        if other["id"] != chunk["id"] and inside(np.array(other["poly"], float), probe[None])[0]:
            return other
    return None


def masonry(kit, chunk, index):
    poly, top = outline(chunk), chunk["y"] - 0.33
    r = rng(index)
    for k in range(len(poly)):
        a, b = poly[k], poly[(k + 1) % len(poly)]
        long = np.linalg.norm(b - a)
        if long < 0.2:
            continue
        other = neighbour(a, b, chunk)
        buried = other is not None and other["y"] >= chunk["y"] - 0.01
        wall(kit, a, b, top, FOOT, 1000 + index * 40 + k, course=0.62, length=1.5 if buried else 1.15, step=0.5 if buried else 0.3, chips=1, out=-0.05 if buried else 0.0)
        if buried or chunk["id"].startswith("ramp"):
            continue
        # A line of glass under every lip: from the camera it draws the edge of the floor.
        along = (b - a) / long
        away = np.array([along[1], -along[0]])
        yaw = math.atan2(-along[1], along[0])
        count = int(long / 0.36)
        for n in range(count):
            p = a + along * (n + 0.5) * long / count + away * 0.02
            value = [TEAL, AQUA, TEAL, NAVY][n % 4] if n % 8 else GOLD
            if away[1] > 0.8 and p[1] > 5.4:
                # Red along the great fall: the edge you lose by.
                value = GOLD if n % 2 else CORAL
            block(kit, (p[0], top - 0.2, p[1]), (long / count - 0.05, 0.26, 0.1), turn(yaw), bevel=0.02, seed=int(r.integers(1 << 30)), step=0.5, chips=0, rough=0.0, moss=value)


def steps(kit, ramp, index):
    count, low, high = ramp["steps"], ramp["low"], ramp["high"]
    z = [p[1] for p in ramp["poly"]]
    z0, z1 = min(z), max(z)
    run, rise = (high - low) / count, (ramp["y1"] - ramp["y0"]) / count
    r = rng(60 + index)
    for k in range(count):
        x = low + run * (k + 0.5)
        y = ramp["y0"] + rise * (k + 0.5) + 0.02
        at = z0
        while at < z1 - 0.05:
            w = min(r.uniform(0.7, 1.2), z1 - at)
            w = z1 - at if z1 - at - w < 0.4 else w
            block(kit, (x, y - 0.3, at + w / 2), (abs(run) + 0.08, 0.6, w - 0.02), None, bevel=0.05, seed=300 + index * 90 + k * 9 + int(at * 10) % 9, step=0.24, chips=1)
            at += w
        for side in (z0 + 0.35, z1 - 0.35):
            block(kit, (x - math.copysign(abs(run) / 2 - 0.12, run), y + 0.005, side), (0.12, 0.04, 0.34), None, bevel=0.012, seed=5, step=0.5, chips=0, rough=0, moss=AQUA)


def drum(kit, data):
    w, h, _ = data["size"]
    part = Kit()

    def flutes(v, a, row):
        dent = np.where((row > 2) & (row < 7), 1 - 0.06 * (0.5 + 0.5 * np.cos(a * 14)), 1.0)
        v[:, 0] *= dent
        v[:, 2] *= dent
        return v

    r = w / 2
    lathe(part, [(r * 1.04, -0.2), (r * 1.04, 0.12), (r * 0.98, 0.18), (r * 0.9, 0.22), (r * 0.88, h * 0.5), (r * 0.9, h - 0.34), (r * 0.9, h - 0.3), (r * 1.02, h - 0.2), (r * 1.02, h - 0.04), (r * 0.97, h), (r * 0.6, h), (0.01, h)], 56, (1, 0, 0.3), (0.2, 0), flutes)
    for k in range(16):
        a = TAU * k / 16
        block(part, (math.cos(a) * r * 1.0, h - 0.12, math.sin(a) * r * 1.0), (0.07, 0.1, r * 0.3), turn(-a), bevel=0.015, seed=k, step=0.5, chips=0, rough=0, moss=TEAL if k % 2 else GOLD)
    for k in range(10):
        a = TAU * k / 10
        slab(part, sector(np.zeros(2), r * 0.34, r * 0.72, a, a + TAU / 10, 3), h + 0.015, 0.04, k, gap=0.02, bevel=0.012, chip=0, tilt=0, spacing=0.4)
        hue(part, AQUA if k % 2 else NAVY)
    kit.merge(part, np.eye(3), (data["x"], data["y"], data["z"]))


def turtle(kit, at, yaw, size=1.0, sides=40):
    part = Kit()

    def shell(v):
        flat = np.clip(v[:, 1], -0.2, 1.31)
        v[:, 1] = np.where(v[:, 1] > 1.31, 1.31 + (v[:, 1] - 1.31) * 0.25, flat)
        return v

    ball(part, (0, 0.12, 0), (1.16, 1.42, 1.02), sides=sides, rows=18, colour=(1, 0, 0.35), shape=shell)
    lathe(part, [(1.1, 0.12), (1.24, 0.2), (1.24, 0.34), (1.1, 0.44)], sides, (1, 0, 0.75), (0.5, 0))
    part.v[-1][:, 2] *= 0.9
    # Glass plates following the dome.
    for ring, (tilt, count, value) in enumerate([(0.0, 1, GOLD), (0.62, 6, AQUA), (1.02, 10, TEAL)]):
        for k in range(count):
            a = TAU * k / count + ring * 0.3
            way = np.array([math.sin(tilt) * math.cos(a), math.cos(tilt), math.sin(tilt) * math.sin(a)])
            p = way * np.array([1.16, 1.42, 1.02]) + [0, 0.12, 0]
            p[1] = min(p[1], 1.42)
            n = way / np.array([1.16, 1.42, 1.02]) if ring else np.array([0.0, 1, 0])
            n /= np.linalg.norm(n)
            u = np.cross([0, 0, 1.0], n) if abs(n[2]) < 0.9 else np.cross([1.0, 0, 0], n)
            u /= np.linalg.norm(u)
            basis = np.stack([u, n, np.cross(u, n)], 1)
            tile = Kit()
            s = 0.33 if ring else 0.36
            slab(tile, [np.array([math.cos(q), math.sin(q)]) * s for q in np.linspace(0, TAU, 6, endpoint=False)], 0.035, 0.09, k, gap=0.0, bevel=0.03, chip=0, tilt=0, spacing=0.3)
            hue(tile, NAVY if ring == 1 and k % 2 else value)
            part.merge(tile, basis, p)
    ball(part, (1.42, 0.62, 0), (0.42, 0.36, 0.36), sides=22, rows=14, colour=(1, 0, 0.9))
    ball(part, (1.12, 0.42, 0), (0.42, 0.26, 0.26), sides=16, rows=10, colour=(1, 0, 0.9))
    for side in (-1, 1):
        ball(part, (1.62, 0.76, 0.22 * side), (0.09, 0.11, 0.07), colour=(1, NAVY, 0.1), sides=12, rows=8)
        for x, spin in ((0.78, 0.7), (-0.8, 2.4)):
            ball(part, (x, 0.12, 0.98 * side), (0.46, 0.14, 0.26), turn(-spin * side), colour=(1, 0, 0.9), sides=16, rows=8)
    ball(part, (-1.25, 0.2, 0), (0.24, 0.1, 0.12), colour=(1, 0, 0.9), sides=10, rows=6)
    kit.merge(part, turn(yaw) * size, at)


def frog(kit):
    """Faces +z, sits on y 0, mouth at (0, 0.82, 0.62)."""
    lathe(kit, [(0.78, 0.0), (0.8, 0.06), (0.8, 0.16), (0.72, 0.2), (0.01, 0.2)], 36, (1, 0, 0.3), (0.5, 0))
    for k in range(18):
        a = TAU * k / 18
        block(kit, (math.cos(a) * 0.79, 0.1, math.sin(a) * 0.79), (0.06, 0.09, 0.2), turn(-a), bevel=0.012, seed=k, step=0.5, chips=0, rough=0, moss=GOLD if k % 3 == 0 else TEAL)
    ball(kit, (0, 0.55, -0.08), (0.56, 0.46, 0.58), sides=34, rows=20, colour=(1, AQUA, 0.24))
    ball(kit, (0, 0.82, 0.16), (0.56, 0.32, 0.46), sides=34, rows=18, colour=(1, AQUA, 0.24))
    ball(kit, (0, 0.5, 0.13), (0.42, 0.36, 0.42), sides=26, rows=14, colour=(1, 0, 0.1))
    for side in (-1, 1):
        ball(kit, (0.3 * side, 1.12, 0.2), (0.22, 0.24, 0.22), sides=20, rows=14, colour=(1, AQUA, 0.24))
        ball(kit, (0.33 * side, 1.15, 0.32), (0.13, 0.14, 0.1), sides=16, rows=12, colour=(1, GOLD, 0.6))
        ball(kit, (0.345 * side, 1.15, 0.405), (0.05, 0.1, 0.03), sides=12, rows=8, colour=(1, NAVY, 0.0))
        ball(kit, (0.52 * side, 0.36, -0.12), (0.26, 0.26, 0.42), turn(-0.35 * side), sides=20, rows=12, colour=(1, TEAL, 0.3))
        ball(kit, (0.5 * side, 0.24, 0.4), (0.2, 0.09, 0.24), turn(0.3 * side), sides=14, rows=8, colour=(1, TEAL, 0.3))
        ball(kit, (0.24 * side, 0.4, 0.42), (0.1, 0.24, 0.1), sides=12, rows=8, colour=(1, TEAL, 0.3))
        ball(kit, (0.25 * side, 0.24, 0.52), (0.15, 0.07, 0.15), sides=12, rows=8, colour=(1, TEAL, 0.3))
        ball(kit, (0.42 * side, 0.74, 0.33), (0.13, 0.11, 0.11), sides=14, rows=8, colour=(1, CORAL, 0.6))
    # The mouth: a bronze-bright ring with dark inside.
    path = [(math.cos(a) * 0.2, 0.82 + math.sin(a) * 0.15, 0.6) for a in np.linspace(0, TAU, 25)]
    tube(kit, path, 0.055, 10, (1, GOLD, 0.3), caps=False)
    ball(kit, (0, 0.82, 0.565), (0.19, 0.14, 0.05), sides=16, rows=8, colour=(1, NAVY, 0.0))
    for k, (x, y, z) in enumerate([(0.2, 0.86, -0.48), (-0.18, 0.92, -0.42), (0.02, 0.72, -0.62), (0.38, 0.72, -0.36), (-0.4, 0.68, -0.38), (0.0, 1.1, -0.1)]):
        ball(kit, (x, y, z), (0.11, 0.07, 0.11), colour=(1, AQUA if k % 2 else TEAL, 0.5), sides=12, rows=8)


def palm(wood, leaves, base, height, seed, lean=(0.6, 0.2)):
    r = rng(seed)
    t = np.linspace(0, 1, 15)
    path = np.stack([base[0] + lean[0] * height * 0.35 * t**1.8, base[1] + height * t, base[2] + lean[1] * height * 0.35 * t**1.8], -1)
    radii = 0.2 * (1 - 0.45 * t) * (1 + 0.12 * (np.arange(15) % 2)) * (1 + 0.6 * np.exp(-t * 14))
    tube(wood, path, radii, 9, (0.52, 0.36, 0.22), bumps=0.05, seed=seed)
    top = path[-1]
    for k in range(4):
        a = TAU * k / 4 + 0.4
        ball(wood, top + [math.cos(a) * 0.2, -0.16, math.sin(a) * 0.2], (0.15, 0.17, 0.15), colour=(0.30, 0.17, 0.09), uv=(0.4, 0), sides=10, rows=8)
    for k in range(13):
        yaw = TAU * k / 13 + r.uniform(-0.15, 0.15)
        up = r.uniform(0.15, 0.95) if k % 2 else r.uniform(-0.1, 0.35)
        long = r.uniform(1.9, 2.6) * (height / 5.5) ** 0.4
        out = np.array([math.cos(yaw), 0, math.sin(yaw)])
        side = np.array([-out[2], 0, out[0]])
        n = 11
        s = np.linspace(0.02, 1, n)
        spine = top + out * (s * long * 0.92)[:, None]
        spine[:, 1] += up * long * s * 0.75 - long * 0.8 * s**2.2
        green = np.array([0.20, 0.46, 0.15]) * r.uniform(0.8, 1.25) + np.array([0.12, 0.08, 0]) * r.uniform(0, 1)
        phase = r.uniform()
        v, f, uv = [], [], []
        for i in range(n - 1):
            for sign in (-1, 1):
                # Each leaflet is a folded blade hanging off the spine.
                w = long * 0.30 * math.sin(math.pi * min(1, 0.16 + s[i] * 0.86)) ** 0.7
                root, ahead = spine[i], spine[i + 1]
                tip = root + (ahead - root) * 1.5 + side * sign * w + np.array([0, -0.32 * w, 0])
                m = len(v)
                v += [root, root + (ahead - root) * 0.95, tip]
                f.append((m, m + 1, m + 2) if sign > 0 else (m, m + 2, m + 1))
                uv += [(s[i] ** 2, phase), (s[i] ** 2, phase), (s[i] ** 2 * 1.3 + 0.1, phase)]
        leaves.add(v, f, green, np.array(uv))


def temple(kit, wood):
    """The front of the old temple, behind the highest floor. Nothing here is ever in the way."""
    y = 2.8
    block(kit, (0, 1.0, -10.6), (11.0, 3.5, 3.4), None, bevel=0.1, seed=1, step=0.5, chips=4, rough=0.03)
    for k, w in enumerate((8.4, 7.6)):
        block(kit, (0, y + 0.16 + k * 0.3, -10.4 - k * 0.25), (w, 0.32, 2.6), None, bevel=0.05, seed=3 + k, step=0.4, chips=2)
    top = y + 0.6
    for x in (-3.1, -1.75, 1.75, 3.1):
        column = Kit()

        def flutes(v, a, row):
            dent = np.where((row > 3) & (row < 9), 1 - 0.09 * (0.5 + 0.5 * np.cos(a * 12)), 1.0)
            v[:, 0] *= dent
            v[:, 2] *= dent
            return v

        lathe(column, [(0.5, 0), (0.5, 0.16), (0.42, 0.24), (0.36, 0.3), (0.36, 0.34), (0.34, 1.4), (0.32, 2.4), (0.31, 2.9), (0.31, 2.94), (0.4, 3.06), (0.5, 3.2), (0.5, 3.36), (0.01, 3.36)], 48, (1, 0, 0.2), (0.15, 0), flutes)
        for band in (0.42, 2.8):
            for k in range(12):
                a = TAU * k / 12
                block(column, (math.cos(a) * 0.335, band, math.sin(a) * 0.335), (0.06, 0.13, 0.15), turn(-a), bevel=0.01, seed=k, step=0.5, chips=0, rough=0, moss=AQUA if k % 2 else NAVY)
        kit.merge(column, np.eye(3), (x, top, -10.5))
    block(kit, (0, top + 3.58, -10.5), (7.9, 0.46, 1.3), None, bevel=0.06, seed=9, step=0.3, chips=3)
    for k in range(20):
        x = -3.7 + k * 7.4 / 19
        block(kit, (x, top + 3.58, -9.84), (0.3, 0.28, 0.1), turn(0, 0, math.pi / 4 if k % 2 else 0), bevel=0.02, seed=k, step=0.5, chips=0, rough=0, moss=[TEAL, GOLD, AQUA, CORAL][k % 4])
    # A great scallop shell for a pediment.
    ribs = 11
    for k in range(ribs):
        a = math.pi * (k + 0.5) / ribs
        way = np.array([math.cos(a), math.sin(a), 0])
        long = 2.75 + 0.35 * math.sin(a)
        path = [np.array([0, top + 3.75, -10.4]) + way * long * t + np.array([0, 0, 0.32 * math.sin(t * math.pi * 0.8)]) for t in np.linspace(0.05, 1, 9)]
        tube(kit, path, [0.08 + 0.36 * t for t in np.linspace(0, 1, 9)], 12, (1, CORAL if k % 2 else 0, 0.95 if k % 2 else 0.1), (0.3, 0), squash=0.7)
    ball(kit, (0, top + 3.95, -9.95), (0.42, 0.42, 0.36), colour=(1, AQUA, 0.7), sides=24, rows=16)
    # Back wall with a dark doorway and a sun of glass.
    block(kit, (0, top + 1.6, -11.6), (7.4, 3.4, 0.6), None, bevel=0.05, seed=31, step=0.5, chips=2)
    ball(kit, (0, top + 1.35, -11.3), (0.95, 1.35, 0.12), sides=30, rows=16, colour=(0.0, 0, 0.0))
    for k in range(17):
        a = math.pi * k / 16
        block(kit, (math.cos(a) * 1.12, top + 1.45 + math.sin(a) * 1.35, -11.2), (0.24, 0.24, 0.22), turn(0, 0, a), bevel=0.03, seed=k, step=0.5, chips=0, rough=0, moss=GOLD if k % 4 == 0 else TEAL)
    for side in (-1, 1):
        # Turtle guards on plinths at either end.
        block(kit, (side * 5.6, 2.3, -10.3), (2.3, 1.4, 2.0), None, bevel=0.07, seed=40 + side, step=0.35, chips=3)
        turtle(kit, (side * 5.6, 3.0, -10.3), -math.pi / 2 + side * 0.25, 0.8, 30)


def boulder(kit, x, y, z, s, seed, tint=0.4):
    r = rng(seed)
    block(kit, (x, y, z), (s * r.uniform(0.9, 1.4), s * r.uniform(0.7, 1.0), s * r.uniform(0.9, 1.3)), turn(r.uniform(0, 3), r.uniform(-0.2, 0.2), r.uniform(-0.2, 0.2)), bevel=s * 0.22, seed=seed, step=s * 0.16, chips=6, rough=0.05 * s, tint=tint)


def scenery(kit, wood, leaves):
    temple(kit, wood)
    r = rng(8)
    # The cliff the lagoon pours over, seen through the fall.
    for k, x in enumerate(np.arange(-46, 47, 5.0)):
        w = 2.8
        if -9.5 < x < 11.5:
            continue
        cliff(kit, [[x - w, 4.0], [x + w, 4.0], [x + w, 6.7 + r.uniform(-0.3, 0.1)], [x - w, 6.7 + r.uniform(-0.3, 0.1)]], -1.5, -11.5, 200 + k, taper=0.96, spacing=0.8, rise=0.8)
    # Rocks standing in the brink split the water.
    for k, (x, z, s) in enumerate([(-13.6, 6.2, 2.0), (-15.4, 5.4, 1.5), (-20.0, 6.4, 2.6), (-27.5, 6.0, 3.0), (14.2, 6.0, 2.1), (15.6, 5.0, 1.3), (21.0, 6.3, 2.7), (29.0, 6.0, 3.2)]):
        boulder(kit, x, -0.9, z, s * 1.35, 500 + k, 0.3)
    # Little islands with palms and broken temple.
    places = [(-16.5, -6.0, 3.0, 5.6), (17.5, -5.0, 3.2, 5.8), (-19.0, -17.0, 4.6, 7.0), (20.0, -19.0, 5.0, 7.4), (-7.5, -27.0, 4.4, 7.0), (9.0, -31.0, 5.0, 7.6), (-33.0, -28.0, 6.5, 8.0), (35.0, -33.0, 7.0, 8.5)]
    for k, (x, z, s, h) in enumerate(places):
        ring = [np.array([x + math.cos(a) * s * r.uniform(0.75, 1.0), z + math.sin(a) * s * 0.75 * r.uniform(0.75, 1.0)]) for a in np.linspace(0, TAU, 9, endpoint=False)]
        cliff(kit, ring, 0.75, -3.5, 300 + k, taper=1.18, spacing=0.8, rise=0.6, lumps=0.5, tint=0.2)
        for n in range(3):
            a = r.uniform(0, TAU)
            boulder(kit, x + math.cos(a) * s * 0.7, 0.7, z + math.sin(a) * s * 0.5, s * 0.32, 340 + k * 5 + n)
        for n in range(3 if k < 4 else 4):
            a = TAU * n / 3 + r.uniform(0, 1)
            palm(wood, leaves, (x + math.cos(a) * s * 0.35, 0.6, z + math.sin(a) * s * 0.3), h * r.uniform(0.7, 1.05), 400 + k * 7 + n, (math.cos(a) * 1.1, math.sin(a) * 0.8))
        if k in (0, 1, 3, 4):
            for n, dx in enumerate((-0.9, 0.9)):
                tall = r.uniform(1.4, 3.6)
                lathe(kit, [(0.5, 0), (0.5, 0.2), (0.4, 0.3), (0.36, tall), (0.45, tall + 0.1), (0.45, tall + 0.3), (0.01, tall + 0.3)], 20, (1, 0, 0.3), (0.2, 0))
                kit.v[-1] += np.array([x + dx * s * 0.4, 0.7, z + s * 0.42])
    # Palms close behind the temple frame the picture.
    for k, (x, z, h, lx) in enumerate([(-9.2, -10.6, 6.0, -0.9), (-7.6, -11.6, 7.2, 0.5), (8.4, -10.8, 6.6, 0.8), (9.9, -9.9, 5.2, 1.3), (7.2, -12.0, 7.6, -0.3)]):
        palm(wood, leaves, (x, 0.6, z), h, 600 + k, (lx, -0.3))
    for k, (x, z, w) in enumerate([(-8.6, -11.0, 2.6), (8.6, -10.9, 2.7)]):
        ring = [np.array([x + math.cos(a) * w, z + math.sin(a) * w * 0.75]) for a in np.linspace(0, TAU, 10, endpoint=False)]
        cliff(kit, ring, 0.9, -3.4, 700 + k, taper=1.15, spacing=0.6, rise=0.5, tint=0.2)
    # Coral fans and shells standing in the shallows.
    for k in range(26):
        a, far = r.uniform(0, TAU), r.uniform(12.5, 17.0)
        x, z = math.cos(a) * far, math.sin(a) * far * 0.8 - 3
        if z > 4.5 or (abs(x) < 11.5 and z > -12):
            continue
        for n in range(5):
            q = TAU * n / 5 + r.uniform(0, 1)
            tall = r.uniform(0.7, 1.5)
            path = [(x + math.cos(q) * 0.5 * t**1.4, -2.3 + tall * t, z + math.sin(q) * 0.5 * t**1.4) for t in np.linspace(0, 1, 5)]
            tube(kit, path, [0.16, 0.13, 0.12, 0.11, 0.07], 7, (1, CORAL if k % 3 else GOLD, r.uniform(0, 1)))


def bed(kit):
    xs = np.concatenate([np.arange(-60, -24, 4.0), np.arange(-24, 24, 1.0), np.arange(24, 61, 4.0)])
    zs = np.concatenate([np.arange(-90, -24, 6.0), np.arange(-24, 6.4, 1.0), [6.6]])
    x, z = np.meshgrid(xs, zs)
    p = np.stack([x.ravel(), np.zeros(x.size), z.ravel()], -1)
    lump = fbm(p, 0.09, 4, 5)
    y = -2.7 + lump * 1.7 + 0.4 * noise(p, 0.5, 3) * 0.4
    y -= smooth(-14, -50, p[:, 2]) * 2.2
    p[:, 1] = np.minimum(y, -1.55)
    w = len(xs)
    faces = []
    for k in range(len(zs) - 1):
        for i in range(w - 1):
            a = k * w + i
            faces += [(a, a + w, a + 1), (a + 1, a + w, a + w + 1)]
    grass = smooth(0.12, 0.4, fbm(p, 0.22, 3, 9)) * 0.85
    kit.add(p, faces, np.stack([np.ones(len(p)), grass, 0.5 + 0.4 * noise(p, 0.3, 1)], -1))


def raft_mesh():
    kit = Kit()
    r = rng(3)
    for k in range(9):
        x = -1.03 + k * 0.258
        shade = np.array([0.40, 0.22, 0.07]) * r.uniform(0.82, 1.12)
        long = 1.12 + r.uniform(-0.05, 0.08)
        tube(kit, [(x, 0.0, z) for z in np.linspace(-long, long, 13)], [0.128 if i % 3 else 0.142 for i in range(13)], 12, shade, (0.35, 0), 0.02, k)
    for z in (-0.72, 0.72):
        tube(kit, [(x, 0.12 + 0.03 * math.sin(x * 24), z) for x in np.linspace(-1.15, 1.15, 40)], 0.05, 7, (0.86, 0.30, 0.22))
        tube(kit, [(x, 0.12 - 0.03 * math.sin(x * 24), z + 0.09) for x in np.linspace(-1.15, 1.15, 40)], 0.05, 7, (0.95, 0.86, 0.70))
    return kit


def urn_mesh():
    kit = Kit()
    profile = [(0.01, 0.0), (0.15, 0.0), (0.17, 0.03), (0.25, 0.16), (0.31, 0.33), (0.29, 0.47), (0.19, 0.58), (0.15, 0.63), (0.20, 0.70), (0.21, 0.73), (0.17, 0.73), (0.13, 0.62), (0.01, 0.55)]
    lathe(kit, profile, 36, (0.80, 0.72, 0.56), (0.9, 0))
    c, v = kit.c[0], kit.v[0]
    row = np.repeat(np.arange(len(profile)), 36)
    c[(row >= 3) & (row <= 4)] = (0.02, 0.26, 0.34)
    c[row == 5] = (0.72, 0.14, 0.07)
    c[(row >= 8) & (row <= 10)] = (0.72, 0.38, 0.06)
    c[row > 10] = (0.10, 0.16, 0.22)
    for side in (-1, 1):
        tube(kit, [(side * (0.19 + 0.13 * math.sin(t * math.pi)), 0.68 - 0.26 * t, 0) for t in np.linspace(0, 1, 9)], 0.028, 7, (0.88, 0.62, 0.22), (0.9, 0))
    return kit


def float_mesh():
    kit = Kit()
    n = 36
    ball(kit, (0, 0, 0), (0.48, 0.48, 0.48), sides=n, rows=19)
    row = np.repeat(np.arange(19), n)
    angle = np.tile(np.arange(n), 19)
    colours = np.array([(0.86, 0.80, 0.66), (0.82, 0.09, 0.05), (0.86, 0.80, 0.66), (0.01, 0.34, 0.42), (0.86, 0.80, 0.66), (0.92, 0.46, 0.03)])
    # Split the panels so each keeps a clean edge.
    v, f, _, _ = kit.arrays()
    out = Kit()
    for k in range(6):
        pick = np.array([t for t in f if (np.sort(angle[t])[1] // 6 if not (0 in angle[t] and n - 1 in angle[t]) else 5) == k])
        used, back = np.unique(pick, return_inverse=True)
        out.add(v[used], back.reshape(-1, 3), colours[k], (1.0, 0))
    for y in (-0.48, 0.48):
        ball(out, (0, y, 0), (0.09, 0.02, 0.09), colour=(0.86, 0.80, 0.66), uv=(1, 0), sides=12, rows=6)
    return out


def shade(kits, solids, rays=9):
    tree = tree_of(solids)
    for kit in kits:
        v, f, c, uv = kit.arrays()
        ao = ambient(v, vertex_normals(v, f), tree, rays)
        c[:, 0] = np.minimum(ao, c[:, 0])
        kit.v, kit.f, kit.c, kit.uv = [v], [f], [c], [uv]


def main():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    stone = {}
    for i, chunk in enumerate(CHUNKS):
        kit = stone[chunk["id"]] = Kit()
        paving(kit, chunk, i)
        masonry(kit, chunk, i)
        cliff(kit, outline(chunk), FOOT + 0.1, DEEP, 50 + i, taper=0.9, spacing=0.5, rise=0.5, tint=0.3)
        for data in LAYOUT["blocks"]:
            if data["chunk"] == chunk["id"]:
                if data["id"] == "turtle":
                    turtle(kit, (data["x"], data["y"], data["z"]), data["yaw"])
                else:
                    drum(kit, data)
    for i, ramp in enumerate(LAYOUT["ramps"]):
        kit = stone[ramp["id"]] = Kit()
        steps(kit, ramp, i)
        masonry(kit, dict(ramp, y=min(ramp["y0"], ramp["y1"])), 30 + i)
    say("stones")
    far, wood, leaves, sand, toad = Kit(), Kit(), Kit(), Kit(), Kit()
    scenery(far, wood, leaves)
    bed(sand)
    frog(toad)
    say("scenery", far.n, "stone points", sum(k.n for k in stone.values()))
    shade(list(stone.values()) + [far], list(stone.values()) + [far])
    shade([toad], [toad], 18)
    say("shaded")
    objects = [to_object(name, kit) for name, kit in stone.items()]
    objects += [to_object("scenery", far), to_object("palm_wood", wood, 60), to_object("scenery__leaf", leaves, 180, False), to_object("bed", sand, 180, False)]
    objects += [to_object("frog", toad, 60), to_object("raft", raft_mesh(), 60), to_object("urn", urn_mesh(), 50), to_object("float", float_mesh(), 180, False)]
    chip = Kit()
    block(chip, (0, 0, 0), (0.22, 0.06, 0.18), None, bevel=0.02, seed=2, step=0.1, chips=3)
    chip.c = [np.tile([0.93, 0.88, 0.8], (chip.n, 1))]
    for k in range(6):
        piece = Kit()
        a = TAU * k / 6
        piece.merge(chip, turn(-a, 0.2, 1.3), (math.cos(a) * 0.2, 0.15 + 0.09 * k, math.sin(a) * 0.2))
        if k % 2:
            piece.c[0][:] = (0.02, 0.26, 0.34)
        objects.append(to_object("shard%d" % k, piece, 50))
    say("triangles", sum(len(o.data.polygons) for o in objects))
    os.makedirs(OUT + "/meshes", exist_ok=True)
    export(OUT + "/meshes/water.glb", objects)
    say("done")


main()
