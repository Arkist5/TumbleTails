"""Pastry shop siege engines. Rebuild from the repository root with
blender -b --factory-startup --threads 2 -P godot/art/castle/build_siege.py

All parts use Godot axes. Local +Z goes down the ramp. The contact patches sit
at Y=0 and the barrel, wheel and plunger meshes turn around their own origins.
siege_look.gd assembles the pieces at the same pivots used here to bake shade.
"""
import math
import sys
from pathlib import Path

import numpy as np

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).resolve().parent))
from sweets import (
    CHOC, CHOC_DEEP, CREAM, CREAM_DARK, CRUMB, GOLD, ICING, LEMON, MILK, SHINY,
    TAU, WAFER, WAFER_DARK, Kit, ball, fbm, pillow, rgb, rope, save,
    shade, triangle_normals, turn, turned,
)

X, Z = turn(roll=-math.pi / 2), turn(pitch=math.pi / 2)
LEFT, RIGHT = turn(yaw=math.pi), np.eye(3)
ZERO = (0, 0, 0)
AXLE, TYRE, TRACK = 0.65, 0.20, 0.331
GUN, NECK, COIL = 1.15, -0.505, 0.28
STEEL, EDGE, COPPER = rgb("475071"), rgb("c3dded"), rgb("b05a2a")
HONEY, MILK_WHITE, SUGAR = rgb("ffc159"), rgb("fff9eb"), rgb("fff5c5")
# On the separate glazed surfaces these V values select the ribbons and lamps.
DYE, LAMP, FROST = 1.0, 2.0, 3.0


def trim(kit, radius, start, end, colour=GOLD, sides=28, axis=X, depth=0.018,
         kind=SHINY, at=ZERO, shape=None):
    """Rounded rim of a piece of turned metal or candy."""
    lip = min((end - start) * 0.28, depth * 0.6)
    profile = [(radius - depth, start), (radius - lip, start), (radius, start + lip),
               (radius, end - lip), (radius - lip, end), (radius - depth, end)]
    turned(kit, at, profile, colour, sides, kind, axis, shape)


def knot(kit, at, radius, colour, kind=SHINY, sides=8):
    ball(kit, at, radius, colour, kind, sides=sides, rows=5)


def shell_ends(kit, lo, hi, scale=1):
    """Paint the bevel of the last turned part a little darker than its face."""
    p = kit.v[-1]
    coord = np.clip((p[:, 0] - lo) / (hi - lo), 0, 1)
    kit.c[-1] *= (0.74 + 0.26 * np.sin(math.pi * coord) ** 0.5)[:, None] * scale


def paw(kit, at, basis, size, wrap=0):
    """The forepaw on the toy's seal. Bend stamp and jam round the rolling pin."""
    seal = Kit()

    def flutes(v, a, row):
        v[:, [0, 2]] *= (1 + 0.038 * np.cos(12 * a))[:, None]
        return v

    turned(seal, ZERO, [(0.86, -0.13), (0.98, -0.07), (1, -0.01), (0.95, 0.05),
                        (0.79, 0.055), (0.001, 0)], GOLD, 36, SHINY, Z, flutes)
    turned(seal, ZERO, [(0.83, 0.01), (0.85, 0.06), (0.76, 0.11), (0.001, 0.12)],
           MILK_WHITE, 24, DYE, Z)
    def pad(x, y, extent, roll, count):
        # Rounded top halves in the jam. The heel has a little notch.
        arc = np.linspace(0, math.pi / 2, 6)
        half = [(1, -0.28)] + [(math.cos(a), math.sin(a)) for a in arc]
        turned(seal, ZERO, half, SUGAR, count, LAMP, Z)
        p = seal.v[-1]
        if x == 0:
            p[:, 1] += 0.27 * np.exp(-p[:, 0]**2 * 5.7)
        seal.v[-1] = (p * extent) @ turn(roll=roll).T + (x, y, 0.125)

    pad(0, -0.224, (0.40, 0.29, 0.105), 0, 20)
    for x, y, slope in [(0.175, 0.325, -0.16), (0.476, 0.117, -0.56)]:
        for side in (-1, 1):
            pad(x * side, y, (0.139, 0.185, 0.082), slope * side, 12)
    v, f, c, uv = seal.arrays()
    v *= size
    if wrap:
        arc = v[:, 1] / wrap
        r = wrap + v[:, 2] * 0.55
        v[:, 1] = np.sin(arc) * r
        v[:, 2] = np.cos(arc) * r
    kit.add(v @ basis.T + at, f, c, uv)


