"""The rail carriage, lower guide and independent winding drum."""
from math import pi

import numpy as np

from bench import (AMBER, BRONZE, COPPER, ENAMEL, FACE, GILT, GOLD, HONEY, IRON, NIGHT, OXBLOOD,
                   PALE, PETROL, RED, SHINE, SLATE, STEEL, TEAL, VERDIGRIS, WINE, X, ZERO, Foundry,
                   angles, blend, rot, soft, turn, v)
from drums import crown
from talon import SIDE

WINCH = v(.0, .755, -.176)
ROPE_RADIUS = .263


def cog(count=16):
    theta = angles(count)[:, None]+2*pi/count*np.array((-.344, -.213, .213, .344))
    theta = theta.ravel()
    r = np.tile(np.array((.876, 1., 1., .876)), count)
    return np.stack((np.cos(theta), np.sin(theta)), axis=-1)*r[:, None]


def ratchet():
    """Both exposed gears rotate on the end of the drum axle."""
    m = Foundry()
    m.panel((0., 0., -.013), cog(14)*.431, .109, GOLD, .011, GILT)
    m.rollers(ZERO, [(.0, .021), (.339, .021), (.344, .053), (.298, .074),
                     (.235, .062), (.185, .064), (.162, .095), (.0, .095)],
              (BRONZE, COPPER, HONEY, PALE, GOLD, HONEY, GOLD, BRONZE), GILT, 24, FACE)
    m.drum((0., .0, .058), .280, .066, VERDIGRIS, .022, ENAMEL, 26, FACE)
    # Solid spokes keep the toy mechanism rounded and enclosed.
    for a in angles(6):
        at = v(.191*np.sin(a), .191*np.cos(a), .088)
        m.box(at, (.068, .208, .067), HONEY, .022, GILT, turn(roll=-a), 1)
    m.drum(v(0., 0., .101), .156, .103, RED, .018, ENAMEL, 20, FACE)
    m.ridge(ZERO, .148, .121, .019, GOLD, n=20)
    m.screw(v(.0, .0, .155), .085, paint=SHINE, theta=14., cross_slot=True)
    m.gem((0., .192, .114), (.055, .061, .058), AMBER, finish=ENAMEL, sides=6)
    return m


def rim():
    m = Foundry()
    m.rollers(ZERO, [(.128, -.037), (.375, -.037), (.411, -.009), (.428, .039),
                    (.424, .085), (.381, .121), (.264, .121), (.211, .151), (.123, .151)],
              (IRON, BRONZE, COPPER, GOLD, PALE, HONEY, BRONZE, GOLD, HONEY), GILT, 30, FACE)
    m.drum(v(0., 0., .118), .34, .066, OXBLOOD, .014, ENAMEL, 26, FACE)
    for a in angles(8):
        m.stud(v(.278*np.sin(a), .278*np.cos(a), .15), .037, GOLD, n=7)
    return m


def winch():
    m = Foundry()
    m.turned(ZERO, [(.0, -1.234), (.131, -1.234), (.131, 1.234), (.0, 1.234)],
             STEEL, GILT, 16, SIDE@FACE)
    m.drum(ZERO, .219, 1.276, NIGHT, .025, GILT, 36, SIDE@FACE)
    m.twins(rim(), .614*X, SIDE, size=(1., 1., .78))
    m.twins(ratchet(), 1.204*X, SIDE)
    # Slightly over seven turns. One copper tracer thread on the dark steel cable makes
    # the rotation particularly clear from directly in front of the carriage.
    a = np.linspace(-7.32*pi, 7.32*pi, 150)
    pts = np.stack((.584*a/a[-1], ROPE_RADIUS*np.sin(a), ROPE_RADIUS*np.cos(a)), 1)
    m.pipe(pts, .078, IRON, GILT, 8)
    distance = np.linalg.norm(m.v[-1][:, 1:], axis=1)
    m.c[-1] = blend(NIGHT, SLATE, np.clip(.312+6.1*(distance-.253), .0, 1.))
    n = np.stack((a*0., np.sin(a), np.cos(a)), 1)
    stripe = pts+.071*n
    m.pipe(stripe, .014, BRONZE, GILT, 4)
    return m


def trolley_wheel():
    """The wheel faces are concentric. The tread touches the rail at local Y = 2."""
    m = Foundry()
    m.rollers(ZERO, [(.0, -.147), (.213, -.147), (.246, -.104), (.262, -.068),
                    (.262, .106), (.233, .137), (.0, .137)],
              (NIGHT, IRON, STEEL, IRON, SLATE, IRON, NIGHT), GILT, 24, FACE)
    m.rollers(ZERO, [(.0, .086), (.221, .086), (.222, .153), (.195, .179),
                    (.131, .157), (.0, .157)],
               (IRON, BRONZE, GOLD, HONEY, COPPER, BRONZE), GILT, 20, FACE)
    m.drum(v(.0, .0, .168), .138, .063, PETROL, .018, ENAMEL, 18, FACE)
    m.stud(v(.0, .0, .20), .071, SHINE, n=10)
    m.drum(v(0., .0, -.134), .153, .216, HONEY, .014, GILT, 16, FACE)
    return m


