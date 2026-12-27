"""Shared deck buffers, press castings, shoulder bearings and the royal workshop stamp."""
from math import cos, pi, sin

import numpy as np

from bench import (AMBER, BRONZE, BUFF, CHINA, COPPER, CREAM, ENAMEL, FACE, GILT, GOLD, HONEY, INK,
                   IRON, LENS, NIGHT, OCHRE, PALE, PETROL, RED, RUBBER, SATIN, SCARLET, SHINE,
                   SLATE, STEEL, TEAL, UP, UMBER, VERDIGRIS, WINE, Z, ZERO, Foundry, angles, around,
                   rot, smooth, soft, turn, v)

# Dark, body paint and edge highlight. They catch different sides of the warm lamps.
TONES = {"ram": (WINE, RED, SCARLET), "boar": (VERDIGRIS, PETROL, TEAL),
         "owl": (COPPER, CREAM, CHINA)}
GUIDE_X, GUIDE_Z = 1.055, -.293


def crown(tint=RED):
    """Three rolled points and a teardrop of ruby enamel."""
    m = Foundry()
    profile = soft([(-.293, -.193), (-.411, .167), (-.162, .061), (0., .282),
                    (.156, .061), (.411, .167), (.293, -.193)], 1, .107)
    m.panel(ZERO, profile, .09, GOLD, .018, GILT)
    m.panel((.0, .006, .040), profile*.801, .028, tint, .008)
    m.box((0, -.14, .058), (.638, .089, .066), PALE, .035, GILT)
    for x, y in ((-.391, .155), (.391, .155), (0., .255)):
        m.orb((x, y, .027), .053, GOLD, GILT, n=8, rows=5)
    m.star((.0, .012, .083), .111, PALE, GILT, points=4)
    return m


def socket_lights():
    """One interactive surface for the four deck windows and three shoulder jewels."""
    g = Foundry()
    for a in angles(4):
        g.gem(around(a, 2.158, .360), (.125, .102, .074), AMBER, turn(a), LENS)
    for a in angles(3, pi):
        g.gem(around(a, 1.003, 2.822), (.124, .134, .125), AMBER,
              turn(a)@rot(x=-59), LENS)
    return g


def buffer(m, die):
    """The black tyre and the animal's own brass die sit flush on the deck at Y=0."""
    rubber = [(1.584, .099), (1.602, .022), (1.659, .0), (2.068, .0),
              (2.158, .029), (2.20, .083), (2.20, .154), (2.166, .208),
              (2.124, .233), (1.762, .233), (1.584, .099)]
    m.rollers(ZERO, rubber, (NIGHT, RUBBER, SLATE, RUBBER, SLATE, NIGHT, RUBBER, IRON,
                              RUBBER, NIGHT, NIGHT), SATIN, 64)
    drum = [(0., .092), (1.33, .092), (1.67, .092), (1.79, .177), (2.09, .177),
            (2.142, .214), (2.142, .481), (2.081, .535), (1.24, .535), (0., .535)]
    m.rollers(ZERO, drum, [INK, NIGHT, INK, IRON, BRONZE, RUBBER, NIGHT, HONEY, BRONZE, BRONZE],
              ENAMEL, 64)
    m.warning(2.153, .232, .222, 28, OCHRE, phase=-.117)
    m.hoop((0, .221, 0), 2.141, .023, COPPER, GILT, 56)
    m.hoop((0, .475, 0), 2.135, .037, GOLD, GILT, 56)
    for a in angles(4):
        m.box(around(a, 2.130, .36), (.444, .318, .063), BRONZE, .105, GILT, turn(a), 2)
        m.box(around(a, 2.154, .36), (.347, .236, .034), RUBBER, .092, SATIN, turn(a), 2)
    for a in angles(16, pi/16):
        m.stud(around(a, 2.007, .531), .061, PALE, GILT, UP, n=6)
    # A leather gasket, with broad hand-sewn locks on its upper rim.
    m.turned(ZERO, [(1.82, .519), (1.964, .519), (1.943, .549), (1.827, .549),
                   (1.82, .519)], UMBER, SATIN, 64)
    m.sew([around(a, 1.884, .553) for a in np.linspace(0., 2*pi, 83)],
          BUFF, length=.129, radius=.014)

    # The relief is broad enough to read from a low camera as the ram lifts.
    for radius, thick, shade in ((1.521, .042, GOLD), (1.228, .027, COPPER)):
        m.hoop((0., .071, 0.), radius, thick, shade, GILT, n=40)
    for j, a in enumerate(angles(16, pi/16)):
        if j % 4 == 1:
            m.screw(around(a, 1.38, .063), .101, turn(a)@FACE, PALE)
        else:
            m.stud(around(a, 1.38, .075), .061, HONEY, GILT, FACE, n=6)
    m.attach(die, (0., .061, 0.), FACE)


