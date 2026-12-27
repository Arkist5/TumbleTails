"""Models what knocked-out players ride and throw: a cloud, a fish, a banana peel and a bomb.
Run: blender -b --factory-startup -P godot/art/clouds/build_clouds.py -- godot/clouds [fast]
Writes meshes/clouds.glb for toys/toy.gdshader: vertex colour is the paint with shade baked in, uv is (roughness, fluff)."""
import math
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, "../toys"))
from build_toys import *  # noqa: F403
from build_toys import ALONG_Z, BLACK, CLOTH, CORAL, CREAM, FAST, FELT, NAVY, ORANGE, OUT, PAINT, PINK, RED, RUBBER, STEEL, TEAL, WHITE, YELLOW, ball, star, clay, ink, lathe_c, sdf
from kit import *  # noqa: F403
import bpy
import numpy as np


def mixed(a, b, t):
    return a + (b - a) * np.asarray(t)[:, None]


# A puff to stand in up to the hips: a wide skirt of balls and a softer ring on top.
def cloud():
    """A heap of balls. They stay balls: clouds/cloud.gdshader runs the light over them as one."""
    kit = Kit()
    dice = np.random.default_rng(7)
    lumps = [(0, -0.02, 0, 0.5), (0.52, -0.04, 0.02, 0.37), (-0.54, -0.05, 0.0, 0.36), (0.88, -0.12, 0.0, 0.24), (-0.9, -0.13, 0.04, 0.25),
             (0.28, 0.0, 0.36, 0.33), (-0.26, 0.02, 0.38, 0.35), (0.62, -0.06, 0.28, 0.27), (-0.64, -0.06, 0.26, 0.28),
             (0.3, 0.04, -0.34, 0.33), (-0.32, 0.03, -0.32, 0.32), (0.0, 0.08, -0.4, 0.3), (0.02, 0.1, 0.42, 0.28),
             (0.56, 0.17, 0.05, 0.25), (-0.57, 0.16, 0.06, 0.26), (1.06, -0.18, 0.08, 0.13), (-1.1, -0.18, 0.02, 0.14)]
    for x, y, z, r in lumps:
        r *= dice.uniform(0.97, 1.05)
        ball(kit, (x, y, z), (r, r * 0.86, r), WHITE, FELT, 26, 16)
    return {"cloud": kit}


def fish():
    kit = Kit()
    s = sdf.Sculpt()
    s.add(sdf.ball((0, 0, 0.06), (0.145, 0.205, 0.33)), "body")
    s.add(sdf.ball((0, 0.0, 0.3), (0.115, 0.13, 0.15)), "body", 0.08)
    s.add(sdf.tube([(0, 0, -0.2), (0, 0.0, -0.36), (0, 0.0, -0.44)], [0.11, 0.06, 0.05], (0.75, 1, 1)), "body", 0.08)
    s.add(sdf.tube([(0, 0.02, -0.43), (0, 0.13, -0.55), (0, 0.22, -0.63)], [0.055, 0.075, 0.035], (0.34, 1, 1)), "fin", 0.03)
    s.add(sdf.tube([(0, -0.02, -0.43), (0, -0.13, -0.55), (0, -0.22, -0.63)], [0.055, 0.075, 0.035], (0.34, 1, 1)), "fin", 0.03)
    s.add(sdf.tube([(0, 0.17, 0.14), (0, 0.28, 0.02), (0, 0.27, -0.14)], [0.05, 0.075, 0.03], (0.34, 1, 1)), "fin", 0.03)
    s.both(lambda side: sdf.tube([(side * 0.13, -0.05, 0.13), (side * 0.215, -0.11, 0.03), (side * 0.235, -0.14, -0.06)], [0.045, 0.06, 0.03], (0.5, 1, 1)), "fin", 0.03)

    def skin(v):
        back, belly, fin, stripe = ink("2f7fe0"), ink("fff1d6"), ink("ff8a24"), ink("1c55b4")
        c = mixed(belly, back, smooth(-0.075, -0.035, v[:, 1] + 0.012 * np.sin(v[:, 2] * 40)))
        bands = smooth(0.35, 0.6, np.sin(v[:, 2] * 27 + 0.6)) * smooth(-0.02, 0.03, v[:, 1]) * (v[:, 2] < 0.2)
        c = mixed(c, stripe, bands) if False else c + (stripe - c) * bands[:, None]
        fins = np.maximum.reduce([smooth(-0.43, -0.46, v[:, 2]), smooth(0.205, 0.222, v[:, 1]), smooth(0.155, 0.172, np.abs(v[:, 0]))])
        ribs = 0.86 + 0.14 * np.sin(np.arctan2(v[:, 1], -v[:, 2] - 0.3) * 38)
        return c + (fin * ribs[:, None] - c) * fins[:, None]
    clay(kit, s, 0.0125, skin, (0.2, 0.0))
    for side in (1, -1):
        # Looking two ways at once, and not amused.
        ball(kit, (side * 0.098, 0.085, 0.31), (0.055, 0.075, 0.075), WHITE, RUBBER, 20, 12)
        ball(kit, (side * 0.142, 0.085 + side * 0.014, 0.332), (0.02, 0.034, 0.034), BLACK, RUBBER, 14, 8)
        ball(kit, (side * 0.157, 0.1 + side * 0.014, 0.345), 0.009, WHITE, RUBBER, 8, 6)
        ball(kit, (side * 0.125, -0.03, 0.29), (0.022, 0.03, 0.036), PINK, RUBBER, 12, 8)
    lips = [(0.062 * math.cos(a), -0.035 + 0.034 * math.sin(a), 0.44 - 0.025 * abs(math.cos(a))) for a in np.linspace(0, TAU, 20)]
    tube(kit, lips, 0.021, 10, CORAL, RUBBER, caps=False)
    ball(kit, (0, -0.035, 0.428), (0.05, 0.026, 0.02), ink("5a1020"), RUBBER, 14, 8)
    return {"fish": kit}


