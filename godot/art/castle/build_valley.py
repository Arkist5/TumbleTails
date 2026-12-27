"""The working confectionery below Crumblecake Castles.
blender -b --factory-startup --threads 2 -P godot/art/castle/build_valley.py

Everything goes into a single painted mesh. The axes are the court's, so the
chocolate river leaves the field at +Z and the strawberry wheel is to the east.
"""
import math
import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from sweets import (APRICOT, CHERRY, CHOC, CHOC_DEEP, CREAM, CRUMB, GOLD, ICING, LEMON,
                    LIT, MILK, MINT, PINK, ROSE, SHINY, SPONGE, TAU, TEAM, WAFER, WAFER_DARK,
                    Kit, ambient, ball, castle_map, noise, pillow, rgb, rng, rope, save,
                    tree_of, turn, turned, vertex_normals)

BLUE, RED = TEAM
WHITE, JASMINE, LILAC = rgb("fffaf0"), rgb("ffcc70"), rgb("bb94e9")
SUGAR = [MINT, PINK, LEMON, BLUE[1], LILAC, APRICOT[1]]
SEA = -4.65


def bead(kit, at, radius, colour, sides, rows, stuff=SHINY, **shape):
    """Collapse each tiny polar ring to a point. This saves two triangles
    per meridian across all the fruit, icing and candy floss."""
    mesh = Kit()
    ball(mesh, at, radius, colour, stuff, sides=sides, rows=rows, **shape)
    v, f, _, _ = mesh.arrays()
    v = np.vstack((v[:sides].mean(0), v[sides:-sides], v[-sides:].mean(0)))
    f = np.clip(f - sides + 1, 0, len(v) - 1)
    keep = np.all(f != np.roll(f, 1, axis=1), axis=1)
    kit.add(v, f[keep], colour, (1, stuff))


