"""Builds levels/claw/claw.glb: prize trays, toys to climb, the cabinet round them, the claw and loose prizes.
blender -b --factory-startup -P art/claw/build_claw.py
Vertex colour is the paint and pure white takes the dye. UV.x is how open to the light a point is,
UV.y the stuff: 0 toy plastic, 0.25 chrome, 0.5 plush, 0.75 printed felt, 1 lamp."""
import json
import math
import os
import sys
import time

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.append(os.path.join(HERE, "../arena"))
import bpy
import numpy as np
from kit import TAU, Kit, ambient, block, export, lathe, to_object, tree_of, tube, turn, vertex_normals

OUT = os.path.join(HERE, "../../levels/claw")
DATA = json.load(open(OUT + "/claw_layout.json"))
START = time.time()
PLASTIC, CHROME, PLUSH, FELT, LAMP = 0.0, 0.25, 0.5, 0.75, 1.0
GLASS = DATA["glass"]


def ink(code):
    return tuple(int(code[i:i + 2], 16) / 255 for i in (0, 2, 4))


WHITE = (1.0, 1.0, 1.0)
CREAM = ink("fff0d6")
PINK, HOT = ink("ff5fa8"), ink("e8307e")
CYAN, TEAL = ink("35c4ee"), ink("1f8fb8")
SUN, AMBER = ink("ffc93c"), ink("f39a1e")
GRAPE, PLUM = ink("7a55e0"), ink("3a2470")
STEEL, DARK = ink("cdd6ec"), ink("2a2148")
RED, GREEN = ink("f0483e"), ink("4cc46a")
BULB = ink("ffe9a0")

# tray: felt, side, piping, its rectangles (x0, x1, z0, z1)
TRAYS = {
    "core": (ink("e8578f"), HOT, CREAM, [(-4.0, 4.0, -3.2, 4.3)]),
    "front_left": (ink("45b4d8"), TEAL, CREAM, [(-11.5, -4.0, 2.3, 4.3), (-11.5, -2.1, 4.3, 7.9)]),
    "front_right": (ink("8a6be6"), ink("5a3cc0"), CREAM, [(4.0, 11.5, 2.3, 4.3), (2.1, 11.5, 4.3, 7.9)]),
    "west": (ink("f2b33d"), AMBER, CREAM, [(-11.5, -4.0, -3.2, 2.3)]),
    "east": (ink("45bf8a"), ink("1f8f63"), CREAM, [(4.0, 11.5, -3.2, 2.3)]),
    "back_left": (ink("9a6be8"), ink("6a3fc4"), CREAM, [(-11.5, -2.2, -7.7, -3.2)]),
    "back_right": (ink("3fa4e8"), ink("1f6fc0"), CREAM, [(2.2, 11.5, -7.7, -3.2)]),
}


def paint(kit, source, colour, stuff, basis=np.eye(3), at=(0, 0, 0)):
    v, f, _, _ = source.arrays()
    kit.add(v @ np.asarray(basis).T + np.asarray(at), f, np.asarray(colour, float), (1.0, stuff))


def box(kit, centre, size, colour, stuff, basis=None, bevel=0.04, step=0.6):
    k = Kit()
    block(k, (0, 0, 0), size, None, bevel, 0, step=step, chips=0, rough=0.0)
    paint(kit, k, colour, stuff, np.eye(3) if basis is None else basis, centre)


def turned(kit, profile, colour, stuff, sides=32, basis=np.eye(3), at=(0, 0, 0)):
    k = Kit()
    lathe(k, profile, sides)
    paint(kit, k, colour, stuff, basis, at)


def rod(kit, path, radii, colour, stuff, sides=10):
    k = Kit()
    tube(k, path, radii, sides)
    paint(kit, k, colour, stuff)


