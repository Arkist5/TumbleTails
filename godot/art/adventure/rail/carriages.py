"""Two playable car bodies. All windows and grab handles sit below the roofline."""
import math

import numpy as np

from decks import roof
from works import (
    ABYSS, BLACK, BLUE, BRASS, BRONZE, CARBON, CAR_AXLES, CHESTNUT, COPPER, CORAL,
    CREAM, DEEP, ENAMEL, GILT, GLASS, GOLD, HONEY, I, INK, IRON, NIGHT, PALE,
    PARCHMENT, POPPY, PORT, RED, SATIN, STEEL, TAU, TEAL, TWINS, UP, X, Z, Rail,
    badge, blend, rgb, turn,
)


def chassis(g, length=10.44, mid=0, axles=CAR_AXLES):
    """An inset longitudinal box girder, behind the rotating wheels and rods."""
    g.board((mid, -3.285, 0), (length, 0.564, 5.73), CARBON, 0.153, ENAMEL)
    g.board((mid, -3.528, 0), (length-0.55, 0.144, 5.42), BLACK, 0.065)
    for side in TWINS:
        g.box((mid, -3.274, side*2.874), (length-0.346, 0.355, 0.109), IRON, 0.045, ENAMEL)
        for x in np.linspace(-length/2+0.46, length/2-0.46, 5):
            g.box((mid+x, -3.257, side*2.943), (0.154, 0.459, 0.117), ABYSS, 0.039, ENAMEL, steps=1)
        for i in (-1, 0, 1):
            g.stud((mid + i*1.15, -3.319, side*2.928), 0.067, COPPER,
                   spin=I if side > 0 else turn(math.pi), n=6)
        for x in axles:
            # Bearing saddles meet the live, 0.17 m radius axle just below the box.
            g.box((x, -3.716, side*2.63), (0.718, 0.544, 0.474), IRON, 0.096, ENAMEL, steps=1)
            g.box((x, -3.944, side*2.631), (0.524, 0.186, 0.485), BLACK, 0.045, ENAMEL, steps=1)
            for s in TWINS:
                g.stud((x+0.203*s, -3.721, side*2.87), 0.056, STEEL, ENAMEL,
                       I if side > 0 else turn(math.pi), n=6)


def saloon(cushion=RED, blind=False):
    """Backlit amber compartment with gathered curtains and buttoned seat backs."""
    g = Rail()
    g.box((0, 0, 0.009), (1.686, 1.67, 0.113), ABYSS, 0.299, ENAMEL, steps=3)
    g.lip((0, 0, 0.06), 1.613, 1.604, 0.274, 0.079, 0.059, GOLD)
    g.box((0, 0, 0.089), (1.407, 1.397, 0.067), PARCHMENT, 0.174, GLASS, steps=3)
    pane = g.v[-1]
    g.c[-1] = blend(rgb("e38947"), rgb("ffe8a9"),
                    np.clip(0.73 + 0.36*pane[:, 1] - 0.48*np.abs(pane[:, 0]), 0, 1))
    # The muntins are set into the glass, behind the drapes.
    g.box((0, 0, 0.13), (0.045, 1.4, 0.025), COPPER, 0.007, GILT, steps=1)
    g.box((0, 0.317, 0.135), (1.42, 0.048, 0.026), COPPER, 0.007, GILT, steps=1)
    if blind:
        g.box((0, 0.58, 0.153), (1.21, 0.212, 0.023), RED, 0.029, SATIN, steps=1)
        g.rod((-0.627, 0.48, 0.158), (0.627, 0.48, 0.158), 0.024, GOLD, GILT, n=6)
    for side in TWINS:
        t = np.linspace(0, 1, 7)
        s = np.linspace(0, 1, 9)
        u, v = np.meshgrid(t if side > 0 else t[::-1], s)
        gather = 1 - np.exp(-22*(v - 0.38)**2)
        width = 0.108 + (0.101 + 0.23*v**3)*gather
        x = (0.693 - width + u*width) * side
        y = (v-0.5) * (1.383 - 0.057*u**5)
        pleat = np.cos(5*math.pi*u + 2.3*v)
        z = 0.162 + 0.016*gather + 0.017*pleat
        tint = blend(PORT, POPPY, (0.49 + 0.45*pleat) * (0.63 + 0.37*v))
        g.patch(np.stack((x, y, z), 2), tint)
        g.box((side*0.637, -0.168, 0.186), (0.166, 0.078, 0.046), GOLD, 0.017, GILT, steps=1)
        g.box((side*0.248, -0.551, 0.159), (0.458, 0.39, 0.103), cushion, 0.126)
        g.c[-1] *= 1 - 0.31 * np.clip(-g.v[-1][:, 1:2]-0.35, 0, 0.4)*2.5
        g.stud((side*0.248, -0.498, 0.212), 0.037, GOLD, n=6)
        g.pipe([(side*x, y, 0.204) for x, y in ((0.072, -0.48), (0.125, -0.407),
                                               (0.371, -0.407), (0.424, -0.48))],
               0.012, BRASS, GILT, n=5)
    g.box((0, -0.761, 0.134), (1.646, 0.092, 0.241), BRASS, 0.029, GILT)
    return g


