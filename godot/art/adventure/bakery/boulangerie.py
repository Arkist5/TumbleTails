"""The copper bread oven and flour piled by the kitchen door."""
from patisserie import *  # noqa: F403

IRON_BLUE = "243852"
IRON_EDGE = "415a70"
BURNISHED = "d87539"
EMBER = "5f1b22"
SPRING = 1.54


def wheat(pos, height, rotation=I, paint=HONEY, finish=BRASS):
    """A raised ear of wheat, from ground to tip."""
    with at(pos, rotation, height):
        pipe([ZERO, (.021, .431, 0), (0., .942, 0)], [.014, .018, .014], paint, finish, 6)
        for i in range(5):
            for s in (-1, 1):
                x = .073 if i < 4 else .052
                egg((s * x, .296 + .137 * i, .01), (.044, .111, .033), paint, finish, 7, 4,
                    turn(roll=-s * (.65 - .055 * i)))
        egg((.003, .91, .012), (.044, .109, .034), paint, finish, 7, 4)


def baguette(pos, length, radius, seed, rotation=I):
    """Bake the slashes into the skin so they stay put even at the end of the loaf."""
    random = np.random.default_rng(seed)
    a = angles(22)
    u = np.linspace(0., 1., 42)
    # Rounded tips and a gentle bend.
    along = (u - .5) * length
    w = radius * np.maximum(0., 1. - np.abs(2. * u - 1.) ** 5.0) ** .61
    surface = np.stack([w[:, None] * np.sin(a), along[:, None] + 0. * a, w[:, None] * np.cos(a)], -1)
    p = surface + pos
    grain = noise(p, 21., seed)
    facing_ = np.maximum(0., np.cos(a)[None]) ** .48
    pale = np.zeros_like(grain)
    crust = np.zeros_like(grain)
    for t in (np.array([-.31, -.11, .09, .296]) + random.uniform(-.026, .022, 4)):
        dist = np.abs(surface[..., 1] - t * length - surface[..., 0] * random.uniform(.39, .90))
        d = np.hypot(dist / random.uniform(.061, .076), surface[..., 0] / (radius * .90))
        pale = np.maximum(pale, (1. - smooth(.60, 1.05, d)) * facing_)
        crust = np.maximum(crust, smooth(.65, 1.05, d) * (1. - smooth(1.1, 1.52, d)) * facing_)
    surface[..., [0, 2]] *= (1. - .075 * pale + .088 * crust + .023 * grain)[..., None]
    surface[..., 0] += np.sin(u[:, None] * pi) * random.uniform(-.054, .054)
    surface[..., 2] += np.sin(u[:, None] * pi) * .038
    gold = np.clip(.30 + .38 * facing_ - .68 * crust + .21 * grain, 0., 1.)
    shade = mix(mix("9e3215", "ffae3a", gold), "ffdd8d", pale)
    sheet(surface @ rotation.T + pos, shade, CRUMB)


def arch(rx, ry, z, foot=1.021, n=36):
    a = np.linspace(pi, 0., n + 1)
    arc = np.stack([rx * np.cos(a), SPRING + ry * np.sin(a), a * 0. + z], -1)
    return np.vstack([[-rx, foot, z], arc, [rx, foot, z]])


