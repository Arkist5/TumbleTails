"""Track hardware for the Express. These mount directly onto the parent model."""
import math

import numpy as np

from works import (
    ABYSS, BLACK, BOW, BRASS, BRONZE, CARBON, CORAL, CREAM, ENAMEL, GILT, GLASS,
    GOLD, I, IRON, NIGHT, PALE, PEWTER, POPPY, PORT, RED, SATIN, STEEL, TAU, TWINS,
    UP, Z, Rail, blend, rgb, turn,
)


def piston():
    """A single draw for the moving brass rod. Pin spacing is exactly 3.72 m."""
    g = Rail()
    # Z starts at -35 mm rather than half-depth to clear the wheel bosses.
    g.box((0, 0, 0.028), (3.694, 0.296, 0.12), STEEL, 0.122, ENAMEL, steps=3)
    g.box((0, 0, 0.078), (3.643, 0.247, 0.095), BRASS, 0.096, ENAMEL)
    g.box((0, 0, 0.117), (3.335, 0.157, 0.046), RED, 0.073, ENAMEL, steps=3)
    g.box((0, 0, 0.133), (3.204, 0.077, 0.027), CORAL, 0.036, ENAMEL)
    for side in TWINS:
        x = side*1.86
        first = len(g.v)
        outer = 0.298 if side < 0 else 0.30
        g.turned((x, 0, 0), [(0, -0.035), (0.274, -0.035), (0.30, -0.012),
                              (outer, 0.075), (0.27, 0.114), (0, 0.114)], CARBON, n=28, spin=Z)
        g.drum((x, 0, 0.116), 0.269, 0.081, GOLD, 0.017, ENAMEL, n=28, spin=Z)
        g.drum((x, 0, 0.153), 0.177, 0.023, BRONZE, 0.006, ENAMEL, n=20, spin=Z)
        g.drum((x, 0, 0.164), 0.132, 0.032, PEWTER, 0.009, ENAMEL, n=6, spin=Z)
        g.drum((x, 0, 0.179), 0.066, 0.012, IRON, 0.004, ENAMEL, n=16, spin=Z)
        for j in range(6):
            a = j*TAU/6
            g.stud((x+0.21*math.cos(a), 0.21*math.sin(a), 0.157), 0.03, BRASS, ENAMEL, n=6)
        if side < 0:
            # At a shared crank the leading pin nests inside the preceding link.
            for part in g.v[first:]:
                part[:, 2] *= 0.96
    return g


def coupler():
    """Two plates share a hinge at X=0. The last 12 cm tuck under each car."""
    g = Rail()
    g.box((0, -0.581, 0), (1.323, 0.438, 1.108), CARBON, 0.137, ENAMEL)
    g.box((0, -0.391, 0), (1.292, 0.192, 1.421), BRONZE, 0.057, GILT)
    g.drum((0, -0.516, 0), 0.199, 1.643, BLACK, 0.035, n=20, spin=Z)
    for side in TWINS:
        g.drum((0, -0.516, side*0.821), 0.154, 0.089, BRASS, 0.016, GILT, n=8, spin=Z)
    # The hinge seats 4 mm below the walking surface. Staggered knuckles stop
    # short of the end plates so they don't sparkle against the end caps.
    g.drum((0, -0.133, 0), 0.098, 2.36, BRASS, 0.016, GILT, n=16, spin=Z)
    for i in range(9):
        g.drum((0, -0.133, (i-4)*0.248), 0.129, 0.235, IRON if i%2 else STEEL,
               0.017, ENAMEL, n=16, spin=Z)
    half = Rail()
    half.board((0.367, -0.212, 0), (0.596, 0.256, 2.318), ABYSS, 0.067, ENAMEL)
    half.board((0.393, -0.107, 0), (0.536, 0.144, 2.282), STEEL, 0.049, ENAMEL)
    # Attach the tread to the bevel rather than laying a second plane over the roof.
    half.plaque((0.389, -0.074, 0), [(x-0.389, y+0.074) for x, y in
                ((0.11, -0.028), (0.13, 0), (0.55, 0), (0.67, -0.061),
                 (0.67, -0.122), (0.142, -0.128), (0.11, -0.087))],
                2.177, IRON, 0.008, ENAMEL)
    # Raised rubber ribs rise from the recess only as far as the plane of the deck.
    half.v[-1][half.v[-1][:, 1] > -0.018, 1] = -0.018
    for i in range(-4, 5):
        half.board((0.34, -0.021, i*0.195), (0.337, 0.042, 0.136), CARBON,
                   0.032, SATIN)
        half.v[-1][:, 2] += (half.v[-1][:, 0] - 0.34)*0.226
    for side in TWINS:
        half.board((0.323, -0.052, side*1.034), (0.417, 0.097, 0.239), GOLD,
                   0.033, GILT)
        for x in (0.211, 0.433):
            half.stud((x, -0.019, side*1.034), 0.038, IRON, ENAMEL, UP, 6)
        half.box((0.396, -0.33, side*0.778), (0.311, 0.24, 0.252), IRON, 0.04, ENAMEL)
    g.place(half)
    g.place(half, spin=turn(math.pi))
    return g


