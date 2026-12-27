"""Builds levels/gravity/star.glb: the floating observatory, its orrery, toys and far planets.
blender -b --factory-startup -P art/gravity/build_star.py
Vertex colour is the paint. UV.x is how open to the light a point is, UV.y what it is made of:
0 marble, 0.25 brass, 0.5 felt, 0.75 inlaid floor, 1 lamp."""
import json
import math
import os
import sys
import time

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.append(os.path.join(HERE, "../arena"))
import bpy
import numpy as np
from kit import TAU, Kit, ambient, block, export, lathe, noise, rng, slab, smooth, to_object, tree_of, tube, turn, vertex_normals

OUT = os.path.join(HERE, "../../levels/gravity")
DATA = json.load(open(OUT + "/star_layout.json"))
START = time.time()
MARBLE, BRASS, FELT, INLAY, LAMP = 0.0, 0.25, 0.5, 0.75, 1.0

CREAM = (0.93, 0.87, 0.78)
IVORY = (0.86, 0.79, 0.74)
NAVY = (0.16, 0.15, 0.33)
DEEP = (0.10, 0.09, 0.22)
GOLD = (0.93, 0.68, 0.30)
COPPER = (0.80, 0.44, 0.28)
TEAL = (0.16, 0.50, 0.53)
WINE = (0.62, 0.17, 0.30)
MUSTARD = (0.90, 0.62, 0.20)
PAPER = (0.95, 0.90, 0.77)


def paint(kit, source, colour, stuff, basis=np.eye(3), at=(0, 0, 0)):
    v, f, _, _ = source.arrays()
    c = np.asarray(colour, float)
    kit.add(v @ np.asarray(basis).T + np.asarray(at), f, c, (1.0, stuff))


def polar(a, r, y):
    return np.array([math.cos(math.radians(a)) * r, y, math.sin(math.radians(a)) * r])


def out_basis(a, tilt=0.0):
    """Local +Z points outward along the bearing, +X along the rim."""
    return turn(yaw=math.pi / 2 - math.radians(a)) @ turn(pitch=tilt)


def sweep(kit, profile, a0, a1, colour, stuff, step=2.5, caps=True, closed=True):
    """Drags an outline of (radius, height) along an arc."""
    profile = np.asarray(profile, float)
    n = max(1, round((a1 - a0) / step))
    m = len(profile)
    v = np.array([polar(a, r, y) for a in np.linspace(a0, a1, n + 1) for r, y in profile])
    faces = []
    x, y = profile.T
    ccw = np.sum(x * np.roll(y, -1) - np.roll(x, -1) * y) > 0
    for k in range(n):
        for i in range(m if closed else m - 1):
            j = (i + 1) % m
            a, b, c, d = k * m + i, k * m + j, (k + 1) * m + j, (k + 1) * m + i
            faces += [(a, b, c), (a, c, d)] if not ccw else [(a, c, b), (a, d, c)]
    if caps and a1 - a0 < 359:
        for k, flip in ((0, ccw), (n, not ccw)):
            base = len(v)
            ring = v[k * m:(k + 1) * m]
            v = np.vstack([v, ring, ring.mean(0)[None]])
            for i in range(m):
                j = (i + 1) % m
                faces.append((base + i, base + j, base + m) if flip else (base + j, base + i, base + m))
    kit.add(v, faces, colour, (1.0, stuff))


def bead(r, y, size, sides=8):
    return [(r + math.cos(t) * size, y + math.sin(t) * size) for t in np.linspace(0, TAU, sides, endpoint=False)]


def star_outline(points=5, big=1.0, small=0.45, soft=3):
    out = []
    for i in range(points * 2):
        t = TAU * i / (points * 2)
        r = big if i % 2 == 0 else small
        out.append((math.sin(t) * r, -math.cos(t) * r))
    return np.array(out)


def puff(kit, outline, thick, colour, stuff, basis=np.eye(3), at=(0, 0, 0), dome=0.5, sides=True):
    """A flat outline in x,z with a rounded, pillowy top facing +Y (both sides if asked)."""
    p = np.asarray(outline, float)
    if np.sum(p[:, 0] * np.roll(p[:, 1], -1) - np.roll(p[:, 0], -1) * p[:, 1]) < 0:
        p = p[::-1]
    # Finer outline with softened corners.
    fine = []
    for i in range(len(p)):
        a, b, c = p[i - 1], p[i], p[(i + 1) % len(p)]
        for t in (0.72, 0.9):
            fine.append(a + (b - a) * t)
        fine.append(b + (a + c - 2 * b) * 0.06)
        for t in (0.1, 0.28):
            fine.append(b + (c - b) * t)
    p = np.array(fine)
    m = len(p)
    mid = p.mean(0)
    rows = []
    levels = [(1.0, 0.0), (0.97, 0.45), (0.86, 0.8), (0.6, 1.0 + dome * 0.25), (0.3, 1.0 + dome * 0.45)]
    for k, h in levels:
        q = mid + (p - mid) * k
        rows.append(np.stack([q[:, 0], np.full(m, h * thick), q[:, 1]], -1))
    v = np.vstack(rows + [[[mid[0], thick * (1 + dome * 0.5), mid[1]]]])
    faces = []
    for k in range(len(rows) - 1):
        for i in range(m):
            j = (i + 1) % m
            a, b, c, d = k * m + i, k * m + j, (k + 1) * m + j, (k + 1) * m + i
            faces += [(a, c, b), (a, d, c)]
    last = (len(rows) - 1) * m
    faces += [(last + i, m * len(rows), last + (i + 1) % m) for i in range(m)]
    if sides:
        n = len(v)
        under = v.copy()
        under[:, 1] *= -1
        faces = faces + [(a + n, c + n, b + n) for a, b, c in faces]
        v = np.vstack([v, under])
    kit.add(v @ np.asarray(basis).T + np.asarray(at), faces, colour, (1.0, stuff))