def ball(kit, at, radii, colour, stuff, basis=np.eye(3), sides=20, rows=12):
    radii = np.broadcast_to(np.asarray(radii, float), (3,))
    profile = [(max(1e-4, math.sin(t)), -math.cos(t)) for t in np.linspace(0, math.pi, rows + 1)]
    k = Kit()
    lathe(k, profile, sides)
    v, f, _, _ = k.arrays()
    kit.add((v * radii) @ np.asarray(basis).T + np.asarray(at, float), f, np.asarray(colour, float), (1.0, stuff))


def rounded(x0, x1, z0, z1, r, turns=4):
    out = []
    for cx, cz, a in ((x1 - r, z1 - r, 0), (x0 + r, z1 - r, 90), (x0 + r, z0 + r, 180), (x1 - r, z0 + r, 270)):
        for k in range(turns + 1):
            t = math.radians(a + 90 * k / turns)
            out.append((cx + r * math.cos(t), cz + r * math.sin(t)))
    return np.array(out)


def rings(kit, rows, colour, stuff, lid=True):
    """Outlines of the same length stacked from the bottom up."""
    m = len(rows[0])
    v = np.vstack(rows)
    faces = []
    for k in range(len(rows) - 1):
        for i in range(m):
            j = (i + 1) % m
            a, b, c, d = k * m + i, k * m + j, (k + 1) * m + j, (k + 1) * m + i
            faces += [(a, c, b), (a, d, c)]
    if lid:
        last = (len(rows) - 1) * m
        v = np.vstack([v, rows[-1].mean(0)[None]])
        faces += [(last + i, len(v) - 1, last + (i + 1) % m) for i in range(m)]
    kit.add(v, faces, np.asarray(colour, float), (1.0, stuff))


def pad(kit, x0, x1, z0, z1, y, colour):
    """A stuffed square of felt: flat enough to run on, with a soft seam all round."""
    rows = []
    for inset, drop in ((0.0, 0.16), (0.012, 0.075), (0.05, 0.026), (0.12, 0.004), (0.26, 0.0)):
        o = rounded(x0 + inset, x1 - inset, z0 + inset, z1 - inset, 0.16)
        rows.append(np.stack([o[:, 0], np.full(len(o), y - drop), o[:, 1]], -1))
    rings(kit, rows, colour, FELT)


def tray(chunk):
    felt, side, piping, rects = TRAYS[chunk["id"]]
    y = chunk["y"]
    kit = Kit()
    for x0, x1, z0, z1 in rects:
        across, deep = max(1, round((x1 - x0) / 2.35)), max(1, round((z1 - z0) / 2.35))
        for i in range(across):
            for j in range(deep):
                tone = np.clip(np.array(felt) * (1.0 if (i + j) % 2 else 0.90), 0, 0.985)
                pad(kit, x0 + (x1 - x0) * i / across, x0 + (x1 - x0) * (i + 1) / across, z0 + (z1 - z0) * j / deep, z0 + (z1 - z0) * (j + 1) / deep, y, tone)
        # The box under it: a lip of piping, plastic sides with ribs, a dark foot.
        low = min(y - 0.7, -0.7)
        box(kit, ((x0 + x1) / 2, (y - 0.10 + low) / 2, (z0 + z1) / 2), (x1 - x0 - 0.04, y - 0.10 - low, z1 - z0 - 0.04), side, PLASTIC, bevel=0.05, step=2.0)
        for a, b in (((x0, z0), (x1, z0)), ((x1, z0), (x1, z1)), ((x1, z1), (x0, z1)), ((x0, z1), (x0, z0))):
            a, b = np.array(a), np.array(b)
            way = (b - a) / np.linalg.norm(b - a)
            n = max(2, int(np.linalg.norm(b - a) / 0.8))
            for h, thick, colour, stuff in ((y - 0.17, 0.055, piping, PLUSH), (low + 0.12, 0.05, STEEL, CHROME)):
                rod(kit, [(p[0], h, p[1]) for p in (a + (b - a) * t for t in np.linspace(0, 1, 4))], thick, colour, stuff, 8)
            if y - low > 0.9:
                for k in range(1, n):
                    p = a + (b - a) * k / n
                    rod(kit, [(p[0], low + 0.16, p[1]), (p[0], y - 0.22, p[1])], 0.035, np.array(side) * 0.78, PLASTIC, 6)
    for b in DATA["blocks"]:
        if b["chunk"] == chunk["id"]:
            toy = Kit()
            TOYS[b["id"]](toy, b["size"])
            v, f, c, uv = toy.arrays()
            basis = turn(yaw=b["yaw"])
            kit.add(v @ basis.T + np.array([b["x"], b["y"], b["z"]]), f, c, uv)
    return kit


