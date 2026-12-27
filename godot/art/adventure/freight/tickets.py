"""The brass ticket punch and a two-sided foil ticket with real die cuts."""
import math

import numpy as np

from works import (
    ABYSS, BRASS, BRONZE, CORAL, ENAMEL, GILT, GOLD, I, INK, MINT, NIGHT, PALE,
    POPPY, RED, STEEL, TAU, TWINS, Z, Rail, joins, turn,
)

FOIL, JEWEL = 5, 6
HALF = 0.023
INNER = 0.453


def end(inset):
    """Right-hand edge of the ticket from bottom to top, with two straight runs."""
    xmax = 0.635-inset
    radius = 0.065-inset
    curve = np.linspace(-TAU/4, 0, 6)
    corner = [(0.57+radius*math.cos(t), -0.33+radius*math.sin(t)) for t in curve]
    corner += [(xmax, -0.311), (xmax, -0.141)]
    slot = 0.091+inset
    arc = math.acos(inset / slot)
    cut = [(0.635-slot*math.cos(t), slot*math.sin(t)) for t in np.linspace(-arc, arc, 13)]
    return corner + cut + [(x, -y) for x, y in reversed(corner)]


def outline(inset, height):
    right = end(inset)
    loop = right + [(-x, y) for x, y in reversed(right)]
    return np.column_stack((loop, np.full(len(loop), height)))


def perforation():
    """Map a five-point star to its square cell. Include each corner in both loops."""
    turns = np.arange(10)*TAU/10 + math.pi/2
    points = np.stack((np.cos(turns), np.sin(turns)), 1)
    points *= np.where(np.arange(10)%2, 0.498, 1)[:, None]
    corners = TAU/8 + np.arange(4)*TAU/4
    angles = np.sort(np.r_[turns % TAU, corners])
    unit = np.stack((np.cos(angles), np.sin(angles)), 1)
    rect = 0.085 * unit / np.abs(unit).max(axis=1)[:, None]
    index = np.floor((angles-math.pi/2)/(TAU/10)).astype(int)
    a, b = points[index%10], points[(index+1)%10]

    def cross(u, v):
        return u[:, 0]*v[:, 1]-u[:, 1]*v[:, 0]

    distance = cross(a, b) / cross(unit, b-a)
    return rect, unit * distance[:, None]