def box(kit, centre, size, colour, stuff, basis=None, bevel=0.04, seed=0):
    k = Kit()
    block(k, (0, 0, 0), size, None, bevel, seed, step=0.5, chips=0, rough=0.0)
    paint(kit, k, colour, stuff, np.eye(3) if basis is None else basis, centre)


def turned(kit, profile, colour, stuff, sides=32, basis=np.eye(3), at=(0, 0, 0)):
    k = Kit()
    lathe(k, profile, sides)
    paint(kit, k, colour, stuff, basis, at)


def rod(kit, path, radii, colour, stuff, sides=8):
    k = Kit()
    tube(k, path, radii, sides)
    paint(kit, k, colour, stuff)


# ------------------------------------------------------------------ floors
def tiles(kit, a0, a1, r0, r1, y, rows, step, tones, seed):
    r = rng(seed)
    edges = np.linspace(r0, r1, rows + 1)
    for k in range(rows):
        shift = 0
        a = a0
        while a < a1 - 0.01:
            b = min(a1, a + step)
            arc = np.linspace(a, b, 5)
            poly = [polar(t, edges[k], 0)[[0, 2]] for t in arc[::-1]] + [polar(t, edges[k + 1], 0)[[0, 2]] for t in arc]
            s = Kit()
            slab(s, np.array(poly), y, 0.10, int(r.integers(1e6)), gap=0.012, bevel=0.022, tilt=0.0015, chip=0.0, spacing=0.3)
            tone = np.array(tones[(k + round((a - a0) / step)) % len(tones)]) * r.uniform(0.92, 1.06)
            paint(kit, s, np.clip(tone, 0, 1), INLAY)
            a = b


def skirt(kit, a0, a1, r, y, deep, inward, seed):
    """The side of a floor: cream cornice, dark frieze with brass stars, brass lip. inward flips it to face the middle."""
    s = -1.0 if inward else 1.0

    def p(out, h):
        return (r + s * out, h)

    sweep(kit, [p(-0.5, y - 0.05), p(0.0, y - 0.05), p(0.05, y - 0.09), p(0.05, y - 0.2), p(0.0, y - 0.26), p(-0.06, y - 0.3), p(-0.5, y - 0.3)], a0, a1, CREAM, MARBLE)
    sweep(kit, bead(r + s * 0.035, y - 0.045, 0.055), a0, a1, GOLD, BRASS)
    sweep(kit, [p(-0.5, y - 0.28), p(-0.1, y - 0.28), p(-0.1, y - deep + 0.1), p(-0.5, y - deep + 0.1)], a0, a1, NAVY, MARBLE)
    sweep(kit, [p(-0.5, y - deep + 0.14), p(-0.02, y - deep + 0.14), p(0.03, y - deep + 0.08), p(0.0, y - deep), p(-0.5, y - deep)], a0, a1, IVORY, MARBLE)
    if deep < 0.7:
        return
    middle = y - 0.29 - (deep - 0.43) / 2
    for a in np.arange(a0 + 5, a1, 10):
        way = out_basis(a + (180 if inward else 0))
        spot = polar(a, r - s * 0.1, middle)
        size = min(0.2, (deep - 0.45) * 0.36)
        puff(kit, star_outline(5, size, size * 0.5), 0.045, GOLD, BRASS, way @ turn(pitch=math.pi / 2), spot, sides=False)
    for a in np.arange(a0, a1 + 1, 10):
        t = min(max(a, a0 + 0.9), a1 - 0.9)
        box(kit, polar(t, r - s * 0.08, middle), (0.2, deep - 0.4, 0.14), CREAM, MARBLE, out_basis(t), 0.03, int(a) + seed)


def belly(kit, a0, a1, r0, r1, top, low):
    """Rounded hull underneath, with brass ribs."""
    curve = [(r0 + (r1 - r0) * math.sin(t) ** 0.8, top - (top - low) * math.cos(t)) for t in np.linspace(0, math.pi / 2, 7)]
    sweep(kit, [(r0, top)] + curve, a0, a1, DEEP, MARBLE, step=5)
    for a in np.arange(a0, a1 + 1, 20):
        t = min(max(a, a0 + 0.8), a1 - 0.8)
        rod(kit, [polar(t, r + 0.02, y - 0.02) for r, y in curve], 0.06, COPPER, BRASS, 6)


LAPIS = [(0.21, 0.22, 0.45), (0.24, 0.25, 0.49)]
DUSK = [(0.55, 0.49, 0.62), (0.49, 0.44, 0.59), (0.52, 0.46, 0.57)]
SEA = [(0.20, 0.41, 0.49), (0.24, 0.46, 0.53)]
ROSE = [(0.62, 0.43, 0.50), (0.56, 0.38, 0.47)]