# ------------------------------------------------------------------ toys big enough to climb
def present(kit, size):
    w, h, d = size
    box(kit, (0, h * 0.40, 0), (w * 0.94, h * 0.80, d * 0.94), ink("3fc8f2"), PLASTIC, bevel=0.06)
    box(kit, (0, h * 0.86, 0), (w, h * 0.28, d), ink("66dcff"), PLASTIC, bevel=0.06)
    for spin in (0.0, math.pi / 2):
        box(kit, (0, h * 0.5 + 0.004, 0), (0.30, h + 0.012, w * 1.012), PINK, PLASTIC, turn(yaw=spin), 0.02)
    # A flat rosette, so there is nothing to trip over.
    for k in range(8):
        a = TAU * k / 8
        ball(kit, (0.24 * math.cos(a), h + 0.012, 0.24 * math.sin(a)), (0.19, 0.035, 0.10), HOT if k % 2 else PINK, PLASTIC, turn(yaw=-a), 12, 6)
    ball(kit, (0, h + 0.025, 0), (0.10, 0.035, 0.10), CREAM, PLASTIC, sides=12, rows=6)


def bricks(kit, size):
    w, h, d = size
    for x, colour in ((-w / 4, RED), (w / 4, SUN)):
        box(kit, (x, h * 0.455, 0), (w / 2 - 0.02, h * 0.91, d), colour, PLASTIC, bevel=0.045)
        for sx in (-0.24, 0.24):
            for sz in (-0.27, 0.27):
                turned(kit, [(0.17, h * 0.90), (0.17, h - 0.025), (0.15, h), (0.0, h)], colour, PLASTIC, 20, at=(x + sx, 0, sz))


def drum(kit, size):
    r, h = size[0] / 2, size[1]
    turned(kit, [(r * 0.94, 0.0), (r * 0.94, h - 0.02)], RED, PLASTIC, 40)
    turned(kit, [(r * 0.95, h - 0.03), (r * 0.90, h), (0.0, h)], CREAM, PLUSH, 40)
    for y in (0.08, h - 0.09):
        turned(kit, [(r * 0.94, y - 0.09), (r, y - 0.07), (r, y + 0.07), (r * 0.94, y + 0.09)], SUN, PLASTIC, 40)
    for k in range(20):
        a, b = TAU * k / 20, TAU * (k + 1) / 20
        lo, hi = (0.16, h - 0.17) if k % 2 else (h - 0.17, 0.16)
        rod(kit, [(math.cos(a) * r * 0.965, lo, math.sin(a) * r * 0.965), (math.cos(b) * r * 0.965, hi, math.sin(b) * r * 0.965)], 0.028, CREAM, PLASTIC, 6)


