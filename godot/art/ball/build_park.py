"""Models Paw Ball Park, a stitched toy stadium, from modes/ball/layout.json.
Run: blender -b --factory-startup -P godot/art/ball/build_park.py -- godot/modes/ball
Writes meshes/park.glb. Colour is paint. uv is (how open to the sky, stuff): 0 felt, 0.3 thread, 0.6 shiny, 0.9 lit."""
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
L = json.load(open(OUT + "/layout.json"))
LINE, SIDE, CORNER, GAP, BOARD = L["line"], L["side"], L["corner"], L["gap"], L["board"]
WIDE, BAR, DEEP, MOUTH = L["wide"], L["bar"], L["deep"], L["mouth"]
STARTED = time.time()
FELT, THREAD, SHINY, LIT = 0.0, 0.3, 0.6, 0.9


def say(*words):
    print("[%5.1fs]" % (time.time() - STARTED), *words, flush=True)


def rgb(hex_, by=1.0):
    c = np.array([int(hex_[i:i + 2], 16) / 255 for i in (0, 2, 4)])
    return tuple(np.where(c < 0.04045, c / 12.92, ((c + 0.055) / 1.055) ** 2.4) * by)


CREAM, INK, PLUM, LILAC, BERRY = rgb("fff3d8"), rgb("2a2350"), rgb("5b3a78"), rgb("9a6fb8"), rgb("d9527f")
BLUE = [rgb("2f7fe8"), rgb("6cb4ff"), rgb("1f56b8")]
RED = [rgb("d81a40"), rgb("ff8098"), rgb("9e1238")]
GOLD, MINT, PINK, WOOD = rgb("ffc93c"), rgb("5fc9a0"), rgb("ff9db0"), rgb("b9794a")


def paint(kit, colour, stuff=FELT):
    kit.c[-1][:] = colour
    kit.uv[-1][:] = (1.0, stuff)


def pillow(kit, at, size, colour, yaw=0.0, pitch=0.0, roll=0.0, bevel=0.12, puff=0.05, step=0.2, seed=1, stuff=FELT):
    """A stuffed block: round edges and faces that swell a little."""
    half = np.asarray(size) / 2

    def swell(p):
        q = np.clip(np.abs(p) / half, 0, 1)
        out = p.copy()
        for a in range(3):
            b, c = (a + 1) % 3, (a + 2) % 3
            out[:, a] += np.sign(p[:, a]) * q[:, a] ** 3 * puff * (1 - q[:, b] ** 2) * (1 - q[:, c] ** 2)
        return out

    block(kit, at, size, turn(yaw, pitch, roll), bevel=bevel, seed=seed, step=step, chips=0, rough=0.004, warp=swell)
    paint(kit, colour, stuff)


def ball(kit, at, size, colour, stuff=FELT, basis=np.eye(3), sides=18, rows=11, shape=None):
    part = Kit()
    angles = np.linspace(-math.pi / 2, math.pi / 2, rows)
    lathe(part, [(max(math.cos(a), 0.001), math.sin(a)) for a in angles], sides)
    part.v[0] = part.v[0] * np.asarray(size)
    if shape is not None:
        part.v[0] = shape(part.v[0])
    kit.merge(part, basis, at)
    paint(kit, colour, stuff)


def rope(kit, path, radius, colour, sides=8, stuff=FELT, **more):
    tube(kit, path, radius, sides, **more)
    paint(kit, colour, stuff)


def turned(kit, at, profile, colour, sides=32, stuff=FELT, basis=np.eye(3)):
    part = Kit()
    lathe(part, profile, sides)
    kit.merge(part, basis, at)
    paint(kit, colour, stuff)


