"""Raked masts, crosstrees, fighting tops and the four yards shared by canvas and rigging."""
from dataclasses import dataclass
from dock import *  # noqa: F403
from islander import LEVEL, MASTS

PEAK = (18.731, 15.736)
RAKE = (.054, .038)
STAFF = (.287, .244)
COLLAR = (12.443, 10.717)


def mast(i, y):
    y = np.asarray(y)
    x = MASTS[i][0] - RAKE[i] * np.maximum(.0, y - LEVEL)
    return np.stack([x, y, .0 * y], -1)


@dataclass(frozen=True)
class Yard:
    index: int
    upper: bool
    center: float
    foot: float
    half: float     # half breadth of the cloth at the upper spar
    clew: float     # half breadth of the foot
    depth: float    # billow, towards the bow
    slope: float
    angle: float
    radius: float

    @property
    def right(self):
        return np.array([sin(self.angle), .0, -cos(self.angle)])

    @property
    def normal(self):
        return np.array([cos(self.angle), .0, sin(self.angle)])

    @property
    def span(self):
        return self.half + (.439 if self.upper else .561)

    @property
    def start(self):
        return mast(self.index, self.center) + self.normal * (.262 if self.upper else .392)

    def point(self, t):
        return self.start + np.asarray(t)[..., None] * (self.right + self.slope * Y)


SETS = (
    (Yard(0, False, 11.827, 5.31, 6.713, 6.224, 1.463, -.021, .482, .169),
     Yard(0, True, 16.889, 13.672, 4.396, 4.263, .915, -.024, .469, .108)),
    (Yard(1, False, 10.196, 5.184, 5.485, 5.136, 1.211, -.032, .421, .145),
     Yard(1, True, 13.773, 11.357, 3.666, 3.485, .657, -.017, .439, .094)),
)


def spar(i, levels, radii, segments=20):
    """A warm, varnished taper. The wood grain runs the length of the spar."""
    a = angles(segments)
    records = []
    for y, r in zip(levels, radii):
        records.append(mast(i, y) + plan(a, r, .0))
    p = np.asarray(records)
    stain = noise(p, [7.67, .661, 7.67], 38 + i) * .21 + .56 + .107 * np.sin(a * 6.)
    sheet(p, mix("72312b", "c87239", stain), OAK)


def foot(i):
    x, total = MASTS[i]
    r = STAFF[i]
    spar(i, [.064, .561, .827, 1.128, 1.712, 2.101, LEVEL], [r * 1.08, r * 1.034, r, r, r, r, r])
    with at((x, .0, .0)):
        # The heel and its eight bronze fastenings are inside the collision cylinder.
        cap(Y * .058, total, .112, MARINE, OAK, 24, I)
        cap(Y * .101, total * .932, .062, BRASS, GILT, 22, I)
        for a in angles(8):
            cap(radial(a) * (total - .074) + Y * .139, .034, .039, LIGHT, GILT, 7, I)
        lathe(ZERO, [(total * .762, .077), (total * .694, .159), (r * 1.11, .244),
                     (r * 1.041, .606), (r, .703)],
              [MARINE, NAVAL, MARINE, OCEAN, IRON], OAK, 18)
        for a in angles(6, .417):
            with at(rotation=turn(a)):
                path = [(.0, .121), (-.132, .192), (-.133, .416),
                        (-.051, .557), (.0, .574)]
                tablet(Z * (r * 1.04), np.array(path) * [(total - r) * 5.31, 1.],
                       .11, BRASS, GILT, .217, turn(.5 * pi))
        cap(Y * .618, r + .057, .078, GOLD, GILT, 20, I)
        lash(Y * .834, r + .014, .277, 5, HEMP, n=17, sides=6)
        cap(Y * .987, r + .028, .031, BRASS, GILT, 20, I)
        # A dark waist band carries small compass stars. The top cap also seals
        # the timber in the shot where everything above the mast foot fades.
        cap(Y * 1.461, r + .014, .355, MARINE, OAK, 20, I)
        for h in (1.288, 1.633):
            cap(Y * h, r + .032, .051, GOLD, GILT, 18, I)
        for a in angles(4):
            with at(radial(a) * (r + .026) + Y * 1.46, turn(a)):
                tablet(ZERO, points(4, .113), .029, GOLD, GILT)
                rim(Z * .017, .039, MINT, OAK, 8)
        lash(Y * 2.091, r + .011, .196, 4, LINEN, n=15, sides=5)
        cap(Y * (LEVEL - .069), r + .045, .138, NAVAL, OAK, 18, I)
        cap(Y * (LEVEL - .047), r + .063, .074, GOLD, GILT, 18, I)