def plane(height):
    """The front casting leans back, to show the frown from a high camera."""
    return 1.224-.290*(height-1.38)


def housing(m, kind):
    dark, paint, hot = TONES[kind]
    def bevel(p, angle, row):
        # Return to a round throat above the brow. The underside of the central boss
        # should be fully captive even at the two flatter front corners.
        front = plane(p[:, 1])+.304*smooth((p[:, 1]-2.207)/.538)
        p[:, 2] -= .5*(p[:, 2]-front+np.hypot(p[:, 2]-front, .090))
        return p
    layers = [(0., .499), (1.656, .499), (1.768, .598), (1.80, .747), (1.798, .941),
              (1.755, 1.622), (1.705, 2.095), (1.626, 2.343), (1.50, 2.539),
              (1.331, 2.668), (1.217, 2.737), (.647, 2.819), (0., 2.819)]
    colors = (dark, dark, paint, paint, hot, paint, paint, hot, paint, paint, dark, dark, dark)
    m.rollers(ZERO, layers, colors, ENAMEL, 54, shape=bevel)
    # Upper and lower collar bands, disappearing beneath the face plate.
    for r, y, thick in ((1.791, .726, .049), (1.658, 2.276, .039)):
        path = [(r+thick*cos(a), y+thick*sin(a)) for a in np.linspace(0., 2*pi, 7)]
        m.turned(ZERO, path, GOLD, GILT, 52, shape=bevel)
    # Triple guide sockets. The two slim rails keep the stamping die level.
    m.rollers(ZERO, [(0., 2.63), (1.009, 2.63), (.923, 2.823), (.834, 2.881),
                     (.834, 2.976), (.778, 3.039), (.0, 3.039)],
              (NIGHT, IRON, STEEL, STEEL, SLATE, RUBBER, NIGHT), ENAMEL, 40)
    m.hoop((0., 2.779, .0), .938, .043, HONEY, GILT, 40)
    m.hoop((0., 2.979, .0), .808, .044, GOLD, GILT, 38)
    for side in (1., -1.):
        x = GUIDE_X*side
        m.turned((x, 0., GUIDE_Z), [(.0, 2.489), (.365, 2.489), (.343, 2.740), (.283, 2.807),
                  (.283, 2.921), (.258, 2.934), (.0, 2.934)], BRONZE, GILT, 16)
        m.hoop((x, 2.883, GUIDE_Z), .29, .036, GOLD, GILT, 16)
    for a in angles(3, pi):
        pivot = around(a, .948, 2.720)
        m.orb(pivot, (.222, .209, .162), GOLD, GILT, 12, 7, turn(a)@rot(x=-59))
        m.orb(around(a, .989, 2.795), (.16, .168, .073), WINE, ENAMEL, 12, 6, turn(a)@rot(x=-59))
    for a in angles(12, pi/12):
        m.stud(around(a, .715, 3.036), .052, GOLD, GILT, UP, n=6)


def insignia(m, glaze, y=2.682, z=1.501, scale=.88):
    base = Foundry()
    trim = soft([(-.553, -.185), (-.519, .191), (-.141, .328), (.0, .416),
                 (.146, .328), (.519, .193), (.552, -.185), (0., -.383)], 1)
    base.panel((0, 0, -.347), trim*.849, .592, BRONZE, .033, GILT)
    base.panel((0, 0, -.116), trim, .223, HONEY, .026, GILT)
    base.panel((0, 0, -.021), trim*.887, .084, NIGHT, .015)
    base.attach(crown(glaze), (0., .024, .030), size=.923)
    m.attach(base, (0., y, z), rot(x=-26.), scale)


