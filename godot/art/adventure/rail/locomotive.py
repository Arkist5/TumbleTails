"""The full-size star on the line. Coordinate axes match the live train."""
import math

import numpy as np

from carriages import chassis
from engine_cab import cab
from works import (
    ABYSS, BLACK, BOW, BRASS, BRONZE, CARBON, COPPER, CORAL, DRIVERS,
    ENAMEL, GILT, GLASS, GOLD, HONEY, I, INK, IRON, LAMP, MAPLE, MILK, NIGHT,
    PALE, PEWTER, POPPY, PORT, RED, SATIN, STEEL, TAU, TWINS, UP, X, Z,
    Rail, blend, turn,
)

BOILER = -0.801
STACK = 3.30


def running_board(g):
    chassis(g, 12.349, -0.67, DRIVERS)
    for y, length, width, h, colour, finish in [
            (-2.856, 12.443, 8.147, 0.399, ABYSS, ENAMEL),
            (-2.858, 12.452, 8.17, 0.066, BRASS, GILT),
            (-2.531, 12.588, 8.466, 0.541, CORAL, ENAMEL),
            (-2.265, 12.626, 8.598, 0.152, GOLD, GILT),
            (-2.123, 12.537, 8.433, 0.182, PORT, ENAMEL),
            (-2.058, 12.444, 8.297, 0.083, HONEY, SATIN)]:
        g.board((-0.782, y, 0), (length, h, width), colour, 0.45, finish, steps=5)
    # Planked walkways on both sides of the boiler.
    for side in TWINS:
        outward = I if side > 0 else turn(math.pi)
        for j in range(5):
            z = side*(1.906+j*0.477)
            g.board((1.323, -2.002, z), (7.601, 0.052, 0.469), MAPLE if j%2 else HONEY, 0.035)
        g.box((-0.802, -2.666, side*4.227), (11.742, 0.057, 0.061), RED, 0.021, ENAMEL)
        for x in np.linspace(-6.4, 4.826, 16):
            g.stud((x, -2.504, side*4.232), 0.071, GOLD, spin=outward)
        for x in (-5.455, 0.031, 4.371):
            g.box((x, -2.463, side*4.237), (0.102, 0.687, 0.083), BRASS, 0.027, GILT)


def pilot(g):
    """A V-shaped pilot of red slats capped with a heavy brass keel."""
    g.box((5.739, -2.455, 0), (6.934, 0.526, 0.649), RED, 0.137, ENAMEL, BOW)
    g.box((5.834, -2.194, 0), (6.974, 0.099, 0.518), CORAL, 0.039, ENAMEL, BOW)
    for side in TWINS:
        def point(t):
            return np.array((7.004-0.928*t, -3.813, 2.783*t*side))

        g.beam(point(0), point(1), 0.326, 0.309, CORAL, ENAMEL, 0.055)
        g.beam(point(0) + (0.154, 0, 0), point(1) + (0.154, 0, 0),
               0.068, 0.049, GOLD, GILT)
        for j in range(7):
            if side < 0 and j == 0:
                continue
            t = j / 6
            cap = (6.013, -2.514, 2.832*t*side)
            g.beam(point(t), cap, 0.197, 0.206, GOLD if j == 0 else POPPY,
                   GILT if j == 0 else ENAMEL, 0.048)
        for t in (0.106, 0.879):
            g.stud(point(t) + (0.139, -0.011, 0.048*side), 0.085, BRASS,
                   spin=turn(TAU/4-side*0.32))
        # Buffer heads, tucked under the pair of outboard marker lights.
        z = 2.837*side
        g.drum((6.121, -2.426, z), 0.232, 0.452, STEEL, 0.042, ENAMEL, spin=X)
        g.drum((6.319, -2.426, z), 0.386, 0.239, CARBON, 0.064, spin=X)
        g.drum((6.437, -2.426, z), 0.283, 0.099, IRON, 0.039, spin=X)
        g.hoop((6.441, -2.426, z), 0.269, 0.018, BRASS, n=18, spin=X)
        g.box((5.165, -1.978, side*3.313), (0.404, 0.166, 0.382), BRONZE, 0.052, GILT)
        g.drum((5.194, -1.727, side*3.313), 0.282, 0.367, CORAL, 0.043, spin=X)
        g.hoop((5.373, -1.727, side*3.313), 0.254, 0.046, GOLD, spin=X)
        g.orb((5.386, -1.727, side*3.313), (0.111, 0.224, 0.224), PALE, GLASS, n=16)