def biscuit(kit, at, radius, basis, filling):
    """A pair of baked waffles filled with jam. The hub is a striped boiled sweet."""
    wheel = Kit()
    turned(wheel, ZERO, [(0, -0.37), (0.73, -0.37), (0.90, -0.34), (0.985, -0.285),
                         (1, -0.19), (0.97, -0.13), (0.91, -0.10), (0.81, -0.10),
                         (0.81, 0.10), (0.91, 0.10), (0.98, 0.15), (1, 0.23), (0.955, 0.30),
                         (0.87, 0.37), (0.78, 0.39), (0.72, 0.34), (0, 0.34)], WAFER, 24, CRUMB, X)
    shell_ends(wheel, -0.37, 0.39, 1.08)
    trim(wheel, 0.935, -0.128, 0.128, filling, 20, depth=0.145)
    trim(wheel, 0.957, -0.045, 0.047, CREAM, 20, depth=0.082, kind=ICING)
    # Lattice pressed into the outer wafer.
    for rise in (-1, 1):
        for band in (-0.48, -0.24, 0, 0.24, 0.48):
            half = math.sqrt(0.752**2 - band**2)
            path = [(0.336, (s + band) * 0.707, (s - band) * 0.707 * rise) for s in (-half, half)]
            rope(wheel, path, 0.041, WAFER_DARK, sides=5, stuff=CRUMB, caps=False)
    trim(wheel, 0.408, 0.315, 0.465, COPPER, 18, depth=0.18)
    trim(wheel, 0.38, 0.415, 0.495, GOLD, 18, depth=0.15)
    ball(wheel, (0.465, 0, 0), (0.312, 0.144, 0.312), CREAM, SHINY, X, 20, 7)
    v = wheel.v[-1]
    phase = 4 * np.arctan2(v[:, 1], v[:, 2]) + np.hypot(v[:, 1], v[:, 2]) * 7
    wheel.c[-1][np.cos(phase) > 0] = filling
    kit.merge(wheel, basis * radius, at)


def pin_frame():
    frame, axle = Kit(), Kit()
    for basis in (LEFT, RIGHT):
        yoke = Kit()
        # A small triangular wishbone at each end leaves the maple clear.
        for step in (-1, 1):
            rope(yoke, [(0.733, TYRE, step * TRACK), (0.733, 0.278, step * 0.267),
                        (0.733, 0.505, step * 0.10), (0.733, AXLE, 0)],
                 [0.062, 0.058, 0.047, 0.062], STEEL, 8, SHINY)
            rope(yoke, [(0.78, 0.234, step * 0.314), (0.78, 0.56, step * 0.06)],
                 0.015, GOLD, 6, SHINY)
            knot(yoke, (0.748, TYRE, step * TRACK), 0.086, COPPER)
        rope(yoke, [(0.742, TYRE, -TRACK), (0.742, TYRE * 0.78, 0),
                    (0.742, TYRE, TRACK)], 0.055, CHOC, 7)
        trim(yoke, 0.155, 0.68, 0.778, STEEL, 16, depth=0.116, at=(0, AXLE, 0))
        trim(yoke, 0.158, 0.746, 0.772, EDGE, 16, at=(0, AXLE, 0))
        frame.merge(yoke, basis)
        biscuit(axle, basis @ [0.84, 0, 0], TYRE, basis, CHOC)
    return frame, axle