def shell():
    """A barrel vault. The dark inner reveal recedes well behind the front band."""
    rows = [
        (1.434, .948, .595, EMBER), (1.441, .960, .715, GANACHE),
        (1.481, 1.0, .748, BURNISHED), (1.558, 1.056, .752, COPPER),
        (1.998, 1.386, .71, COPPER), (2.060, 1.438, .677, ROSE_GOLD),
        (2.096, 1.469, .578, BURNISHED), (2.096, 1.469, -.918, COPPER),
        (2.043, 1.441, -1.024, ROSE_GOLD), (1.943, 1.371, -1.084, BURNISHED),
        (1.45, .949, -1.084, COPPER), (1.433, .948, -1.011, EMBER)]
    skin = [arch(rx, ry, at_z) for rx, ry, at_z, _ in rows]
    sheet(skin, np.array([rgb(row[3]) for row in rows])[:, None], BRASS, close=False, loop=True)
    points = arch(1.976, 1.392, 0)[:, :2]
    tablet((0, 1.73, -.993), points - [0., 1.73], .242, BURNISHED, BRASS, .044)
    # Bright edges of the individual hammered copper panels.
    for z in (-.975, -.267, .493):
        pipe(arch(2.089, 1.467, z), .049, "784036", BRASS, 8, anchor=Z)
        pipe(arch(2.125, 1.506, z + .025), .025, ROSE_GOLD, BRASS, 7, anchor=Z)
    for rx, ry, z, radius, tint in ((1.462, .99, .774, .044, GOLD),
                                    (1.552, 1.058, .778, .033, ROSE_GOLD),
                                    (2.021, 1.412, .716, .039, GOLD)):
        pipe(arch(rx, ry, z), radius, tint, BRASS, 8, anchor=Z)
    count = 15
    for k in range(count):
        a = np.linspace((k + .043) * pi / count, (k + .957) * pi / count, 5)
        outer = np.stack([1.972 * np.cos(a), SPRING + 1.354 * np.sin(a)], -1)
        inner = np.stack([1.599 * np.cos(a), SPRING + 1.096 * np.sin(a)], -1)
        outline = np.vstack([outer, inner[::-1]])
        centre = outline.mean(0)
        tablet((*centre, .752), outline - centre, .124,
               ("d97938", "d76835", "ee9054", "d96d38")[k % 4], BRASS, .134)
        if k not in (6, 7, 8):
            egg((*centre, .823), (.041, .041, .027), HONEY, BRASS, 8, 4)
    for s in (-1, 1):
        panel((1.794 * s, 1.284, .773), (.397, .514), .112, ROSE_GOLD, BRASS, .047, 2)
        fleuron((1.794 * s, 1.294, .843), .104, HONEY)
    for rx, ry in ((1.754, 1.218), (1.684, 1.168)):
        pipe(arch(rx, ry, -1.12), .027, GOLD, BRASS, 6, anchor=Z)
    # Crossed bread peels on the back face.
    with at((0, 1.862, -1.114), turn(pi)):
        for s in (-1, 1):
            with at(rotation=turn(roll=s * .824)):
                panel((0., .574, .031), (.35, .475), .084, "a04424", BRASS, .132, 4)
                trim((0., .58, .074), (.303, .413), .11, .014, HONEY)
                pipe([(0., -.70, .031), (0., .402, .031)], .047, HONEY, BRASS)
                egg((0., -.699, .031), (.069, .079, .065), BURNISHED, BRASS, 8, 4)
        egg((0, 0, .079), (.074, .074, .031), COPPER, BRASS, 9, 4)
        for s in (-1, 1):
            wheat((s * .888, -.571, .006), .926, turn(roll=-s * .315))
    for s in (-1, 1):
        # Enamelled flues, with dark rolled lips and a warm brass band.
        with at((s * 1.42, 2.19, -.61)):
            # The rolled seam follows the vault, even on the steep outer side.
            seam = plan(angles(26), .301)
            seam[:, 1] = SPRING + 1.469 * np.sqrt(1. - ((s * 1.42 + seam[:, 0]) / 2.096) ** 2) - 2.19
            pipe(seam, .027, GOLD, BRASS, 6, loop=True, anchor=Y)
            lathe(ZERO, [(.304, 0.), (.305, .47), (.286, .538), (.23, .581), (.176, .596)],
                  BURNISHED, BRASS, 24)
            lathe(ZERO, [(.186, .534), (.181, .633), (.181, 1.097), (.2, 1.154)],
                  IRON_BLUE, ENAMEL, 24)
            for y, r, h, color in ((.553, .288, .066, ROSE_GOLD), (.627, .194, .064, GOLD), (.962, .194, .054, GOLD)):
                drum(Y * y, r, h, color, BRASS, .022, 22)
            lathe(ZERO, [(.187, 1.031), (.251, 1.044), (.266, 1.106), (.263, 1.175),
                          (.227, 1.209), (.151, 1.206), (.146, 1.144), (.133, 1.07)],
                  BURNISHED, BRASS, 22)
            drum((0., 1.096, 0.), .151, .018, NIGHT, CRUMB, .005, 20)