def stitches(kit, path, colour=CREAM, length=0.13, space=0.1, radius=0.016):
    """Running stitch along a line, half sunk into the felt."""
    path = np.asarray(path, float)
    steps = np.linalg.norm(np.diff(path, axis=0), axis=1)
    far = np.concatenate([[0], np.cumsum(steps)])
    at = space * 0.5
    while at + length < far[-1]:
        ends = [np.array([np.interp(at + length * t, far, path[:, a]) for a in range(3)]) for t in (0, 0.5, 1)]
        tube(kit, ends, [radius * 0.7, radius, radius * 0.7], 5)
        paint(kit, colour, THREAD)
        at += length + space


def outline(grow=0.0, steps=10):
    out = []
    for quarter in range(4):
        sx, sz = (1 if quarter in (0, 3) else -1), (1 if quarter < 2 else -1)
        for s in range(steps + 1):
            a = math.pi / 2 * (quarter + s / steps)
            out.append((sx * (LINE - CORNER) + math.cos(a) * (CORNER + grow), sz * (SIDE - CORNER) + math.sin(a) * (CORNER + grow)))
    return np.array(out)


def pitch():
    """Only the top: the shader sews the lines on."""
    kit = Kit()
    ring = outline(0.42)
    v = [(0, 0, 0)] + [(x, 0, z) for x, z in ring]
    kit.add(v, [(0, (i + 1) % len(ring) + 1, i + 1) for i in range(len(ring))])
    for s in (-1, 1):
        x0, x1 = s * (LINE + 0.3), s * (LINE + DEEP + 0.3)
        q = [(x0, 0, -WIDE - 0.3), (x1, 0, -WIDE - 0.3), (x1, 0, WIDE + 0.3), (x0, 0, WIDE + 0.3)]
        kit.add(q, [(0, 2, 1), (0, 3, 2)] if s > 0 else [(0, 1, 2), (0, 2, 3)])
    return kit


def table():
    """The stuffed cushion the pitch is sewn on."""
    kit = Kit()
    rows = [(0.42, 0.0), (0.56, -0.05), (0.62, -0.18), (0.56, -0.32), (0.47, -0.4), (0.60, -0.52), (0.66, -0.85), (0.5, -1.2), (0.0, -1.7), (-1.2, -2.3), (-3.0, -2.8)]
    count = len(outline())
    v = np.vstack([np.stack([outline(g)[:, 0], np.full(count, y), outline(g)[:, 1]], -1) for g, y in rows])
    faces = []
    for k in range(len(rows) - 1):
        for i in range(count):
            j = (i + 1) % count
            a, b, c, d = k * count + i, k * count + j, (k + 1) * count + j, (k + 1) * count + i
            faces += [(a, b, c), (a, c, d)]
    kit.add(v, faces)
    paint(kit, PLUM)
    kit.c[-1][:count * 5] = CREAM
    ring = outline(0.665, 14)
    stitches(kit, [(x, -0.7, z) for x, z in np.vstack([ring, ring[:1]])], GOLD, 0.2, 0.16, 0.024)
    for s in (-1, 1):
        pillow(kit, (s * (LINE + DEEP / 2 + 0.35), -0.34, 0), (DEEP + 0.7, 0.66, 2 * WIDE + 0.8), (BLUE if s < 0 else RED)[2], bevel=0.2, puff=0.0, step=0.5)
    return kit