def floor(chunk, index):
    kit = Kit()
    kind = chunk["kind"]
    if kind == "core":
        tiles(kit, 0, 360, 1.0, 2.45, 0.0, 1, 30, LAPIS, 1)
        tiles(kit, 0, 360, 2.45, 4.72, 0.0, 2, 20, LAPIS, 2)
        sweep(kit, [(4.72, -0.1), (4.72, -0.012), (4.76, 0.0), (4.86, 0.0), (4.895, -0.012), (4.895, -0.1)], 0, 360, GOLD, BRASS, caps=False)
        sweep(kit, [(0.0, -0.08), (4.9, -0.08), (4.9, -1.0), (0.0, -1.0)], 0, 360, NAVY, MARBLE, step=5, caps=False)
        turned(kit, [(0.0, -5.4), (0.16, -5.2), (0.3, -4.9), (0.2, -4.6), (0.5, -4.4), (0.9, -3.9), (0.8, -3.5), (1.6, -3.2), (3.0, -2.4), (4.3, -1.6), (4.8, -1.0)], DEEP, MARBLE, 48)
        for y, r in ((-4.4, 0.55), (-3.35, 1.25), (-1.35, 4.62)):
            sweep(kit, bead(r, y, 0.1), 0, 360, GOLD, BRASS, step=6, caps=False)
        return kit
    a0, a1, r0, r1, y = chunk["from"], chunk["to"], chunk["r0"], chunk["r1"], chunk["y"]
    if kind == "mid":
        tiles(kit, a0, a1, r0, r1, y, 3, 10, DUSK, 10 + index)
        sweep(kit, [(r0 + 0.02, -0.06), (r1 - 0.02, -0.06), (r1 - 0.02, -0.9), (r0 + 0.02, -0.9)], a0, a1, NAVY, MARBLE)
        belly(kit, a0, a1, r0, r1, -0.85, -2.1)
    elif kind == "apron":
        tiles(kit, a0, a1, r0, r1 - 0.1, y, 2, 10, SEA, 10 + index)
        sweep(kit, [(r0 + 0.02, -0.06), (r1 - 0.4, -0.06), (r1 - 0.4, -0.9), (r0 + 0.02, -0.9)], a0, a1, NAVY, MARBLE)
        skirt(kit, a0, a1, r1 - 0.04, y, 1.15, False, index)
        belly(kit, a0, a1, r0, r1 - 0.12, -1.1, -2.3)
    else:
        tones = SEA if kind == "ring" else ROSE
        steps = next((s for s in DATA["ramps"] if s["chunk"] == chunk["id"]), None)
        spans = [(a0, steps["from"]), (steps["to"], a1)] if steps else [(a0, a1)]
        for s0, s1 in spans:
            tiles(kit, s0, s1, r0 + 0.08, r1 - 0.1, y, 3, 10, tones, 10 + index)
            sweep(kit, [(r0 + 0.3, y - 0.06), (r1 - 0.4, y - 0.06), (r1 - 0.4, -0.9), (r0 + 0.3, -0.9)], s0, s1, NAVY, MARBLE)
            skirt(kit, s0, s1, r0 + 0.04, y, y + 0.1, True, index)
        if steps:
            stairs(kit, steps, tones, y, r1)
        skirt(kit, a0, a1, r1 - 0.04, y, 1.15, False, index + 40)
        sweep(kit, [(r0 + 0.3, y - 0.9), (r1 - 0.2, y - 0.9), (r1 - 0.45, -1.0), (r0 + 0.1, -1.0)], a0, a1, NAVY, MARBLE)
        belly(kit, a0, a1, r0, r1 - 0.3, -0.95, -2.3)
        # Pilasters where this height meets a lower neighbour.
        for end in (a0, a1):
            t = end + (1.2 if end == a0 else -1.2)
            for r in np.arange(r0 + 0.5, r1 - 0.2, 0.9):
                box(kit, polar(t, r, y - 0.62), (0.16, 0.95, 0.3), CREAM, MARBLE, out_basis(t), 0.03, 3)
    for data in DATA["blocks"]:
        if data["chunk"] == chunk["id"]:
            cover(kit, data)
    return kit


def stairs(kit, steps, tones, y, r1):
    a0, a1, r0, top = steps["from"], steps["to"], steps["r0"], steps["r1"]
    count = steps["steps"]
    deep = (top - r0) / count
    tiles(kit, a0, a1, top, r1 - 0.1, y, 1, 10, tones, 77)
    for i in range(count):
        h = y * (i + 1) / count - y / count * 0.42
        r = r0 + deep * i
        sweep(kit, [(r + 0.03, -0.1), (r + 0.03, h - 0.03), (r + 0.06, h), (r1 - 0.5 if i == count - 1 else r + deep + 0.08, h), (r1 - 0.5 if i == count - 1 else r + deep + 0.08, -0.1)], a0 + 0.9, a1 - 0.9, IVORY, MARBLE)
        sweep(kit, bead(r + 0.05, h - 0.02, 0.035), a0 + 0.9, a1 - 0.9, GOLD, BRASS)
    for a in (a0 + 0.35, a1 - 0.35):
        rod(kit, [polar(a, r0 - 0.02, 0.16), polar(a, top, y + 0.12), polar(a, top + 0.3, y + 0.12)], 0.085, GOLD, BRASS, 8)
        turned(kit, [(0, -0.16), (0.13, -0.1), (0.16, 0), (0.12, 0.12), (0, 0.17)], GOLD, BRASS, 14, at=polar(a, r0 - 0.02, 0.2))