def cake(kit, size):
    r, h = size[0] / 2, size[1]
    turned(kit, [(r * 0.90, 0.0), (r * 0.96, 0.05), (r * 0.96, h - 0.10)], ink("f3c98a"), PLUSH, 48)
    turned(kit, [(r * 0.965, h * 0.40), (r * 0.985, h * 0.44), (r * 0.985, h * 0.52), (r * 0.965, h * 0.56)], PINK, PLUSH, 48)
    # Icing with drips.
    k = Kit()
    lathe(k, [(r * 0.96, h * 0.72), (r * 1.0, h * 0.74), (r, h - 0.08), (r * 0.95, h - 0.01), (r * 0.6, h), (0, h)], 60,
          shape=lambda v, a, row: v + np.stack([np.zeros(len(v)), np.where(row < 2, -0.13 * (0.5 + 0.5 * np.cos(a * 10)) ** 0.6, 0), np.zeros(len(v))], -1))
    paint(kit, k, CREAM, PLUSH)
    for i in range(10):
        a = TAU * i / 10
        ball(kit, (math.cos(a) * r * 0.80, h + 0.015, math.sin(a) * r * 0.80), (0.10, 0.07, 0.10), HOT, PLASTIC, sides=12, rows=6)


def dice(kit, size):
    s = size[0]
    box(kit, (0, s / 2, 0), (s, s, s), CREAM, PLUSH, bevel=0.16, step=0.3)
    pips = {1: [(0, 0)], 2: [(-1, -1), (1, 1)], 3: [(-1, -1), (0, 0), (1, 1)], 4: [(-1, -1), (1, 1), (-1, 1), (1, -1)], 5: [(-1, -1), (1, 1), (-1, 1), (1, -1), (0, 0)]}
    faces = [((0, 1, 0), 5), ((1, 0, 0), 3), ((-1, 0, 0), 4), ((0, 0, 1), 2), ((0, 0, -1), 1)]
    for n, count in faces:
        n = np.array(n, float)
        side = np.cross(n, [0.0, 0, 1] if abs(n[2]) < 0.5 else [0.0, 1, 0])
        up = np.cross(side, n)
        basis = np.stack([side, n, up], 1)
        for x, z in pips[count]:
            at = np.array([0, s / 2, 0]) + n * s * 0.5 + (side * x + up * z) * s * 0.25
            ball(kit, at, (0.13, 0.012, 0.13), HOT if count == 1 else GRAPE, PLUSH, basis, 16, 6)


TOYS = {"present": present, "bricks": bricks, "duck": drum, "cake": cake, "dice": dice}


# ------------------------------------------------------------------ loose prizes
def capsule():
    kit, r = Kit(), 0.44
    half = lambda a, b, n=8: [(max(1e-4, r * math.sin(t)), -r * math.cos(t)) for t in np.linspace(a, b, n)]
    turned(kit, half(0, math.pi * 0.5), WHITE, PLASTIC, 28)
    turned(kit, half(math.pi * 0.5, math.pi), ink("eaf4ff"), PLASTIC, 28)
    turned(kit, [(r * 0.99, -0.035), (r * 1.035, -0.025), (r * 1.035, 0.025), (r * 0.99, 0.035)], CREAM, PLASTIC, 28)
    for k in range(5):
        a = TAU * k / 5
        ball(kit, np.array([math.cos(a) * 0.62, 0.74, math.sin(a) * 0.62]) * r, (0.055, 0.055, 0.055), SUN, PLASTIC, sides=8, rows=6)
    return kit


def beach():
    kit, r = Kit(), 0.52
    k = Kit()
    sides, rows = 36, 14
    lathe(k, [(max(1e-4, r * math.sin(t)), -r * math.cos(t)) for t in np.linspace(0, math.pi, rows + 1)], sides)
    v, f, _, _ = k.arrays()
    # Split the gores so each keeps its own colour to the seam.
    for gore in range(6):
        mine = []
        for tri in f:
            angles = [math.atan2(v[i][2], v[i][0]) % TAU for i in tri if abs(v[i][0]) + abs(v[i][2]) > 1e-3]
            mid = math.atan2(sum(math.sin(a) for a in angles), sum(math.cos(a) for a in angles)) % TAU
            if int(mid / TAU * 6) % 6 == gore:
                mine.append(tri)
        kit.add(v, np.array(mine), np.asarray(WHITE if gore % 2 else CREAM, float), (1.0, PLASTIC))
    for y in (-1, 1):
        ball(kit, (0, y * r * 0.985, 0), (0.11, 0.02, 0.11), SUN, PLASTIC, sides=16, rows=6)
    return kit