def boards():
    kit = Kit()
    ring = outline(0.0, 40)
    for quarter in range(4):
        part = ring[quarter * 41:(quarter + 1) * 41]
        sx, sz = (1 if quarter in (0, 3) else -1), (1 if quarter < 2 else -1)
        line = [np.array([sx * GAP, sz * SIDE])]
        arc = part if quarter % 2 else part[::-1]
        line += [np.array(p) for p in arc]
        line = np.array(line)
        steps = np.linalg.norm(np.diff(line, axis=0), axis=1)
        far = np.concatenate([[0], np.cumsum(steps)])
        total = far[-1] - 0.05
        count = 9
        for k in range(count):
            a, b = (np.array([np.interp(total * t / count, far, line[:, i]) for i in (0, 1)]) for t in (k, k + 1))
            along = b - a
            length = np.linalg.norm(along)
            along /= length
            out = np.array([along[1], -along[0]])
            middle = (a + b) / 2
            if out @ middle < 0:
                out = -out
            # The chord cuts the corner, so sit on the outside of it.
            sag = 0.10 if k > 3 else 0.0
            spot = middle + out * (0.2 + sag)
            team = BLUE if sx < 0 else RED
            colour = team[k % 2] if k % 2 == 0 else CREAM
            yaw = math.atan2(-along[1], along[0])
            pillow(kit, (spot[0], BOARD / 2 - 0.02, spot[1]), (length - 0.02, BOARD + 0.04, 0.4), colour, yaw, bevel=0.15, puff=0.05, seed=k)
            thread = CREAM if k % 2 == 0 else team[2]
            for high in (0.16, BOARD - 0.14):
                rim = [spot - out * 0.212 + along * t * (length * 0.5 - 0.14) for t in np.linspace(-1, 1, 7)]
                stitches(kit, [(p[0], high, p[1]) for p in rim], thread, 0.11, 0.08, 0.014)
        # A fat button closes the open end, so the hole reads as a hole.
        turned(kit, (sx * GAP, 0, sz * (SIDE + 0.2)), [(0.001, 0), (0.27, 0), (0.29, 0.1), (0.27, 0.74), (0.2, 0.88), (0.001, 0.92)], GOLD, 20)
        ball(kit, (sx * GAP, 0.98, sz * (SIDE + 0.2)), (0.13, 0.13, 0.13), BERRY, SHINY)
    return kit


def goal(team, ear):
    """Drawn for the end at +x. The mouth looks toward -x, x = 0 is the goal line."""
    kit = Kit()
    z = WIDE + 0.12
    for s in (-1, 1):
        for k in range(5):
            y0, y1 = BAR * k / 5, BAR * (k + 1) / 5
            rope(kit, [(0.14, y0, s * z), (0.14, y1, s * z)], 0.2, team[0] if k % 2 == 0 else CREAM, 14)
        rope(kit, [(0.14, BAR, s * z), (DEEP * 0.55, BAR - 0.12, s * z), (DEEP + 0.05, BAR * 0.62, s * z), (DEEP + 0.12, 0, s * z)], 0.085, team[2], 10)
        rope(kit, [(0.2, 0.09, s * z), (DEEP + 0.12, 0.09, s * z)], 0.09, team[2], 10)
    rope(kit, [(DEEP + 0.12, 0.09, -z), (DEEP + 0.12, 0.09, z)], 0.09, team[2], 10)
    rope(kit, [(DEEP + 0.05, BAR * 0.62, -z), (DEEP + 0.05, BAR * 0.62, z)], 0.07, team[2], 10)
    # The head: a long stuffed brow over the mouth.
    def brow(p):
        q = p.copy()
        q[:, 1] += 0.16 * np.cos(np.clip(p[:, 2] / z, -1, 1) * math.pi / 2)
        return q
    ball(kit, (0.16, BAR + 0.2, 0), (0.42, 0.4, z + 0.32), team[0], shape=brow, sides=26, rows=25, basis=np.eye(3))
    lip = [(-0.18, BAR + 0.02 + 0.1 * math.cos(t * math.pi / 2), t * (z - 0.1)) for t in np.linspace(-1, 1, 25)]
    rope(kit, lip, 0.09, team[2], 10)
    stitches(kit, [(x - 0.17, y + 0.2, q) for x, y, q in lip], CREAM, 0.16, 0.12, 0.018)
    for s in (-1, 1):
        # Two felt teeth, only there to look at.
        tooth = Kit()
        lathe(tooth, [(0.001, -0.32), (0.06, -0.26), (0.15, 0.0), (0.16, 0.1)], 12)
        tooth.v[0][:, 0] *= 0.5
        kit.merge(tooth, at=(-0.12, BAR - 0.06, s * 0.62))
        paint(kit, CREAM)
        ball(kit, (-0.2, BAR + 0.42, s * 1.95), (0.1, 0.17, 0.3), PINK)
        # Eyelid cups. The eyes themselves are put in by the game, so they can follow the ball.
        ball(kit, (0.2, BAR + 0.72, s * 0.78), (0.43, 0.46, 0.47), team[2])
        if ear == "bear":
            ball(kit, (0.25, BAR + 0.62, s * 2.35), (0.2, 0.55, 0.52), team[0])
            ball(kit, (0.12, BAR + 0.64, s * 2.35), (0.16, 0.36, 0.34), PINK)
        else:
            horn = Kit()
            lathe(horn, [(0.001, 0.95), (0.06, 0.9), (0.2, 0.55), (0.42, 0.0), (0.4, -0.2)][::-1], 18)
            horn.v[0][:, 0] *= 0.42
            kit.merge(horn, turn(0, s * 0.22, 0), (0.25, BAR + 0.35, s * 2.3))
            paint(kit, team[0])
            inner = Kit()
            lathe(inner, [(0.001, 0.72), (0.05, 0.68), (0.25, 0.1), (0.2, -0.05)][::-1], 14)
            inner.v[0][:, 0] *= 0.42
            kit.merge(inner, turn(0, s * 0.22, 0), (0.12, BAR + 0.42, s * 2.3))
            paint(kit, CREAM)
    ball(kit, (-0.25, BAR + 0.42, 0), (0.17, 0.16, 0.26), INK, SHINY)
    return kit


