"""The night shift at Starfall Observatory.

Run with: blender -b --factory-startup --threads 2 -P godot/art/gravity/build_skyline.py
Or: python -B godot/art/gravity/build_skyline.py --check

Builds only star_skyline.glb, separate from the playing floor, its planets and its clock.
Three painted surfaces. The moon and the stargazer move in star_skyline.gdshader.
"""
import math
import sys
from pathlib import Path

import numpy as np

sys.dont_write_bytecode = True
HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE.parent / "arena"))
from kit import Kit, TAU, export, fbm, lathe, rng, to_object, triangle_normals, tube, turn


def dye(colour):
    c = np.asarray(list(bytes.fromhex(colour))) / 255.0
    return np.where(c <= 0.04045, c / 12.92, ((c + 0.055) / 1.055) ** 2.4)


# Linear vertex colours. UV.x selects a finish and UV.y marks animation or shadow groups.
PAINT, BRASS, LAMP, WORLD, MOON, CLOCKWORK, TWINKLE = range(7)
GOLD, COPPER, IVORY, INK = map(dye, ("ffc265", "c46e4a", "fff0d4", "292047"))
BLUE, TURQUOISE, WINE, VELVET = map(dye, ("3367a8", "3fbec8", "b33151", "522b67"))
HONEY, ICE, PINK, CREAM = map(dye, ("ffe4a3", "97ecfa", "ff9490", "fff5e9"))
I = np.eye(3)


def sky(bearing, distance, height):
    """Heading from the original shared camera through the east side."""
    angle = math.radians(bearing)
    return np.array([math.sin(angle) * distance, height, math.cos(angle) * distance])


def facing(bearing, pitch=0.0, roll=0.0):
    """Local +Z faces the telescope and +X is screen right."""
    return turn(math.radians(bearing) + math.pi, pitch, roll)


def stack(kit, at, profile, colour, finish=PAINT, steps=16, scale=(1, 1, 1), basis=I):
    lathe(kit, profile, steps, colour, (finish, 1))
    kit.v[-1] = (kit.v[-1] * scale) @ basis.T + at


def bead(kit, at, scale, colour, finish=PAINT, steps=10, rows=6, basis=I):
    profile = [(math.sin(t), -math.cos(t)) for t in np.linspace(0, math.pi, rows + 1)]
    stack(kit, at, profile, colour, finish, steps, scale, basis)


def rod(kit, path, size, colour, finish=BRASS, steps=6, closed=False):
    tube(kit, path, size, steps, colour, (finish, 1), caps=closed)


def hooped(kit, at, radius, thickness, colour, basis=I, steps=30, finish=BRASS):
    angle = np.linspace(0, TAU, steps + 1)
    v = np.stack([np.cos(angle), np.zeros_like(angle), np.sin(angle)], -1) * radius
    rod(kit, v @ basis.T + at, thickness, colour, finish, 5)


def grid(kit, rows, colours, finish):
    """Join sections of a turned or swept shape, closing the last point against the first."""
    count = len(rows[0])
    faces = []
    for i in range(len(rows) - 1):
        for j in range(count):
            a, b = i * count + j, i * count + (j + 1) % count
            c, d = b + count, a + count
            faces.extend([(a, c, b), (a, d, c)])
    kit.add(np.vstack(rows), faces, np.vstack(colours), (finish, 1))