def bear():
    kit = Kit()
    ball(kit, (0, 0.36, 0), (0.33, 0.36, 0.29), WHITE, PLUSH, sides=26, rows=16)
    ball(kit, (0, 0.34, 0.09), (0.235, 0.26, 0.225), CREAM, PLUSH, sides=22, rows=12)
    ball(kit, (0, 0.82, 0.02), (0.30, 0.26, 0.26), WHITE, PLUSH, sides=26, rows=16)
    ball(kit, (0, 0.76, 0.20), (0.135, 0.10, 0.11), CREAM, PLUSH, sides=18, rows=10)
    ball(kit, (0, 0.80, 0.30), (0.048, 0.035, 0.03), DARK, PLASTIC, sides=12, rows=8)
    for s in (-1, 1):
        ball(kit, (s * 0.22, 1.02, 0.0), (0.115, 0.115, 0.07), WHITE, PLUSH, sides=16, rows=10)
        ball(kit, (s * 0.22, 1.02, 0.045), (0.066, 0.066, 0.04), CREAM, PLUSH, sides=12, rows=8)
        ball(kit, (s * 0.115, 0.87, 0.245), (0.036, 0.042, 0.022), DARK, PLASTIC, sides=12, rows=8)
        ball(kit, (s * 0.33, 0.48, 0.08), (0.10, 0.20, 0.10), WHITE, PLUSH, turn(roll=s * 0.55), 16, 10)
        ball(kit, (s * 0.19, 0.10, 0.17), (0.125, 0.115, 0.20), WHITE, PLUSH, sides=16, rows=10)
        ball(kit, (s * 0.19, 0.105, 0.345), (0.075, 0.07, 0.035), CREAM, PLUSH, sides=12, rows=8)
        ball(kit, (s * 0.09, 0.585, 0.255), (0.095, 0.062, 0.045), SUN, PLUSH, turn(roll=s * 0.2), 12, 8)
    ball(kit, (0, 0.585, 0.275), (0.036, 0.04, 0.036), AMBER, PLUSH, sides=10, rows=8)
    return kit


# ------------------------------------------------------------------ the cabinet
def star(points=5, big=1.0, small=0.45):
    return [(math.sin(TAU * i / (points * 2)) * (big if i % 2 == 0 else small), math.cos(TAU * i / (points * 2)) * (big if i % 2 == 0 else small)) for i in range(points * 2)]


def plate(kit, outline, thick, colour, stuff, basis, at):
    """A flat shape in x,y with a bevelled front, facing local +Z."""
    o = np.array(outline, float)
    if np.sum(o[:, 0] * np.roll(o[:, 1], -1) - np.roll(o[:, 0], -1) * o[:, 1]) > 0:
        o = o[::-1]
    rows = []
    for k, z in ((1.0, -thick), (1.0, thick * 0.4), (0.9, thick)):
        rows.append(np.stack([o[:, 0] * k, o[:, 1] * k, np.full(len(o), z)], -1) @ np.asarray(basis).T + np.asarray(at, float))
    rings(kit, [r for r in rows], colour, stuff)