def peel():
    kit = Kit()
    skin, inside, ripe = ink("ffd21f"), ink("fff0b8"), ink("6b4a1e")
    # Four floppy strips and the stem they hang from, sitting like a little tent.
    for k, (yaw, long, curl) in enumerate(((0.35, 0.56, 0.0), (1.85, 0.5, 0.05), (3.3, 0.6, -0.02), (4.95, 0.52, 0.03))):
        v, c = [], []
        rows, across = 16, 7
        out = np.array([math.cos(yaw), 0, math.sin(yaw)])
        side = np.array([-math.sin(yaw), 0, math.cos(yaw)])
        for layer in (0, 1):
            for i in range(rows + 1):
                t = i / rows
                far = 0.03 + long * t
                high = 0.24 * (1 - t) ** 2.2 + 0.035 + 0.1 * math.sin(t * math.pi) * (1 - t) + (0.09 + curl) * smooth(0.72, 1.0, t)
                wide = 0.052 + 0.085 * math.sin(min(1.0, t * 1.15) * math.pi * 0.62) * (1 - 0.72 * float(smooth(0.6, 1.0, t)))
                sway = 0.05 * math.sin(t * 3.0 + k)
                for j in range(across + 1):
                    u = j / across * 2 - 1
                    p = out * far + side * (u * wide + sway) + np.array([0, high - 0.035 * u * u + (0.0 if layer else 0.02), 0])
                    v.append(p)
                    if layer == 0:
                        spot = float(smooth(0.62, 0.72, noise(np.array([p]) + k, 13.0)[0]))
                        c.append(skin * (1 - 0.25 * abs(u) ** 3) * (1 - spot) + ripe * spot if t < 0.95 else ripe)
                    else:
                        c.append(inside)
        n = (rows + 1) * (across + 1)
        f = []
        at = lambda layer, i, j: layer * n + i * (across + 1) + j
        for i in range(rows):
            for j in range(across):
                a, b, d, e = at(0, i, j), at(0, i, j + 1), at(0, i + 1, j + 1), at(0, i + 1, j)
                f += [(a, b, d), (a, d, e)]
                a, b, d, e = at(1, i, j), at(1, i, j + 1), at(1, i + 1, j + 1), at(1, i + 1, j)
                f += [(a, d, b), (a, e, d)]
        edge = [(i, 0) for i in range(rows + 1)] + [(rows, j) for j in range(1, across + 1)] + [(i, across) for i in range(rows - 1, -1, -1)]
        for (i, j), (m, o) in zip(edge, edge[1:]):
            f += [(at(0, i, j), at(0, m, o), at(1, m, o)), (at(0, i, j), at(1, m, o), at(1, i, j))]
        v = np.array(v)
        f = np.array(f)
        nrm = np.cross(v[f[:, 1]] - v[f[:, 0]], v[f[:, 2]] - v[f[:, 0]])
        if nrm[: rows * across * 2: 4, 1].sum() < 0:
            f = f[:, ::-1]
        kit.add(v, f, (1, 1, 1), (0.45, 0.1))
        kit.c[-1][:] = np.array(c)
    lathe_c(kit, [(0.072, 0.2, skin), (0.07, 0.27, skin), (0.05, 0.33, skin), (0.036, 0.39, skin), (0.034, 0.46, ink("cfae1a")), (0.042, 0.485, ripe), (0.03, 0.495, ripe), (0.0005, 0.495, ripe)], 12, (0.45, 0.1))
    return {"peel": kit}