def planet():
    """A pearly gas giant. Bend each stripe around the same billows as its neighbours."""
    world = Kit()
    bands = [
        (-1.00, "502f66"), (-0.98, "653f79"), (-0.93, "714780"), (-0.86, "8c507e"),
        (-0.78, "a66380"), (-0.73, "98507b"), (-0.69, "ba778e"), (-0.61, "9f577f"),
        (-0.54, "ae5771"), (-0.52, "ed8c7f"), (-0.47, "ffbb8b"), (-0.43, "ffcb92"),
        (-0.40, "f7997c"), (-0.35, "e27c75"), (-0.32, "ee947a"), (-0.24, "ed997d"),
        (-0.20, "fbb592"), (-0.15, "ffdfa2"), (-0.11, "ef9f76"), (-0.08, "ffc98c"),
        (-0.05, "f1a576"), (0.06, "e77c6b"), (0.11, "ce556a"), (0.16, "ca5368"),
        (0.23, "f5846c"), (0.28, "fabc86"), (0.30, "ffdfaa"), (0.32, "ffbd8e"),
        (0.38, "ffa771"), (0.46, "ffbd83"), (0.49, "ffe7ab"), (0.56, "ffe4b1"),
        (0.58, "ffbd8d"), (0.64, "f9a585"), (0.71, "e28b82"), (0.74, "eda185"),
        (0.77, "ffbf8e"), (0.80, "eb8e7b"), (0.89, "ce7584"), (0.95, "df8997"),
        (0.98, "f8ba9a"), (1.0, "ffd1aa"),
    ]
    n = 64
    a = np.arange(n) * TAU / n
    sections, colours = [], []
    for latitude, colour in bands:
        wave = np.sin(a * 4 + latitude * 3) * 0.029 + np.cos(a * 7 - latitude * 9) * 0.016
        wave += np.sin(a * 15 + latitude * 2.6) * 0.009
        y = latitude + wave * (1 - latitude**2)
        r = np.sqrt(np.maximum(0, 1 - y**2))
        points = np.stack([r * np.cos(a), y, r * np.sin(a)], -1)
        sections.append(points * [10.7, 10.1, 10.7])
        colours.append(dye(colour) * (0.94 + fbm(points, 6.4, 2, 197)[:, None] * 0.13))
    grid(world, sections, colours, WORLD)

    # Thin turned-brass edges around a band of duck-egg enamel.
    for inner, outer, thickness, colour, finish in [
        (12.52, 12.92, 0.065, GOLD, BRASS),
        (17.47, 18.91, 0.09, dye("94c6d5"), PAINT),
        (18.89, 19.18, 0.14, GOLD, BRASS),
        (20.02, 20.22, 0.07, dye("e7a987"), BRASS),
    ]:
        h = thickness
        stack(world, (0, 0, 0), [(inner, -h), (outer, -h), (outer, h), (inner, h), (inner, -h)],
              colour, finish, 72)
        world.uv[-1][:, 1] = 0.5  # Receive the planet's shadow on the far side.
    # The little moon moves in the gap between the rings. Its shadow passes over the clouds.
    bead(world, (15.2, 0, 0), 1.71, dye("6fc2c8"), MOON, 20, 12)
    p = (world.v[-1] - [15.2, 0, 0]) / 1.71
    world.c[-1] *= (0.86 + 0.36 * fbm(p, 3.0, 3, 42))[:, None]
    return world


def glint(kit, at, radius, colour, finish=LAMP, points=4, spin=0):
    """A folded inset or a pearl on a strand of the ceiling map."""
    a = np.arange(points * 2) * math.pi / points + spin
    r = np.where(np.arange(len(a)) % 2, 0.38, 1.0)
    edge = np.stack([np.cos(a) * r, np.sin(a) * r, np.zeros_like(a)], -1)
    v = np.vstack([edge, (0, 0, 0.32), (0, 0, -0.32)]) * radius
    n = len(edge)
    f = [(i, (i + 1) % n, n) for i in range(n)]
    if finish != TWINKLE:
        f += [((i + 1) % n, i, n + 1) for i in range(n)]
    kit.add(v + at, f, colour, (finish, 1))