def pin():
    """Honey maple with longitudinal grain and spun-steel ferrules at the ends."""
    wood, satin = Kit(), Kit()
    shoulders = [(0.0, 0.677), (0.25, 0.677), (0.44, 0.673), (0.486, 0.662),
                 (0.515, 0.634), (0.524, 0.605)]
    drum = [(r, -x) for r, x in shoulders]
    drum += [(0.534 - 0.008 * (x / 0.57)**2, x) for x in np.linspace(-0.57, 0.57, 19)]
    drum += shoulders[::-1]
    turned(wood, ZERO, drum, WAFER, 56, ICING, X)
    v = wood.v[-1]
    x = v[:, 0]
    angle = np.arctan2(v[:, 1], v[:, 2])
    flecks = fbm(v * [0.45, 3.1, 3.1], 2.2, 3, 41)
    lines = np.sin(17 * angle + x * 0.4 + flecks * 2.5)
    shade_ = 0.52 + 0.19 * lines + 0.27 * flecks + 0.105 * np.sin(8 * angle - x)
    light, dark = np.array(rgb("ffda8c")), np.array(rgb("c97835"))
    wood.c[-1][:] = dark + (light - dark) * shade_[:, None]
    # Thin trails of caramel follow the fibres, slightly wavy like the painted grain.
    for i in range(11):
        xs = np.linspace(-0.43, 0.43, 11)
        a = i * TAU / 11 + 0.017 * np.cos(5 * xs + i * 2.8)
        r = 0.534 - 0.008 * (xs / 0.57)**2
        rope(wood, np.stack([xs, np.cos(a) * r, np.sin(a) * r], 1),
             0.005, rgb("b96938"), 4, ICING, caps=False)
    for basis in (LEFT, RIGHT):
        end, ribbon = Kit(), Kit()
        turned(end, ZERO, [(0.51, 0.579), (0.539, 0.581), (0.544, 0.599), (0.536, 0.638),
                           (0.515, 0.658), (0.456, 0.686), (0.41, 0.686), (0.4, 0.665)],
               STEEL, 32, SHINY, X)
        trim(end, 0.542, 0.621, 0.641, EDGE, 32)
        trim(end, 0.454, 0.677, 0.694, GOLD, 32)
        trim(end, 0.205, 0.66, 0.709, COPPER, 20, depth=0.10)
        trim(end, 0.555, 0.394, 0.418, GOLD, 36, depth=0.031)
        trim(end, 0.555, 0.557, 0.584, GOLD, 36, depth=0.046)
        trim(ribbon, 0.549, 0.41, 0.565, MILK_WHITE, 36, depth=0.03, kind=DYE)
        # Small brass tacks on the outside of the steel, with a stitched ribbon inside.
        for k in range(12):
            a = k * TAU / 12
            path = [(0.443, 0.548 * math.cos(t), 0.548 * math.sin(t)) for t in (a, a + 0.29)]
            bend = (0.443, 0.548 * math.cos(a + 0.145), 0.548 * math.sin(a + 0.145))
            rope(end, [path[0], bend, path[1]], 0.008, CREAM, 5)
            if k % 2 == 0:
                knot(end, (0.676, 0.483 * math.cos(a), 0.483 * math.sin(a)), 0.027, GOLD)
        # A dipped grip with a thumb hollow, candy stripes and a brass button.
        turned(ribbon, ZERO, [(0.09, 0.709), (0.106, 0.775), (0.113, 0.803), (0.11, 0.851),
                              (0.098, 0.89), (0.116, 0.98), (0.148, 1.052), (0.153, 1.092),
                              (0.14, 1.128), (0.104, 1.151), (0.0, 1.16)], MILK_WHITE, 20, DYE, X)
        trim(end, 0.126, 0.772, 0.809, GOLD, 18, depth=0.038)
        trim(end, 0.153, 1.047, 1.071, CREAM, 20)
        trim(end, 0.158, 1.084, 1.10, CREAM, 20)
        ball(end, (1.146, 0, 0), (0.084, 0.029, 0.084), GOLD, SHINY, X, 14, 7)
        wood.merge(end, basis)
        satin.merge(ribbon, basis)
        paw(satin, ZERO, basis @ turn(pitch=-0.25), 0.247, 0.534)
    return wood, satin