def gauge():
    """Ivory temperature dial with a gilded rim."""
    with at((0., 2.801, .811), turn(pitch=-.08)):
        for z, r, depth, tint, finish in ((.011, .34, .149, IRON_BLUE, ENAMEL), (.101, .293, .119, GOLD, BRASS),
                                         (.15, .252, .066, MILK, CREAM)):
            drum(Z * z, r, depth, tint, finish, .028, 32, FRONT)
        for i, a in enumerate(np.linspace(-2.05, 2.05, 13)):
            axis = np.array([sin(a), cos(a), 0.])
            pipe([axis * .212 + Z * .19, axis * (.151 if i % 3 == 0 else .171) + Z * .19], .012,
                 IRON_BLUE if i < 10 else BERRY, ENAMEL, 5)
        with at((0, -.028, .217), turn(roll=-.746)):
            tablet(ZERO, [(-.028, -.045), (0., .219), (.028, -.045), (0, -.081)], .023, BERRY, ENAMEL)
        drum((0., -.028, .231), .043, .032, IRON_BLUE, ENAMEL, .013, 12, FRONT)
        egg((0, .349, .04), .055, GOLD, BRASS, 10, 5)


def fireside():
    # Contained embers and little tips of flame behind the loaves.
    outline = arch(1.455, .968, 0.)[:, :2] - [0., 1.70]
    tablet((0., 1.70, -.833), outline, .096, EMBER, CRUMB, .061)
    random = np.random.default_rng(317)
    for i, x in enumerate(np.linspace(-1.344, 1.344, 13)):
        low = 1.167
        high = random.uniform(.81, 1.27) * (1. - .45 * abs(x / 1.36) ** 2)
        angle = random.uniform(-.30, .30)
        shape = curve([(-.133, -.27), (-.142, -.062), (-.069, .15), (-.082, .54),
                       (.006, .396), (.141, .052), (.175, -.22), (.019, -.375)], 3, True)
        with at((x, low + high * .481, -.601 + .096 * cos(i)), turn(roll=angle)):
            tablet(ZERO, shape * [1., high], .135, "ef3f12", ENAMEL, .17)
            tablet((.014, -.038, .072), shape * [.76, high * .74], .07, BUTTER, GLOW, .12)
    for i in range(31):
        heat = i % 3 != 0
        egg((random.uniform(-1.315, 1.315), 1.165, random.uniform(-.669, .215)), (.139, .088, .108),
            "f87918" if heat else EMBER, GLOW if heat else CRUMB, 7, 4, turn(roll=random.uniform(-.18, .24)))
    # Steel cradle, brought forward from the hot chamber.
    for x in np.linspace(-1.29, 1.29, 11):
        pipe([(x, 1.119, 1.055), (x, 1.177, .783), (x, 1.72, -.254)], .023, IRON_EDGE, BRASS, 6)
    for y, z in ((1.135, 1.015), (1.453, .245), (1.69, -.176)):
        pipe([(-1.376, y, z), (1.376, y, z)], .047, IRON_BLUE, ENAMEL)
    for s in (-1, 1):
        pipe([(s * 1.4, 1.10, -.34), (s * 1.4, 1.10, 1.0), (s * 1.4, 1.19, 1.12),
              (s * 1.4, 1.344, 1.13)], .051, GOLD, BRASS)
        egg((s * 1.40, 1.335, 1.124), .081, BURNISHED, BRASS, 10, 5)
    pipe([(-1.415, 1.298, 1.117), (1.415, 1.298, 1.117)], .031, GOLD, BRASS)
    for i, x in enumerate(np.linspace(-1.096, 1.096, 6)):
        length = 1.435 + .151 * cos(i * 2.13)
        baguette(np.array([x, 1.65 - .055 * x * x, .441]), length, .178 + .011 * sin(3.7 * i),
                 48 + i, turn(.068 * cos(i), -.932 + .064 * sin(i), .068 * x) @ turn(.21 * sin(4. * i)))