def pearl(kit, at, radius, colour, sides=7):
    bead(kit, at, radius, colour, sides, max(5, sides // 2 + 1))


def band(kit, at, radius, thick, colour, sides=20, stuff=ICING, basis=np.eye(3)):
    """A continuous closed ribbon with no cut ends, even seen from behind."""
    a, b = np.meshgrid(np.arange(sides) * TAU / sides, np.arange(5) * TAU / 5, indexing="ij")
    r = radius + thick * np.cos(b)
    v = np.stack((r * np.cos(a), thick * np.sin(b), r * np.sin(a)), axis=-1)
    first = np.arange(a.size).reshape(a.shape)
    up = np.roll(first, -1, axis=1)
    along = np.roll(first, -1, axis=0)
    corner = np.roll(along, -1, axis=1)
    f = np.stack((first, up, along, up, corner, along), axis=-1)
    kit.add(v.reshape(-1, 3) @ basis.T + at, f.reshape(-1, 3), colour, (1, stuff))


def icing(kit, at, width, depth, colour, phase, sides=36):
    """A piped rim with scallops and longer drips at irregular intervals."""
    def drips(v, a, row):
        ridges = a * 9 + phase + 0.48 * np.cos(4 * a - phase) + 0.24 * np.sin(5 * a)
        fall = 0.56 + 0.24 * np.sin(3 * a + phase) + 0.2 * np.cos(5 * a)
        fall *= (0.5 + 0.5 * np.cos(ridges)) ** 1.18
        v[:, 1] -= (row < 3) * (0.07 + 1.00 * fall) + (row == 3) * fall * 0.45
        v[:, ::2] *= (1.0 + 0.008 * np.sin(7 * a + phase) + 0.012 * fall)[:, None]
        return v * [width, depth, width]

    profile = [(0.985, -0.35), (1.031, -0.44), (1.055, -0.36), (1.052, -0.21),
               (1.038, -0.07), (0.98, 0), (0.72, 0.05), (0.001, 0.08)]
    turned(kit, at, profile, colour, sides + 16, ICING, shape=drips)
    # The bottom of each droplet is in its own soft, rosy shadow.
    kit.c[-1].reshape(len(profile), -1, 3)[:2] *= [0.72, 0.57, 0.75]


def layer(kit, x, z, width, bottom, top, sponge, glaze, phase=0, sides=36):
    """Rounded sponge with a ribbon of filling and thick icing."""
    w, h = width, top - bottom
    profile = [(0.96 * w, 0), (w, 0.14 * h), (w, 0.42 * h), (0.985 * w, 0.48 * h),
               (w, 0.57 * h), (w, 0.85 * h), (0.98 * w, h - 0.05)]
    turned(kit, (x, bottom, z), profile, sponge, sides // 2 + 4, CRUMB)
    band(kit, (x, bottom + h * 0.49, z), w * 0.992, min(0.26, h * 0.08), CREAM, sides // 2 + 4)
    icing(kit, (x, top, z), width, min(1.5, h * 0.36), glaze, phase, sides)


def macaron(kit, at, w, colour, filling):
    profile = [(0.34, 0.03), (0.92, 0.09), (0.99, 0.25), (1, 0.39), (0.90, 0.43),
               (0.90, 0.53), (1, 0.57), (0.99, 0.71), (0.92, 0.86), (0.73, 0.91), (0.002, 0.94)]
    turned(kit, at, [(r * w, y * w) for r, y in profile], colour, 16, CRUMB)
    band(kit, np.array(at) + [0, 0.48 * w, 0], 0.94 * w, 0.096 * w, filling, 16)


def lamp(kit, at, w, h):
    """A little oval window with light behind the biscuit crossbars. Faces -Z."""
    at = np.array(at)
    a = np.linspace(0, TAU, 15 if w > 0.4 else 11)
    outline = np.stack((w * np.cos(a), h * np.sin(a), a * 0), axis=1)
    rope(kit, at + outline, 0.16 * w, WHITE, 4, caps=False)
    glass = np.vstack((outline, [0, 0, -0.11 * w]))
    kit.add(at + glass, [(i, len(outline), i + 1) for i in range(len(a) - 1)], JASMINE, (1, LIT))
    for arm in [[w, 0, 0], [0, h, 0]]:
        paned = [at - arm - [0, 0, 0.12 * w], at + arm - [0, 0, 0.12 * w]]
        rope(kit, paned, w * 0.10, MILK, 4, caps=False)


def cottage(world, x, y, z, size, roof, tilt):
    """Two gingerbread gables under snow, a chimney and a cherry above the door."""
    kit = Kit()
    # Bevel the faces of the gingerbread biscuit at both ends.
    outline = np.array([[-1.46, 0], [1.46, 0], [1.46, 2.23], [0, 3.74], [-1.46, 2.23]])
    v, f = [], []
    for depth, scale in ((-1.19, 0.02), (-1.18, 0.93), (-1.08, 1), (1.08, 1), (1.18, 0.93), (1.19, 0.02)):
        k = len(v)
        for i, (xx, yy) in enumerate(outline):
            v.append((xx * scale, (yy - 1.5) * scale + 1.5, depth))
            if k:
                a, b = k + i, k + (i + 1) % 5
                f.extend([(a - 5, b - 5, a), (a, b - 5, b)])
    kit.add(v, f, WAFER_DARK, (1, CRUMB))
    for side in (-1, 1):
        angle = -side * 0.79
        pillow(kit, (side * 0.86, 2.98, 0), (2.64, 0.34, 2.94), roof, roll=angle, bevel=0.13, step=4)
        rope(kit, [[0, 3.92, -1.44], [0.88 * side, 3.10, -1.46], [side * 1.78, 2.20, -1.45]],
             0.12, WHITE, 6)
        lamp(kit, (side * 0.93, 1.42, -1.22), 0.32, 0.42)
    pillow(kit, (-0.86, 3.49, 0.36), (0.49, 1.25, 0.54), MILK, step=3, bevel=0.06)
    pillow(kit, (-0.86, 4.09, 0.36), (0.68, 0.27, 0.67), WHITE, step=3, bevel=0.11)
    bead(kit, (0, 0.25, -1.21), (0.52, 1.25, 0.12), CHOC, 10, 6, CRUMB)
    pearl(kit, (-0.26, 0.58, -1.34), 0.095, GOLD)
    pearl(kit, (0, 2.50, -1.23), 0.32, CHERRY if x > 0 else BLUE[3])
    world.merge(kit, turn(math.atan2(x, z) + tilt) * size, (x, y - 0.1, z))


def lolly(kit, x, y, z, h, paint, lean=0):
    """A sugar pinwheel on a stick."""
    part = Kit()
    w = h * 0.24
    rope(part, [(0, 0, 0), (0, h, 0)], 0.076 * w, CREAM, 6)
    bead(part, (0, h, 0), (w, w, 0.24 * w), paint, 12, 7)
    t = np.linspace(0.04, 0.92, 36)
    path = np.stack((t * np.cos(t * TAU * 2.45), t * np.sin(t * TAU * 2.45),
                     -0.24 * np.sqrt(1 - t * t)), axis=1)
    rope(part, path * w + [0, h, 0], w * 0.097, WHITE, 4)
    kit.merge(part, turn(math.atan2(x, z), roll=lean), (x, y, z))


def turntable(kit, part, pivot, kind, hanger=None):
    """Encode the offset from the axle in UVs. Baskets share the offset
    of their hanging point and stay upright as the wheel turns."""
    v, f, c, _ = part.arrays()
    delta = (v if hanger is None else np.broadcast_to(hanger, v.shape)) - pivot
    uv = delta[:, [0 if kind == 2 else 2, 1]] / 20 + [kind, 0.5]
    kit.add(v, f, c, uv)


def mill(kit):
    """A flour mill with four wafer sails and a blueberry roof."""
    x, z = -13, 49
    layer(kit, x, z, 6.6, SEA, -0.8, SPONGE, MINT, 3)
    turned(kit, (x, 0, z), [(3.55, -1.1), (3.5, 0), (2.36, 6.4), (2.68, 7.1)], WAFER, 24, CRUMB)
    for y, w, tint in ((-0.5, 3.5, CREAM), (2.9, 3.16, BLUE[2]), (3.16, 3.21, WHITE), (6.6, 2.6, MILK)):
        band(kit, (x, y, z), w, 0.23, tint, 24)
    turned(kit, (x, 6.7, z), [(2.76, 0), (2.98, 0.17), (2.95, 0.37), (2.30, 1.2),
                              (1.2, 2.62), (0.30, 3.3)], BLUE[0], 28)
    icing(kit, (x, 8.67, z), 1.93, 1.06, WHITE, 0)
    pearl(kit, (x, 10.03, z), 0.73, BLUE[3], 12)
    for i in range(5):
        bay = Kit()
        if i == 2:
            # An arched chocolate door with a light above the little brass knob.
            bead(bay, (0, -0.55, -3.49), (0.75, 2.34, 0.18), CHOC, 12, 8, CRUMB)
            lamp(bay, (0, 0.91, -3.65), 0.31, 0.35)
            pearl(bay, (0.36, 0.10, -3.65), 0.12, GOLD)
        else:
            lamp(bay, (0, 1.25, -3.35), 0.48, 0.85)
        kit.merge(bay, turn((i - 2) * 0.87), (x, 0, z))
    axle = np.array([x, 5.74, z - 4.0])
    rope(kit, [axle - [0, 0, 0.26], axle + [0, 0, 2.0]], 0.6, MILK, 12)
    rotor = Kit()
    for i in range(4):
        wing = Kit()
        rope(wing, [(0, 0, 0), (0, 6.2, 0)], 0.16, MILK, 7)
        pillow(wing, (0.64, 3.86, 0), (1.42, 4.51, 0.21), WAFER, bevel=0.085, step=6, stuff=CRUMB)
        for j in range(7):
            y = 1.73 + 0.70 * j
            rope(wing, [(0, y, -0.15), (1.37, y, -0.15)], 0.061, WAFER_DARK, 4)
        for dx in (0, 0.67, 1.32):
            rope(wing, [(dx, 1.63, -0.16), (dx, 6.15, -0.16)], 0.083, CREAM, 5)
        pillow(wing, (0.65, 5.99, -0.15), (1.6, 0.49, 0.32), BLUE[0], bevel=0.12, step=3)
        rotor.merge(wing, turn(roll=(i + 0.5) * math.pi / 2), axle)
    turntable(kit, rotor, axle, 2)
    pearl(kit, axle - [0, 0, 0.2], (0.91, 0.91, 0.46), GOLD, 14)
    pearl(kit, axle - [0, 0, 0.54], (0.60, 0.60, 0.38), ROSE, 14)


def wheel(kit):
    """Strawberry fair. The ten little cupcake baskets hang from the rim."""
    x, z, radius = 63, 20, 6.35
    centre = np.array([x, 6.46, z])
    layer(kit, x, z, 7.75, SEA, -1.8, PINK, CREAM, 1)
    # Fixed biscuit stilts, set outside the arc swept by the baskets.
    for side in (-1, 1):
        at = centre + [1.64 * side, 0, 0]
        for leg in (-1, 1):
            foot = at + [0, -8.4, 4.35 * leg]
            rope(kit, [at, foot], [0.3, 0.49], WAFER_DARK, 8, CRUMB)
            pearl(kit, foot + [0, 0.25, 0], 0.72, RED[0])
    rope(kit, [centre - [2.2, 0, 0], centre + [2.2, 0, 0]], 0.53, CHOC, 12)
    pearl(kit, centre - [2.1, 0, 0], (0.46, 1.27, 1.27), GOLD, 14)
    pearl(kit, centre - [2.46, 0, 0], (0.46, 0.96, 0.96), CHERRY, 14)
    rotor = Kit()
    for side in (-1, 1):
        rim = centre + [side * 0.85, 0, 0]
        band(rotor, rim, radius, 0.18, ROSE, 50, basis=turn(roll=math.pi / 2))
        band(rotor, rim, radius * 0.88, 0.11, GOLD, 50, basis=turn(roll=math.pi / 2))
    for i in range(10):
        a = TAU * i / 10
        pivot = centre + radius * np.array([0, math.sin(a), math.cos(a)])
        for sign in (-1, 1):
            rope(rotor, [centre + [0.68 * sign, 0, 0], pivot + [0.85 * sign, 0, 0]], 0.113, RED[1], 5)
        rope(rotor, [pivot - [1.0, 0, 0], pivot + [1.0, 0, 0]], 0.15, GOLD, 6)
        car = Kit()
        hue = (RED[0], MINT, ROSE, APRICOT[0], BLUE[0])[i % 5]
        turned(car, pivot, [(0.35, -1.66), (0.74, -1.53), (0.93, -0.78), (0.002, -0.78)], hue, 9)
        band(car, pivot - [0, 0.81, 0], 0.85, 0.15, CREAM, 9)
        for side in (-1, 1):
            rope(car, [pivot, pivot + [0, -0.8, side * 0.73]], 0.075, MILK, 5)
        turned(car, pivot, [(0.86, -0.13), (0.94, -0.04), (0.61, 0.27), (0.026, 0.40)], hue, 9)
        turntable(kit, car, centre, 6, pivot)
    turntable(kit, rotor, centre, 4)


def teapot(kit):
    """Blueberry tea. A china pot continually pours cream down to a smaller cup."""
    x, z = -63, 20
    macaron(kit, (x, SEA + 0.1, z), 5.38, LILAC, PINK)
    pot = Kit()
    turned(pot, (0, 0, 0), [(1.84, 0), (2.12, 0.34), (3.52, 0.96), (4.12, 2.27),
                            (4.15, 3.0), (3.82, 4.13), (3.2, 5.02), (2.48, 5.52)], BLUE[0], 32, SHINY)
    band(pot, (0, 0.33, 0), 2.17, 0.24, WHITE, 28)
    band(pot, (0, 5.5, 0), 2.5, 0.20, GOLD, 28, SHINY)
    turned(pot, (0, 5.5, 0), [(2.52, 0.02), (2.66, 0.23), (2.35, 0.51), (1.51, 0.9),
                               (0.10, 1.03)], BLUE[1], 24, SHINY)
    pearl(pot, (0, 6.80, 0), 0.78, BLUE[3], 12)
    a = np.linspace(-2.0, 2.0, 23)
    handle = np.stack((a * 0, 2.86 + 2.5 * np.sin(a), 4.0 + 2.2 * np.cos(a)), axis=1)
    rope(pot, handle, 0.44, BLUE[1], 9, SHINY)
    # Daisy medallion, with smaller sugar pearls dotted around the belly.
    for j in range(7):
        t = j * TAU / 7
        petal = [4.05, 2.77 + math.sin(t) * 0.92, math.cos(t) * 0.92]
        bead(pot, petal, (0.19, 0.41, 0.69), WHITE, 8, 5, ICING, basis=turn(pitch=-t))
    pearl(pot, (4.15, 2.77, 0), (0.29, 0.6, 0.6), GOLD, 10)
    for sign in (-1, 1):
        for j in (-1, 0, 1):
            pearl(pot, (3.47 - 0.52 * abs(j), 2.70 + 1.25 * j, sign * 2.18), 0.25, WHITE)
    spout = np.array([(0, 2.25, -3.2), (0, 2.4, -4.34), (0, 2.92, -5.01), (0, 4.32, -5.63),
                      (0, 5.05, -6.15), (0, 5.52, -7.0), (0, 5.56, -7.51)])
    rope(pot, spout, [1.45, 1.16, 0.95, 0.77, 0.70, 0.76, 0.85], BLUE[1], 14, SHINY)
    rope(pot, spout[-2:], 0.88, GOLD, 14, SHINY)
    tilt, base = turn(pitch=-0.31), np.array([x, 0.33, z])
    kit.merge(pot, tilt, base)
    source = tilt @ spout[-1] + base
    t = np.linspace(0, 1, 16)
    path = source + np.stack((0 * t, -(source[1] + 0.15) * t**2, -3.34 * t), axis=1)
    rope(kit, path, 0.60 - 0.28 * t, WHITE, 10, SHINY, caps=False)
    kit.uv[-1][:] = (12, 0)
    cup = path[-1]
    turned(kit, cup, [(2.1, -4.8), (2.55, -2.9), (3.06, -1.82), (3.31, -0.30),
                       (3.28, 0.36), (3.0, 0.24), (2.95, -0.15)], BLUE[0], 24, SHINY)
    band(kit, cup + [0, 0.25, 0], 3.16, 0.22, GOLD, 24, SHINY)
    pearl(kit, cup - [0, 0.40, 0], (3.14, 0.49, 3.14), MILK, 18)
    for i in range(5):
        pearl(kit, cup + [math.sin(i * 1.3) * 0.38, 0.04, math.cos(i * 1.3) * 0.48], 0.42, CREAM)
    rope(kit, handle * [1, 0.52, -0.68] + cup + [0, -3.14, -0.37], 0.27, BLUE[1], 7, SHINY)


def candle(kit, base, height, wax):
    """Four spiralling ribbons of wax, a wick and a flickering warm flame."""
    y, u = np.meshgrid(np.linspace(0, height, 10), np.linspace(0, 1, 4), indexing="ij")
    corner = np.arange(y.size).reshape(y.shape)[:-1, :-1].ravel()
    f = np.vstack([np.stack((corner, corner + 4, corner + 1), axis=1),
                   np.stack((corner + 4, corner + 5, corner + 1), axis=1)])
    for ribbon in range(4):
        a = (ribbon + u) * math.pi / 2 + 1.94 * y
        r = 0.4 + 0.016 * np.sin(math.pi * u)
        v = np.stack((r * np.cos(a), y, r * np.sin(a)), axis=-1)
        kit.add(base + v.reshape(-1, 3), f, wax if ribbon % 2 else WHITE, (1, ICING))
    top = base + [0, height, 0]
    turned(kit, top, [(0.39, -0.03), (0.39, 0.05), (0.25, 0.1), (0.01, 0.02)], WHITE, 12)
    rope(kit, [top, top + [0.04, 0.27, 0]], 0.065, CHOC_DEEP, 6)
    flame = [(0.06, 0), (0.30, 0.12), (0.41, 0.42), (0.36, 0.72), (0.19, 1.1), (0.01, 1.54)]
    turned(kit, top + [0, 0.2, 0], flame, JASMINE, 10, LIT)
    kit.uv[-1][:, 0] = 18
    kit.uv[-1][:, 1] = (kit.v[-1][:, 1] - top[1] - 0.2) / 1.54


def strip(kit, path, kind, colour):
    """A flowing sheet with UVs measured along a bend or over a lip."""
    v, f, uv = [], [], []
    travelled = 0
    grid = 18
    for j, (x, y, z, half) in enumerate(path):
        if j:
            travelled += math.dist((x, y, z), path[j - 1][:3])
        for i in range(grid + 1):
            s = i / grid
            across = 2 * s - 1
            if kind == 8:
                # Roll the bank under the peaks of the whipped cream.
                drop = 0.12 * across**4 + 1.90 * across**18
                # The court spills into this pool from 0.83 m above. Fold
                # the surface back on itself in a little crest at the foot.
                splash = math.exp(-((z - 17.22) / 0.29)**2)
                drop -= splash * (0.20 + 0.072 * math.sin(17 * across) + 0.06 * math.cos(28 * across))
                curl = 0.07 * splash * math.cos(across * 13.5)
            else:
                # The outer edges cling to the tiers. Gentle pleats form
                # in the thick sheet of ganache as it falls.
                drop = 0.12 * across**6
                curl = 0.63 * across**8 + 0.075 * math.sin(across * 10 + y * 0.52)
            v.append((x + across * half, y - drop, z + curl))
            uv.append((kind + s, 1 - travelled))
            if j and i:
                a, b = len(v) - 2, len(v) - 2 - (grid + 1)
                f.extend([(a, b, a + 1), (a + 1, b, b + 1)])
    kit.add(v, f, colour, uv)


def falls(kit):
    """Over three sponge terraces into a lake, meeting the court's own stream."""
    x, z = 6.8, 62.0
    layer(kit, x, z, 11.2, SEA, 1.48, SPONGE, PINK, 2, 54)
    layer(kit, x, z, 7.72, 1.32, 5.58, MILK, CREAM, 5, 54)
    layer(kit, x, z, 4.5, 5.38, 9.3, SPONGE, CHOC, 3, 54)
    for w, y, tint in ((9.1, 1.95, CHERRY), (5.81, 6.01, BLUE[3]), (3.4, 9.77, ROSE)):
        for a in np.linspace(-1.02, math.pi + 1.02, 10):
            at = np.array([x + w * math.cos(a), y, z + w * math.sin(a)])
            pearl(kit, at, 0.53, tint, 10)
            if math.sin(a) < 0.3:
                pearl(kit, at - [0, 0.34, 0], (0.73, 0.27, 0.73), WHITE)
    for i in range(3):
        height = 3.0 + (i == 1) * 1.65
        foot = np.array([x + (i - 1) * 1.86, 9.2, z + 0.48])
        candle(kit, foot, height, (ROSE, MINT, BLUE[0])[i])
    # (height, depth, half width). Each terrace has a rounded chocolate lip.
    stream = [(9.51, 61.4, 1.5), (9.51, 57.5, 2.0), (9.4, 57.14, 2.13), (9.03, 56.83, 2.01),
              (7.4, 56.59, 1.88), (5.81, 56.45, 2.2), (5.78, 54.02, 2.7), (5.65, 53.67, 2.91),
              (5.18, 53.34, 2.77), (3.0, 53.16, 2.42), (1.72, 53, 2.76), (1.7, 50.35, 3.39),
              (1.60, 49.95, 3.52), (1.32, 49.72, 3.6), (-0.9, 49.46, 3.28), (-2.88, 49.32, 3.05)]
    strip(kit, [(x, y, depth, width) for y, depth, width in stream], 10, MILK)
    r = rng(198)
    for y, depth, w in ((5.72, 56.24, 2.2), (1.59, 52.88, 2.8), (-2.64, 49.1, 3.2)):
        for dx in np.linspace(-w, w, 10):
            radius = r.uniform(0.25, 0.59)
            pearl(kit, (x + dx, y, depth + r.uniform(-0.35, 0.16)), (radius, radius * 0.74, radius),
                  MILK if r.random() < 0.7 else CHOC)
            kit.uv[-1][:] = (20, 1 if y < 0 else 0)


def river(kit):
    """A continuous, winding pool. Match position and slope across the bends."""
    knots = np.array([17.01, 21, 26, 31, 36, 42, 47, 51, 56])
    samples = np.array([[0, 0.23, -2.45, -4.78, -2.46, 2.54, 5.5, 6.72, 6.8],
                        [4.72, 5.0, 6.10, 6.48, 6.3, 7.18, 8.0, 7.12, 4.4]]).T
    tangent = np.gradient(samples, knots, axis=0)
    tangent[[0, -1]] = 0
    path = []
    for z in np.r_[17.01, 17.12, 17.25, 17.42, np.linspace(17.67, knots[-1], 60)]:
        k = np.clip(np.searchsorted(knots, z) - 1, 0, len(knots) - 2)
        span = knots[k + 1] - knots[k]
        t = (z - knots[k]) / span
        blend = t * t * (3 - 2 * t)
        bend = span * t * (1 - t) * ((1 - t) * tangent[k] - t * tangent[k + 1])
        x, w = (1 - blend) * samples[k] + blend * samples[k + 1] + bend
        path.append((x, -2.58, z, w))
    strip(kit, path, 8, CHOC)
    r = rng(345)
    for x in (-3.92, -3.47, -2.59, -2.28, -1.34, -0.11, 0.29, 1.53, 2.37, 2.84, 3.64, 3.96):
        size = r.uniform(0.22, 0.47)
        spot = (x, -2.47 + r.uniform(-0.09, 0.03), 17.19 + r.uniform(-0.14, 0.29))
        pearl(kit, spot, (size * 1.27, size * 0.67, size), MILK if size > 0.3 else WAFER, 9)
        kit.uv[-1][:] = (20, 0)
    # A few pools of cream at the edges, melting into the whipped surface.
    r = rng(732)
    for i in (9, 13, 18, 22, 26, 33, 41, 45, 49, 52):
        x, y, z, w = path[i]
        side = -1 if r.random() > 0.5 else 1
        for j in range(3):
            pos = (x + (w + r.uniform(-0.42, 0.56)) * side, -3.10, z + r.uniform(-0.64, 0.64))
            size = r.uniform(0.48, 0.91)
            pearl(kit, pos, (size, size * 0.89, size * 1.20), CREAM if j else SUGAR[i % len(SUGAR)], 11)


def village(kit, x, z, width, floor, angle, colour):
    """A little cluster of gingerbread houses with sugar trees at either end."""
    layer(kit, x, z, width, SEA, floor, WAFER, colour, z * 0.7, 36)
    yaw = math.atan2(x, z) + angle
    basis = turn(yaw)
    flavours = (BLUE[0], LILAC, MINT) if x < 0 else (RED[0], APRICOT[0], ROSE)
    for i, (along, away, size, tilt) in enumerate(((-0.46, 0.08, 1.03, 0.17), (0.23, -0.16, 1.33, -0.16))):
        spot = basis @ [along * width, 0, away * width] + [x, floor, z]
        cottage(kit, *spot, size, flavours[i], tilt + angle)
    for side in (-1, 1):
        spot = basis @ [side * width * 0.70, 0, width * 0.39] + [x, floor, z]
        lolly(kit, *spot, 5.3 + 0.8 * side * math.sin(z), flavours[1 - side], -side * 0.19)
    for i in range(10):
        a = i * 0.42 - 1.9
        spot = basis @ [math.sin(a) * width * 0.86, 0, -math.cos(a) * width * 0.86] + [x, floor, z]
        pearl(kit, spot, 0.45 + 0.21 * math.sin(i * 4.2), CREAM if i % 2 else flavours[i % 3])


def sundae(kit, x, z, w, top, colour):
    """Swirls of soft ice cream from a piping bag, a cherry and a bent stem."""
    layer(kit, x, z, w, SEA, top, SPONGE, CREAM, x, 32)
    bead(kit, (x, top + 0.3, z), np.array([0.83, 0.39, 0.83]) * w, colour, 16, 7, ICING)
    t = np.linspace(0, 1, 64)
    a = t * TAU * 2.9 + math.atan2(z, x) - 0.6
    r = 0.72 * (1 - t) ** 0.91
    path = np.stack((r * np.cos(a), 1.33 * t - 0.15 * t**2 + 0.06, r * np.sin(a)), axis=1)
    rope(kit, path * w + [x, top, z], (0.31 - 0.16 * t) * w, colour, 10)
    # A lighter ribbon winds through each scoop, piped from the same bag.
    ribbon = kit.c[-1][:-2].reshape(len(t), 10, 3)
    ribbon[:, 5:7] = 0.36 * np.array(CREAM) + 0.64 * ribbon[:, 5:7]
    p = np.array([x, top + w * 1.43, z])
    pearl(kit, p, 0.28 * w, CHERRY, 16)
    rope(kit, [[x, p[1] + w * 0.2, z], [x + 0.36, p[1] + w * 0.46, z],
               [x + w * 0.31, p[1] + w * 0.58, z]], w * 0.036, MILK, 6)
    bead(kit, p + np.array([-0.09, 0.48, 0]) * w, np.array([0.24, 0.08, 0.13]) * w,
         MINT, 10, 5, ICING, basis=turn(roll=-0.46))
    # Wafer rolls on the strawberry side, a lemon swirl on blueberry.
    facing = turn(math.atan2(x, z))
    base = np.array([x, top, z])
    if x > 0:
        for side, height in ((0.58, 1.44), (0.95, 1.08)):
            a = base + facing @ [0.25, 0.15, 0.2] * w
            b = base + facing @ [side, height, 0.37] * w
            rope(kit, [a, b], 0.099 * w, WAFER, 9, CRUMB)
            rope(kit, [b - (b - a) * 0.28, b], 0.104 * w, MILK, 9)
            rope(kit, [b - (b - a) * 0.26, b - (b - a) * 0.22], 0.11 * w, WHITE, 9)
    else:
        spot = base + facing @ [-0.32, 0.15, 0.26] * w
        lolly(kit, *spot, 1.26 * w, LEMON, 0.27)


def floss(kit, at, scale, phase, seed):
    """Drifting candy floss. Each cluster gets its own shape and broad soft base."""
    r = rng(seed)
    yaw = math.atan2(at[0], at[2]) + r.uniform(-0.4, 0.4)
    side = 1 if seed % 2 else -1
    colours = (rgb("ffe1f0"), rgb("fff3e8"), rgb("f4e0ff"))
    puffs = [(-2.9, 0.0, 0.42, 1.22), (-1.5, 0.61, 0.05, 1.84),
             (0.22, 0.4, -0.3, 1.59), (1.4, 1.0, 0.31, 1.95),
             (2.97, -0.10, 0.13, 1.26), (0.94, -0.44, -1.19, 1.04)]
    for i, (u, v, w, radius) in enumerate(puffs):
        centre = at + turn(yaw) @ [u * side, v + r.uniform(-0.39, 0.32), w] * scale
        radius *= scale * r.uniform(0.85, 1.21)

        def tuft(p):
            return p * (1.0 + 0.12 * noise(p, 1.15 / radius, seed + i)[:, None])

        bead(kit, centre, radius * np.array([1.16, 0.91, 1.0]), colours[(i + seed) % 3],
             14, 9, ICING, shape=tuft)
        kit.uv[-1][:] = (14, phase)


def hills(kit):
    """Soft meringue peaks with a lacy snow cap. Leave valleys for sky
    between the peaks, especially behind the two moving silhouettes."""
    r = rng(1118)
    hues = (PINK, LILAC, MINT, BLUE[1], APRICOT[1])
    for i in range(-10, 11):
        a = i * 0.213 + r.uniform(-0.025, 0.025)
        radius, w = r.uniform(83, 95), r.uniform(10.5, 16.4)
        x, z = radius * math.sin(a), radius * math.cos(a)
        h = r.uniform(12, 23) if i not in (-6, -1, 6) else 9.7
        colour = hues[(i * 3 + 2) % len(hues)]

        def mound(v, angle, row):
            # Every peak leans a little as its frosting settles.
            taper = 1 + (1 - v[:, 1]) * 0.14 * np.sin(3 * angle + a)
            v[:, ::2] *= taper[:, None]
            v[:, 0] += 0.15 * math.sin(a * 7) * v[:, 1] ** 2
            v[:, 2] += 0.16 * math.sin(a * 4) * v[:, 1] ** 2
            v[:, 1] += (row < 3) * (0.065 * np.cos(5 * angle + a) - 0.03 * np.sin(3 * angle))
            return v * [w, h, w]

        turned(kit, (x, SEA, z), [(1.1, -0.23), (0.92, 0.31), (0.61, 0.72), (0.40, 0.88)],
               colour, 16, ICING, shape=mound)
        turned(kit, (x, SEA, z), [(0.64, 0.61), (0.78, 0.57), (0.81, 0.62), (0.72, 0.76),
                                  (0.51, 0.89), (0.25, 0.975), (0.002, 1)], CREAM, 24, ICING, shape=mound)
    floss(kit, (-44, 15.0, 68), 1.72, 0.0, 123)
    floss(kit, (30, 12.7, 68), 1.24, 0.3, 214)
    floss(kit, (77, 15.0, -1), 1.64, 0.72, 333)
    floss(kit, (-73, 13.7, -14), 1.51, 0.18, 467)


def cream(kit):
    """Extend the existing whipped cream at the far edge. The rolling surface
    tucks underneath the court and all the way into the feet of the hills."""
    x = np.linspace(-144, 144, 37)
    z = np.array([-135, -98, -60, -20, 0, 34, 46, 49, 51, 54, 59, 64, 71, 79, 90, 108, 144])
    xx, zz = np.meshgrid(x, z)
    lift = np.clip((zz - 46) * 0.2, 0, 1)
    ripple = 0.24 * np.cos(xx * 0.5 + zz) + 0.34 * np.sin(zz * 0.25 + xx * 0.36)
    yy = -4.42 + lift * (1.04 + ripple)
    v = np.stack((xx, yy, zz), axis=-1).reshape((-1, 3))
    f = []
    for j in range(len(z) - 1):
        for i in range(len(x) - 1):
            a = j * len(x) + i
            b = a + len(x)
            f.extend([(a, b, a + 1), (a + 1, b, b + 1)])
    kit.add(v, f, CREAM, (16, 0))


def paint(scenery):
    """Bake sunlight, ambient occlusion and sugar glaze in vertex colours.
    The moving parts get soft illumination so they won't cast frozen shadows."""
    from mathutils import Vector

    v, f, c, uv = scenery.arrays()
    plain = np.isclose(uv[:, 0], 1.0)
    cloud = np.isclose(uv[:, 0], 14)
    splash = np.isclose(uv[:, 0], 20)
    rides = (uv[:, 0] > 1.5) & (uv[:, 0] < 6.5)
    solid = Kit()
    solid.add(v, f[(plain | cloud)[f[:, 0]]])
    tree = tree_of([solid])
    n = vertex_normals(v, f)
    sun = np.array([-0.55, 0.92, 0.48])
    sun /= np.linalg.norm(sun)
    light = n @ sun
    blocked = ambient(v, n, tree, rays=6, reach=3.2)
    for i in np.flatnonzero((plain | cloud) & (light > 0)):
        if tree.ray_cast(Vector(v[i] + sun * 0.085), Vector(sun), 25.0)[0] is not None:
            light[i] *= 0.29
    key = np.maximum(0, light)[:, None]
    pink = np.clip(n @ [0.76, 0.35, -0.62], 0, 1)[:, None]
    soft = (0.23 + 0.77 * blocked[:, None]) * [0.34, 0.31, 0.54]
    light = soft + key * [1.48, 1.19, 0.91] + pink**2 * [0.43, 0.19, 0.23]
    light[rides] = light[rides] * 0.43 + 0.44
    light[cloud] += np.clip(n[cloud, 1:2] + 0.2, 0, 1) * [0.61, 0.55, 0.35]
    # The glaze and fruit catch a broad reflection facing the court.
    half = sun - v / np.linalg.norm(v, axis=1, keepdims=True)
    highlight = np.maximum(0, np.sum(n * half, axis=1) / np.linalg.norm(half, axis=1)) ** 15
    glaze = (plain & (uv[:, 1] > 0.45) & (uv[:, 1] < 0.75)) | splash
    frosting = plain & (uv[:, 1] < 0.15)
    lit = plain & (uv[:, 1] > 0.8)
    baked = (plain & ~lit) | rides | cloud | splash
    c[baked] *= light[baked]
    c[glaze] += highlight[glaze, None] * 0.90
    c[frosting] += highlight[frosting, None] * 0.13
    # Keep headroom for light on white frosting when colours are packed
    # into the GLB. The valley shader undoes this factor before tonemapping.
    c *= 0.5
    made = Kit()
    made.add(v, f, c, uv)
    return made


def build():
    made = Kit()
    river(made)
    falls(made)
    mill(made)
    teapot(made)
    wheel(made)
    village(made, -32, 51, 7.35, -0.89, 0.16, BLUE[1])
    village(made, 30, 54, 8.40, -0.26, -0.30, PINK)
    village(made, -63, -11, 7.42, -0.55, 0.36, MINT)
    village(made, 64, -9, 8.44, 0.42, -0.18, APRICOT[1])
    sundae(made, 49, 42, 5.36, 1.64, ROSE)
    sundae(made, -50, 43, 6.0, 0.5, LILAC)
    for sign in (-1, 1):
        macaron(made, (sign * 45, SEA + 0.12, 60), 5.5, PINK if sign == 1 else BLUE[1], CREAM)
        macaron(made, (sign * 45.8, 0.38, 59.4), 4.84, MINT if sign == 1 else LEMON, CREAM)
    hills(made)
    cream(made)
    return made


def check(kit):
    v, f, c, uv = kit.arrays()
    bounds = castle_map()
    dxz = np.maximum(0, np.abs(v[:, ::2]) - [bounds["LONG"], bounds["DEEP"]])
    # Even at the longest Follow setting, tall silhouettes stay outside
    # the boom. Only syrup and foam continue directly below the brink.
    assert np.linalg.norm(dxz[v[:, 1] > -2.0], axis=1).min() > 25.0
    assert len(f) < 75000 and len(v) < 65536
    assert np.isfinite(np.hstack((v, c, uv))).all()


if __name__ == "__main__":
    art = build()
    check(art)
    save("valley", {"Valley": paint(art)}, sharp=180)
