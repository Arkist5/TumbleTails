"""The patisserie's marble display, little cakes and afternoon tea service."""
from patisserie import *  # noqa: F403

BLUEBERRY = "454a99"
LEMON = "ffb319"
PORCELAIN = "fff9eb"


def lemon(pos, radius, rotation=I, count=8):
    """Small wheels of preserved lemon, with a ring of pith around the fruit."""
    with at(pos, rotation, radius):
        drum(ZERO, 1., .19, LEMON, CREAM, .068, 21)
        drum(Y * .059, .922, .127, "fff0af", CREAM, .026, 20)
        for i, a in enumerate(angles(count)):
            b = np.linspace(a + .059, a + tau / count - .059, 4)
            rind = np.vstack([np.column_stack([np.sin(b), np.cos(b)]) * .806,
                              [[.102 * sin(b.mean()), .102 * cos(b.mean())]]])
            centre = rind.mean(0)
            tablet((centre[0], .129, -centre[1]), rind - centre, .044,
                   "ffca34" if i % 2 else LEMON, GLAZE, .047, FRONT.T)


def cupcake(case, icing, fruit, phase):
    """Crimped paper cup and a continuous ribbon twisted from a star nozzle."""
    a = angles(32)
    rings = []
    for y, r in ((0., .0), (.002, .139), (.019, .146), (.153, .179), (.157, .155)):
        rings.append(plan(a, r * (1. + .077 * np.cos(16 * a)), y))
    sheet(rings, mix(case, PEARL, .12 + .11 * np.cos(16 * a)), CREAM)
    egg((0., .165, 0), (.199, .066, .199), BISCUIT, CRUMB, 16, 6)
    if case in ("e8527a", "ed6299"):
        cream((.0, .195, 0.), .163, .311, icing, 18, .158, 1.57)
    else:
        egg((0., .228, 0.), (.155, .058, .155), icing, CREAM, 14, 5)
        u = np.linspace(0., 1., 39)
        path = plan(2.59 + phase * .4 + u * tau * 2.31, .101 * (1. - u ** 1.51), .236 + .195 * u + .044 * u ** 7)
        width = .066 * (1. - .32 * u ** 3 - .65 * u ** 18)
        path[:4, 1] -= [.041, .025, .016, .008]
        width[:3] = [.018, .038, .055]
        pipe(path, width, icing, CREAM, 10, flutes=5, twist=1.05, anchor=Y)
    with at((.011, .470, .008), turn(phase)):
        dome((0, 0, 0), .055, fruit, 9)
        leaf((0., .032, 0.), .086, turn(.47, -.27), LEAF, 4)


def entremet(index):
    """Lemon and bergamot, chocolate and raspberry, violet and blueberry."""
    crumb, filling, glaze = [(BUTTER, MILK, LEMON), ("814133", "ffd4bb", COCOA),
                              ("bd7858", "ffe8ed", "cd4b78")][index]
    plate((0., 0., 0.), .391, PEARL, n=23)
    for y in (.034, .194):
        sponge(.327, y, y + .101, crumb, 24)
    drum(Y * .169, .335, .104, filling, CREAM, .016, 24)
    drum(Y * .172, .341, .034, ("f09703", BERRY, BLUEBERRY)[index], GLAZE, .009, 24)
    drip(.332, .302, glaze, .119, 10, 91 + index, 58)
    for j, a in enumerate(angles(8, .27)):
        with at(.252 * radial(a) + Y * .309, turn(a)):
            if j % 2:
                cream(ZERO, .069, .10, PEARL, 10, .46)
            else:
                egg(Y * .031, .034, (MILK, ROSE, BLUEBERRY)[index], GLAZE, 8, 4)
    cream(Y * .311, .138, .151, PEARL, 12)
    for a in (.19, 1.98, 4.85):
        leaf((0., .362, 0.), .181, turn(a + index * .96, -.386), LEAF, 5)
    if index == 0:
        lemon((.035, .430, -.021), .123, turn(.28, 1.02), 7)
        lemon((-.074, .394, .047), .091, turn(-.52, .75), 7)
    elif index == 1:
        strawberry((-.061, .453, .034), .093, turn(pitch=-.27, roll=.32), 11, seeds=False)
        strawberry((.063, .437, -.058), .081, turn(roll=-.53), 11, seeds=False)
    else:
        for j, a in enumerate(angles(5)):
            egg(.098 * radial(a) + Y * (.416 + .029 * cos(j * 2)), .061,
                BLUEBERRY if j % 2 else "322458", GLAZE, 9, 5)
        egg((0., .482, 0.), .076, BLUEBERRY, GLAZE, 10, 5)
        for i, a in enumerate((-1.75, 1.185)):
            with at(radial(a) * .132 + Y * .431, turn(a, .4, -1.05)):
                box(ZERO, (.174, .086, .023), COCOA, GLAZE, .009, .005, 2)
                pipe([(-.084, .009, .012), (.084, .009, .012)], .005, HONEY, BRASS, 5)


