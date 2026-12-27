"""Nested chrome plungers shared by all three heads. The overhead yoke is stationary."""
from math import pi

import numpy as np

from bench import (BRONZE, COPPER, DEEP, ENAMEL, FACE, GILT, GOLD, HONEY, INK, IRON, NIGHT, OCHRE,
                   OXBLOOD, PALE, PETROL, RED, RUBBER, SHINE, SLATE, STEEL, TEAL, UP, VERDIGRIS,
                   WINE, Y, ZERO, Foundry, angles, around, blend, norm, rot, soft, v)
from drums import GUIDE_X, GUIDE_Z, crown


def steel(m, at, profile, n=36, strength=1.):
    """Soft, longitudinal cold reflections in the barrel, even in the shade of the yoke."""
    m.turned(at, profile, STEEL, GILT, n)
    p = m.v[-1]-at
    normal = norm(p[:, (0, 2)])
    a = np.arctan2(normal[:, 0], normal[:, 1])
    bright = (.498+.163*np.cos(3*a+.641)+.161*np.cos(5*a+.486)
              +.261*np.cos(8*a+.11)**7)
    m.c[-1] = blend(IRON, SHINE, np.clip(.464+(bright-.377)*strength, .067, .959))


def press_rod():
    m = Foundry()
    m.rollers(ZERO, [(.345, 2.981), (.586, 2.981), (.638, 3.035), (.629, 3.061),
                    (.588, 3.080), (.45, 3.080), (.417, 3.118), (.368, 3.133),
                    (.334, 3.092), (.345, 2.981)],
              (IRON, BRONZE, GOLD, HONEY, COPPER, IRON, IRON, SLATE, STEEL, IRON), GILT, 36)
    steel(m, ZERO, [(.382, 3.047), (.382, 3.123), (.382, 5.266), (.372, 5.395)], 36)
    m.hoop((0., 3.136, .0), .395, .021, BRONZE, GILT, 32)
    for side in (-1., 1.):
        mount = v(GUIDE_X*side, 0., GUIDE_Z)
        m.rollers(mount, [(.102, 2.879), (.222, 2.912), (.226, 2.934), (.193, 2.983),
                         (.135, 3.004), (.112, 2.986)],
                  (SLATE, INK, STEEL, IRON, GOLD, IRON), GILT, 18)
        steel(m, mount, [(.122, 2.944), (.122, 3.216), (.122, 5.37)], 16)
    return m


def press_slide():
    m = Foundry()
    # A shallow, recessed seal around the underside hides the transition to the inner ram.
    m.rollers(ZERO, [(.391, .098), (.391, .024), (.418, .0), (.527, .0), (.586, .043),
                    (.608, .084), (.608, .199), (.561, .241), (.474, .262), (.474, .216)],
              (IRON, NIGHT, NIGHT, GOLD, HONEY, GOLD, COPPER, HONEY, BRONZE, IRON), GILT, 32)
    m.hoop((0., .048, .0), .390, .015, NIGHT, GILT, 32)
    m.turned(ZERO, [(.603, .081), (.617, .097), (.617, .159), (.601, .175)], OXBLOOD, ENAMEL, 32)
    steel(m, ZERO, [(.511, .141), (.511, .302), (.511, 2.550), (.502, 2.578)], 40, .869)
    m.hoop((0., .295, .0), .516, .023, IRON, GILT, 32)
    for side in (-1., 1.):
        mount = v(GUIDE_X*side, 0., GUIDE_Z)
        m.rollers(mount, [(.126, .153), (.126, .087), (.151, .026), (.219, .037),
                  (.239, .076), (.239, .171), (.204, .203), (.175, .203)],
                  (STEEL, IRON, IRON, HONEY, GOLD, HONEY, COPPER, IRON), GILT, 18)
        steel(m, mount, [(.187, .087), (.187, .232), (.187, 2.579)], 16)
    return m


def gland():
    m = Foundry()
    m.rollers(ZERO, [(.202, .262), (.202, .163), (.244, .089), (.281, .111),
                     (.317, .181), (.317, .269), (.289, .327), (.289, 1.555),
                     (.322, 1.632), (.322, 2.016), (0., 2.016)],
              (NIGHT, IRON, STEEL, GOLD, HONEY, COPPER, BRONZE, HONEY, GOLD, BRONZE, IRON),
              GILT, 22)
    m.hoop((0., .166, .0), .201, .025, NIGHT, GILT, 18)
    m.turned(ZERO, [(.286, .387), (.306, .426), (.306, 1.322), (.286, 1.416)], RED, ENAMEL, 21)
    for y in (.503, 1.286):
        m.hoop((.0, y, .0), .298, .029, GOLD, GILT, 20)
    # A sliding indicator in the painted running slot.
    m.box((.0, .901, .294), (.226, .662, .063), WINE, .093, ENAMEL, steps=2)
    m.box((.0, .893, .329), (.109, .506, .031), INK, .047, ENAMEL, steps=2)
    m.box((.0, .865, .342), (.079, .395, .038), PALE, .032, GILT, steps=2)
    m.box((.0, .751, .361), (.186, .059, .033), COPPER, .021, GILT, steps=1)
    return m