def boiler(g):
    # A broad, short boiler preserves the silhouette of the toy on the chart.
    g.turned((0, BOILER, 0), [(0, -2.91), (2.023, -2.91), (2.047, -2.698), (2.047, 4.142),
                              (2.021, 4.731), (0, 4.731)], NIGHT, n=56, spin=X)
    shade = (g.v[-1][:, 1]-BOILER) / 2.047
    g.c[-1] = blend(ABYSS, INK, np.clip(0.459 + shade*0.412, 0.05, 1))
    g.turned((0, BOILER, 0), [(2.031, 4.096), (2.109, 4.201), (2.109, 5.067), (1.95, 5.087)],
             ABYSS, n=52, spin=X)
    for x in (-2.497, -0.658, 1.987, 4.229):
        g.turned((x, BOILER, 0), [(2.022, -0.181), (2.076, -0.166), (2.117, -0.099),
                                  (2.117, 0.099), (2.076, 0.166), (2.023, 0.181)],
                 BRASS, GILT, n=48, spin=X)
        g.turned((x, BOILER, 0), [(2.105, -0.044), (2.122, -0.031), (2.122, 0.031), (2.105, 0.044)],
                 GOLD, GILT, n=48, spin=X)
    # Thin sweeping handrails on the upper half of the shell.
    for side in TWINS:
        z = side*1.828
        g.bent([(-2.78, 0.474, z-0.093*side), (-2.56, 0.474, z), (4.113, 0.474, z),
                (4.455, 0.423, z-0.072*side)], 0.049, GOLD)
        for x in (-2.351, -0.732, 2.021, 4.118):
            g.rod((x, 0.29, z-0.218*side), (x, 0.474, z), 0.061, BRASS, GILT)
            g.orb((x, 0.474, z), 0.087, BRASS, GILT, n=10, rows=6)


def smokebox(g):
    """Star door and headlight. The outer dogs catch the light in a moving profile."""
    at = np.array((0, BOILER, 0))
    g.turned(at, [(2.039, 4.852), (2.153, 4.883), (2.213, 4.995), (2.213, 5.233),
                  (2.137, 5.316), (1.908, 5.316), (1.881, 5.275), (0, 5.275)],
             GOLD, GILT, n=56, spin=X)
    g.drum((5.323, BOILER, 0), 1.943, 0.289, BLACK, 0.073, n=56, spin=X)
    g.drum((5.463, BOILER, 0), 1.571, 0.129, NIGHT, 0.05, n=48, spin=X)
    g.hoop((5.494, BOILER, 0), 1.482, 0.068, BRASS, n=48, spin=X, sides=8)
    g.hoop((5.523, BOILER, 0), 1.306, 0.019, GOLD, n=48, spin=X)
    g.star((5.542, BOILER, 0), 1.219, BRONZE, GILT, BOW, inner=0.544)
    g.star((5.662, BOILER, 0), 1.129, GOLD, GILT, BOW, inner=0.515)
    for i in range(16):
        a = (i+0.5)*TAU/16
        at = (5.459, BOILER+1.752*math.cos(a), 1.752*math.sin(a))
        g.stud(at, 0.098, GOLD, spin=BOW, n=8)
    for side in TWINS:
        g.box((5.453, BOILER, side*1.904), (0.467, 0.179, 0.238), BRASS, 0.069, GILT, BOW)
        g.drum((5.479, BOILER, side*2.064), 0.115, 0.381, BRONZE, 0.036, GILT, n=12)
    g.box((5.064, 1.356, 0), (0.615, 0.447, 0.839), BRASS, 0.113, GILT)
    lamp = np.array((0, 1.802, 0))
    g.turned(lamp, [(0, 4.458), (0.368, 4.478), (0.502, 4.598), (0.537, 4.779),
                    (0.537, 5.317), (0.479, 5.437), (0, 5.437)], CORAL, n=32, spin=X)
    g.drum((5.413, 1.802, 0), 0.573, 0.166, BRASS, 0.046, GILT, n=32, spin=X)
    g.hoop((5.504, 1.802, 0), 0.501, 0.065, GOLD, n=32, spin=X, sides=8)
    g.orb((5.486, 1.802, 0), (0.468, 0.211, 0.468), MILK, LAMP, n=28, rows=12, spin=X)
    for side in TWINS:
        g.drum((5.075, 1.788, side*0.529), 0.115, 0.104, GOLD, 0.023, GILT, n=12, spin=Z)