def cover(kit, data):
    spot = np.array([data["x"], data["y"], data["z"]])
    w, h, d = data["size"]
    if data["kind"] == "books":
        base = turn(yaw=data["yaw"])
        for i, (tone, yaw, size) in enumerate([(TEAL, 0.0, 1.0), (WINE, 0.13, 0.95), (MUSTARD, -0.1, 0.88)]):
            book(kit, spot + [0, h / 3 * i, 0], (w * size, h / 3, d * size), tone, base @ turn(yaw=yaw), i)
    elif data["kind"] == "drum":
        r = w / 2
        turned(kit, [(r * 0.98, 0.0), (r * 0.98, 0.1), (r * 0.84, 0.17), (r * 0.8, h - 0.2), (r * 0.98, h - 0.1), (r * 0.98, h - 0.03), (r * 0.9, h)], CREAM, MARBLE, 36, at=spot)
        turned(kit, [(r * 0.9, h - 0.01), (0.0, h)], (0.30, 0.31, 0.55), MARBLE, 36, at=spot)
        for y in (0.13, h - 0.07):
            ring = Kit()
            sweep(ring, bead(r * 0.96, y, 0.045), 0, 360, GOLD, BRASS, step=10, caps=False)
            paint(kit, ring, GOLD, BRASS, at=spot)
        for i in range(8):
            a = 360 / 8 * i
            puff(kit, star_outline(5, 0.13, 0.065), 0.04, GOLD, BRASS, out_basis(a) @ turn(pitch=math.pi / 2), spot + polar(a, r * 0.8, h * 0.5), sides=False)
        puff(kit, star_outline(8, r * 0.7, r * 0.3), 0.012, GOLD, BRASS, at=spot + [0, h, 0], sides=False, dome=0.1)
    elif data["kind"] == "mount":
        telescope(kit, spot, w / 2, h)


def book(kit, at, size, tone, basis, seed):
    w, h, d = size
    for y in (0.03, h - 0.03):
        box(kit, at + basis @ np.array([0, y, 0]), (w, 0.06, d), tone, FELT, basis, 0.025, seed)
    box(kit, at + basis @ np.array([-w / 2 + 0.05, h / 2, 0]), (0.1, h, d), tone, FELT, basis, 0.045, seed)
    box(kit, at + basis @ np.array([0.03, h / 2, 0]), (w - 0.16, h - 0.08, d - 0.1), PAPER, MARBLE, basis, 0.015, seed)
    for x in (-w * 0.38, w * 0.38):
        for z in (-d * 0.38, d * 0.38):
            box(kit, at + basis @ np.array([x * 1.08, h, z * 1.08]), (0.13, 0.03, 0.13), GOLD, BRASS, basis, 0.012, seed)
    puff(kit, star_outline(5, min(w, d) * 0.26, min(w, d) * 0.13), 0.02, GOLD, BRASS, basis, at + np.array([0, h, 0]), sides=False, dome=0.2)


def telescope(kit, spot, r, h):
    turned(kit, [(r, 0), (r, 0.12), (r * 0.8, 0.2), (r * 0.72, h - 0.18), (r * 0.9, h - 0.08), (r * 0.9, h), (0, h)], CREAM, MARBLE, 36, at=spot)
    turned(kit, [(0.34, h), (0.3, h + 0.5), (0.36, h + 0.55), (0.2, h + 0.75), (0, h + 0.8)], GOLD, BRASS, 24, at=spot)
    way = turn(yaw=-0.62) @ turn(pitch=0.72)
    # Lies along local -Z, up and to the back left, narrow end toward the players.
    flat = turn(pitch=-math.pi / 2)
    hub = spot + [0, h + 1.15, 0]
    body = [(0.0, -1.75), (0.13, -1.75), (0.17, -1.7), (0.17, -1.5), (0.13, -1.45), (0.13, -1.1), (0.24, -1.05), (0.24, -0.2), (0.36, -0.12), (0.36, 1.5), (0.46, 1.6), (0.5, 2.1), (0.44, 2.1), (0.4, 1.95), (0.0, 1.95)]
    turned(kit, body, WINE, MARBLE, 32, way @ flat, hub)
    for y, size in ((-1.6, 0.2), (-1.08, 0.255), (-0.2, 0.3), (-0.12, 0.375), (0.7, 0.375), (1.52, 0.41), (2.08, 0.5)):
        ring = Kit()
        turned(ring, [(size, -0.06), (size + 0.045, -0.04), (size + 0.045, 0.04), (size, 0.06)], GOLD, BRASS, 32)
        paint(kit, ring, GOLD, BRASS, way @ flat, hub + (way @ flat) @ np.array([0, y, 0]))
    lens = Kit()
    turned(lens, [(0.41, 1.96), (0.25, 2.03), (0, 2.06)], (0.5, 0.9, 1.0), LAMP, 24)
    paint(kit, lens, (0.45, 0.85, 1.0), LAMP, way @ flat, hub)
    rod(kit, [hub + way @ np.array([-0.45, 0, 0]), hub + way @ np.array([0.45, 0, 0])], 0.12, GOLD, BRASS, 12)
    gear(kit, hub + way @ np.array([0.5, 0, 0]), 0.42, 12, way @ turn(roll=math.pi / 2), 0.1)


def gear(kit, at, r, teeth, basis, thick, colour=GOLD):
    turned(kit, [(r * 0.62, -thick / 2), (r, -thick / 2), (r, thick / 2), (r * 0.62, thick / 2), (r * 0.62, -thick / 2)], colour, BRASS, teeth * 3, basis, at)
    for i in range(teeth):
        t = TAU * i / teeth
        box(kit, at + basis @ np.array([math.cos(t) * r * 1.04, 0, math.sin(t) * r * 1.04]), (r * 0.24, thick, r * 0.26), colour, BRASS, basis @ turn(yaw=-t), 0.02, i)
    for i in range(4):
        t = TAU * i / 4
        rod(kit, [at, at + basis @ np.array([math.cos(t) * r * 0.7, 0, math.sin(t) * r * 0.7])], thick * 0.4, colour, BRASS, 6)