def marble():
    """Marbling painted into the polished stone, including its rounded lip."""
    rings = []
    for b, y in ((.04, .598), (.012, .611), (0., .635),
                 (0., .689), (.014, .713), (.043, .723), (.127, .723)):
        corners = rounded(3.4 - 2 * b, 1.55 - 2 * b, max(.03, .12 - b), 4).reshape(4, 5, 2)
        rim = []
        for i, corner in enumerate(corners):
            rim.extend(corner)
            rim.extend(np.linspace(corner[-1], corners[(i + 1) % 4, 0], 44 if i % 2 else 15)[1:-1])
        x, z = np.array(rim).T
        rings.append(np.column_stack([x, np.full_like(x, y), z]))
    points = np.array([np.broadcast_to([0., .598, 0], rings[0].shape), *rings,
                       np.broadcast_to([0., .723, 0.], rings[-1].shape)])
    ribbon = points[..., 0] - .65 * points[..., 1] + .47 * points[..., 2]
    waves = np.sin(7.6 * ribbon + noise(points, 4.8, 21) * .90 + .47 * noise(points, 13., 17))
    col = mix(PORCELAIN, "b095a6", .33 * smooth(.69, .96, waves))
    sheet(points, mix(col, "a3abc5", .14 * smooth(.58, 1., -waves)), ENAMEL)


def casework():
    """Brass, lacquered wood and small inlaid sunburst drawers on both sides."""
    for x in (-1.35, 1.35):
        for z in (-.515, .515):
            lathe((x, 0., z), [(0., 0.), (.089, 0.), (.112, .031), (.087, .077),
                                (.082, .111), (.123, .150), (0., .15)], GOLD, BRASS, 12)
    box(Y * .37, (3.132, .497, 1.327), PINE, ENAMEL, .123)
    for y, w, h, d, paint, finish in ((.164, 3.225, .085, 1.415, GOLD, BRASS),
                                      (.218, 3.188, .063, 1.393, JADE, ENAMEL),
                                      (.559, 3.238, .072, 1.401, JADE, ENAMEL),
                                      (.606, 3.308, .057, 1.45, GOLD, BRASS)):
        box(Y * y, (w, h, d), paint, finish, .111, .022, 3)
    for side in (0, pi):
        with at(rotation=turn(side)):
            for x in (-1., 0., 1.):
                with at((x, .384, .668)):
                    panel(ZERO, (.916, .27), .043, JADE, ENAMEL, .043, 2)
                    trim(Z * .026, (.883, .242), .038, .012, GOLD)
                    for s in (-1, 1):
                        pipe([(s * .308, .004, .026), (s * .089, .004, .026)], [.006, .014], HONEY, BRASS, 5)
                    egg(Z * .049, (.073, .058, .059), GOLD, BRASS, 11, 5)
            with at((1.569, .386, 0.), turn(pi / 2)):
                trim(Z * .005, (1.041, .239), .081, .013)
                for x in (-.271, 0., .271):
                    fleuron((x, 0., .011), .079 if x == 0 else .043, HONEY)
            for s in (-1, 1):
                drum((1.493 * s, .383, .631), .052, .338, GOLD, BRASS, .012, 9)
    marble()