def telescope(kit, eyepiece, scale, angle, tube_colour):
    """A smaller cousin of the long red telescope on the dais."""
    scope = Kit()
    stack(scope, (0, 0, 0), [(0, 0), (0.24, 0), (0.24, 0.62), (0.36, 0.74), (0.38, 1.8),
                             (0.53, 1.96), (0.56, 3.62), (0.68, 3.87), (0.68, 4.32)], tube_colour, steps=12)
    for distance, radius, ht in [(0.14, 0.34, 0.16), (0.8, 0.42, 0.11), (1.93, 0.61, 0.15),
                                 (3.47, 0.62, 0.10), (4.11, 0.77, 0.29)]:
        stack(scope, (0, distance, 0), [(radius * 0.66, -ht), (radius, -ht),
                                        (radius, ht), (radius * 0.66, ht)], GOLD, BRASS, 12)
    stack(scope, (0, 4.39, 0), [(0.58, 0), (0.37, 0.08), (0, 0.11)], ICE, LAMP, 12)
    kit.merge(scope, turn(yaw=0.37, roll=angle - math.pi / 2) * scale, eyepiece)


def crescent(kit):
    """A round brass cradle, pointed at both ends, with little enamel stars."""
    sections, colours = [], []
    a = np.arange(10) * TAU / 10
    for fraction in np.linspace(0, 1, 37):
        theta = math.radians(124.0 + 221.0 * fraction)
        wide = 1.08 * math.sin(math.pi * fraction)**0.88
        radius = 5.4 - wide + wide * np.cos(a)
        p = np.stack([radius * math.cos(theta), radius * math.sin(theta), 0.9 * wide * np.sin(a)], -1)
        sections.append(p + [-0.82, 0.48, 0])
        colours.append(GOLD + (COPPER - GOLD) * ((1 - np.cos(a)) * 0.37)[:, None])
    grid(kit, sections, colours, BRASS)
    for degrees, size in [(153, 0.22), (179, 0.36), (207, 0.42), (233, 0.34), (253, 0.24)]:
        t = math.radians(degrees)
        wide = 1.08 * math.sin(math.pi * (degrees - 124.0) / 221.0)**0.88
        r = 5.4 - wide
        at = (-0.82 + r * math.cos(t), 0.48 + r * math.sin(t), 0.9 * wide)
        glint(kit, at, size, CREAM, PAINT, spin=t)


def keeper():
    """The rabbit from the floor constellation, out for a closer look."""
    out = Kit()
    crescent(out)
    bead(out, (-1.42, -1.86, 0.27), (0.83, 0.8, 0.75), CREAM, steps=11)
    # Coat, seated feet, cuff and little brass buttons.
    bead(out, (0.40, -1.83, 0.18), (1.42, 1.43, 1.18), BLUE, steps=15, rows=8)
    for x, y in [(0.53, -1.72), (0.53, -2.28)]:
        bead(out, (x, y, 1.35), 0.15, GOLD, BRASS, 7, 4)
    for x, y, angle, z in [(1.18, -2.88, 0.23, 1.01), (2.33, -2.17, -0.31, 0.06)]:
        bead(out, (x, y, z), (0.62, 0.94, 0.64), IVORY, steps=10, basis=turn(roll=angle))
    bead(out, (0.42, -0.79, 0.24), (1.43, 0.39, 1.22), WINE, steps=14, basis=turn(roll=0.08))
    # The scarf tail and tips of the ears are loose. Other vertices move with the cradle.
    rod(out, [(-0.5, -0.63, 0.28), (-1.82, -0.35, 0.33), (-2.34, -0.62, 0.34),
              (-3.29, -0.45, 0.20)], [0.42, 0.34, 0.29, 0.21], WINE, PAINT)
    out.uv[-1][:, 1] -= 0.46 * np.clip(-out.v[-1][:, 0] / 3.3, 0.0, 1.0)
    bead(out, (0.68, 0.65, 0.27), (1.75, 1.57, 1.47), CREAM, steps=20, rows=11)
    for x, y, z, tilt, height in [(-0.42, 3.0, 0.20, 0.39, 2.06), (1.02, 3.19, -0.01, -0.12, 1.99)]:
        for extent, shift, colour in [(1.0, 0, CREAM), (0.66, 0.30, PINK)]:
            bead(out, (x, y + shift * 0.52, z + shift), (0.575 * extent, height * extent, 0.45 * extent),
                 colour, steps=10, rows=8, basis=turn(roll=tilt))
            out.uv[-1][:, 1] -= 0.26 * np.clip((out.v[-1][:, 1] - 2.0) / 3.15, 0.0, 1.0)**2
    # A single dark button eye in profile. Mark both it and its catchlight for the blink.
    bead(out, (1.10, 0.87, 1.67), (0.265, 0.33, 0.14), INK, steps=12)
    out.uv[-1][:, 1] = 0.0
    bead(out, (1.17, 0.98, 1.8), 0.094, CREAM, LAMP, 7, 4)
    out.uv[-1][:, 1] = 0.0
    bead(out, (0.49, 0.18, 1.66), (0.35, 0.22, 0.095), PINK)
    bead(out, (1.99, 0.17, 1.04), (0.51, 0.41, 0.39), IVORY)
    bead(out, (2.34, 0.25, 1.21), (0.17, 0.13, 0.14), INK, steps=8, rows=4)
    telescope(out, (2.10, 0.80, 0.82), 1.0, 0.08, WINE)
    bead(out, (2.14, -0.36, 0.09), (0.48, 1.61, 0.49), BLUE, basis=turn(roll=-0.76))
    bead(out, (1.68, -0.91, 1.11), (0.58, 1.28, 0.55), BLUE, basis=turn(roll=-0.78))
    bead(out, (2.82, 0.19, 1.08), (0.47, 0.77, 0.54), CREAM, basis=turn(roll=-0.48))
    bead(out, (3.45, 0.31, 0.35), (0.44, 0.62, 0.53), IVORY, basis=turn(roll=-0.71))
    for uv in out.uv:
        uv[:, 1] -= 1.0
    return out


