"""Sailmaker's loft. All cloth is double faced, including the curled foot and appliques.
The same projection is used for the wind attributes on the cloth, borders and stitches.
"""
from dock import *  # noqa: F403
from embroidery import SEA, drop, jolly, patch, rose, trim
from spars import PEAK, RAKE, SETS, mast

CLOTH = .032
TIDE, BRINE, GLINT = "0eacb0", "087c91", "58dfd5"
SAIL, SAND, FOAM = "ffefcd", "e5bf85", "fff9e4"
LIVERY = [(TIDE, BRINE, GLINT), (SAIL, SAND, FOAM)]


class Canvas:
    def __init__(self, yard):
        self.yard = yard
        self.w = yard.half
        self.h = (yard.center - yard.foot - .056) * .5
        self.panels = 5 if yard.upper else 7
        self.edges = np.linspace(-self.w, self.w, self.panels + 1)
        self.small = yard.upper
        self.thick = (.85 if yard.index else 1.) * (.69 if self.small else 1.)

    def project(self, xyz):
        x, y, z = xyz.T
        u = x / self.w
        v = (y + self.h) / (2. * self.h)
        head = np.clip(v, .0, 1.)
        foot = 1. - head
        across = np.clip(1. - u ** 2, .0, 1.)
        seam = .5 + .5 * np.cos((u + 1.) * pi * self.panels)
        p = self.yard
        # The yard is the fixed edge. A pinched leech and lifted foot leave the
        # bottom corners tight even while the belly fills and the reef rolls.
        w = (p.clew * foot + p.half * head) * (1. - .047 * np.sin(head * pi))
        lift = self.thick * (.562 * across - .128 * (1. - seam)) * foot ** 3
        level = (self.h - y + .056) - lift
        fullness = np.sin(pi * (.926 * head + .074))
        reach = p.depth * (.232 + .768 * across) * fullness + .377 * foot * self.thick
        gutter = np.maximum(.0, seam) ** 2 * .05
        fold = (.023 - gutter) * (.5 + .5 * across) * np.minimum(1., foot * 7.)
        ripple = (.076 * np.sin(u * 16. + 1.61 * head) * foot ** 2 +
                  .062 * np.sin(6.3 * pi * v) * np.abs(u) ** 5 * np.sin(pi * head))
        relief = self.thick * (fold + ripple) + z
        pos = p.point(u * w) - level[:, None] * (Y - X * RAKE[p.index])
        pos += (relief + reach)[:, None] * p.normal
        # Avoid introducing discontinuities between the different patches of a sail.
        # The phase is a continuous wave, not an atlas coordinate.
        weight = np.sqrt(across) * np.sin(pi * (.763 * head + .237)) * (.751 if self.small else 1.)
        phase = .052 + .472 * head + .304 * (u + 1.) * .5 + .105 * p.index + .053 * self.small
        return pos, np.clip(np.column_stack([weight, phase]), .0, 1.)

    def stripes(self):
        # Panels have a slight rolled depression at the selvedge. Duplicate the
        # seam points within each side so their colours meet without interpolation.
        for i, (a, b) in enumerate(zip(self.edges[:-1], self.edges[1:])):
            nx, ny = (10, 15) if self.small else (12, 27)
            u, v = np.meshgrid(np.linspace(0., 1., nx + 1), np.linspace(0., 1., ny + 1))
            x, y = a + u * (b - a), (2. * v - 1.) * self.h
            base, edge, light = LIVERY[i % 2]
            value = (np.sin(pi * u) ** .78 * .84 + .093 * np.cos(v * pi) +
                     .027 * np.sin(x * 4.292 + y) + .14)
            tones = mix(edge, base, value)
            col = mix(tones, light, .187 * (1. - v) * (np.sin(pi * u) ** .693))
            col *= (1. - .194 * (v ** 11) - .168 * ((1. - v) ** 15))[..., None]
            sheet(np.stack([x, y, x * .0 + CLOTH], -1), col, DUCK, close=False)

    def piping(self):
        # Dark double welt, with running thread like the edging of the crew's coats.
        for s in (-1., 1.):
            with at(scale=(s, 1., 1.)):
                t = self.thick
                y = np.linspace(-self.h, self.h, 18 if self.small else 27)
                x = self.w - .124 * t
                p = np.column_stack([np.zeros_like(y) + x, y])
                trim(p, .236 * t, MARINE, BRINE, .048)
                trim(p - [.073 * t, 0.], .04 * t, BRASS, LIGHT, .06)
                for h in np.arange(-self.h + .394, self.h - .127, .21 * t):
                    face((x + .009 * t, h, .062), rounded(.034 * t, .116 * t, .017 * t, 1), IVORY, DUCK)
                # Red corner patches with a gilt border, a navy eye and one glint.
                with at((self.w, -self.h, .0), scale=(t, t, 1.)):
                    xy = np.array([[-.921, .0], [-.829, .129], [-.58, .238], [-.36, .395],
                                   [-.213, .617], [-.089, .921], [.0, .971], [.0, .0]])
                    patch(xy, GOLD, .078, 5, (-.183, .181))
                    patch(.823 * xy, RED, .094, 5, (-.149, .159))
                    drop((-.231, .247), .126, LIGHT, .108)
                    drop((-.231, .247), .078, INK, .123)
                # Diamond tabs sewn into the two outermost sea-green panels.
                for y0, r in ((self.h * .417, .24), (self.h * .21, .072)):
                    if self.small and r < .11:
                        continue
                    x0 = .5 * (self.edges[-1] + self.edges[-2])
                    with at((x0, y0, .0), scale=[t, t, 1.]):
                        patch(points(4, r, .301) * [1., 1.411], MILK, .067, 2)

    def foot(self):
        """The rolled lower row of canvas is gathered and tied at each seam."""
        r = (.101 if self.small else .144) * (1. - .071 * self.yard.index)
        v = angles(10)
        for i, (a, b) in enumerate(zip(self.edges[:-1], self.edges[1:])):
            l = np.linspace(.0, 1., 13)
            x = a + (b - a) * l
            radius = r * (.811 + .244 * np.sin(pi * l))
            path = np.column_stack([x, x * .0 - self.h, x * .0])
            base, dark, light = LIVERY[i % 2]
            # Local Y runs along +X and the radius wraps the YZ plane.
            p = path[:, None] + radius[:, None, None] * plan(v) @ ACROSS.T
            col = mix(dark, base, np.sin(pi * l)[:, None] ** .411)
            paint = mix(col, light, np.maximum(0., .533 * np.cos(v - .5 * pi)) ** 1.4)
            sheet(p, paint, DUCK)
        # Running gold cord on the outer edges and whipping on the rolled seam.
        for s in (-1., 1.):
            y = np.linspace(-self.h, self.h, 18 if self.small else 27)
            pipe(np.column_stack([y * .0 + s * self.w, y, y * .0]),
                 .044 if self.small else .061, LIGHT, DUCK, 6)
        for i, x in enumerate(self.edges):
            corner = i in (0, self.panels)
            with at((x, -self.h, .0)):
                for s in (-1., 1.):
                    hoop(X * .042 * s, r * .857, r * .339, GOLD if corner else LINEN, DUCK, 9, 5, ACROSS)
                if corner:
                    cap(ZERO, r * .863, .168, SCARLET, DUCK, 9, ACROSS)
                else:
                    # Whipped reef tails have a frayed highlight on each end.
                    for s in (-1., 1.):
                        d = (1. if (i + s * .5) % 2. < 1. else .694) * r
                        path = np.array([[.0, -.51, .0], [.091, -.84, .266],
                                         [.252, -1.86, .661], [.513, -2.533, .777]]) * [d * s, d, d * s]
                        pipe(path, [.031, .038, .031, .046], LINEN, DUCK, 6)

    def make(self):
        start = len(model.v)
        for s in (1., -1.):
            with at(scale=(1., 1., s)):
                self.stripes()
                self.piping()
                if not self.small and s > 0.:
                    with at(Y * .116):
                        if self.yard.index:
                            rose()
                        else:
                            jolly()
                elif not self.small and not self.yard.index:
                    # The mast and ladder converge in the centre on the reverse.
                    # Set two small patches on the flanking panels instead.
                    with at((-3.683, .03, .0), scale=(.602, .602, .719)):
                        jolly()
                    with at((3.683, .03, .0), scale=(.827, .827, .834)):
                        rose()
        self.foot()
        wrap(start, self.project)