def counter():
    casework()
    box((0., .786, -.335), (3.188, .139, .786), MINT, ENAMEL, .097, .029)
    box((0., .858, -.335), (3.241, .053, .801), GOLD, BRASS, .089, .021)
    for index, x in enumerate((-1.04, 0., 1.04)):
        with at((x, .884, -.336)):
            entremet(index)
    box((0., .744, .389), (3.169, .054, .499), "ffdd93", BRASS, .101, .021)
    flavours = [(MINT, MILK, BERRY), ("e8527a", "ffa2bc", JAM), (SKY, BUTTER, BLUEBERRY),
                (LEMON, GANACHE, BERRY), ("ed6299", MILK, JAM), (JADE, "ffa6ae", BERRY)]
    for i, x in enumerate(np.linspace(-1.28, 1.28, 6)):
        with at((x, .772, .394)):
            cupcake(*flavours[i], .55 * i)


# Sevres blue on cream, with little overglaze roses.
COBALT = "264397"
CERULEAN = "4e85e1"
CHINA = "fff2d8"
ROSE_LEAF = "178875"


def ornament(profile, center_y):
    """Conform a relief made in the XY plane to the curve of a vessel."""
    radii, heights = np.asarray(profile).T
    center_radius = np.interp(center_y, heights, radii)

    def fit(points):
        x, y, z = points.T
        y += center_y
        dist = z + np.interp(y, heights, radii)
        return plan(x / center_radius, dist, y)

    return relief(fit)


def rosework():
    """Paired, curling leaf sprays set off a rose made of two overlapping whorls."""
    for s in (-1., 1.):
        with at(scale=(s, 1., 1.)):
            stem = curve([(.131, -.11, 0.), (.261, -.161, 0.), (.419, -.084, 0.),
                          (.517, .082, 0.), (.625, .124, 0.)], 3)
            pipe(stem, np.linspace(.013, .004, len(stem)), GOLD, BRASS, 5, anchor=Z)
            for i, (x, y, az) in enumerate(((.24, -.012, .28), (.363, .057, -.53), (.447, -.14, -1.76),
                                              (.55, -.013, -1.14), (.514, .162, .52))):
                egg((x, y, .003), (.039, .079, .021), ROSE_LEAF if i % 2 else JADE, ENAMEL, 8, 4,
                    turn(roll=az))
            fleuron((.716, .0, .001), .053, GOLD)
    for i, a in enumerate(angles(7, .05)):
        with at(rotation=turn(roll=a)):
            egg((0., .111, .003), (.069, .097, .034), ROSE if i % 2 else "e92a61",
                ENAMEL, 8, 4, turn(roll=.16))
    for i, a in enumerate(angles(5, .19)):
        with at(rotation=turn(roll=a)):
            egg((0., .063, .029), (.057, .077, .035), "ff94a3" if i % 2 else "ff6076",
                ENAMEL, 8, 4, turn(roll=.35))
    egg((0., 0., .048), (.063, .063, .042), GOLD, BRASS, 10, 4)