def bomb():
    body, fuse = Kit(), Kit()
    shell = ink("7a35b8")
    ball(body, (0, 0, 0), 0.3, shell, (0.22, 0.0), 40, 24)
    lathe_c(body, [(0.13, 0.255, YELLOW), (0.135, 0.275, YELLOW), (0.135, 0.33, YELLOW), (0.12, 0.35, YELLOW), (0.05, 0.352, ink("8a5a10")), (0.0005, 0.35, BLACK)], 24, (0.25, 0.0))
    # Two bright stripes and a face that knows something you do not.
    on = lambda x, y, out=1.0: (x, y, math.sqrt(max(0.0, 0.3 ** 2 - x * x - y * y)) * out)
    for sx in (1, -1):
        ball(body, on(sx * 0.1, 0.07, 0.97), (0.062, 0.075, 0.035), WHITE, RUBBER, 18, 10)
        ball(body, (sx * 0.085, 0.06, 0.318), (0.026, 0.034, 0.014), BLACK, RUBBER, 14, 8)
        brow = [(sx * 0.175, 0.17), (sx * 0.1, 0.155), (sx * 0.035, 0.115)]
        tube(body, [on(x, y, 1.05) for x, y in brow], [0.016, 0.022, 0.017], 8, ink("ffc928"), RUBBER)
    # A lucky star on its back and a stripe to sit on.
    star(body, (0, 0.02, -0.297), 0.15, ink("ffc928"), turn(math.pi), 0.02, RUBBER)
    lathe_c(body, [(0.17, -0.262, ink("ff8a24")), (0.2, -0.242, ink("ff8a24")), (0.222, -0.218, ink("ff8a24")), (0.215, -0.2, ink("ff8a24"))], 40, (0.25, 0.0))
    ball(body, on(0, -0.085, 0.985), (0.125, 0.052, 0.022), WHITE, RUBBER, 24, 10)
    tube(body, [on(0.13 * math.cos(a), -0.085 + 0.056 * math.sin(a), 1.03) for a in np.linspace(0, TAU, 26)], 0.012, 8, BLACK, RUBBER, caps=False)
    for x in (-0.066, -0.022, 0.022, 0.066):
        tube(body, [on(x, -0.045, 1.05), on(x, -0.085, 1.075), on(x, -0.125, 1.05)], 0.0055, 6, BLACK, RUBBER)
    tube(body, [on(-0.12, -0.085, 1.07), on(0, -0.085, 1.09), on(0.12, -0.085, 1.07)], 0.0055, 6, BLACK, RUBBER)
    tube(fuse, [(0, 0.34, 0), (0.0, 0.43, 0.0), (0.04, 0.5, 0.0), (0.1, 0.54, 0.0)], 0.02, 8, CREAM, CLOTH)
    return {"bomb": body, "bomb_fuse": fuse}


def build():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    objects = []
    for group in (cloud(), fish(), peel(), bomb()):
        for name, kit in group.items():
            v, f, _, _ = kit.arrays()
            open_ = ambient(v, vertex_normals(v, f), tree_of([kit]), 12 if FAST else 28, 0.5)
            at = 0
            for part in kit.c:
                n = len(part)
                part *= (0.5 + 0.5 * smooth(0.0, 0.85, open_[at:at + n]))[:, None]
                at += n
            obj = to_object(name, kit, 180.0 if name in ("cloud", "fish") else 42.0, name not in ("cloud", "fish"))
            objects.append(obj)
            print("  %-12s %6d triangles" % (name, len(obj.data.polygons)), flush=True)
    export(OUT + "/meshes/clouds.glb", objects)


build()
