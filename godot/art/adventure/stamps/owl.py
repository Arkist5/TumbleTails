"""A porcelain owl. Cloisonné wings, scalloped brass spectacles and a hinged beak."""
import numpy as np

from bench import (BRONZE, CHINA, COPPER, CREAM, DEEP, ENAMEL, FACE, GILT, GOLD, HONEY, PALE, PLUM,
                   RED, ROSE, SATIN, TEAL, VERDIGRIS, WINE, ZERO, Foundry, around, rot, soft, turn,
                   v)
from faces import arches, case, eyes, faceplate, jawplate, parts, stamp_line


def die():
    m = Foundry()
    for s in (-1., 1.):
        place = v(.443*s, .034, .0)
        m.ridge(place, .359, .002, .057, GOLD, n=27)
        m.drum(place, .184, .104, PALE, .022, GILT, 17, FACE)
        stamp_line(m, np.array([(.02, .343), (.342, .558), (.651, .546),
                                 (.922, .738)])*(s, 1.), .086, HONEY)
        stamp_line(m, np.array([(.358, -.496), (.701, -.39), (.873, -.233),
                                 (1.027, .144)])*(s, 1.), .063, HONEY)
    m.panel(ZERO, soft([(-.171, -.192), (0., -.097), (.171, -.192),
                         (0., -.592)], 1, .171), .107, COPPER, .021, GILT)
    for x in (0., -.296, .296):
        m.panel((x, -.832+abs(x)*.416, -.013), soft([(-.103, .095), (.0, .055), (.103, .095),
                  (.0, -.133)]), .112, GOLD, .012, GILT)
    return m


def quill(length, width, tint):
    """Pressed feathers. A raised hem, lighter rachis and a drop of enamel."""
    m = Foundry()
    outline = soft([(-.476, .249), (-.482, -.081), (-.288, -.358), (.0, -.534),
                    (.288, -.358), (.482, -.081), (.476, .249), (.258, .418),
                    (-.258, .418)], 1)*(width, length)
    m.panel(ZERO, outline, .116, HONEY, .020, GILT)
    m.panel((0., .022, .049), outline*(.793, .886), .068, tint, .017)
    mid = soft([(-.11, .166), (.0, .244), (.11, .166), (.0, -.311)])*(width, length)
    m.panel((0., .0, .08), mid, .026, PALE, .006, GILT)
    return m


def wing():
    m = Foundry()
    shape = soft([(-.471, .322), (-.366, .587), (.0, .723), (.276, .621), (.464, .264),
                  (.384, -.287), (.266, -.655), (.127, -.729), (-.162, -.474),
                  (-.388, -.146)], 2)
    m.panel((0., .0, -.091), shape, .288, BRONZE, .046, GILT)
    m.panel((0., .018, .039), shape*.931, .106, WINE, .033)
    for x, y, z, size, roll, tint in ((.19, -.241, .094, .89, -9., TEAL),
                                      (.0, -.131, .141, .912, 8., VERDIGRIS),
                                      (-.167, .024, .163, .86, 23., TEAL)):
        m.attach(quill(.975, .391, tint), v(x, y, z), rot(z=roll), size)
    # A red shoulder plate secured by a polished sunburst rivet.
    guard = soft([(-.455, .318), (-.328, .583), (.0, .692), (.307, .569), (.429, .261),
                  (.413, .009), (.203, -.107), (-.02, .062), (-.211, -.029), (-.419, .108)], 2)
    m.panel(v(0, .0, .087), guard, .261, GOLD, .039, GILT)
    m.panel(v(0., .029, .193), guard*.896, .139, RED, .042)
    m.star(v(0., .343, .257), .215, GOLD, points=6)
    m.screw((.0, .343, .293), .081, paint=PALE, theta=-43.)
    return m


def tuft():
    m = Foundry()
    border = soft([(-.548, -.101), (-.538, .154), (-.295, .301), (.061, .371),
                   (.486, .657), (.52, .444), (.381, .193), (.545, .229),
                   (.498, .024), (.271, -.181), (-.356, -.256)], 1, .196)
    m.panel((0., .0, -.038), border, .294, GOLD, .030, GILT)
    m.panel((0., .014, .094), border*.868, .105, RED, .030)
    m.panel((0., .014, -.168), border*.855, .089, VERDIGRIS, .022)
    lining = soft([(-.337, -.129), (-.192, .104), (.067, .17), (.371, .364),
                   (.222, .105), (.015, .002), (.275, -.012), (.076, -.122)], 1)
    m.panel((0., .024, .139), lining, .050, CREAM, .010)
    return m


