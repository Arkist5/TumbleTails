"""One articulated finger, to be repeated at 120-degree intervals around the lifting bell."""
from math import sqrt

import numpy as np

from bench import (BRONZE, CHINA, COPPER, CREAM, ENAMEL, FACE, GILT, GOLD, HONEY, IRON, NIGHT,
                   OCHRE, OXBLOOD, PETROL, RED, SATIN, SHINE, SLATE, STEEL, TEAL, VERDIGRIS, WINE,
                   X, ZERO, Foundry, axis, curve_band, loop, rot, soft, v)
from drums import crown

HINGE = v(0., -.30, .72)
TIP = v(.0, -2*(.89-.02*sqrt(.75)), .02)
ELBOW = v(0., -.921, .418)
SIDE = rot(y=90.)


def profile(ribs):
    """Extrude the curved arm perpendicular to its plane of movement."""
    curve = np.array(ribs)
    sections = np.column_stack((-curve[:, 1], curve[:, 0]))
    return soft(curve_band(sections, curve[:, 2]), 1, .16)


def elbow():
    m = Foundry()
    m.rollers(ZERO, [(0., -.221), (.189, -.221), (.214, -.19), (.221, -.139),
                     (.221, .139), (.214, .19), (.189, .221), (0., .221)],
              (BRONZE, GOLD, COPPER, HONEY, GOLD, HONEY, GOLD, BRONZE), GILT, 21, SIDE@FACE)
    m.turned(ZERO, [(.217, -.097), (.231, -.086), (.231, .086), (.217, .097)],
             WINE, ENAMEL, 21, SIDE@FACE)
    cap = Foundry()
    cap.drum(ZERO, .17, .049, PETROL, .013, ENAMEL, 21, FACE)
    cap.ridge(ZERO, .129, .021, .019, TEAL, finish=ENAMEL, n=18)
    cap.screw((.0, .0, .024), .096, paint=SHINE, theta=-24, cross_slot=True)
    m.twins(cap, .223*X, SIDE)
    return m


def pad():
    """Soft, shallow toe with a stitched leather edge and three raised rubber treads."""
    m = Foundry()
    edge = soft([(-.245, .041), (-.187, .164), (.0, .198), (.187, .164),
                 (.245, .041), (.242, -.09), (.143, -.168), (-.143, -.168),
                 (-.242, -.09)], 2)
    m.panel((.0, .013, .035), edge, .203, HONEY, .044, GILT)
    m.panel((.0, .0, -.042), edge*1.018, .164, SLATE, .036, SATIN)
    m.panel((.0, .0, -.082), edge*.933, .125, NIGHT, .029, SATIN)
    for y, w in ((.073, .267), (.0, .336), (-.073, .273)):
        m.box((.0, y, -.143), (w, .044, .041), IRON, .019, SATIN, steps=1)
    m.panel((.0, .007, .106), edge*.833, .123, OXBLOOD, .032)
    m.sew([(x, y+.008, .169) for x, y in loop(edge*.705)], CREAM, .043, .009)
    m.star((.0, -.018, .171), .080, GOLD, points=4)
    return m


def clutch():
    m = Foundry()
    # Bearings tucked in between the fixed cheeks. The X axle stays concentric at any angle.
    m.drum(ZERO, .171, .319, RED, .028, ENAMEL, 20, SIDE@FACE)
    m.drum(ZERO, .104, .438, STEEL, .019, GILT, 18, SIDE@FACE)
    upper = profile([(.0, .0, .111), (-.144, .126, .128), (-.317, .278, .143),
                     (-.535, .397, .152), (-.758, .446, .143), (-.942, .416, .137)])
    m.panel(ZERO, upper, .241, GOLD, .037, GILT, SIDE)
    upper_flat = profile([(-.059, .040, .053), (-.176, .151, .083), (-.351, .295, .096),
                          (-.533, .396, .102), (-.724, .44, .088), (-.912, .416, .063)])
    m.panel(ZERO, upper_flat, .289, RED, .021, ENAMEL, SIDE)
    # The chrome compression strut leaves a small slot behind the casting.
    a, b = v(0, -.074, -.012), v(.0, -.864, .314)
    axis_y = axis(a-b)
    m.rod(a, b, .039, SHINE, GILT, 12)
    m.rollers(a*.28+b*.72, [(.0, -.241), (.064, -.241), (.067, -.184),
               (.067, .173), (.078, .191), (.078, .221), (.066, .236), (0., .236)],
              (BRONZE, HONEY, COPPER, HONEY, GOLD, COPPER, GOLD, IRON), GILT, 12, axis_y)
    m.drum(a*.24+b*.76, .074, .167, VERDIGRIS, .013, ENAMEL, 12, axis_y)
    # A plated fairing with a pair of chevrons visible from above the arcade.
    sign = Foundry()
    shield = soft([(-.165, .274), (.164, .274), (.198, .144), (.181, -.158),
                   (.0, -.278), (-.181, -.158), (-.198, .144)], 2)
    sign.panel((0., 0., -.033), shield, .129, COPPER, .021, GILT)
    sign.panel((0., .0, .015), shield*.889, .095, NIGHT, .023)
    for y in (-.051, .101):
        sign.panel((.0, y, .064), [(-.132, .090), (.0, .009), (.132, .090),
                   (.132, -.009), (.0, -.088), (-.132, -.009)], .022, OCHRE, .005)
    m.attach(sign, v(.0, -.348, .442), rot(x=-31))
    return m


def digit():
    m = Foundry()
    lower = profile([(-.842, .422, .137), (-1.057, .406, .142), (-1.263, .332, .124),
                     (-1.475, .218, .122), (-1.646, .038, .099), (-1.701, .008, .087)])
    m.panel(ZERO, lower, .286, GOLD, .039, GILT, SIDE)
    strip = profile([(-.935, .418, .088), (-1.07, .394, .078), (-1.272, .317, .079),
                     (-1.459, .218, .074), (-1.631, .046, .081), (-1.688, .022, .064)])
    m.panel(ZERO, strip, .324, CHINA, .029, ENAMEL, SIDE)
    for p in ((.158, -1.224, .336), (.158, -1.493, .192)):
        m.screw(p, .047, SIDE, BRONZE, theta=-9)
        m.screw(v(-1., 1., 1.)*p, .047, rot(y=-90), BRONZE, theta=9)
    badge = Foundry()
    badge.box(v(.0, .0, -.023), (.423, .485, .171), GOLD, .113, GILT, steps=3)
    badge.box(v(.0, .0, .014), (.373, .443, .139), PETROL, .09, ENAMEL, steps=3)
    badge.attach(crown(RED), v(0., .008, .074), size=.403)
    m.attach(badge, v(.0, -1.376, .386), rot(x=31.))
    # A second arc of dark rubber is let into the inside of the hook.
    spine = [(.0, -1.141, .256), (.0, -1.268, .215), (.0, -1.459, .105), (.0, -1.623, -.014)]
    m.smooth_cord(spine, [.055, .065, .075, .088], NIGHT, SATIN, n=10)
    m.v[-1][:, 0] *= 1.703
    m.attach(pad(), TIP)
    return m


def claw_talon():
    m = clutch()
    m.attach(digit())
    m.attach(elbow(), ELBOW)
    return m