def vestibule():
    """A pair of enamelled doors with small amber lights and gilt handles."""
    door = Rail()
    door.box((0, 0, 0.011), (2.294, 2.519, 0.116), ABYSS, 0.216, ENAMEL)
    door.lip((0, 0, 0.061), 2.215, 2.463, 0.196, 0.091, 0.054, BRASS)
    for side in TWINS:
        x = side*0.492
        door.box((x, 0, 0.09), (0.949, 2.207, 0.078), RED, 0.079, ENAMEL)
        door.box((x, -0.644, 0.126), (0.773, 0.654, 0.042), PORT, 0.074, ENAMEL)
        door.box((x, -0.644, 0.143), (0.661, 0.531, 0.055), CORAL, 0.062, ENAMEL)
        door.arch((x, 0.364, 0.134), 0.796, 1.217, 0.073, GOLD, GILT)
        door.arch((x, 0.364, 0.172), 0.687, 1.102, 0.049, ABYSS)
        door.arch((x, 0.364, 0.192), 0.617, 1.038, 0.036, PALE, GLASS)
        door.box((x, 0.571, 0.217), (0.621, 0.041, 0.022), BRASS, 0.007, GILT, steps=1)
        door.stud((side*0.188, -0.305, 0.166), 0.076, GOLD)
        door.rod((side*0.188, -0.305, 0.208), (side*0.396, -0.305, 0.208), 0.036, GOLD, GILT, n=7)
        door.bent([(side*1.228, -0.465, 0), (side*1.228, -0.415, 0.13),
                   (side*1.228, 0.377, 0.13), (side*1.228, 0.427, 0)], 0.037, BRASS, n=7)
    return door


def coach():
    g = roof()
    chassis(g)
    # Curved saloon corners, a projecting roof cornice and the red running board.
    g.moulding((0, 0, 0), [(9.94, 7.75, 0.369, -2.841), (10.15, 7.894, 0.476, -2.682),
                            (10.15, 7.894, 0.476, -0.303), (9.96, 7.79, 0.374, -0.234)],
               NIGHT, ENAMEL, UP, 5, close=True)
    g.moulding((0, 0, 0), [(10.21, 7.956, 0.455, -0.504), (10.31, 8.056, 0.502, -0.442),
                            (10.545, 8.291, 0.605, -0.315), (10.598, 8.353, 0.623, -0.233)],
               INK, ENAMEL, UP, 5)
    g.moulding((0, 0, 0), [(10.139, 7.871, 0.439, -0.565), (10.283, 8.011, 0.476, -0.528),
                            (10.296, 8.024, 0.493, -0.474), (10.202, 7.934, 0.45, -0.45)],
               GOLD, GILT, UP, 5)
    for y, length, width, height, paint, finish in [
            (-2.901, 10.442, 8.194, 0.348, ABYSS, ENAMEL),
            (-2.751, 10.481, 8.229, 0.349, CORAL, ENAMEL),
            (-2.559, 10.336, 8.078, 0.071, GOLD, GILT),
            (-2.443, 10.174, 7.923, 0.044, BRASS, GILT)]:
        g.board((0, y, 0), (length, height, width), paint, 0.465, finish, steps=5)
    normal = saloon()
    green = saloon(DEEP, True)
    entry = vestibule()
    crest = badge()
    for side in TWINS:
        wall = Rail()
        for i in range(-2, 3):
            wall.place(green if i%2 else normal, (i*1.884, -1.474, 0))
        for i in range(-2, 2):
            x = (i+0.5)*1.884
            wall.box((x, -1.488, 0.03), (0.106, 1.873, 0.092), BLUE, 0.042, ENAMEL)
            for y in (-0.629, -2.307):
                wall.stud((x, y, 0.078), 0.043)
        for x in np.linspace(-4.417, 4.417, 13):
            if abs(x) > 0.6:
                wall.stud((x, -2.751, 0.164), 0.052, GOLD)
        wall.place(crest, (0, -2.633, 0.167), scale=0.659)
        g.place(wall, (0, 0, side*3.947), I if side > 0 else turn(math.pi))
        end = Rail()
        end.place(entry, (0, -1.611, 0))
        for s in TWINS:
            end.place(normal, (s*2.312, -1.474, 0))
            end.stud((s*3.179, -2.73, 0.161), 0.108, GOLD, n=12)
            end.stud((s*3.179, -2.73, 0.208), 0.072, CREAM, GLASS, n=12)
        g.place(end, (side*5.075, 0, 0), turn(side*TAU/4))
        for s in TWINS:
            g.drum((s*4.791, -1.505, side*3.697), 0.184, 2.036, RED, 0.02, n=12)
            for y in (-0.635, -2.331):
                g.drum((s*4.791, y, side*3.697), 0.202, 0.088, GOLD, 0.018, GILT, n=12)
    return g


