"""The drowned temple below the falls. One painted surface, no lights or collision.
blender -b --factory-startup --threads 2 -P godot/art/water/build_lagoon.py -- godot/levels/water

Coordinates are in the court's axes until export. The far side of the falls is +Z.
UV.x selects a motion in lagoon.gdshader. UV.y is its phase, inverted by glTF.
"""
import math
import os
import sys

import numpy as np

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "arena"))
from kit import Kit, TAU, ambient, export, lathe, rng, smooth, to_object, tree_of, tube, turn, vertex_normals


SEA = -9.0
JADE = (0.065, 0.46, 0.40)
BLUE = (0.045, 0.22, 0.29)
GOLD = (0.98, 0.58, 0.18)
SHELL = (0.88, 0.70, 0.51)
WOOD = (0.40, 0.23, 0.15)
GUAVA = (0.88, 0.24, 0.13)
SPRAY = (0.79, 0.96, 0.92)
SKIFFS = ((-4.2, 29, 0.38, 0.93, GUAVA), (10.6, 65, -0.8, 0.78, GOLD))

# x, z, radius, summit. From the two ends of the cataract, round to the high
# lagoon behind the gate. Leave the middle of the channel open to the boats.
ISLES = (
    (-40, 7, 9, 8), (-46, 3, 6, 12), (-35, 14, 6, 2), (-44, 20, 6, 5),
    (42, 7, 9, 5), (44, 13, 8, 10), (35, 15, 5, 5), (36, 25, 6, -3.7),
    (-28, 41, 8, 4), (-21, 37, 5, 0.5), (-30, 33, 4, -5), (-13, 42, 4, -5.7),
    (1, 49, 4, -2.8), (16, 49, 5, -2.3), (21, 53, 5, 3.5), (26, 48, 4, -3),
    (50, -17, 7, 7), (58, -22, 8, 12), (47, -40, 10, 6), (17, -65, 8, 10),
    (-12, -68, 11, 5), (-23, -66, 6, 13), (-50, -37, 8, 15), (-53, -21, 6, 5),
)


def cap(kit, sides, both=False):
    """Close the last latitude, and the first when the underside can be seen."""
    top = kit.n - sides
    faces = [(top, top + i + 1, top + i) for i in range(1, sides - 1)]
    if both:
        bottom = kit.n - len(kit.v[-1])
        faces += [(bottom, bottom + i, bottom + i + 1) for i in range(1, sides - 1)]
    kit.f[-1] = np.vstack((kit.f[-1], faces))


def roundel(kit, centre, size, colour, sides=8, uv=(0, 0)):
    """Soft, broad facets on the little ceramic details and the jungle canopy."""
    lathe(kit, [(0.08, -1), (0.89, -0.56), (1, 0.13), (0.69, 0.78), (0.05, 1)],
          sides, colour, uv)
    kit.v[-1] = kit.v[-1] * size + centre
    cap(kit, sides, True)


def drum(kit, centre, radius, height, colour):
    lathe(kit, [(0.93, 0), (1, height * 0.18), (1, height * 0.86), (0.94, height),
                (0.02, height)], 12, colour)
    kit.v[-1] = kit.v[-1] * [radius, 1, radius] + centre
    cap(kit, 12)


def stack(kit, r, x, z, width, top, sides=14):
    """An undercut limestone stack with a warm ledge and a skirt of vegetation."""
    rise = top - SEA
    shelf = r.uniform(0.38, 0.66)
    outline = [(1.23, -2.2), (1.10, min(0.6, rise * 0.19)), (0.83, rise * (shelf - 0.18)),
               (1.02, rise * shelf), (0.84, rise * 0.80), (0.98, rise * 0.89), (0.93, rise * 0.94),
               (0.72, rise), (0.025, rise)]
    strata = [(0.03, 0.14, 0.19), (0.10, 0.24, 0.26), (0.28, 0.28, 0.31),
              (0.64, 0.45, 0.31), (0.46, 0.34, 0.28), (0.84, 0.60, 0.35),
              (0.045, 0.22, 0.12), (0.30, 0.57, 0.13), (0.24, 0.51, 0.14)]
    lathe(kit, outline, sides, np.repeat(strata, sides, axis=0), (0.2, 0))
    v = kit.v[-1]
    bulge = np.tile(r.uniform(0.78, 1.13, sides), len(outline))
    bulge *= r.uniform(0.94, 1.06, len(v))
    v[:, 0] *= width * bulge
    v[:, 2] *= width * bulge * r.uniform(0.73, 0.94)
    v[:, 0] += (1 - v[:, 1] / rise) * width * r.uniform(-0.40, 0.40)
    v[:, 1] += np.tile(r.uniform(-0.11, 0.11, sides), len(outline)) * width * np.minimum(1, 2 * np.linalg.norm(v[:, ::2], axis=1) / width)
    v += [x, SEA, z]
    kit.c[-1] *= np.tile(r.uniform(0.73, 1.18, (sides, 1)), (len(outline), 1))
    cap(kit, sides)