def carriage():
    """A sandwich of dark chocolate and butter biscuit with little brass cradles."""
    body = Kit()
    for y, height, width, length, colour, finish in [
        (0.268, 0.13, 1.01, 1.22, CHOC, SHINY),
        (0.346, 0.094, 0.99, 1.20, CREAM, ICING),
        (0.425, 0.13, 1.04, 1.28, WAFER_DARK, CRUMB),
    ]:
        pillow(body, (0, y, 0), (width, height, length), colour, bevel=0.043,
               puff=0.004, step=0.35, stuff=finish)
    for z in (-0.425, 0.425):
        rope(body, [(-0.62, 0.296, z), (0.62, 0.296, z)], 0.066, STEEL, 8, SHINY)
        # Cream piping on the bumpers, little sugar drops like carriage lamps.
        way = math.copysign(1, z)
        rope(body, [(-0.43, 0.408, way * 0.626), (0, 0.405, way * 0.63),
                    (0.43, 0.408, way * 0.626)], 0.021, GOLD, 6, SHINY)
        for x in (-0.41, 0.41):
            knot(body, (x, 0.479, way * 0.53), 0.081, MILK)
            knot(body, (x, 0.529, way * 0.53), 0.056, GOLD)
    for basis in (LEFT, RIGHT):
        pad = Kit()
        pivot = (0.469, 0.604, 0.0)
        turned(pad, pivot, [(0, -0.136), (0.227, -0.136), (0.284, -0.096),
                            (0.303, 0.019), (0.292, 0.061), (0.253, 0.086), (0, 0.086)],
               MILK, 22, CRUMB, X)
        trim(pad, 0.266, 0.068, 0.096, GOLD, 22, depth=0.037, at=pivot)
        trim(pad, 0.144, 0.078, 0.126, STEEL, 16, depth=0.081, at=pivot)
        ball(pad, (0.585, 0.604, 0), (0.115, 0.054, 0.115), GOLD, SHINY, X, 12, 6)
        for z in [-0.425, 0.425]:
            biscuit(pad, (0.625, 0.296, z), 0.296, RIGHT, rgb("be5635"))
        body.merge(pad, basis)
    return body


def silk(kit, path, wide, across):
    """A folded, piped ribbon. Keep the selvedges facing out as it curls round."""
    # A point halfway between each hand-placed pair on the curve.
    q = np.column_stack((path, wide))
    tangent = np.gradient(q, axis=0)
    mid = (q[1:] + q[:-1]) * 0.5 + (tangent[:-1] - tangent[1:]) * 0.125
    band = np.empty((len(q) + len(mid), 4))
    band[::2], band[1::2] = q, mid
    p, wide = band[:, :3], band[:, 3]
    tangent = np.gradient(p, axis=0)
    tangent /= np.linalg.norm(tangent, axis=1, keepdims=True)
    along = np.asarray(across) - tangent * (tangent @ across)[:, None]
    along /= np.linalg.norm(along, axis=1, keepdims=True)
    step = np.cross(along, tangent)
    edge = wide[:, None] * along
    # Keep the tubular topology, but with a broad soft face and rounded edges.
    rope(kit, p, 0.02, SUGAR, 8, DYE)
    a = np.arange(8) * TAU / 8
    v = p[:, None] + edge[:, None] * np.cos(a)[:, None] + 0.022 * step[:, None] * np.sin(a)[:, None]
    kit.v[-1][:-2] = v.reshape(-1, 3)
    for sign in (-1, 1):
        rope(kit, p + edge * sign, 0.008, HONEY, 5, SHINY)


def bow(kit):
    """A tied silk bow up on the gathered end of the bag."""
    for side in (-1, 1):
        arc = np.array([(0.014, 0.425, -0.409), (0.109, 0.521, -0.41), (0.236, 0.62, -0.40),
                        (0.333, 0.666, -0.39), (0.402, 0.645, -0.389), (0.441, 0.557, -0.40),
                        (0.429, 0.48, -0.415), (0.365, 0.425, -0.45), (0.238, 0.401, -0.46),
                        (0.103, 0.398, -0.46), (0.022, 0.421, -0.45)])
        arc[:, 0] *= side
        silk(kit, arc, [0.038, 0.068, 0.083, 0.097, 0.11, 0.113, 0.122, 0.113, 0.081, 0.063, 0.03],
             (0.1 * side, 0.28, 1))
        tail = np.array([(0, 0.42, -0.42), (0.085, 0.377, -0.5), (0.19, 0.329, -0.493),
                         (0.3, 0.25, -0.48), (0.399, 0.162, -0.492), (0.424, 0.092, -0.56)])
        tail[:, 0] *= side
        silk(kit, tail, [0.04, 0.07, 0.075, 0.09, 0.083, 0.092], (side, 0.87, 0))
    ball(kit, (0, 0.437, -0.436), (0.121, 0.119, 0.119), MILK_WHITE, DYE, sides=14, rows=9)
    ball(kit, (0, 0.444, -0.537), 0.074, HONEY, SHINY, sides=14, rows=8)


