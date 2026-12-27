"""Dreadfin's distinctive rig of lacquered spars and storm canvas."""
from dataclasses import dataclass
from rival import *  # noqa: F403


HEIGHT = (19.687, 16.983)
RACK = (.056, .039)
ROOT = (-4.524, 5.81)


def pole(i, y):
    return np.array([ROOT[i] - RACK[i] * y, y, .0])


@dataclass(frozen=True)
class Course:
    i: int
    upper: bool
    high: float
    low: float
    span: float
    angle: float
    slope: float
    surge: float

    @property
    def normal(self):
        return np.array([cos(self.angle), .0, sin(self.angle)])

    @property
    def axis(self):
        return np.array([sin(self.angle), self.slope, -cos(self.angle)])

    @property
    def width(self):
        return self.span + (.417 if self.upper else .639)

    def yard(self, x):
        c = pole(self.i, self.high) + (.253 if self.upper else .406) * self.normal
        return c + self.axis * np.asarray(x)[..., None]


RIG = (
    (Course(0, False, 12.114, 4.83, 6.861, .966, -.033, 1.579),
     Course(0, True, 17.283, 13.786, 4.724, .917, -.041, .956)),
    (Course(1, False, 10.029, 4.264, 4.66, 1.004, .022, 1.259),
     Course(1, True, 14.636, 11.271, 3.553, .922, .023, .759)),
)


def cord(a, b, sag=.0, r=.052, color=PITCH):
    if sag > .0:
        t = np.linspace(.0, 1., 7)[:, None]
        p = a + (b - a) * t - Y * sag * np.sin(t * pi)
        pipe(p, r, color, VILLAIN, 5)
    else:
        seat(a, b, r, color, VILLAIN, 5)


def crows_nest(i):
    with at(pole(i, RIG[i][0].high + .631), scale=.83 if i else 1.):
        profile = [(.17, -.254), (.721, -.049), (1.008, .061), (.984, .204), (1.189, .713),
                   (1.213, .863), (1.112, .893), (.769, .163), (.0, .131)]
        shades = [PITCH, ASH, BRASS, CLARET, PLUM, GOLD, TARNISH, PITCH, DUSK]
        lathe(ZERO, profile, shades, VILLAIN, 13)
        for a in angles(9):
            with at(rotation=turn(a)):
                seat(Z * .956 + Y * .124, Z * 1.18 + Y * .731, .067, BRASS, VILLAIN, 5)
                lathe(Z * 1.172 + Y * .823, [(.088, -.082), (.127, .064), (.0, .378)],
                      [TARNISH, GOLD, SUN], VILLAIN, 5)


def spread(yard):
    d = yard.width
    radius = .125 if yard.upper else .179
    with at(yard.yard(.0), rotation=orient(yard.axis, Y)):
        lathe(ZERO, [(.0, -d), (.112, -d), (radius, -.329), (radius, .329),
                     (.112, d), (.0, d)], [BRASS, DUSK, PLUM, PLUM, DUSK, BRASS], VILLAIN, 9)
        for s in (-1., 1.):
            seat(Y * (d - .44) * s, Y * (d - .271) * s, .144, GOLD, VILLAIN, 8)
            seat(Y * .256 * s, Y * .404 * s, radius + .039, CRIMSON, VILLAIN, 8)
            end = [(.0, -.31 * s), (.168, -.079 * s), (.127, .024 * s), (.0, .364 * s)]
            lathe(Y * d * s, end[::int(s)], GOLD, VILLAIN, 7)
    pivot = pole(yard.i, yard.high)
    seat(pivot, yard.yard(.0), radius, PITCH, VILLAIN, 9)
    for s in (-1., 1.):
        hoist = HEIGHT[yard.i] - .391 if yard.upper else yard.high + 1.033
        cord(yard.yard(s * (d - .28)), pole(yard.i, hoist), .081, .042)
        endpoint = cloth_corners(yard, s)
        if yard.upper:
            base = RIG[yard.i][0].yard(yard.span * s * .879)
        else:
            x = ((-10.782, -1.923), (1.981, 9.742))[yard.i][int(s > 0)]
            base = gunwale(x, 1.076) * [1., 1., -s]
            if not yard.i and s < 0:
                base = np.array([-10.591, 3.936, 3.446])
        cord(endpoint, base, .095, .038, PLUM)


def cloth_corners(yard, s):
    return cut(yard, np.array([[s, .0, .0]]))[0][0]


