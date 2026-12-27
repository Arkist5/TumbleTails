"""Timber cottages, clock inn, little mill, and lanterns in the snow."""
import math

import numpy as np

from enamel import COLD, HOT, TAU, Kit, box, line, mix, rgb, spin, tile, turn
from gorge import height

TIMBER = "472f44"
CREAM = "db9966"
SNOW = "94acd7"
GLOW = "ffd184"
FACES = ("a04150", "376b72", "9b5a44", "695078", "78505e", "83403f", "416288")


def pane(kit, x, y, z, w, h, paint, uv=COLD):
    left, right, low, high = x-w/2, x+w/2, y-h/2, y+h/2
    tile(kit, [(left, low, z), (right, low, z), (right, high, z), (left, high, z)], paint, uv)


def window(kit, x, y, w, h, color, detail):
    pane(kit, x, y, 0.026, w+0.31, h+0.34, TIMBER)
    c = mix(color, "ff963f", [0.48, 0.48, 0, 0])
    pane(kit, x, y, 0.042, w, h, c, HOT)
    if detail:
        pane(kit, x, y, 0.066, 0.095, h, "794149")
        pane(kit, x, y+0.22*h, 0.067, w, 0.094, "794149")
        pane(kit, x, y-h*0.5-0.17, 0.066, w+0.46, 0.14, SNOW)


def porch(kit, z):
    for i in range(3):
        top = 0.32-i*0.33
        box(kit, (0, top-1.61, z+0.41*i+0.20), (2.06+i*0.25, 3.22, 0.47), "685268")
        pane(kit, 0, top-0.044, z+0.41*i+0.442, 2.06+i*0.25, 0.108, SNOW)


def eaves(kit, width, depth, foot, thickness, snow):
    # Meet at the ridge with a mitre. Two overlapping roof boxes would
    # leave coplanar end-grain faces flickering as the railway advances.
    crest = foot+0.838*width
    for s in (-1, 1):
        x = width*s
        a, b, c, d = ((0, crest, depth), (x, foot, depth),
                      (x, foot+thickness, depth), (0, crest+thickness, depth))
        qa, qb, qc, qd = ((p[0], p[1], -depth) for p in (a, b, c, d))
        upper = ("a9c0e4" if s > 0 else "8da4cd") if snow else "733747"
        front = "7b91b9" if snow else "633145"
        side = "6a7cac" if snow else "553048"
        for points, color in [([a, b, c, d], front), ([qb, qa, qd, qc], front),
                              ([d, c, qc, qd], upper), ([a, qa, qb, b], side),
                              ([b, qb, qc, c], side)]:
            tile(kit, points[::s], color)