# ------------------------------------------------------------------ planets
def cushion(kit, tones, seed, buttons=26, wide=1.75, tall=0.9, bands=5):
    """A stuffed planet: tufted where the buttons pull it in, stitched into bands."""
    rows, sides = 56, 96
    v, c = [], []
    r = rng(seed)
    points = []
    for i in range(buttons):
        h = 1 - 2 * (i + 0.5) / buttons
        points.append((math.sqrt(1 - h * h) * math.cos(i * 2.39996), h, math.sqrt(1 - h * h) * math.sin(i * 2.39996)))
    points = np.array(points)
    for i in range(rows + 1):
        t = math.pi * i / rows
        for j in range(sides):
            a = TAU * j / sides
            v.append((math.sin(t) * math.cos(a), math.cos(t), math.sin(t) * math.sin(a)))
    v = np.array(v)
    e = 2.6
    swell = (np.hypot(v[:, 0], v[:, 2]) ** e + np.abs(v[:, 1]) ** e) ** (-1 / e)
    gap = np.arccos(np.clip(v @ points.T, -1, 1))
    first = np.sort(gap, axis=1)
    dent = np.exp(-(first[:, 0] / 0.13) ** 2) * 0.10 + np.exp(-((first[:, 1] - first[:, 0]) / 0.055) ** 2) * 0.022 * smooth(0.6, 0.1, first[:, 0])
    band = np.floor((v[:, 1] * 0.5 + 0.5 + noise(v, 1.6, seed) * 0.05) * bands * 0.999).astype(int)
    colours = np.array([tones[b % len(tones)] for b in np.clip(band, 0, bands - 1)])
    p = v * (swell * (1 - dent))[:, None] * np.array([wide, tall, wide]) - np.array([0, tall, 0])
    f = []
    for i in range(rows):
        for j in range(sides):
            k = (j + 1) % sides
            a, b, d, g = i * sides + j, i * sides + k, (i + 1) * sides + k, (i + 1) * sides + j
            f += [(a, b, d), (a, d, g)]
    kit.add(p, f, colours, (1.0, FELT))
    for q in points:
        s = (np.hypot(q[0], q[2]) ** e + abs(q[1]) ** e) ** (-1 / e) * 0.915
        at = q * s * np.array([wide, tall, wide]) - np.array([0, tall, 0])
        n = q / np.array([wide, tall, wide])
        n /= np.linalg.norm(n)
        side = np.cross(n, [0.3, 0.2, 1.0])
        side /= np.linalg.norm(side)
        turned(kit, [(0.1, -0.03), (0.105, 0.02), (0.085, 0.045), (0.05, 0.03), (0, 0.025)], GOLD, BRASS, 14, np.stack([side, n, np.cross(side, n)], 1), at)


def planets():
    out = {}
    rows = [([(0.93, 0.47, 0.36), (0.98, 0.76, 0.50), (0.88, 0.38, 0.36), (0.98, 0.70, 0.45), (0.80, 0.33, 0.38)], 1),
            ([(0.36, 0.76, 0.68), (0.55, 0.86, 0.72), (0.30, 0.66, 0.68)], 2),
            ([(0.72, 0.58, 0.92), (0.84, 0.72, 0.96), (0.62, 0.50, 0.86)], 3)]
    for i, (tones, seed) in enumerate(rows):
        kit = out["planet%d" % i] = Kit()
        cushion(kit, tones, seed)
        if i != 1:
            # A quilted ring, worn at a jaunty angle and low enough to step over.
            ring = Kit()
            turned(ring, [(1.86, -0.03), (2.35, -0.06), (2.42, 0.0), (2.35, 0.06), (1.86, 0.03)], (0.98, 0.86, 0.55), FELT, 72)
            sweep(ring, bead(2.42, 0.0, 0.05), 0, 360, WINE if i == 0 else TEAL, FELT, step=5, caps=False)
            v, f, c, uv = ring.arrays()
            tilt = turn(roll=0.13 if i == 0 else -0.16)
            kit.add(v @ tilt.T + [0, -0.98, 0], f, c, uv)
        else:
            for a in range(0, 360, 24):
                puff(kit, star_outline(5, 0.15, 0.075), 0.05, (1.0, 0.93, 0.7), FELT, out_basis(a) @ turn(pitch=math.pi / 2), polar(a, 1.7, -0.78 - 0.16 * math.sin(a)), sides=False)
    arm = out["arm"] = Kit()
    for z in (-0.16, 0.16):
        rod(arm, [(2.0, -2.9, z), (7.0, -3.35, z), (11.4, -3.2, z), (12.7, -2.75, z), (13.1, -1.7, z * 0.4)], 0.085, GOLD, BRASS, 8)
    for x in np.arange(3.0, 12.0, 1.1):
        box(arm, (x, -3.15 - 0.1 * math.sin(x), 0), (0.1, 0.1, 0.4), COPPER, BRASS, None, 0.02, 1)
    gear(arm, np.array([12.0, -3.05, 0]), 0.62, 14, turn(pitch=math.pi / 2), 0.14)
    gear(arm, np.array([11.1, -3.2, 0.12]), 0.36, 9, turn(pitch=math.pi / 2), 0.12, COPPER)
    turned(arm, [(0.0, -2.1), (0.5, -2.0), (0.62, -1.85), (0.5, -1.7), (0.2, -1.62)], GOLD, BRASS, 24, at=(13.1, 0, 0))
    return out