def blank():
    g = Rail()
    edge = np.vstack((outline(0.012, -HALF), outline(0, -0.014),
                      outline(0, 0.014), outline(0.012, HALF)))
    g.add(edge, joins(len(edge)//4, 4), BRASS, (1, GILT))
    face = Rail()
    side = end(0.012)
    y = side[-1][1]
    face.patch([[(-INNER, -y, HALF), (INNER, -y, HALF)],
                [(-INNER, y, HALF), (INNER, y, HALF)]], GOLD, FOIL)
    # Four knockouts in the stubs. Each opening has its own bevel and shaded wall.
    rect, star = perforation()
    n = len(star)
    for s in TWINS:
        for (x1, y1), (x2, y2) in zip(side, side[1:]):
            if abs(y2-y1-0.17)<1e-6:
                offset = np.array((s*0.538, (y1+y2)/2, 0))

                def layer(p, h):
                    return np.column_stack((p, np.full(n, h))) + offset

                face.add(np.vstack([layer(rect, HALF), layer(star*0.061, HALF)]),
                         joins(n, 2), GOLD, (1, FOIL))
                wall = [layer(star*0.061, HALF), layer(star*0.051, 0.016),
                        layer(star*0.051, -0.016), layer(star*0.061, -HALF)]
                g.add(np.vstack(wall), joins(n, 4), BRONZE, (1, GILT))
            else:
                row = np.array([[(s*INNER, y1, HALF), (s*x1, y1, HALF)],
                                [(s*INNER, y2, HALF), (s*x2, y2, HALF)]])
                face.patch(row if s > 0 else row[:, ::-1], GOLD, FOIL)
    first, second = outline(0.027, 0.025), outline(0.04, 0.025)
    face.add(np.vstack((first, second)), joins(len(first), 2), BRONZE, (1, GILT))
    def dash(x, y, w, h, paint, kind):
        face.patch([[(x+t*w/2, y+j*h/2, 0.026) for t in TWINS] for j in TWINS], paint, kind)

    for s in TWINS:
        for i in range(-6, 7):
            dash(0.423*s, i*0.052, 0.016, 0.032, BRONZE, GILT)
        for i in TWINS:
            dash(0.507*s, i*0.117, 0.098, 0.014, PALE, FOIL)
    g.place(face)
    g.place(face, spin=turn(math.pi))
    return g


def engraving():
    g = Rail()
    g.box((0, 0, 0.029), (0.77, 0.633, 0.019), BRASS, 0.091, GILT, steps=4)
    g.box((0, 0, 0.036), (0.74, 0.604, 0.017), ABYSS, 0.082, ENAMEL, steps=4)
    g.lip((0, 0, 0.034), 0.778, 0.641, 0.095, 0.015, 0.009, PALE, FOIL, steps=4)
    # A single bold silhouette under the moon, legible even while the ticket spins.
    g.box((-0.167, -0.017, 0.049), (0.165, 0.215, 0.012), GOLD, 0.017, FOIL)
    g.box((-0.167, 0.081, 0.057), (0.217, 0.04, 0.012), PALE, 0.014, FOIL)
    g.arch((-0.168, 0.009, 0.057), 0.093, 0.091, 0.009, NIGHT)
    g.box((0.081, -0.054, 0.05), (0.345, 0.135, 0.014), GOLD, 0.046, FOIL)
    g.box((-0.003, -0.123, 0.055), (0.547, 0.046, 0.013), PALE, 0.017, FOIL)
    g.plaque((0.125, 0.053, 0.053), [(-0.052, 0.054), (0.052, 0.054),
                                      (0.028, -0.058), (-0.028, -0.058)], 0.011, GOLD, 0.003, FOIL)
    g.box((0.125, 0.109, 0.055), (0.124, 0.025, 0.01), PALE, 0.01, FOIL)
    g.plaque((0.25, -0.155, 0.054), [(0.051, -0.034), (-0.046, -0.034),
                                     (-0.045, 0.03), (0.022, 0.03)], 0.013, GOLD, 0.003, FOIL)
    for x, r in [(-0.168, 0.064), (-0.018, 0.058), (0.119, 0.052)]:
        g.drum((x, -0.159, 0.055), r, 0.014, GOLD, 0.004, FOIL, n=16, spin=Z)
        g.drum((x, -0.159, 0.064), 0.44*r, 0.009, NIGHT, 0.003, ENAMEL, n=12, spin=Z)
    for x, y, r in [(0.117, 0.154, 0.019), (0.076, 0.187, 0.026), (0.019, 0.199, 0.034)]:
        g.drum((x, y, 0.051), r, 0.014, PALE, 0.003, FOIL, n=12, spin=Z)
    for x, y, r in ((0.275, 0.154, 0.058), (-0.31, -0.026, 0.033), (-0.089, 0.169, 0.033)):
        g.star((x, y, 0.049), r, PALE, FOIL, points=4, inner=0.35)
    t = np.linspace(-TAU/4, TAU/4, 14)
    moon = Rail()
    moon.patch([np.stack((f*np.cos(t), 0.07*np.sin(t), 0*t), 1) for f in (-0.032, -0.086)], GOLD, FOIL)
    g.place(moon, (-0.193, 0.189, 0.047), turn(roll=0.39))
    return g


def ticket():
    g = blank()
    design = engraving()
    g.place(design)
    g.place(design, spin=turn(math.pi))
    return g


def punch():
    g = Rail()
    size = (1.0, 1.0, 1.14/1.24)
    g.drum((0, 0.047, 0), 0.62, 0.094, ABYSS, 0.027, n=36, scale=size)
    g.drum((0, 0.089, 0), 0.606, 0.05, GOLD, 0.014, GILT, n=36, scale=size)
    g.drum((0, 0.213, 0), 0.577, 0.219, INK, 0.029, n=36, scale=size)
    g.drum((0, 0.344, 0), 0.596, 0.098, GOLD, 0.023, GILT, n=36, scale=size)
    g.drum((0, 0.386, 0), 0.519, 0.065, NIGHT, 0.019, n=36, scale=size)
    for i in range(14):
        a = TAU*i/14
        x, z = math.sin(a)*0.576, math.cos(a)*0.529
        g.star((x, 0.207, z), 0.079 if i%2 else 0.058, PALE, FOIL,
               turn(a), 5 if i%2 else 4)
    # A cast-iron press with a bright lower plate and a suspended die.
    g.box((0, 0.46, 0), (0.926, 0.145, 0.649), CORAL, 0.053, ENAMEL)
    g.box((0.097, 0.542, 0), (0.842, 0.075, 0.712), BRASS, 0.031, GILT)
    g.box((0.149, 0.576, 0), (0.719, 0.043, 0.623), MINT, 0.014, JEWEL)
    g.box((-0.345, 0.66, 0), (0.251, 0.516, 0.562), ABYSS, 0.087, ENAMEL)
    g.box((-0.011, 0.839, 0), (0.925, 0.214, 0.523), NIGHT, 0.077, ENAMEL)
    g.drum((0.234, 0.724, 0), 0.148, 0.138, BRASS, 0.027, GILT, n=20)
    g.drum((0.234, 0.662, 0), 0.091, 0.054, STEEL, 0.008, GILT, n=16)
    a = np.linspace(0, TAU*3, 42)
    spring = np.stack((-0.109+0.073*np.cos(a), np.linspace(0.603, 0.75, len(a)), 0.073*np.sin(a)), 1)
    g.pipe(spring, 0.016, GOLD, GILT, n=6)
    # A broad lever arch and a candy-red hand grip visible from either direction.
    g.beam((-0.339, 0.897, 0), (0.36, 1.112, 0), 0.133, 0.191, GOLD, GILT, 0.036)
    g.drum((0.321, 1.116, 0), 0.142, 0.499, POPPY, 0.037, n=20, spin=Z)
    for s in TWINS:
        facing = I if s > 0 else turn(math.pi)
        g.drum((0.321, 1.116, s*0.249), 0.114, 0.035, RED, 0.011, n=16, spin=Z)
        g.stud((0.321, 1.116, s*0.268), 0.044, BRASS, spin=facing)
        g.drum((-0.333, 0.835, s*0.271), 0.153, 0.104, BRASS, 0.024, GILT, n=16, spin=Z)
        g.drum((-0.333, 0.835, s*0.326), 0.101, 0.034, RED, 0.011, n=12, spin=Z)
        g.stud((-0.333, 0.835, s*0.343), 0.055, PALE, spin=facing, n=6)
        g.drum((0.176, 0.839, s*0.272), 0.155, 0.083, BRASS, 0.021, GILT, n=20, spin=Z)
        g.drum((0.176, 0.839, s*0.318), 0.127, 0.045, ABYSS, 0.009, n=20, spin=Z)
        g.star((0.176, 0.839, s*0.352), 0.109, PALE, FOIL, facing)
    return g