def plinth():
    for x in (-1.76, 1.76):
        for z in (-.82, .684):
            lathe((x, 0., z), [(0, 0), (.16, 0), (.19, .032), (.166, .081), (.114, .136),
                                (.18, .24), (.149, .301), (0., .301)], BURNISHED, BRASS, 16)
            drum((x, .152, z), .155, .049, GOLD, BRASS, .021, 14)
    box((0., .625, -.068), (4.196, .804, 1.93), IRON_BLUE, ENAMEL, .138, .102)
    box((0., .293, -.068), (4.306, .149, 2.061), BURNISHED, BRASS, .139, .054)
    box((0., .987, -.056), (4.372, .213, 2.08), IRON_EDGE, ENAMEL, .124, .062)
    box((0., 1.046, -.056), (4.418, .085, 2.118), GOLD, BRASS, .123, .04)
    for z in (-1.038, .916):
        with at((0., .642, z), turn(0 if z > 0 else pi)):
            panel(ZERO, (2.439, .468), .103, BURNISHED, BRASS, .078)
            trim(Z * .069, (2.366, .398), .071, .018, GOLD)
            for x in np.linspace(-.925, .925, 11):
                panel((x, 0., .083), (.079, .271), .034, NIGHT, ENAMEL, .039, 2)
                if z > 0:
                    panel((x, .011, .103), (.039, .201), .011, "d5310b", GLOW, .019, 2)
            for s in (-1, 1):
                for r, reach, tint, finish in ((.188, .027, BURNISHED, BRASS), (.162, .092, GOLD, BRASS),
                                                (.12, .119, NIGHT, ENAMEL)):
                    drum((s * 1.665, 0., reach), r, .082, tint, finish, .023, 16, FRONT)
                pipe([(s * 1.665, 0, .166), (s * 1.61, .069, .166)], .019, BERRY, ENAMEL, 6)
    for s in (-1, 1):
        with at((s * 2.087, .608, -.072), turn(s * pi / 2)):
            trim(Z * .021, (1.388, .401), .068, .021, COPPER)
            for x in (-.527, .527):
                pipe([(x, 0, .018), (x, -.046, .147)], .036, GOLD, BRASS)
            pipe([(-.565, -.046, .147), (.565, -.046, .147)], .048, COPPER, BRASS)
            panel((0., -.027, .131), (.665, .149), .076, IRON_EDGE, ENAMEL, .045, 2)


def oven():
    plinth()
    shell()
    gauge()
    fireside()


# The much softer shapes at the mixing bench.
ECRU = "efca8b"
OAT = "c89552"
FLOUR = "fff2ce"
SACK_BLUE = "356398"
SACK_RED = "bd422d"