def mitten(team):
    """One sliding door of a goal: a flat stuffed paw, palm toward -x, thumb toward +z (the open side)."""
    kit = Kit()
    high, wide = 2.35, 1.16
    pillow(kit, (0.02, 0.95, 0), (0.44, 1.9, wide), team[0], bevel=0.21, puff=0.05, step=0.16)
    for k, zed in enumerate((-0.37, 0.0, 0.37)):
        ball(kit, (0.02, 1.86 + (0.1 if k == 1 else 0), zed), (0.22, 0.42, 0.21), team[0])
        ball(kit, (-0.17, 1.92 + (0.1 if k == 1 else 0), zed), (0.07, 0.17, 0.13), PINK)
    ball(kit, (-0.2, 1.1, 0), (0.1, 0.34, 0.36), PINK)
    pillow(kit, (0.02, 0.16, 0), (0.5, 0.34, wide + 0.04), CREAM, bevel=0.15, puff=0.03, step=0.16)
    stitches(kit, [(-0.215, 0.44, t) for t in np.linspace(-0.48, 0.48, 5)], CREAM, 0.1, 0.08, 0.014)
    return kit


def bumper():
    kit = Kit()
    turned(kit, (0, 0, 0), [(0.001, 0), (0.86, 0), (0.9, 0.05), (0.84, 0.12), (0.62, 0.16), (0.52, 0.3), (0.5, 0.5)], CREAM, 32)
    head = [(0.5, 0.42), (0.74, 0.42), (0.86, 0.5), (0.9, 0.62), (0.84, 0.8), (0.66, 0.97), (0.42, 1.06), (0.001, 1.08)]

    def puff(v, a, row):
        push = 1 + 0.045 * np.abs(np.cos(a * 4)) * np.clip(row, 0, 3) / 3
        v = v.copy()
        v[:, 0] *= push
        v[:, 2] *= push
        return v
    part = Kit()
    lathe(part, head, 48, shape=puff)
    kit.merge(part)
    paint(kit, BERRY)
    a = np.arctan2(kit.v[-1][:, 2], kit.v[-1][:, 0])
    kit.c[-1][np.floor(a / (math.pi / 4) + 0.001) % 2 == 0] = CREAM
    turned(kit, (0, 1.05, 0), [(0.001, 0.0), (0.33, 0.0), (0.36, 0.05), (0.33, 0.1), (0.27, 0.075), (0.001, 0.075)], GOLD, 28, SHINY)
    for sx in (-1, 1):
        for sz in (-1, 1):
            turned(kit, (sx * 0.085, 1.09, sz * 0.085), [(0.001, 0.045), (0.04, 0.045), (0.045, 0.03)][::-1], INK, 10, SHINY)
    rope(kit, [(-0.085, 1.13, -0.085), (0, 1.17, 0), (0.085, 1.13, 0.085)], 0.022, CREAM, 6, THREAD)
    rope(kit, [(0.085, 1.13, -0.085), (0, 1.18, 0), (-0.085, 1.13, 0.085)], 0.022, CREAM, 6, THREAD)
    return kit


