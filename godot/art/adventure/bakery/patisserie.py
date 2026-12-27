"""Small food sculptures shared between the pickups and the patisserie displays."""
from sugar import *  # noqa: F403


def leaf(pos, length, rotation=I, paint=LEAF, detail=5):
    """A folded mint leaf pointing along +Z with a light-catching ridge."""
    u = np.linspace(0., 1., detail + 1)
    w = np.sin(pi * u) ** .72 * .305 * (1. + .14 * np.sin(5. * pi * u))
    height = .18 * np.sin(pi * u * .85) + .08 * u
    with at(pos, rotation, length):
        ribs = []
        for x in (-1., -.12, .12, 1.):
            ribs.append(np.stack([w * x, height + w * (.05 if abs(x) > .3 else .33), u], -1))
        colors = np.array([mix(paint, OLIVE, .38), mix(paint, LIME, .54), paint if not isinstance(paint, str)
                           else rgb(paint), mix(paint, OLIVE, .12)])
        surface = np.stack(ribs, 1)
        sheet(surface, colors, CREAM, close=False, flip=True)
        sheet(surface - [0, .015, 0], colors * .75, CREAM, close=False)
        if detail > 5:
            pipe((ribs[1] + ribs[2]) * .5, np.linspace(.018, .003, len(u)), LIME, CREAM, 5)


def strawberry(pos, size, rotation=I, n=14, seeds=True, stem=True):
    """A plump berry with its green crown at the broad end, tip pointing down."""
    profile = [(0, -1.05), (.31, -.94), (.62, -.63), (.91, -.15), (1., .28), (.91, .65),
               (.69, .86), (.38, .93), (0., .82)]
    with at(pos, rotation, (size, size * 1.19, size)):
        lathe(ZERO, profile, ["970d31", "da0e32", "e91a39", BERRY, "ff3840", "f91e2a", BERRY, JAM, JAM],
              GLAZE, n)
        if seeds:
            for j, (y, r, count) in enumerate(((-.60, .63, 5), (-.16, .905, 8), (.26, .995, 8), (.62, .92, 7))):
                for a in angles(count, j * .36):
                    egg(radial(a) * (r - .006) + Y * y, (.045, .073, .035), "ffd46b", CREAM,
                        n=4, rows=2, rotation=turn(a, -.48 + .26 * j))
        if stem:
            for i, a in enumerate(angles(6, .31)):
                leaf(Y * .925, .92 if i % 2 else 1.0, turn(a, .33 + .14 * cos(i)), LEAF if i % 2 else LIME, 4)
            pipe([(0, .80, 0), (0, 1.07, 0), (.15, 1.32, -.13)], [.095, .10, .06], OLIVE, CREAM, 7)