def funnel(g):
    """Flared trumpet. Put the live steam just above the (3.3,4,0) throat."""
    mid = (STACK, 0, 0)
    g.turned(mid, [(0, 0.768), (1.054, 0.768), (1.058, 1.213), (0.956, 1.366),
                   (0.756, 1.409), (0, 1.42)], ABYSS, n=36)
    g.drum((STACK, 1.338, 0), 1.017, 0.132, BRASS, 0.037, GILT, n=36)
    for i in range(12):
        a = i*TAU/12
        g.stud((STACK+0.864*math.cos(a), 1.409, 0.864*math.sin(a)), 0.058, PALE, spin=UP)
    g.turned(mid, [(0.779, 1.388), (0.787, 1.484), (0.676, 1.651), (0.635, 1.793),
                   (0.635, 2.358), (0.68, 2.598), (0.859, 2.949), (1.096, 3.314),
                   (1.147, 3.411), (1.148, 3.803), (0.903, 3.848), (0.789, 3.611),
                   (0.747, 3.302), (0, 3.271)], NIGHT, n=44)
    g.drum((STACK, 1.488, 0), 0.803, 0.133, GOLD, 0.026, GILT, n=32)
    g.drum((STACK, 2.46, 0), 0.706, 0.134, BRASS, 0.032, GILT, n=32)
    g.hoop((STACK, 2.597, 0), 0.678, 0.033, GOLD, n=32)
    g.turned(mid, [(1.109, 3.36), (1.185, 3.384), (1.199, 3.473), (1.162, 3.534),
                   (1.113, 3.543)], BRASS, GILT, n=44)
    g.turned(mid, [(1.117, 3.528), (1.166, 3.561), (1.166, 3.78), (1.126, 3.799)],
             CORAL, n=44)
    g.turned(mid, [(1.092, 3.687), (1.211, 3.753), (1.229, 3.869), (1.166, 3.962),
                   (1.073, 4.0), (0.909, 4.0), (0.853, 3.952), (0.84, 3.862),
                   (0.893, 3.731)], GOLD, GILT, n=48)
    g.turned(mid, [(0.855, 3.899), (0.789, 3.702), (0.732, 3.475), (0, 3.46)], BLACK, n=40)
    for i in range(16):
        a = i*TAU/16
        g.stud((STACK+1.166*math.sin(a), 3.644, 1.166*math.cos(a)), 0.052,
               GOLD, spin=turn(a))