def spring():
    kit = Kit()
    turned(kit, (0, 0, 0), [(1.12, -0.02), (1.14, 0.03), (1.08, 0.075), (0.98, 0.06), (0.94, 0.02)], GOLD, 40)
    for k in range(16):
        a = TAU * k / 16
        ball(kit, (math.cos(a) * 1.05, 0.075, math.sin(a) * 1.05), (0.045, 0.03, 0.045), CREAM, SHINY, sides=8, rows=5)
    return kit


def spring_pad():
    kit = Kit()
    turned(kit, (0, 0, 0), [(0.97, 0.02), (0.9, 0.035), (0.5, 0.05), (0.001, 0.055)], MINT, 40)
    star = []
    for k in range(10):
        a = TAU * k / 10
        r = 0.62 if k % 2 == 0 else 0.29
        star.append((math.sin(a) * r, 0.075, -math.cos(a) * r))
    v = [(0, 0.09, 0)] + star
    kit.add(v, [(0, (i + 1) % 10 + 1, i + 1) for i in range(10)])
    paint(kit, CREAM)
    stitches(kit, star + star[:1], BERRY, 0.08, 0.05, 0.013)
    return kit


ROWS = 6


def seats():
    """Rows as (x, y, z, looking) for the crowd, and the steps they sit on."""
    s = L["stand"]
    far, near, side = s["z"], s["near"], s["x"]
    out, steps = [], []
    for row in range(ROWS):
        y, z = 0.15 + row * 0.62, far - row * 1.02
        steps.append(((0, y - 0.35, z), (36.5, 0.7, 1.06), 0.0, row))
        for k in range(38):
            out.append((-17.6 + k * 0.951 + (0.47 if row % 2 else 0), y, z - 0.05, 0.0, row))
    for side_ in (-1, 1):
        for row in range(ROWS - 1):
            y, x = 0.15 + row * 0.62, side_ * (side + row * 1.02)
            steps.append(((x, y - 0.35, -0.6), (1.06, 0.7, 19.0), 0.0, row))
            for k in range(19):
                out.append((x, y, -9.6 + k * 0.98 + (0.45 if row % 2 else 0), -side_ * math.pi / 2, row))
    for row in range(2):
        y, z = -0.55 + row * 0.1, near + row * 1.05
        steps.append(((0, y - 0.35, z), (34.0, 0.7, 1.06), 0.0, row))
        for k in range(34):
            out.append((-16.4 + k * 0.99 + (0.47 if row % 2 else 0), y, z, math.pi, row))
    return out, steps