def chalet(variant, double, distant):
    body = Kit()
    wall = FACES[variant % len(FACES)]
    top = 5.35 if double else 3.18
    box(body, (0, (top-2.4)/2, 0), (5.8, top+2.4, 5.2), wall)
    box(body, (0, -1.16, 0), (5.86, 3.0, 5.26), TIMBER)
    if not distant:
        porch(body, 2.6)
    if double:
        box(body, (0, 2.92, 0), (5.93, 0.24, 5.34), TIMBER)
        if variant in (0, 3, 5, 6):
            box(body, (0, 3.01, 2.96), (5.42, 0.26, 1.07), TIMBER)
            box(body, (0, 3.89, 3.42), (5.23, 0.16, 0.19), CREAM)
            for x in np.linspace(-2.49, 2.49, 9):
                pane(body, x, 3.45, 3.42, 0.15, 0.86, TIMBER)
    for face in (0, 1, -1):
        f = Kit()
        edge, depth = (2.9, 2.6) if face == 0 else (2.6, 2.9)
        if face == 0:
            f.add([(-edge, top-0.03, 0), (edge, top-0.03, 0), (0, top+2.62, 0)],
                  [(0, 1, 2)], rgb(wall)*0.83, COLD)
            pane(f, 0, 1.25, 0.029, 1.2, 2.45, TIMBER)
            window(f, 0, 1.69, 0.71, 0.70, "ffb260", False)
            window(f, 0, top+0.83, 0.89, 0.76, GLOW, False)
            if not distant and variant in (0, 1, 2, 5):
                for s in (-1, 1):
                    for dx in (-0.83, 0.83):
                        pane(f, s*1.69+dx, 1.65, 0.03, 0.35, 1.43,
                             "39546a" if variant != 1 else "b95249")
            if not distant and variant in (0, 2, 4):
                box(f, (0, 2.51, 0.44), (2.29, 0.37, 1.31), "ae424c")
                box(f, (0, 2.75, 0.44), (2.35, 0.21, 1.40), SNOW)
        for s in (-1, 1):
            if not distant:
                pane(f, (edge-0.12)*s, (top-1)/2, 0.025, 0.24, top+1, TIMBER)
            for storey in range(1+int(double)):
                shade = (GLOW, "ffe1a3", "ffaf68")[(variant+storey+s+face) % 3]
                window(f, s*(1.69 if face == 0 else 1.28), 1.65+storey*2.18,
                       1.0 if face == 0 else 1.12, 1.17, shade, not distant)
        pane(f, 0, top-0.07, 0.064, 2*edge, 0.23, TIMBER)
        basis = turn(face*math.pi/2)
        body.merge(f, basis, basis @ [0, 0, depth])
    # Deep board eaves and a continuous thick cap on both slopes.
    eaves(body, 3.45, 3.19, top-0.59, 0.55, False)
    eaves(body, 3.56, 3.31, top-0.17, 0.52, True)
    if not distant:
        for s in (-1, 1):
            points = [(0, top+2.55, 3.2), (s*3.45, top-0.34, 3.2),
                      (s*3.45, top-0.209, 3.2), (0, top+2.68, 3.2)]
            tile(body, points[::s], CREAM)
    s = 1 if variant % 2 else -1
    box(body, (s*1.63, top+2.01, -0.88), (0.91, 3.1, 0.91), "753c4e")
    box(body, (s*1.63, top+3.39, -0.88), (1.12, 0.33, 1.14), TIMBER)
    box(body, (s*1.63, top+3.59, -0.88), (1.16, 0.2, 1.17), SNOW)
    return body


def medallion(kit, at, radius, depth, colour, uv=COLD, sides=16):
    spin(kit, at, [(radius, -depth), (radius, 0), (0, 0)], sides, colour, uv,
         basis=turn(pitch=math.pi/2))


def star(kit, at, radius):
    a = np.arange(10)*(TAU/10)
    length = np.tile([1, 0.47], 5)*radius
    pts = np.stack([-np.sin(a)*length, np.cos(a)*length, np.zeros_like(a)], -1)
    hub = np.array([[0, 0, 0.14*radius]])
    f = [(i, (i+1)%10, 10) for i in range(10)]
    c = np.array([rgb("ffcc42"), rgb("ff9c3d")]*5 + [rgb("fff3af")])
    kit.add(np.vstack((pts, hub))+at, f, c, HOT)