def ladder(i):
    # Port shrouds are visible through the negative space under the reef.
    x = ROOT[i]
    ends = [gunwale(x + s * 1.277, 1.091) * [1., 1., -1.] for s in (-1., 1.)]
    end = pole(i, RIG[i][0].high + .219)
    for corner in ends:
        cord(end, corner, r=.071)
    for t in np.arange(.062, .831, .059):
        a, b = [p + t * (end - p) for p in ends]
        cord(a, b, r=.044, color=INKWOOD)
    # Leading and flying stays are kept behind the broad marks on the sails.
    q = np.array([-12.728, 4.716, 2.217]) if not i else gunwale(-1.866, 1.161)
    cord(end, q, r=.065)


def spars():
    for i in (0, 1):
        h = HEIGHT[i]
        a, b = pole(i, .0), pole(i, h)
        p = unit(b - a)
        with at(a, orient(p)):
            lathe(ZERO, [(.336, -.164), (.299, .491), (.231, 7.113), (.188, 12.126),
                         (.115, h), (.0, h + .19)], [PLUM, CLARET, PLUM, PITCH, INK, BRASS],
                  VILLAIN, 11)
            for v in (.364, 4.613, 7.787, h - .721):
                r = .317 if v < 5. else (.279 if v < 10. else .18)
                seat(Y * (v - .122), Y * (v + .122), r, GOLD, VILLAIN, 11)
            lathe(Y * h, [(.114, -.103), (.203, .0), (.232, .143), (.0, .617)],
                  [BRASS, CRIMSON, GOLD, SUN], VILLAIN, 9)
        crows_nest(i)
        ladder(i)
        for yard in RIG[i]:
            spread(yard)
    cord(pole(0, 18.283), RIG[1][1].yard(2.31) + .079 * Y, .266)
    cord(pole(0, 12.847), pole(1, 10.521), .123)
    cord(pole(0, 16.443), np.array([-12.69, 4.845, -.736]), r=.062)
    cord(pole(1, 15.769), gunwale(11.495, 1.153) * [1., 1., -1.], .084)


def stitches(p, step=.351):
    """Split long, straight edges to follow the relief of the billowing panels."""
    xy = np.asarray(p, float)
    return np.vstack([np.linspace(a, b, int(np.ceil(np.linalg.norm(a - b) / step)), endpoint=False)
                      for a, b in zip(xy, np.roll(xy, -1, 0))])


def cut(yard, xyz):
    u, v, z = xyz.T
    a = np.clip(1. - np.abs(u), .0, 1.)
    h = yard.high - yard.low
    b = np.clip(v, .0, 1.)
    belly = np.sin(pi * b)
    # Rips in the lower edge and a lifted centre make a serrated black silhouette.
    q = np.interp(u, [-1., -.91, -.86, -.79, -.71, -.668, -.563, -.471, -.439, -.123,
                      .04, .21, .38, .56, .66, .705, .813, .902, 1.],
                  [.0, .127, .734, .041, .119, .367, .044, .024, .188, .0, .14, .024,
                   .117, .033, .124, .699, .071, .211, .0])
    raised = (.639 * a ** .63 + q * (.654 if yard.upper else 1.)) * (1. - b) ** 5
    width = yard.span * (1. - .063 * belly - .098 * (1. - b))
    level = h * (1. - v) + .059 - raised
    full = (.213 + .803 * np.sqrt(a)) * np.sin(pi * (.909 * b + .091))
    wind = yard.surge * full + .28 * (1. - b) + .037 * np.sin(u * 14.8) * belly
    p = yard.yard(u * width) - level[:, None] * (Y - X * RACK[yard.i])
    p += (wind + z)[:, None] * yard.normal
    weight = np.sqrt(a) * np.sin(pi * (.794 * b + .206))
    phase = .307 + .143 * u + .387 * b + .108 * yard.i + .034 * yard.upper
    return p, np.column_stack([weight, phase])


def saber(angle, d):
    """A bowed cutlass with a hooked point and gold, basket-shaped knuckle guard."""
    from embroidery import trim, drop
    with at(Z * d, turn(roll=angle)):
        h = np.linspace(-2.563, 3.664, 27)
        t = np.clip((h + 1.) / 4.664, .0, 1.)
        q = np.column_stack([h, .561 * t ** 6])
        thick = np.interp(h, [-2.563, .0, 2.833, 3.313, 3.664], [.26, .283, .526, .393, .043])
        trim(q, thick, "c09566", IVORY_BONE, .0)
        trim(np.column_stack([h + .017, q[:, 1] + thick * .373]), thick * .188, GOLD, SUN, .009)
        trim(np.array([[-3.457, .0], [-3.111, .0], [-2.576, .0]]), .196, INK, PLUM, .011)
        trim(soften([(-2.459, .538), (-2.604, .276), (-2.648, -.372),
                     (-2.84, -.531), (-3.297, -.383), (-3.422, .023)], 3), .177, TARNISH, SUN, .027)
        drop((-3.434, .0), .183, GOLD, .033, 11)


