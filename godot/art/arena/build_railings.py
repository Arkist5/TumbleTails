"""Railings for every arena: one post and one span in each place's own style.
blender -b --factory-startup -P art/arena/build_railings.py
Colours are final (sRGB, shade baked in), so one plain material does for all of them."""
import math
import os
import sys

import bpy
import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
from kit import TAU, Kit, ambient, block, export, lathe, rng, to_object, tree_of, tube, turn, vertex_normals  # noqa: E402

OUT = os.path.join(HERE, "..", "..", "arena", "meshes", "railings.glb")
LONG = 1.3


def ink(code):
    return np.array([int(code[i:i + 2], 16) / 255 for i in (0, 2, 4)])


def brick(kit, at, size, colour, spin=None, bevel=0.03, seed=1, chips=0, rough=0.004, step=0.3):
    block(kit, at, size, spin, bevel, seed, step=step, chips=chips, rough=rough)
    r = rng(seed)
    kit.c[-1] = np.tile(colour * r.uniform(0.93, 1.07), (len(kit.v[-1]), 1))


def pole(kit, path, thick, colour, sides=9):
    tube(kit, path, thick, sides, tuple(colour))


def turned(kit, profile, at, colour, sides=16):
    lathe(kit, profile, sides, tuple(colour))
    kit.v[-1] = kit.v[-1] + np.asarray(at, float)


def straight(y, z=0.0, over=0.0):
    return [(x, y, z) for x in (-LONG / 2 - over, 0, LONG / 2 + over)]


def ruins():
    warm, light, dark = ink("a98263"), ink("c6a07c"), ink("86654f")
    post, span = Kit(), Kit()
    brick(post, (0, 0.05, 0), (0.44, 0.16, 0.44), dark, bevel=0.04, seed=1, chips=2, rough=0.012)
    brick(post, (0, 0.42, 0), (0.33, 0.68, 0.33), warm, bevel=0.04, seed=2, chips=2, rough=0.012)
    brick(post, (0, 0.81, 0), (0.43, 0.13, 0.43), light, bevel=0.04, seed=3, chips=3, rough=0.012)
    brick(span, (0, 0.05, 0), (LONG - 0.36, 0.11, 0.3), dark, bevel=0.03, seed=4, chips=2, rough=0.012)
    brick(span, (0, 0.68, 0), (LONG - 0.36, 0.15, 0.32), light, bevel=0.045, seed=5, chips=3, rough=0.014)
    for k, x in enumerate((-0.3, 0.0, 0.3)):
        turned(span, [(0.085, 0.08), (0.09, 0.14), (0.055, 0.19), (0.1, 0.32), (0.095, 0.4), (0.05, 0.53), (0.085, 0.58), (0.085, 0.63)], (x, 0, 0), warm * (1.05 - 0.05 * k), 12)
    return post, span, 0


def wind():
    white, red, wood, yellow = ink("f3ecdc"), ink("dc4b3c"), ink("a8703f"), ink("f2b63a")
    post, span = Kit(), Kit()
    pole(post, [(0, -0.25, 0), (0, 0.4, 0), (0, 0.84, 0)], [0.1, 0.09, 0.085], wood)
    turned(post, [(0.0, 0.8), (0.115, 0.82), (0.13, 0.9), (0.09, 0.98), (0, 1.02)], (0, 0, 0), yellow)
    for k, (y, colour) in enumerate(((0.24, white), (0.47, red), (0.7, white))):
        brick(span, (0, y, 0.02 * (k % 2)), (LONG - 0.1, 0.155, 0.065), colour, turn(0, 0, 0.012 * (k - 1)), 0.02, 10 + k, 1)
    for x in (-0.36, 0.36):
        for y in (0.24, 0.47, 0.7):
            turned(span, [(0.0, -0.012), (0.022, -0.012), (0.02, 0.012), (0.0, 0.016)], (0, 0, 0), wood * 0.7, 8)
            span.v[-1] = span.v[-1] @ np.array([[1, 0, 0], [0, 0, 1], [0, -1, 0]]) + [x, y, 0.05]
    return post, span, 0


def fire():
    iron, copper, hot = ink("4d4a5c"), ink("c7743a"), ink("e0a03c")
    post, span = Kit(), Kit()
    brick(post, (0, 0.04, 0), (0.36, 0.1, 0.36), iron * 0.85, bevel=0.03, seed=1)
    pole(post, [(0, 0, 0), (0, 0.4, 0), (0, 0.8, 0)], 0.075, iron, 10)
    for y in (0.36, 0.72):
        turned(post, [(0.075, y - 0.08), (0.115, y - 0.07), (0.115, y + 0.07), (0.075, y + 0.08)], (0, 0, 0), copper, 12)
    turned(post, [(0, 0.78), (0.09, 0.79), (0.12, 0.86), (0.09, 0.93), (0, 0.96)], (0, 0, 0), hot, 12)
    for y, thick in ((0.36, 0.045), (0.72, 0.06)):
        pole(span, straight(y), thick, copper)
        for x in (-0.42, 0.42):
            pole(span, [(x - 0.035, y, 0), (x, y, 0), (x + 0.035, y, 0)], thick * 1.35, hot, 10)
    for x in (-0.21, 0.0, 0.21):
        pole(span, [(x, 0.08, 0), (x, 0.4, 0), (x, 0.72, 0)], 0.026, iron, 7)
    pole(span, straight(0.1), 0.032, iron, 8)
    return post, span, 1