def cream(pos, radius, height, paint=PEARL, n=14, lean=.22, twist=1.1):
    """Soft peaked cream piped through a star nozzle."""
    a = angles(n)
    contours = []
    for r, y in ((0., 0.), (.89, .02), (1., .19), (.94, .4), (.78, .58), (.55, .72), (.24, .87), (0., 1.)):
        ridge = (1. + .16 * np.cos(a * (n // 2))) * r * radius
        ring = plan(a + twist * y, ridge, height * y)
        ring[:, 0] += radius * lean * y ** 4
        contours.append(ring + pos)
    tint = mix(paint, BUTTER, .14 * (.5 - .5 * np.cos(a * (n // 2))))
    sheet(contours, tint, CREAM)


def dome(pos, radius, paint, n=14):
    """Candied cherry and short curl of stem."""
    egg(pos, (radius, radius * .96, radius), paint, GLAZE, n=n)
    with at(pos, scale=radius):
        pipe(curve([(0, .86, 0), (.2, 1.5, -.14), (.74, 1.94, -.35)], 3), .071, OLIVE, CREAM, 5)


def sponge(radius, low, high, paint=BISCUIT, n=52):
    """Two toasted edges, softer porous crumb in between."""
    a = angles(n)
    stack, tones = [], []
    for r, u, crust in ((0, 0., .86), (.97, 0., .89), (.995, .07, .58), (1., .18, .20),
                        (1., .52, 0.), (.998, .85, .12), (.99, .95, .57), (.96, 1., .81), (0, 1., .85)):
        ring = plan(a, radius * r, low + u * (high - low))
        wobble = noise(ring, 12, 84)
        ring[:, [0, 2]] *= 1. + wobble[:, None] * .008
        stack.append(ring)
        tones.append(mix(paint, CARAMEL, np.clip(crust + .22 * wobble, 0, 1)))
    sheet(stack, tones, CRUMB)


def drip(radius, y, paint, depth, count, seed, n=90):
    """Drips of varying widths drawn down from a poured mirror glaze."""
    r = np.random.default_rng(seed)
    a = angles(n)
    drop = np.full(n, depth * .29)
    for angle in angles(count, .25):
        where = angle + r.uniform(-.09, .09)
        width = r.uniform(.21, .43) * tau / count
        dist = np.abs((a - where + pi) % tau - pi) / width
        drop = np.maximum(drop, depth * (.29 + r.uniform(.28, .78) * np.exp(-dist ** 2.8)))
    rings = []
    for reach, offset, factor in ((.96, 0., 1.), (1., 0., .99), (1.026, 0., .79), (1.018, 0., .28),
                                  (1., .026, 0.), (.93, .035, 0.), (.76, .035, 0.), (0, .031, 0.)):
        rings.append(plan(a, radius * reach, y + offset * radius - factor * drop))
    sheet(rings, paint, GLAZE)


def plate(pos, radius, paint, n=32, edge=GOLD):
    with at(pos, scale=radius):
        lathe(ZERO, [(0, 0.), (.74, 0.), (.94, .04), (1., .087), (.99, .134), (.94, .16),
                     (.87, .117), (.73, .085), (0., .085)], paint, ENAMEL, n)
        hoop((0, .141, 0), .976, .018, edge, BRASS, n, 5)


def fleuron(pos, size, paint, rotation=I, finish=BRASS):
    """Four pointed glint."""
    outline = [(0, 1), (-.22, .24), (-.79, 0), (-.23, -.22),
               (0, -1), (.23, -.22), (.79, 0), (.22, .24)]
    with at(pos, rotation, size):
        tablet(ZERO, outline, .19, paint, finish, .12)


def paw(pos, size, paint, rotation=I, finish=CREAM):
    with at(pos, rotation, size):
        pad = curve([(0, .17), (.28, .05), (.52, -.35), (.48, -.60),
                     (.27, -.66), (0, -.57), (-.27, -.66), (-.48, -.60),
                     (-.52, -.35), (-.28, .05)], 3, True)
        tablet(ZERO, pad, .21, paint, finish, .18)
        for s in (-1., 1.):
            for x, y, r, roll in ((.22, .53, .198, .12), (.61, .24, .17, .44)):
                egg((s * x, y, .012), (r, r * 1.36, r * .65), paint, finish, 10, 5,
                    turn(roll=-s * roll))


def gateau():
    """A fraisier on scalloped gold foil. Sliced fruit in the middle and whole berries above."""
    a = angles(120)
    r = .60 + .01 * np.cos(a * 24)
    plate_edge = [plan(a, r * reach, level) for reach, level in
                  ((0., 0.), (.97, 0.), (1., .015), (.99, .035), (.93, .043), (0., .043))]
    sheet(plate_edge, GOLD, BRASS)
    hoop((0, .045, 0), .572, .009, HONEY, BRASS, 72, 5)
    sponge(.488, .058, .256, "f9c376", 72)
    drum((0, .245, 0), .497, .055, "ca1742", GLAZE, .023, 64)
    drum((0, .345, 0), .485, .182, MILK, CREAM, .024, 64)
    drum((0, .438, 0), .494, .042, "ce1442", GLAZE, .018, 64)
    sponge(.49, .453, .625, "ffcc84", 72)
    # The fresh cut of a strawberry in each bay of the cream.
    for i, a in enumerate(angles(14, .13)):
        with at(radial(a) * .482 + Y * .34, turn(a), .077):
            outline = curve([(0, 1.06), (.65, .30), (.78, -.34), (.48, -.76), (0, -.67),
                             (-.48, -.76), (-.78, -.34), (-.65, .30)], 2, True)
            tablet(ZERO, outline, .18, BERRY, GLAZE)
            tablet(Z * .127 - Y * .045, outline * .62, .085, "ff8874", GLAZE)
            egg((0, -.22, .18), (.18, .28, .052), "ffe8bb", CREAM, 7, 4)
    drip(.502, .635, "f2264d", .129, 17, 111, 144)
    for i, a in enumerate(angles(25)):
        with at(radial(a) * .501 + Y * .044, turn(a), (1.16, 1., .90)):
            cream(ZERO, .061, .085, PEARL, 10, .49)
    # A collar of cream with alternating tilted fruit.
    for i, a in enumerate(angles(12, .08)):
        with at(radial(a) * .394 + Y * .638, turn(a)):
            if i % 2:
                cream(ZERO, .109, .206, PEARL, 16, .32, 1.45)
                egg((.024, .192, .006), .022, HONEY, BRASS, 8, 4)
            else:
                cream(ZERO, .109, .098, MILK, 10)
                strawberry((0, .169, 0), .111, turn(.26, -.51, .27), 16)
    cream((.01, .64, 0), .219, .251, PEARL, 18)
    for i, a in enumerate((.53, 1.66, 3.48, 5.31)):
        leaf(Y * .768, .317, turn(a, -.31), LEAF if i % 2 else LIME, 8)
    strawberry((.01, .938, .033), .151, turn(.52, -.06, -.20), 24)
    # Curved chocolate ribbons rising out of the cream.
    for x, yaw, spin in ((-.18, -.46, .15), (.174, .67, -.28)):
        with at((x, .849, -.083), turn(yaw, -.2, spin)):
            a = np.linspace(-.56 * pi, 1.24 * pi, 30)
            path = np.stack([.088 * np.cos(a), .072 + .185 * np.sin(a), a * .013], -1)
            pipe(path, .019, COCOA, GLAZE, 9, anchor=Z, narrow=1.94)
            pipe(path + Z * .034, .004, HONEY, BRASS, 5)
    for a in angles(9):
        egg(radial(a) * .256 + Y * .676, .029, GOLD, BRASS, 8, 5)


def heart():
    """A heart-shaped shortbread coin with an inset of jam and a buttercream paw on both faces."""
    right = curve([(0, .204), (.096, .302), (.222, .333), (.348, .286), (.423, .167),
                   (.422, .034), (.358, -.088), (.226, -.229), (.078, -.354), (0, -.412)], 6)
    outline = np.vstack([right, right[-2:0:-1] * [-1, 1]])
    outline = curve(outline[::6], 3, True)
    r = np.linspace(0., tau, len(outline), endpoint=False)
    edge = outline * (1. + .010 * np.cos(r * 18))[:, None]
    # Keep the red layer of fruit visible even as the spinning pickup turns edge-on.
    tablet(ZERO, edge * .991, .059, BERRY, GLAZE, .044)
    for side in (0., pi):
        with at(rotation=turn(side)):
            tablet(Z * .044, edge, .052, "d66c21", CRUMB, .034)
            tablet(Z * .064, edge * .982, .059, "ffbd4a", CRUMB, .048)
            tablet(Z * .092, outline * .804, .047, GOLD, BRASS, .061)
            tablet(Z * .118, outline * .718, .032, "cc243a", GLAZE, .09)
            for size, thick, z, tint in ((.892, .013, .092, BUTTER), (.768, .008, .122, HONEY)):
                pipe(np.column_stack([outline * size, np.full(len(outline), z)]), thick, tint, BRASS,
                     6, loop=True, anchor=Z)
            paw((0., -.014, .139), .190, "ffe285", finish=BRASS)
            for x, y, s in ((-.195, -.064, .030), (.195, -.064, .030), (0, -.201, .04)):
                fleuron((x, y, .139), s, PEARL, finish=GLAZE)
            for i in range(0, len(outline), 2):
                x, y = outline[i] * .885
                egg((x, y, .098), .019, "fff3b0", GLAZE, 7, 4)


def croissant():
    """Laminated pastry. Each turn of the dough overlaps the previous one at a different angle."""
    def surface(t, a, amount):
        turn_x = t * 2.39
        turn_y = t * 2.18
        spine = np.stack([.695 * np.sin(turn_x), .56 * np.cos(turn_y), .03 * np.sin(4.6 * t)], -1)
        normal = unit(np.stack([1.22 * np.sin(turn_y), 1.66 * np.cos(turn_x), t * 0], -1))
        taper = np.maximum(0., 1. - np.abs(t) ** 1.3) ** .72
        taper *= 1. + .033 * np.sin(2 * a + 4.2 * t) + .014 * np.sin(5 * a - 14. * t)
        along = normal * (.48 * np.cos(a))[..., None] + Z * (.533 * np.sin(a))[..., None]
        return spine + along * (amount * taper)[..., None]

    # The exposed side of each roll toasts dark. The fine leaves of dough just
    # inside stay light. Their overlap wraps around the back of the croissant.
    def seam(x, a):
        return x + (1 - abs(x) ** 1.4) * (
            math.copysign(.097, x) * np.cos(a - .55 + x * .6)
            + .025 * np.sin(3 * a + 9 * x) + .009 * np.cos(5 * a - 7 * x))

    a = angles(54)
    bands = [-1., -.87, -.692, -.46, -.177, .15, .416, .679, .854, 1.]
    sections = [
        (0., .862, "752409"), (.021, 1.0, "ed913b"), (.043, 1.024, "ffd57b"),
        (.068, .99, "a34b20"), (.10, 1.055, "ffb557"), (.16, 1.059, "fb9433"),
        (.34, 1.085, "db5f14"), (.53, 1.073, "c74816"), (.70, 1.054, "ad310c"),
        (.82, 1.050, "d86412"), (.86, 1.048, "ed9121"), (.89, 1.005, "882907"),
        (.935, 1.024, "df7224"), (.957, 1.016, "ffc773"), (.984, .980, "aa4115"),
        (1., .862, "752409")]
    for low, high in zip(bands, bands[1:]):
        lo, hi = seam(low, a), seam(high, a)
        rings, shades = [], []
        for part, amount, paint in sections:
            t = lo + (hi - lo) * part
            p = surface(t, a, amount)
            rings.append(p)
            pale = .50 * np.clip(-np.cos(a) + .13, 0., 1.) + .022
            mottled = noise(p, 9., 26) * .24 + noise(p, 27., 13) * .10
            shades.append(mix(paint, "ffcd6a", np.clip(pale + mottled, 0., .84)))
        sheet(rings, shades, CREAM)

    # Loose buttery flakes follow the outer curve. A handful of almonds near the crown.
    random = np.random.default_rng(82)
    for i in range(58):
        angle = random.uniform(-1.42, 1.51)
        band = random.integers(1, len(bands) - 2)
        start = seam(bands[band], angle)
        end = seam(bands[band + 1], angle)
        share = random.uniform(.14, .85)
        t = start + (end - start) * share
        w = np.interp(share, [q[0] for q in sections], [q[1] for q in sections])
        p = surface(t, angle, w)
        forward = unit(surface(t + .005, angle, w) - surface(t - .005, angle, w))
        across = unit(surface(t, angle + .01, w) - p)
        normal = unit(np.cross(across, forward))
        basis = np.column_stack([forward, normal, np.cross(forward, normal)]) @ turn(random.uniform(0., pi))
        if i < 13 and abs(t) < .65:
            egg(p, (.044, .014, .076), "ffdb8d", CRUMB, 9, 4, basis)
        else:
            egg(p, (.017, .008, random.uniform(.024, .055)), "ffb74f", CRUMB, 6, 3, basis)
