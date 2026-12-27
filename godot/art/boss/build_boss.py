"""Models Grumblegear and his table.
Run: blender -b --factory-startup -P godot/art/boss/build_boss.py -- godot/modes/boss [fast] [only=boss|table]
Writes meshes/grumblegear.glb and meshes/toybox.glb. Vertex colour is the paint, linear. UV is (stuff, open to the sky):
0 plush, 0.25 cloth and wood, 0.5 glossy paint, 0.75 brass, 1 the glass of his lamps,
1.25 a light of its own colour. See shaders/toy.gdshader."""
import json
import math
import os
import sys
import time

import bpy
import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, "../arena"))
sys.path.insert(0, os.path.join(HERE, "../animals"))
from kit import *  # noqa: F403
import sdf
from sdf import Sculpt, v3

ARGS = sys.argv[sys.argv.index("--") + 1:]
OUT = ARGS[0]
FAST = "fast" in ARGS
ONLY = next((a[5:] for a in ARGS if a.startswith("only=")), "")
LAYOUT = json.load(open(OUT + "/boss_layout.json"))
PLUSH, CLOTH, PAINT, BRASS, GLASS, LIT = 0.0, 0.25, 0.5, 0.75, 1.0, 1.25
STARTED = time.time()


def say(*words):
    print("[%5.1fs]" % (time.time() - STARTED), *words, flush=True)


def ink(hexed):
    c = np.array([int(hexed[i:i + 2], 16) / 255 for i in (0, 2, 4)])
    return np.where(c <= 0.04045, c / 12.92, ((c + 0.055) / 1.055) ** 2.4)


PLUM, DUSK, CREAM = ink("7b58b8"), ink("4d3a8c"), ink("ffe3b8")
IVORY, GOLD, RED = ink("fff4d6"), ink("eeb048"), ink("e2343f")
TEAL, NAVY, WHITE = ink("1fa3a0"), ink("23315f"), ink("fff6e4")
MOUTH, ROSE = ink("4a1230"), ink("ff8fa0")
OAK, HONEY, WALNUT = ink("b0713a"), ink("d99a55"), ink("6b3f26")


def lathed(kit, profile, at, paint, stuff, sides=48, spin=np.eye(3)):
    lathe(kit, profile, sides, paint, (stuff, 1), shape=lambda v, a, k: v @ np.asarray(spin).T + np.asarray(at, float))


def ball(kit, at, r, paint, stuff, sides=20, spin=np.eye(3)):
    rows = max(6, sides // 2)
    arc = [(math.sin(math.pi * i / rows), -math.cos(math.pi * i / rows)) for i in range(rows + 1)]
    lathe(kit, arc, sides, paint, (stuff, 1), shape=lambda v, a, k: (v * np.broadcast_to(np.asarray(r, float), 3)) @ np.asarray(spin).T + np.asarray(at, float))


def hoop(kit, at, r, thick, paint, stuff, spin=np.eye(3), count=40, sides=10, squash=1.0):
    loop = [np.asarray(spin) @ np.array([math.cos(a) * r, math.sin(a) * r * squash, 0]) + np.asarray(at, float) for a in np.linspace(0, TAU, count + 1)]
    tube(kit, loop, thick, sides, paint, (stuff, 1), caps=False)


def box(kit, at, size, paint, stuff, spin=None, bevel=0.05, step=0.5, wobble=0.0, seed=1):
    """A box with round edges, in plain paint."""
    mine = Kit()
    block(mine, (0, 0, 0), size, None, bevel, seed, step, 0, wobble, 0.5)
    v, f, _, _ = mine.arrays()
    kit.add(v @ (np.eye(3) if spin is None else np.asarray(spin)).T + np.asarray(at, float), f, paint, (stuff, 1))


def clay(kit, sculpt, h, paint, stuff):
    """A smooth sculpted piece. paint(points) gives every point its colour."""
    v, f = sculpt.mesh(h * (1.6 if FAST else 1.0), 3)
    tris = np.vstack([f[:, [0, 1, 2]], f[:, [0, 2, 3]]])
    middle = v[tris].mean(1)
    n = np.cross(v[tris[:, 1]] - v[tris[:, 0]], v[tris[:, 2]] - v[tris[:, 0]])
    out = sdf.gradient(sculpt, middle[::37])
    if (n[::37] * out).sum() < 0:
        tris = tris[:, ::-1]
    colours = paint(v) if callable(paint) else np.broadcast_to(paint, (len(v), 3))
    kit.add(v, tris, (0, 0, 0), (stuff, 1))
    kit.c[-1] = np.array(colours, float)


def blend(a, b, t):
    return a + (b - a) * np.clip(t, 0, 1)[:, None]


def letter(kit, text, at, size, depth, paint, stuff, spin=np.eye(3)):
    curve = bpy.data.curves.new("letter", "FONT")
    curve.body = text
    curve.size = size
    curve.extrude = depth
    curve.bevel_depth = size * 0.018
    curve.bevel_resolution = 1
    curve.offset = size * 0.012
    curve.align_x, curve.align_y = "CENTER", "CENTER"
    obj = bpy.data.objects.new("letter", curve)
    bpy.context.collection.objects.link(obj)
    mesh = bpy.data.meshes.new_from_object(obj.evaluated_get(bpy.context.evaluated_depsgraph_get()))
    v = np.array([p.co for p in mesh.vertices])
    mesh.calc_loop_triangles()
    f = np.array([t.vertices for t in mesh.loop_triangles])
    bpy.data.objects.remove(obj)
    kit.add(v @ np.asarray(spin).T + np.asarray(at, float), f, paint, (stuff, 1))


def star(kit, at, r, paint, stuff, spin=np.eye(3), depth=0.03):
    pts = [(math.sin(k * math.pi / 5) * r * (1 if k % 2 == 0 else 0.45), math.cos(k * math.pi / 5) * r * (1 if k % 2 == 0 else 0.45)) for k in range(10)]
    v = [[x, y, 0] for x, y in pts] + [[0, 0, depth]]
    f = [(k, 10, (k + 1) % 10) for k in range(10)]
    kit.add(np.array(v) @ np.asarray(spin).T + np.asarray(at, float), f, paint, (stuff, 1))


def stitches(kit, path, paint, size=0.028, gap=0.13):
    path = np.asarray(path, float)
    lengths = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(path, axis=0), axis=1))])
    at = lambda s: np.array([np.interp(s, lengths, path[:, i]) for i in range(3)])
    for k in range(int(lengths[-1] / gap)):
        a, b = at(k * gap + gap * 0.15), at(k * gap + gap * 0.75)
        tube(kit, [a, (a + b) / 2 * 1.0, b], [size * 0.6, size, size * 0.6], 6, paint, (CLOTH, 1))