def nozzle(gun, glaze):
    """A brass star tip, folded in eight pleats round the mouth of the cannon."""
    def pleat(v, a, row):
        t = np.clip((v[:, 1] - 0.761) / 0.46, 0, 1)
        v[:, [0, 2]] *= (1 + np.cos(a * 8) * (t * 0.195))[:, None]
        return v

    turned(gun, ZERO, [(0.266, 0.549), (0.329, 0.55), (0.369, 0.585), (0.375, 0.632),
                       (0.365, 0.708), (0.323, 0.748), (0.296, 0.816), (0.265, 0.95),
                       (0.263, 1.073), (0.288, 1.178), (0.302, 1.202), (0.30, 1.223),
                       (0.279, 1.23), (0.244, 1.228), (0.232, 1.209), (0.216, 1.134),
                       (0.207, 1.06), (0.21, 0.93), (0, 0.91)], HONEY, 48, SHINY, Z, pleat)
    rows = gun.c[-1].reshape(-1, 48, 3)
    rows[5:10] *= np.array([1.0, 0.89, 0.77])
    rows[7:10, 2::6] *= 0.72
    rows[7:10, 3::6] *= 0.45
    rows[7:10, 4::6] *= 0.72
    rows[10:14] = LEMON
    rows[14] = COPPER
    rows[15] = CHOC
    rows[16:] = CHOC_DEEP
    trim(gun, 0.382, 0.574, 0.615, GOLD, 28, Z, 0.062)
    trim(gun, 0.358, 0.717, 0.75, GOLD, 28, Z, 0.06)
    trim(glaze, 0.38, 0.613, 0.72, MILK_WHITE, 28, Z, 0.05, DYE)
    trim(gun, 0.293, 0.88, 0.91, STEEL, 32, Z, 0.052, shape=pleat)
    # A glimpse of the next rosette inside the bore.
    cream(glaze, (0, 0, 1.083), (0.511, 0.297, 0.511), Z, FROST, 40)


def piping_bag():
    gun, glaze = Kit(), Kit()
    profile = [(0.0, -0.516), (0.179, -0.517), (0.251, -0.501), (0.27, -0.47),
               (0.31, -0.44), (0.367, -0.396), (0.438, -0.356), (0.494, -0.29),
               (0.54, -0.205), (0.562, -0.114), (0.564, -0.032), (0.549, 0.061),
               (0.513, 0.183), (0.457, 0.304), (0.383, 0.461), (0.323, 0.59), (0, 0.64)]

    def fold(v, angle, row):
        z = v[:, 1]
        crease = np.cos(10 * angle + z * 1.9) * 0.065 + np.cos(5 * angle - z) * 0.017
        pinch = 0.24 + 0.84 * np.exp(-((z + 0.416) * 9.0)**2)
        v[:, [0, 2]] *= (1 + crease * pinch)[:, None]
        return v

    turned(gun, ZERO, profile, MILK_WHITE, 50, ICING, Z, fold)
    # Warm shadows in the gathers. Keep the centre clean to read as vanilla.
    v = gun.v[-1]
    angle = np.arctan2(-v[:, 1], v[:, 0])
    by = 0.5 + 0.5 * np.cos(10 * angle + v[:, 2] * 1.9)
    gun.c[-1][:] = np.array(CREAM_DARK) + by[:, None] * (np.array(MILK_WHITE) - CREAM_DARK)
    turned(glaze, ZERO, [(0.449, 0.272), (0.483, 0.284), (0.485, 0.301), (0.446, 0.389),
                         (0.418, 0.445), (0.406, 0.452), (0.359, 0.448)], MILK_WHITE, 40, DYE, Z, fold)
    trim(gun, 0.492, 0.282, 0.307, GOLD, 40, Z, 0.046, shape=fold)
    trim(gun, 0.429, 0.429, 0.452, CREAM, 40, Z, 0.056, shape=fold)
    trim(glaze, 0.345, -0.486, -0.429, MILK_WHITE, 32, Z, 0.096, DYE)
    trim(gun, 0.274, -0.535, -0.493, STEEL, 24, Z, 0.17)
    trim(gun, 0.28, -0.537, -0.512, GOLD, 24, Z)
    bow(glaze)
    for side in (-1, 1):
        paw(glaze, (side * 0.561, 0.047, -0.034), turn(yaw=side * math.pi / 2), 0.235)
        # Press the back of the seal into the bag instead of leaving flat coins in space.
        badge = glaze.v[-1]
        radius = np.interp(badge[:, 2], *np.array(profile).T[::-1])
        badge[:, 0] += side * (np.sqrt(radius**2 - badge[:, 1]**2) - 0.554)
    nozzle(gun, glaze)
    return gun, glaze