def mainsail():
    for yard in SETS[0]:
        Canvas(yard).make()


def foresail():
    for yard in SETS[1]:
        Canvas(yard).make()


# The fore stay also forms the luff of the flying jib.
LEAD = np.array([mast(1, 14.428) + [.567, .0, -.12], [14.211, 2.242, -2.251]])
THROAT = LEAD[0] * .868 + LEAD[1] * .132
TACK = LEAD[0] * .218 + LEAD[1] * .782
CLEW = np.array([9.127, 5.421, -.656])
TIP = .976


def flying(p):
    """A triangular cut with a slightly curving leech and its head squared off."""
    u, v, z = p.T
    x = u * (1. - v)
    y = (1. - u) * (1. - v)
    result = v[:, None] * THROAT + x[:, None] * TACK + y[:, None] * CLEW
    # Keep all three corners and the leading edge absolutely still.
    spread = (.822 * np.sin(pi * u) + .39 * (1. - u))
    ripple = np.sin(pi * v) * spread
    weight = np.clip(.888 * ripple + .512 * np.sin(pi * u) * (1 - v) ** 2, .0, .94)
    result[:, 0] += .217 * ripple * (1. - u)
    result[:, 1] += .493 * np.sin(pi * u) * (1. - v) ** 3
    result[:, 2] += .571 * ripple + .341 * weight + z
    return result, np.column_stack([weight, .16 + .61 * v + .223 * u])