def roof(m):
    # A dark metal underframe and a stitched red face plate for the royal workshop.
    m.box((.0, 1.387, -.076), (2.584, .341, 1.461), VERDIGRIS, .155, ENAMEL, steps=3)
    m.box((.0, 1.261, -.076), (2.551, .129, 1.526), GOLD, .144, GILT, steps=3)
    m.box((.0, 1.528, -.076), (2.512, .139, 1.369), IRON, .142, GILT, steps=3)
    plank = Foundry()
    plank.box(ZERO, (2.488, .367, .166), BRONZE, .148, GILT, steps=3)
    plank.box((0., .0, .044), (2.371, .299, .163), RED, .117, ENAMEL, steps=3)
    plank.box((0., .0, .126), (1.233, .246, .079), WINE, .104, ENAMEL, steps=3)
    plank.attach(crown(TEAL), (.0, -.011, .173), size=.508)
    for s in (-1., 1.):
        plank.sew([(s*x, .0, .129) for x in (.704, .961)], PALE, length=.041, radius=.011)
        plank.screw((1.063*s, .0, .126), .075, paint=PALE, theta=33.*s)
        for x in (.331, .469):
            plank.stud(v(x*s, .0, .17), .038, PALE, n=7)
    m.attach(plank, v(0., 1.387, .603))
    m.attach(plank, v(0., 1.387, -.751), rot(y=180.))
    hub = trolley_wheel()
    for s in (-1., 1.):
        m.drum(v(s*.798, 1.738, -.076), .115, 1.144, STEEL, .016, GILT, 16, FACE)
        m.box(v(s*.798, 1.579, -.076), (.315, .461, .586), PETROL, .106, ENAMEL, steps=2)
        m.attach(hub, v(s*.798, 1.738, .431))
        m.attach(hub, v(s*.798, 1.738, -.583), rot(y=180))
    for k in range(6):
        m.box(v(.176*(k-2.5), 1.593, -.076), (.091, .032, .87), NIGHT, .037, GILT, steps=1)


def cheek():
    """Two castings carry the spool bearings and support the lower guide."""
    m = Foundry()
    edge = soft([(-.712, .571), (.654, .571), (.596, -.113), (.408, -.436),
                 (.066, -.537), (-.492, -.521), (-.703, -.257)], 2)
    m.panel((.016, .0, .0), edge, .248, OXBLOOD, .058, ENAMEL, SIDE)
    m.panel((.084, .013, .0), edge*.900, .194, HONEY, .043, GILT, SIDE)
    m.panel((.133, .019, .0), edge*.793, .142, RED, .042, ENAMEL, SIDE)
    m.drum(v(.157, .0, .0), .408, .113, COPPER, .025, GILT, 24, SIDE@FACE)
    m.drum(v(.179, .0, .0), .366, .103, NIGHT, .032, GILT, 24, SIDE@FACE)
    # A tall safety lamp on the front of each cheek.
    m.box((.0, .059, .643), (.389, .863, .174), GOLD, .138, GILT, steps=3)
    m.box((.0, .061, .723), (.313, .776, .122), VERDIGRIS, .118, ENAMEL, steps=3)
    m.box((.0, .063, .773), (.227, .528, .073), NIGHT, .091, ENAMEL, steps=2)
    for i in (-1, 0, 1):
        point = v(.0, .059+i*.144, .812)
        m.gem(point, (.085, .062, .081), AMBER, finish=ENAMEL)
    for y in (.367, -.246):
        m.screw(v(.0, y, .781), .041, paint=PALE)
    hose = [(.0, .421, -.49), (.0, .292, -.597), (.0, .168, -.679),
            (.0, -.162, -.679), (.0, -.357, -.527), (.0, -.414, -.273)]
    m.smooth_cord(hose, .057, COPPER, GILT, 9)
    m.drum(v(.0, .0, -.678), .078, .110, GOLD, .014, GILT, 12)
    return m


def guide(m):
    # The cable exits exactly at the origin. The visible end bends onto the rim.
    m.box((.0, .226, .059), (2.14, .176, .611), PETROL, .075, ENAMEL, steps=2)
    m.box((.0, .184, .041), (2.199, .119, .641), HONEY, .081, GILT, steps=2)
    m.box((.0, .258, .36), (1.594, .156, .052), RED, .062, ENAMEL, steps=2)
    for s in (-1., 1.):
        m.screw((s*.937, .245, .403), .060, paint=GOLD)
        # A flared support at either end of the casting.
        m.box((s*.94, .318, .026), (.372, .276, .757), PETROL, .108, ENAMEL, steps=2)
        m.drum((s*.94, .144, .026), .118, .09, BRONZE, .023, GILT, 8)
    m.rollers(ZERO, [(.097, .082), (.097, .0), (.189, .0), (.225, .028),
                     (.236, .096), (.305, .146), (.305, .18), (.0, .18)],
              (NIGHT, IRON, GOLD, HONEY, COPPER, GOLD, HONEY, BRONZE), GILT, 26)
    m.smooth_cord([(.0, .243, .0), (.0, .379, .031), (.0, .612, .109),
                   (.0, .79, .094), (.0, .933, .02), (.0, .941, -.087)],
                  .083, IRON, GILT, n=10)
    for j in range(9):
        m.box((.149*(j-4), .256, .39), (.071, .090, .021), GOLD, .021, GILT, rot(z=-29), 1)


def carriage():
    m = Foundry()
    roof(m)
    m.twins(cheek(), WINCH+.891*X)
    guide(m)
    return m