def clock():
    kit = Kit()
    box(kit, (0, 3.5, 0), (4.66, 11.4, 4.66), "ac5655")
    for y in (0.2, 5.24, 9.04):
        box(kit, (0, y, 0), (4.97, 0.42, 4.97), TIMBER)
        box(kit, (0, y+0.22, 0), (5.07, 0.13, 5.07), SNOW)
    porch(kit, 2.33)
    pane(kit, 0, 1.18, 2.43, 1.29, 2.31, TIMBER)
    pane(kit, 0, 1.57, 2.445, 0.71, 0.81, GLOW, HOT)
    box(kit, (0, 2.53, 2.65), (2.23, 0.28, 1.21), "9e4859")
    box(kit, (0, 2.71, 2.65), (2.3, 0.16, 1.28), SNOW)
    for face in (0, 1, -1):
        f = Kit()
        for s in (-1, 1):
            pane(f, s*2, 4.06, 0.036, 0.25, 10, TIMBER)
            window(f, s*0.99, 3.03, 0.85, 1.98, GLOW, True)
        medallion(f, (0, 7.15, 0.095), 1.66, 0.1, TIMBER)
        medallion(f, (0, 7.15, 0.134), 1.48, 0.06, "de8c41")
        medallion(f, (0, 7.15, 0.18), 1.32, 0.05, "ffe4a4", HOT)
        for i in range(4):
            a = i*TAU/4
            box(f, (1.15*math.sin(a), 7.15+1.15*math.cos(a), 0.201),
                (0.125, 0.23, 0.04), TIMBER, turn(roll=a))
        for a, length in [(0.49, 0.84), (-0.015, 1.07)]:
            tilt = turn(roll=a)
            box(f, np.array([0, 7.15, 0.228])+tilt @ [0, length*0.45, 0],
                (0.13, length, 0.063), "382f46", tilt)
        basis = turn(face*math.pi/2)
        kit.merge(f, basis, basis @ [0, 0, 2.33])
    box(kit, (0, 10.16, 0), (3.26, 1.9, 3.26), "5d3e4b")
    for i in (-1, 1):
        for j in (-1, 1):
            box(kit, (i*1.67, 10.16, j*1.67), (0.44, 2.18, 0.44), "ac663d")
        pane(kit, i*0.62, 10.23, 1.65, 0.81, 1.16, GLOW, HOT)
    spin(kit, (0, 0, 0),
         [(3.92, 11), (3.98, 11.4), (3.26, 11.64), (1.46, 13.58),
          (0.74, 15.45), (0.64, 15.49), (0.15, 16.39)], 4,
         [TIMBER, "50527a", "7490b4", "344575", "778dba", "a9c0dc", "c6c9ed"],
         phase=math.pi/4)
    spin(kit, (0, 0, 0), [(0.08, 16.1), (0.08, 17.2)], 5, "f4b34a")
    star(kit, (0, 17.06, 0.01), 0.83)
    return kit


def lantern(kit, stamps, x, z, y=None, pole=3.18):
    y = float(height(x, z)) if y is None else y
    at = (x, y, z)
    spin(kit, at, [(0.18, -0.91), (0.12, pole), (0.44, pole+0.04), (0.44, pole+0.15)], 5, TIMBER)
    spin(kit, at, [(0.33, pole+0.12), (0.39, pole+0.88)], 6, [GLOW, "ffad51"], HOT)
    spin(kit, at, [(0.5, pole+0.87), (0.48, pole+1.00), (0, pole+1.41)], 6,
         [TIMBER, SNOW, "aec0d4"])
    stamps.append((x, z, 4.8, 4.8, "ffa755", 0.78))
    return [x, y+pole+1.13, z]


def bunting(kit, start, end, count):
    t = np.linspace(0, 1, count+2)
    points = np.array(start) + (np.subtract(end, start))*t[:, None]
    points[:, 1] -= np.sin(t*math.pi)*1.14
    line(kit, points, 0.046, "3b3955", 3)
    for i, p in enumerate(points[1:-1]):
        spin(kit, p, [(0, -0.53), (0.174, -0.26), (0, 0)], 4,
             ("ffad49", "ff7956", "ffe992", "55ccbf")[i%4], HOT)


def mill(kit, stamps):
    # Old scarlet mill wheel, large enough for a spoke silhouette in motion.
    wheel = Kit()
    for i in range(12):
        rot = turn(roll=i*TAU/12)
        box(wheel, rot @ [0, 2.67, 0], (1.57, 0.36, 0.70), "863d50", rot)
        box(wheel, rot @ [0, 2.97, 0], (0.26, 0.62, 1.24), "ba6349", rot)
        if i % 2 == 0:
            box(wheel, rot @ [0, 1.39, 0], (0.29, 2.7, 0.49), "ac6741", rot)
    medallion(wheel, (0, 0, 0.55), 0.66, 2.53, TIMBER)
    medallion(wheel, (0, 0, 0.68), 0.39, 0.18, "da8955")
    kit.merge(wheel, at=(-30.96, -11.93, -25.29))
    # Footbridge up the mill stream.
    base = (-21.9, -9.53, -38)
    bridge = Kit()
    box(bridge, (0, -0.24, 0), (15.6, 0.62, 2.64), TIMBER)
    box(bridge, (0, 0.07, 0), (15.72, 0.25, 2.72), SNOW)
    for side in (-1, 1):
        box(bridge, (0, 1.33, side*1.22), (15.5, 0.19, 0.19), "ad4e43")
        for x in np.linspace(-7.55, 7.55, 9):
            box(bridge, (x, 0.32, side*1.22), (0.26, 2.51, 0.26), "903b47")
        x = side*6.31
        box(bridge, (x, -2.77, 0), (1.34, 5.64, 2.25), TIMBER)
        lantern(kit, stamps, base[0]+x, base[2]+1.15, base[1], 2.15)
    kit.merge(bridge, at=base)