def water():
    stone, jade, cane, rope = ink("e3d2a8"), ink("2fa79a"), ink("d8b45c"), ink("f4ead2")
    post, span = Kit(), Kit()
    brick(post, (0, 0.05, 0), (0.42, 0.14, 0.42), stone * 0.88, bevel=0.04, seed=1, chips=1, rough=0.01)
    brick(post, (0, 0.4, 0), (0.3, 0.62, 0.3), stone, bevel=0.05, seed=2, chips=1, rough=0.01)
    turned(post, [(0.0, 0.7), (0.15, 0.71), (0.19, 0.8), (0.15, 0.89), (0.05, 0.96), (0.0, 1.0)], (0, 0, 0), jade)
    for y in (0.3, 0.62):
        pole(span, straight(y), 0.062, cane, 10)
        for x in (-0.33, 0.03, 0.36):
            pole(span, [(x - 0.012, y, 0), (x, y, 0), (x + 0.012, y, 0)], 0.072, cane * 0.78, 10)
    for x in (-0.22, 0.2):
        pole(span, [(x, 0.1, 0.07), (x, 0.4, 0.075), (x, 0.74, 0.07)], 0.045, cane * 0.93, 9)
        for y in (0.3, 0.62):
            brick(span, (x, y, 0.045), (0.13, 0.13, 0.2), rope, turn(0, 0, 0.78), 0.05, 6)
    return post, span, 0


def gravity():
    gold, navy, cream = ink("e8b64c"), ink("2c49a8"), ink("f4e6c4")
    post, span = Kit(), Kit()
    turned(post, [(0, 0), (0.2, 0.0), (0.2, 0.05), (0.13, 0.09), (0.07, 0.14), (0.055, 0.4), (0.055, 0.66), (0.1, 0.72), (0.1, 0.77), (0.05, 0.8), (0.0, 0.8)], (0, 0, 0), gold, 20)
    turned(post, [(0, 0.79), (0.08, 0.81), (0.125, 0.9), (0.08, 0.99), (0, 1.01)], (0, 0, 0), cream, 16)
    line = [(x, 0.71 - 0.15 * (1 - (2 * x / LONG) ** 2), 0) for x in np.linspace(-LONG / 2, LONG / 2, 13)]
    pole(span, line, 0.068, navy, 10)
    for x in (-LONG / 2 + 0.09, LONG / 2 - 0.09):
        y = 0.71 - 0.15 * (1 - (2 * x / LONG) ** 2)
        pole(span, [(x - 0.05, y, 0), (x, y, 0), (x + 0.05, y, 0)], 0.085, gold, 10)
    pole(span, straight(0.2), 0.035, gold, 8)
    pole(span, straight(0.38), 0.028, gold, 8)
    return post, span, 1


def claw():
    pink, chrome, bulb = ink("ff4f9a"), ink("d5dcf0"), ink("fff0b0")
    post, span = Kit(), Kit()
    turned(post, [(0, 0), (0.17, 0.0), (0.17, 0.05), (0.09, 0.09), (0.075, 0.14), (0.075, 0.68), (0.11, 0.72), (0.11, 0.78), (0, 0.78)], (0, 0, 0), chrome, 16)
    turned(post, [(0, 0.76), (0.09, 0.79), (0.13, 0.88), (0.09, 0.97), (0, 1.0)], (0, 0, 0), bulb, 16)
    pole(span, straight(0.70), 0.075, pink, 12)
    pole(span, straight(0.42), 0.04, chrome, 8)
    pole(span, straight(0.20), 0.04, chrome, 8)
    return post, span, 1


def earth():
    bark, pale, rope = ink("8a5c38"), ink("d9ac72"), ink("e9d7ac")
    post, span = Kit(), Kit()
    pole(post, [(0, -0.3, 0), (0.01, 0.4, 0), (0, 0.86, 0)], [0.13, 0.115, 0.11], bark, 9)
    turned(post, [(0.0, 0.875), (0.105, 0.865), (0.11, 0.85)], (0, 0, 0), pale, 9)
    for y, tilt in ((0.3, 0.02), (0.62, -0.025)):
        pole(span, [(-LONG / 2, y - tilt, 0), (0, y + 0.015, 0), (LONG / 2, y + tilt, 0)], [0.075, 0.08, 0.07], bark * 1.12, 9)
        for s in (-1, 1):
            pole(span, [(s * 0.52 - 0.05, y, 0), (s * 0.52, y, 0), (s * 0.52 + 0.05, y, 0)], 0.095, rope, 9)
    return post, span, 0


def main():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    objects = []
    for make in (ruins, wind, fire, water, gravity, earth, claw):
        post, span, _ = make()
        tree = tree_of([post, span])
        for name, kit in (("post", post), ("span", span)):
            v, f, c, uv = kit.arrays()
            open_sky = ambient(v, vertex_normals(v, f), tree, 14, 0.5)
            low = np.clip(v[:, 1] / 0.25, 0, 1)
            c = c * ((0.45 + 0.55 * open_sky) * (0.78 + 0.22 * low))[:, None]
            kit.v, kit.f, kit.c, kit.uv = [v], [f], [c], [uv]
            objects.append(to_object("%s_%s" % (make.__name__, name), kit, 40))
    print("triangles", sum(len(o.data.polygons) for o in objects))
    export(OUT, objects)


main()