def plunger():
    spring, button = Kit(), Kit()
    t = np.linspace(0, 1, 64)
    path = np.stack([0.173 * np.cos(t * TAU * 3.5), 0.173 * np.sin(t * TAU * 3.5), -t * COIL], 1)
    rope(spring, path, 0.029, GOLD, 7, SHINY)
    turned(spring, ZERO, [(0, -COIL), (0.079, -COIL), (0.079, 0), (0, 0)], STEEL, 12, SHINY, Z)
    turned(button, ZERO, [(0, -0.061), (0.247, -0.063), (0.29, -0.059), (0.303, -0.042),
                          (0.303, 0.017), (0.282, 0.042), (0.24, 0.051), (0.16, 0.05), (0, 0.048)],
           MILK_WHITE, 24, DYE, Z)
    trim(button, 0.309, -0.023, 0.013, GOLD, 24, Z)
    paw(button, (0, 0, -0.067), LEFT, 0.243)
    return spring, button


def cream(kit, at, size, axis=RIGHT, stuff=SHINY, sides=64):
    """Eight rounded folds from the star nozzle. Rotate each section as a whole
    so even the narrowest ridge follows the curl all the way to the point."""
    # Radius, height and the drift of the piping tip as it lifts off.
    profile = np.array([
        (0, -0.337, 0, 0), (0.094, -0.325, 0, 0), (0.195, -0.297, 0, 0),
        (0.277, -0.259, 0, 0), (0.338, -0.207, 0, 0), (0.367, -0.149, 0, 0),
        (0.380, -0.086, 0, 0), (0.375, -0.027, 0, 0), (0.353, 0.029, 0, 0),
        (0.322, 0.079, 0, 0), (0.284, 0.124, 0, 0), (0.243, 0.165, 0, 0),
        (0.204, 0.202, 0, 0), (0.170, 0.239, 0.002, 0.003), (0.143, 0.273, 0.005, 0.012),
        (0.117, 0.306, 0.011, 0.030), (0.091, 0.336, 0.020, 0.055), (0.066, 0.360, 0.031, 0.087),
        (0.045, 0.377, 0.045, 0.123), (0.028, 0.387, 0.060, 0.162), (0.016, 0.385, 0.074, 0.203),
        (0.008, 0.373, 0.086, 0.231), (0, 0.355, 0.094, 0.247),
    ])
    if sides < 64:
        profile = profile[[0, 2, 4, 6, 8, 10, 12, 14, 16, 18, 20, 21, 22]]
    centres = profile[:, [2, 1, 3]]
    along = np.gradient(centres, axis=0)
    along[:, [0, 2]] *= np.linspace(0.18, 1, len(along))[:, None]
    along /= np.linalg.norm(along, axis=1, keepdims=True)
    right = [1, 0, 0] - along * along[:, 0:1]
    right /= np.linalg.norm(right, axis=1, keepdims=True)
    around = np.cross(right, along)

    def squeeze(v, angle, row):
        twist = angle - 0.42 + 1.64 * (row / (len(profile) - 1))
        extent = 0.99 + 0.164 * np.cos(angle * 8) - 0.03 * np.cos(angle * 16)
        offset = right[row] * np.cos(twist)[:, None] + around[row] * np.sin(twist)[:, None]
        return (centres[row] + offset * (profile[row, 0] * extent)[:, None]) * size

    turned(kit, at, profile[:, :2], rgb("fffdf8"), sides, stuff, axis, squeeze)
    a = np.tile(np.arange(sides) * TAU / sides, len(profile))
    crease = (0.5 - 0.5 * np.cos(a * 8))**1.65
    crease *= np.clip(np.repeat(profile[:, 0], sides) * 9, 0, 1)
    kit.c[-1] -= crease[:, None] * np.array([0.20, 0.31, 0.36])


def puff():
    out = Kit()
    cream(out, ZERO, 1.025, turn(pitch=-math.pi / 2))
    return out