def spout():
    """Rounded swan neck with a dark hollow throat and a flared gilt lip."""
    controls = [(.476, .627, .0), (.704, .66, .0), (.926, .756, .0), (1.051, .951, .0),
                (1.151, 1.161, .0), (1.292, 1.342, .0), (1.471, 1.429, .0), (1.542, 1.466, .0)]
    path = curve(controls, 3)
    tangent = unit(np.gradient(path, axis=0))
    u = unit(np.cross(tangent, Z))
    v = np.cross(tangent, u)
    angle = angles(22)
    ring = u[:, None] * np.cos(angle)[None, :, None] + v[:, None] * np.sin(angle)[None, :, None]
    width = np.interp(np.linspace(0, 7, len(path)), np.arange(8), [.245, .266, .184, .127, .108, .111, .133, .168])
    outer = path[:, None] + ring * width[:, None, None]
    p = list(outer)
    colors = [mix(CHINA, COBALT, t) for t in (1., 1., 1., .9, .53, .20, .056)] + [rgb(CHINA)] * (len(outer) - 7)
    for i, w, shade in ((-1, .137, CHINA), (-2, .090, "9d6241"), (-4, .076, "633529"),
                        (-6, .083, "341727"), (-7, .0, NIGHT)):
        p.append(path[i] + ring[i] * w)
        colors.append(rgb(shade))
    sheet(p, np.array(colors)[:, None], ENAMEL)
    for index, size in ((5, .018), (16, .013), (19, .021)):
        pipe(outer[index], size, GOLD, BRASS, 6, loop=True, anchor=tangent[index])
    pipe(path[-1] + ring[-1] * .153, .024, GOLD, BRASS, 7, loop=True, anchor=tangent[-1])


def teapot():
    lip = [(.402, .115), (.44, .211), (.537, .269), (.65, .368), (.717, .461),
           (.761, .562), (.777, .659), (.778, .787), (.765, .893), (.735, 1.0),
           (.683, 1.106), (.599, 1.231), (.513, 1.324), (.468, 1.365), (.463, 1.429)]
    for y, radius, thick, tint in ((.036, .419, .021, GOLD),
                                   (.503, .745, .023, GOLD), (.554, .759, .011, GOLD),
                                   (1.179, .637, .013, GOLD), (1.231, .606, .021, GOLD),
                                   (1.424, .477, .023, GOLD)):
        hoop(Y * y, radius, thick, tint, n=46, sides=6)
    lathe(ZERO, [(0., 0.), (.374, 0.), (.423, .026), (.426, .097), (.392, .138), (.352, .224)],
          COBALT, ENAMEL, 36)
    # Twelve scallops at the foot, smooth white porcelain across the decorated band.
    a = angles(60)
    pipe(plan(a, .422 + .014 * np.cos(12 * a), .156), .014, HONEY, BRASS, 5, loop=True, anchor=Y)
    rings, paint = [], []
    for i, (r, y) in enumerate(lip):
        flutes = .014 * (1. - smooth(.386, .56, y)) * np.cos(12 * a)
        rings.append(plan(a, r + flutes, y))
        tint = CERULEAN if i in (3, 4, 11) else COBALT
        glaze = np.broadcast_to(rgb(CHINA if .54 < y < 1.22 else tint), (len(a), 3))
        paint.append(glaze * (1. + .135 * flutes[:, None] / .014))
    sheet(rings, paint, ENAMEL)
    for side in (0., pi):
        with at(rotation=turn(side)), ornament(lip, .859):
            rosework()
    # Bell lid, gilded collar and a ruby knob.
    lathe(ZERO, [(0., 1.367), (.454, 1.382), (.504, 1.406), (.514, 1.446), (.492, 1.486),
                 (.439, 1.497), (.396, 1.523), (.331, 1.60), (.243, 1.653), (.11, 1.668), (.0, 1.66)],
          [COBALT, COBALT, INDIGO, COBALT, COBALT, CERULEAN, CHINA, CHINA, PORCELAIN, CHINA, CHINA],
          ENAMEL, 40)
    for y, r in ((1.46, .505), (1.516, .42), (1.651, .217)):
        hoop(Y * y, r, .018, GOLD, n=36, sides=6)
    lathe((0., 1.647, .0), [(.184, .0), (.186, .025), (.124, .059), (.085, .098),
                              (.133, .168), (.088, .19)], GOLD, BRASS, 22)
    egg((0., 1.85, 0.), (.142, .143, .142), BERRY, GLAZE, 22, 10)
    for a in angles(5, .42):
        leaf((0., 1.985, 0.), .127, turn(a, .62), ROSE_LEAF, 5)
    pipe([(0., 1.951, 0.), (.01, 2.012, 0.), (.053, 2.049, -.013)], [.013, .016, .01], GOLD, BRASS, 8)
    # A porcelain ear, with a thumb rest where it curls back towards the lid.
    handle = curve([(-.528, 1.214, .0), (-.752, 1.291, .0), (-1.045, 1.334, .0),
                    (-1.234, 1.196, .0), (-1.242, .94, .0), (-1.076, .716, .0),
                    (-.895, .575, .0), (-.622, .445, .0)], 4)
    thickness = np.interp(np.linspace(0., 1., len(handle)), [0., .12, .43, .75, 1.],
                          [.157, .094, .073, .085, .146])
    pipe(handle, thickness, COBALT, ENAMEL, 12, anchor=Z)
    for side in (-1., 1.):
        pipe(handle + Z * (thickness * side)[:, None], .011, GOLD, BRASS, 6, anchor=Z)
    egg((-.803, 1.386, .0), (.149, .044, .106), GOLD, BRASS, 13, 5, turn(roll=-.128))
    for p in ((-.651, 1.259, .0), (-.73, .487, .0)):
        egg(p, (.069, .116, .126), GOLD, BRASS, 12, 6, turn(roll=.26 if p[1] < 1. else -.245))
    spout()