def villages(kit, stamps, foundations):
    # x, z, scale, yaw, palette, extra floor. Positive Z faces back toward
    # the railway. Side streets are open to reveal the clock and the stream.
    sites = [
        (-49, 47, 1.13, 0.28, 1, 1), (-40, 36, 1.07, 0.09, 0, 0),
        (-34, 46, 1.19, -0.12, 4, 1), (-32, 32, 0.87, -0.17, 2, 0),
        (-14, 36, 1.06, 0.17, 1, 0), (-12, 48, 1.09, -0.13, 0, 1),
        (-3, 41, 0.97, -0.35, 5, 0), (-23, 61, 0.97, 0.22, 6, 0),
        (7, 56, 1.08, -0.19, 3, 1), (18, 54, 0.94, 0.25, 0, 0),
        (38, 52, 0.91, 0.04, 2, 1), (48, 38, 1.12, -0.33, 5, 1),
        (55, 46, 0.82, 0.28, 1, 0), (52, 74, 1.1, -0.3, 4, 0),
        (-59, 73, 1.07, -0.24, 5, 0), (-4, 83, 1.23, 0.14, 3, 0),
        (-34, -30, 1.26, -0.05, 5, 1), (-44, -35, 1.04, 0.28, 2, 0),
        (-34, -45, 0.96, 0.26, 3, 0), (-11, -29, 0.92, -0.29, 1, 0),
        (12, -53, 1.06, -0.14, 6, 1), (21, -39, 0.98, 0.18, 2, 0),
        (32, -43, 1.17, -0.25, 0, 1), (43, -38, 1.03, 0.28, 3, 0),
        (50, -50, 1.01, -0.12, 1, 1), (41, -63, 0.91, -0.34, 2, 0),
        (61, -79, 1.03, 0.13, 3, 0), (5, -77, 1.21, -0.19, 5, 0),
        (-55, -75, 0.95, 0.27, 0, 0), (-44, -72, 1.15, -0.14, 2, 0),
    ]
    forbidden = []
    for x, z, k, angle, variant, double in sites:
        side = np.sign(z)
        yaw = angle+(math.pi if side > 0 else 0)
        y = float(height(x, z))
        kit.merge(chalet(variant, double, abs(z)>60), turn(yaw)*k, (x, y, z))
        foundations.append((x, y, z, k, yaw))
        forbidden.append((x, z, 4.9*k))
        stamps.extend([(x, z, 8.6*k, 7.7*k, "2c284b", 0.98),
                       (x, z-side*4.2*k, 4.2*k, 5.2*k, "ff9244", 0.34)])
    kit.merge(clock(), turn(math.pi+0.064), (-23, -8.6, 44))
    foundations.append((-23, -8.6, 44, 1.0, math.pi+0.064))
    stamps.append((-23, 44, 5.3, 5.3, "3f3653", 0.85))
    mill(kit, stamps)
    forbidden.extend([(-23, 44, 4.7), (-22, -38, 7.5), (-29, -25, 4)])
    for group in [
            [(-36, 29), (-27, 31), (-18, 31), (-8, 30)],
            [(18, -32), (30, -31), (43, -31)],
            [(57, 39), (59, 50)],
            [(-50, -30), (-42, -28)],
    ]:
        posts = [lantern(kit, stamps, x, z, pole=3.7) for x, z in group]
        for a, b in zip(posts, posts[1:]):
            bunting(kit, a, b, 6)
        forbidden.extend((x, z, 2.6) for x, z in group)
    return forbidden
