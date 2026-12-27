"""Complete the back of Emberforge. Four melting pots circle overhead on a brass rail.
blender -b --factory-startup -P godot/art/fire/build_foundry.py -- godot/levels/fire
The extra scenery is a separate model so changing a skyline never recooks the level.
"""
import os
import sys
import math
import bpy
import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from build_ember import (OUT, BRASS, COPPER, HOT, IRON, ball, brick, hoop, ink, pipe, turned)
from kit import (Kit, TAU, ambient, cells, export, noise, rng, smooth, to_object,
                 tree_of, tube, turn, vertex_normals)

BASALT = 0.
COAL = .75
FLOW = .87
HALF = math.pi * 0.5
FLAT = turn(0, HALF)


def place(kit, part, at, yaw=0, size=1):
    v, f, c, uv = part.arrays()
    kit.add((v * size) @ turn(yaw).T + np.asarray(at), f, c, uv)


def wall():
    # Broken columns, rising outwards to form the cone of the caldera. The nearer,
    # older part of the cave meets this in the dark on either side of the dragon.
    kit = Kit()
    rows, cols = 27, 196
    v = []
    for j in range(rows):
        height = -5 + j * 1.45
        for i in range(cols):
            a = TAU * i / cols
            radius = 1 + .038 * math.cos(5 * a) + .027 * math.sin(17 * a + .04 * j)
            radius -= .42 * smooth(12, 39, height)
            v.append([34.5 * math.sin(a) * radius, height, 36 * math.cos(a) * radius])
    v = np.array(v)
    near, far = cells(v * [1, .52, 1], .20, 72)
    depth = (near - .6) * 4.6 + .65 * noise(v, .47, 31) + smooth(.14, .0, far - near) * .85
    radial = v * [1, 0, 1]
    v += radial / np.linalg.norm(radial, axis=1, keepdims=True) * depth[:, None]
    tint = .24 + .32 * noise(v * [1, .3, 1], .23, 41)
    ao = .47 + .18 * noise(v, .24) - .12 * depth
    faces = []
    for j in range(rows - 1):
        for k in range(cols):
            a, b = j * cols + k, j * cols + (k + 1) % cols
            faces.extend([(a, a + cols, b), (b, a + cols, b + cols)])
    kit.add(v, faces, np.column_stack([ao, np.zeros(len(v)), tint]))
    return kit


def spine(kit, at, base, high, seed):
    # A fractured shaft with sloping facets and a chipped tip. More strata
    # above the melt line keep the reflected light around the base irregular.
    rand = rng(seed)
    n = rand.integers(5, 9)
    angle = rand.uniform(-1, 1)
    rim = np.array([[math.sin(TAU*i/n + angle), math.cos(TAU*i/n + angle)] for i in range(n)])
    rim *= rand.uniform(.74, 1.13, (n, 1)) * base
    tilt = rand.uniform(-.42, .42, 2)
    slant = rand.uniform(-.25, .25, 2)
    rings = []
    shoulder = high - rand.uniform(.14, .46) * base
    for y, width in [(-4.8, 1.28), (-2.3, 1.14), (shoulder, .94), (high, rand.uniform(.42, .79))]:
        edge = rim * width * rand.uniform(.86, 1.11, (n, 1)) + slant * y
        heights = y + (edge - slant*y) @ tilt + rand.uniform(-.12, .12, n) * base
        rings.append(np.column_stack([at[0] + edge[:, 0], heights, at[1] + edge[:, 1]]))
    f = []
    for j in range(len(rings)-1):
        for i in range(n):
            a, b = i + n * j, (i + 1) % n + n * j
            f += [(a, b, a+n), (b, b+n, a+n)]
    f += [(3*n, 3*n+i, 3*n+i+1) for i in range(1, n-1)]
    v = np.vstack(rings)
    c = np.tile(ink(BASALT, rand.uniform(.1, .83), rand.uniform(.50, .87)), (len(v), 1))
    c[:, 2] += rand.uniform(-.13, .13, len(v))
    kit.add(v, f, c)