# ------------------------------------------------------------------ the dial
def dial():
    out = {}
    base = out["dial_base"] = Kit()
    turned(base, [(1.12, 0.0), (1.12, 0.1), (1.0, 0.16), (0.84, 0.2), (0.78, 0.42), (0.62, 0.55), (0.62, 0.62), (0, 0.62)], CREAM, MARBLE, 48)
    for r, y, s in ((1.08, 0.12, 0.05), (0.8, 0.4, 0.04), (0.62, 0.6, 0.05)):
        sweep(base, bead(r, y, s), 0, 360, GOLD, BRASS, step=6, caps=False)
    for a in range(0, 360, 45):
        puff(base, star_outline(5, 0.1, 0.05), 0.03, GOLD, BRASS, out_basis(a + 22.5) @ turn(pitch=1.25), polar(a + 22.5, 0.9, 0.29), sides=False)
    face = out["dial_face"] = Kit()
    r1 = 1.02
    for k, tone in enumerate([(0.98, 0.70, 0.26), (0.16, 0.66, 0.78), (0.86, 0.22, 0.38)]):
        # Sector k sits a third of a turn anticlockwise from the last; 270 degrees is the far side.
        mid = 270 - 120 * k
        sweep(face, [(0.2, 0.0), (r1, 0.0), (r1, 0.05), (0.2, 0.05)], mid - 58.5, mid + 58.5, np.array(tone) * 0.85, MARBLE, step=5)
        way = turn(yaw=math.radians(120 * k))
        at = polar(mid, 0.63, 0.05)
        if k == 0:
            puff(face, star_outline(5, 0.3, 0.15), 0.06, (1.0, 0.96, 0.8), MARBLE, way, at, sides=False)
        elif k == 1:
            a = np.linspace(-2.3, 2.3, 16)
            moon = [(math.sin(t) * 0.29, -math.cos(t) * 0.29) for t in a] + [(math.sin(t) * 0.24, -math.cos(t) * 0.22 + 0.11) for t in a[::-1] * 0.93]
            puff(face, np.array(moon)[:, ::-1] * [1, 1], 0.05, (0.9, 1.0, 1.0), MARBLE, way, at + way @ np.array([0.06, 0, 0]), sides=False, dome=0.0)
        else:
            weight = [(-0.13, -0.16), (0.13, -0.16), (0.27, 0.22), (-0.27, 0.22)]
            puff(face, weight, 0.07, (1.0, 0.92, 0.88), MARBLE, way, at, sides=False)
            loop = Kit()
            sweep(loop, bead(0.09, 0.05, 0.032), 0, 360, CREAM, MARBLE, step=20, caps=False)
            paint(face, loop, (1.0, 0.92, 0.88), MARBLE, way, at + way @ np.array([0, 0, -0.22]))
        a = mid + 60
        rod(face, [polar(a, 0.2, 0.05), polar(a, r1, 0.05)], 0.035, GOLD, BRASS, 8)
    turned(face, [(0.26, 0.0), (0.26, 0.09), (0.18, 0.16), (0.08, 0.2), (0.07, 0.3), (0, 0.33)], GOLD, BRASS, 24)
    rim = out["dial_rim"] = Kit()
    turned(rim, [(0.7, -0.14), (1.06, -0.1), (1.3, -0.04), (1.34, 0.03), (1.3, 0.09), (1.08, 0.09), (1.04, 0.05), (1.04, -0.05), (0.7, -0.06)], GOLD, BRASS, 64)
    for i in range(12):
        a = 270 + 30 * i
        if i == 0:
            continue
        turned(rim, [(0.075, 0.0), (0.09, 0.02), (0.075, 0.03)], COPPER, BRASS, 14, at=polar(a, 1.19, 0.085))
    puff(rim, [(-0.2, -0.14), (0.0, -0.05), (0.2, -0.14), (0.0, 0.34)], 0.08, (1.0, 0.95, 0.75), BRASS, at=(0, 0.09, -1.2), sides=False)
    lamp = out["dial_lamp"] = Kit()
    turned(lamp, [(0.07, 0.0), (0.066, 0.035), (0.04, 0.062), (0, 0.07)], (1, 1, 1), LAMP, 14)
    return out