# ---------------------------------------------------------------- Grumblegear
def base():
    kit = Kit()
    lathed(kit, [(0.0, 0.0), (0.09, 0.01), (0.17, 0.1), (0.2, 0.34), (0.42, 0.42)], (0, 0, 0), GOLD, BRASS, 32)
    profile = [(0.42, 0.42), (0.75, 0.47), (1.15, 0.6), (1.5, 0.78), (1.74, 0.96)]
    sides = 120
    mine = Kit()
    lathe(mine, profile, sides, WHITE, (PAINT, 1))
    v, f, c, uv = mine.arrays()
    turn_by = np.arctan2(v[:, 2], v[:, 0]) + np.hypot(v[:, 0], v[:, 2]) * 0.55
    slot = np.floor(turn_by / TAU * 12).astype(int) % 3
    c = np.array([RED, WHITE, TEAL])[slot]
    kit.add(v, f, (0, 0, 0), (PAINT, 1))
    kit.c[-1] = c
    lathed(kit, [(1.74, 0.96), (1.83, 0.98), (1.88, 1.06), (1.83, 1.14), (1.72, 1.16)], (0, 0, 0), GOLD, BRASS, 72)
    lathed(kit, [(1.72, 1.16), (1.55, 1.34), (1.3, 1.5), (1.1, 1.56), (0, 1.56)], (0, 0, 0), NAVY, PAINT, 72)
    for k in range(16):
        a = TAU * k / 16
        star(kit, (math.cos(a) * 1.545, 1.35, math.sin(a) * 1.545), 0.13, GOLD, BRASS, turn(math.pi / 2 - a, -0.72), 0.03)
        ball(kit, (math.cos(a + 0.2) * 1.87, 1.06, math.sin(a + 0.2) * 1.87), 0.05, WHITE, PAINT, 10)
    return {"base": kit}


def body():
    s = Sculpt()
    s.add(sdf.ball(v3(0, 2.28, 0), (1.52, 1.12, 1.36)), "b")
    s.add(sdf.ball(v3(0, 2.15, 0.35), (1.22, 0.98, 1.2)), "b", 0.4)
    s.add(sdf.ball(v3(0, 3.0, -0.02), (1.2, 0.66, 1.0)), "b", 0.5)
    s.both(lambda k: sdf.ball(v3(1.12 * k, 2.98, 0.05), 0.42), "b", 0.3)

    def paint(p):
        tummy = 1 - np.sqrt((p[:, 0] / 0.98) ** 2 + ((p[:, 1] - 2.2) / 0.86) ** 2)
        c = blend(np.broadcast_to(PLUM, (len(p), 3)), DUSK, np.clip((-p[:, 2] - 0.2) / 1.0, 0, 1) * 0.55)
        return np.where(((tummy > 0) & (p[:, 2] > 0.2))[:, None], CREAM, c)

    plush, bits = Kit(), Kit()
    clay(plush, s, 0.06, paint, PLUSH)
    # Belt, buckle, buttons, collar, shoulder sockets, key plate: he is half plush, half clock.
    ring = []
    for a in np.linspace(0, TAU, 73):
        way = np.array([math.sin(a), 0, math.cos(a)])
        ring.append(sdf.cast(s, np.array([way[0] * 2.4]), np.array([1.72]), way[2] * 2.4, away=-way)[0] + way * 0.02)
    tube(bits, ring, 0.115, 8, RED, (PAINT, 1), caps=False, squash=1.0)
    front = ring[0]
    box(bits, front + v3(0, 0, 0.07), (0.62, 0.42, 0.12), GOLD, BRASS, None, 0.06, 0.2)
    star(bits, front + v3(0, 0.0, 0.13), 0.14, RED, PAINT)
    for y in (2.35, 2.78):
        p = sdf.cast(s, np.array([0.0]), np.array([y]), 2.4)[0]
        lathed(bits, [(0, 0.1), (0.1, 0.1), (0.13, 0.12), (0.17, 0.09), (0.17, 0.0)][::-1], p, GOLD, BRASS, 24, turn(0, math.pi / 2))
    lathed(bits, [(0.86, 3.42), (0.93, 3.5), (0.93, 3.6), (0.84, 3.66), (0.7, 3.62), (0.0, 3.6)], (0, 0, 0), GOLD, BRASS, 48)
    for k in range(10):
        a = TAU * k / 10
        ball(bits, (math.cos(a) * 0.93, 3.55, math.sin(a) * 0.93), 0.06, RED, PAINT, 10)
    for k in (1, -1):
        spin = turn(0, 0, -math.pi / 2 * k)
        lathed(bits, [(0.44, -0.06), (0.5, 0.0), (0.5, 0.12), (0.4, 0.2), (0.0, 0.2)], (1.42 * k, 3.0, 0.08), GOLD, BRASS, 32, spin)
    lathed(bits, [(0.62, -0.1), (0.66, 0.02), (0.6, 0.1), (0.3, 0.13), (0.0, 0.13)], (0, 1.95, -1.31), GOLD, BRASS, 40, turn(0, -math.pi / 2))
    for k in range(8):
        a = TAU * k / 8
        ball(bits, (math.cos(a) * 0.5, 1.95 + math.sin(a) * 0.5, -1.42), 0.05, WHITE, PAINT, 8)
    for side in (1, -1):
        line = [sdf.cast(s, np.array([x * side]), np.array([y]), -2.4, away=(0, 0, 1))[0] + v3(0, 0, -0.012) for x, y in ((0.72, 3.25), (0.86, 2.8), (0.92, 2.3), (0.84, 1.75))]
        stitches(bits, sdf.spline(line, 0.1, 8)[0], CREAM, 0.03, 0.17)
    # A patch from some earlier fight.
    p = sdf.cast(s, np.array([1.05]), np.array([2.62]), 2.4)[0]
    box(bits, p + v3(-0.03, 0, -0.0), (0.44, 0.44, 0.08), TEAL, CLOTH, turn(0.62, -0.18, 0.25), 0.03, 0.12)
    return {"body": plush, "body_bits": bits}


