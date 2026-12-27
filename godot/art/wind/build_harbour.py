"""The Galesail mail route. Rebuild just the distant scenery, leaving gale.glb alone.
blender -b --factory-startup --threads 2 -P godot/art/wind/build_harbour.py

One surface each for the port, the lower cloud banks and the flying post boat.
Distances are metres. Bearings run from the old shared camera (+Z) towards +X.
"""
import math
import sys
from pathlib import Path

import numpy as np

sys.dont_write_bytecode = True
HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE.parent / "arena"))
from kit import Kit, TAU, export, fbm, lathe, rng, to_object, triangle_normals, tube, turn


def dye(hex_code):
    c = np.array(list(bytes.fromhex(hex_code))) / 255
    return np.where(c <= 0.04045, c / 12.92, ((c + 0.055) / 1.055) ** 2.4)


CREAM, COTTON, NAVY, TEAL = map(dye, ("fff0cb", "fff8ef", "25385c", "269d9e"))
RED, ROOF, GOLD, WOOD = map(dye, ("ee5340", "4368a9", "ffbb38", "a66545"))
PINE, LIME = map(dye, ("287462", "78aa69"))


def polar(bearing, radius, height):
    a = math.radians(bearing)
    return np.array([math.sin(a) * radius, height, math.cos(a) * radius])


def box(kit, at, size, colour, spin=0):
    """Tiny gables, windows, piers and sills seen from at least 30 m away."""
    points = np.array([(x, y, z) for x in (-1, 1) for y in (-1, 1) for z in (-1, 1)])
    corners = ((0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3))
    tris = [f for a, b, c, d in corners for f in ((a, b, c), (a, c, d))]
    kit.add((points * size * 0.5) @ turn(roll=spin).T + at, tris, colour)


def stack(kit, at, rings, colour, steps=10, scale=(1, 1, 1)):
    lathe(kit, rings, steps, colour)
    kit.v[-1] = kit.v[-1] * scale + at


def strand(kit, path, radius, colour):
    tube(kit, path, radius, 4, colour, caps=False)


def sheet(kit, points, faces, colour, uv=(0, 0)):
    """Keep the front and back separate so each side gets a clean normal."""
    kit.add(points, faces, colour, uv)
    kit.add(points, [face[::-1] for face in faces], colour, uv)


def weave(kit, rows, colours):
    """Connect the rows of a painted mesh, closing the last column onto the first."""
    n = len(rows[0])
    faces = []
    for row in range(len(rows) - 1):
        for i in range(n):
            a, b = row * n + i, row * n + (i + 1) % n
            c, d = b + n, a + n
            faces += [(a, c, b), (a, d, c)] if (row + i) % 2 else [(a, d, b), (b, d, c)]
    kit.add(np.vstack(rows), faces, np.vstack(colours))


def mountains(kit):
    """Asymmetric snow lines and folded spurs, with passes open to the cloud sea."""
    ridge = [
        (0, 3), (13, 16), (23, 12), (37, 27), (44, 17), (50, 21), (60, 6),
        (65, 12), (78, 33), (86, 16), (96, 20), (110, -5), (120, 8),
        (134, 24), (143, 15), (154, 18), (169, -4), (180, 10), (195, 21),
        (209, 9), (214, 13), (237, 2), (253, 22), (258, 16), (271, 29),
        (283, 4), (293, -2), (303, 16), (319, 7), (331, 24), (342, 16),
        (346, 20), (360, 3),
    ]
    r = rng(705)
    n = 192
    angle = np.linspace(0, TAU, n, endpoint=False)
    reach = 132 + 8 * np.sin(3 * angle) + 6 * np.cos(5 * angle + 0.4) + r.uniform(-4, 4, n)
    peak = np.interp(np.degrees(angle), *zip(*ridge)) + r.uniform(-1.8, 1.8, n)
    snow = np.clip((peak - 11) / 16, 0.0, 1.0)
    rows, paints = [], []
    for step, (inset, fraction, pigment) in enumerate([
        (38, 0, "9caecc"), (24, 0.38, "819bc9"), (12, 0.68, "7a9cbf"),
        (9, 0.79, "a2bfdb"), (0, 1, "b9cee0"),
    ]):
        a = angle + math.sin(step) * 0.018
        radius = reach - inset + r.uniform(-3, 3, n)
        height = -12 + (peak + 12) * fraction
        if 0 < step < 4:
            height += r.uniform(-1.6, 1.6, n)
        rows.append(np.stack([np.sin(a) * radius, height, np.cos(a) * radius], -1))
        cap = snow * (0.98 if step == 4 else 0.76 * (step == 3))
        paints.append(dye(pigment) + (dye("fffdf3") - dye(pigment)) * cap[:, None])
    weave(kit, rows, paints)