def cabinet():
    x, back, front, top = GLASS["x"] + 0.16, GLASS["back"] - 0.16, GLASS["front"] + 0.16, GLASS["tall"]
    middle, deep = (front + back) / 2, front - back
    posts, crown, lamps, skirt = Kit(), Kit(), Kit(), Kit()
    for sx in (-1, 1):
        for z, sz in ((back, -1), (front, 1)):
            at = np.array([sx * (x + 0.16), 0, z + sz * 0.16])
            box(posts, at + (0, 1.9, 0), (0.62, top + 9.6, 0.62), PINK, PLASTIC, bevel=0.12, step=3.0)
            for y in (-0.5, 3.0, 6.4, top - 0.2):
                box(posts, at + (0, y, 0), (0.76, 0.26, 0.76), STEEL, CHROME, bevel=0.07, step=2.0)
            for y in np.arange(0.2, top - 0.4, 0.62):
                for n in ((-sx, 0, 0), (0, 0, -sz), (sx, 0, 0), (0, 0, sz)):
                    ball(lamps, at + (0, y, 0) + np.array(n) * 0.32, 0.075, BULB, LAMP, sides=6, rows=4)
    # The crown: a beam all round with two rows of bulbs, stars on the outside.
    for z, sz in ((back, -1), (front, 1)):
        box(crown, (0, top + 0.55, z + sz * 0.16), (x * 2 + 0.3, 1.1, 0.5), GRAPE, PLASTIC, bevel=0.1, step=4.0)
        for y in (top + 0.06, top + 1.04):
            box(crown, (0, y, z + sz * 0.16), (x * 2 + 0.4, 0.13, 0.62), SUN, CHROME, bevel=0.05, step=4.0)
        for lx in np.linspace(-x + 0.4, x - 0.4, 30):
            for face in (-1, 1):
                ball(lamps, (lx, top + 0.55, z + sz * 0.16 + face * 0.27), 0.10, BULB, LAMP, sides=6, rows=4)
    for sx in (-1, 1):
        box(crown, (sx * (x + 0.16), top + 0.55, middle), (0.5, 1.1, deep + 0.3), GRAPE, PLASTIC, bevel=0.1, step=4.0)
        for y in (top + 0.06, top + 1.04):
            box(crown, (sx * (x + 0.16), y, middle), (0.62, 0.13, deep + 0.4), SUN, CHROME, bevel=0.05, step=4.0)
        for lz in np.linspace(back + 0.4, front - 0.4, 20):
            for face in (-1, 1):
                ball(lamps, (sx * (x + 0.16) + face * 0.27, top + 0.55, lz), 0.10, BULB, LAMP, sides=6, rows=4)
    # Rails the crane runs on.
    for z in (back + 0.45, front - 0.45):
        rod(crown, [(-x, top - 0.12, z), (0, top - 0.12, z), (x, top - 0.12, z)], 0.11, STEEL, CHROME, 10)
    # The box the glass stands in.
    for z, sz, wide in ((back, -1, x * 2 + 0.3), (front, 1, x * 2 + 0.3)):
        box(skirt, (0, -3.7, z + sz * 0.16), (wide, 6.0, 0.42), HOT, PLASTIC, bevel=0.08, step=4.0)
        box(skirt, (0, -0.66, z + sz * 0.14), (wide + 0.1, 0.24, 0.56), STEEL, CHROME, bevel=0.07, step=4.0)
        for k in range(9):
            tone = (SUN, CYAN, CREAM)[k % 3]
            big = 0.95 if k % 2 == 0 else 0.6
            plate(skirt, np.array(star(5)) * big, 0.05, tone, PLASTIC, turn(yaw=0 if sz > 0 else math.pi) @ turn(roll=0.3 * math.sin(k * 2.1)), ((k - 4) * 2.65, -2.6 + 0.5 * math.sin(k * 1.7), z + sz * 0.41))
    for sx in (-1, 1):
        box(skirt, (sx * (x + 0.16), -3.7, middle), (0.42, 6.0, deep + 0.3), HOT, PLASTIC, bevel=0.08, step=4.0)
        box(skirt, (sx * (x + 0.14), -0.66, middle), (0.56, 0.24, deep + 0.4), STEEL, CHROME, bevel=0.07, step=4.0)
        for k in range(6):
            tone = (SUN, CYAN, CREAM)[k % 3]
            plate(skirt, np.array(star(5)) * (0.95 if k % 2 else 0.6), 0.05, tone, PLASTIC, turn(yaw=sx * math.pi / 2), (sx * (x + 0.41), -2.6 + 0.5 * math.sin(k * 1.7), middle + (k - 2.5) * 2.6))
    return {"cabinet_posts": posts, "cabinet_crown": crown, "cabinet_lamps": lamps, "cabinet_skirt": skirt}