def colonnade():
    kit = Kit()
    rand = rng(542)
    for j in range(53):
        a = (j-26) * .072 + rand.uniform(-.015, .015)
        r = rand.uniform(29, 32)
        y = 2.0 + rand.uniform(2, 8) + 4 * math.sin(a*6.3)**4
        if abs(a) < .23:
            y *= .13
        if abs(abs(a) - 1.02) < .11:
            y *= .28
        spine(kit, (math.sin(a)*r, math.cos(a)*r), rand.uniform(1.1, 2.6), y, 1214+j)
    for j in range(24):
        a = (j-12) * .149 + .035
        if abs(abs(a) - 1.02) < .13 or abs(a) < .15:
            continue
        r = rand.uniform(18, 24)
        height = rand.uniform(-.18, 2.66)
        if abs(a) < .85:
            height *= .56
        base = rand.uniform(.9, 1.8)
        x, z = math.sin(a)*r, math.cos(a)*r
        spine(kit, (x, z), base, height, 316+j)
        for k in range(4):
            offset = rand.uniform(0, TAU)
            dx, dz = math.sin(offset)*base, math.cos(offset)*base
            spine(kit, (x+dx, z+dz), rand.uniform(.23, .69)*base, rand.uniform(-1.38, height-.45), 3664+j*4+k)
    return kit


def paw(kit, origin, size):
    # Stamped into both the boiler medallion and the copper ladles.
    for x, y, r in [(0, -.25, .48), (-.54, .20, .18), (-.21, .5, .2), (.21, .5, .2), (.54, .20, .18)]:
        at = np.array(origin) + np.array([x, y, .04]) * size
        ball(kit, at, r * size, HOT, .86, 12, (1.07, .83 if y < 0 else 1.22, .35))


def rivets(kit, at, radius, thick, count):
    for angle in np.linspace(0, TAU, count, endpoint=False):
        ball(kit, np.array(at) + [math.cos(angle)*radius, math.sin(angle)*radius, 0], thick, BRASS, .45, 6, (1, 1, .5))


def boiler():
    kit = Kit()
    # Banded iron shoulders and heat-scarred copper cap.
    turned(kit, [(4.5, -5.5), (4.5, 2.5), (4.2, 2.8), (4.2, 7.0), (3.95, 7.3),
                 (3.65, 7.55), (3.3, 7.85), (2.6, 8.2), (1.55, 8.5), (0, 8.54)],
           (0, 0, 0), IRON, .32, 32)
    for y, r in [(1., 4.5), (2.7, 4.3), (6.6, 4.18), (7.2, 4.14)]:
        turned(kit, [(r-.2, -.18), (r+.09, -.12), (r+.09, .12), (r-.24, .18)], (0, y, 0), COPPER, .55, 32)
    center = np.array([0., 5.52, 4.08])
    turned(kit, [(0, -.35), (2.8, -.34), (2.95, -.1), (2.95, .32), (2.7, .52),
                 (2.28, .52), (2.1, .25), (0, .25)], center, BRASS, .32, 36, FLAT)
    turned(kit, [(2.32, .39), (2.15, .44), (0, .44)], center, IRON, .11, 36, FLAT)
    hoop(kit, center + [0, 0, .45], 2.0, .056, HOT, .44, count=36, sides=6)
    rivets(kit, center + [0, 0, .52], 2.55, .112, 14)
    paw(kit, center + [0, 0, .42], 2.10)
    # The grate underneath glows through the iron ribs.
    for i in range(-4, 5):
        a = .161 * i
        height = 1.83 - abs(i) * .07
        brick(kit, (math.sin(a) * 4.51, 1.55-height*.1, math.cos(a) * 4.51), (.35, height, .09),
              HOT, .50, turn(a), .06, 64+i, 5)
    for s in [-1, 1]:
        pipe(kit, [(s*1.3, 7, 0), (s*1.3, 9.5, 0), (s*6.7, 9.5, 0),
                   (s*6.7, 3.1, 0), (s*10.5, 3.1, 0), (s*10.5, -3, 0)], .39, sides=9)
        pipe(kit, [(s*2.6, 6.8, 1.18), (s*2.6, 8.7, 1.18), (s*5.15, 8.7, 1.18), (s*5.15, -1, 1.18)], .22, sides=8)
    return kit