def stands():
    kit = Kit()
    _, steps = seats()
    for at, size, yaw, row in steps:
        pillow(kit, at, size, PLUM if row % 2 else LILAC, yaw, bevel=0.14, puff=0.0, step=0.9, seed=row)
        long = 0 if size[0] > size[2] else 2
        half = size[long] / 2 - 0.4
        face = np.array([0.0, 0.0, 0.0])
        face[2 - long] = 0.54 * (1 if long == 0 and at[2] < 0 else -1 if long == 0 else -np.sign(at[0]))
        path = []
        for t in np.linspace(-half, half, 40):
            p = np.array(at) + face
            p[long] += t
            p[1] += 0.12
            path.append(p)
        stitches(kit, path, CREAM if row % 2 else PLUM, 0.24, 0.2, 0.026)
    s = L["stand"]
    # The front rail with felt pennants, one colour per half.
    for x0, x1, team in ((-17.6, -0.2, BLUE), (0.2, 17.6, RED)):
        rail = [(x, 0.62, s["z"] + 0.72) for x in np.linspace(x0, x1, 12)]
        rope(kit, rail, 0.09, CREAM, 10)
        for k, x in enumerate(np.linspace(min(x0, x1) + 0.6, max(x0, x1) - 0.6, 15)):
            flag = Kit()
            flag.add([(-0.5, 0, 0), (0.5, 0, 0), (0, -0.85, 0.04), (-0.5, 0, 0.05), (0.5, 0, 0.05), (0, -0.85, 0.09)], [(0, 1, 2), (3, 5, 4), (0, 2, 5), (0, 5, 3), (1, 4, 5), (1, 5, 2)])
            kit.merge(flag, at=(x, 0.58, s["z"] + 0.76))
            paint(kit, team[k % 2] if k % 2 == 0 else CREAM)
    for side in (-1, 1):
        team = BLUE if side < 0 else RED
        x = side * (s["x"] - 0.75)
        rope(kit, [(x, 0.62, z) for z in np.linspace(-9.8, 8.6, 12)], 0.09, CREAM, 10)
        for k, z in enumerate(np.linspace(-9.3, 8.1, 15)):
            flag = Kit()
            flag.add([(0, 0, -0.5), (0, 0, 0.5), (0.04, -0.85, 0), (0.05, 0, -0.5), (0.05, 0, 0.5), (0.09, -0.85, 0)], [(0, 1, 2), (3, 5, 4), (0, 2, 5), (0, 5, 3), (1, 4, 5), (1, 5, 2)])
            kit.merge(flag, at=(x - side * 0.09, 0.58, z))
            paint(kit, team[0] if k % 2 == 0 else CREAM)
    return kit


def masts():
    kit = Kit()
    for x, z in ((-18.6, -17.2), (18.6, -17.2), (-5.4, -17.8), (5.4, -17.8), (-23.0, 5.5), (23.0, 5.5)):
        for k in range(8):
            rope(kit, [(x, -1 + k * 1.15, z), (x, 0.17 + k * 1.15, z)], 0.17, CREAM if k % 2 else BERRY, 12)
        ball(kit, (x, 8.4, z), (0.32, 0.32, 0.32), GOLD, SHINY)
    return kit


def lamp():
    kit = Kit()
    pillow(kit, (0, 0, 0), (2.5, 1.35, 0.4), PLUM, bevel=0.17, puff=0.03, step=0.3)
    for a in range(4):
        for b in range(2):
            at = (-0.87 + a * 0.58, -0.29 + b * 0.58, 0.2)
            turned(kit, at, [(0.001, 0), (0.25, 0), (0.26, 0.08), (0.22, 0.1)], GOLD, 14, SHINY, turn(0, math.pi / 2, 0))
            ball(kit, at, (0.2, 0.2, 0.13), rgb("ffe6b0"), LIT, sides=12, rows=7)
    return kit