# ------------------------------------------------------------------ things to throw
def small_things():
    out = {}
    globe = out["globe"] = Kit()
    n = 40
    sphere = [(0.42 * math.sin(t), -0.42 * math.cos(t)) for t in np.linspace(0, math.pi, 28)]
    s = Kit()
    lathe(s, sphere, n)
    v, f, _, _ = s.arrays()
    land = noise(v, 3.4, 5) + 0.5 * noise(v, 7.0, 6)
    globe.add(v, f, np.where((land > 0.08)[:, None], [(0.93, 0.70, 0.42)], [(0.20, 0.56, 0.62)]), (1.0, FELT))
    turned(globe, [(0.44, -0.035), (0.5, -0.035), (0.5, 0.035), (0.44, 0.035), (0.44, -0.035)], GOLD, BRASS, 40, turn(roll=math.pi / 2 - 0.4))
    turned(globe, [(0.43, -0.03), (0.47, 0.0), (0.43, 0.03)], GOLD, BRASS, 40)
    for y in (-0.47, 0.47):
        at = turn(roll=-0.4) @ np.array([0, y, 0])
        turned(globe, [(0, -0.07), (0.07, -0.03), (0.07, 0.03), (0, 0.07)], GOLD, BRASS, 12, at=at)
    scope = out["scope"] = Kit()
    side = turn(roll=-math.pi / 2)
    turned(scope, [(0, -0.68), (0.13, -0.68), (0.15, -0.62), (0.12, -0.55), (0.12, -0.2), (0.16, -0.18), (0.16, 0.2), (0.2, 0.22), (0.2, 0.62), (0.24, 0.68), (0.18, 0.68), (0.17, 0.6), (0, 0.6)], TEAL, MARBLE, 24, side)
    for y, r in ((-0.62, 0.15), (-0.2, 0.17), (0.21, 0.2), (0.66, 0.24)):
        turned(scope, [(r, -0.04), (r + 0.03, -0.02), (r + 0.03, 0.02), (r, 0.04)], GOLD, BRASS, 24, side, side @ np.array([0, y, 0]))
    book(out.setdefault("book", Kit()), np.zeros(3), (0.85, 0.24, 0.62), WINE, np.eye(3), 1)
    pot = out["pot"] = Kit()
    shape = [(0.17, 0.0), (0.2, 0.03), (0.3, 0.2), (0.34, 0.36), (0.29, 0.5), (0.18, 0.58), (0.17, 0.63), (0.23, 0.7), (0.2, 0.71), (0.13, 0.62), (0.12, 0.5), (0, 0.45)]
    turned(pot, shape, (0.24, 0.26, 0.58), MARBLE, 28)
    for y, r in ((0.04, 0.2), (0.58, 0.185), (0.7, 0.225)):
        sweep(pot, bead(r, y, 0.024, 6), 0, 360, GOLD, BRASS, step=15, caps=False)
    for i in range(7):
        a = 360 / 7 * i
        puff(pot, star_outline(5, 0.085, 0.042), 0.016, GOLD, BRASS, out_basis(a) @ turn(pitch=math.pi / 2), polar(a, 0.335, 0.36), sides=False)
    r = rng(4)
    for i in range(6):
        k = out["shard%d" % i] = Kit()
        a = 60 * i
        box(k, polar(a, 0.24, 0.16 + 0.32 * (i % 2)), (0.24, 0.24, 0.05), (0.24, 0.26, 0.58) if i % 3 else GOLD, MARBLE, out_basis(a) @ turn(roll=r.uniform(0, 1)), 0.015, i)
    star = out["star"] = Kit()
    puff(star, star_outline(5, 0.72, 0.4), 0.2, (1.0, 0.84, 0.36), LAMP, turn(pitch=math.pi / 2), dome=1.3)
    for x in (-0.13, 0.13):
        turned(star, [(0.05, 0), (0.045, 0.03), (0, 0.045)], (0.25, 0.12, 0.10), MARBLE, 12, turn(pitch=math.pi / 2), (x, 0.06, 0.325))
        turned(star, [(0.055, 0), (0.05, 0.015), (0, 0.02)], (1.0, 0.45, 0.35), MARBLE, 12, turn(pitch=math.pi / 2), (x * 2.0, -0.05, 0.29))
    rod(star, [(-0.07, -0.03, 0.335), (-0.035, -0.065, 0.342), (0.035, -0.065, 0.342), (0.07, -0.03, 0.335)], 0.014, (0.25, 0.12, 0.10), MARBLE, 6)
    hung = out["hung_star"] = Kit()
    puff(hung, star_outline(5, 0.34, 0.19), 0.09, (1, 1, 1), FELT, turn(pitch=math.pi / 2), dome=1.0)
    turned(hung, [(0.03, 0.33), (0.05, 0.36), (0.03, 0.4)], GOLD, BRASS, 10)
    return out


# ------------------------------------------------------------------ what stands behind
def scenery():
    kit = Kit()
    # Two brass ribs of the open dome, marked like a meridian.
    for radius, z, lean, r in ((10.3, -11.9, 0.0, 0.2), (8.9, -12.6, 0.0, 0.13)):
        path = [(math.cos(t) * radius, 0.4 + math.sin(t) * radius * 0.86, z) for t in np.linspace(-0.35, math.pi + 0.35, 60)]
        rod(kit, path, r, GOLD, BRASS, 10)
        for p in path[4:-4:3]:
            box(kit, p, (0.14 + r, 0.14 + r, r * 2.6), COPPER, BRASS, None, 0.03, 2)
    for x in (-1, 1):
        rod(kit, [(x * 9.7, -3.2, -12.0), (x * 7.5, -4.4, -9.5), (x * 3.0, -3.6, -3.0)], 0.26, COPPER, BRASS, 10)
    gear(kit, np.array([0, -2.75, 0]), 5.6, 40, np.eye(3), 0.3, COPPER)
    return kit


def islands():
    """Small broken-off bits of the observatory drifting about, each with something on it."""
    kit = Kit()
    r = rng(12)
    for i, (x, y, z, s) in enumerate([(-17.5, -3.5, -13, 1.35), (18.5, -5.0, -9, 1.1), (-16.5, -8.5, 3.5, 0.9), (17.0, -9.5, 5.5, 0.85)]):
        at = np.array([x, y, z])
        k = Kit()
        turned(k, [(0.0, -2.6), (0.4, -2.3), (1.3, -1.3), (1.9, -0.55), (2.0, -0.4)], DEEP, MARBLE, 28)
        turned(k, [(2.0, -0.42), (2.12, -0.36), (2.12, -0.1), (2.0, 0.0), (0, 0.0)], CREAM, MARBLE, 28)
        sweep(k, bead(2.1, -0.03, 0.06), 0, 360, GOLD, BRASS, step=10, caps=False)
        if i in (0, 1, 4):
            turned(k, [(1.35, 0), (1.35, 0.15), (1.2, 0.2), (1.2, 1.4), (1.36, 1.5), (1.36, 1.65), (1.22, 1.7)], IVORY, MARBLE, 28)
            turned(k, [(1.25 * math.cos(t), 1.7 + 1.2 * math.sin(t)) for t in np.linspace(0, math.pi / 2, 9)], TEAL if i != 1 else WINE, MARBLE, 28)
            for a in range(0, 360, 45):
                rod(k, [polar(a, 1.27 * math.cos(t), 1.7 + 1.22 * math.sin(t)) for t in np.linspace(0, math.pi / 2, 8)], 0.045, GOLD, BRASS, 6)
                box(k, polar(a + 22, 1.2, 0.85), (0.36, 0.62, 0.08), (1.0, 0.75, 0.38), LAMP, out_basis(a + 22), 0.04, 1)
            turned(k, [(0.12, 2.86), (0.2, 3.0), (0.06, 3.2), (0, 3.6)], GOLD, BRASS, 16)
        else:
            for j in range(3):
                h = r.uniform(0.6, 1.7)
                turned(k, [(0.3, 0), (0.3, 0.12), (0.22, 0.18), (0.2, h), (0.3, h + 0.1), (0.3, h + 0.2), (0, h + 0.2)], CREAM, MARBLE, 18, at=polar(120 * j + 20, 1.2, 0))
            turned(k, [(0.55 * math.sin(t), 0.55 - 0.55 * math.cos(t)) for t in np.linspace(0, math.pi, 14)], (0.93, 0.56, 0.42), FELT, 24)
        v, f, c, uv = k.arrays()
        kit.add(v * s @ turn(yaw=i * 1.3, roll=0.09 * (-1) ** i, pitch=0.06).T + at, f, c, uv)
    return kit