def thicket(kit, r, at, size):
    """A soft bush with tufts of broad leaves."""
    green = np.array([0.042, 0.30, 0.13]) + r.uniform() * np.array([0.19, 0.21, -0.06])
    lathe(kit, [(0.29, -0.85), (1, -0.16), (0.83, 0.36), (0.18, 0.84)], 6, green, (0.4, 0))
    bush = kit.v[-1]
    bush *= r.uniform(0.75, 1.23, (len(bush), 1))
    bush *= np.array([1, r.uniform(0.62, 1.1), 1]) * size
    bush += at
    cap(kit, 6, True)
    # The leaves at the rim have pointed ends like the palms in the court.
    for k in range(7):
        a = (k + 0.35) * TAU / 7
        out = np.array([math.cos(a), 0, math.sin(a)]) * size
        side = np.array([out[2], 0, -out[0]]) * 0.31
        start = at + np.array([0, 0.22 * size, 0])
        middle = start + out * 0.62 + [0, r.uniform(0.12, 0.54) * size, 0]
        tip = start + out * r.uniform(0.87, 1.36) - [0, size * r.uniform(0.18, 1.2), 0]
        kit.add([start, middle - side, middle + side, tip], [(0, 2, 1), (1, 2, 3)],
                green * r.uniform(0.72, 1.30), (0.4, 0))
        kit.c[-1][3] *= 0.54


def creepers(kit, at, size, a):
    """A pair of leafy stems hanging from the lip of the nearest cliffs."""
    out = np.array([math.cos(a), 0, math.sin(a)])
    side = np.array([-out[2], 0, out[0]])
    for sign, count in ((-1, 7), (1, 4)):
        # A thin ribbon carries the leaves from the bush down the face.
        root = np.array(at) + size * (side * sign * 0.24 + out * 0.37 + [0, 0.20, 0])
        half = size * 0.034 * side
        before = root
        for j in range(1, count + 1):
            step = size * (1 - j * 0.058)
            curl = side * 0.083 * math.sin(j * 1.5 + a)
            reach = out * (0.80 - 0.80 * math.exp(-j))
            point = root + size * (reach + curl - [0, j * 0.27, 0])
            green = np.array([0.065, 0.35, 0.12]) * (0.89 + 0.19 * math.cos(a + j * 2))
            kit.add([before - half, before + half, point - half, point + half],
                    [(0, 1, 2), (2, 1, 3)], green * 0.62, (0.4, 0))
            leaf = side * (-1 if j % 2 else 1) * step
            tip = point + leaf * 0.41 + out * 0.16 * step - [0, step * 0.42, 0]
            mid = point + (tip - point) * 0.37 + out * 0.07 * step
            edge = leaf * 0.14 + [0, step * 0.13, 0]
            kit.add([point, mid - edge, mid + edge, tip], [(0, 1, 2), (2, 1, 3)], green, (0.4, 0))
            kit.c[-1][2] *= 1.5
            before = point


def island(kit, r, x, z, width, top):
    stack(kit, r, x, z, width, top)
    # Behind the upper pool only the tops rise above the water.
    for i in range(2 if z >= 0 else 0):
        a = i * math.pi + r.uniform(-0.45, 0.45)
        summit = SEA + (top - SEA) * r.uniform(0.28, 0.80)
        stack(kit, r, x + math.cos(a) * width * 0.88, z + math.sin(a) * width * 0.70,
              width * r.uniform(0.29, 0.51), summit, 6)
    count = 6 if z >= 0 else 3
    for i in range(count):
        a = i * TAU / count + r.uniform(-0.22, 0.22)
        w = width * r.uniform(0.20, 0.30)
        at = [x + math.cos(a) * width * 0.79, top - w * 0.19, z + math.sin(a) * width * 0.64]
        if (x, z) == (42, 7) and i == 3:
            # Bring this thicket forward of the bulging east overhang.
            at[0] -= 1.15
        thicket(kit, r, at, w)
        if z >= 0 and x * math.cos(a) + z * math.sin(a) < -0.78 * math.hypot(x, z):
            creepers(kit, at, w, a)