def head():
    """Origin at the neck."""
    s = Sculpt()
    s.add(sdf.ball(v3(0, 0.98, -0.05), (1.24, 1.06, 1.08)), "h")
    s.add(sdf.ball(v3(0, 0.45, 0.05), (1.08, 0.62, 0.95)), "h", 0.4)
    s.both(lambda k: sdf.ball(v3(0.36 * k, 0.5, 0.92), (0.5, 0.42, 0.46)), "h", 0.22)
    s.add(sdf.ball(v3(0, 0.1, 0.72), (0.42, 0.28, 0.4)), "h", 0.2)
    s.both(lambda k: sdf.ball(v3(1.12 * k, 1.42, -0.12), (0.2, 0.3, 0.12), sdf.turn(0, 0, -38 * k)), "h", 0.1)

    def paint(p):
        muzzle = np.minimum(np.linalg.norm((p - v3(0.36, 0.5, 0.95)) / v3(0.56, 0.5, 0.55), axis=1), np.linalg.norm((p - v3(-0.36, 0.5, 0.95)) / v3(0.56, 0.5, 0.55), axis=1))
        muzzle = np.minimum(muzzle, np.linalg.norm((p - v3(0, 0.08, 0.78)) / v3(0.5, 0.36, 0.5), axis=1))
        c = blend(np.broadcast_to(PLUM, (len(p), 3)), DUSK, np.clip((-p[:, 2] - 0.1) / 1.0, 0, 1) * 0.55)
        blush = np.exp(-((np.abs(p[:, 0]) - 0.88) ** 2 + (p[:, 1] - 0.72) ** 2 + (p[:, 2] - 0.62) ** 2) * 16)
        c = blend(c, ROSE, blush * 0.75)
        return np.where((muzzle < 1)[:, None], CREAM, c)

    plush, bits = Kit(), Kit()
    clay(plush, s, 0.05, paint, PLUSH)
    # The seam over the crown, and freckles where the whiskers go in.
    line = [v3(0, 0.98 + math.sin(a) * 1.075, -0.05 + math.cos(a) * 1.1) for a in np.linspace(0.75, 2.6, 24)]
    stitches(bits, line, CREAM, 0.03, 0.15)
    out = {"head": plush, "head_bits": bits}
    for k, name in ((1, "L"), (-1, "R")):
        # Swooping moustache, fat in the middle, curling up at the tip.
        m = Sculpt()
        pts = [v3(0.02 * k, 0.05, 0.0), v3(0.3 * k, 0.02, 0.05), v3(0.68 * k, -0.18, -0.06), v3(1.02 * k, -0.24, -0.26), v3(1.3 * k, -0.02, -0.42), v3(1.38 * k, 0.24, -0.44)]
        m.add(sdf.tube(pts, [0.2, 0.3, 0.29, 0.22, 0.14, 0.05]), "m")
        whisk = Kit()
        clay(whisk, m, 0.035, lambda p: blend(np.broadcast_to(IVORY, (len(p), 3)), GOLD, np.clip((np.abs(p[:, 0]) - 0.9) / 0.6, 0, 1) * 0.55), PLUSH)
        out["whisker_" + name] = whisk
        t = Kit()
        curve = [v3(0.40 * k, 0.32, 1.18), v3(0.44 * k, 0.0, 1.3), v3(0.45 * k, -0.52, 1.42), v3(0.38 * k, -1.08, 1.36)]
        pts, rad = sdf.spline(curve, [0.17, 0.165, 0.13, 0.035], 6)
        tube(t, pts, rad, 16, IVORY, (PAINT, 1))
        lathed(t, [(0.2, -0.05), (0.215, 0.0), (0.2, 0.05)], (0.435 * k, 0.06, 1.29), GOLD, BRASS, 20, turn(0, -0.3))
        out["tusk_" + name] = t
        b = Kit()
        brow = Sculpt().add(sdf.tube([v3(-0.32 * k, -0.02, 0.02), v3(0, 0.05, 0.05), v3(0.36 * k, 0.0, -0.06)], [0.1, 0.15, 0.08]), "b")
        clay(b, brow, 0.03, IVORY, PLUSH)
        out["brow_" + name] = b
    nose = Kit()
    clay(nose, Sculpt().add(sdf.ball(v3(0, 0, 0), (0.4, 0.3, 0.28)), "n"), 0.03, WHITE, GLASS)
    out["nose"] = nose
    mouth = Kit()
    ball(mouth, (0, 0, 0), (0.42, 0.42, 0.24), MOUTH, PAINT, 24)
    ball(mouth, (0, -0.2, 0.12), (0.26, 0.15, 0.17), ROSE, PAINT, 16)
    out["mouth"] = mouth
    hat = Kit()
    lathed(hat, [(0.0, -0.02), (0.58, -0.02), (0.7, 0.04), (0.72, 0.1), (0.64, 0.09), (0.46, 0.07), (0.46, 0.4), (0.43, 0.6), (0.3, 0.72), (0.0, 0.76)], (0, 0, 0), TEAL * 0.55, CLOTH, 48)
    lathed(hat, [(0.465, 0.09), (0.485, 0.1), (0.485, 0.24), (0.465, 0.25)], (0, 0, 0), RED, CLOTH, 48)
    gear(hat, (0.0, 0.3, 0.5), 0.2, turn(0.0))
    out["hat"] = hat
    lid = Kit()
    return out


def gear(kit, at, r, spin, teeth=9, paint=GOLD, stuff=BRASS, thick=0.09):
    spin = np.asarray(spin)
    lathed(kit, [(r * 0.35, -thick / 2), (r * 0.85, -thick / 2), (r * 0.85, thick / 2), (r * 0.35, thick / 2), (r * 0.35, -thick / 2)], at, paint, stuff, 28, spin @ turn(0, math.pi / 2))
    for k in range(teeth):
        a = TAU * k / teeth
        box(kit, spin @ v3(math.cos(a) * r * 0.92, math.sin(a) * r * 0.92, 0) + np.asarray(at, float), (r * 0.34, r * 0.3, thick), paint, stuff, spin @ turn(0, 0, a), r * 0.05, 0.5)


def glove(k):
    """Origin at the wrist, knuckles toward +Z, back of the hand and its button up."""
    s = Sculpt()
    s.add(sdf.ball(v3(0, 0.0, 0.92), (0.86, 0.74, 0.74)), "g")
    s.add(sdf.ball(v3(0, -0.12, 1.2), (0.76, 0.58, 0.52)), "g", 0.25)
    s.add(sdf.ball(v3(0, 0, 0.32), (0.56, 0.52, 0.5)), "g", 0.35)
    s.add(sdf.tube([v3(-0.62 * k, -0.12, 0.52), v3(-0.86 * k, -0.2, 0.86), v3(-0.66 * k, -0.3, 1.3)], [0.24, 0.27, 0.22]), "g", 0.06)

    def paint(p):
        return blend(np.broadcast_to(RED, (len(p), 3)), RED * 0.55, np.clip(-p[:, 1] * 1.1, 0, 1))
    kit = Kit()
    clay(kit, s, 0.045, paint, PAINT)
    lathed(kit, [(0.5, -0.32), (0.64, -0.36), (0.7, -0.26), (0.7, 0.02), (0.64, 0.12), (0.5, 0.12)], (0, 0, 0), CREAM, CLOTH, 40, turn(0, math.pi / 2))
    for z in (-0.18, -0.02):
        hoop(kit, (0, 0, z), 0.7, 0.03, GOLD, BRASS)
    lathed(kit, [(0.0, 0.0), (0.42, 0.0)], (0, 0, -0.3), NAVY, CLOTH, 30, turn(0, -math.pi / 2))
    line = [v3(math.sin(a) * 0.84, 0.14 + 0.0 * a, 0.92 + math.cos(a) * 0.72) for a in np.linspace(-1.5, 1.5, 30)]
    line = [sdf.snap(s, np.array([p]), 8)[0] for p in line]
    stitches(kit, line, WHITE, 0.028, 0.15)
    top = sdf.cast(s, np.array([0.0]), np.array([0.0]), 0.0)[0] if False else v3(0, 0.7, 0.86)
    lathed(kit, [(0.36, -0.1), (0.5, -0.05), (0.52, 0.06), (0.46, 0.12), (0.4, 0.1)], top, GOLD, BRASS, 36)
    return kit