def far_planets():
    out = {}
    rows = [([(0.95, 0.60, 0.42), (0.99, 0.82, 0.58), (0.86, 0.45, 0.42), (0.99, 0.75, 0.50)], 7, 7), ([(0.40, 0.70, 0.80), (0.60, 0.84, 0.86), (0.33, 0.58, 0.76)], 8, 4), ([(0.86, 0.52, 0.72), (0.95, 0.70, 0.80)], 9, 4)]
    for i, (tones, seed, bands) in enumerate(rows):
        kit = out["far%d" % i] = Kit()
        cushion(kit, tones, seed, 30, 1.0, 1.0, bands)
        if i == 0:
            v = Kit()
            turned(v, [(1.3, -0.02), (1.95, -0.03), (1.95, 0.03), (1.3, 0.02)], (0.86, 0.55, 0.50), FELT, 64)
            a, f, c, uv = v.arrays()
            kit.add(a @ turn(roll=0.42, pitch=0.25).T + [0, -1, 0], f, c, uv)
    moon = out["moon"] = Kit()
    s = Kit()
    lathe(s, [(math.sin(t), -math.cos(t)) for t in np.linspace(0, math.pi, 72)], 120)
    v, f, _, _ = s.arrays()
    r = rng(31)
    shade = np.ones(len(v))
    push = np.zeros(len(v))
    for _ in range(26):
        q = r.normal(size=3)
        q /= np.linalg.norm(q)
        if q[2] > 0.55 and abs(q[0]) < 0.62 and -0.55 < q[1] < 0.45:
            continue
        size = r.uniform(0.09, 0.26)
        d = np.arccos(np.clip(v @ q, -1, 1)) / size
        push += -0.05 * size / 0.2 * smooth(1.0, 0.55, d) + 0.018 * np.exp(-((d - 1.05) / 0.16) ** 2)
        shade -= 0.13 * smooth(1.0, 0.8, d)
    moon.add(v * (1 + push)[:, None], f, np.clip(np.array([(1.0, 0.92, 0.76)]) * shade[:, None], 0, 1), (1.0, FELT))

    def on(x, y, up=1.01):
        return np.array([x, y, math.sqrt(max(0.0, 1 - x * x - y * y))]) * up

    dark = (0.34, 0.22, 0.36)
    for x in (-0.3, 0.3):
        rod(moon, [on(x + 0.12 * math.cos(t), 0.12 - 0.075 * math.sin(t)) for t in np.linspace(0, math.pi, 9)], [0.012, 0.02, 0.024, 0.026, 0.026, 0.026, 0.024, 0.02, 0.012], dark, FELT, 8)
        q = on(x * 1.62, -0.1, 0.995)
        n = q / np.linalg.norm(q)
        side = np.cross([0, 1, 0], n)
        side /= np.linalg.norm(side)
        turned(moon, [(0.1, -0.02), (0.09, 0.012), (0.05, 0.02), (0, 0.022)], (1.0, 0.62, 0.55), FELT, 24, np.stack([side, n, np.cross(side, n)], 1), q)
    rod(moon, [on(0.15 * math.cos(t), -0.1 - 0.1 * math.sin(t)) for t in np.linspace(0.15, math.pi - 0.15, 9)], [0.01, 0.017, 0.02, 0.022, 0.022, 0.022, 0.02, 0.017, 0.01], dark, FELT, 8)
    return out


def finish(kits, solids, rays=14, reach=1.5):
    tree = tree_of(solids)
    for kit in kits:
        v, f, c, uv = kit.arrays()
        ao = ambient(v, vertex_normals(v, f), tree, rays, reach)
        kit.v, kit.f, kit.c = [v], [f], [c]
        # The exporter turns v upside down, so it is stored that way round.
        kit.uv = [np.stack([ao, 1 - uv[:, 1]], -1)]


def main():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    floors = {c["id"]: floor(c, i) for i, c in enumerate(DATA["chunks"])}
    finish(list(floors.values()), list(floors.values()))
    print("floors %.0f s" % (time.time() - START), flush=True)
    single = {}
    for group in (planets(), small_things(), far_planets(), {"islands": islands(), "scenery": scenery()}):
        single.update(group)
    for kit in single.values():
        finish([kit], [kit], 10)
    parts = dial()
    for kit in parts.values():
        finish([kit], [kit], 10, 0.5)
    single.update(parts)
    objects = [to_object(name, kit) for name, kit in {**floors, **single}.items()]
    print("triangles", sum(len(o.data.polygons) for o in objects))
    export(OUT + "/star.glb", objects)
    print("done %.0f s" % (time.time() - START))


main()