def palm(kit, r, x, y, z, h, lean):
    s = np.linspace(0, 1, 5)
    path = np.column_stack((x + h * lean * s**1.55, y + h * s, z + 0.1 * h * s**2))
    tube(kit, path, h * (0.045 - s * 0.025), 5, WOOD, caps=False)
    kit.c[-1][0::2] *= 0.71
    # A folded ribbon per frond. Their tips catch the breeze, the stems stay planted.
    for i in range(9):
        a = TAU * i / 9 + r.uniform(-0.1, 0.1)
        direction = np.array([math.cos(a), 0, math.sin(a)])
        side = np.array([-direction[2], 0, direction[0]])
        width = h**0.66 * r.uniform(0.75, 1.07)
        lift = r.uniform(0.22, 0.45) + 0.4 * (i % 2)
        v, f, uv = [], [], []
        phase = r.uniform()
        for j, t in enumerate((0.0, 0.33, 0.72, 1.0)):
            centre = path[-1] + direction * (width * t)
            centre[1] += width * (lift * t - 0.79 * t**2.3)
            edge = width * (0.035, 0.25, 0.19, 0.009)[j]
            for k in (-1, 0, 1):
                v.append(centre + k * edge * side - [0, 0.46 * edge * abs(k), 0])
                uv.append([1 + t * t, phase])
            if j:
                for p in (j * 3, j * 3 + 1):
                    f.extend([(p - 3, p - 2, p), (p, p - 2, p + 1)])
        green = np.array([0.17, 0.51, 0.12]) * r.uniform(0.72, 1.16)
        kit.add(v, f, green, uv)
        kit.c[-1][1::3] *= 1.39
        # Leave notches in the sides of the frond. These smaller blades follow
        # the same phase as the midrib rather than floating off as it moves.
        for j in (1, 2):
            for sign in (-1, 1):
                outer = j * 3 + 1 + sign
                mid = (j + 1) * 3 + 1
                tip = v[outer] + direction * width * 0.24 + side * sign * width * 0.07 - [0, width * 0.14, 0]
                kit.add([v[outer], v[mid - 3], tip], [(0, 1, 2)], green * 0.72,
                        [uv[outer], uv[mid - 3], uv[mid]])


def moon_gate(kit):
    """Stone voussoirs with a smaller, inlaid arch around the opening."""
    for radius, thickness, depth, count in ((6.45, 1.8, 2.0, 17), (6.62, 0.48, 2.15, 29)):
        for i in range(count):
            key = i == count // 2
            a = math.pi * (i + 0.5) / count
            colour = (SHELL if i % 2 else (0.72, 0.53, 0.37)) if count == 17 else (JADE if i % 4 else GOLD)
            v = []
            for d in (-depth, depth):
                for offset in (-0.498, 0.498):
                    theta = a + math.pi * offset / count
                    for t in (-0.5, 0.5):
                        reach = radius + t * thickness * (1.4 if key else 1.0)
                        v.append([8.5 + math.cos(theta) * reach, -4.0 + math.sin(theta) * reach, 49 + d])
            quads = ((0, 2, 3, 1), (1, 3, 7, 5), (4, 5, 7, 6), (0, 4, 6, 2), (0, 1, 5, 4), (2, 6, 7, 3))
            kit.add(v, [tri for a, b, c, d in quads for tri in ((a, b, c), (a, c, d))], GOLD if key else colour)
    # The shell crest and a little hanging pearl catch the light against the opening.
    for i in range(-3, 4):
        a = i * 0.32
        at = np.array([8.5, 3.1, 46.6])
        roundel(kit, (0, 0.72, 0), (0.36, 1.35 - abs(i) * 0.11, 0.29), JADE if i % 2 else GOLD)
        kit.v[-1] = kit.v[-1] @ turn(roll=a).T + at
    roundel(kit, (8.5, 2.83, 46.3), (0.72, 0.72, 0.44), SHELL)
    roundel(kit, (8.5, 1.23, 46.76), (0.44, 0.53, 0.43), GOLD)


