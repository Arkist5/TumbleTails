"""Optics and the moving parts of a stamping face."""
import numpy as np

from bench import (AMBER, BRONZE, CHINA, COPPER, ENAMEL, FACE, GILT, GLASS, GOLD, HONEY, I, INK,
                   IRON, MIRROR, NIGHT, PALE, PLUM, SHINE, SIDES, ZERO, Foundry, blend, rot, soft, v)
from drums import buffer, housing, insignia, rear


def case(kind, die, badge, back):
    m = Foundry()
    buffer(m, die)
    housing(m, kind)
    rear(m, back)
    insignia(m, badge)
    return m


def faceplate(m, profile, base, glaze, at=(0., 1.61, 1.207), spin=rot(x=-16), lip=.061):
    m.panel(at, profile, .250, base, .037, GILT, spin)
    m.panel(at+.098*spin[:, 2], profile*(1.-lip), .133, glaze, .032, ENAMEL, spin)


def optic(side, style):
    """A brass-rimmed glass eye. Both catchlights point to the same side of the workshop."""
    m = Foundry()
    brass = style != "boar"
    m.rollers(ZERO, [(0., -.235), (.393, -.235), (.437, -.188), (.443, -.062),
                      (.422, .016), (.38, .044), (0., .044)],
              (BRONZE, BRONZE, GOLD, COPPER, HONEY, PALE, BRONZE) if brass else
              (NIGHT, INK, COPPER, IRON, SLATE_BLUE, SHINE, IRON), GILT, 26, FACE)
    m.drum((.0, .0, .033), .372, .055, PLUM, .010, GLASS, 24, FACE)
    m.orb((0., 0, .049), (.354, .348, .132), CHINA, GLASS, 24, 12)
    shift = v(-side*.043, -.019, .153)
    # Dark round bead, honey iris, a dark lash and baked glints.
    m.orb(shift, (.257, .256, .116), INK, GLASS, 24, 12)
    uv = m.v[-1]-shift
    r = np.linalg.norm(uv[:, :2], axis=1)
    sheen = np.exp(-((r-.218)/.019)**2)*np.clip(.133-uv[:, 1]*3.76, 0., .816)
    m.c[-1] = blend(INK, GOLD if brass else AMBER, sheen)
    m.orb(shift+v(-.071, .091, .103), (.066, .075, .018), SHINE, GLASS, 10, 6, rot(x=-15, y=-11))
    m.orb(shift+v(.078, -.048, .109), .027, CHINA, GLASS, 9, 5)
    m.ridge(ZERO, .355, .049, .018, PLUM, finish=GLASS, n=28)
    return m


SLATE_BLUE = np.array((.185, .289, .417))


def eyes(m, style, x=.664, y=1.937, z=1.438, scale=1.):
    for side, _ in SIDES:
        m.attach(optic(side, style), (side*x, y, z), rot(x=-16., y=9*side), scale)


def arches(m, shape, tint, lining=GOLD, depth=.169):
    """A bevel and a line of metal under each eyebrow, about a common hinge."""
    m.panel((0., 0., -.031), shape, depth, lining, .025, GILT)
    m.panel((.0, -.009, .033), shape*(.983, .91), depth*.839, tint, .034)


def parts(kind, head, eyebrow, jaw):
    result = {"press_"+kind: head, kind+"_jaw": jaw}
    for side, letter in SIDES:
        m = Foundry()
        # Bake in a little wrap around the forehead, keeping +Z as the roll axis.
        m.attach(eyebrow, ZERO, (I if side > 0 else MIRROR)@rot(x=-16, y=11))
        result[kind+"_"+letter] = m
    return result


def stamp_line(m, points, radius=.056, paint=GOLD, n=6):
    """Turn a broad stroke into an inset brass line. Only the die face reaches the floor."""
    local = Foundry()
    path = np.column_stack((points, np.zeros(len(points))))
    local.pipe(path, radius, paint, GILT, n)
    m.attach(local, size=(1, 1, .051/radius))


def jawplate(m, colours, half=.772, lip=True):
    plate = soft([(-half, .107), (-half*.964, -.201), (-half*.563, -.408),
                  (0, -.451), (half*.56, -.404), (half*.97, -.199), (half, .107)], 2)
    # Pivot is just inside the cheeks, allowing the lower jaw to open under the lip.
    m.panel((0., -.016, .072), plate, .446, colours[0], .049)
    m.panel((0., -.032, .214), plate*(.955, .968), .244, colours[1], .036, GILT)
    m.panel((0., -.018, .258), plate*(.914, .872), .258, colours[2], .051)
    if lip:
        m.orb((0., .086, .111), (half*.933, .118, .269), PLUM, ENAMEL, 20, 9)


def smile(m, material, thickness=.024):
    a = [(.0, 1.387, 2.045), (.087, 1.294, 2.067), (.218, 1.243, 2.063),
         (.394, 1.251, 2.027), (.511, 1.323, 1.993)]
    for side in (-1., 1.):
        m.smooth_cord(np.array(a)*(side, 1., 1.), thickness, material, ENAMEL, 7)