def boss_parts():
    out = {**base(), **body(), **head(), "glove_L": glove(1), "glove_R": glove(-1)}
    button = Kit()
    lathed(button, [(0.4, 0.02), (0.41, 0.1), (0.36, 0.2), (0.22, 0.27), (0.0, 0.3)], (0, 0, 0), WHITE, GLASS, 32)
    out["button"] = button
    key = Kit()
    tube(key, [v3(0, 0, 0.1), v3(0, 0, -0.3), v3(0, 0, -0.75)], 0.19, 16, GOLD, (BRASS, 1))
    lathed(key, [(0.2, 0), (0.3, 0.03), (0.3, 0.13), (0.2, 0.16)], (0, 0, -0.42), GOLD, BRASS, 28, turn(0, -math.pi / 2))
    for k in (1, -1):
        hoop(key, (0.82 * k, 0, -0.78), 0.62, 0.2, GOLD, BRASS, count=40, sides=14, squash=0.86)
        ball(key, (1.56 * k, 0, -0.78), 0.17, RED, PAINT, 16)
    ball(key, (0, 0, -0.78), (0.32, 0.32, 0.26), GOLD, BRASS, 18)
    lathed(key, [(0.2, 0.0), (0.2, 0.06), (0.0, 0.1)], (0, 0, -1.02), WHITE, GLASS, 24, turn(0, -math.pi / 2))
    out["key"] = key
    out["patch"] = Kit()
    del out["patch"]
    # A small clockwork mouse.
    m = Sculpt()
    m.add(sdf.ball(v3(0, 0.34, -0.05), (0.33, 0.3, 0.42)), "m").add(sdf.ball(v3(0, 0.3, 0.32), (0.18, 0.17, 0.26)), "m", 0.16)
    mouse = Kit()
    clay(mouse, m, 0.025, lambda p: np.where((np.abs(p[:, 1] - 0.27) < 0.035)[:, None], GOLD, blend(np.broadcast_to(ink("ff9d3c"), (len(p), 3)), ink("c9462c"), np.clip((0.3 - p[:, 1]) * 5, 0, 1))), PAINT)
    ball(mouse, (0, 0.33, 0.58), 0.07, RED, PAINT, 12)
    for k in (1, -1):
        lathed(mouse, [(0.0, -0.03), (0.2, -0.03), (0.23, 0.0), (0.2, 0.03), (0.0, 0.03)], (0.24 * k, 0.66, 0.06), ink("ff9d3c"), PAINT, 22, turn(0.35 * k, math.pi / 2 - 0.2))
        lathed(mouse, [(0.0, 0.035), (0.14, 0.035)][::-1], (0.24 * k, 0.66, 0.065), ROSE, PAINT, 22, turn(0.35 * k, math.pi / 2 - 0.2))
        ball(mouse, (0.12 * k, 0.42, 0.42), 0.065, WHITE, PAINT, 12)
        ball(mouse, (0.125 * k, 0.43, 0.475), 0.033, NAVY * 0.3, PAINT, 8)
        for z in (-0.22, 0.2):
            lathed(mouse, [(0, -0.05), (0.11, -0.05), (0.13, 0), (0.11, 0.05), (0, 0.05)], (0.27 * k, 0.13, z), NAVY, PAINT, 18, turn(0, 0, math.pi / 2))
    tail = sdf.spline([v3(0, 0.28, -0.44), v3(0.06, 0.3, -0.65), v3(-0.05, 0.42, -0.82), v3(0.03, 0.58, -0.86)], [0.035, 0.03, 0.025, 0.02], 5)
    tube(mouse, tail[0], tail[1], 7, NAVY, (PAINT, 1))
    out["mouse"] = mouse
    little = Kit()
    tube(little, [v3(0, 0, 0), v3(0, 0.12, 0), v3(0, 0.22, 0)], 0.04, 8, GOLD, (BRASS, 1))
    for k in (1, -1):
        hoop(little, (0.13 * k, 0.32, 0), 0.11, 0.04, GOLD, BRASS, count=18, sides=7)
    out["mouse_key"] = little
    return out


# ---------------------------------------------------------------- the table and the attic
def chunk_poly():
    return np.array(LAYOUT["chunks"][0]["poly"], float)


def offset(poly, by):
    """Outline moved outward by this much, corners kept."""
    poly = ccw(poly)
    out = []
    for i in range(len(poly)):
        a, b, c = poly[i - 1], poly[i], poly[(i + 1) % len(poly)]
        n1 = np.array([(b - a)[1], -(b - a)[0]]) / np.linalg.norm(b - a)
        n2 = np.array([(c - b)[1], -(c - b)[0]]) / np.linalg.norm(c - b)
        m = (n1 + n2) / (1 + n1 @ n2)
        out.append(b + m * by)
    return np.array(out)


