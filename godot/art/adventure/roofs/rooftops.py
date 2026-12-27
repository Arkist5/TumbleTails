"""Roof gardens, shop mascots and little moments above the square."""
from signs import *  # noqa: F403


def animal(pos, size, cat=False, coat=BONE, scarf=BERRY, yaw=0.):
    """A patissier in an apron or a cream-and-caramel cat leaning over a ledge."""
    with at(pos, turn(yaw), size):
        tuft((.0, .514, .0), (.409, .529, .317), coat, 10, 5)
        tuft((.0, .486, .161), (.362, .449, .215), MILK, 8, 4)
        for s in (-1., 1.):
            tuft((s * .267, .132, .132), (.19, .141, .219), coat, 7, 4)
            with at((s * .409, .748 + (.132 if s > 0. and not cat else -.133), .033),
                    turn(roll=.32 if s > 0. else -.43)):
                tuft(ZERO, (.152, .291, .152), coat, 8, 4)
        hoop(Y * .872, (.341, 1., .305), .088, scarf, STONE, 13, 5)
        with at((.0, 1.224, .036), turn(.066, -.127, .086)):
            tuft(ZERO, (.518, .418, .386), coat, 12, 7)
            for s in (-1., 1.):
                if cat:
                    with at((s * .311, .207, .01), turn(roll=-.24 * s)):
                        lathe(ZERO, [(.191, .0), (.151, .231), (.02, .477)], coat, FLOWER, 8)
                        face(Z * .134, [(-.106, .078), (.113, .078), (.0, .349)], SALMON, WARM)
                else:
                    tuft((.33 * s, .29, -.01), .169, coat, 8, 4)
                tuft((s * .194, .018, .354), (.049, .07, .039), NIGHT, 7, 4)
                tuft((s * .322, -.073, .279), (.069, .047, .046), BLUSH, 6, 3)
            tuft((0., -.091, .366), (.156, .124, .086), MILK, 9, 4)
            tuft((0., -.038, .458), (.06, .039, .038), MAHOGANY, 7, 4)
            if not cat:
                wheel(Y * .394, .273, .283, MILK, STONE, 9, I)
                for x in (-.193, .0, .193):
                    tuft((x, .561, .0), (.191, .194 if x else .244, .247), MILK, 8, 4)
        if cat:
            p = curve([(-.114, .212, -.123), (-.723, .154, -.131), (-.882, .641, -.073),
                       (-1.167, .816, .0), (-1.291, .571, .0)], 4)
            pipe(p, np.linspace(.121, .078, len(p)), coat, FLOWER, 7)
            tuft(p[-1], .108, MILK, 7, 4)


def flowers(pos, width, color):
    with at(pos):
        tile(Y * .188, (width, .377, .56), BRICK)
        tile(Y * .368, (width + .076, .083, .627), BISQUE)
        n = max(3, int(width / .465))
        for i, x in enumerate(np.linspace(-width * .415, width * .415, n)):
            tuft((x, .527, .0), (.413, .36 + .106 * sin(i * 1.52), .372), LEAF if i % 2 else CHART, 7, 4)
            tuft((x, .758 + .108 * sin(i * 1.52), .161), (.206, .196, .199), color if i % 3 else BLUSH, 6, 3)


def fence(width, z):
    for y in (.116, .739):
        tile((.0, y, z), (width, .088, .096), LAGOON, underside=True)
    for x in np.linspace(-width * .49, width * .49, int(width * 1.878)):
        tile((x, .478, z), (.079, .785, .081), LAGOON)