def dome(g):
    """Lapped brass dome and a smaller pressure bonnet at the rear of the boiler."""
    at = (0.61, 0, 0)
    g.turned(at, [(0, 0.907), (0.899, 0.907), (0.936, 1.287), (0.851, 1.427),
                  (0, 1.438)], RED, n=32)
    g.drum((0.61, 1.409, 0), 0.897, 0.091, GOLD, 0.021, GILT, n=32)
    g.turned(at, [(0.816, 1.444), (0.813, 1.514), (0.748, 1.647), (0.687, 1.731),
                  (0.687, 2.039), (0.669, 2.199), (0.575, 2.348), (0.389, 2.449),
                  (0.212, 2.491), (0, 2.491)], BRASS, GILT, n=36)
    g.hoop((0.61, 1.786, 0), 0.688, 0.041, GOLD, n=32)
    g.hoop((0.61, 2.119, 0), 0.671, 0.024, GOLD, n=32)
    g.drum((0.61, 2.505, 0), 0.205, 0.111, BRONZE, 0.031, GILT, n=16)
    g.drum((0.61, 2.58, 0), 0.181, 0.071, GOLD, 0.024, GILT, n=16)
    g.turned((-1.603, 0, 0), [(0, 1.005), (0.592, 1.005), (0.601, 1.295),
                             (0.503, 1.471), (0.486, 1.757), (0.379, 1.979),
                             (0, 2.043)], INK, n=24)
    g.drum((-1.603, 1.447, 0), 0.563, 0.116, GOLD, 0.02, GILT)
    g.hoop((-1.603, 1.796, 0), 0.45, 0.059, BRASS)
    g.drum((-1.603, 2.012, 0), 0.312, 0.133, BRASS, 0.031, GILT, n=12)


def pump(g):
    """One outboard cylinder, crosshead and polished slide, above the running board."""
    x, y, z = 3.215, -1.426, 3.133
    g.box((x, -1.926, z), (2.333, 0.197, 0.746), IRON, 0.072, ENAMEL)
    g.drum((x, y, z), 0.478, 2.296, NIGHT, 0.069, n=24, spin=X)
    g.drum((x, y, z), 0.489, 1.335, INK, 0.019, n=24, spin=X)
    for side in TWINS:
        g.drum((x+0.711*side, y, z), 0.506, 0.104, BRASS, 0.022, GILT, n=24, spin=X)
        g.drum((x+1.021*side, y, z), 0.526, 0.257, RED, 0.045, n=24, spin=X)
        g.drum((x+1.158*side, y, z), 0.489, 0.095, BRASS, 0.032, GILT, n=24, spin=X)
        g.drum((x+1.219*side, y, z), 0.325, 0.129, BRONZE, 0.03, GILT, n=16, spin=X)
        g.drum((x+1.295*side, y, z), 0.21, 0.082, GOLD, 0.019, GILT, n=12, spin=X)
        for i in range(8):
            a = i*TAU/8
            g.stud((x+1.206*side, y+0.402*math.cos(a), z+0.402*math.sin(a)), 0.039,
                   PALE, spin=turn(side*TAU/4), n=6)
    # Rear bearing, sliding rail and oilers.
    g.box((-1.514, -1.873, z), (1.284, 0.294, 0.713), IRON, 0.061, ENAMEL)
    g.drum((-1.506, y, z), 0.385, 1.187, RED, 0.053, n=20, spin=X)
    for t in (-1.963, -1.015):
        g.drum((t, y, z), 0.406, 0.142, BRASS, 0.023, GILT, n=20, spin=X)
    g.drum((-1.506, y, z), 0.407, 0.527, NIGHT, 0.034, n=20, spin=X)
    g.drum((0.402, y, z), 0.134, 2.793, PEWTER, 0.014, GILT, n=16, spin=X)
    for k in TWINS:
        g.drum((0.5, y+k*0.257, z), 0.052, 3.047, BRASS, 0.009, GILT, n=10, spin=X)
    for t in (-0.818, 1.81):
        g.drum((t, y, z), 0.297, 0.182, BRONZE, 0.032, GILT, n=16, spin=X)
    g.box((-0.031, y, z), (0.468, 0.659, 0.416), ABYSS, 0.092, ENAMEL)
    g.drum((-0.031, y, z+0.221), 0.166, 0.082, GOLD, 0.014, GILT, n=12, spin=Z)
    g.stud((-0.031, y, z+0.269), 0.102, IRON, ENAMEL)
    g.drum((0.5, -1.949, 3.918), 0.066, 8.163, BRASS, 0.014, GILT, n=10, spin=X)
    for t in np.linspace(-2.987, 4.015, 6):
        g.drum((t, -1.955, 3.918), 0.105, 0.123, ABYSS, 0.019, n=12, spin=X)