def table():
    kit = Kit()
    poly = ccw(chunk_poly())
    inner = offset(poly, -0.42)
    r = rng(4)
    # Boards running left to right, honey and calm, each a little different.
    z = inner[:, 1].min()
    row = 0
    while z < inner[:, 1].max() - 0.05:
        deep = 0.86
        x = -15.0 + (row % 3) * 1.9
        while x < 11:
            long = r.uniform(4.2, 6.6)
            cell = np.array([[x, z], [x + long, z], [x + long, z + deep], [x, z + deep]])
            cell = clip_to(cell, inner)
            if len(cell) >= 3 and area(cell) > 0.06:
                cell = ccw(cell)
                mine = Kit()
                slab(mine, cell, 0.0, 0.16, int(r.integers(1 << 30)), gap=0.02, bevel=0.022, tilt=0.0, chip=0.0, spacing=0.8)
                v, f, _, _ = mine.arrays()
                v[:, 1] = np.minimum(v[:, 1], 0.0)
                tone = blend(np.array([HONEY]), OAK, np.array([r.uniform(0.05, 0.55)]))[0] * 0.78
                kit.add(v, f, tone, (CLOTH, 1))
            x += long
        z += deep
        row += 1
    # Dark wood under the joints, or the attic shows through them.
    v = [[inner[:, 0].mean(), -0.06, inner[:, 1].mean()]] + [[p[0], -0.06, p[1]] for p in inner]
    kit.add(v, [(0, 1 + i, 1 + (i + 1) % len(inner)) for i in range(len(inner))] + [(0, 1 + (i + 1) % len(inner), 1 + i) for i in range(len(inner))], WALNUT * 0.35, (CLOTH, 1))
    # The edge: a raised-looking brass-nailed red rim, flush with the floor, so where it ends is never in doubt.
    outer = poly
    count = len(poly)
    for i in range(count):
        j = (i + 1) % count
        quad = np.array([inner[i], inner[j], outer[j], outer[i]])
        mine = Kit()
        slab(mine, quad, 0.005, 0.3, i + 3, gap=0.0, bevel=0.03, tilt=0.0, chip=0.0, spacing=0.5)
        v, f, _, _ = mine.arrays()
        v[:, 1] = np.minimum(v[:, 1], 0.008)
        kit.add(v, f, RED * 0.86, (PAINT, 1))
        a, b = (inner[i] + outer[i]) / 2, (inner[j] + outer[j]) / 2
        n = int(np.linalg.norm(b - a) / 0.62)
        for k in range(n):
            p = a + (b - a) * (k + 0.5) / n
            ball(kit, (p[0], 0.0, p[1]), (0.075, 0.03, 0.075), GOLD, BRASS, 10)
    # Under it a striped, scalloped skirt.
    ring = resample(offset(poly, -0.06), 0.5)
    m = len(ring)
    for i in range(m):
        a, b = ring[i], ring[(i + 1) % m]
        out = np.array([(b - a)[1], -(b - a)[0]])
        out /= np.linalg.norm(out)
        steps = np.linspace(0, 1, 7)
        verts, faces = [], []
        for s in steps:
            p = a + (b - a) * s
            drop = 1.25 + 0.36 * math.sin(math.pi * s)
            puff = 0.1 * math.sin(math.pi * s)
            verts += [[p[0] + out[0] * puff * 0.3, -0.2, p[1] + out[1] * puff * 0.3], [p[0] + out[0] * puff, -0.2 - drop * 0.6, p[1] + out[1] * puff], [p[0] + out[0] * puff, -0.2 - drop, p[1] + out[1] * puff]]
        for s in range(6):
            for q in range(2):
                A, B, C, D = s * 3 + q, s * 3 + q + 1, s * 3 + q + 4, s * 3 + q + 3
                faces += [(A, C, B), (A, D, C)]
        paint = WHITE * 0.86 if i % 2 else RED * 0.8
        kit.add(verts, faces, paint, (CLOTH, 1))
        tube(kit, [np.array(v) + np.array([out[0], 0, out[1]]) * 0.01 for v in verts[2::3]], 0.03, 5, GOLD, (BRASS, 1), caps=False)
    under = ccw(offset(poly, -0.5))
    middle = under.mean(0)
    n = len(under)
    v = [[p[0], -0.4, p[1]] for p in under] + [[middle[0] + (p[0] - middle[0]) * 0.5, -8.0, middle[1] + (p[1] - middle[1]) * 0.5] for p in under]
    f = []
    for i in range(n):
        j = (i + 1) % n
        f += [(i, j, n + j), (i, n + j, n + i)]
    kit.add(v, f, WALNUT * 0.6, (CLOTH, 1))
    return kit


def table_paint():
    """The painted ring he guards, laid on the boards."""
    kit = Kit()

    def band(r0, r1, paint, y, squash=0.8, count=96):
        a = np.linspace(0, TAU, count, endpoint=False)
        v = [[math.cos(t) * r, y, math.sin(t) * r * squash] for r in (r0, r1) for t in a]
        f = []
        for i in range(count):
            j = (i + 1) % count
            f += [(i, j, count + j), (i, count + j, count + i)]
        kit.add(v, f, paint, (CLOTH, 1))
    band(4.7, 5.0, TEAL * 0.62, 0.012)
    band(5.12, 5.2, GOLD * 0.7, 0.012)
    band(0.0, 1.5, TEAL * 0.62, 0.012, 1.0)
    band(1.62, 1.72, GOLD * 0.7, 0.012, 1.0)
    star(kit, (0, 0.016, 0), 1.25, GOLD * 0.8, CLOTH, turn(0, -math.pi / 2), 0.0)
    for k in range(12):
        t = TAU * (k + 0.5) / 12
        star(kit, (math.cos(t) * 4.1, 0.013, math.sin(t) * 4.1 * 0.8), 0.26, GOLD * 0.7, CLOTH, turn(0, -math.pi / 2), 0.0)
    return kit