def teacup():
    plate(ZERO, .643, COBALT, 29)
    hoop(Y * .076, .512, .014, HONEY, n=26, sides=5)
    drum(Y * .099, .226, .099, GOLD, BRASS, .022, 20)
    basin = [(.169, .111), (.239, .145), (.319, .192), (.361, .249),
             (.387, .309), (.401, .409), (.415, .534), (.442, .590), (.459, .622)]
    lathe(ZERO, [(.0, .118)] + basin + [(.422, .626), (.39, .572), (.364, .497), (.0, .444)],
          [INDIGO, COBALT, CERULEAN, COBALT, INDIGO, CHINA, CHINA, CHINA, CERULEAN, COBALT,
           CHINA, CHINA, CHINA, CHINA], ENAMEL, 34)
    for y, radius in ((.247, .36), (.58, .439), (.625, .448)):
        hoop(Y * y, radius, .015, GOLD, n=32, sides=5)
    for a in (0., pi):
        with at(rotation=turn(a)), ornament(basin, .426), at(scale=.52):
            rosework()
    # Amber tea, a reflection near the rim and a slice of lemon.
    lathe(ZERO, [(.365, .481), (.397, .527), (.364, .52), (.26, .517), (.0, .517)],
          ["7d2110", "fab62b", "d37416", "a0320d", "6a170a"], GLAZE, 36)
    pipe(plan(np.linspace(-1.975, -.942, 10), .346, .523),
         .008 * np.sin(np.linspace(0., pi, 10)), "ffbe4f", CREAM, 5)
    lemon((.122, .522, -.076), .183, turn(.36, .038, .043))
    path = curve([(.366, .502, 0), (.562, .604, 0), (.685, .529, 0),
                  (.661, .394, 0), (.53, .328, 0), (.339, .269, 0)], 4)
    pipe(path, .047, COBALT, ENAMEL, 10, anchor=Z)
    for s in (-1., 1.):
        pipe(path + Z * s * .043, .009, GOLD, BRASS, 5, anchor=Z)