def steam_lines(g):
    """Feed from the dome winds around the boiler and into the cylinder."""
    # Follow the quarter-circle instead of using a straight segment through the tank.
    curve = [(0.61, 1.956, 0.61), (0.61, 1.929, 0.869), (0.61, 1.782, 1.061),
             (0.61, 1.549, 1.167)]
    curve += [(0.61, BOILER+2.37*math.cos(a), 2.37*math.sin(a))
              for a in np.linspace(0.548, 1.562, 13)]
    g.pipe(curve, 0.083, COPPER, GILT, n=10)
    g.drum((0.61, 1.949, 0.722), 0.147, 0.111, GOLD, 0.025, GILT, n=12, spin=Z)
    g.drum((0.61, 1.594, 1.155), 0.115, 0.085, BRASS, 0.017, GILT, n=12)
    g.drum((0.61, -0.659, 2.361), 0.147, 0.232, GOLD, 0.021, GILT, n=12)

    g.rod((-2.79, -0.786, 2.363), (3.135, -0.786, 2.363), 0.112, BRASS, GILT, n=12)
    g.bent([(3.112, -0.786, 2.363), (3.319, -0.786, 2.394), (3.469, -0.786, 2.579),
            (3.477, -0.786, 2.944), (3.477, -0.812, 3.057), (3.477, -0.93, 3.124),
            (3.477, -1.081, 3.124)], 0.111, BRASS, n=12)
    g.drum((3.477, -0.963, 3.124), 0.179, 0.103, GOLD, 0.016, GILT, n=12)
    for x in (-2.636, -1.506, -0.566, 0.61, 1.995, 3.042):
        g.drum((x, -0.786, 2.363), 0.157, 0.172, COPPER, 0.025, GILT, n=16, spin=X)
        if x in (-0.566, 1.995):
            g.box((x, -0.787, 2.197), (0.139, 0.126, 0.302), ABYSS, 0.02, ENAMEL)
    g.bent([(-2.79, -1.118, 2.217), (-2.18, -1.118, 2.217), (-1.799, -0.95, 2.292),
            (-1.557, -0.859, 2.509), (-1.53, -0.855, 2.966), (-1.53, -0.918, 3.112),
            (-1.53, -1.108, 3.131)], 0.088, COPPER, n=10)
    g.drum((-1.53, -1.031, 3.131), 0.157, 0.116, GOLD, 0.017, GILT, n=12)
    # Small, conspicuously mechanical shutoff. It is part of the scenery.
    g.drum((-0.566, -0.786, 2.482), 0.083, 0.342, STEEL, 0.015, GILT, n=12, spin=Z)
    g.hoop((-0.566, -0.786, 2.657), 0.207, 0.042, POPPY, ENAMEL, n=20, spin=Z)
    for i in range(4):
        a = (i+0.5)*TAU/4
        g.rod((-0.566, -0.786, 2.657), (-0.566+0.21*math.cos(a), -0.786+0.21*math.sin(a), 2.657),
              0.028, RED, n=7)
    g.drum((-0.566, -0.786, 2.686), 0.077, 0.086, GOLD, 0.016, GILT, n=8, spin=Z)


def engine():
    g = Rail()
    running_board(g)
    cab(g)
    boiler(g)
    pilot(g)
    smokebox(g)
    funnel(g)
    dome(g)
    side = Rail()
    pump(side)
    steam_lines(side)
    g.place(side)
    v, f, c, uv = side.arrays()
    g.add(v * (1, 1, -1), f[:, ::-1], c, uv)
    return g