def chimney():
    kit = Kit()
    turned(kit, [(1.90, -4), (1.9, 2.1), (1.72, 2.35), (1.42, 2.55), (1.32, 3.0), (1.04, 10.6),
                 (1.32, 11), (1.36, 11.4), (1., 11.5), (.87, 11), (.8, 9.8)], (0, 0, 0), IRON, .4, 14)
    for y, r in [(1., 1.9), (2.4, 1.6), (4.7, 1.27), (8.25, 1.15), (10.96, 1.33)]:
        turned(kit, [(r-.23, -.21), (r+.10, -.14), (r+.13, .11), (r-.2, .21)], (0, y, 0), COPPER, .32, 14)
    for a in np.linspace(-1.05, 1.05, 6):
        brick(kit, (math.sin(a)*1.232, 6.58, math.cos(a)*1.232), (.21, 1.96, .16), HOT,
              .41, turn(a), .044, 5, 2.0)
    return kit


def spillway():
    kit = Kit()
    # An open furnace door and a ribbon of hot glass with its own material code.
    turned(kit, [(2.3,-8.4), (2.3,-.92), (2.6, -.65), (2.7, -.3), (2.7, .25), (2.52, .39),
                 (1.84, .39), (1.71, .11), (0, .09)], (0, 6.1, -.2), COPPER, .5, 24, FLAT)
    hoop(kit, (0, 6.1, .25), 1.88, .17, BRASS, .26, count=26)
    rivets(kit, (0, 6.1, .19), 2.32, .122, 10)
    turned(kit, [(1.71, -.35), (1.72, -.07), (0, 0)], (0, 6.1, .07), HOT, .21, 28, FLAT)
    for i in range(-2, 3):
        x = i*.59
        half = math.sqrt(1.76**2 - x*x)
        tube(kit, [(x, 6.1-half, .25), (x, 6.1+half, .25)], .074, 7, ink(IRON, .4))
    brick(kit, (0, 4.6, .92), (3.4, .28, 2.2), IRON, .42, None, .11, 41, 2.)
    for s in [-1, 1]:
        brick(kit, (1.61*s, 4.82, .92), (.22, .45, 2.35), BRASS, .40, None, .072, 40+s, 2.)
    path = [(0, 4.94, -.45), (0, 4.93, 1.55), (0, 4.85, 1.96), (0, 4.64, 2.23),
            (0, 4.31, 2.46), (0, 3.76, 2.64), (0, 2.58, 2.89), (0, 1.15, 3.08),
            (0, -.55, 3.24), (0, -1.65, 3.4), (0, -4.5, 3.53)]
    # Strands overlap, the different speeds of their highlights give weight to the pour.
    for i in range(-2, 3):
        points = [(x + i * (.51 - .007*k), y, z + .075 * math.sin(i + k*.65)) for k,(x,y,z) in enumerate(path)]
        tube(kit, points, [.34, .34, .34, .34, .33, .33, .31, .30, .31, .38, .39], 8,
             ink(FLOW, .55 + .19 * math.sin(i)), squash=.8)
    for s in [-1, 1]:
        pipe(kit, [(s*2.9,-3.6,-.64), (s*2.9, 9.65, -.64), (s*6.6, 9.65, -.64), (s*6.6, -2.0, -.64)], .21, sides=9)
    return kit


def track():
    kit = Kit()
    for y, thick, stuff in [(5.55, .142, IRON), (5.77, .074, BRASS)]:
        tube(kit, [(13.2*math.cos(a), y, 23.4+2.4*math.sin(a)) for a in np.linspace(0, TAU, 125)],
             thick, 7, ink(stuff, .46), caps=False)
    for side in [-1, 1]:
        # An overhead gantry keeps both loops clear for the swinging ladles.
        for x in [6.9, 15.4]:
            z = 23.4
            brick(kit, (side*x, 2.8, z), (.59, 9.6, .59), IRON, .28, None, .07, 42, 3.0)
            for y in [1., 5.75, 7.49]:
                brick(kit, (side*x, y, z), (.78, .25, .77), BRASS, .39, None, .04, 3, 2.)
        for s in [-1, 1]:
            tube(kit, [(side*6.9, 6.3,z), (side*6.9,7.34,z+s*1.64)], .095, 6, ink(BRASS,.51))
            pipe(kit, [(side*6.9, 7.35,z), (side*6.9,7.35,z+s*2.05), (side*6.9,5.84,z+s*2.05)], .116, sides=8)
        pipe(kit, [(side*15.4,7.35,z), (side*13.2,7.35,z), (side*13.2,5.84,z)], .14, sides=8)
        tube(kit, [(side*15.4, 6.3,z), (side*14.,7.34,z)], .10, 7, ink(BRASS, .41))
    return kit