def sack_badge(skin, heights, level, back, accent, scale=1.0):
    """Place the miller's crest on the actual wrinkles of the canvas."""
    def fit(xyz):
        x, y, z = xyz.T
        y += level
        radius = .528 if level > .47 else .441
        angle = np.arcsin(signed_pow(np.clip(x / radius, -.99, .99), 1. / .86)) + (pi if back else 0.)
        column = angle * skin.shape[1] / tau
        left = np.floor(column).astype(int)
        right = (left + 1) % skin.shape[1]
        u = (column - left)[:, None]
        row = np.searchsorted(heights, y).clip(1, len(heights) - 1)
        v = ((y - heights[row - 1]) / (heights[row] - heights[row - 1]))[:, None]
        low = skin[row - 1, left] * (1. - u) + skin[row - 1, right] * u
        high = skin[row, left] * (1. - u) + skin[row, right] * u
        return low * (1. - v) + high * v + plan(angle, z)

    with relief(fit), at(scale=scale):
        a = angles(28)
        outline = np.column_stack([.277 * np.sin(a), .303 * np.cos(a)])
        # Concentric rows follow creases right across the medallion.
        hoops = [(1., -.01), (1., .016), (.958, .027), (.803, .029),
                 (.62, .029), (.456, .029), (.28, .029), (.14, .029), (0., .029)]
        sheet([np.column_stack([outline * r, np.full(len(a), z)]) for r, z in hoops],
              accent, CLOTH, flip=True)
        pipe(np.column_stack([outline * .91, np.full(len(a), .032)]), .009, FLOUR, CLOTH, 5,
             loop=True, anchor=Z)
        wheat((0., -.217, .038), .433, paint=HONEY, finish=CREAM)
        for s in (-1., 1.):
            stalk = curve([(.014 * s, -.185, .036), (.147 * s, -.101, .036),
                           (.176 * s, .035, .036), (.123 * s, .15, .036)], 3)
            pipe(stalk, np.linspace(.009, .003, len(stalk)), BUTTER, CREAM, 5, anchor=Z)
            for x, y, a0 in ((.142, -.13, -.95), (.189, -.067, -.73), (.193, .025, -.35)):
                egg((x * s, y, .04), (.014, .039, .009), FLOUR, CREAM, 6, 3, turn(roll=a0 * s))


def flour_heap(edge, peak, seed):
    """Dust the ground or fit a heap exactly to a folded opening."""
    random = np.random.default_rng(seed)
    rings = []
    for r, y in ((1., 0.), (.965, .081), (.896, .17), (.68, .419),
                 (.49, .631), (.313, .831), (.12, .967), (0., 1.)):
        ring = peak + (edge - peak) * [r, 1. - y, r]
        ring[:, 1] += (peak[1] - edge[:, 1]) * y * r * random.uniform(-.168, .17, len(edge))
        rings.append(ring)
    shade = np.clip(.087 + .174 * noise(np.asarray(rings), 8., seed + 1), 0., .22)
    sheet(rings, mix(PEARL, "e1b971", shade), CRUMB)


def scoop():
    """A small gilt measuring cup half-buried in the flour."""
    with at((.041, .928, -.055), turn(-.794, .62, -.575)):
        lathe(ZERO, [(.0, -.146), (.096, -.136), (.138, -.093), (.153, .049),
                     (.143, .066), (.132, .043), (.112, -.059), (.0, -.088)],
              GOLD, BRASS, 20)
        hoop(Y * .056, .149, .011, HONEY, n=20, sides=5)
        egg((0., .021, 0.), (.137, .081, .137), FLOUR, CRUMB, 15, 6)
        with at((-.125, .027, 0.), turn(roll=1.207)):
            drum(Y * .083, .022, .179, GOLD, BRASS, .004, 10)
            lathe(ZERO, [(.024, .121), (.041, .134), (.034, .176),
                         (.043, .244), (.039, .298), (.0, .314)], SACK_RED, ENAMEL, 11)
            hoop(Y * .147, .041, .008, HONEY, n=12, sides=5)