def cascade(kit, r, source, direction, width):
    """An arch of fluid tapering into ropes. The spray is painted at the foot."""
    source = np.array(source)
    t = np.linspace(0, 1, 10)
    path = source + np.outer(t**0.84, direction)
    path[:, 1] += 1.6 * t - (source[1] - SEA + 2) * t**2
    for shift, w in ((0, 1), (-0.8, 0.27), (0.77, 0.22)):
        offset = np.outer(t * t, [width * shift, 0, 0.17 * w])
        tube(kit, path + offset, width * w * (0.82 + 0.35 * t**3), 7,
             (0.26, 0.77, 0.79), (7, r.uniform()), caps=False, squash=0.66)
    for i in range(8):
        at = path[-1] + r.uniform([-1.7, 0.4, -1], [1.7, 0.82, 1]) * width
        roundel(kit, at, np.array([1.02, 0.57, 0.78]) * width, SPRAY, 6)


def fountain(kit, r):
    """An older, much larger cousin of the two ceramic frogs on the terraces."""
    shrine = Kit()
    drum(shrine, (0, -0.19, 0), 0.91, 0.22, SHELL)
    drum(shrine, (0, 0, 0), 0.88, 0.10, BLUE)
    drum(shrine, (0, 0.10, 0), 0.90, 0.07, GOLD)
    roundel(shrine, (0, 0.57, -0.05), (0.61, 0.51, 0.60), JADE, 13)
    roundel(shrine, (0, 0.50, 0.16), (0.44, 0.38, 0.47), SHELL, 12)
    roundel(shrine, (0, 0.88, 0.16), (0.67, 0.36, 0.52), JADE, 14)
    for side in (-1, 1):
        roundel(shrine, (0.37 * side, 1.18, 0.19), (0.26, 0.29, 0.26), JADE, 10)
        roundel(shrine, (0.37 * side, 1.20, 0.36), (0.17, 0.18, 0.12), GOLD)
        roundel(shrine, (0.37 * side, 1.20, 0.46), (0.066, 0.14, 0.058), BLUE)
        roundel(shrine, (0.52 * side, 0.80, 0.42), (0.13, 0.11, 0.10), GUAVA)
        roundel(shrine, (0.59 * side, 0.38, -0.05), (0.26, 0.23, 0.42), BLUE)
        roundel(shrine, (0.26 * side, 0.39, 0.46), (0.13, 0.24, 0.11), JADE)
        roundel(shrine, (0.27 * side, 0.20, 0.52), (0.20, 0.09, 0.22), JADE)
    rim = [(math.cos(a) * 0.245, 0.84 + math.sin(a) * 0.20, 0.66) for a in np.linspace(0, TAU + 0.10, 24)]
    tube(shrine, rim, 0.059, 9, GOLD, caps=False)
    centre = np.array([-21, 0.5, 37])
    yaw = turn(2.65)
    kit.merge(shrine, yaw * 4.65, centre)
    cascade(kit, r, centre + yaw @ [0, 3.91, 3.0], yaw @ [0, 0, 5.6], 0.81)


def skiff(kit, x, z, yaw, size, colour):
    boat = Kit()
    lathe(boat, [(0.68, -0.62), (0.95, 0.35), (1, 0.48), (1, 0.58), (0.93, 0.65), (0.02, 0.60)], 12,
          np.repeat([BLUE, BLUE, GOLD, GOLD, WOOD, WOOD], 12, axis=0))
    cap(boat, 12)
    hull = boat.v[-1]
    hull[:, 1] += 0.48 * hull[:, 0] ** 4
    hull[:, 0] *= 3.7
    tube(boat, [(0, 0.5, 0), (0, 6.1, 0)], [0.105, 0.064], 5, WOOD)
    for side in (-1, 1):
        # Curved canvas panels with cream seams and a pennant.
        h = 3.2 if side < 0 else 4.9
        tube(boat, [(side * 3.48, 0.97, 0), (0, 5.8, 0)], 0.019, 4, WOOD, caps=False)
        tube(boat, [(0, 1.0, 0), (side * 3.1, 1.22, 0)], 0.052, 4, WOOD, caps=False)
        for i in range(5):
            v = []
            for t in (i / 5, (i + 1) / 5):
                for q in (0, 0.5, 1):
                    v.append([side * (0.12 + q * 2.9 * (1 - t * 0.96)), 1.0 + t * h + 0.23 * q,
                              (1 - t) * math.sin(math.pi * q) * -0.65])
            paint = SHELL if i == 1 or side < 0 else colour
            boat.add(v, [(0, 3, 4), (0, 4, 1), (1, 4, 5), (1, 5, 2)], paint)
            boat.c[-1][1::3] *= 1.23
    for X in (-1.8, -0.74, 0.74, 1.8):
        roundel(boat, (X, 0.34, -0.95 + 0.04 * X * X), (0.11, 0.11, 0.072), SHELL, 6)
    boat.add([(0, 6.08, 0), (0, 5.6, 0), (-1.7, 5.72, 0.21)], [(0, 1, 2)], colour)
    v, f, c, _ = boat.arrays()
    kit.add((v * size) @ turn(yaw).T + [x, SEA, z], f, c, (3, x % 1))