def herbarium(w, d):
    """A long, arched greenhouse with lozenges of warm and cool morning light."""
    x0, r = w * -.167, w * .24
    z = d * .337
    with at((x0, .112, -.074)):
        tile(Y * .66, (r * 2., 1.323, z * 2.), LAGOON)
        a = np.linspace(-pi * .5, pi * .5, 13)
        archway = np.column_stack([r * np.sin(a), 1.291 + 1.62 * np.cos(a), a * .0])
        for i in range(len(a) - 1):
            left, right = archway[i:i + 2]
            quad([left + Z * z, right + Z * z, right - Z * z, left - Z * z],
                 "6dc4c0" if i % 3 else "5b9fb5", GLASS)
        for zi in np.linspace(-z, z, 5):
            pipe(archway + Z * zi, .073, VIRIDIAN, STONE, 5)
            for s in (-1., 1.):
                with at((s * (r + .026), .658, zi), turn(pi * s * .5)):
                    panel(ZERO, .118, 1.327, HONEY)
        for s in (-1., 1.):
            with at((.0, .0, z * s), turn(pi if s < 0 else 0.)):
                face(Z * .038, arch(r * 2., 2.913, 1.622, 12), LAGOON)
                face((.0, .085, .064), arch(r * 1.873, 2.724, 1.491, 12), "61bcc1", GLASS)
                for xx in np.linspace(-.744 * r, .741 * r, 5):
                    h = 1.306 + 1.625 * math.sqrt(1. - (xx / r) ** 2)
                    panel((xx, h * .5, .103), .124, h, LAGOON)
                panel((.0, 1.277, .107), r * 2., .099, LAGOON)
                panel((.0, .95, .134), .703 * r, 1.93, BONE)
                panel((.0, .904, .161), .573 * r, 1.752, "ffb33f", WARM)
                panel((.0, .913, .196), .092, 1.832, LAGOON)
        tile(Y * 2.961, (.111, .153, z * 2.111), GOLD)
    for i, x in enumerate((.192, .327)):
        with at((x * w, .034, .047 + sin(4.21 * i) * 1.445)):
            tile(Y * .352, (1.111, .723, 1.149), TEAK)
            beam(Y * .576, Y * 1.83, .129, TEAK)
            tuft(Y * 1.915, (.827, .969, .766), LEAF if i else CHART, 9, 6)
            for a in angles(4, .369):
                tuft(radial(a) * .674 + Y * (1.98 + .281 * cos(a)), .173, GOLD if i else SALMON, 7, 4)
    flowers((.242 * w, .063, .321 * d), w * .331, ROUGE)


def apiary(w, d):
    """An oversized beehive and two hovering candy bees mark the honey shop."""
    with at((-.107 * w, .227, -.16)):
        wheel(Y * .099, 1.622, .343, TEAK, STONE, 16, I)
        for i, (y, r) in enumerate(((.52, 1.347), (.976, 1.447), (1.412, 1.334),
                                      (1.837, 1.09), (2.207, .821), (2.521, .451))):
            lathe(Y * y, [(.81 * r, -.261), (r, -.16), (1.048 * r, .03), (r, .127),
                         (.805 * r, .244), (.0, .24)], "ec8226" if i % 2 else GOLD, STONE, 16)
        face((.0, .243, 1.545), arch(.703, 1.112, .348), MAHOGANY)
        tuft(Y * 2.823, .18, HONEY, 8, 4)
        for i, s in enumerate((-1., 1.)):
            with at((s * (1.976 + i * .188), 2.385 - .428 * i, .878 + i * .044), turn(roll=s * .363)):
                tuft(ZERO, (.56, .354, .328), HONEY, 9, 5)
                for x in (-.166, .137):
                    tuft((x, .0, .0), (.101, .377, .34), MAHOGANY, 8, 5)
                for z in (-.147, .117):
                    tuft((s * .033, .394, z), (.174, .257, .123), MILK, 8, 4)
                tuft((-s * .363, .042, .24), .071, NIGHT)
    for sign_x in (-1., 1.):
        flowers((sign_x * w * .306, .024, d * .335), w * .276, GOLD)