def crossbar(yard):
    """Tapered yard, with the spar's end hoops, cloth lashings and a central sling."""
    p = yard
    d, r = p.span, p.radius
    axis = unit(p.right + p.slope * Y)
    # Local Y along the spar. Z points up the ship.
    with at(p.start, rotation=orient(axis, Y)):
        lathe(ZERO, [(.0, -d), (.616 * r, -d), (.741 * r, -.733 * d), (r, -.154 * d),
                     (1.033 * r, .0), (r, .154 * d), (.741 * r, .733 * d), (.616 * r, d), (.0, d)],
              [SEPIA, SEPIA, TEAK, WALNUT, TEAK, WALNUT, TEAK, SEPIA, SEPIA], OAK, 12)
        for s in (-1., 1.):
            cap(Y * (s * d), r * .886, r * .841, GOLD, GILT, 12, I)
            cap(Y * (s * (d - .294)), r * .792, .088, BRASS, GILT, 10, I)
            lash(Y * (s * .41), r + .017, .17, 3, HEMP, n=12, sides=5)
        for t in np.linspace(-p.half, p.half, 9 if p.upper else 13):
            radius = r * (1. - .314 * abs(t) / d) + .027
            hoop(Y * t, radius, .024, LINEN, OAK, 10, 5)
    rod(mast(p.index, p.center) - p.normal * .053, p.start, r * .79, MARINE, OAK, 11)
    # A pair of braces from the mast to the underside of the yard.
    for s in (-1., 1.):
        rod(mast(p.index, p.center - .827) - p.normal * .024,
            p.point(s * .904) - p.normal * .09, .069 if p.upper else .083, WALNUT, OAK, 9)


def basket(i):
    """A bellied wooden lookout with gilt bands and open rails on the mainmast."""
    base = mast(i, COLLAR[i])
    size = 1. if i == 0 else .718
    with at(base, scale=size):
        lathe(ZERO, [(.287, -.277), (.689, -.068), (.983, .013), (1.042, .137),
                     (1.236, .747), (1.248, .793), (1.147, .806), (1.112, .649),
                     (.961, .154), (.0, .152)],
              [SEPIA, EBONY, SEPIA, WALNUT, TEAK, OCHRE, CHESTNUT, WALNUT, SEPIA, TEAK], OAK, 22)
        for r, y, thick, tint in ((1.011, .096, .071, GOLD), (1.141, .417, .047, BRASS),
                                  (1.23, .747, .065, LIGHT)):
            hoop(Y * y, r, thick, tint, GILT, 23, 6)
        for a in angles(11, .247):
            with at(rotation=turn(a)):
                rod((.0, .147, 1.052), (.0, .705, 1.247), .044, "713327", OAK, 6)
                cap((.0, .398, 1.184), .065, .059, LIGHT, GILT, 8)
        if i == 0:
            for a in angles(10):
                rod(radial(a) * 1.212 + Y * .766, radial(a) * 1.224 + Y * 1.126,
                    .054, MARINE, OAK, 7)
            hoop(Y * 1.1, 1.226, .068, NAVAL, OAK, 24, 6)
            for a in angles(4, .438):
                with at(radial(a) * 1.176 + Y * .442, turn(a, .295)):
                    cap(ZERO, .263, .094, MARINE, OAK, 13)
                    tablet(Z * .062, points(6, .208, .524), .041, LIGHT, GILT)


def upper(i):
    levels = np.linspace(LEVEL - .017, PEAK[i], 21)
    r = STAFF[i]
    radii = np.interp(levels, [LEVEL, COLLAR[i], PEAK[i]], [r, r * .695, .112])
    spar(i, levels, radii, 17)
    for yard in SETS[i]:
        crossbar(yard)
        h = yard.center + .454
        cap(mast(i, h), np.interp(h, levels, radii) + .037, .103, BRASS, GILT, 14, I)
    for h in (4.967, 7.189, COLLAR[i] - 1.246, COLLAR[i] + 1.268, PEAK[i] - .626):
        r0 = np.interp(h, levels, radii)
        cap(mast(i, h), r0 + .044, .181, MARINE, OAK, 15, I)
        cap(mast(i, h + .068), r0 + .054, .068, GOLD, GILT, 14, I)
    basket(i)
    # Gold finials stand free above the dark fly of the pennants.
    t = PEAK[i]
    lathe(mast(i, t), [(.122, -.231), (.163, -.136), (.142, -.081), (.171, .0),
                        (.23, .112), (.194, .262), (.097, .351), (.0, .379)], GOLD, GILT, 14)


def main_foot():
    foot(0)


def fore_foot():
    foot(1)


def main_mast():
    upper(0)


def fore_mast():
    upper(1)
