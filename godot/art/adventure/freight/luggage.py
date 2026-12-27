"""Leather luggage, parcels and travelling post."""
import math

import numpy as np

from works import (
    AQUA, BLUE, BOW, BRASS, CHESTNUT, COCOA, CORAL, CREAM, ENAMEL, GILT, GOLD,
    HONEY, I, MAPLE, MILK, MINT, NIGHT, OAK, PALE, PARCHMENT, PORT, RED, SATIN,
    TAU, TEAL, TWINS, UP, X, Z, Rail, turn,
)


def travel_stamp(island):
    """Printed souvenirs from the mountains or the bay."""
    g = Rail()
    g.drum((0, 0, 0), 1., 0.064, CREAM, 0.021, SATIN, n=20, spin=Z)
    g.drum((0, 0, 0.036), 0.87, 0.04, TEAL if island else BLUE, 0.011, SATIN, n=20, spin=Z)
    g.drum((0.325, 0.355, 0.067), 0.201, 0.031, GOLD, 0.009, SATIN, n=12, spin=Z)
    if island:
        g.plaque((0, -0.346, 0.071), [(-0.678, 0.12), (0.612, 0.12),
                                       (0.342, -0.142), (-0.452, -0.142)], 0.034, CORAL, 0, SATIN)
        g.plaque((-0.25, 0.109, 0.07), [(-0.327, -0.236), (0.152, 0.491), (0.152, -0.236)],
                 0.031, CREAM, 0, SATIN)
        g.plaque((0.176, 0.016, 0.069), [(-0.165, -0.147), (0.287, -0.147), (-0.165, 0.406)],
                 0.031, PALE, 0, SATIN)
    else:
        g.plaque((0.269, -0.226, 0.073), [(-0.341, -0.124), (-0.033, 0.437),
                                           (0.388, -0.124)], 0.041, AQUA, 0, SATIN)
        g.plaque((-0.197, -0.091, 0.102), [(-0.54, -0.261), (0, 0.71),
                                            (0.527, -0.261)], 0.042, MINT, 0, SATIN)
        g.plaque((-0.197, 0.319, 0.13), [(-0.238, -0.148), (0, 0.292),
                                           (0.243, -0.148), (0, -0.051)], 0.03, MILK, 0, SATIN)
    return g


def carry_handle(g, depth, leather):
    g.bent([(-0.221, 0, depth+0.014), (-0.195, 0, depth+0.113),
            (-0.128, 0, depth+0.149), (0.128, 0, depth+0.149),
            (0.195, 0, depth+0.113), (0.221, 0, depth+0.014)], 0.027, BRASS)
    g.drum((0, 0, depth+0.151), 0.044, 0.276, leather, 0.015, SATIN, n=10, spin=X)
    for side in TWINS:
        g.box((side*0.222, 0, depth+0.024), (0.105, 0.171, 0.067), BRASS,
              0.032, GILT, steps=1)
        g.stud((side*0.222, 0.049, depth+0.059), 0.021, PALE, n=6)


def suitcase(width, height, depth, hide, straps, trim, stamps=True):
    g = Rail()
    x, y, z = width/2, height/2, depth/2
    # Two rounded shells with piping at the split.
    profile = [(width-2*b, depth-2*b, 0.149-b, h) for b, h in
               [(0.073, -y), (0.021, -y+0.018), (0, -y+0.068), (0, y-0.068),
                (0.02, y-0.019), (0.073, y)]]
    g.moulding((0, 0, 0), profile, hide, SATIN, UP, steps=4, close=True)
    g.moulding((0, 0, 0), [(width-0.02, depth-0.02, 0.137, -0.031),
                            (width+0.018, depth+0.018, 0.158, -0.019),
                            (width+0.018, depth+0.018, 0.158, 0.019),
                            (width-0.02, depth-0.02, 0.137, 0.031)],
               trim, ENAMEL, UP)
    for side in TWINS:
        pos = side*x*0.598
        g.box((pos, 0, 0), (depth+0.046, height+0.043, 0.119), straps, 0.104, SATIN, BOW)
        for edge in TWINS:
            g.lip((pos, 0.028, edge*(z+0.019)), 0.175, 0.142, 0.028, 0.026, 0.028,
                  GOLD, spin=I if edge > 0 else turn(TAU/2), steps=1)
            g.stud((pos, -0.092, edge*(z+0.023)), 0.023, BRASS,
                   spin=I if edge > 0 else turn(TAU/2), n=6)
            for top in TWINS:
                g.box((side*(x-0.096), top*(y-0.069), edge*(z-0.098)),
                      (0.196, 0.151, 0.207), BRASS, 0.057, GILT, steps=1)
    handle = Rail()
    carry_handle(handle, z, straps)
    g.place(handle, scale=(min(1, width*0.703), 1, 1))
    if stamps:
        g.place(travel_stamp(True), (0.046, y+0.004, 0.126), UP @ turn(roll=-0.16), 0.254)
        g.place(travel_stamp(False), (0.18, -0.015, -z-0.015), turn(math.pi), 0.202)
    return g