def splat():
    out = Kit()

    def spread(v, a, row):
        r = 0.355 + 0.046 * np.sin(4 * a + 0.34)
        for direction, width, length in [(0.24, 0.32, 0.19), (1.08, 0.29, 0.18), (1.75, 0.14, 0.25),
                                         (2.49, 0.25, 0.19), (3.11, 0.22, 0.095), (3.88, 0.31, 0.21),
                                         (4.79, 0.20, 0.16), (5.73, 0.23, 0.245)]:
            r += length * np.exp((np.cos(a - direction) - 1) / (width * width))
        v[:, [0, 2]] *= r[:, None]
        v[:, 1] *= 1.0 + np.hypot(v[:, 0], v[:, 2]) * (0.21 * np.sin(7 * a) + 0.23 * np.cos(5 * a))
        return v

    turned(out, ZERO, [(0, 0.007), (0.94, 0.007), (1, 0.026), (0.95, 0.054),
                       (0.73, 0.077), (0.49, 0.098), (0, 0.115)], MILK_WHITE, 72, SHINY, shape=spread)
    cream(out, (-0.012, 0.115, 0.015), (0.681, 0.319, 0.681), turn(yaw=0.65), sides=48)
    for x, z, r in [(-0.48, 0.405, 0.070), (-0.348, -0.403, 0.042), (0.549, 0.213, 0.086),
                    (0.301, 0.503, 0.035), (0.191, -0.559, 0.054)]:
        ball(out, (x, 0.016, z), (r, r * 0.51, r * 0.83), MILK_WHITE, SHINY, sides=10, rows=5)
    return out


def clean(part):
    """Weld pole vertices, keeping deliberate seams between colours."""
    v, f, c, uv = part.arrays()
    assert np.isfinite(v).all() and np.isfinite(c).all() and np.isfinite(uv).all()
    _, i, index = np.unique(np.hstack((v, c, uv)).round(8), axis=0, return_index=True, return_inverse=True)
    v, c, uv = v[i], c[i], uv[i]
    f = index.ravel()[f]
    f = f[np.linalg.norm(triangle_normals(v, f), axis=1) > 1e-9]
    assert len(np.unique(np.sort(f, axis=1), axis=0)) == len(f)
    out = Kit()
    out.add(v, f, c, uv)
    return out


def things():
    frame, axle = pin_frame()
    roller, satin = pin()
    gun, ribbons = piping_bag()
    spring, button = plunger()
    return [
        {"Yoke": (frame, ZERO), "Axle": (axle, (0, TYRE, TRACK)),
         "Roller": (roller, (0, AXLE, 0)), "Sash": (satin, (0, AXLE, 0))},
        {"Carriage": (carriage(), ZERO), "Bag": (gun, (0, GUN, 0)), "Bow": (ribbons, (0, GUN, 0)),
         "Spring": (spring, (0, GUN, NECK)), "Button": (button, (0, GUN, NECK - COIL))},
        {"Puff": (puff(), ZERO)}, {"Splat": (splat(), ZERO)},
    ]


def build(check):
    pieces = {}
    for group in things():
        placed = {}
        for name, (part, at) in group.items():
            kit = clean(part)
            kit.v[0] += at
            placed[name] = kit
        neighbours = list(placed.values())
        if "Axle" in placed:
            back = Kit()
            back.merge(placed["Axle"], at=(0, 0, -2 * TRACK))
            neighbours.append(back)
        if not check:
            shade(placed.values(), neighbours, rays=16, reach=0.35)
        v = np.vstack([k.v[0] for k in neighbours])
        print(", ".join(group), "bounds", v.min(axis=0).round(3), v.max(axis=0).round(3))
        if "Yoke" in placed:
            assert np.isclose(np.ptp(v[:, 0]), 2.35) and np.ptp(v[:, 2]) < 1.55 and np.isclose(v[:, 1].min(), 0)
        if "Bag" in placed:
            assert np.ptp(v[:, 0]) < 1.7 and np.ptp(v[:, 2]) < 2.2 and np.isclose(v[:, 1].min(), 0)
            assert np.isclose(v[:, 2].max(), 1.23)
        for name, part in placed.items():
            part.v[0] -= group[name][1]
            part.uv[0][:, 0] = 0.25 + part.uv[0][:, 0] * 0.75
            pieces[name] = part
    count = sum(len(k.f[0]) for k in pieces.values())
    print(count, "triangles")
    assert count < 120000
    if not check:
        save("siege", pieces, sharp=52)


if __name__ == "__main__":
    build("--check" in sys.argv)