def neighbour():
    """Another machine down the hall, seen through the glass and a good deal of dark."""
    kit = Kit()
    box(kit, (0, 3.0, 0), (9.0, 6.0, 8.0), PLUM, PLASTIC, bevel=0.3, step=9.0)
    box(kit, (0, 6.1, 0), (9.4, 0.5, 8.4), STEEL, CHROME, bevel=0.15, step=9.0)
    box(kit, (0, 9.8, 0), (7.9, 7.2, 6.9), WHITE, LAMP, bevel=0.1, step=9.0)
    for sx in (-1, 1):
        for sz in (-1, 1):
            box(kit, (sx * 4.2, 9.8, sz * 3.7), (0.7, 7.6, 0.7), PLUM, PLASTIC, bevel=0.15, step=9.0)
    box(kit, (0, 14.4, 0), (9.6, 2.3, 8.6), GRAPE, PLASTIC, bevel=0.3, step=9.0)
    for sz in (-1, 1):
        box(kit, (0, 14.4, sz * 4.3), (7.6, 1.3, 0.2), WHITE, LAMP, bevel=0.1, step=9.0)
        for k in range(4):
            plate(kit, np.array(star(5)) * 0.8, 0.06, SUN, PLASTIC, turn(yaw=0 if sz > 0 else math.pi), ((k - 1.5) * 2.0, 2.8, sz * 4.05))
    # Prizes piled against the glass, dark against the light.
    r = np.random.default_rng(5)
    for k in range(26):
        ball(kit, (r.uniform(-3.4, 3.4), 6.6 + r.uniform(0, 1.9), r.choice([-1, 1]) * r.uniform(2.6, 3.6)), r.uniform(0.7, 1.15), (PINK, CYAN, SUN, GRAPE, GREEN)[k % 5], PLUSH, sides=12, rows=8)
    return kit