def pod(kit, at, radius):
    """Floating ivory drum with a collar of windows and a brass plumb bob."""
    base = Kit()
    stack(base, (0, 0, 0), [(0, -1.12), (0.17, -0.98), (0.26, -0.82), (0.72, -0.66),
                             (0.9, -0.56)], INK, steps=20)
    stack(base, (0, 0, 0), [(0.87, -0.59), (0.95, -0.55), (0.95, -0.48), (0.91, -0.45),
                             (0.91, -0.14), (1, -0.12), (1, -0.02), (0, 0)], IVORY, steps=20)
    stack(base, (0, 0, 0), [(0.94, -0.56), (0.99, -0.52), (0.99, -0.48)], GOLD, BRASS, 20)
    stack(base, (0, 0, 0), [(0.99, -0.05), (1.03, -0.05), (1.03, 0.01), (0.97, 0.01)], GOLD, BRASS, 20)
    stack(base, (0, 0, 0), [(0, -1.26), (0.15, -1.04), (0.13, -0.98), (0.28, -0.87),
                             (0.21, -0.836)], GOLD, BRASS, 12)
    for angle in range(-90, 91, 18):
        # Recess the opening by painting a wider reveal behind the pane.
        for w, z, tint, kind in [(0.107, 0.92, INK, PAINT), (0.075, 0.93, HONEY, LAMP)]:
            v = np.array([(-w, -0.435, z), (w, -0.435, z), (w, -0.26, z),
                          (w * 0.56, -0.201, z), (-w * 0.56, -0.201, z), (-w, -0.26, z)])
            base.add(v @ turn(math.radians(angle)).T, [(0, i, i + 1) for i in range(1, 5)], tint, (kind, 1))
    kit.merge(base, I * radius, at)