def preserves(paint, jam):
    """Enamelled preserves jars, a little fruit label and checked cloth tied over each lid."""
    profile = [(.226, .0), (.274, .025), (.297, .089), (.296, .461), (.271, .493),
               (.249, .573), (.262, .68)]
    lathe(ZERO, [(0., 0.)] + profile + [(.0, .68)],
          ["52142f", "872343", "610d35", jam, jam, "772043", "541333", JAM, JAM], GLAZE, 21)
    with ornament(profile, .289):
        # A flat medallion conforms to the barrel, without a raised glass rim.
        ellipse = np.column_stack([np.sin(angles(23)), np.cos(angles(23))])
        tablet(ZERO, ellipse * [.244, .187], .024, GOLD, BRASS, .042)
        tablet((0., 0., .014), ellipse * [.227, .171], .019, MILK, ENAMEL, .054)
        egg((0., -.017, .022), (.084, .092, .026), jam, GLAZE, 10, 5)
        for s in (-1., 1.):
            egg((.037 * s, .071, .026), (.019, .055, .019), ROSE_LEAF, ENAMEL, 7, 4, turn(roll=-s * .83))
    a = angles(48)
    ruffle = np.cos(12 * a)
    skirt = []
    for height, r, fold in ((.518, .286, .037), (.531, .335, .035), (.571, .327, .029),
                            (.63, .265, .007), (.695, .294, .011), (.721, .271, .0)):
        skirt.append(plan(a, r + fold * ruffle, height - fold * np.cos(6 * a + .5)))
    sheet(skirt, mix(MILK, paint, .52 + .43 * ruffle), CLOTH)
    hoop(Y * .647, .282, .021, HONEY, n=24, sides=5)
    # A square grid meets a round lid. Preserve crisp woven squares at the centre.
    u, v = np.meshgrid(np.linspace(-1, 1, 11), np.linspace(-1, 1, 11))
    x, z = u * np.sqrt(1. - .5 * v ** 2), -v * np.sqrt(1. - .5 * u ** 2)
    y = .724 + .038 * (1. - x ** 2 - z ** 2)
    top = np.stack([x * .273, y, z * .273], -1)
    for i in range(10):
        for j in range(10):
            col = mix(MILK, paint, (.023, .59, .99)[i % 2 + j % 2])
            sheet(top[i:i + 2, j:j + 2], col, CLOTH, close=False)
    hoop(Y * .72, .27, .012, paint, CLOTH, 28, 5)
    with at((0., .645, .298)):
        for s in (-1., 1.):
            loop = curve([(0., 0., 0.), (.071 * s, .055, .0), (.132 * s, .048, -.03),
                          (.12 * s, .007, -.032), (.04 * s, -.006, .012),
                          (.069 * s, -.061, .036), (.086 * s, -.128, .056)], 2)
            pipe(loop, .012, HONEY, CREAM, 5, anchor=Z)
        egg(Z * .01, .028, GOLD, BRASS, 8, 4)


def teaspoon():
    with at(rotation=turn(-.157)):
        with at((0., .0, -.217), scale=(.109, .065, .169)):
            lathe(ZERO, [(.0, .0), (.39, .0), (.78, .30), (.98, .776), (1., 1.),
                        (.886, .868), (.677, .485), (.25, .211), (.0, .19)], GOLD, BRASS, 16)
        pipe([(0., .058, -.082), (0., .053, .003), (.0, .031, .248), (.0, .023, .37), (.0, .02, .449)],
             [.029, .026, .033, .047, .022], GOLD, BRASS, 8, anchor=Y, narrow=.412)
        egg((0., .025, .366), (.043, .023, .083), COBALT, ENAMEL, 10, 5)


def tea():
    with at((-.214, 0., -.428), turn(-.068)):
        teapot()
    with at((.836, .0, .552), turn(-.50)):
        teacup()
    with at((-1.135, .0, .491), turn(-.295), 1.04):
        preserves(BERRY, "bd1644")
    with at((-.481, .0, .779), turn(.284), .838):
        preserves(INDIGO, "5e204c")
    with at((.023, .0, .771)):
        teaspoon()
    with at((-1.151, .126, .987)):
        strawberry((-.084, 0., -.064), .133, turn(.42, -1.19, 1.18), 12, seeds=False)
        for s in (-1., 1.):
            egg((.142, -.041, s * .075), .088, BLUEBERRY if s > 0 else "33285d", GLAZE, 9, 5)
        leaf((.033, -.106, 0.), .267, turn(1.491, .144), LIME)