def ribbon():
    """A double wrap, knot, loops and ribbon ends pinching the cloth."""
    with at((-.099, 1.083, -.048), turn(-.04, .036, -.052)):
        for y, r in ((-.026, .20), (.018, .195)):
            hoop(Y * y, (r, 1., r * .909), .032, SACK_BLUE, CLOTH, 24, 6)
        with at((0., -.012, .185)):
            for s in (-1., 1.):
                bow = curve([(.013 * s, -.005, .0), (.118 * s, .054, .018), (.176 * s, .026, .025),
                             (.168 * s, -.019, .041), (.049 * s, -.016, .064),
                             (.068 * s, -.096, .204), (.144 * s, -.215, .304)], 3)
                pipe(bow, np.linspace(.024, .044, len(bow)), SACK_BLUE, CLOTH, 7, narrow=.52, anchor=Z)
            egg((0., -.002, .036), (.063, .051, .044), SACK_BLUE, CLOTH, 9, 5)
            egg((0., -.002, .079), (.027, .026, .018), HONEY, BRASS, 8, 4)


def canvas(closed):
    """A stout sack either gathered tightly under the knot or rolled back at the rim."""
    if closed:
        accent = SACK_BLUE
        wall = [(.0, .0), (.427, .0), (.486, .029), (.517, .088), (.531, .113), (.536, .127),
                (.540, .174), (.54, .190), (.528, .254), (.557, .368), (.541, .497), (.549, .62),
                (.505, .736), (.494, .818), (.463, .87), (.393, .94), (.277, 1.012), (.194, 1.064),
                (.187, 1.107), (.212, 1.148), (.263, 1.189), (.30, 1.247), (.326, 1.307)]
        lip = [(.301, 1.312), (.269, 1.247), (.127, 1.169), (.085, 1.096), (.0, 1.091)]
    else:
        accent = SACK_RED
        wall = [(.0, .0), (.344, .0), (.411, .021), (.424, .055), (.459, .092), (.46, .109),
                (.457, .142), (.452, .156), (.456, .201), (.47, .304), (.444, .386),
                (.429, .494), (.403, .561), (.411, .641), (.437, .69), (.441, .765)]
        lip = [(.421, .808), (.388, .811), (.361, .781), (.374, .719), (.357, .632)]
    a = angles(56, .0)
    rings, paint = [], []
    for i, (r, height) in enumerate(wall + lip):
        top = smooth(.745, 1.35, height) if closed else 0.
        low = smooth(.0, .153, height)
        high = smooth(.41, .75, height) if not closed else top
        fold = .68 * np.sin(9 * a + height * 1.7) + .38 * np.cos(5 * a - .84 * height)
        crease = np.sin(4. * a + height * 6.13) + .59 * np.cos(8 * a - 6.141 * height)
        ease = .43 + .57 * smooth(.017, .085, abs(height - 1.085))
        drape = r * (1. + ease * ((.038 + top * .151) * fold + crease * .034))
        edge = (.037 * np.sin(4 * a) + .029 * np.cos(7 * a - .51)) * high
        y = height + edge + .011 * low * np.cos(4 * a + 1.4 * height)
        slide = -(.064 * height + .033 * top) if closed else .04 * height
        x = drape * signed_pow(np.sin(a), .86) + slide - .017 * np.sin(8 * height)
        z = .845 * drape * signed_pow(np.cos(a), .86) - .043 * height
        if r == 0:
            y = np.full_like(a, height)
        p = np.stack([x, y, z], -1)
        rings.append(p)
        shade = .35 - .42 * fold - .09 * crease - .16 * low + .29 * noise(p, 39., 64)
        base = ECRU if closed else "ffdda5"
        if i in (5, 6):
            paint.append(mix(accent, "522848", np.clip(.21 * shade, 0., .43)))
        else:
            paint.append(mix(base, OAT, np.clip(shade, .0, .84)))
    sheet(rings, paint, CLOTH)
    skin = np.array(rings[:len(wall)])
    heights = np.array([h for _, h in wall])
    for back in (False, True):
        sack_badge(skin, heights, .511 if closed else .395, back, accent, 1.0 if closed else .738)
    for i in (14, 42):
        seam = skin[2:-3, i]
        pipe(seam, .012, OAT, CLOTH, 6)
        for j in range(3, len(seam) - 1, 2):
            middle = seam[j] + X * (.009 if i == 12 else -.009)
            pipe([middle - Z * .028, middle + Z * .028 + Y * .016], .007, MILK, CLOTH, 5)
    if closed:
        ribbon()
        pipe(skin[-1], .012, FLOUR, CLOTH, 5, loop=True, anchor=Y)
    else:
        # The doubled canvas rolls down over the outside.
        hem = skin[-2] - Y * .022
        edge = unit(np.cross(np.roll(hem, -1, axis=0) - np.roll(hem, 1, axis=0), Y))
        pipe(hem, .046, "fadb9d", CLOTH, 8, loop=True, anchor=Y)
        pipe(hem + edge * .046, .01, SACK_RED, CLOTH, 5, loop=True, anchor=Y)
        flour_heap(rings[-2], (-.038, .991, .019), 27)
        scoop()