def flock(kit, x, y, z):
    for i in range(5):
        at = np.array([x + i * 2.3, y + math.sin(i * 2.3), z + abs(i - 2) * 2])
        for side in (-1, 1):
            wing = np.array([(0, 0, 0), (0.4, 0.27, 0.05), (0.97, 0.18, -0.12),
                             (0.45, 0.17, -0.24), (0, -0.12, -0.27)])
            uv = np.column_stack((5 + wing[:, 0], np.full(5, i * 0.17)))
            kit.add(wing * [side, 1, 1] + at, [(0, 1, 3), (1, 2, 3), (0, 3, 4)], SPRAY, uv)


def ridges(kit, r, radius, tint):
    """Two overlapping washes of blue hills, sunk well below both shorelines."""
    n = 384
    angles = np.linspace(0, TAU, n, endpoint=False)
    summit = np.zeros(n)
    for i in range(37):
        centre = (i + r.uniform(-0.32, 0.32)) * TAU / 37
        width = r.uniform(0.05, 0.18)
        rise = r.uniform(0.03, 0.20)
        arc = np.abs(angles - centre)
        mountain = rise * np.exp(-(np.minimum(arc, TAU - arc) / width) ** 2)
        summit = np.maximum(summit, mountain)
    summit *= 0.59 + 0.41 * np.abs(np.sin(angles * 2))
    summit = 0.5 * summit + 0.25 * (np.roll(summit, 1) + np.roll(summit, -1))
    summit += np.sin(angles * 47) * 0.006 + r.uniform(-0.003, 0.003, n)
    v, c, f = [], [], []
    for i, a in enumerate(angles):
        distance = radius * (0.98 + math.sin(a * 11) * 0.03)
        light = np.clip(0.85 + (summit[i] - summit[i - 1]) * 8, 0.57, 1.0)
        for height, shade in ((-14, 0.11), (summit[i] * radius * 0.35, 0.66), (summit[i] * radius, light)):
            v.append([distance * math.sin(a), height, distance * math.cos(a)])
            c.append(np.array(tint) * shade + np.array([0.67, 0.80, 0.80]) * (1 - shade))
        a0, b = 3 * i, 3 * ((i + 1) % n)
        f.extend([(a0, b, b + 1), (a0, b + 1, a0 + 1), (a0 + 1, b + 1, b + 2), (a0 + 1, b + 2, a0 + 2)])
    kit.add(v, f, c, (9, 0))


def bay(kit):
    """Paint the reef, island shadows and the milky wakes into a coarse grid."""
    xs = np.r_[[-180, -95, -63], np.arange(-50, 52, 2), [63, 95, 180]]
    zs = np.r_[[-180, -88, -44, -16, 0], np.arange(5, 63, 2), [72, 92, 180]]
    x, z = [a.ravel() for a in np.meshgrid(xs, zs)]
    radial = np.hypot(x, z)
    sea = np.column_stack((x, np.full(len(x), SEA), z))
    shadow = np.zeros_like(x, dtype=float)
    reef = np.zeros_like(shadow)
    foam = np.zeros_like(shadow)
    for px, pz, w, top in ISLES:
        coast = np.hypot(x - px, (z - pz) * 1.2) - w
        reef = np.maximum(reef, np.exp(-0.037 * (coast - 2.8) ** 2))
        foam = np.maximum(foam, smooth(2.44, -0.5, coast))
        # The slope of the sun gives a long cool shadow off the high headlands.
        run = top - SEA
        t = np.clip(((x - px) * 0.87 + (z - pz) * 0.37) / run, 0, 1)
        shade = np.hypot(x - px - run * t * 0.87, (z - pz - run * t * 0.37) * 1.24)
        shadow = np.maximum(shadow, smooth(1.38, 0.70, shade / w))
    for px, pz, yaw, size, _ in SKIFFS:
        arm = (x - px) * math.cos(yaw) - (z - pz) * math.sin(yaw)
        side = (z - pz) * math.cos(yaw) + (x - px) * math.sin(yaw)
        below = np.hypot(arm * 0.24, side * 0.63) / size
        shadow = np.maximum(shadow, smooth(1.49, 0.60, below))
        foam = np.maximum(foam, smooth(1.42, 0.25, below) * 0.99)
    colours = np.array([0.026, 0.32, 0.42]) + reef[:, None] * [0.054, 0.36, 0.17]
    colours *= 1 - shadow[:, None] * [0.72, 0.61, 0.38]
    haze = smooth(32, 113, radial)[:, None]
    colours = colours * (1 - haze) + np.array([0.57, 0.76, 0.80]) * haze
    faces = []
    w = len(xs)
    for row in range(len(zs) - 1):
        for i in range(w - 1):
            a = row * w + i
            faces.extend([(a, a + w, a + 1), (a + 1, a + w, a + w + 1)])
    kit.add(sea, faces, colours, np.column_stack((np.full(len(x), 10), 1 - foam)))


