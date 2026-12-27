"""Models Galesail Peaks from levels/wind/gale_layout.json.
Run: blender -b --factory-startup -P godot/art/wind/build_gale.py -- godot [fast]
Writes levels/wind/gale.glb (one mesh for each island and stuff, id or id__stuff) and gale_scatter.json (grass)."""
import json
import math
import os
import sys
import time

import bpy
import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(os.path.dirname(HERE), "arena"))
from kit import *  # noqa: F403
import ruins_parts as parts

ROOT = sys.argv[sys.argv.index("--") + 1]
FAST = "fast" in sys.argv
OUT = ROOT + "/levels/wind"
LAYOUT = json.load(open(OUT + "/gale_layout.json"))
CHUNKS = {c["id"]: c for c in LAYOUT["chunks"]}
STARTED = time.time()


def say(*words):
    print("[%5.1fs]" % (time.time() - STARTED), *words, flush=True)


def dye(code):
    """Hex to the linear colour the shaders expect."""
    c = np.array([int(code[i:i + 2], 16) / 255 for i in (0, 2, 4)])
    return np.where(c <= 0.04045, c / 12.92, ((c + 0.055) / 1.055) ** 2.4)


RED, YELLOW, CREAM, TEAL, ORANGE, BLUE = [dye(c) for c in ("e8453c", "ffc53d", "fff3dc", "23a7b8", "f2814a", "3a62c4")]
WHITE, NAVY, BRASS, ROOF = dye("f7f3e8"), dye("2b4a86"), dye("f0b23e"), dye("3f7fd0")
DECK = ("dock", "loft")
TURF = ("west", "east", "kite")


class Stuff(dict):
    """Kits by stuff: wood, paint, cloth, and stone under ''."""
    def __missing__(self, key):
        self[key] = Kit()
        return self[key]


def outline(chunk):
    return ccw(np.array(chunk["poly"], float))


def lawn(kit, poly, top, seed, spacing=0.42):
    """Turf with soft swells, tucked down at the rim."""
    lo, hi = poly.min(0), poly.max(0)
    pts = [p for p in resample(poly, spacing)]
    r = rng(seed)
    gx, gz = np.meshgrid(np.arange(lo[0], hi[0], spacing), np.arange(lo[1], hi[1], spacing))
    grid = np.stack([gx.ravel(), gz.ravel()], -1) + r.uniform(-0.1, 0.1, (gx.size, 2))
    pts += [p for p in grid[inside(poly, grid, 0.2)]]
    pts = np.array(pts)
    from mathutils.geometry import delaunay_2d_cdt
    v, _, f, *_ = delaunay_2d_cdt([Vector(p) for p in pts], [], [], 0, 1e-5)
    v = np.array([(p.x, p.y) for p in v])
    edge = np.min([np.abs((v[:, 0] - a[0]) * (b - a)[1] - (v[:, 1] - a[1]) * (b - a)[0]) / np.linalg.norm(b - a) for a, b in zip(poly, np.roll(poly, -1, 0))], 0)
    y = top - 0.025 + noise(np.stack([v[:, 0], np.zeros(len(v)), v[:, 1]], -1), 0.8, seed) * 0.018 - smooth(0.18, 0.0, edge) * 0.05
    faces = []
    for t in f:
        a, b, c = [v[i] for i in t]
        cross = (b - a)[0] * (c - a)[1] - (b - a)[1] * (c - a)[0]
        faces.append(tuple(t) if cross < 0 else (t[0], t[2], t[1]))
    kit.add(np.stack([v[:, 0], y, v[:, 1]], -1), faces, (1, 1, 0.5))


def planks(stuff, poly, top, seed, wide=0.36, along=(1, 0)):
    """A ship's deck: long boards laid side by side, clipped to the outline."""
    r = rng(seed)
    along = np.array(along, float) / np.linalg.norm(along)
    side = np.array([-along[1], along[0]])
    p = poly @ np.stack([along, side], -1)
    n = int(np.ceil((p[:, 1].max() - p[:, 1].min()) / wide))
    for k in range(n):
        a = p[:, 1].min() + k * wide
        x = p[:, 0].min() - r.uniform(0, 1.6)
        while x < p[:, 0].max():
            w = r.uniform(1.6, 2.8)
            strip = [along * u + side * s for u, s in ((x, a), (x + w, a), (x + w, a + wide), (x, a + wide))]
            cell = clip_to(np.array(strip), poly)
            if len(cell) >= 3 and abs(area(np.array(cell))) > 0.05:
                slab(stuff["wood"], np.array(cell), top, 0.12, int(r.integers(1 << 30)), gap=0.012, bevel=0.018, tilt=0.003, chip=0.0, tint=r.uniform(0.25, 0.95), spacing=0.6)
                stuff["wood"].c[-1][:, 1] = 0.66
            x += w


def beam(kit, a, b, thick, colour=None, tint=0.4, seed=1):
    a, b = np.asarray(a, float), np.asarray(b, float)
    way = b - a
    long = np.linalg.norm(way)
    yaw = math.atan2(-way[2], way[0])
    pitch = math.asin(np.clip(way[1] / long, -1, 1))
    block(kit, (a + b) / 2, (long, thick, thick), turn(yaw) @ turn(0, 0, pitch), bevel=thick * 0.16, seed=seed, step=0.5, chips=1, rough=0.006, tint=tint, moss=0.66)
    if colour is not None:
        kit.c[-1][:] = colour