def rolling_pin(pos, rotation, size, accent):
    """A turned maple barrel with two individually lacquered handles."""
    first = len(model.v)
    with at(pos, rotation, size):
        a = angles(22)
        rings = []
        for y, r in ((-.48, .0), (-.48, .103), (-.468, .119), (-.443, .131),
                     (-.32, .133), (-.165, .133), (.0, .133), (.165, .133), (.32, .133),
                     (.443, .131), (.468, .119), (.48, .103), (.48, .0)):
            rings.append(plan(a, r, y))
        grain = .31 + .254 * np.sin(6 * a[None, :] + .42 * np.cos(5. * np.array(rings)[..., 1] + a))
        sheet(rings, mix("ffcd7d", "c36d31", grain), CREAM)
        for s in (-1., 1.):
            with at((.0, s * .455, .0), scale=(1., s, 1.)):
                lathe(ZERO, [(.061, .0), (.086, .031), (.08, .05), (.051, .075),
                             (.049, .113), (.066, .187), (.061, .249), (.048, .281), (.0, .30)],
                      accent, ENAMEL, 16)
                hoop(Y * .052, .074, .013, GOLD, n=14, sides=5)
                hoop(Y * .244, .058, .007, HONEY, n=14, sides=5)
                hoop(-Y * .049, .132, .006, "a45329", CREAM, 19, 5)
    # Rest the low end of the pin on the floor, even if it leans on the bag.
    lowest = min(v[:, 1].min() for v in model.v[first:])
    for p in model.v[first:]:
        p[:, 1] -= lowest


def flour():
    with at((-.492, 0., -.286), turn(-.155)):
        canvas(True)
    with at((.493, 0., -.186), turn(.164)):
        canvas(False)
    rolling_pin((-.374, .0, .548), turn(-.156) @ ACROSS, 1.17, SACK_RED)
    rolling_pin((1.043, .0, .016), turn(pitch=-.265, roll=.418), .896, SACK_BLUE)
    a = angles(30)
    border = 1. + .128 * (np.sin(6 * a) + .78 * np.cos(9 * a + .07))
    edge = plan(a, border) * [.374, 1., .292] + [.773, .0, .431]
    flour_heap(edge, (.707, .117, .457), 540)
    random = np.random.default_rng(301)
    for i in range(33):
        x = random.uniform(.162, 1.198)
        z = random.uniform(.269, .822)
        if np.hypot((x - .773) / .42, (z - .431) / .30) < .61:
            continue
        if i % 2 == 0:
            with at((x, .022, z), turn(random.uniform(.0, tau))):
                egg(ZERO, (.031, .022, .062), "edaf45", CRUMB, 8, 5)
                pipe([(.0, .015, -.041), (.0, .021, .0), (.0, .015, .043)],
                     [.002, .004, .002], CARAMEL, CRUMB, 4)
        else:
            r = random.uniform(.016, .062)
            egg((x, r * .29, z), (r, r * .29, r * .86), FLOUR, CRUMB, 7, 4)