def jib():
    start = len(model.v)
    # One bold transverse band echoes the vertical stripes from broadside.
    rows = ((.0, .043, MARINE, 2), (.043, .057, GOLD, 1), (.057, .129, SAIL, 4),
            (.129, .253, TIDE, 6), (.253, .267, GOLD, 1), (.267, .284, BRINE, 1),
            (.284, .92, SAIL, 23), (.92, .938, GOLD, 1), (.938, TIP, RED, 2))
    for s in (-1., 1.):
        with at(scale=(1., 1., s)):
            for a, b, tint, count in rows:
                u, v = np.meshgrid(np.linspace(.0, 1., 21), np.linspace(a, b, count + 1))
                pattern = .953 + .068 * np.cos(5.69 * u + v * 1.81) - .063 * np.cos(6. * pi * u)
                pattern *= 1. - .132 * (v ** 4 + u ** 9 + (1. - u) ** 11)
                p = np.stack([u, v, .0 * u + CLOTH], -1)
                sheet(p, colour(tint) * pattern[..., None], DUCK, close=False)
            # Golden comets and a white four-point star sewn on top of the band.
            for x in (.271, .512, .763):
                offset = [x, .191]
                patch(points(4, 1., .344) * [.078, .046] + offset, FOAM, .063, 3)
            for x, y, r in ((.592, .577, .144), (.36, .477, .089), (.472, .707, .096)):
                patch(points(4, 1., .327) * [r, r * .423] + [x, y], GOLD, .067, 4)
            # Reinforced corners and a strip of satin thread.
            for x, delta in ((.035, .008), (.963, -.008)):
                path = np.column_stack([x + np.zeros(26), np.linspace(.021, .808, 26)])
                trim(path, .033, BRASS, LIGHT, .049)
                u = x + delta
                for v in np.arange(.033, .777, .037):
                    face((u, v, .065), rounded(.007, .018, .003, 1), IVORY, DUCK)
            for x, direction in ((1., -1.), (.0, 1.)):
                with at(X * x, scale=[direction, 1., 1.]):
                    patch([[.0, .0], [.0, .122], [.069, .057], [.22, .0]], RED, .072, 5, [.041, .031])
                    drop((.061, .033), (.038, .017), LIGHT, .083)
                    drop((.061, .033), (.022, .011), MARINE, .094)
    wrap(start, flying)
    # Rope edging uses the wind weight on the centre of each section. It remains
    # circular instead of tapering to a point at the narrow head of the sail.
    u = np.linspace(.0, 1., 21)
    v = np.linspace(.0, TIP, 42)
    boundary = np.vstack([np.column_stack([u, .0 * u]), np.column_stack([.0 * v[1:] + 1., v[1:]]),
                          np.column_stack([.0 * v[:-1], v[:0:-1]])])
    edge_p, uv = flying(np.column_stack([boundary, np.zeros(len(boundary))]))
    pipe(edge_p, .046, LINEN, DUCK, 6, loop=True)
    motion.append((len(model.v) - 1, uv.repeat(6, axis=0)))


# Each pennant lists mast number, mean height at hoist, length and free height.
ENSIGNS = (
    (0, PEAK[0] - .961, 4.447, 1.96),
    (1, PEAK[1] - .611, 4.161, 1.07),
    (1, PEAK[1] - 1.516, 3.079, .415),
)