def chest():
    kit, lid = Kit(), Kit()
    b = LAYOUT["box"]
    wide, front, back, top = b["x"], b["z0"], b["z1"], b["top"]
    deep = front - back
    middle = (front + back) / 2
    blue, pale = ink("2f5f9e"), ink("f4c65c")
    r = rng(8)
    thick = 0.28
    # Four sides of painted boards.
    for k in range(4):
        y = 0.35 + (top - 0.35) * (k + 0.5) / 4
        h = (top - 0.35) / 4 - 0.03
        tone = blue * r.uniform(0.85, 1.12)
        box(kit, (0, y, front - thick / 2), (wide * 2 - 0.1, h, thick), tone, CLOTH, None, 0.04, 0.9, 0.004, k)
        box(kit, (0, y, back + thick / 2), (wide * 2 - 0.1, h, thick), tone * 0.8, CLOTH, None, 0.04, 0.9)
        for s in (1, -1):
            box(kit, (s * (wide - thick / 2), y, middle), (thick, h, deep - 0.1), tone * 0.9, CLOTH, None, 0.04, 0.9)
    box(kit, (0, 0.17, middle), (wide * 2 + 0.3, 0.42, deep + 0.3), WALNUT, CLOTH, None, 0.06, 0.9)
    # Corner posts, a gold rail along the top, brass corners.
    for s in (1, -1):
        for z in (front, back):
            box(kit, (s * (wide - 0.1), top / 2 + 0.05, z), (0.5, top + 0.1, 0.42), pale * 0.9, PAINT, None, 0.07, 0.9)
            for y in (0.55, top - 0.25):
                ball(kit, (s * (wide - 0.1), y, z + 0.2), 0.11, GOLD, BRASS, 14)
    box(kit, (0, top - 0.02, front - 0.06), (wide * 2 + 0.1, 0.2, 0.42), pale * 0.9, PAINT, None, 0.05, 0.9)
    # Inside: dark, until it is not.
    box(kit, (0, 0.6, middle), (wide * 2 - 0.5, 0.1, deep - 0.5), ink("ffcf6a"), CLOTH, None, 0.02, 0.9)
    letters = "TOYBOX"
    paints = [RED, pale, TEAL, ink("ff8b3d"), ROSE, ink("7bd06a")]
    for k, char in enumerate(letters):
        x = (k - 2.5) * 1.32
        letter(kit, char, (x, 1.95 + 0.13 * math.sin(k * 1.9), front + 0.09), 1.5, 0.05, paints[k], PAINT, turn(0, 0, 0.09 * math.sin(k * 2.3)))
    for x in (-4.15, 4.15):
        star(kit, (x, 1.95, front + 0.02), 0.42, GOLD, BRASS, np.eye(3), 0.1)
    # The lid, hinged along the back edge: origin on the hinge.
    half = deep + 0.25
    arc = [(-math.cos(a), math.sin(a)) for a in np.linspace(0, math.pi, 9)]
    for i in range(8):
        a, c = arc[i], arc[i + 1]
        p = np.array([(a[0] + c[0]) / 2 * half / 2 + half / 2, (a[1] + c[1]) / 2 * 1.05])
        way = np.array([(c[0] - a[0]) * half / 2, (c[1] - a[1]) * 1.05])
        box(lid, (0, p[1] + 0.05, p[0]), (wide * 2 + 0.16, 0.2, np.linalg.norm(way) + 0.03), blue * (0.95 + 0.12 * (i % 2)), CLOTH, turn(0, -math.atan2(way[1], way[0])), 0.05, 0.9)
    for x in (-wide * 0.62, 0, wide * 0.62):
        path = [v3(x, math.sin(a) * 1.05 + 0.18, half / 2 - math.cos(a) * half / 2 * 1.03) for a in np.linspace(0, math.pi, 17)]
        tube(lid, path, 0.12, 8, pale * 0.9, (PAINT, 1))
    for s in (1, -1):
        for i in range(6):
            a, c = arc[i + 1], arc[i + 2] if i < 5 else arc[7]
        fan = [[s * (wide + 0.02), 0, half / 2]] + [[s * (wide + 0.02), y * 1.05 + 0.05, z * half / 2 + half / 2] for z, y in arc]
        faces = [(0, i, i + 1) if s < 0 else (0, i + 1, i) for i in range(1, 9)]
        lid.add(fan, faces, blue * 0.8, (CLOTH, 1))
        lid.add(np.array(fan) - np.array([s * 0.12, 0, 0]), [(c, b, a) for a, b, c in faces], blue * 0.4, (CLOTH, 1))
    box(lid, (0, 0.03, half - 0.02), (1.1, 0.5, 0.2), GOLD, BRASS, None, 0.08, 0.3)
    ball(lid, (0, -0.02, half + 0.1), (0.13, 0.16, 0.08), NAVY, PAINT, 14)
    return {"chest": kit, "lid": lid}


def book(kit, at, size, yaw, cover, seed=1, tilt=0.0):
    """A closed hardback lying flat: at is the middle of its underside."""
    w, h, d = size
    spin = turn(yaw, 0, tilt)
    put = lambda p: spin @ v3(*p) + np.asarray(at, float)
    edge = min(0.09, h * 0.16)
    box(kit, put((0, edge / 2, 0)), (w, edge, d), cover, CLOTH, spin, 0.03, 0.5)
    box(kit, put((0, h - edge / 2, 0)), (w, edge, d), cover, CLOTH, spin, 0.03, 0.5)
    box(kit, put((-w / 2 + edge / 2, h / 2, 0)), (edge, h - 0.01, d), cover * 0.9, CLOTH, spin, 0.03, 0.5)
    count = max(3, int(h / 0.07))
    for k in range(count):
        y = edge + (h - edge * 2) * (k + 0.5) / count
        off = 0.02 * math.sin(k * 5.1 + seed)
        box(kit, put((0.04 + off, y, 0)), (w - 0.18, (h - edge * 2) / count + 0.002, d - 0.14), CREAM * (0.82 if k % 2 else 0.72), CLOTH, spin, 0.012, 2.0)
    for s in (-1, 1):
        box(kit, put((-w / 2 - 0.01, h / 2 + s * h * 0.27, 0)), (0.05, 0.04, d * 0.96), GOLD, BRASS, spin, 0.01, 2.0)
    hoop(kit, put((0.05, h + 0.004, 0)), min(w, d) * 0.3, 0.022, GOLD, BRASS, spin @ turn(0, math.pi / 2), 40, 6)
    star(kit, put((0.05, h + 0.012, 0)), min(w, d) * 0.2, GOLD, BRASS, spin @ turn(0, -math.pi / 2), 0.02)


def cube(kit, at, size, yaw, texts, paint, seed=1):
    spin = turn(yaw)
    half = size / 2
    put = lambda p: spin @ v3(*p) + np.asarray(at, float)
    box(kit, put((0, half, 0)), (size, size, size), HONEY * 0.95, CLOTH, spin, size * 0.07, 0.5, 0.003, seed)
    for face, (way, text) in enumerate(zip([turn(0), turn(math.pi / 2), turn(math.pi), turn(-math.pi / 2), turn(0, -math.pi / 2)], texts)):
        turned = spin @ way
        c = paint[face % len(paint)]
        middle = put((0, half, 0)) + turned @ v3(0, 0, half)
        for a, b, w, h in ((0, 0.40, 0.86, 0.07), (0, -0.40, 0.86, 0.07), (0.40, 0, 0.07, 0.86), (-0.40, 0, 0.07, 0.86)):
            box(kit, middle + turned @ v3(a * size, b * size, 0), (w * size, h * size, 0.03), c, PAINT, turned, 0.01, 2.0)
        letter(kit, text, middle + turned @ v3(0, 0, 0.0), size * 0.78, 0.015, c, PAINT, turned)


def spool(kit, at, r, h, thread):
    lathed(kit, [(0.0, 0.0), (r, 0.0), (r, h * 0.14), (r * 0.72, h * 0.2), (r * 0.72, h * 0.8), (r, h * 0.86), (r, h), (r * 0.2, h), (r * 0.2, h * 0.7), (0, h * 0.7)], at, HONEY, CLOTH, 40)
    turns = 11
    for k in range(turns):
        y = h * (0.23 + 0.54 * k / (turns - 1))
        hoop(kit, np.asarray(at, float) + v3(0, y, 0), r * (0.8 + 0.02 * (k % 2)), h * 0.034, thread * (1.0 if k % 2 else 0.82), CLOTH, turn(0, math.pi / 2), 36, 7)