def dial(m, tint):
    """The back boiler carries a tiny, legible dial in a heavy brass case."""
    m.rollers(ZERO, [(0., -.044), (.515, -.044), (.598, -.016), (.607, .033),
                     (.590, .116), (.549, .151), (.0, .151)],
              (NIGHT, BRONZE, COPPER, HONEY, GOLD, PALE, GOLD), GILT, 32, FACE)
    m.drum(v(0, 0, .149), .499, .055, CHINA, .009, ENAMEL, 30, FACE)
    m.ridge(ZERO, .497, .159, .028, BRONZE)
    for j, t in enumerate(np.linspace(-2.21, 2.21, 17)):
        n = v(sin(t), cos(t), 0.)
        cross = v(n[1], -n[0], 0.)
        width = .021 if j % 4 == 0 else .009
        p = .1788*Z+n*.426
        length = .114 if j%4 == 0 else .075
        rows = np.array([[p+cross*width, p-cross*width],
                         [p+cross*width-n*length, p-cross*width-n*length]])
        m.patch(rows, RED if j > 12 else NIGHT, ENAMEL)
    fin = Foundry()
    fin.panel((0, .0, .190), [(0., .392), (-.046, -.106), (.0, -.167), (.046, -.106)],
              .031, RED, lip=.005)
    m.attach(fin, spin=rot(z=-54))
    m.stud(v(0, 0, .221), .081, BRONZE, n=12)
    m.stud(v(0, 0, .248), .049, PALE, n=9)
    m.attach(crown(tint), (0., -.271, .189), size=.361)


def drive():
    """A lobed cooling grille with a large clockwork screw."""
    box = Foundry()
    hull = [(0., -.205), (.466, -.205), (.604, -.118), (.634, -.039), (.633, .045),
            (.598, .120), (.536, .144), (.00, .144)]
    box.rollers(ZERO, hull, (BRONZE, COPPER, BRONZE, HONEY, HONEY, GOLD, PALE, BRONZE),
                GILT, 28, FACE)
    box.drum(v(0, 0, .14), .531, .077, NIGHT, .023, ENAMEL, 26, FACE)
    # Turbine vanes rest against a dark blue recess.
    blade = Foundry()
    blade.panel((.0, .378, .186), [(-.041, -.151), (.101, -.141), (.011, .102),
                (-.139, .076)], .056, PETROL, .009)
    for a in angles(10):
        box.attach(blade, spin=turn(roll=a))
    box.rollers((0., 0., .174), [(0, -.024), (.281, -.024), (.277, .039),
                (.229, .107), (0., .107)], (BRONZE, GOLD, HONEY, PALE, BRONZE), GILT, 18, FACE)
    box.screw(v(0., 0., .289), .173, paint=SHINE, theta=-29.)
    for a in angles(6, pi/6):
        box.stud(v(.569*sin(a), .569*cos(a), .145), .039, BRONZE, n=6)
    return box


def rear(m, glaze):
    door = Foundry()
    door.box((0, 0, -.081), (1.47, 1.417, .186), BRONZE, .233, GILT, steps=3)
    door.box((0, 0, .007), (1.381, 1.307, .117), glaze, .213, steps=3)
    dial(door, glaze)
    for s in (-1., 1.):
        for t in (-1., 1.):
            door.screw((s*.568, t*.523, .068), .065, paint=GOLD, theta=34*s*t)
    m.attach(door, (0, 1.468, -1.742), rot(x=-6, y=180))
    m.twins(drive(), around(1.768, 1.738, 1.485), rot(x=-5, y=101.3))
    for s in (1., -1.):
        path = [(.832*s, .709, -1.475), (1.026*s, .869, -1.506),
                (1.083*s, 1.613, -1.453), (1.012*s, 1.998, -1.386),
                (.856*s, 2.31, -1.249)]
        m.smooth_cord(path, .064, COPPER, GILT, n=7, per=2)
        for point in (path[1], path[-2]):
            m.drum(point, .098, .105, GOLD, .018, GILT, 10)
        # A stack of little fluted vents on either side of the pressure dial.
        side = Foundry()
        side.box(ZERO, (.496, 1.132, .16), BRONZE, .121, GILT, steps=2)
        side.box(v(0, 0, .066), (.413, 1.025, .079), RUBBER, .091, steps=2)
        for i in range(5):
            side.box(v(.0, -.373+i*.180, .117), (.374, .083, .079), GOLD, .039, GILT,
                     rot(x=-16), 1)
        m.attach(side, around(2.323*s, 1.731, 1.481), turn(2.323*s)@rot(x=-6))
    m.attach(crown(glaze), (0., 2.335, -1.675), rot(y=180, x=-19), .740)