def chocolatier(w, d):
    """The rooftop cup sign, with a curving stroke of steam above the cocoa."""
    with at((.027, .33, .0), scale=.891):
        wheel(Y * .017, 2.047, .223, BERRY, STONE, 23, I)
        hoop(Y * .143, 1.938, .077, GOLD, SHINE, 20, 6)
        lathe(ZERO, [(.718, .038), (.94, .251), (1.336, .593), (1.537, 1.014),
                     (1.613, 1.596), (1.627, 1.926), (1.487, 1.956), (1.464, 1.729)],
              [ROUGE, BERRY, ROUGE, BERRY, BERRY, MILK, BONE, BONE], STONE, 19)
        hoop(Y * 1.896, 1.572, .076, GOLD, SHINE, 23, 5)
        wheel(Y * 1.794, 1.489, .071, TEAK, STONE, 22, I)
        handle = np.linspace(-pi * .577, pi * .577, 11)
        p = np.column_stack([1.636 + .724 * np.cos(handle), 1.229 + .61 * np.sin(handle), handle * .0])
        pipe(p, .164, ROUGE, STONE, 7, anchor=Z)
        star((.0, 1.227, 1.654), .561, MILK, 5, WARM)
        for s in (-1., 1.):
            p = curve([(s * .277, 1.811, .0), (s * .481, 2.374, .0),
                       (s * .238, 2.851, .033), (s * .423, 3.463, -.046)], 4)
            pipe(p, np.linspace(.137, .051, len(p)), BONE, WARM, 7)
    flowers((-w * .313, .074, d * .244), 1.923, BERRY)
    flowers((w * .32, .074, d * .273), 2.176, BLUSH)


def terrace(w, d, motif):
    tile(Y * .128, (w + .257, .232, d + .23), "618394", STONE)
    fence(w - .179, .461 * d)
    if motif == "garden":
        herbarium(w, d)
    elif motif == "hive":
        apiary(w, d)
    elif motif == "tart":
        fruit_shop(w, d)
    else:
        chocolatier(w, d)


def corner_bay(x, z, h, radius, roof_color, detail):
    """Rounded stone bow, French windows and a conical cap."""
    with at((x, .0, z)):
        r = radius
        lathe(ZERO, [(r * .728, 2.749), (r, 3.147), (r, h + .5)], "ecbf8c", STONE, 12)
        high = h + .549
        count = 1 if detail else max(2, int(round((h - 2.241) / 2.651)))
        for y in np.linspace(3.056, high, count + 1):
            wheel(Y * y, r * 1.079, .179, BONE, STONE, 12, I)
        tall = (high - 3.056) / count
        for angle in np.linspace(-pi / 3., pi / 3., 5):
            with at(radial(angle) * (r + .015), turn(angle)):
                for floor in range(count):
                    origin = Y * (3.162 + floor * tall + .057)
                    face(origin, arch(r * .46, .854 * tall, .469), BONE)
                    face(origin + Z * .047, arch(r * .35, .789 * tall, .364),
                         "ffbd55" if floor == count - 1 else WINDOW, WARM if floor == count - 1 else GLASS)
                    panel(origin + [0., .445 * tall, .071], .082, .806 * tall, BONE)
        with at(Y * high):
            cap = 2.642 if detail else 4.22
            lathe(ZERO, [(r * 1.157, .0), (r, .25), (r * .794, cap * .334),
                         (r * .316, cap * .814), (.1, cap)], roof_color, STONE, 16)
            hoop(Y * .081, r * 1.107, .094, GOLD, SHINE, 18, 5)
            for angle in angles(8):
                p = radial(angle)
                pipe([p * r + Y * .25, p * r * .798 + Y * cap * .334,
                      p * r * .332 + Y * cap * .814, p * .096 + Y * cap], .043, BONE, STONE, 5)
            tuft(Y * cap, .221, GOLD)
            beam(Y * cap, Y * (cap + .383), .087, GOLD)