def lattice(span, count, paint):
    """Warren truss, sitting just inboard of the timber bed."""
    g = Rail()
    top, bottom = -0.721, -2.439
    g.box((0, top, 0), (span+0.253, 0.245, 0.344), NIGHT, 0.06, ENAMEL)
    g.box((0, bottom, 0), (span+0.211, 0.248, 0.304), NIGHT, 0.057, ENAMEL)
    nodes = [(x, bottom if i%2 else top, 0) for i, x in enumerate(np.linspace(-span/2, span/2, count+1))]
    for i, (a, b) in enumerate(zip(nodes, nodes[1:])):
        # Two staggered rows of straps overlap at the pins.
        a, b = np.add((a, b), (0, 0, 0.021*(i%2)))
        g.beam(a, b, 0.211, 0.178, paint if i%2 else INK, ENAMEL, 0.037)
        g.beam(np.add(a, (0, 0, 0.089)), np.add(b, (0, 0, 0.089)), 0.051, 0.037, BRASS, GILT)
    for side in TWINS:
        g.box((side*span/2, (top+bottom)/2, 0),
              (0.23, top-bottom, 0.263), BRONZE, 0.046, GILT)
    for x, y, _ in nodes + [(side*span/2, bottom, 0) for side in TWINS]:
        g.drum((x, y, 0.166), 0.189, 0.089, IRON, 0.023, ENAMEL, n=8, spin=Z)
        g.stud((x, y, 0.214), 0.088, GOLD, n=6)
    return g


def reservoir():
    """An air brake reservoir on a pair of copper straps beneath the floor."""
    g = Rail()
    g.turned((0, 0, 0), [(0, -1.698), (0.318, -1.647), (0.437, -1.52),
                         (0.479, -1.334), (0.479, 1.334), (0.437, 1.52),
                         (0.318, 1.647), (0, 1.698)], INK, spin=X)
    for side in TWINS:
        g.drum((side*1.032, 0, 0), 0.51, 0.159, COPPER, 0.02, GILT, n=18, spin=X)
        g.drum((side*1.732, 0, 0), 0.172, 0.246, BRASS, 0.022, GILT, n=12, spin=X)
        g.bent([(side*1.764, 0, 0), (side*1.953, 0, 0), (side*2.1, 0.24, 0),
                (side*2.123, 0.89, 0)], 0.067, COPPER, n=7)
        for s in TWINS:
            g.box((side*1.032, 0.4, 0.439*s), (0.153, 0.919, 0.113), COPPER, 0.034, GILT, steps=1)
    return g


def wagon():
    g = roof(wood=True)
    chassis(g)
    # Sturdy timber sills over the open trusses. Clear air beneath most of the bed.
    g.board((0, -0.434, 0), (10.54, 0.391, 8.337), CHESTNUT, 0.443)
    g.board((0, -0.607, 0), (10.581, 0.141, 8.38), BRASS, 0.429, GILT)
    g.board((0, -2.747, 0), (10.33, 0.591, 7.38), ABYSS, 0.297, ENAMEL)
    g.board((0, -2.771, 0), (10.366, 0.226, 7.418), RED, 0.279, ENAMEL)
    g.board((0, -2.907, 0), (10.323, 0.071, 7.382), BRASS, 0.254, GILT)
    g.place(reservoir(), (0, -1.543, 0.942))
    for x in CAR_AXLES:
        g.box((x, -0.827, 0), (0.323, 0.381, 6.612), IRON, 0.065, ENAMEL)
    long = lattice(9.583, 6, TEAL)
    short = lattice(6.662, 4, RED)
    emblem = badge()
    for side in TWINS:
        outward = I if side > 0 else turn(math.pi)
        g.place(long, (0, 0, side*3.295), outward)
        g.place(short, (side*4.818, -0.027, 0), turn(side*TAU/4))
        sill = Rail()
        for x in np.linspace(-4.301, 4.301, 6):
            sill.box((x, 0, 0), (0.22, 0.367, 0.134), PORT, 0.042, ENAMEL, steps=1)
            sill.stud((x, 0, 0.062), 0.061, GOLD)
        sill.place(emblem, (0, -0.035, 0.019), scale=0.614)
        g.place(sill, (0, -0.412, side*4.166), outward)
        for x in np.linspace(-4.769, 4.769, 9):
            g.stud((x, -2.754, side*3.704), 0.059, GOLD, spin=outward)
        apron = Rail()
        for z in np.linspace(-3.274, 3.274, 5):
            apron.box((z, -0.419, 0.003), (0.356, 0.359, 0.152), IRON, 0.049, ENAMEL)
            apron.stud((z, -0.419, 0.091), 0.081, GOLD)
        for s in TWINS:
            z = 2.919*s
            apron.drum((z, -2.792, -0.038), 0.181, 0.152, CARBON, 0.031, ENAMEL, n=12, spin=Z)
            apron.drum((z, -2.792, 0.036), 0.139, 0.088, HONEY, 0.025, GLASS, n=12, spin=Z)
        g.place(apron, (side*5.258, 0, 0), turn(side*TAU/4))
    return g