def dome(kit, at, radius, finish):
    """Repeat the ribs and warm window light of the close observatory fragments."""
    tower = Kit()
    pod(tower, (0, 0, 0), 1.22)
    stack(tower, (0, 0, 0), [(1, -0.02), (1, 0.12), (0.87, 0.15), (0.87, 0.84),
                              (1, 0.92)], dye("beb3d0"))
    stack(tower, (0, 0, 0), [(0.98, 0.88), (1.06, 0.94), (1.04, 1), (0.93, 1.06)], GOLD, BRASS)
    arc = np.linspace(0, math.pi / 2, 7)
    stack(tower, (0, 0, 0), [(math.cos(t), 1 + math.sin(t)) for t in arc], finish)
    for j in range(8):
        a = j * TAU / 8
        rod(tower, [[1.01 * math.cos(a) * math.cos(t), 1.01 + math.sin(t),
                     1.01 * math.sin(a) * math.cos(t)] for t in arc], 0.029, GOLD, steps=4)
        for w, z, tint, kind in [(0.185, 0.88, INK, PAINT), (0.125, 0.89, HONEY, LAMP)]:
            window = np.array([(-w, 0.24, z), (w, 0.24, z), (w, 0.62, z),
                               (0, 0.62 + w, z), (-w, 0.62, z)])
            tower.add(window @ turn(a).T, [(0, 1, 2), (0, 2, 3), (0, 3, 4)], tint, (kind, 1))
    stack(tower, (0, 0, 0), [(0.14, 1.95), (0.2, 2.09), (0.1, 2.17), (0, 2.62)], GOLD, BRASS, 10)
    kit.merge(tower, I * radius, at)


def armillary():
    """An astronomical clock on the night side. The tilted inner ring rotates in its cradle."""
    out = Kit()
    pod(out, (0, -5.48, 0), 5.06)
    stack(out, (0, -5.45, 0), [(3.4, 0), (3.17, 0.34), (2.37, 0.46), (1.48, 0.72),
                                (0, 0.72)], COPPER, BRASS, 24)
    # The outer brass meridian and four fixed points of the compass.
    hooped(out, (0, 0, 0), 5.31, 0.23, GOLD, turn(pitch=math.pi / 2), 40)
    for a in np.arange(4) * (math.pi / 2):
        glint(out, (5.31 * math.cos(a), 5.31 * math.sin(a), 0.26), 0.95, GOLD, BRASS)
    hooped(out, (0, 0, 0), 4.72, 0.15, COPPER, turn(pitch=0.13, roll=-0.27), 32)
    hooped(out, (0, 0, 0), 3.91, 0.19, GOLD, turn(pitch=0.95, roll=0.32), 36, CLOCKWORK)
    for x in (3.91, -3.91):
        centre = turn(pitch=0.95, roll=0.32) @ [x, 0, 0]
        bead(out, centre, 0.51, HONEY, CLOCKWORK, 8, 5)
    rod(out, [(0, -5.22, 0), (0, 5.22, 0)], 0.17, GOLD)
    bead(out, (0, 0, 0), 1.78, TURQUOISE, steps=15, rows=8)
    hooped(out, (0, 0, 0), 1.81, 0.09, GOLD, turn(roll=-0.31), 18)
    glint(out, (0.0, 0.0, 1.87), 0.85, HONEY)
    return out


def constellation(points, edges, size):
    """The fish and bear inlaid on the main floor, outlined here in thin gold thread."""
    out = Kit()
    p = np.array([(x, -y, 0) for x, y in points])
    p = (p - p.mean(0)) * size
    for a, b in edges:
        rod(out, [p[a], p[b]], 0.078, dye("c6a2b7"), PAINT, 4)
    for j, star in enumerate(p):
        glint(out, star, 0.85 if j % 4 == 0 else 0.55, HONEY if j % 3 else ICE, TWINKLE, spin=j * 0.26)
        out.uv[-1][:, 1] += (j * 0.37) % 1
    return out