def lamp():
    g = Rail()
    g.turned((0, 0, 0), [(0, 0), (0.236, 0), (0.271, 0.022), (0.279, 0.071),
                         (0.264, 0.094), (0.241, 0.105), (0.232, 0.156), (0, 0.166)], NIGHT)
    g.drum((0, 0.115, 0), 0.262, 0.064, RED, 0.014, n=24)
    g.hoop((0, 0.14, 0), 0.241, 0.026, BRASS, n=24)
    g.turned((0, 0, 0), [(0, 0.159), (0.151, 0.159), (0.188, 0.191), (0.213, 0.249),
                         (0.217, 0.417), (0.214, 0.594), (0.202, 0.664), (0.154, 0.7), (0, 0.7)],
             PALE, GLASS, n=24)
    g.c[-1] = blend(rgb("f77719"), PALE,
                    np.clip(1 - ((g.v[-1][:, 1]-0.419)/0.238)**2, 0, 1))
    for y in (0.205, 0.65):
        g.hoop((0, y, 0), 0.232, 0.028, GOLD, n=24)
    # Bent guard ribs and two crossed stays over the light.
    for side in TWINS:
        for s in TWINS:
            g.bent([(side*r, h, s*z) for h, r, z in
                    [(0.161, 0.159, 0.103), (0.238, 0.199, 0.146),
                     (0.623, 0.199, 0.146), (0.707, 0.159, 0.103)]], 0.019, ABYSS, ENAMEL)
            path = [(0.243*math.sin(a), 0.426+side*a*0.267, 0.243*s*math.cos(a))
                    for a in np.linspace(-0.859, 0.859, 11)]
            g.pipe(path, 0.014, BRONZE, GILT, n=6)
    g.turned((0, 0, 0), [(0, 0.671), (0.236, 0.671), (0.299, 0.701), (0.30, 0.729),
                         (0.246, 0.789), (0.176, 0.818), (0.14, 0.874), (0, 0.874)],
             NIGHT, n=28)
    g.hoop((0, 0.718, 0), 0.284, 0.016, GOLD, n=28)
    g.drum((0, 0.849, 0), 0.174, 0.079, CORAL, 0.014, n=20)
    g.drum((0, 0.892, 0), 0.176, 0.042, BRASS, 0.014, GILT, n=20)
    for i in range(8):
        a = i*TAU/8
        g.box((0.174*math.sin(a), 0.847, 0.174*math.cos(a)),
              (0.061, 0.028, 0.01), BLACK, 0.009, ENAMEL, turn(a), 1)
    g.hoop((0, 0.937, 0), 0.049, 0.014, GOLD, n=16, spin=Z)
    return g


def bumper():
    g = Rail()
    for side in TWINS:
        x = side*1.035
        g.board((x, 0.04, 0), (0.456, 0.08, 0.32), ABYSS, 0.057, ENAMEL)
        g.board((x, 0.084, 0), (0.318, 0.036, 0.275), BRASS, 0.049, GILT)
        g.drum((x, 0.211, 0), 0.071, 0.246, IRON, 0.018, n=12)
        a = np.linspace(0, 6*math.pi, 47)
        path = np.stack((x+0.111*np.cos(a), np.linspace(0.107, 0.324, len(a)), 0.111*np.sin(a)), 1)
        g.pipe(path, 0.024, PEWTER, GILT, n=6)
        g.drum((x, 0.315, 0), 0.151, 0.074, BRONZE, 0.016, GILT, n=16)
        for s in TWINS:
            g.stud((x+s*0.188, 0.082, 0), 0.028, GOLD, spin=UP)
    g.box((0, 0.519, 0), (2.82, 0.393, 0.279), PORT, 0.107, ENAMEL, steps=4)
    g.box((0, 0.549, 0), (2.61, 0.362, 0.286), POPPY, 0.089, ENAMEL, steps=3)
    for i in range(-3, 4):
        # Wrap the reflective tape all the way over the beam for high cameras.
        g.moulding((i*0.324, 0.549, 0), [(0.296, 0.372, 0.055, -0.067),
                   (0.296, 0.372, 0.055, 0.067)], CREAM, SATIN, BOW, steps=3, close=True)
        g.v[-1][:, 0] += (g.v[-1][:, 1]-0.549)*0.525
    for x in (-1.308, 1.308):
        g.box((x, 0.514, 0), (0.194, 0.389, 0.32), IRON, 0.065, ENAMEL, steps=3)
        for side in TWINS:
            g.stud((x, 0.514, side*0.158), 0.053, BRASS, spin=I if side > 0 else turn(math.pi), n=6)
    return g