def painted(scenery):
    """Only a few short rays at each vertex. No image bake or runtime shadows."""
    from mathutils import Vector

    tree = tree_of([scenery])
    v, f, c, uv = scenery.arrays()
    n = vertex_normals(v, f)
    sun = np.array([-0.69, 0.67, -0.29])
    direct = n @ sun
    # Sails and broad leaves catch the sun from either side.
    thin = (uv[:, 0] > 0.35) & (uv[:, 0] < 4.5)
    direct[thin] = np.abs(direct[thin]) * 0.76 + 0.25
    sky = ambient(v, n, tree, rays=6, reach=3.4)
    for i in np.flatnonzero(direct > 0):
        if tree.ray_cast(Vector(v[i] + sun * 0.10), Vector(sun), 30.0)[0] is not None:
            direct[i] *= 0.33
    key = np.maximum(direct, 0)[:, None]
    light = (0.42 + sky[:, None] * 0.58) * [0.25, 0.40, 0.57] + key * [1.29, 0.94, 0.61]
    # Broad glaze on the statue, arch and carved blocks.
    half = sun - v / np.linalg.norm(v, axis=1, keepdims=True)
    shine = np.maximum(0, np.sum(n * half, axis=1) / np.linalg.norm(half, axis=1)) ** 18
    c[uv[:, 0] < 0.1] += shine[uv[:, 0] < 0.1, None] * 0.28
    c[uv[:, 0] < 5] *= light[uv[:, 0] < 5]
    kit = Kit()
    kit.add(v, f, c, uv)
    return kit


def build():
    scenery, r = Kit(), rng(271)
    for place in ISLES:
        island(scenery, r, *place)
    moon_gate(scenery)
    fountain(scenery, r)
    cascade(scenery, r, (35.5, 5.0, 17.4), (-4.3, 0, 5.1), 1.16)
    cascade(scenery, r, (-37.3, 7.8, 12.9), (6.9, 0, 8.4), 0.88)
    for x, z, w, y in (ISLES[i] for i in (0, 2, 6, 7, 8, 10, 12, 14, 15, 16, 23)):
        for sign in (-1, 1):
            px, pz = x + w * 0.26 * sign, z - w * 0.2
            h, lean = r.uniform(4.2, 7.8), sign * r.uniform(0.19, 0.48)
            if (x, z) == (-28, 41) and sign == 1:
                # Keep the canopy clear of the frog's eyes from the court.
                px, pz, lean = -27.92, 36.9, -0.10
            palm(scenery, r, px, y - 0.45, pz, h, lean)
    for boat in SKIFFS:
        skiff(scenery, *boat)
    flock(scenery, -8, 5.5, 57)
    flock(scenery, 29, 10, 46)

    kit = painted(scenery)
    ridges(kit, rng(981), 150, (0.49, 0.65, 0.71))
    ridges(kit, rng(668), 95, (0.19, 0.42, 0.51))
    bay(kit)
    return kit


def main():
    import bpy

    bpy.ops.wm.read_factory_settings(use_empty=True)
    art = build()
    v, f, c, uv = art.arrays()
    assert len(f) <= 35000 and np.isfinite(np.hstack((v, c, uv))).all()
    assert np.linalg.norm(v[v[:, 1] > SEA][:, ::2], axis=1).min() > 23
    print("Lagoon:", len(f), "triangles,", len(v), "points")
    out = os.path.join(sys.argv[sys.argv.index("--") + 1], "meshes")
    os.makedirs(out, exist_ok=True)
    export(os.path.join(out, "lagoon.glb"), [to_object("Lagoon", art, 180, False)])


if __name__ == "__main__":
    main()