def bucket(worker):
    kit = Kit()
    # The origin is the axle. All the weight hangs underneath.
    turned(kit, [(.0, -.21), (.31, -.21), (.32, .21), (0, .21)], (0, 0, 0), IRON, .7, 12, FLAT)
    ball(kit, (0, 0, .2), .14, BRASS, .53, 7, (1, 1, .5))
    tube(kit, [(0, 0, 0), (0, -.7, 0)], .081, 8, ink(BRASS))
    for side in [-1, 1]:
        tube(kit, [(0, -.54, 0), (side*.76, -.95, 0), (side*1.09, -1.51, 0), (side*1.09, -2.6, 0)],
             .078, 6, ink(IRON, .55))
        ball(kit, (side*1.05, -2.6, 0), .18, BRASS, .7, 6)
    turned(kit, [(0, -3.18), (.68, -3.18), (.81, -3.02), (1., -2.38), (1.04, -2.05),
                 (.94, -1.95), (.82, -2.02), (.78, -2.54)], (0,0,0), COPPER, .41, 18)
    for y,r in [(-2.97,.848), (-2.14,1.057)]:
        turned(kit, [(r-.065, -.1), (r, -.06), (r, .06), (r-.085, .1)], (0,y,0), BRASS, .61, 18)
    paw(kit, (0, -2.57, .965), .44)
    if worker:
        # A little lump of coal in brass welding goggles, riding the empty pot home.
        ball(kit, (0,-1.82,0), .78, COAL, .32, 14, (.92,1.02,.9))
        for s in [-1,1]:
            ball(kit, (s*.54,-1.35,0), .215, COAL, .45, 8)
            ball(kit, (s*.294,-1.68,.59), .288, BRASS, .63, 10, (1,1,.56))
            ball(kit, (s*.294,-1.68,.69), .196, COAL, .87, 9, (1,1,.55))
            ball(kit, (s*.294,-1.71,.78), .082, HOT, .97, 7, (.87,1.28,.7))
            ball(kit, (s*.46,-1.99,.79), .175, COAL, .24, 9)
        turned(kit, [(.73,0), (.75,.087), (.55,.16), (.44,.32), (.16,.44), (0,.46)],
               (0,-1.29,0), IRON, .98, 14)
    else:
        ball(kit, (0,-2.08,0), .87, FLOW, .90, 16, (1,.15,1))
    return kit


def shade(kit, rays):
    v, f, c, uv = kit.arrays()
    c[:,0] = np.minimum(c[:,0], .12 + .88*ambient(v, vertex_normals(v, f), tree_of([kit]), rays, 1.9))
    kit.c = [c]
    return kit


def main():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    works = Kit()
    place(works, boiler(), (0, -2.46, 32.8), math.pi, 1.06)
    vent = chimney()
    for x,z,s in [(-8.4,29.3,1.23), (-12.3,28.2,.91), (9.8,29.7,1.51), (13.8,27.9,1.12),
                  (-24.9,6.5,.87), (25.7,7,1.2)]:
        place(works, vent, (x,0,z), math.atan2(-x, -z), s)
    sluice = spillway()
    for a, s in [(-1.024, 1.04), (1.014, 1.16)]:
        place(works, sluice, (math.sin(a)*26.8,0,math.cos(a)*26.8), math.pi+a, s)
    scenery = {"Caldera": (wall(), 62), "Teeth": (shade(colonnade(),12), 36), "Ironworks": (shade(works,12), 40),
               "Rail": (shade(track(),8), 44), "Ladle": (shade(bucket(False), 12), 44),
               "Stowaway": (shade(bucket(True),12), 44)}
    objects = [to_object(name, model, angle) for name,(model,angle) in scenery.items()]
    for obj in objects:
        print(obj.name, len(obj.data.polygons), "triangles")
    export(OUT + "/meshes/foundry.glb", objects)


if __name__ == "__main__":
    main()