def captain():
    """Simplified version of the Jolly Paw for the much smaller black flag."""
    from crest import cushion, TOES
    for a in (-.514, .514):
        with at(Y * -.052, turn(roll=a)):
            x = np.linspace(-1.029, 1.029, 13)
            trim(np.column_stack([x, x * 0.]), .129, PEARL, MILK, .047 + a * .009)
            for side in (-1., 1.):
                for t in (-1., 1.):
                    drop((1.003 * side, .071 * t), .101, IVORY, .059 + .004 * t, 8, 1)
    with at(scale=.85):
        pad = cushion()
        patch(pad * 1.127 + [.0, .05], INK, .103, 4)
        patch(pad, IVORY, .128, 4)
        for x, y, rx, ry, angle in TOES:
            drop((x, y), (rx + .047, ry + .049), INK, .104, 13, 2, angle)
            drop((x, y), (rx, ry), FOAM, .12, 13, 2, angle)
        drop((-.301, -.352), (.119, .141), TAR, .16, 11, 2)
        drop((.299, -.324), .198, INK, .151, 15, 2)
        patch(points(4, .128) + [.299, -.324], LIGHT, .176, 2)
        trim(soften([(-.674, -.18), (-.471, -.11), (.043, -.057), (.513, -.109)]),
             .193, RED, SCARLET, .184)
        trim(soften([(-.221, -.573), (-.101, -.62), (.0, -.539),
                     (.093, -.624), (.218, -.577)], 3), .069, INK, TAR, .164)


def fly(p, flag):
    idx, mid, length, h = ENSIGNS[flag]
    x, y, z = p.T
    u = -x / length
    v = 2. * y / h
    split = (.201, .237, .143)[flag]
    wind = .063 + .87 * u + .054 * v
    weight = np.clip(u, .0, 1.) ** .817
    # Swallowtail cut with a free edge, swelling gently away from its halyard.
    notch = (1 - abs(v)) * split * length * u ** 3
    roll = (.811 + .215 * np.sin(pi * np.minimum(u, .56)) + .114 * u)
    height = mid + y * roll + (.204, .458, .071)[flag] * u + .106 * np.sin(6.361 * u)
    result = mast(idx, mid + .811 * y)
    result[:, 0] += -.126 + x + notch
    result[:, 1] = height
    result[:, 2] += .036 + z + (.171 + .083 * flag) * u + .35 * np.sin(tau * u)
    return result, np.column_stack([weight, np.clip(wind, .0, 1.)])


def pennants():
    for k, (idx, mid, length, height) in enumerate(ENSIGNS):
        start = len(model.v)
        h = height * .5
        for s in (-1., 1.):
            with at(scale=(1., 1., s)):
                x, y = np.meshgrid(np.linspace(-length, .0, 42), np.linspace(-h, h, 15))
                q = .44 + .366 * np.sin(6.77 * x / length - .333) + .069 * y
                ink = ((INK, SEA), (WINE, SCARLET), (SAND, FOAM))[k]
                colour_field = mix(*ink, q)
                sheet(np.stack([x, y, x * .0 + .018], -1), colour_field, DUCK, close=False)
                # Contrasting luff and binding. Keep the edges sewn on both sides.
                path = np.column_stack([np.zeros(15) - .139, np.linspace(-h, h, 15)])
                trim(path, .228, BRASS if not k else MARINE, LIGHT if not k else TIDE, .032)
                for side in (-1., 1.):
                    path = np.column_stack([np.linspace(-length, -.221, 42), np.full(42, .898 * h * side)])
                    trim(path, (.062, .055, .031)[k], RED if not k else GOLD, LIGHT, .037)
                if not k:
                    with at(X * -1.637, scale=(.931, .938, .717)):
                        captain()
                    for t, y0 in ((-2.896, .377), (-3.344, -.29), (-.559, -.287)):
                        patch(points(4, .111, .341) * [1., 1.436] + [t, y0], LIGHT, .065, 3)
                elif k == 1:
                    # The small fore pennant names no team. Two gold stars match the crow's nest.
                    for x0, r in ((-.952, .313), (-1.887, .17), (-2.58, .101)):
                        patch(points(4, r, .376) + [x0, .0], FOAM, .051, 3)
        wrap(start, lambda p: fly(p, k))
        for x in (-length, .0):
            path = np.column_stack([np.full(15, x), np.linspace(-h, h, 15), np.zeros(15)])
            bound, uv = fly(path, k)
            pipe(bound, .029, GOLD if x == .0 else (SEA if k == 0 else GOLD), DUCK, 6)
            motion.append((len(model.v) - 1, uv[np.r_[0, 0:15, -1]].repeat(6, axis=0)))
        for y in (-h, h):
            path = np.column_stack([np.linspace(-length, .0, 42), np.full(42, y), np.zeros(42)])
            bound, uv = fly(path, k)
            pipe(bound, .027, (GOLD if k == 0 else RED), DUCK, 5)
            motion.append((len(model.v) - 1, uv[np.r_[0, 0:42, -1]].repeat(5, axis=0)))