def hat_box():
    g = Rail()
    g.drum((0, 0.237, 0), 0.448, 0.466, TEAL, 0.041, SATIN, n=28)
    g.drum((0, 0.047, 0), 0.464, 0.077, BRASS, 0.019, GILT, n=28)
    g.drum((0, 0.274, 0), 0.454, 0.129, CORAL, 0.011, SATIN, n=28)
    g.drum((0, 0.45, 0), 0.482, 0.126, PARCHMENT, 0.035, SATIN, n=28)
    g.drum((0, 0.407, 0), 0.489, 0.033, BRASS, 0.009, GILT, n=28)
    g.drum((0, 0.509, 0), 0.356, 0.019, CREAM, 0.004, SATIN, n=28)
    for side in TWINS:
        g.drum((0, 0.273, side*0.452), 0.107, 0.046, GOLD, 0.011, GILT, n=16, spin=Z)
        g.star((0, 0.273, side*0.479), 0.082, PORT, ENAMEL, I if side > 0 else turn(TAU/2))
    handle = Rail()
    carry_handle(handle, 0, COCOA)
    g.place(handle, (0, 0.523, 0), UP, (0.86, 0.86, 0.78))
    return g


def cases():
    g = Rail()
    g.place(suitcase(1.727, 0.593, 1.193, HONEY, COCOA, CHESTNUT, False), (-0.474, 0.319, -0.047))
    g.place(suitcase(1.528, 0.557, 1.092, CORAL, PORT, RED),
            (-0.501, 0.922, -0.017), turn(-0.119))
    g.place(suitcase(0.816, 0.753, 1.119, OAK, COCOA, BRASS, False),
            (0.828, 0.397, -0.015), turn(0.045))
    g.place(hat_box(), (0.819, 0.78, -0.053), turn(0.21))
    # Some stamps went on the underside of the flap. Others wrap around the ends.
    g.place(travel_stamp(False), (-0.484, 0.453, 0.565), turn(roll=-0.2), 0.129)
    g.place(travel_stamp(True), (-1.34, 0.324, 0.13), turn(-TAU/4, roll=0.12), 0.217)
    g.place(travel_stamp(False), (1.25, 0.419, 0.182), turn(TAU/4+0.045), 0.218)
    return g


def seal():
    """The royal postal mark, pressed into a disc of blue wax."""
    g = Rail()
    g.drum((0, 0, 0), 0.247, 0.068, NIGHT, 0.011, ENAMEL, n=24, spin=Z)
    g.hoop((0, 0, 0.032), 0.213, 0.014, GOLD, n=24, spin=Z)
    g.plaque((0, -0.012, 0.044), [(-0.159, 0.105), (-0.079, 0.052), (0, 0.154),
                                  (0.079, 0.052), (0.159, 0.105), (0.105, -0.057),
                                  (-0.105, -0.057)], 0.023, PALE, 0.006, GILT)
    g.box((0, -0.109, 0.046), (0.211, 0.038, 0.023), GOLD, 0.013, GILT)
    for v in g.v:
        v[:, 2] -= 0.96*v[:, 0]**2 + 0.34*v[:, 1]**2
    return g


def mail_bag(paint):
    g = Rail()
    shape = [(0, 0), (0.341, 0.002), (0.482, 0.054), (0.534, 0.17), (0.55, 0.391),
             (0.538, 0.537), (0.501, 0.721), (0.407, 0.909), (0.25, 1.042),
             (0.182, 1.122), (0.187, 1.165), (0.251, 1.224), (0.308, 1.321),
             (0.303, 1.353), (0.257, 1.347), (0.184, 1.227), (0, 1.212)]

    def gathers(v, a, row):
        t = np.clip((v[:, 1]-0.611)/0.666, 0, 1)
        folds = np.cos(7*a-0.61*t) * (0.014+0.172*t*t)
        v[:, (0, 2)] *= 1+folds[:, None]
        v[:, 1] += np.where(row >= 11, 0.038*np.sin(5*a) + 0.024*np.cos(2*a), 0)
        return v

    g.turned((0, 0, 0), shape, paint, SATIN, n=42, shape=gathers)
    v = g.v[-1]
    angle = np.arctan2(v[:, 2], v[:, 0])
    fold = np.cos(7*angle-0.537)
    g.c[-1] *= (0.929 + 0.117*fold*np.clip(v[:, 1]-0.22, 0, 1))[:, None]
    g.c[-1][-42*3:] *= 0.56
    for i, (y, r) in enumerate([(1.09, 0.224), (1.139, 0.205), (1.176, 0.217)]):
        g.hoop((0, y, 0), r, 0.035, RED if i != 1 else CORAL, SATIN, n=20)
    g.orb((0.026, 1.13, 0.221), (0.086, 0.082, 0.067), RED, SATIN, n=12)
    for side in TWINS:
        g.bent([(0, 1.13, 0.233), (side*0.122, 1.166, 0.219),
                (side*0.177, 1.129, 0.181), (side*0.143, 1.081, 0.218),
                (side*0.032, 1.126, 0.236)], 0.027, CORAL, SATIN, n=6)
        knot = (side*0.146, 0.937+side*0.036, 0.428)
        g.bent([(0.016, 1.129, 0.259), (side*0.081, 1.047, 0.312), knot],
               0.019, RED, SATIN, n=6)
        g.orb(knot, (0.036, 0.049, 0.036), BRASS, GILT, n=8, rows=5)
        for a in (side*0.88, side*2.27):
            line = [(math.sin(a)*(r+0.005), y, math.cos(a)*(r+0.005)) for r, y in shape[2:9]]
            g.pipe(line, 0.016, paint*0.66, SATIN, n=5)
    g.place(seal(), (0, 0.704, 0.492), turn(pitch=-0.314))
    return g