def cover():
    kit = Kit()
    at = {b["id"]: b for b in LAYOUT["blocks"]}
    b = at["books"]
    heights = [0.62, 0.5, 0.56, 0.42]
    y = 0.0
    for k, h in enumerate(heights):
        book(kit, (b["x"], y, b["z"]), (b["size"][0] - 0.02 * k, h, b["size"][2] - 0.02 * k), b["yaw"] + [0.02, -0.03, 0.03, 0.0][k], [ink("a8323e"), ink("2a7a78"), ink("d98a2b"), ink("4b4a9c")][k], k)
        y += h
    b = at["book_step"]
    book(kit, (b["x"], 0, b["z"]), (b["size"][0], 0.55, b["size"][2]), b["yaw"] + 0.03, ink("3d7a3f"), 5)
    book(kit, (b["x"], 0.55, b["z"]), (b["size"][0] - 0.05, 0.5, b["size"][2] - 0.05), b["yaw"] - 0.02, ink("b8457a"), 6)
    b = at["drum"]
    r, h = b["size"][0] / 2, b["size"][1]
    lathed(kit, [(r * 0.96, 0.0), (r * 0.96, h)], (b["x"], 0, b["z"]), WHITE, PAINT, 64)
    lathed(kit, [(r * 0.95, h - 0.03), (0, h - 0.03)], (b["x"], 0, b["z"]), CREAM, CLOTH, 64)
    for y in (0.1, h - 0.09):
        lathed(kit, [(r * 0.95, y - 0.1), (r, y - 0.1), (r + 0.02, y), (r, y + 0.09), (r * 0.93, y + 0.09)], (b["x"], 0, b["z"]), RED, PAINT, 64)
    zig = 9
    for k in range(zig * 2):
        a0, a1 = TAU * k / (zig * 2), TAU * (k + 1) / (zig * 2)
        y0, y1 = (0.24, h - 0.24) if k % 2 else (h - 0.24, 0.24)
        path = [(b["x"] + math.cos(a) * (r * 0.975), y0 + (y1 - y0) * s, b["z"] + math.sin(a) * (r * 0.975)) for s, a in ((s, a0 + (a1 - a0) * s) for s in np.linspace(0, 1, 6))]
        tube(kit, path, 0.035, 6, GOLD, (CLOTH, 1))
        ball(kit, path[0], 0.08, TEAL, PAINT, 10)
    b = at["spool"]
    spool(kit, (b["x"], 0, b["z"]), b["size"][0] / 2, b["size"][1], ink("38a8d8"))
    b = at["cube_a"]
    cube(kit, (b["x"], b["size"][1] - 1.3, b["z"]), 1.3, b["yaw"], "ABCDA", [RED, TEAL, GOLD], 3)
    b = at["cube_b"]
    cube(kit, (b["x"], b["size"][1] - 1.3, b["z"]), 1.3, b["yaw"], "ZGEAG", [TEAL, RED, ink("7a55c8")], 4)
    return kit


def dollhouse(kit, at, yaw, big):
    """Somebody is still up in there: warm windows in the dark."""
    spin = turn(yaw)
    put = lambda x, y, z: spin @ (v3(x, y, z) * big) + np.asarray(at, float)
    part = lambda x, y, z, size, paint, stuff, more=None, bevel=0.03: box(kit, put(x, y, z), np.array(size) * big, paint, stuff, spin if more is None else spin @ more, bevel * big, 2.0)
    wall, trim, glow = ink("c8788f"), CREAM, ink("ffa22e")
    part(0, 0.12, 0, (5.4, 0.24, 3.6), OAK, CLOTH)
    part(0, 2.5, 0, (4.8, 4.6, 3.0), wall, PAINT)
    part(0, 2.55, 0, (5.0, 0.18, 3.2), trim, PAINT)
    # The gable is slices, each a little narrower.
    for k in range(8):
        part(0, 4.9 + k * 0.24, 0, (4.8 * (1 - (k + 0.5) / 8.6), 0.25, 2.96), wall, PAINT, None, 0.01)
    for s in (-1, 1):
        part(s * 1.36, 5.88, 0, (3.7, 0.26, 3.7), ink("3f6fb0"), PAINT, turn(0, 0, -s * 0.70))
    part(1.35, 6.6, -0.3, (0.6, 1.6, 0.6), ink("a8323e"), CLOTH)
    front = 1.52
    for x, y in ((-1.45, 3.7), (0, 3.7), (1.45, 3.7), (-1.45, 1.4), (1.45, 1.4)):
        part(x, y, front, (1.02, 1.3, 0.08), trim, PAINT)
        for a in (-1, 1):
            for b in (-1, 1):
                part(x + a * 0.215, y + b * 0.28, front + 0.05, (0.36, 0.48, 0.05), glow, LIT, None, 0.01)
    part(0, 1.05, front, (1.1, 1.75, 0.1), ink("3f6fb0"), PAINT)
    ball(kit, put(0.33, 1.05, front + 0.1), 0.09 * big, GOLD, BRASS, 10)
    lathed(kit, [(0.42 * big, 0), (0.42 * big, 0.06 * big), (0, 0.06 * big)], put(0, 5.4, front - 0.04), glow, LIT, 24, spin @ turn(0, math.pi / 2))


def rings(kit, at, big):
    """The stacking toy every nursery has."""
    at = np.asarray(at, float)
    lathed(kit, [(0, 0), (2.1 * big, 0), (2.1 * big, 0.35 * big), (0, 0.4 * big)], at, HONEY, CLOTH, 40)
    y = 0.75 * big
    for k, paint in enumerate((ink("7a55c8"), ink("2b8fd8"), TEAL, ink("8fc63f"), GOLD, ink("ff7a3c"), RED)):
        r = (1.55 - k * 0.15) * big
        hoop(kit, at + v3(0.08 * big * (-1) ** k, y, 0), r, 0.42 * big, paint, PAINT, turn(0.1 * k, math.pi / 2 + 0.03 * (-1) ** k), 40, 12)
        y += 0.68 * big
    ball(kit, at + v3(0, y + 0.1 * big, 0), 0.55 * big, RED, PAINT, 24)


def fairy_lights(kit, posts, sag, gap=1.5):
    bulbs = [ink("ffa22e"), ink("ff4f62"), ink("35d0b0"), ink("ffcf4a")]
    n = 0
    for a, b in zip(posts, posts[1:]):
        a, b = np.asarray(a, float), np.asarray(b, float)
        path = [a + (b - a) * t - v3(0, sag * 4 * t * (1 - t), 0) for t in np.linspace(0, 1, 25)]
        tube(kit, path, 0.05, 5, NAVY, (CLOTH, 1), caps=False)
        count = max(2, int(np.linalg.norm(b - a) / gap))
        for i in range(count):
            t = (i + 0.5) / count
            ball(kit, a + (b - a) * t - v3(0, sag * 4 * t * (1 - t) + 0.3, 0), (0.2, 0.28, 0.2), bulbs[n % 4], LIT, 10)
            n += 1


