"""The first-class dining car's linen, walnut sideboard and covered soup service."""
import numpy as np

from works import (
    BRASS, BRONZE, CHESTNUT, COCOA, CORAL, CREAM, GILT, GOLD, HONEY, I, INK, MILK,
    OAK, PALE, PARCHMENT, PEWTER, PORT, RED, SATIN, TAU, TWINS, UP, Z, Rail, blend,
    corners, joins, rgb, turn,
)


def sideboard(g):
    g.board((0, 0.497, 0), (2.55, 0.684, 1.261), OAK, 0.153)
    g.board((0, 0.154, 0), (2.672, 0.139, 1.36), COCOA, 0.142)
    g.board((0, 0.207, 0), (2.687, 0.048, 1.372), BRASS, 0.121, GILT)
    g.board((0, 0.816, 0), (2.691, 0.122, 1.397), COCOA, 0.131)
    cabinet = Rail()
    cabinet.box((0, 0, 0), (1.047, 0.435, 0.068), COCOA, 0.072)
    cabinet.box((0, 0, 0.039), (0.964, 0.368, 0.081), CHESTNUT, 0.061)
    cabinet.lip((0, 0, 0.071), 0.887, 0.311, 0.078, 0.026, 0.021, BRASS, steps=2)
    for side in TWINS:
        cabinet.stud((side*0.164, 0, 0.084), 0.044, BRASS)
    cabinet.bent([(-0.159, 0, 0.092), (-0.134, 0.013, 0.145),
                  (0.134, 0.013, 0.145), (0.159, 0, 0.092)], 0.023, GOLD)
    for side in TWINS:
        g.place(cabinet, (side*1.272, 0.455, 0), turn(side*TAU/4), (0.871, 1, 1))
        for s in TWINS:
            x, z = s*1.154, side*0.552
            g.place(cabinet, (s*0.556, 0.455, side*0.624), I if side > 0 else turn(TAU/2))
            g.turned((x, 0, z), [(0, 0), (0.104, 0), (0.118, 0.033), (0.095, 0.106),
                                 (0.114, 0.166), (0, 0.166)], BRONZE, GILT, n=12)
            g.drum((x, 0.469, z), 0.086, 0.528, COCOA, 0.027, n=12)
            for y in (0.273, 0.645):
                g.drum((x, y, z), 0.095, 0.047, BRASS, 0.01, GILT, n=10)


def linen(g):
    """A fitted tablecloth with a scalloped red and gold hem."""
    base = corners(2.748, 1.464, 0.112, 5)
    samples = []
    for a, b in zip(base, np.roll(base, -1, axis=0)):
        n = max(1, int(round(np.linalg.norm(b-a)/0.116)))
        samples.extend(np.linspace(a, b, n, endpoint=False))
    p = np.array(samples)
    count = len(p)
    distance = np.cumsum(np.linalg.norm(p-np.roll(p, 1, 0), axis=1))
    t = TAU*distance/distance[-1]
    edge = 0.034*np.cos(15*t) + 0.017*np.sin(9*t)
    xy = p / np.linalg.norm(p, axis=1)[:, None]

    def row(height, radius, wave):
        pleat = radius + 0.026*wave*np.cos(21*t)
        pos = np.column_stack((p + xy*pleat[:, None], height+edge*wave))
        return pos @ UP.T

    prev = row(0.667, -0.018, 1)
    for height, radius, wave, colour in [(0.66, 0.018, 1, RED), (0.693, 0.019, 0.99, CORAL),
                                         (0.71, 0.018, 0.917, PALE), (0.732, 0.014, 0.768, RED),
                                         (0.836, 0, 0.181, PARCHMENT), (0.879, -0.023, 0, CREAM),
                                         (0.899, -0.07, 0, MILK)]:
        line = row(height, radius, wave)
        g.add(np.vstack((prev, line)), joins(count, 2), colour, (1, SATIN))
        prev = line
    a = np.arange(count)
    g.add(np.vstack((prev, (0, 0.899, 0))), np.stack((a, np.roll(a, -1), np.full(count, count)), 1),
          MILK, (1, SATIN))