def letter():
    g = Rail()
    g.box((0, 0, 0), (0.899, 0.494, 0.079), PARCHMENT, 0.047)
    # Folded flap, sealing wax and the two-colour airmail edge.
    for side in TWINS:
        g.rod((0, 0.022, 0.042), (side*0.413, -0.212, 0.042), 0.01, HONEY, SATIN, n=6)
    g.plaque((0, 0.127, 0.046), [(-0.381, 0.088), (0.38, 0.088), (0, -0.169)],
             0.029, CREAM, 0.008, SATIN)
    for i in range(-4, 5):
        for side in TWINS:
            g.plaque((i*0.089, side*0.208, 0.06),
                     [(-0.016, 0.017), (0.035, 0.017), (0.016, -0.017), (-0.035, -0.017)],
                     0.012, CORAL if i%2 else BLUE, 0, SATIN)
    g.drum((0, -0.005, 0.066), 0.086, 0.036, RED, 0.012, n=16, spin=Z)
    g.star((0, -0.005, 0.085), 0.061, GOLD)
    return g


def parcel(width, height, depth, paper, ribbon):
    g = Rail()
    g.box((0, 0, 0), (width, height, depth), paper, 0.062)
    g.box((0, 0, 0), (width+0.018, height+0.019, 0.094), ribbon, 0.049)
    g.box((-0.135, 0, 0), (depth+0.018, height+0.039, 0.097), ribbon, 0.056, SATIN, BOW)
    g.drum((-0.135, height/2+0.035, 0), 0.08, 0.042, RED, 0.009, n=12)
    g.star((-0.135, height/2+0.059, 0), 0.056, PALE, GILT, UP)
    card = Rail()
    card.box((0, 0, 0), (0.296, 0.166, 0.013), MILK, 0.016, SATIN)
    card.drum((0.087, 0.026, 0.009), 0.04, 0.013, CORAL, 0.004, n=10, spin=Z)
    for y in TWINS:
        card.box((-0.044, y*0.025, 0.009), (0.133, 0.017, 0.014), OAK, 0.004, steps=1)
    g.place(card, (0.186, height/2+0.004, depth*0.245), UP @ turn(roll=-0.208))
    return g


def post():
    g = Rail()
    # A baggage sling keeps the entire mail block together.
    g.board((0, 0.055, 0), (2.426, 0.11, 1.806), OAK, 0.086)
    g.board((0, 0.102, 0), (2.451, 0.068, 1.831), CHESTNUT, 0.081, SATIN)
    g.place(mail_bag(PARCHMENT), (-0.552, 0.121, -0.204), turn(0.145, roll=0.114))
    g.place(mail_bag(BLUE), (0.554, 0.126, -0.343), turn(2.993, roll=0.104), 0.91)
    g.place(parcel(1.242, 0.477, 0.735, CHESTNUT, MAPLE), (0.494, 0.368, 0.511))
    g.place(parcel(1.079, 0.382, 0.665, HONEY, RED), (0.559, 0.818, 0.507), turn(0.11))
    for i in range(3):
        g.box((-0.634, 0.411+i*0.019, 0.429+i*0.083), (0.889, 0.505, 0.109),
              MILK if i%2 else MAPLE, 0.046, SATIN, turn(-0.057, -0.169))
    g.place(letter(), (-0.645, 0.393, 0.733), turn(-0.031, -0.182))
    for x in (-0.964, -0.349):
        g.box((x, 0.372, 0.615), (0.528, 0.621, 0.049), COCOA, 0.071, SATIN, BOW)
        g.lip((x, 0.366, 0.879), 0.108, 0.109, 0.022, 0.021, 0.019, GOLD, steps=1)
    return g