def compass(kit, at, radius):
    """An inlaid wind rose: the heart of the square, and the cannon's stand."""
    def star(points, r0, r1, turn_by, y, dark, light):
        for k in range(points):
            a = TAU * k / points + turn_by
            tip = at + np.array([math.cos(a) * r1, y, math.sin(a) * r1])
            for s, colour in ((-1, dark), (1, light)):
                b = a + s * math.pi / points
                hip = at + np.array([math.cos(b) * r0, y - 0.004, math.sin(b) * r0])
                mid = at + np.array([0, y + 0.012, 0])
                kit.add([mid, tip, hip], [(0, 1, 2) if s < 0 else (0, 2, 1)], colour)

    def ring(r0, r1, y, colours, count):
        for k in range(count):
            arc = np.linspace(TAU * k / count, TAU * (k + 1) / count, max(3, 72 // count))
            v = [at + np.array([math.cos(a) * r, y, math.sin(a) * r]) for a in arc for r in (r0, r1)]
            f = []
            for i in range(len(arc) - 1):
                f += [(i * 2, i * 2 + 2, i * 2 + 1), (i * 2 + 1, i * 2 + 2, i * 2 + 3)]
            kit.add(v, f, colours[k % len(colours)])
    ring(0.0, radius * 0.86, 0.010, [dye("e9dcc0")], 1)
    ring(radius * 0.86, radius, 0.014, [NAVY, dye("e9dcc0")], 32)
    ring(radius * 0.80, radius * 0.86, 0.016, [BRASS], 1)
    star(8, radius * 0.24, radius * 0.62, math.pi / 8, 0.018, dye("c98f3a"), BRASS)
    star(4, radius * 0.24, radius * 0.80, 0, 0.024, NAVY, dye("4f86d8"))


def island(chunk, index):
    out = Stuff()
    poly, top, name = outline(chunk), chunk["y"], chunk["id"]
    seed = 100 + index * 13
    r = rng(seed)
    if name in DECK:
        planks(out, poly, top, seed, along=(1, 0.05) if name == "loft" else (0.8, 0.6))
    else:
        lawn(out[""], poly, top, seed)
    if name == "core":
        centre = np.array([0.0, 0.1])
        for ring, (r0, r1, count) in enumerate([(1.95, 2.85, 13), (2.85, 3.8, 17), (3.8, 4.8, 21)]):
            for k in range(count):
                a0, a1 = [TAU * (k + s + ring * 0.37) / count for s in (0, 1)]
                arc = np.linspace(a0, a1, 6)
                cell = clip_to([centre + r1 * np.array([math.cos(a), math.sin(a)]) for a in arc] + [centre + r0 * np.array([math.cos(a), math.sin(a)]) for a in arc[::-1]], poly)
                if len(cell) >= 3 and abs(area(cell)) > 0.14 and r.uniform() > (0.0, 0.03, 0.3)[ring]:
                    slab(out[""], np.array(cell), top + 0.012, 0.2, int(r.integers(1 << 30)), gap=0.045, chip=0.2, tilt=0.005)
        lathe(out[""], [(0.0, -0.1), (1.95, -0.1), (1.95, -0.02), (1.88, 0.012), (0.0, 0.012)], 64, (1, -0.4, 0.8), (0.4, 0))
        out[""].v[-1] += [0, top, 0.1]
        compass(out["paint"], np.array([0.0, top + 0.01, 0.1]), 1.8)
    elif name not in DECK:
        keep = {"front": 0.72, "mill": 0.7}.get(name, 0.42)
        for cell in flagstones(poly, 1.02, seed):
            middle = np.array(cell).mean(0)
            if r.uniform() < keep + (0.25 if noise(np.array([[middle[0], 0, middle[1]]]), 0.35, seed)[0] > 0 else -0.25):
                slab(out[""], cell, top + 0.012, 0.2, int(r.integers(1 << 30)), gap=0.07, chip=0.6, tilt=0.008)
    # A pale rim you can read from anywhere, then rock that narrows to a root hanging in the air.
    for k in range(len(poly)):
        a, b = poly[k], poly[(k + 1) % len(poly)]
        middle = (a + b) / 2
        away = np.array([(b - a)[1], -(b - a)[0]]) / np.linalg.norm(b - a)
        level = None
        for other in LAYOUT["chunks"]:
            if other is not chunk and inside(outline(other), (middle + away * 0.15)[None])[0]:
                level = other["y"]
        if name in DECK:
            beam(out["wood"], (a[0], top - 0.13, a[1]), (b[0], top - 0.13, b[1]), 0.24, tint=0.2, seed=seed + k)
        elif level is None or level < top - 0.1:
            wall(out[""], a, b, top + 0.045, top - 0.2, seed + 50 + k, depth=0.42, course=0.24, length=0.8, step=0.3, chips=2, out=0.05)
        drop = -1.5 if level is None else max(level - 0.1, -1.5)
        if name in ("core", "mill", "loft", "front") and (level is None or level < top - 0.4):
            wall(out[""], a, b, top - 0.2, drop, seed + 70 + k, depth=0.5, course=0.44, length=1.0, step=0.34, chips=2)
    big = name in ("core", "mill", "loft", "front")
    deep = {"core": -7.0, "mill": -5.6, "loft": -5.2, "front": -4.8, "west": -5.4, "east": -5.6, "kite": -4.9, "dock": -3.9}[name]
    cliff(out[""], poly, min(top - 0.2, -0.9) if big else top - 0.16, deep, 50 + index, taper=0.62 if name in ("mill", "loft") else 0.3, lumps=0.5, spacing=0.42, rise=0.42, inset=0.06 if big else 0.16, tint=0.62)
    for data in LAYOUT["blocks"]:
        if data["chunk"] == name:
            cover(out, data, seed)
    if name == "loft":
        # Bracing under the deck where it shows above the square.
        for x in (0.85, 2.0, 3.4):
            beam(out["wood"], (x, 0.0, -3.72), (x, 3.1, -3.72), 0.2, tint=0.3, seed=int(x * 10))
        beam(out["wood"], (0.85, 0.3, -3.70), (2.0, 2.9, -3.70), 0.13, tint=0.5)
        beam(out["wood"], (3.4, 0.3, -3.70), (2.0, 2.9, -3.70), 0.13, tint=0.5)
    return out


def crate(kit, at, size, yaw, seed, tint=0.6):
    basis = turn(yaw)
    w, h, d = size
    r = rng(seed)
    n = max(3, int(round(h / 0.19)))
    for k in range(n):
        for s in (-1, 1):
            y = -h / 2 + (k + 0.5) * h / n
            block(kit, np.asarray(at) + basis @ np.array([0, y, s * (d / 2 - 0.03)]), (w - 0.05, h / n - 0.014, 0.05), basis, 0.012, int(r.integers(1 << 30)), step=0.6, chips=0, rough=0.004, tint=tint + r.uniform(-0.15, 0.2), moss=0.66)
            block(kit, np.asarray(at) + basis @ np.array([s * (w / 2 - 0.03), y, 0]), (0.05, h / n - 0.014, d - 0.1), basis, 0.012, int(r.integers(1 << 30)), step=0.6, chips=0, rough=0.004, tint=tint + r.uniform(-0.15, 0.2), moss=0.66)
    for k in range(4):
        z = -d / 2 + (k + 0.5) * d / 4
        block(kit, np.asarray(at) + basis @ np.array([0, h / 2 - 0.03, z]), (w - 0.06, 0.05, d / 4 - 0.014), basis, 0.012, int(r.integers(1 << 30)), step=0.6, chips=0, rough=0.004, tint=tint + r.uniform(-0.1, 0.25), moss=0.66)
    for x in (-1, 1):
        for z in (-1, 1):
            block(kit, np.asarray(at) + basis @ np.array([x * (w / 2 - 0.05), 0, z * (d / 2 - 0.05)]), (0.12, h, 0.12), basis, 0.02, 5, step=0.6, chips=0, rough=0.004, tint=0.15, moss=0.66)
    for s in (-1, 1):
        for y in (-1, 1):
            block(kit, np.asarray(at) + basis @ np.array([0, y * (h / 2 - 0.055), s * (d / 2 - 0.005)]), (w - 0.16, 0.1, 0.05), basis, 0.015, 6, step=0.6, chips=0, rough=0.004, tint=0.15, moss=0.66)
            block(kit, np.asarray(at) + basis @ np.array([s * (w / 2 - 0.005), y * (h / 2 - 0.055), 0]), (0.05, 0.1, d - 0.16), basis, 0.015, 7, step=0.6, chips=0, rough=0.004, tint=0.15, moss=0.66)


def sack(kit, at, size, yaw, colour, seed):
    lathe(kit, [(0.05, -0.5), (0.72, -0.46), (0.96, -0.2), (1.0, 0.1), (0.8, 0.38), (0.3, 0.5), (0.02, 0.5)], 18, colour)
    v = kit.v[-1]
    v *= [size[0] / 2, size[1], size[2] / 2]
    v += np.stack([noise(v + seed, 3.0, k) for k in range(3)], -1) * 0.05
    kit.v[-1] = v @ turn(yaw).T + np.asarray(at)


def cover(out, data, seed):
    w, h, d = data["size"]
    spin = turn(data["yaw"])
    at = np.array([data["x"], data["y"], data["z"]])
    name = data["id"]
    r = rng(seed + len(name) * 7)
    if name == "cannon":
        return
    if name.startswith("wall"):
        # Low whitewashed harbour wall with a bright painted cap.
        x = -w / 2
        while x < w / 2 - 0.05:
            part = min(r.uniform(0.5, 0.75), w / 2 - x)
            if w / 2 - x - part < 0.3:
                part = w / 2 - x
            block(out[""], at + spin @ np.array([x + part / 2, h * 0.38, 0]), (part - 0.02, h * 0.8, d * 0.92), spin, bevel=0.05, seed=int(r.integers(1 << 30)), step=0.2, tint=0.9)
            x += part
        block(out["paint"], at + spin @ np.array([0, h - 0.085, 0]), (w + 0.06, 0.17, d + 0.06), spin, bevel=0.05, seed=9, step=0.3, chips=2)
        out["paint"].c[-1][:] = {"wall_left": ROOF, "wall_right": RED, "wall_west": YELLOW, "wall_front": TEAL}[name]
    elif name in ("step", "cargo"):
        crate(out["wood"], at + [0, h / 2, 0] + spin @ np.array([-w * 0.24, 0, 0]), (w * 0.52, h, d), data["yaw"], seed)
        crate(out["wood"], at + [0, h / 2, 0] + spin @ np.array([w * 0.27, 0, 0]), (w * 0.46, h, d), data["yaw"], seed + 1, 0.35)
    elif name == "sacks":
        for k, (x, y, z, c) in enumerate([(-0.55, 0.22, -0.12, CREAM), (0.05, 0.22, 0.1, dye("e6c48e")), (0.6, 0.22, -0.08, CREAM), (-0.28, 0.6, 0, dye("e6c48e")), (0.32, 0.6, 0.0, CREAM)]):
            sack(out["paint"], at + spin @ np.array([x, y, z]), (0.72, 0.44, 0.66), data["yaw"] + k, c * 0.9, k)
    elif name == "rail":
        for x in (-w / 2 + 0.08, 0, w / 2 - 0.08):
            beam(out["wood"], at + spin @ np.array([x, 0, 0]), at + spin @ np.array([x, h, 0]), 0.17, tint=0.2, seed=3)
        for y in (0.2, 0.44, 0.68):
            block(out["paint"], at + spin @ np.array([0, y, 0.0]), (w, 0.19, 0.12), spin, 0.02, 4, step=0.5, chips=0, rough=0.004)
            out["paint"].c[-1][:] = WHITE if y != 0.44 else RED
    elif name == "cabin":
        # Whitewashed hut with a flat plank roof you can stand on.
        for s in (-1, 1):
            block(out["paint"], at + spin @ np.array([0, h * 0.46, s * (d / 2 - 0.1)]), (w - 0.1, h * 0.92, 0.2), spin, 0.05, 11 + s, step=0.35, chips=1, rough=0.02)
            out["paint"].c[-1][:] = WHITE
            block(out["paint"], at + spin @ np.array([s * (w / 2 - 0.1), h * 0.46, 0]), (0.2, h * 0.92, d - 0.1), spin, 0.05, 14 + s, step=0.35, chips=1, rough=0.02)
            out["paint"].c[-1][:] = WHITE
        for k in range(6):
            x = -w / 2 + (k + 0.5) * w / 6
            block(out["wood"], at + spin @ np.array([x, h - 0.07, 0]), (w / 6 - 0.015, 0.14, d + 0.3), spin, 0.02, 20 + k, step=0.4, chips=1, rough=0.006, tint=r.uniform(0.3, 0.9), moss=0.66)
        for s in (-1, 1):
            block(out["paint"], at + spin @ np.array([0, h - 0.1, s * (d / 2 + 0.17)]), (w + 0.12, 0.2, 0.08), spin, 0.02, 30, step=0.5, chips=0, rough=0.004)
            out["paint"].c[-1][:] = ROOF
        block(out["paint"], at + spin @ np.array([-0.35, 0.6, d / 2 + 0.005]), (0.66, 1.2, 0.07), spin, 0.03, 31, step=0.4, chips=0)
        out["paint"].c[-1][:] = TEAL
        for dx, dy, sw, sh, c in ((0.5, 1.02, 0.56, 0.56, ROOF), (0.5, 1.02, 0.42, 0.42, dye("20304f"))):
            block(out["paint"], at + spin @ np.array([dx, dy, d / 2 + (0.01 if c is ROOF else 0.03)]), (sw, sh, 0.06), spin, 0.02, 32, step=0.4, chips=0, rough=0.002)
            out["paint"].c[-1][:] = c


def rope_bridge(data):
    out = Stuff()
    a, b = np.array(data["from"], float), np.array(data["to"], float)
    way = b - a
    flat = np.array([way[0], 0, way[2]])
    long = np.linalg.norm(flat)
    flat /= long
    side = np.array([-flat[2], 0, flat[0]])
    yaw = math.atan2(-flat[2], flat[0])
    pitch = math.atan2(way[1], long)
    count = int(long / 0.31)
    r = rng(int(long * 100))
    half = data["half"]
    for k in range(count + 1):
        p = a + way * k / count
        block(out["wood"], p + [0, -0.05, 0] + side * r.uniform(-0.03, 0.03), (0.26, 0.085, half * 2 + r.uniform(-0.06, 0.1)), turn(yaw + r.normal(0, 0.025)) @ turn(0, r.normal(0, 0.02), pitch), 0.018, k, step=0.4, chips=1, rough=0.006, tint=r.uniform(0.35, 1.0), moss=0.66)
    for s in (-1, 1):
        for y, sag, thick in ((0.62, 0.22, 0.035), (-0.10, 0.0, 0.045)):
            line = [a + way * t + side * s * (half + 0.05) + [0, y - sag * 4 * t * (1 - t), 0] for t in np.linspace(-0.02, 1.02, 15)]
            tube(out["wood"], line, thick, 7, (1, 1, 0.9))
        for k in range(1, 7):
            t = k / 7
            p = a + way * t + side * s * (half + 0.05)
            tube(out["wood"], [p + [0, -0.1, 0], p + [0, 0.2, 0], p + [0, 0.62 - 0.22 * 4 * t * (1 - t), 0]], 0.014, 5, (1, 1, 0.8))
        for end in (a, b):
            post = end + side * s * (half + 0.1)
            tube(out["wood"], [post + [0, -0.5, 0], post + [0, 0.3, 0], post + [0, 0.82, 0]], [0.1, 0.09, 0.08], 10, (1, 0.66, 0.25))
            tube(out["paint"], [post + [0, 0.8, 0], post + [0, 0.86, 0], post + [0, 0.93, 0]], [0.1, 0.11, 0.05], 10, RED if s > 0 else YELLOW)
    return out


def sheet(kit, corners, colours, nu, nv, loose, seam=0.05, belly=0.0, mask=None):
    """Patchwork: each patch keeps its own dye and has stitched edges. corners: a b (top) d c (bottom)."""
    a, b, c, d = [np.asarray(p, float) for p in corners]
    normal = np.cross(b - a, d - a)
    normal /= np.linalg.norm(normal)
    fine = 5
    for i in range(nu):
        for j in range(nv):
            if mask is not None and not mask(i, j):
                continue
            v, uv = [], []
            for n in range(fine + 1):
                for m in range(fine + 1):
                    s, t = (i + m / fine) / nu, (j + n / fine) / nv
                    p = (a * (1 - s) + b * s) * (1 - t) + (d * (1 - s) + c * s) * t
                    v.append(p + normal * belly * math.sin(math.pi * s) * math.sin(math.pi * min(t * 1.1, 1)))
                    rim = 1.0 if m in (0, fine) or n in (0, fine) else 0.0
                    uv.append((loose(s, t), rim))
            f = []
            for n in range(fine):
                for m in range(fine):
                    q = n * (fine + 1) + m
                    f += [(q, q + 1, q + fine + 2), (q, q + fine + 2, q + fine + 1)]
            kit.add(v, f, colours[(i * 7 + j * 3 + (i * j) % 2) % len(colours)] if len(colours) > 1 else colours[0])
            kit.uv[-1] = np.array(uv, float)


PATCH = [CREAM, RED, CREAM, YELLOW, TEAL, CREAM, ORANGE]


def windmill(scene):
    """The landmark: a fat whitewashed tower behind the loft, on its own rock."""
    x, z = 3.3, -11.3
    poly = [(x + math.cos(TAU * k / 11) * 3.0, z + math.sin(TAU * k / 11) * 2.5) for k in range(11)]
    cliff(scene[""], np.array(poly), 2.6, -7.0, 77, taper=0.3, lumps=0.55, spacing=0.5, rise=0.45, tint=0.62)
    lawn(scene[""], ccw(np.array(poly)) * 0.98 + np.array([x, z]) * 0.02, 2.62, 78, 0.5)
    lathe(scene["paint"], [(1.85, 2.4), (1.83, 3.0), (1.62, 5.0), (1.42, 7.0), (1.36, 7.7), (0.0, 7.7)], 28, WHITE)
    scene["paint"].v[-1] += [x, 0, z]
    for y, rad, c in ((2.75, 1.9, dye("cfc4ac")), (5.2, 1.66, ROOF), (7.65, 1.55, dye("cfc4ac"))):
        lathe(scene["paint"], [(rad - 0.1, y - 0.12), (rad, y - 0.1), (rad, y + 0.1), (rad - 0.1, y + 0.13)], 28, c)
        scene["paint"].v[-1] += [x, 0, z]
    # Cap: rows of blue shingles.
    rows = 7
    for k in range(rows):
        r0, r1 = 1.72 * (1 - (k / rows) ** 1.6), 1.72 * (1 - ((k + 1) / rows) ** 1.6)
        y0 = 7.75 + 1.7 * k / rows
        count = max(6, int(r0 * 13))
        for i in range(count):
            a = TAU * (i + 0.5 * (k % 2)) / count
            p = np.array([x + math.cos(a) * (r0 + r1) / 2, y0 + 0.14, z + math.sin(a) * (r0 + r1) / 2])
            tilt = math.atan2(1.7 / rows, max(r0 - r1, 0.05))
            block(scene["paint"], p, (0.36, 0.05, TAU * r0 / count - 0.012), turn(-a) @ turn(0, 0, -tilt + 0.1), 0.02, i, step=0.6, chips=0, rough=0.004)
            scene["paint"].c[-1][:] = ROOF * (0.72 + 0.45 * rng(k * 40 + i).uniform())
    for y, a in ((4.2, math.pi / 2 - 0.35), (6.1, math.pi / 2 + 0.3)):
        p = np.array([x + math.cos(a) * 1.68, y, z + math.sin(a) * (1.72 if y < 5 else 1.5)])
        for s, c in ((0.62, TEAL), (0.44, dye("20304f"))):
            block(scene["paint"], p + [0, 0, 0.02 if s < 0.5 else 0], (s, s * 1.25, 0.12), turn(math.pi / 2 - a), 0.05, 4, step=0.3, chips=0, rough=0.003)
            scene["paint"].c[-1][:] = c
    tube(scene["wood"], [(x, 8.25, z), (x, 8.25, z + 1.0), (x, 8.2, z + 1.5)], [0.2, 0.17, 0.14], 12, (1, 0.66, 0.25))


def blades():
    out = Stuff()
    lathe(out["wood"], [(0.0, -0.16), (0.3, -0.16), (0.34, 0), (0.22, 0.2), (0.0, 0.26)], 16, (1, 0.0, 0.5))
    out["wood"].v[-1] = out["wood"].v[-1][:, [0, 2, 1]] * [1, -1, 1]
    for k in range(4):
        spin = turn(0, 0, TAU * k / 4 + 0.3)
        beam_kit = Stuff()
        beam(beam_kit["wood"], (0, 0.1, 0), (0, 4.1, 0), 0.15, tint=0.3)
        for y in np.arange(0.9, 4.1, 0.52):
            beam(beam_kit["wood"], (-0.1, y, 0), (1.12, y, 0), 0.055, tint=0.55, seed=int(y * 9))
        beam(beam_kit["wood"], (1.1, 0.85, 0), (1.1, 4.0, 0), 0.055, tint=0.45)
        sheet(beam_kit["cloth"], [(0.08, 3.95, 0.07), (1.08, 3.95, 0.07), (1.08, 0.95, 0.07), (0.08, 0.95, 0.07)], [PATCH[(k * 2 + i) % 7] for i in range(7)], 2, 5, lambda s, t: 0.12 * math.sin(math.pi * s), belly=0.14)
        for stuff in ("wood", "cloth"):
            out[stuff].merge(beam_kit[stuff], spin)
    return out


def vane():
    """A flying fish on an arrow. Nose along +x: it points where the wind goes."""
    kit = Kit()
    tube(kit, [(-1.15, 0, 0), (0, 0, 0), (1.2, 0, 0)], 0.04, 8, BRASS)
    tube(kit, [(1.1, 0, 0), (1.15, 0, 0), (1.55, 0, 0)], [0.02, 0.17, 0.0], 8, RED)
    body = [(-0.95, 0.42, 0), (-0.75, 0.42, 0), (-0.3, 0.44, 0), (0.2, 0.46, 0), (0.6, 0.44, 0), (0.85, 0.40, 0), (0.95, 0.39, 0)]
    tube(kit, body, [0.05, 0.12, 0.27, 0.34, 0.27, 0.14, 0.02], 16, TEAL, squash=0.62)
    v = kit.v[-1]
    kit.c[-1][v[:, 1] < 0.36] = CREAM
    for s in (-1, 1):
        kit.add([(0.35, 0.5, s * 0.15), (-0.05, 0.48, s * 0.2), (-0.55, 0.95, s * 0.85), (-0.15, 0.85, s * 0.8)], [(0, 1, 2), (0, 2, 3), (0, 2, 1), (0, 3, 2)], YELLOW)
        kit.add([(-0.85, 0.42, 0), (-1.35, 0.42 + s * 0.42, 0.02), (-1.12, 0.42, 0.02)], [(0, 1, 2), (0, 2, 1)], YELLOW)
        lathe(kit, [(0, -0.05), (0.06, -0.03), (0.07, 0.0), (0.05, 0.03), (0, 0.045)], 10, dye("1d2435"))
        kit.v[-1] = kit.v[-1][:, [0, 2, 1]] + [0.68, 0.5, s * 0.17]
    kit.add([(0.15, 0.74, 0), (-0.45, 1.05, 0), (-0.35, 0.66, 0)], [(0, 1, 2), (0, 2, 1)], ORANGE)
    lathe(kit, [(0.0, -0.3), (0.09, -0.28), (0.09, 0.1), (0.14, 0.14), (0.1, 0.2), (0.0, 0.22)], 12, BRASS)
    return kit


def cannon():
    """Bellows on a turntable, with a great brass horn. Points along +z."""
    base, horn, body, bellows = Kit(), Kit(), Kit(), Kit()
    lathe(base, [(0.0, 0.0), (0.66, 0.0), (0.7, 0.05), (0.66, 0.13), (0.5, 0.17), (0.0, 0.17)], 32, NAVY)
    lathe(base, [(0.46, 0.17), (0.5, 0.2), (0.46, 0.25), (0.0, 0.25)], 32, BRASS)
    for s in (-1, 1):
        block(body, (s * 0.44, 0.52, 0.02), (0.11, 0.66, 0.34), None, 0.04, 3, step=0.3, chips=0, rough=0.004)
        body.c[-1][:] = RED
    lathe(horn, [(0.16, -0.05), (0.18, 0.1), (0.2, 0.3), (0.26, 0.5), (0.38, 0.68), (0.58, 0.8), (0.62, 0.82), (0.6, 0.85), (0.5, 0.78), (0.3, 0.62), (0.16, 0.42), (0.0, 0.3)], 30, BRASS)
    v = horn.v[-1]
    deep = smooth(0.35, 0.8, v[:, 1])
    horn.v[-1] = np.stack([v[:, 0], v[:, 2] * -1 + 0.78, v[:, 1] + 0.28], -1)
    horn.c[-1][-30 * 4:] *= 0.45
    for y in (0.12, 0.42):
        lathe(horn, [(0.2 + y * 0.09, y - 0.03), (0.25 + y * 0.09, y), (0.2 + y * 0.09, y + 0.03)], 24, dye("c97f2a"))
        w = horn.v[-1]
        horn.v[-1] = np.stack([w[:, 0], w[:, 2] * -1 + 0.78, w[:, 1] + 0.28], -1)
    # Folds, wide at the back, hinged at the horn.
    folds = 7
    rows = []
    for k in range(folds * 2 + 1):
        t = k / (folds * 2)
        y = -0.36 + 0.72 * t
        size = 1.0 if k % 2 else 0.84
        rows.append([(x * 0.36 * size, y, z * 0.36 * size - 0.14) for x, z in ((-1, -1), (-0.6, -1.12), (0.6, -1.12), (1, -1), (0.62, 1), (-0.62, 1))])
    for k in range(folds * 2):
        a, b = rows[k], rows[k + 1]
        for i in range(6):
            j = (i + 1) % 6
            bellows.add([a[i], a[j], b[j], b[i]], [(0, 2, 1), (0, 3, 2), (0, 1, 2), (0, 2, 3)], (dye("a8432f") if k % 2 else dye("d8693f")))
    for y in (-0.4, 0.4):
        block(bellows, (0, y, -0.14), (0.84, 0.09, 0.86), None, 0.035, 5, step=0.3, chips=0, rough=0.004)
        bellows.c[-1][:] = CREAM
    bellows.v = [v + [0, 0.78, -0.12] for v in bellows.v]
    return {"cannon_base__paint": base, "cannon_horn__metal": horn, "cannon_body__paint": body, "cannon_bellows__paint": bellows}


def vent():
    frame, wheel = Kit(), Kit()
    lathe(frame, [(1.04, -0.08), (1.02, 0.07), (0.95, 0.115), (0.86, 0.105), (0.80, 0.03), (0.80, -0.05)], 40, BRASS)
    lathe(frame, [(0.81, 0.02), (0.0, 0.03)], 40, dye("17456f"))
    for k in range(8):
        a, b = TAU * k / 8, TAU * (k + 0.92) / 8
        c = (a + b) / 2
        colour = [RED, CREAM, YELLOW, CREAM, TEAL, CREAM, ORANGE, CREAM][k]
        p = lambda t, r, y: (math.cos(t) * r, y, math.sin(t) * r)
        points = np.array([(0, 0.06, 0), p(a, 0.76, 0.02), p(c, 0.78, 0.07), p(b, 0.72, 0.19), p(c, 0.38, 0.13)])
        wheel.add(points, [(0, 4, 1), (1, 4, 2), (2, 4, 3), (3, 4, 0)], colour)
        wheel.add(points - [0, 0.012, 0], [(0, 1, 4), (1, 2, 4), (2, 3, 4), (3, 0, 4)], colour * 0.6)
    lathe(wheel, [(0.0, 0.0), (0.12, 0.02), (0.12, 0.1), (0.07, 0.15), (0.0, 0.16)], 16, RED)
    return frame, wheel


def flag(kind):
    kit = Kit()
    if kind == 0:  # long striped pennant
        for k in range(6):
            x0, x1 = 0.05 + k * 0.29, 0.05 + (k + 1) * 0.29
            h0, h1 = 0.34 * (1 - k / 7), 0.34 * (1 - (k + 1) / 7)
            sheet(kit, [(x0, h0 - 0.35, 0), (x1, h1 - 0.35, 0), (x1, -h1 - 0.35, 0), (x0, -h0 - 0.35, 0)], [RED if k % 2 == 0 else CREAM], 1, 1, lambda s, t, k=k: (k + s) / 6 * 1.15)
    elif kind == 1:  # swallowtail with patches
        sheet(kit, [(0.05, 0, 0), (1.35, 0, 0), (1.35, -0.85, 0), (0.05, -0.85, 0)], [TEAL, YELLOW, TEAL, CREAM], 4, 3, lambda s, t: s * 1.1, mask=lambda i, j: not (i == 3 and j == 1))
    else:  # windsock
        for k in range(6):
            x0, x1 = 0.08 + k * 0.24, 0.08 + (k + 1) * 0.24
            r0, r1 = 0.25 - k * 0.022, 0.25 - (k + 1) * 0.022
            v, uv, f = [], [], []
            for x, rad, t in ((x0, r0, k / 6), (x1, r1, (k + 1) / 6)):
                for i in range(14):
                    a = TAU * i / 14
                    v.append((x, -0.35 + math.cos(a) * rad, math.sin(a) * rad))
                    uv.append((t * 0.95, 0))
            for i in range(14):
                j = (i + 1) % 14
                f += [(i, j, 14 + j), (i, 14 + j, 14 + i)]
            kit.add(v, f, ORANGE if k % 2 == 0 else CREAM)
            kit.uv[-1] = np.array(uv)
    return kit


def kite(kind):
    kit = Kit()
    cs = [RED, YELLOW, TEAL, CREAM] if kind == 0 else [YELLOW, BLUE, CREAM, ORANGE]
    top, left, right, low, mid = (0, 0.95, 0), (-0.72, 0.25, 0), (0.72, 0.25, 0), (0, -1.05, 0), (0, 0.25, 0.14)
    for tri, c in (((top, left, mid), cs[0]), ((top, mid, right), cs[1]), ((left, low, mid), cs[2]), ((mid, low, right), cs[3])):
        kit.add(tri, [(0, 1, 2)], c, (0.12, 0))
    tail = [(0.18 * math.sin(k * 0.9), -1.05 - k * 0.24, 0) for k in range(11)]
    for k in range(10):
        a, b = np.array(tail[k]), np.array(tail[k + 1])
        kit.add([a + [0.015, 0, 0], a - [0.015, 0, 0], b - [0.015, 0, 0], b + [0.015, 0, 0]], [(0, 1, 2), (0, 2, 3)], CREAM, (0.5 + k * 0.07, 0))
        if k % 2:
            for s in (-1, 1):
                kit.add([a, a + [s * 0.17, 0.1, 0], a + [s * 0.17, -0.08, 0]], [(0, 1, 2)], cs[(k // 2) % 4], (0.5 + k * 0.07, 0))
    return kit


def ship():
    """A sky-ship: round wooden hull, patched square sails, a bright stripe."""
    out = Stuff()
    n = 15
    rows = []
    for i in range(n):
        t = i / (n - 1)
        x = -2.6 + 5.4 * t
        wide = 0.95 * math.sin(math.pi * min(0.18 + t * 0.86, 1)) ** 0.6 + 0.03
        deep = 1.0 * math.sin(math.pi * (0.16 + 0.8 * t)) ** 0.5
        lift = 0.75 * abs(t - 0.45) ** 2 * 3
        rows.append([(x, lift + 0.55 - deep * 1.3 * math.sin(math.pi * k / 10) ** 0.8 * 1.0, -wide * math.cos(math.pi * k / 10)) for k in range(11)])
    v = np.array(rows).reshape(-1, 3)
    f = []
    for i in range(n - 1):
        for k in range(10):
            a, b, c, d = i * 11 + k, i * 11 + k + 1, (i + 1) * 11 + k + 1, (i + 1) * 11 + k
            f += [(a, b, c), (a, c, d), (a, c, b), (a, d, c)]
    out["wood"].add(v, f, (1, 0.66, 0.6))
    out["wood"].c[-1][:, 2] = 0.35 + 0.4 * (np.tile(np.arange(11), n) % 2)
    deck = [(rows[i][k][0], rows[i][k][1] - 0.15, rows[i][k][2] * 0.95) for i in range(n) for k in (0, 10)]
    out["wood"].add(deck, [q for i in range(n - 1) for q in ((i * 2, i * 2 + 1, i * 2 + 3), (i * 2, i * 2 + 3, i * 2 + 2))], (1, 0.66, 0.9))
    for x, h in ((-0.9, 4.2), (0.9, 5.0)):
        tube(out["wood"], [(x, 0, 0), (x, h / 2, 0), (x, h, 0)], [0.11, 0.09, 0.05], 8, (1, 0.66, 0.2))
        for k, (y0, y1, w) in enumerate(((h * 0.52, h * 0.16, 1.5), (h * 0.92, h * 0.56, 1.1))):
            sheet(out["cloth"], [(x + 0.05, y0, -w), (x + 0.05, y0, w), (x + 0.05, y1, w * 1.1), (x + 0.05, y1, -w * 1.1)], [PATCH[(i + k * 3 + int(h)) % 7] for i in range(7)], 4, 3, lambda s, t: 0.25 * t, belly=0.45)
            tube(out["wood"], [(x, y0, -w * 1.08), (x, y0, 0), (x, y0, w * 1.08)], 0.05, 6, (1, 0.66, 0.2))
    tube(out["wood"], [(2.6, 0.9, 0), (3.2, 1.3, 0), (3.9, 1.7, 0)], [0.08, 0.06, 0.03], 7, (1, 0.66, 0.2))
    sheet(out["cloth"], [(1.0, 4.2, 0), (3.7, 1.6, 0), (3.6, 1.5, 0), (1.1, 1.0, 0)], [RED, CREAM, YELLOW], 3, 3, lambda s, t: 0.3 * s * (1 - s) * 4, belly=0.3)
    return out


def small_things():
    out = {}
    c = Stuff()
    crate(c["wood"], (0, 0.37, 0), (0.74, 0.74, 0.74), 0, 3)
    out["crate"] = c["wood"]
    r = rng(6)
    for i in range(6):
        bit = Kit()
        spin = turn(r.uniform(0, 6), r.uniform(-0.4, 0.4), r.uniform(-0.4, 0.4))
        block(bit, (r.uniform(-0.2, 0.2), 0.15 + i * 0.09, r.uniform(-0.2, 0.2)), (0.62, 0.05, 0.16), spin, 0.012, i, step=0.3, chips=3, rough=0.01, tint=r.uniform(0.3, 0.9), moss=0.66)
        out["cratebit%d" % i] = bit
    barrel = Kit()
    profile = [(0.0, 0.0), (0.26, 0.0), (0.28, 0.02), (0.33, 0.2), (0.36, 0.43), (0.33, 0.66), (0.28, 0.84), (0.26, 0.86), (0.25, 0.80), (0.0, 0.80)]
    lathe(barrel, profile, 40, (1, 0.66, 0.5))
    v = barrel.v[-1]
    a = np.arctan2(v[:, 2], v[:, 0])
    stave = np.floor((a / TAU + 0.5) * 13)
    barrel.c[-1][:, 2] = 0.25 + 0.6 * _hash(stave, stave, stave, 2)
    for y, rad in ((0.13, 0.318), (0.30, 0.352), (0.56, 0.352), (0.73, 0.318)):
        lathe(barrel, [(rad - 0.02, y - 0.032), (rad + 0.012, y - 0.03), (rad + 0.012, y + 0.03), (rad - 0.02, y + 0.032)], 40, (1, 0.33, 0.5))
    out["barrel"] = barrel
    out["jug"] = parts.pot_mesh()
    for i, kit in enumerate(parts.shards()):
        out["jugbit%d" % i] = kit
    for kit in out.values():
        kit.v = [v * ([0.95, 0.92, 0.95] if kit is out["jug"] else [1, 1, 1]) for v in kit.v]
    pennant = Kit()
    n = 7
    pts, uv = [], []
    for j in range(n):
        t = j / (n - 1)
        w = 0.2 * (1 - t)
        for x in (-w, 0, w):
            pts.append((x, -t * 0.46, 0))
            uv.append((t * 0.55, 1.0 if x and t < 0.95 else 0.0))
    f = [q for j in range(n - 1) for k in range(2) for q in ((j * 3 + k, j * 3 + k + 1, j * 3 + k + 4), (j * 3 + k, j * 3 + k + 4, j * 3 + k + 3))]
    pennant.add(pts, f, (1, 1, 1))
    pennant.uv[-1] = np.array(uv)
    out["pennant"] = pennant
    petal = Kit()
    petal.add([(-0.07, 0, 0), (-0.02, 0.012, 0.036), (0.045, 0.03, 0.044), (0.062, 0.03, 0.0), (0.045, 0.03, -0.044), (-0.02, 0.012, -0.036)], [(0, 1, 5), (1, 2, 5), (2, 4, 5), (2, 3, 4)], (1, 1, 1))
    out["petal"] = petal
    out["tuft"] = parts.tuft_mesh()
    return out


def clouds():
    out = {}
    for n in range(3):
        r = rng(30 + n)
        shapes = [(0, 0.12, 0, 0.62, 0.42, 0.42)]
        for k in range(16):
            a = r.uniform(0, TAU)
            far = r.uniform(0.1, 0.78)
            size = r.uniform(0.2, 0.36) * (1.15 - far * 0.55)
            shapes.append((math.cos(a) * far * 1.25, r.uniform(0.05, 0.62) * (1.1 - far), math.sin(a) * far * 0.6, size * 1.1, size, size))
        v, f = parts.blob(shapes, 0.045, 0.35, 3)
        v = v + vertex_normals(v, f) * (fbm(v, 4.0, 3, n) * 0.07)[:, None]
        kit = Kit()
        kit.add(v, f, (1, 1, 1))
        out["cloud%d" % n] = kit
    return out


def scenery():
    scene = Stuff()
    windmill(scene)
    # Flag poles and the vane's mast; positions match gale_look.gd.
    for x, y, z, h in ((-4.75, 1.7, -7.7, 3.4), (6.0, 3.3, -7.6, 3.0), (-12.0, 0.9, -3.1, 3.0), (12.1, 0.5, -2.0, 2.9), (0.75, 1.7, -8.5, 5.0)):
        thick = 0.07 if h < 4 else 0.13
        tube(scene["wood"], [(x, y - 0.6, z), (x, y + h * 0.5, z), (x, y + h, z)], [thick * 1.25, thick, thick * 0.8], 10, (1, 0.66, 0.35))
        lathe(scene["paint"], [(0, -0.09), (0.08, -0.05), (0.1, 0.0), (0.07, 0.07), (0, 0.1)], 12, BRASS)
        scene["paint"].v[-1] += [x, y + h + 0.02, z]
    # Perches for poles that stand just off the walkable floor.
    for i, (x, z, top) in enumerate(((-4.85, -7.9, 1.65), (0.75, -8.7, 1.65), (12.25, -2.1, 0.45), (-12.2, -3.2, 0.85))):
        parts.spire(scene[""], x, z, top, 0.62, 90 + i, bottom=-3.6, taper=0.35, tint=0.6)
    # Far islands with little houses.
    r = rng(44)
    for i, (x, y, z, s) in enumerate(((-21, 0.5, -24, 3.6), (19, 2.2, -27, 3.8), (-33, 3.0, -46, 5.4), (38, 1.0, -48, 6.0), (7, 4.5, -48, 4.6), (-20, -3.4, -3, 2.0), (21, -3.0, -5, 2.2))):
        poly = np.array([(x + math.cos(TAU * k / 9) * s * r.uniform(0.8, 1.1), z + math.sin(TAU * k / 9) * s * 0.8 * r.uniform(0.8, 1.1)) for k in range(9)])
        cliff(scene[""], poly, y, y - s * 1.7, 200 + i, taper=0.12, lumps=0.8, spacing=0.7, rise=0.6, tint=0.62)
        lawn(scene[""], ccw(poly) * 0.97 + np.array([x, z]) * 0.03, y + 0.04, 210 + i, 0.7)
        for k in range(3 if s > 3 else 0):
            hx, hz = x + r.uniform(-0.5, 0.5) * s, z + r.uniform(-0.3, 0.45) * s
            w, h, yaw = r.uniform(0.9, 1.3), r.uniform(0.9, 1.5), r.uniform(-0.6, 0.6)
            block(scene["paint"], (hx, y + h / 2, hz), (w, h, w), turn(yaw), 0.05, k, step=0.6, chips=0)
            scene["paint"].c[-1][:] = WHITE
            lathe(scene["paint"], [(w * 0.92, 0), (w * 0.5, 0.42 * w), (0.0, 0.9 * w)], 4, [RED, ROOF, ORANGE][k % 3])
            scene["paint"].v[-1] = scene["paint"].v[-1] @ turn(yaw + math.pi / 4).T + [hx, y + h, hz]
        for k in range(int(s * 2)):
            a = r.uniform(0, TAU)
            p = np.array([x + math.cos(a) * s * 0.72, y, z + math.sin(a) * s * 0.55])
            h = r.uniform(0.8, 1.5)
            for j in range(3):
                lathe(scene["paint"], [(0.42 * h * (1 - j * 0.24), 0), (0.0, 0.62 * h)], 8, dye("4f9a4a") * r.uniform(0.75, 1.1))
                scene["paint"].v[-1] += p + [0, h * (0.2 + 0.3 * j), 0]
    # Boxes of flowers and laundry by the mill, out of the way of the fight.
    sheet(scene["cloth"], [(1.6, 5.9, -8.35), (2.35, 5.85, -8.4), (2.35, 5.0, -8.4), (1.6, 5.05, -8.35)], [CREAM], 1, 1, lambda s, t: t * 0.7)
    return scene


def shade(groups, solids, rays):
    tree = tree_of(solids)
    for name, kit in groups:
        v, f, c, uv = kit.arrays()
        n = vertex_normals(v, f)
        ao = ambient(v, n, tree, rays)
        c = c.copy()
        if name.endswith("__paint") or name.endswith("__metal"):
            c *= (0.5 + 0.5 * ao)[:, None]
        elif name.endswith("__wood"):
            c[:, 0] = ao
        else:
            up = smooth(0.25, 0.85, n[:, 1])
            patch = fbm(v, 0.5, 4, 77) + 0.35 * fbm(v, 1.9, 3, 78)
            grown = smooth(0.15, 0.7, patch + (1 - ao) * 0.7 - 0.15) * up * 0.55
            hang = smooth(-0.1, 0.5, patch + 0.1) * smooth(-0.2, 0.35, n[:, 1]) * smooth(-2.4, -0.4, v[:, 1]) * 0.6
            turf = np.where(c[:, 1] > 0.9, 1.0, 0)
            c = np.stack([ao, np.clip(np.maximum.reduce([grown, hang, turf]), 0, 1), c[:, 2]], -1)
        kit.v, kit.f, kit.uv, kit.c = [v], [f], [uv], [c]


def grass_points(kits):
    r = rng(55)
    out = {}
    for name, kit in kits.items():
        v, f, c, _ = kit.arrays()
        tri = v[f]
        n = triangle_normals(v, f)
        size = np.linalg.norm(n, axis=1) / 2
        near_top = tri[:, :, 1].mean(1)
        weight = size * (n[:, 1] / np.maximum(size * 2, 1e-9) > 0.7) * (c[f, 1].mean(1) > 0.85) * (np.abs(near_top - CHUNKS[name]["y"]) < 0.12) * smooth(0.35, 0.8, c[f, 0].mean(1))
        if weight.sum() <= 0:
            continue
        # Most of it round the rim and the stones, so the floor under the fight stays calm.
        poly = outline(CHUNKS[name])
        middle = poly.mean(0)
        at = tri.mean(1)
        weight *= 0.35 + smooth(0.3, 0.9, np.hypot(at[:, 0] - middle[0], at[:, 2] - middle[1]) / np.linalg.norm(poly - middle, axis=1).min())
        count = int(min(weight.sum() * 34, 420))
        pick = r.choice(len(f), count, p=weight / weight.sum())
        a, b = r.uniform(size=(2, count))
        flip = a + b > 1
        a[flip], b[flip] = 1 - a[flip], 1 - b[flip]
        p = tri[pick, 0] + (tri[pick, 1] - tri[pick, 0]) * a[:, None] + (tri[pick, 2] - tri[pick, 0]) * b[:, None]
        # Never through a paving stone.
        out[name] = [[round(float(x), 3) for x in (*q, r.uniform(0, TAU), r.uniform(0.5, 1.05))] for q in p]
    return out


def main():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    named = {}
    stone = {}
    for i, chunk in enumerate(LAYOUT["chunks"]):
        for stuff, kit in island(chunk, i).items():
            named[chunk["id"] + ("__" + stuff if stuff else "")] = kit
            if not stuff:
                stone[chunk["id"]] = kit
    say("islands")
    for data in LAYOUT["bridges"]:
        for stuff, kit in rope_bridge(data).items():
            named[data["id"] + "__" + stuff] = kit
    scene = scenery()
    for stuff, kit in scene.items():
        named["scenery" + ("__" + stuff if stuff else "")] = kit
    say("scenery")
    solid = [kit for name, kit in named.items() if not name.endswith("__cloth")]
    shade([(n, k) for n, k in named.items() if not n.endswith("__cloth")], solid, 8 if FAST else 16)
    say("shaded", sum(k.n for k in solid))
    json.dump(grass_points(stone), open(OUT + "/gale_scatter.json", "w"), separators=(",", ":"))
    loose = dict(cannon())
    loose["vent__paint"], loose["pinwheel__paint"] = vent()
    for stuff, kit in blades().items():
        loose["blades__" + stuff] = kit
    loose["vane__metal"] = vane()
    for stuff, kit in ship().items():
        loose["ship__" + stuff] = kit
    for k in range(3):
        loose["flag%d__cloth" % k] = flag(k)
    for k in range(2):
        loose["kite%d__cloth" % k] = kite(k)
    loose.update(small_things())
    for name in ("crate", "barrel", "jug"):
        v, f, c, uv = loose[name].arrays()
        c = c.copy()
        c[:, 0] = np.minimum(c[:, 0], ambient(v, vertex_normals(v, f), tree_of([loose[name], parts.ground_plane(-0.01)]), 10, 0.6))
        kit = loose[name]
        kit.v, kit.f, kit.c, kit.uv = [v], [f], [c], [uv]
    loose.update(clouds())
    named.update(loose)
    objects = []
    for name, kit in named.items():
        soft = name.startswith(("cloud", "tuft", "petal", "pennant")) or name.endswith("__cloth")
        objects.append(to_object(name, kit, 180 if soft else 40, not soft))
    say("triangles", sum(len(o.data.polygons) for o in objects))
    for obj in objects:
        if len(obj.data.polygons) > 12000:
            print("  %-22s %7d" % (obj.name, len(obj.data.polygons)))
    export(OUT + "/gale.glb", objects)
    say("done")


from kit import _hash  # noqa: E402
main()