def rock(kit, width, seed, length=0.78):
    """A turf cap over broken ledges. Make a different silhouette at each crossing."""
    r = rng(seed)
    n = 14 if width >= 4 else 9
    a = (np.arange(n) + r.uniform(-0.11, 0.11, n)) * TAU / n
    outline = np.stack([np.cos(a), np.zeros(n), np.sin(a) * length], -1)
    outline *= r.uniform(0.87, 1.09, (n, 1))
    skew = np.array([r.uniform(-0.38, 0.38), 0, r.uniform(-0.36, 0.36)])
    depth = r.uniform(0.74, 1.11)
    shoulder = r.uniform(0.62, 0.88)
    spine = r.uniform(0.23, 0.46)
    rows, paints = [], []
    for y, radius, rumple, colour in [
        (-1.69, 0, 0, "6b738a"), (-1.51, 0.14, 0.08, "787982"),
        (-1.16, spine, 0.10, "a8a9aa"), (-1.08, spine * 0.88, 0.06, "545973"),
        (-0.86, shoulder * 0.76, 0.13, "a5998c"), (-0.69, shoulder, 0.1, "c4ae97"),
        (-0.54, 0.66, 0.07, "626577"), (-0.37, 0.91, 0.1, "a49886"),
        (-0.16, 1, 0.05, "e7c79b"), (-0.10, 0.98, 0.021, "867962"),
        (-0.061, 1, 0.012, "648952"), (-0.016, 0.97, 0.012, "a4c36c"),
        (0, 0.78, 0, "afca6e"), (0, 0, 0, "6e8655"),
    ]:
        pos = outline * radius + [0, y * depth, 0] + skew * y * y * 0.31
        rows.append(width * (pos + r.uniform(-rumple, rumple, pos.shape)))
        paints.append(dye(colour) * r.uniform(0.72, 1.18, (n, 1)))
    weave(kit, rows, paints)
    # Set broken blocks into the ledges. Taper the chipped underside of each block.
    for j in range(n // 2 + 1):
        ledge = (2, 5, 7, 8)[j % 4]
        at = rows[ledge][r.integers(n)] * [0.91, 1, 0.91]
        scale = width * r.uniform(0.115, 0.18)
        box(kit, (0, 0, 0), (2.1, 1.16, 1.88), dye("bbae9c") * r.uniform(0.67, 1.07))
        points = kit.v[-1]
        bottom = points[:, 1] < 0
        points[bottom] *= [0.63, 1.4, 0.62]
        kit.c[-1][bottom] *= 0.62
        points += r.uniform(-0.28, 0.28, points.shape)
        tilt = turn(r.uniform(0, TAU), r.uniform(-0.31, 0.31), r.uniform(-0.47, 0.47))
        kit.v[-1] = points @ tilt.T * scale + at


def trees(kit, places, seed):
    r = rng(seed)
    for x, z, h in places:
        shade = PINE * r.uniform(0.66, 1.34)
        lean = r.uniform(-0.12, 0.12)
        for width, base, top in [(0.26, -0.04, 0.58), (0.23, 0.23, 0.83), (0.16, 0.5, 1.0)]:
            stack(kit, (x + lean * h * base, 0, z), [(width, base), (0, top)], shade, 6, (h, h, h))
            kit.c[-1][:6] *= 0.88 + base * 0.52
            kit.c[-1][6:] += LIME * top * 0.91


def cottage(kit, x, z, size, roof, yaw=0.0):
    hut = Kit()
    box(hut, (0, 0.46, 0), (1.14, 1.0, 1), COTTON)
    hut.c[-1][hut.v[-1][:, 1] > 0.7] *= 0.68
    for sign in (-1, 1):
        # Gable ends and low rolled eaves.
        hut.add([(-0.57, 0.92, sign * 0.5), (0.57, 0.92, sign * 0.5), (0, 1.53, sign * 0.5)],
                [(0, 1, 2) if sign > 0 else (0, 2, 1)], CREAM)
        box(hut, (sign * 0.34, 1.23, 0), (1.0, 0.14, 1.22), roof, -sign * 0.74)
    box(hut, (0.31, 1.39, -0.18), (0.19, 0.76, 0.19), WOOD)
    box(hut, (-0.2, 0.32, 0.51), (0.29, 0.65, 0.06), NAVY)
    box(hut, (0.24, 0.59, 0.51), (0.28, 0.31, 0.06), TEAL)
    hut.c[-1][hut.v[-1][:, 1] < 0.5] *= 0.31
    if size >= 1.3:
        box(hut, (0.24, 0.41, 0.52), (0.42, 0.09, 0.17), WOOD)
        box(hut, (-0.2, 0.04, 0.62), (0.48, 0.12, 0.28), WOOD)
        box(hut, (0, 1.1, 0.51), (0.18, 0.18, 0.04), ROOF, math.pi / 4)
    kit.merge(hut, turn(yaw) * size, (x, 0, z))


def pennant(kit, at, width, colour):
    at = np.array(at)
    strand(kit, [at, at + [0, width, 0]], width * 0.037, NAVY)
    sheet(kit, at + width * np.array([(0, 1, 0), (1.24, 0.91, 0.12), (0, 0.47, 0)]),
          [(0, 1, 2)], colour, [(0, 0), (0.19, 0), (0, 0)])


def beacon(kit):
    """A striped signal tower with a brass gallery and a little glass lantern."""
    tower = Kit()
    for i in range(5):
        step = i * 1.11
        radius = 1.36 - i * 0.106
        stack(tower, (0, step, 0), [(radius, 0), (radius - 0.106, 1.11)], COTTON if i % 2 == 0 else RED, 14)
    stack(tower, (0, 0, 0), [(0.86, 5.42), (1.23, 5.65), (1.23, 5.85), (0, 5.85)], NAVY, 14)
    stack(tower, (0, 0, 0), [(0.72, 5.85), (0.72, 6.88)], GOLD, 10)
    tower.uv[-1][:, 0] = -1  # A slow amber glint behind the gallery.
    for i in range(6):
        a = i * TAU / 6
        tube(tower, [polar(math.degrees(a), 0.72, y) for y in (5.83, 6.9)], 0.067, 4, NAVY, caps=False)
    stack(tower, (0, 0, 0), [(1.03, 6.84), (0.94, 7.07), (0, 7.83)], ROOF, 12)
    stack(tower, (0, 0, 0), [(1.19, 6.21), (1.19, 6.28), (1.11, 6.28)], GOLD, 14)
    for i in range(10):
        tube(tower, [polar(i * 36, 1.15, y) for y in (5.82, 6.24)], 0.034, 4, WOOD, caps=False)
    box(tower, (0, 0.61, 1.3), (0.66, 1.26, 0.16), NAVY)
    box(tower, (0, 1.27, 1.3), (0.92, 0.12, 0.58), ROOF)
    box(tower, (0, 0.08, 1.34), (1.02, 0.18, 0.81), WOOD)
    for y in (2.8, 4.95):
        box(tower, (0, y, 1.35 - y * 0.095), (0.42, 0.56, 0.18), TEAL)
        tower.c[-1][tower.v[-1][:, 1] < y] *= 0.24
        box(tower, (0, y - 0.31, 1.39 - y * 0.095), (0.62, 0.12, 0.21), WOOD)
    pennant(tower, (0, 7.55, 0), 1.46, RED)
    kit.merge(tower, at=(0.6, 0, 0))


def dock(kit, at, end):
    """A slung footbridge, with the same bright bunting as the playing islands."""
    along = end - at
    side = np.cross(along, (0, 1, 0))
    side /= np.linalg.norm(side)
    points = np.linspace(0, 1, 17)
    walk = at + np.outer(points, along) + np.outer(np.sin(points * math.pi), [0, -1.05, 0])
    sheet(kit, [p + sign * side * 0.55 for p in walk for sign in (-1, 1)],
          [f for i in range(0, 32, 2) for f in [(i, i + 1, i + 3), (i, i + 3, i + 2)]], WOOD)
    for sign in (-1, 1):
        edge = walk + sign * side * 0.5
        for i in range(0, 17, 4):
            strand(kit, [edge[i] + [0, -0.45, 0], edge[i] + [0, 1.45, 0]], 0.079, WOOD)
        strand(kit, edge + [0, 1.15, 0], 0.058, CREAM)
        strand(kit, edge, 0.105, NAVY)
    for i in range(1, 16, 2):
        a, b = walk[i], walk[i + 1]
        sheet(kit, [a, b, (a + b) / 2 - [0, 0.81, 0]], [(0, 1, 2)], (RED, GOLD, CREAM)[i % 3])


def balloon(kit, foot, size, cloth):
    """A moored passenger basket. Pinch the seams where the canvas gores meet."""
    air = Kit()
    profile = [(0.33, 1.25), (0.6, 1.6), (1.47, 2.8), (1.73, 3.55),
               (1.64, 4.34), (1.22, 4.97), (0.62, 5.32), (0, 5.42)]
    n = 32
    stack(air, (0, 0, 0), profile, cloth, n)
    # Separate the panels at the seam so the silk stripes have crisp edges.
    v, f, _, _ = air.arrays()
    v[::2] *= [0.971, 1.0, 0.971]
    air = Kit()
    for i in range(8):
        first = f[:, 0] % n
        strip = f[(first >= 4 * i) & (first < 4 * (i + 1))]
        air.add(v, strip, cloth if i % 2 == 0 else CREAM)
    stack(air, (0, 0, 0), [(0.31, 1.13), (0.45, 1.4)], GOLD)
    stack(air, (0, 0, 0), [(0, -0.36), (0.35, -0.35), (0.45, 0.1), (0, 0.1)], WOOD, 8)
    stack(air, (0, 0, 0), [(0.45, 0.01), (0.46, 0.11)], GOLD, 8)
    for side in range(4):
        strand(air, [polar(side * 90, 0.38, 0), polar(side * 90, 0.54, 1.6)], 0.03, NAVY)
    strand(air, [(0, -0.35, 0), (-0.19, -1.72, 0), (-0.46, -3.6, 0)], 0.036, WOOD)
    kit.merge(air, turn(0.24) * size, foot + np.array([0.45, 3.6, -0.11]) * size)


def harbour():
    coast = Kit()
    mountains(coast)

    def moor(island, bearing, distance, height):
        coast.merge(island, turn(math.radians(bearing) + math.pi), polar(bearing, distance, height))

    # A beacon on one side of the channel and a low green stepping stone on the other.
    light = Kit()
    rock(light, 5.35, 37)
    beacon(light)
    cottage(light, -1.96, 0.55, 1.4, ROOF, -0.3)
    cottage(light, 2.14, 1.28, 1.05, RED, 0.31)
    trees(light, [(-3.4, -0.5, 2.2), (-2.9, 1.1, 1.45), (-0.9, -2.3, 3.0),
                  (2.6, -1.1, 2.7), (3.54, 0, 1.7), (2.94, 1.18, 1.1)], 78)
    moor(light, -22, 44, 1.26)

    # Two stations linked by a little suspended walkway, crossing the view at a slant.
    town = Kit()
    rock(town, 6.2, 78)
    cottage(town, 0.68, -0.67, 2.8, ROOF, -0.18)
    cottage(town, -1.4, 1.55, 1.58, RED, -0.29)
    cottage(town, -3.3, 0.15, 1.39, TEAL, 0.25)
    cottage(town, 2.88, 1.4, 1.34, RED, 0.19)
    trees(town, [(-4.44, -0.9, 1.89), (-2.37, -1.42, 3.7), (3, -1.1, 2.46),
                 (2.67, -2, 3.64), (1.41, 1.87, 1.9), (4.24, 1.02, 2.69)], 113)
    strand(town, [(-1.71, 0, -0.49), (-1.71, 3.89, -0.49)], 0.075, WOOD)
    pennant(town, (-1.71, 3.88, -0.49), 1.62, RED)
    moor(town, 39, 45, 0.82)
    halt = Kit()
    rock(halt, 3.19, 31)
    cottage(halt, -0.34, 0.21, 1.54, RED, 0.41)
    trees(halt, [(-1.36, -0.8, 2.4), (1.28, -0.48, 1.7), (-1.8, 0.41, 1.05)], 17)
    moor(halt, 62, 50, 1.0)
    a, b = polar(39, 45, 0.82), polar(62, 50, 1.0)
    across = (b - a) / np.linalg.norm(b - a)
    dock(coast, a + across * 4.56, b - across * 2.4)

    # Balloon moorings. Smaller, lower perches break up the silhouette on the way round.
    for bearing, distance, height, radius, cloth, roof in [
        (-62, 48, 0.8, 5.3, RED, ROOF), (-102, 43, -0.55, 3.86, TEAL, ROOF), (94, 45, 0.46, 4.6, GOLD, TEAL),
    ]:
        port = Kit()
        rock(port, radius, int(bearing + 144))
        cottage(port, -radius * 0.33, 0.12, radius * 0.34, roof, -0.32)
        trees(port, [(-radius * 0.62, -0.22, 1.78), (-0.87, -1.18, 2.22), (0.31, 1.32, 1.12)], 871)
        balloon(port, np.array([radius * 0.31, 0, -0.37]), radius * 0.25, cloth)
        moor(port, bearing, distance, height)
    r = rng(212)
    for i, (bearing, distance, height, radius) in enumerate([
        (11, 39, -2.2, 2.8), (-41, 38, -2.98, 2.52), (-80, 37, -2.44, 2.08), (75, 38, -1.9, 2.43),
        (-7, 85, 2.5, 5.7), (-46, 91, 3.51, 8.1), (18, 78, 1.47, 6.8), (104, 80, 4.4, 7.3),
        (-117, 85, 4.0, 5.6), (71, 89, 3.8, 7.3), (-94, 76, 1.4, 5.0),
    ]):
        island = Kit()
        rock(island, radius, 482 + i)
        grove = []
        for a in r.uniform(0, TAU, int(radius) + 2):
            x, z = np.cos(a) * radius * 0.6, np.sin(a) * radius * 0.48
            grove.append((x, z, r.uniform(0.32, 0.74) * radius))
        trees(island, grove, 46 + i)
        if i in (5, 7, 9):
            cottage(island, 1.1, -0.65, 2.41, ROOF, 0.3)
            cottage(island, -0.62, 1.33, 1.9, RED, -0.31)
        moor(island, bearing, distance, height)
    return coast


def billow(r, width, height, close):
    """Fit one cottony skin over overlapping ellipsoids. At each slice along X,
    take the outermost hit in each direction. No intersecting rims or hidden faces.
    """
    n, slices = (13, 22) if close else (10, 18)
    angle = np.arange(n) * TAU / n
    x = -np.cos(np.linspace(0, math.pi, slices))[:, None]
    y, z = np.sin(angle), np.cos(angle)
    radius = 0.42 * np.sqrt(1.0 - x*x) * np.ones(n)
    for i in range(12):
        cx = (i % 6 - 2.5) * 0.28 + r.uniform(-0.07, 0.07)
        rx = min(1.0 - abs(cx), r.uniform(0.22, 0.33))
        size = r.uniform(0.34, 0.74) * (1.0 - abs(cx) * 0.54)
        roll = r.uniform(0.58, 2.46) if i < 6 else r.uniform(2.65, 4.07)
        cy, cz = np.sin(roll) * size * 0.64, np.cos(roll) * size * 0.73
        along = cy * y + cz * z
        d = along**2 + size**2 * (1.0 - ((x - cx) / rx)**2) - cy**2 - cz**2
        hit = np.where(d > 0.0, along + np.sqrt(np.maximum(0, d)), 0.0)
        radius = np.maximum(radius, hit)
    radius[1:-1] = radius[1:-1] * 0.72 + (radius[:-2] + radius[2:]) * 0.14
    radius[[0, -1]] = 0.0
    rows = np.stack([np.broadcast_to(x, radius.shape), y * radius, z * radius], -1)
    rows[:, :, 1:] *= 1.0 + fbm(rows, 3.5, 2, 47)[:, :, None] * 0.105
    rows *= [width, height, width * 0.43]
    cloud = Kit()
    weave(cloud, rows, np.broadcast_to(COTTON, rows.shape))
    return cloud


def banks():
    """Low billows under the new islands. They share the original cumulus shader."""
    out = Kit()
    r = rng(863)
    for bearing, distance, width, height in [
        (8, 28, 7, 3.8), (-26, 32, 6, 3.1), (53, 33, 7, 3.8), (-67, 35, 9, 4.0),
        (-42, 49, 13, 6.6), (-88, 54, 14, 7.6), (24, 49, 12, 5.2), (79, 50, 12, 6.3),
        (-14, 78, 19, 7.9), (52, 78, 17, 8.9), (-63, 87, 18, 10.7), (100, 87, 21, 11.6),
    ]:
        cloud = billow(r, width, height, distance < 40)
        out.merge(cloud, turn(math.radians(bearing)), polar(bearing, distance, -7.91))
    return out


def courier():
    """The flying fish on the wind vane has a day job delivering letters.

    The +X nose follows the tangent of the route. The fins are folded canvas,
    with free corners marked in UV.x to trail behind the moving envelope.
    """
    boat = Kit()
    orange = dye("f87731")
    sky = dye("4bd3cf")
    # Plump stitched panels, two brass collars and a creamy underside.
    profile = [
        (-6.23, 0.43), (-5.86, 0.68), (-5.12, 1.04), (-4.24, 1.54), (-3.62, 1.83),
        (-3.31, 1.96), (-1.90, 2.40), (-0.67, 2.61), (0.74, 2.65), (1.76, 2.55),
        (2.08, 2.49), (2.76, 2.32), (3.77, 1.95), (4.61, 1.45), (5.21, 0.86), (5.51, 0),
    ]
    a = np.arange(24) * TAU / 24
    section = np.stack([np.zeros_like(a), np.sin(a), 0.92 * np.cos(a)], -1)
    section[::2] *= 0.982
    fabric = np.where((section[:, 1:2] > -0.35), TEAL, CREAM)
    fabric = np.where((section[:, 1:2] >= 0.48), sky, fabric)
    fabric[::2] *= 0.89
    for start, last, paint in [(0, 1, GOLD), (1, 4, fabric), (4, 5, GOLD), (5, 9, fabric),
                               (9, 10, GOLD), (10, 15, fabric)]:
        rows = [section * radius + [x, 0, 0] for x, radius in profile[start:last+1]]
        weave(boat, rows, [np.broadcast_to(paint, section.shape)] * len(rows))

    def fin(rim, fold, cloth, wave):
        points = rim + [fold]
        n = len(rim)
        faces = [(i, (i + 1) % n, n) for i in range(n)]
        sheet(boat, points, faces, [cloth] * n + [GOLD], [(w, 0) for w in wave])

    smile = [(4.18, -0.28, 1.58), (4.34, -0.52, 1.43), (4.68, -0.55, 1.19),
             (5.0, -0.49, 0.90), (5.23, -0.37, 0.68), (5.39, -0.26, 0.24), (5.44, -0.22, 0)]
    tube(boat, smile + [(x, y, -z) for x, y, z in smile[-2::-1]], 0.094, 5, NAVY)
    # The tail fans gently in the slipstream. Give the trailing edge a fork.
    for s in (-1, 1):
        fin([(-5.94, 0, 0), (-6.34, s * 1.21, 0), (-7.47, s * 2.16, 0),
             (-9.26, s * 2.47, 0), (-8.83, s * 1.19, 0), (-7.48, 0, 0)],
            (-7.53, s * 1.24, -0.39), orange, [0, 0.12, 0.36, 0.88, 0.7, 0.45, 0.35])
        fin([(0.16, 0.29, s * 2.22), (-1.16, 0.35, s * 2.17), (-2.42, 0, s * 2.61),
             (-3.03, -0.54, s * 3.83), (-1.62, -0.83, s * 3.43), (-0.57, -0.67, s * 2.52)],
            (-1.28, -0.2, s * 3.03), GOLD, [0, 0, 0.04, 0.14, 0.07, 0, 0.03])
    fin([(-3.48, 1.58, 0), (-3.7, 3.35, 0), (-2.96, 3.54, 0),
         (-1.55, 3.20, 0), (-0.36, 2.4, 0)], (-2.4, 2.62, -0.3), orange, [0, 0.31, 0.15, 0.10, 0, 0])

    for s in (-1, 1):
        # One round porthole eye on either side, with a bright catchlight.
        eye = np.array([3.52, 0.38, s * 1.82])
        normal = np.array([0.39, 0.16, s * 0.91])
        tube(boat, [eye - normal * 0.13, eye + normal * 0.12], 0.56, 14, CREAM)
        tube(boat, [eye + normal * 0.11, eye + normal * 0.18], 0.41, 14, NAVY)
        dot = eye + normal * 0.18 + [0.13, 0.13, -s * 0.08]
        tube(boat, [dot, dot + normal * 0.08], 0.13, 7, COTTON)
        for x, y, z, endpoint in [(-3.46, -0.87, 1.59, -2.64), (1.88, -1.31, 1.97, 1.83)]:
            strand(boat, [(x, y, s * z), (endpoint, -3.84, s * 0.75)], 0.065, NAVY)

    # A little post barge slung from the collars, with a sealed letter on the cabin.
    stack(boat, (-0.36, -4.04, 0), [(0, -1.18), (0.48, -1.11), (0.89, -0.66), (1, 0)], RED, 12, (3.5, 1, 1.25))
    stack(boat, (-0.36, -4.04, 0), [(1.02, -0.12), (1.03, 0.12), (0, 0.12)], GOLD, 12, (3.5, 1, 1.25))
    box(boat, (-0.33, -3.48, 0), (3.62, 0.97, 1.63), ROOF)
    box(boat, (-0.33, -3.03, 0), (4, 0.18, 1.87), NAVY)
    for s in (-1, 1):
        box(boat, (-0.33, -3.57, 0.9 * s), (2.16, 1.24, 0.12), COTTON)
        strand(boat, [(-1.41, -2.99, s), (-0.33, -3.77, s), (0.75, -2.99, s)], 0.11, RED)
    return boat


def ready(kit):
    """Drop collapsed triangles at the poles and any unused panel vertices."""
    v, f, c, uv = kit.arrays()
    f = f[np.linalg.norm(triangle_normals(v, f), axis=1) > 1.0e-7]
    ids, remap = np.unique(f.reshape(-1), return_inverse=True)
    out = Kit()
    out.add(v[ids], remap.reshape(-1, 3), c[ids], uv[ids])
    return out


def main():
    pieces = {"harbour": ready(harbour()), "banks": ready(banks()), "courier": ready(courier())}
    for name, kit in pieces.items():
        v, f, c, uv = kit.arrays()
        radius = np.linalg.norm(v[:, [0, 2]], axis=1)
        assert all(np.isfinite(a).all() for a in (v, c, uv))
        if name == "harbour":
            assert radius.min() > 35 and (np.abs(radius - 61) > 6).all(), "Keep the flight path clear"
        if name == "banks":
            assert radius.min() > 24 and v[radius < 38, 1].max() < -3, "Keep the playing islands clear"
        print(f"{name}: {len(f)} triangles, {len(v)} vertices, radius {radius.min():.1f}..{radius.max():.1f}")
    if "--check" in sys.argv:
        return
    import bpy

    bpy.ops.wm.read_factory_settings(use_empty=True)
    sharp = {"banks": 180, "harbour": 33, "courier": 43}
    objects = [to_object(name, kit, sharp[name], False) for name, kit in pieces.items()]
    export(str(HERE.parents[1] / "levels/wind/harbour.glb"), objects)


if __name__ == "__main__":
    main()