def garland(left, right, hue, drop=1.35):
    """A procession of triangular pennants and small enamel light shades."""
    p, q = np.asarray(left), np.asarray(right)
    width = np.linalg.norm(q - p)
    count = max(7, int(width / .839))
    u = np.linspace(.0, 1., count + 1)
    points = p + (q - p) * u[:, None] - Y * (4. * drop * u * (1. - u))[:, None]
    pipe(points, .032, MAHOGANY, STONE, 5)
    for i, (a, b) in enumerate(zip(points[:-1], points[1:])):
        mid = .5 * (a + b)
        if i % 3 == 2:
            beam(mid, mid - Y * .229, .043, TEAK)
            tuft(mid - Y * .32, (.166, .209, .166), HONEY, 7, 4)
        else:
            tint = [hue, BONE, GOLD, SALMON, CYAN][i % 5]
            l = a * .91 + b * .09
            r = b * .91 + a * .09
            peak = mid + [.073, -.582 - .133 * sin(i * 2.208), .182 * sin(i * .61)]
            quad([l, peak, r, mid + Z * .06], tint)
            quad(np.array([r, peak, l, mid + Z * .06]) - Z * .026, tint)


def fruit_shop(w, d):
    """A fluted strawberry tart with whipped cream and a trio of ripe berries."""
    with at((-.46, .221, .0), turn(-.15)):
        wheel(Y * .116, 2.258, .223, LAGOON, STONE, 24, I)
        hoop(Y * .231, 2.143, .068, HONEY, SHINE, 29, 5)
        a = angles(54)
        folds = .965 + .037 * np.cos(a * 18.)
        sheet([plan(a, r * folds, y) for r, y in ((1.568, .211), (1.716, .336), (1.939, .931),
                                                (1.928, 1.031), (1.711, 1.059))], GOLD, STONE)
        egg(Y * .964, (1.783, .401, 1.783), MILK, STONE, 19, 6)
        for a in angles(12, .132):
            tuft(radial(a) * 1.493 + Y * 1.208, (.371, .27, .369), BONE, 7, 4)
        for p, r, angle in [((.0, 2.39, -.54), .892, -.185), ((-.798, 1.924, .594), .67, .391),
                            ((.735, 1.949, .593), .746, -.47)]:
            with at(p, turn(.0, .089, angle), r):
                lathe(ZERO, [(.01, -1.183), (.46, -.935), (.817, -.423),
                      (.946, .139), (.858, .571), (.543, .814), (.0, .844)], BERRY, SHINE, 12)
                for a in angles(6):
                    egg(radial(a) * .38 + Y * .824, (.211, .089, .478), LEAF, FLOWER, 6, 3, turn(a, .223))
                for a in angles(6, .313):
                    tuft(radial(a) * .895 + Y * .287, (.056, .116, .067), HONEY, 5, 3)
                for a in angles(5):
                    tuft(radial(a) * .809 - Y * .397, (.062, .107, .062), HONEY, 5, 3)
    flowers((.315 * w, .233, d * .28), w * .257, BERRY)
    flowers((-.386 * w, .233, d * .201), 1.53, BLUSH)


def macaron():
    """Three macarons with cream seams, a cherry and its mint leaf."""
    wheel(Y * .115, 1.675, .202, BONE, STONE, 17, I)
    for i, paint in enumerate((MINT, GOLD, SALMON)):
        with at((.177 * sin(4.026 * i), .677 + .871 * i, .0),
                turn(roll=.151 * sin(4.026 * i)), (1. - .102 * i, 1., 1. - .102 * i)):
            wheel(ZERO, 1.193, .309, MILK, STONE, 17, I)
            for s in (-1., 1.):
                with at(scale=(1., s, 1.)):
                    lathe(ZERO, [(1.097, .127), (1.301, .143), (1.317, .241),
                                 (1.281, .307), (1.149, .449), (.873, .501), (.0, .518)],
                          [BRONZE, paint, paint, paint, paint, paint, paint], STONE, 17)
    tuft((.123, 3.11, .012), .421, BERRY, 11, 6)
    pipe([(.126, 3.486, .0), (.084, 3.763, .0), (.211, 3.867, .0)], .041, LEAF, STONE, 6)
    egg((-.234, 3.587, .0), (.439, .163, .203), LEAF, FLOWER, 8, 4, turn(roll=.293))