def spectacles():
    m = Foundry()
    r = .609
    m.rollers(ZERO, [(0., -.315), (r*.936, -.315), (r, -.193), (r, -.107),
                     (r*.926, -.053), (.0, -.053)],
              (BRONZE, BRONZE, HONEY, GOLD, PALE, HONEY), GILT, 32, FACE)
    m.ridge(ZERO, r, -.127, .028, COPPER)
    # Contrasting feathers form a finely ticked bezel outside the glass.
    m.drum(v(.0, .0, -.075), r*.972, .074, RED, .016, ENAMEL, 31, FACE)
    for a in np.linspace(1.202, 3.851, 11):
        point = v(.570*np.sin(a), .570*np.cos(a), -.037)
        m.stud(point, .026, PALE, n=6)
    return m


def beak():
    m = Foundry()
    def hook(p, theta, row):
        # A gently crooked top bill whose overhanging tip moves forward as it tapers.
        p[:, 2] += .252*np.clip(.49-p[:, 1]*2.22, .0, 1.)
        return p
    m.rollers(ZERO, [(.0, -.310), (.066, -.291), (.131, -.227), (.265, -.065),
                     (.317, .073), (.281, .182), (.148, .279), (.0, .296)],
              (BRONZE, COPPER, HONEY, GOLD, GOLD, PALE, HONEY, GOLD), GILT, 23, shape=hook)
    vent = Foundry()
    vent.orb(ZERO, (.043, .071, .028), BRONZE, ENAMEL, 10, 6)
    m.twins(vent, v(.146, .103, .338), rot(x=-24, y=28, z=17))
    return m


def lower():
    m = Foundry()
    jawplate(m, (DEEP, GOLD, VERDIGRIS), .574, lip=False)
    m.orb((0., -.006, .326), (.342, .128, .151), PLUM, ENAMEL, 19, 9)
    m.orb((0., .012, .408), (.133, .058, .093), ROSE, SATIN, 16, 8)
    m.rollers((0., -.234, .394), [(.0, -.213), (.103, -.165), (.222, -.031),
              (.303, .086), (.317, .148), (.227, .149), (.0, .102)],
              (COPPER, HONEY, HONEY, GOLD, PALE, BRONZE, WINE), GILT, 21,
              rot(x=-8), (1., 1., .822))
    return m


def owl():
    m = case("owl", die(), TEAL, RED)
    shape = soft([(-1.424, .763), (-1.067, .932), (-.617, .919), (.0, .708),
                  (.617, .919), (1.067, .932), (1.424, .763), (1.364, -.014),
                  (.992, -.513), (.0, -.846), (-.992, -.513), (-1.364, -.014)], 2)
    faceplate(m, shape, HONEY, VERDIGRIS)
    m.twins(wing(), around(1.090, 1.754, 1.563), turn(1.090)@rot(x=-6))
    m.twins(tuft(), v(1.124, 2.416, .997), rot(x=-8., y=27., z=-2))
    for side in (-1., 1.):
        m.attach(spectacles(), v(.625*side, 1.872, 1.449), rot(x=-16., y=9.*side))
        for i in range(2):
            x, y = .592+.271*i, 1.202+.086*i
            m.attach(quill(.565, .322, RED if i else CHINA),
                     v(x*side, y, 1.557-.048*i), rot(y=12*side, z=-13*side))
    eyes(m, "owl", .625, 1.872, 1.449, 1.229)
    m.attach(beak(), (0., 1.468, 1.611))
    eyebrow = Foundry()
    shape = soft([(-.562, -.026), (-.304, .178), (.207, .217), (.578, .346),
                  (.502, .131), (.638, .181), (.469, -.037), (.307, -.108),
                  (.098, -.057), (-.217, -.063), (-.448, -.171)], 1, .192)
    arches(eyebrow, shape, CHINA, lining=COPPER, depth=.231)
    eyebrow.screw((.278, .052, .127), .064, paint=GOLD, theta=47.)
    return parts("owl", m, eyebrow, lower())