def critter(kind):
    """Somebody in the crowd, white where the shader paints the coat. Paws carry stuff 0.3 so they can fly up."""
    kit = Kit()
    coat, pale = (1, 1, 1), CREAM
    ball(kit, (0, 0.3, 0), (0.3, 0.34, 0.26), coat, sides=10, rows=7)
    ball(kit, (0, 0.8, 0.02), (0.36, 0.3, 0.31), coat, sides=12, rows=8)
    ball(kit, (0, 0.71, 0.27), (0.15, 0.1, 0.09), pale, sides=8, rows=5)
    ball(kit, (0, 0.76, 0.36), (0.05, 0.035, 0.03), INK, SHINY, sides=6, rows=4)
    for s in (-1, 1):
        ball(kit, (s * 0.15, 0.85, 0.285), (0.045, 0.06, 0.03), INK, SHINY, sides=6, rows=5)
        ball(kit, (s * 0.31, 0.38, 0.1), (0.1, 0.17, 0.1), coat, THREAD, sides=7, rows=5)
        if kind == 0:
            ball(kit, (s * 0.25, 1.06, 0), (0.13, 0.13, 0.07), coat, sides=8, rows=5)
        elif kind == 1:
            ball(kit, (s * 0.13, 1.25, -0.02), (0.075, 0.28, 0.06), coat, FELT, turn(0, 0, -s * 0.2), sides=8, rows=6)
        else:
            horn = Kit()
            lathe(horn, [(0.14, 0.0), (0.09, 0.14), (0.001, 0.26)], 7)
            horn.v[0][:, 2] *= 0.5
            kit.merge(horn, turn(0, 0, -s * 0.25), (s * 0.2, 1.0, 0))
            paint(kit, coat)
    return kit


def far_things():
    """Cushion hills and felt trees behind the stands, soft shapes against the dusk."""
    kit = Kit()
    r = rng(5)
    for k in range(17):
        x = -48 + k * 6 + r.uniform(-1.5, 1.5)
        z = -27 - r.uniform(0, 14)
        size = r.uniform(5, 8.5)
        ball(kit, (x, -3.6, z), (size, size * r.uniform(0.55, 0.85), size * 0.8), [rgb("7a5aa8"), rgb("5d4a94"), rgb("8f62a6"), rgb("4b4a8a")][k % 4], sides=26, rows=13)
        if k % 2 == 0:
            tx, tz = x + r.uniform(-2, 2), z + size * 0.55
            rope(kit, [(tx, -1, tz), (tx, 2.2, tz)], 0.25, WOOD, 8)
            for step in range(3):
                turned(kit, (tx, 1.5 + step * 1.0, tz), [(0.001, 0), (1.35 - step * 0.32, 0.05), (1.3 - step * 0.32, 0.25), (0.35, 1.2), (0.001, 1.35)], [rgb("3f7f8c"), rgb("4a9696")][k // 2 % 2], 16)
    return kit


def shade(kits, solids, rays=10, reach=1.4):
    tree = tree_of(solids)
    for kit in kits:
        v, f, c, uv = kit.arrays()
        uv[:, 0] = ambient(v, vertex_normals(v, f), tree, rays, reach)
        kit.v, kit.f, kit.c, kit.uv = [v], [f], [c], [uv]


def main():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    made = {"pitch": pitch(), "table": table(), "boards": boards(), "goal0": goal(BLUE, "bear"), "goal1": goal(RED, "cat"),
            "mitten0": mitten(BLUE), "mitten1": mitten(RED), "bumper": bumper(), "spring": spring(), "spring_pad": spring_pad(),
            "stands": stands(), "masts": masts(), "lamp": lamp(), "critter0": critter(0), "critter1": critter(1), "critter2": critter(2), "far": far_things()}
    say("made", {k: k_.n for k, k_ in made.items()})
    shade([made["boards"], made["table"]], [made["boards"], made["table"], made["pitch"]], 9)
    for key in ("goal0", "goal1", "mitten0", "mitten1", "bumper", "spring", "spring_pad", "lamp", "critter0", "critter1", "critter2"):
        shade([made[key]], [made[key]], 14, 0.9)
    shade([made["stands"]], [made["stands"]], 6)
    say("shaded")
    objects = [to_object(name, kit, 180 if name.startswith(("critter", "far", "goal")) else 60, False) for name, kit in made.items()]
    say("triangles", {o.name: len(o.data.polygons) for o in objects})
    os.makedirs(OUT + "/meshes", exist_ok=True)
    export(OUT + "/meshes/park.glb", objects)
    json.dump([[round(c, 3) for c in seat] for seat in seats()[0]], open(OUT + "/seats.json", "w"))
    say("done")


main()