def tureen():
    pot = Rail()
    pot.drum((0, 0.033, 0), 0.348, 0.071, BRASS, 0.023, GILT, n=28)
    pot.turned((0, 0, 0), [(0, 0.066), (0.324, 0.044), (0.387, 0.069), (0.441, 0.127),
                          (0.498, 0.242), (0.513, 0.295), (0.491, 0.336), (0, 0.333)],
               INK, n=32)
    pot.drum((0, 0.251, 0), 0.516, 0.046, CREAM, 0.011, n=32)
    pot.hoop((0, 0.323, 0), 0.509, 0.028, GOLD, n=32)
    pot.turned((0, 0, 0), [(0.485, 0.317), (0.507, 0.347), (0.493, 0.371), (0.419, 0.406),
                          (0.348, 0.473), (0.211, 0.522), (0.095, 0.542), (0, 0.542)],
               rgb("e3efeb"), GILT, n=36)
    pot.hoop((0, 0.402, 0), 0.421, 0.014, BRASS, n=32)
    pot.drum((0, 0.556, 0), 0.093, 0.073, BRONZE, 0.016, GILT, n=16)
    pot.orb((0, 0.613, 0), (0.109, 0.063, 0.109), GOLD, GILT, n=14)
    for side in TWINS:
        handle = [(0.449*side, 0.198, -0.155), (0.582*side, 0.252, -0.163),
                  (0.655*side, 0.266, -0.098), (0.655*side, 0.266, 0.098),
                  (0.582*side, 0.252, 0.163), (0.449*side, 0.198, 0.155)]
        pot.bent(handle, 0.034, BRASS)
        pot.drum((0.659*side, 0.266, 0), 0.047, 0.185, COCOA, 0.014, n=12, spin=Z)
    return pot


def roll():
    """Golden crust with curved cuts reaching the paler bread underneath."""
    loaf = Rail()
    count = 18
    left = [-1, -0.961, -0.859, -0.707, -0.611, -0.566, -0.523, -0.467,
            -0.424, -0.373, -0.254, -0.129, -0.073, -0.025]
    sections = np.r_[left, -np.array(left[::-1])]
    a, u = np.meshgrid(np.arange(count)*TAU/count, sections)
    cut = np.maximum(0, (np.cos(a)-0.344)/0.656)
    dist = np.abs(u-np.round(u*2)*0.5)
    depth = np.where(np.abs(u) > 0.71, 0, cut*np.clip(1.55-dist*14, 0, 1))
    x = u + 0.153*np.sin(a)*np.clip((1-np.abs(u))/0.37, 0, 1)
    r = np.sqrt(np.maximum(0, 1-x*x))
    v = np.stack((x*0.424, np.cos(a)*r*0.148-0.029*depth, np.sin(a)*r*0.147), 2)
    crust = blend(rgb("c76d27"), rgb("ed9a3a"), 0.5+0.5*np.cos(a))
    paint = blend(crust, PARCHMENT, depth)
    loaf.add(v.reshape(-1, 3), joins(count, len(sections)), paint.reshape(-1, 3), (1, SATIN))
    return loaf


def breadbasket():
    g = Rail()
    g.turned((0, 0, 0), [(0, 0), (0.37, 0), (0.421, 0.03), (0.542, 0.199),
                         (0.508, 0.207), (0.423, 0.122), (0, 0.122)], CHESTNUT, SATIN,
             n=28, scale=(1, 1, 0.693))
    for h, r in [(0.086, 0.461), (0.137, 0.501), (0.19, 0.533)]:
        g.turned((0, h, 0), [(r-0.017, -0.016), (r+0.017, -0.017), (r+0.029, 0.016),
                            (r, 0.027)], HONEY, SATIN, n=26, scale=(1, 1, 0.693))
    bread = roll()
    for side in TWINS:
        g.place(bread, (0, 0.239, side*0.141), turn(side*0.033, roll=0.102*side), 0.956)
    g.place(bread, (0.003, 0.418, -0.027), turn(0.148, roll=-0.088), (1.061, 0.862, 0.81))
    return g


def dining():
    g = Rail()
    sideboard(g)
    linen(g)
    g.place(tureen(), (-0.564, 0.896, 0.022), turn(-0.124))
    g.place(breadbasket(), (0.652, 0.898, -0.138), turn(-0.168))
    napkin = Rail()
    napkin.board((0, 0.028, 0), (0.869, 0.053, 0.259), PORT, 0.032)
    napkin.board((0.022, 0.071, 0.007), (0.838, 0.043, 0.238), RED, 0.03)
    for x in (-0.286, -0.335):
        napkin.board((x, 0.093, 0.008), (0.023, 0.009, 0.226), CREAM, 0.007)
    napkin.orb((0.232, 0.116, 0), (0.148, 0.023, 0.079), PEWTER, GILT, n=14, rows=6)
    napkin.rod((-0.359, 0.114, 0), (0.136, 0.114, 0), 0.018, GOLD, GILT, n=8)
    napkin.orb((-0.298, 0.115, 0), (0.086, 0.023, 0.035), GOLD, GILT, n=10, rows=5)
    g.place(napkin, (0.654, 0.894, 0.427), turn(-0.087))
    return g