def pump():
    m = Foundry()
    # Copper bypass pipe from a side tap to the manifold directly under the overhead beam.
    path = [(1.186, .413, -.293), (1.381, .413, -.293), (1.481, .423, -.293),
            (1.562, .541, -.293), (1.571, .841, -.293), (1.572, 1.347, -.293),
            (1.571, 1.635, -.293), (1.489, 1.752, -.293), (1.343, 1.776, -.293)]
    m.smooth_cord(path, .069, COPPER, GILT, n=9, per=2)
    for y in (.697, 1.503):
        m.drum((1.571, y, -.293), .101, .146, GOLD, .018, GILT, 10)
    m.screw((1.571, 1.503, -.199), .042, paint=SHINE)
    return m


def relief():
    m = Foundry()
    plate = soft([(-.396, -.162), (-.429, .254), (-.131, .296), (.0, .382),
                  (.131, .296), (.429, .254), (.396, -.162), (.0, -.397)], 1)
    m.panel((0., .0, -.085), plate, .252, GOLD, .038, GILT)
    m.panel((0., .0, .011), plate*.863, .11, RED, .030)
    m.attach(crown(TEAL), (0., .0, .059), size=.723)
    return m


def yoke(m):
    # Cast and bolted to the joists at world height 10.00.
    m.box((0., 2.097, -.019), (3.075, .613, 1.697), VERDIGRIS, .242, ENAMEL, steps=3)
    m.box((0., 1.899, -.019), (3.147, .153, 1.737), GOLD, .173, GILT, steps=2)
    m.box((0., 2.347, -.019), (3.239, .265, 1.91), RED, .169, ENAMEL, steps=3)
    m.box((0., 2.440, -.019), (3.305, .118, 1.932), IRON, .193, GILT, steps=3)
    m.box((0., 2.485, -.019), (2.128, .073, 1.403), SLATE, .189, GILT, steps=3)
    for i in range(7):
        m.box((.254*(i-3), 2.507, -.019), (.121, .046, 1.086), NIGHT, .045, GILT, steps=1)
    vent = Foundry()
    cut = soft([(-.084, -.102), (-.084, .102), (.084, .102), (.084, -.102)])
    vent.panel(ZERO, cut, .059, INK, .0)
    vent.panel(v(0., .0, .022), cut*.704, .041, STEEL, .0, GILT)
    for s in (-1., 1.):
        for t in (-1., 1.):
            at = v(1.282*s, 1.812, .572*t)
            m.drum(at, .171, .121, COPPER, .027, GILT, 10)
            m.screw(v(1.338*s, 2.489, .636*t-.019), .095, UP, GOLD, theta=-31*s*t)
            m.screw(at-.059*Y, .129, FACE, SHINE, theta=39*s*t)
            m.screw((1.196*s, 2.137, .836*t-.019), .091, rot(y=90.*(1-t)), GOLD, theta=47.*s*t)
        for i in range(7):
            m.attach(vent, v(.262*(i-3), 2.117, .834*s-.019), rot(y=90.*(1-s), z=-22*s))


def press_mount():
    m = Foundry()
    m.rollers(ZERO, [(.533, .351), (.533, .228), (.562, .161), (.652, .161), (.708, .204),
                    (.741, .269), (.741, .389), (.716, .407), (.716, .611), (.738, .639),
                    (.738, .748), (.675, .817), (.675, 1.605), (.774, 1.707), (.774, 1.882)],
              (STEEL, IRON, IRON, BRONZE, HONEY, GOLD, HONEY, COPPER, COPPER, PALE, GOLD,
               BRONZE, HONEY, GOLD, BRONZE), GILT, 40)
    m.hoop((0., .194, .0), .536, .035, NIGHT, GILT, 36)
    m.turned(ZERO, [(.719, .366), (.733, .393), (.733, .642), (.709, .658)], RUBBER, ENAMEL, 48)
    m.warning(.7366, .406, .215, 16, OCHRE)
    m.rollers(ZERO, [(.667, .726), (.697, .767), (.697, .852), (.697, 1.548),
                     (.697, 1.638), (.642, 1.739)],
              (NIGHT, DEEP, TEAL, PETROL, DEEP, NIGHT), ENAMEL, 38)
    for a in angles(6, pi/6):
        # The two guide rails occupy the side slots.
        if abs(np.cos(a)) < .11:
            continue
        m.rollers(around(a, .699), [(.089, .723), (.089, .901), (.064, .948),
                  (.064, 1.443), (.092, 1.508), (.092, 1.714)],
                  (BRONZE, GOLD, COPPER, GOLD, HONEY, COPPER), GILT, 10)
    m.attach(relief(), (0., 1.207, .711), size=.916)
    m.attach(relief(), (0., 1.207, -.711), rot(y=180), .916)
    m.twins(gland(), v(GUIDE_X, .0, GUIDE_Z))
    m.twins(pump())
    yoke(m)
    return m
