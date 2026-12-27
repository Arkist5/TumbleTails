"""The brow arcs above a rolling lid and a glossy little glass button."""
from math import cos, pi, sin, sqrt

import numpy as np

from cut import BLUE, COVE, MILK, NAVY, SKY, WHITE
from loom import (FACE, GLOSS, KNIT, SIDES, Y, ZERO, along, braid, dye, frame, hand, mould, paired,
                  plum, ring, turn, unit, v3)

PUPIL = v3(.624, .343, 1.421)
LID_TURN = 34.


def glass(side):
    sclera = plum(ZERO, .226, MILK, 25, kind=GLOSS)
    dye(sclera, WHITE, .43+sclera.p[:, 1]*1.94)
    profile = [(.169, .115), (.188, .129), (.184, .151), (.176, .16),
               (.158, .180), (.138, .197), (.097, .221), (.043, .237), (.0, .240)]
    pupil = mould(profile, "120f24", 24, kind=GLOSS).move(ZERO, FACE)
    r = np.linalg.norm(pupil.p[:, :2], axis=1)
    glow = np.exp(-((r-.162)/.014)**2)
    dye(pupil, "61415c", glow*.7)
    dye(pupil, "c87329", glow*np.clip(-3.9*pupil.p[:, 1], .0, .61))
    parts = [sclera, pupil]
    for x, y, radius in ((-.063, .077, .046), (.059, -.046, .019)):
        p = v3(x, y, sqrt(.237**2-x*x-y*y))
        parts.append(plum(p, (radius, 1.08*radius, .009), WHITE, 11, frame(p), GLOSS))
    return along(parts, ZERO, turn(x=-3, y=side*11))


def eyelid(lower=False):
    rad = .259 if lower else .270
    rim = .006 if lower else .012
    outline = [(rad-rim, .012), (rad-rim, .001), (rad-rim*.34, -.002), (rad, .007)]
    for a in np.linspace(.084, pi*.5, 9):
        outline.append((rad*cos(a), rad*sin(a)))
    lid = mould(outline, COVE, 26)
    dye(lid, BLUE, lid.p[:, 1]*3.)
    if lower:
        dye(lid, SKY, .55)
        return along([lid], ZERO, turn(x=54)@turn(x=180))
    lash = ring((.0, .009, .0), rad-.002, .016, NAVY, around=30, sides=6)
    return along([lid, lash], ZERO, turn(x=-58))


def brow():
    # Orbit the bead on the same axis as the lash. Even a deep scowl clears the glass.
    arc = np.array([(.339, .532, 1.435), (.385, .606, 1.379), (.533, .656, 1.242),
                    (.647, .657, 1.116), (.734, .602, 1.009), (.778, .518, 1.001)])
    bead = braid(arc, (.046, .076, .087, .070, .053, .025), NAVY, KNIT,
                 n=11, per=3, caps=3, out=Y, nap=.012)
    dye(bead, "263368", .38+(bead.p[:, 1]-.60)*.79)
    return [bead]


def sockets():
    n = unit(v3(.62, .47, .66))
    wake = plum(PUPIL-n*.069, (.316, .304, .134), COVE, 19,
                frame(n), nap=.020)
    dye(wake, SKY, .7-(wake.p[:, 1]-.215)*2.66)
    # Padded nostrils in a folded crescent.
    c = v3(.265, .145, 1.723)
    spin = turn(y=16)@turn(x=-13, z=-21)
    nostril = plum(c, (.042, .067, .022), NAVY, 13, spin, e=.89)
    edge = [(-.033, .019, .0), (-.031, .047, .0), (.004, .063, 0.), (.036, .042, .0)]
    eyelash = braid(np.array(edge)@spin.T+c, .012, BLUE, n=6, per=2)
    parts = [wake, nostril, eyelash]
    return parts+[q.flip() for q in parts]


def watch(toy):
    for s, side in SIDES:
        toy.add("eye_"+side, "body", hand(PUPIL, s), glass(s))
        toy.add("lid_"+side, "body", hand(PUPIL, s), eyelid(), yaw=LID_TURN*s)
        toy.add("lower_"+side, "body", hand(PUPIL, s), eyelid(True), yaw=LID_TURN*s)
        toy.add("brow_"+side, "body", hand(PUPIL, s), paired(brow(), s), yaw=LID_TURN*s, whole=True)