def attic():
    """What lies on the dark floor far below: big, soft, and out of the way."""
    kit = Kit()
    low = -8.0
    paints = [ink("a8323e"), ink("2a7a78"), ink("d98a2b"), ink("4b4a9c"), ink("3d7a3f")]
    for k, (x, z, w, d, yaw, n) in enumerate([(-15, -14, 7, 5, 0.4, 3), (15.5, -13, 6, 5, -0.3, 2), (-17, 4, 6, 4.5, 1.2, 2), (18, 3, 5, 6, 0.3, 3)]):
        y = low
        for i in range(n):
            book(kit, (x + 0.2 * i, y, z), (w, 1.1, d), yaw + 0.17 * i * (-1) ** i, paints[(k + i) % 5], k + i)
            y += 1.1
    cube(kit, (-10.5, low, -20), 3.4, 0.5, "QRSTQ", [RED, TEAL, GOLD], 1)
    cube(kit, (11.5, low, -21), 3.4, -0.3, "MNOPN", [TEAL, GOLD, RED], 2)
    cube(kit, (14.2, low, -19.5), 2.6, 0.9, "XYKLX", [GOLD, RED, TEAL], 5)
    spool(kit, (-20.5, low, -7), 2.2, 4.2, ink("e85a78"))
    ball(kit, (19.5, low + 2.4, -6), 2.4, ink("e8574f"), PAINT, 40)
    hoop(kit, (19.5, low + 2.4, -6), 2.42, 0.16, WHITE, PAINT, turn(0.4, 1.2), 48)
    dollhouse(kit, (-25.5, low, -36), 0.45, 1.5)
    rings(kit, (25, low, -36), 1.65)
    fairy_lights(kit, [(-50, 0, -40), (-23, 2.0, -36), (0, 2.5, -38), (24, 2.0, -36), (50, 0, -40)], 2.6)
    # Train tracks round the table leg.
    for r in (13.3, 14.3):
        path = [(math.cos(a) * r, low + 0.22, math.sin(a) * r * 0.72 - 2) for a in np.linspace(0, TAU, 91)]
        tube(kit, path, 0.09, 6, ink("b8c4d6"), (BRASS, 1), caps=False)
    for k in range(64):
        a = TAU * k / 64
        box(kit, (math.cos(a) * 13.8, low + 0.1, math.sin(a) * 13.8 * 0.72 - 2), (1.6, 0.14, 0.34), WALNUT, CLOTH, turn(-a), 0.03, 2.0)
    return kit


def train():
    engine, car = Kit(), Kit()
    box(engine, (0, 0.55, 0), (1.3, 0.3, 2.9), NAVY, PAINT, None, 0.08)
    lathed(engine, [(0.0, -0.0), (0.52, 0.0), (0.56, 0.06), (0.56, 1.6), (0.0, 1.6)], (0, 1.25, -0.35), RED, PAINT, 30, turn(0, math.pi / 2))
    box(engine, (0, 1.4, -0.85), (1.25, 1.5, 1.0), TEAL, PAINT, None, 0.08)
    box(engine, (0, 2.2, -0.85), (1.5, 0.16, 1.3), GOLD, PAINT, None, 0.06)
    lathed(engine, [(0.14, 0), (0.14, 0.5), (0.26, 0.75), (0.2, 0.75), (0, 0.6)], (0, 1.7, 0.85), GOLD, BRASS, 20)
    ball(engine, (0, 1.25, 1.32), 0.2, ink("fff0a8"), GLASS, 14)
    box(car, (0, 0.55, 0), (1.3, 0.3, 2.3), NAVY, PAINT, None, 0.08)
    box(car, (0, 1.05, 0), (1.35, 0.8, 2.2), GOLD, PAINT, None, 0.08)
    for k, z in enumerate((-0.6, 0.1, 0.7)):
        ball(car, (0.2 * (-1) ** k, 1.6, z), 0.42, [RED, TEAL, ROSE][k], PAINT, 18)
    for kit, ends in ((engine, (-0.9, 0.0, 0.9)), (car, (-0.7, 0.7))):
        for z in ends:
            for s in (1, -1):
                lathed(kit, [(0, -0.09), (0.34, -0.09), (0.38, 0), (0.34, 0.09), (0, 0.09)], (0.68 * s, 0.36, z), GOLD, BRASS, 22, turn(0, 0, math.pi / 2))
    return {"engine": engine, "car": car}


def small():
    out = {}
    kit = Kit()
    cube(kit, (0, -0.33, 0), 0.66, 0.0, "TOYZO", [RED, TEAL, GOLD], 9)
    out["alpha"] = kit
    kit = Kit()
    ball(kit, (0, 0, 0), 0.42, WHITE, PAINT, 40)
    v = kit.v[-1]
    swirl = np.sin(np.arctan2(v[:, 2], v[:, 0]) * 2 + v[:, 1] * 9)
    kit.c[-1] = np.where((swirl > 0.35)[:, None], ink("ffcf36"), np.where((swirl < -0.45)[:, None], ink("38d0e8"), ink("2b63d8")))
    out["marble"] = kit
    kit = Kit()
    spool(kit, (0, 0, 0), 0.36, 0.7, ink("ff7a3c"))
    out["reel"] = kit
    return out


def shade(kits, solids, reach=1.6, rays=14):
    tree = tree_of(solids)
    for kit in kits:
        v, f, c, uv = kit.arrays()
        ao = ambient(v, vertex_normals(v, f), tree, 6 if FAST else rays, reach)
        kit.v, kit.f, kit.c = [v], [f], [c]
        kit.uv = [np.stack([uv[:, 0], np.clip(ao * 1.15, 0.1, 1.0)], -1)]


def write(name, kits, sharp=40):
    objects = [to_object(key, kit, sharp) for key, kit in kits.items()]
    total = sum(sum(len(p.vertices) - 2 for p in o.data.polygons) for o in objects)
    export(OUT + "/meshes/" + name, objects)
    say(name, total, "triangles")


def main():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    if ONLY != "table":
        parts = boss_parts()
        say("boss modelled")
        for name in ("body", "body_bits"):
            pass
        shade([parts["body"], parts["body_bits"]], [parts["body"], parts["body_bits"]], 0.9)
        shade([parts["head"], parts["head_bits"]], [parts["head"], parts["head_bits"], parts["whisker_L"], parts["whisker_R"]], 0.6)
        for name, kit in parts.items():
            if not name.startswith(("body", "head")):
                shade([kit], [kit], 0.7, 10)
        write("grumblegear.glb", parts)
    if ONLY != "boss":
        bpy.ops.wm.read_factory_settings(use_empty=True)
        floor, stuff, box_ = table(), cover(), chest()
        shade([floor, stuff, box_["chest"]], [floor, stuff, box_["chest"], box_["lid"]] if False else [floor, stuff, box_["chest"]], 1.6, 12)
        shade([box_["lid"]], [box_["lid"]], 1.0, 8)
        far = attic()
        shade([far], [far], 3.0, 8)
        say("shaded")
        rest = {**train(), **small()}
        for kit in rest.values():
            shade([kit], [kit], 0.5, 10)
        write("toybox.glb", {"table": floor, "paint": table_paint(), "cover": stuff, **box_, "attic": far, **rest})
    say("done")


main()