def jaws():
    """A skull-shaped shark with a split grin. The eyes and teeth read in silhouette."""
    from embroidery import patch, trim
    for s in (-1., 1.):
        with at(scale=(s, 1., 1.)):
            saber(.521, .073 + s * .014)
    # A broken dorsal and two flared fins make the mark recognizable without text.
    patch([[-.519, 1.382], [-.636, 2.03], [-1.204, 2.687], [-.601, 2.554],
           [.297, 2.271], [.927, 1.609], [.633, 1.354]], IVORY_BONE, .116, 5, [-.081, 2.01])
    for s in (-1., 1.):
        with at(scale=(s, 1., 1.)):
            patch([[1.724, -.254], [2.448, -.497], [2.926, -.96], [2.574, -.856],
                   [1.638, -.94]], IVORY_BONE, .127, 4, [2.21, -.693])
    profile = [(-2.139, .426), (-1.87, 1.027), (-1.118, 1.637), (.0, 1.852),
               (1.077, 1.661), (1.866, 1.091), (2.142, .423), (2.074, -.536),
               (1.181, -1.748), (.0, -2.121), (-1.14, -1.794), (-2.041, -.603)]
    xy = curve(profile, 3, loop=True)
    patch(xy * 1.082, PITCH, .154, 9)
    patch(xy, IVORY_BONE, .177, 9)
    # The dark mouth, upper teeth and a shorter underbite.
    sx = np.linspace(-1., 1., 23)
    top = .096 + .241 * sx ** 2 - .404
    jaw = .067 + 1.71 * sx ** 2 - 1.9
    ring = np.vstack([np.column_stack([sx, top]), np.column_stack([sx[::-1], jaw[::-1]])])
    patch(ring * [1.77, 1.], PITCH, .203, 7, [.0, -.92])
    for s in (1., -1.):
        with at(scale=(s, 1., 1.)):
            # Half-closed eye and a single ruby slash.
            eye = curve([(.354, .357), (.944, .618), (1.65, 1.008), (1.486, .393),
                         (.889, .156), (.424, .208)], 3, loop=True)
            patch(eye, INKWOOD, .216, 4)
            patch([[.936, .227], [1.122, .682], [1.19, .31]], ROUGE, .244, 3)
            patch([[.161, .042], [.271, -.198], [.086, -.142]], DUSK, .212)
            for i in range(4):
                x = .189 + .392 * i
                y = .076 * x ** 2 - .272
                tooth = np.array([[x - .183, y], [x - .129, y - .594 + .063 * (i % 2)],
                                  [x + .192, y + .047]])
                patch(tooth, IVORY_BONE, .234, 3)
            for i in range(3):
                x = .25 + .443 * i
                y = -1.883 + .53 * x ** 2
                patch([[x - .218, y - .297 * x], [x + .051, y + .529],
                       [x + .212, y + .21 * x]], IVORY_BONE, .232, 3)
    # Paired nicks above the right eye.
    for x in (.605, .912):
        trim(np.array([[x + .212, 1.472], [x + .074, 1.049], [x - .041, .811]]),
             [.136, .124, .021], DUSK, CRIMSON, .24)


def claw(small=False):
    """Three off-centre slashes across a dark heraldic shield."""
    from embroidery import patch
    base = np.array([[.0, 2.033], [1.326, 1.564], [1.916, 1.247], [1.628, -.49],
                     [.846, -1.454], [.0, -2.221], [-.894, -1.376], [-1.634, -.526],
                     [-1.879, 1.29], [-1.02, 1.699]])
    base = base if small else stitches(base, .374)
    patch(base, GOLD, .092, 4 if small else 8)
    patch(base * .914, PITCH, .127, 4 if small else 8)
    for i, (x, y) in enumerate(((-.71, .239), (.0, -.133), (.632, .249))):
        swipe = np.array([[.626, 1.22], [.062, .671], [-.329, -.349], [-.476, -1.293],
                          [.0, -.681], [.33, .139]]) * [1., .861 if i != 1 else 1.156]
        patch((swipe if small else stitches(swipe)) + [x, y], IVORY_BONE, .159, 3 if small else 6)