def crescent():
    """A gilded butter croissant, standing above the ovens."""
    tile(Y * .223, (4.387, .446, 1.247), LAGOON)
    tile(Y * .449, (4.443, .113, 1.344), GOLD, SHINE)
    for s in (-1., 1.):
        beam((s * .838, .462, .0), (s * 1.046, 1.663, .0), .171, BRONZE)
    def crook(t):
        return 2.147 * np.sin(1.322 * t), .571 + 1.661 * np.cos(1.411 * t)
    for i in range(-3, 4):
        u = np.linspace((i - .578) / 3.443, (i + .578) / 3.443, 9)
        x, y = crook(u)
        p = np.column_stack([x, y, u * .0])
        puff = np.array([.473, .83, .939, .987, 1., .976, .951, .833, .477])
        r = puff * (.798 - .602 * np.abs(u)**1.427)
        pipe(p, r, GOLD if i % 2 == 0 else "ef8526", SHINE, 11, anchor=Z)
    for s in (-1., 1.):
        x, y = crook(s * 1.018)
        tuft((x, y, .0), .164, HONEY, 7, 4)


def stargazer():
    """A little chef enjoying the view between pastry batches."""
    with at((.972, .0, .0), turn(-1.291), 1.233):
        animal(ZERO, 1., False, "bf6c39", CYAN)
        base = np.array([.178, 1.284, .398])
        aim = np.array([.0, .338, .937])
        joint = base + aim * .968
        for a in angles(3):
            foot = joint * [1., 0., 1.] + radial(a) * .552
            beam(foot, joint, .091, BRONZE)
        for r, start, end, color in ((.114, .0, .429, IRON), (.171, .406, .855, GOLD),
                                      (.251, .839, 1.575, LAGOON), (.316, 1.551, 1.759, GOLD),
                                      (.252, 1.729, 1.789, CYAN)):
            wheel(base + aim * .5 * (start + end), r, end - start, color, SHINE, 11,
                  turn(pitch=-.346) @ FRONT)


def weathercock():
    """A copper rooster weathervane above the grain merchants."""
    lathe(ZERO, [(.861, .0), (.524, .328), (.124, .632), (.094, 3.492)], BRONZE, SHINE, 9)
    tuft(Y * .692, .316, GOLD, 10, 6)
    beam((-1.493, 1.117, .0), (1.752, 1.117, .0), .156, GOLD)
    silhouette([(1.473, .734), (2.041, 1.117), (1.473, 1.489)], .0, .177, GOLD, SHINE)
    for x in (-1.759, -1.439):
        for s in (-1., 1.):
            beam((x, 1.117, .0), (x - .277, 1.117 + .348 * s, .0), .119, HONEY)
    for i in range(3):
        u = np.linspace(.0, pi * .738, 11)
        path = np.column_stack([-1.099 + .663 * np.cos(u), 2.484 - .193 * i + .952 * np.sin(u), u * .0])
        pipe(path, np.linspace(.224, .041, len(u)), [LAGOON, MINT, GOLD][i], SHINE, 7, anchor=Z)
    tuft(Y * 2.193, (.827, .739, .446), GOLD, 11, 6)
    tuft((.557, 2.69, .0), (.483, .736, .401), GOLD, 10, 6)
    for x in (.307, .549, .762):
        tuft((x, 3.404, .0), (.164, .229, .184), BERRY, 7, 4)
    silhouette([(1.011, 3.077), (1.397, 2.834), (.986, 2.781)], .0, .223, BRONZE, SHINE)
    for s in (-1., 1.):
        tuft((.735, 3.003, s * .306), .079, IRON, 7, 4)
        tuft((-.153, 2.235, s * .358), (.456, .344, .112), SALMON, 8, 4)