def night_side():
    # Put everything fixed on the same surface, with its origin at the rotating clock.
    origin = sky(-59, 85, 1.72)
    basis = facing(-59)
    out = armillary()

    def place(thing, bearing, distance, height, roll=0):
        out.merge(thing, basis.T @ facing(bearing, roll=roll), basis.T @ (sky(bearing, distance, height) - origin))

    east = Kit()
    dome(east, (0, 0, 0), 4.35, TURQUOISE)
    telescope(east, (-1.46, 6.16, 1.25), 1.72, math.pi - 0.34, WINE)
    place(east, 87, 84, -2.35, -0.05)
    lookout = Kit()
    dome(lookout, (0, 0, 0), 2.87, WINE)
    place(lookout, 67, 95, -1.26, 0.07)
    pair = Kit()
    dome(pair, (0, 0, 0), 2.62, BLUE)
    place(pair, -103, 99, -4.35, -0.06)
    # Map stars echo star_made's brass inlay but sit well outside the orbit of the cushions.
    fish = constellation([(-0.95, 3.35), (-0.25, 2.9), (0.6, 3.0), (1.1, 3.35),
                          (0.6, 3.75), (-0.25, 3.85), (-1.55, 2.95), (-1.55, 3.8)],
                         [(0, 1), (1, 2), (2, 3), (3, 4), (4, 5), (5, 0), (0, 6), (0, 7)], 6.9)
    place(fish, 45, 112, -0.2, 0.34)
    bear = constellation([(-3.75, 0.7), (-3.3, 0.1), (-2.75, 0.35), (-2.85, 1.05),
                          (-3.4, 1.35), (-2.35, 1.65), (-3.7, -0.55), (-2.7, -0.45)],
                         [(0, 1), (1, 2), (2, 3), (3, 4), (4, 0), (3, 5), (1, 6), (2, 7)], 7.1)
    place(bear, -122, 111, -1.45, -0.25)
    # Only the brightest stars twinkle. They share this surface, leaving the much larger
    # cloud of pinpricks in the sky at rest, even when seen in a brass reflection.
    r = rng(137)
    for j in range(92):
        point = Kit()
        glint(point, (0, 0, 0), r.uniform(0.32, 0.74), (HONEY, ICE, CREAM)[j % 3], TWINKLE)
        point.uv[-1][:, 1] += r.random()
        place(point, r.uniform(-180, 180), r.uniform(124, 159), r.uniform(-93, 48), r.uniform(-0.31, 0.31))
    return out, basis, origin


def ready(src):
    """Cull the zero-area triangles at the poles of the turned shapes."""
    v, f, c, uv = src.arrays()
    f = f[np.linalg.norm(triangle_normals(v, f), axis=1) > 1.0e-7]
    used, remap = np.unique(f.ravel(), return_inverse=True)
    result = Kit()
    result.add(v[used], remap.reshape(-1, 3), c[used], uv[used])
    return result


def skyline():
    return {
        "bands": (planet(), facing(-12.5, 0.24, 0.35), sky(-12.5, 92, -3.88)),
        "keeper": (keeper(), facing(19.5), sky(19.5, 59, -2.86)),
        "annex": night_side(),
    }


def main():
    pieces = {}
    for name, (src, basis, at) in skyline().items():
        kit = ready(src)
        v, f, c, uv = kit.arrays()
        radius = np.linalg.norm((v @ basis.T + at)[:, [0, 2]], axis=1)
        assert radius.min() > 49, "Leave the full travel of the camera arm clear"
        assert all(np.isfinite(a).all() for a in (v, c, uv))
        assert len(np.unique(np.sort(f, axis=1), axis=0)) == len(f)
        print(f"{name}: {len(f)} triangles, {len(v)} vertices, {radius.min():.1f} to {radius.max():.1f} metres out")
        pieces[name] = (kit, basis, at)
    if "--check" in sys.argv:
        return
    import bpy
    from mathutils import Matrix

    bpy.ops.wm.read_factory_settings(use_empty=True)
    objects = []
    # Preserve the local axes so that orbiting a moon only needs a rotation in the shader.
    xyz = np.array([[1, 0, 0], [0, 0, -1], [0, 1, 0]])
    for name, (kit, basis, at) in pieces.items():
        obj = to_object(name, kit, 54 if name == "keeper" else 41, False)
        obj.location = xyz @ at
        obj.rotation_mode = "QUATERNION"
        obj.rotation_quaternion = Matrix((xyz @ basis @ xyz.T).tolist()).to_quaternion()
        objects.append(obj)
    export(str(HERE.parents[1] / "levels/gravity/star_skyline.glb"), objects)


if __name__ == "__main__":
    main()