def canvas(yard):
    from embroidery import trim
    start = len(model.v)
    h = yard.high - yard.low
    w = yard.span
    columns = 5
    borders = np.linspace(-w, w, columns + 1)
    for s in (1., -1.):
        with at(scale=(1., 1., s)):
            for i, (lo, hi) in enumerate(zip(borders[:-1], borders[1:])):
                t, v = np.meshgrid(np.linspace(.0, 1., 8 if yard.upper else 11),
                                   np.linspace(.0, 1., 11 if yard.upper else 19))
                x = lo + (hi - lo) * t
                color = ((INKWOOD, "621b36"), (CLARET, "c4203e"), (CLARET, ROUGE))[min(i, 4 - i)]
                grain = .233 + .721 * np.sin(pi * t) * np.sin(pi * (.16 + .815 * v))
                if yard.upper:
                    grain *= .893
                paint = mix(*color, grain)
                paint *= (1. - .271 * v ** 7 - .229 * (1. - v) ** 4)[..., None]
                sheet(np.stack([x, h * (v - .5), x * .0 + .034], -1), paint, DUCK, close=False)
            for side in (-1., 1.):
                with at(scale=(side, 1., 1.)):
                    yy = np.linspace(-.5 * h, .5 * h, 13)
                    p = np.column_stack([.944 * w + .0 * yy, yy])
                    trim(p, .137, GOLD, TARNISH, .059)
                    if not yard.upper:
                        for y in (-.236, .05, .269):
                            face((.856 * w, h * y, .066), points(4, .214, .399) * [1., 1.761],
                                 SUN, DUCK)
            if not yard.upper and s > 0.:
                with at(Y * .127):
                    if not yard.i:
                        jaws()
                    else:
                        claw()
            elif not yard.upper:
                if not yard.i:
                    with at((2.353, .095, .0), scale=(.821, .833, .926)):
                        jaws()
                    with at((-3.147, .051, .0), scale=(.764, .781, .921)):
                        claw()
            else:
                # Pairs of long black teeth descend from the smaller sails.
                from embroidery import patch
                for side in (-1., 1.):
                    with at(scale=(side, 1., 1.)):
                        patch(stitches([[.19 * w, .5 * h], [.393 * w, -.114 * h],
                                        [.544 * w, .5 * h]]), PITCH, .068, 5)
    for side in (-1., 1.):
        y = np.linspace(-h * .5, h * .5, 13)
        pipe(np.column_stack([y * .0 + side * w, y, y * .0]), .073, PITCH, DUCK, 5)
    x = np.linspace(-w, w, 36 if yard.upper else 51)
    pipe(np.column_stack([x, x * .0 - h * .5, x * .0]), .079, TARNISH, DUCK, 5)

    def project(p):
        q = p / [w, h, 1.] + [.0, .5, .0]
        return cut(yard, q)

    wrap(start, project)


def pennon(i):
    w, h = (5.341, 1.847) if not i else (3.961, 1.454)
    pivot = pole(i, HEIGHT[i] - h * .5 - .197)
    start = len(model.v)
    for side in (-1., 1.):
        with at(scale=(1., 1., side)):
            u, v = np.meshgrid(np.linspace(.0, 1., 21), np.linspace(-.5, .5, 13))
            p = np.stack([-u * w, v * h, v * .0 + .022], -1)
            shade = np.abs(v)
            color = mix(INKWOOD, PITCH, .5 + .423 * np.sin(tau * u))
            color[shade > .46] = colour(CRIMSON if not i else SUN)
            sheet(p, color, DUCK, close=False, flip=True)
            with at((-1.653 if not i else -1.29, .0, .034), scale=.328 if not i else .267):
                claw(True)

    def project(p):
        x, y, z = p.T
        u, v = -x / w, y / h
        notch = .279 * w * (1. - 2. * abs(v)) * u ** 3
        # A masthead streamer. Keep the halyard taut and the forked tips free.
        z = z + .469 * np.sin(6.981 * u) + .22 * u
        y = y * (1. + .177 * u) + .061 * np.sin(7.335 * u) + .208 * u
        return (np.column_stack([x - .091 + notch, y, z]) + pivot,
                np.column_stack([u * .779, .146 + .754 * u]))

    wrap(start, project)


def sailmaker():
    for i in (0, 1):
        for yard in RIG[i]:
            canvas(yard)
        pennon(i)
    # The embroidered appliques are made by the same sail loft as the player's.
    # Give them one independent, matte finish on this vessel.
    assert list(model.slots) == [DUCK]
    model.slots = {BLOOD: 0}