# ------------------------------------------------------------------ the crane
def crane():
    deep = GLASS["front"] - GLASS["back"]
    bridge, trolley, hub, finger = Kit(), Kit(), Kit(), Kit()
    for sx in (-0.34, 0.34):
        box(bridge, (sx, 0.0, 0), (0.16, 0.34, deep - 0.5), SUN, PLASTIC, bevel=0.04, step=4.0)
        rod(bridge, [(sx, 0.2, -deep / 2 + 0.3), (sx, 0.2, 0), (sx, 0.2, deep / 2 - 0.3)], 0.05, STEEL, CHROME, 8)
    for z in np.linspace(-deep / 2 + 0.5, deep / 2 - 0.5, 9):
        box(bridge, (0, -0.02, z), (0.74, 0.12, 0.14), DARK, PLASTIC, bevel=0.03, step=2.0)
    for z in (-deep / 2 + 0.45, deep / 2 - 0.45):
        box(bridge, (0, 0.02, z), (1.5, 0.42, 0.5), HOT, PLASTIC, bevel=0.1)
    box(trolley, (0, 0.32, 0), (1.25, 0.34, 1.0), STEEL, CHROME, bevel=0.07)
    box(trolley, (0, 0.66, 0), (0.86, 0.44, 0.7), HOT, PLASTIC, bevel=0.12)
    turned(trolley, [(0.24, -0.62), (0.3, -0.58), (0.3, -0.3), (0.2, -0.22), (0.2, 0.2)], STEEL, CHROME, 20)
    for s in (-1, 1):
        ball(trolley, (s * 0.45, 0.66, 0), (0.10, 0.10, 0.10), BULB, LAMP, sides=10, rows=6)
    # Hub: a striped dome with a chrome collar and a lamp underneath.
    k = Kit()
    dome = [(0.10, 0.62), (0.16, 0.56), (0.42, 0.44), (0.62, 0.22), (0.68, 0.0), (0.66, -0.10)]
    sides = 40
    lathe(k, dome[::-1], sides)
    v, f, _, _ = k.arrays()
    for stripe in range(10):
        mine = [t for i, t in enumerate(f) if (i // 2 % sides) // 4 == stripe]
        hub.add(v, np.array(mine), np.asarray(HOT if stripe % 2 else CREAM, float), (1.0, PLASTIC))
    turned(hub, [(0.60, -0.24), (0.74, -0.20), (0.76, -0.10), (0.70, -0.04), (0.62, -0.04)], STEEL, CHROME, 40)
    turned(hub, [(0.0, -0.44), (0.22, -0.40), (0.34, -0.28), (0.36, -0.20)], BULB, LAMP, 28)
    turned(hub, [(0.36, -0.30), (0.62, -0.22)], DARK, PLASTIC, 40)
    turned(hub, [(0.05, 0.60), (0.12, 0.62), (0.12, 0.74), (0.05, 0.78), (0.05, 0.9)], STEEL, CHROME, 16)
    for i in range(3):
        a = TAU * i / 3
        box(hub, (math.sin(a) * 0.66, -0.24, math.cos(a) * 0.66), (0.40, 0.30, 0.24), STEEL, CHROME, turn(yaw=a), 0.06)
    # Finger, hanging from its hinge: out, down and in, with a soft red tip so nobody gets hurt.
    path = np.array([(0, 0.02, 0), (0, -0.30, 0.34), (0, -0.72, 0.60), (0, -1.20, 0.66), (0, -1.66, 0.50), (0, -2.0, 0.20), (0, -2.16, -0.10)])
    fine = np.array([[np.interp(t, range(len(path)), path[:, a]) for a in range(3)] for t in np.linspace(0, len(path) - 1, 25)])
    for _ in range(3):
        fine[1:-1] = (fine[:-2] + fine[1:-1] * 2 + fine[2:]) / 4
    rod(finger, fine, np.interp(np.linspace(0, 1, 25), [0, 0.2, 0.7, 1], [0.12, 0.15, 0.13, 0.08]), STEEL, CHROME, 12)
    rod(finger, fine[2:15] + (0, 0.03, 0.075), 0.085, HOT, PLASTIC, 10)
    ball(finger, (0, 0, 0), (0.17, 0.17, 0.17), SUN, PLASTIC, sides=16, rows=10)
    ball(finger, fine[-1] + (0, 0.02, 0), (0.17, 0.12, 0.17), RED, PLUSH, sides=16, rows=10)
    return {"claw_bridge": bridge, "claw_trolley": trolley, "claw_hub": hub, "claw_finger": finger}


def finish(kits, solids, rays=12, reach=1.5):
    tree = tree_of(solids)
    for kit in kits:
        v, f, c, uv = kit.arrays()
        ao = ambient(v, vertex_normals(v, f), tree, rays, reach)
        kit.v, kit.f, kit.c = [v], [f], [c]
        # The exporter turns v upside down, so it is stored that way round.
        kit.uv = [np.stack([ao, 1 - uv[:, 1]], -1)]


def main():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    trays = {c["id"]: tray(c) for c in DATA["chunks"]}
    finish(list(trays.values()), list(trays.values()))
    single = {**cabinet(), **crane(), "capsule": capsule(), "beach": beach(), "bear": bear(), "neighbour": neighbour()}
    for name, kit in single.items():
        finish([kit], [kit], 8 if name.startswith("cabinet") else 12, 0.8)
    objects = [to_object(name, kit) for name, kit in {**trays, **single}.items()]
    print("triangles", {o.name: len(o.data.polygons) for o in objects}, sum(len(o.data.polygons) for o in objects))
    export(OUT + "/claw.glb", objects)
    print("done %.0f s" % (time.time() - START))


main()
