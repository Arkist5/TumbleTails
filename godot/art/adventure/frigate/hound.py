"""The Sea Hound. A carved and painted captain embracing the ship's compass.
The bust looks towards local +Z until mounted over the stem (+X in the ship).
"""
from dock import *  # noqa: F403
from crest import paw

COAT = "e0913b"
FUR = "f9b759"
RUSSET = "a65225"
NOSE = "261c2d"
MUZZLE = "ffdf9d"
# y, half-width, half-depth, forward shift
FACE = np.array([[-.667, .0, .0, .014], [-.624, .257, .171, .013], [-.542, .471, .347, .017],
                 [-.393, .682, .475, .023], [-.217, .792, .539, .034], [-.068, .823, .571, .026],
                 [.102, .801, .564, .014], [.267, .749, .517, .006], [.419, .638, .438, .0],
                 [.537, .493, .338, .0], [.614, .317, .213, .0], [.667, .0, .0, .0]])


def cheek(p):
    x, y, z = p.T
    rx, rz, forward = (np.interp(y, FACE[:, 0], values) for values in FACE.T[1:])
    return np.stack([x, y, z + forward + rz * np.sqrt(np.maximum(.0, 1. - (x / rx)**2))], -1)


def face_cast():
    a = angles(32)
    rings = np.array([plan(a, 1., y) * [rx, 1., rz] + Z * f for y, rx, rz, f in FACE])
    x, y, z = rings.transpose(2, 0, 1)
    warm = colour(FUR) * (.819 + .179 * smooth(-.587, .18, y))[..., None]
    c = mix(warm, COAT, .421 * smooth(.419, -.42, z))
    blush = np.exp(-((abs(x) - .564) / .158)**2 - ((y + .155) / .127)**2)
    c = mix(c, "ff7441", .858 * blush * (z > .1))
    blaze = smooth(.308, .17, abs(x) + y * .488) * smooth(.59, .176, y) * smooth(.049, .237, z)
    sheet(rings, mix(c, MUZZLE, blaze), OAK)
    for s in (-1., 1.):
        with at(scale=(s, 1., 1.)):
            ear()
            with relief(cheek):
                for u, v, r in ((.532, -.192, .026), (.612, -.159, .017), (.563, -.127, .019)):
                    rim((u, v, .019), r, RUSSET, OAK, 8)


def ear():
    # The carved ears hang down either side. Their ends curl out in the wind.
    path = np.array([[-.529, .954, .027, .0, .0], [-.489, .913, .022, .109, .099],
                     [-.407, .866, .019, .17, .163], [-.236, .842, .013, .217, .222],
                     [-.047, .813, -.019, .201, .251], [.147, .743, -.013, .202, .276],
                     [.344, .629, .001, .201, .274], [.513, .589, .0, .182, .196],
                     [.581, .54, .0, .0, .0]])
    a = angles(18)
    rings = [plan(a, 1., y) * [w, 1., d] + [x, .0, z] for y, x, z, w, d in path]
    c = mix("874028", "db762c", .55 + .365 * np.sin(a + 1.026))
    sheet(rings, c, OAK)
    # An inner ridge follows the carved grain.
    p = soften([(.701, .345, .22), (.846, .146, .233), (.928, -.065, .185),
                (.967, -.279, .167), (.963, -.421, .118)])
    pipe(p, np.linspace(.024, .013, len(p)), "db802f", OAK, 6, anchor=Z)


def patch():
    with relief(cheek):
        a = soften([(-.336, .406, .029), (.0, .241, .032), (.322, .119, .037),
                    (.533, .051, .038), (.685, .002, .039), (.779, -.021, .033)])
        pipe(a, .046, "532a2a", OAK, 8, anchor=Z)
        with at((.346, .083, .061), turn(roll=-.137)):
            cover = curve([(-.207, .135), (-.096, .177), (.117, .183), (.226, .117),
                           (.214, -.051), (.14, -.163), (.0, -.211), (-.139, -.172),
                           (-.213, -.056)], 3, loop=True)
            tablet(ZERO, cover, .091, "1f2442", OAK, .144)
            pipe(np.column_stack([cover * .903, np.full(len(cover), .043)]),
                 .013, BRASS, GILT, 6, loop=True, anchor=Z)
            tablet(Z * .061, points(4, .127, .391, .048) * [.813, 1.], .03, LIGHT, GILT)
            rim(Z * .081, .029, OCEAN, GLASS, 8)
    # The player mostly sees the back of the carving. Continue the leather strap
    # behind the ears and close it with a tiny brass buckle below the tricorn.
    t = np.linspace(.0, 1., 26)
    a = 1.269 + 3.597 * t
    rows = []
    for band in (-.043, -.029, .032, .043):
        y = -.026 + .194 * t**1.64 + band
        rx, rz, forward = (np.interp(y, FACE[:, 0], c) for c in FACE.T[1:])
        rows.append(plan(a, 1., y) * np.stack([rx + .011, np.ones_like(t), rz + .014], -1)
                    + np.outer(forward, Z))
    sheet(rows, np.array([rgb(c) for c in ("52242a", "73332b", "74352a", "54242a")])[:, None],
          OAK, close=False)
    with at((-.119, .06, -.562), turn(pi + .13, -.104, .068)):
        path = np.column_stack([rounded(.157, .113, .031, 2), np.zeros(12)])
        pipe(path, .014, GOLD, GILT, 6, anchor=Z, loop=True)
        rod((-.087, .0, .01), (.027, .0, .01), .011, LIGHT, GILT, 6)


def eye():
    center = cheek(np.array([[-.334, .076, .0]]))[0]
    with at(center, turn(-.316, -.092, -.086)):
        egg(ZERO, (.101, .139, .069), NOSE, GLASS, 17, 9)
        egg((-.021, .049, .061), (.034, .034, .014), MILK, GLASS, 9, 4)
        egg((.046, -.022, .059), .013, PEARL, GLASS, 7, 4)
    with relief(cheek):
        p = soften([(-.501, .239, .027), (-.432, .286, .03), (-.353, .307, .027), (-.282, .291, .022)])
        pipe(p, .016 + .016 * np.sin(np.linspace(.0, pi, len(p))), "8e4424", OAK, 7, anchor=Z)


def snout():
    # The smile follows the muzzle rather than lying on a flat plane in front.
    egg((.0, -.189, .516), (.413, .259, .237), MUZZLE, OAK, 24, 14)
    def muzzle(p):
        x, y, z = p.T
        front = .516 + .237 * np.sqrt(np.maximum(.0, 1. - (x / .413)**2 - ((y + .189) / .259)**2))
        return np.stack([x, y, z + front], -1)
    with relief(muzzle):
        p = soften([(-.244, -.209, .007), (-.164, -.284, .008), (-.071, -.292, .009),
                    (.0, -.235, .012), (.092, -.286, .008), (.178, -.266, .009),
                    (.266, -.165, .016)])
        pipe(p, .013 + .009 * np.sin(np.linspace(.0, pi, len(p))), SEPIA, OAK, 7, anchor=Z)
        pipe([(.0, -.238, .016), (.0, -.14, .014)], .016, SEPIA, OAK, 7)
    with at((.0, -.091, .74), scale=(1., 1., .721)):
        lathe(ZERO, [(.0, -.121), (.067, -.099), (.131, -.032), (.153, .026),
                      (.137, .075), (.086, .093), (.0, .094)], NOSE, GLASS, 19)
        egg((-.062, .052, .123), (.039, .016, .013), "806568", GLASS, 9, 4)


def feather():
    stem = soften([(-.629, .546, .194), (-.799, .914, .168), (-1.022, 1.156, .099),
                   (-1.298, 1.224, -.027), (-1.459, 1.133, -.139)], 7)
    tangent = unit(np.gradient(stem, axis=0))
    cross = unit(np.cross(tangent, Z))
    u = np.linspace(.0, 1., len(stem))
    bulge = (.013 + .146 * np.sin(pi * u)**.683) * (.829 + .267 * u)
    split = bulge.copy()
    split[[7, 16, 21]] *= .379
    shape = [stem - bulge[:, None] * cross - .047 * Z, stem,
             stem + split[:, None] * cross - .067 * Z]
    shade = mix(RED, PETAL, smooth(.29, .928, u))
    for s in (-1., 1.):
        sheet(np.array(shape) + .008 * s * Z, [shade, mix(shade, GOLD, .176), shade],
              OAK, flip=s < 0, close=False)
    pipe(stem, np.linspace(.029, .006, len(u)), GOLD, GILT, 6, anchor=Z)
    for i in (4, 10, 16, 21):
        for s in (-1., 1.):
            p = stem[i] + .016 * Z
            q = stem[i + 3] + s * cross[i + 3] * bulge[i + 3] * .723
            pipe([p, q - .021 * Z], [.012, .004], PETAL, OAK, 5)


def tricorn():
    with at((.0, .0, .043), turn(.0, .0, -.102)):
        with at(scale=(1., 1., .716)):
            lathe(ZERO, [(.471, .237), (.796, .339), (.741, .574), (.705, .753),
                          (.572, .897), (.334, .986), (.0, 1.031)], MARINE, OAK, 24)
            lathe(ZERO, [(.787, .311), (.791, .386), (.755, .481)], RED, OAK, 24)
        # The wide brim is pinned on both sides. Front and back curl up like two waves.
        for front in (True, False):
            with at(rotation=turn(.0 if front else pi), scale=(1., 1., 1. if front else .843)):
                u = np.linspace(-1., 1., 39)
                hem = .329 + .103 * u**2 + .193 * u**4
                crest = .743 + .423 * np.exp(-5.731 * u**2) - .049 * np.sin(pi * u)**2
                if not front:
                    crest -= .087 * (1. - u**2)
                p = []
                for t in (.0, .161, .446, .738, 1.):
                    z = .604 + .069 * np.sin(pi * t) - .446 * u**2
                    x = (1.059 + .043 * t) * u
                    p.append(np.column_stack([x, hem * (1. - t) + crest * t, z]))
                sheet(p, INK, OAK, close=False)
                sheet(np.array(p) - .075 * Z, NAVAL, OAK, close=False, flip=True)
                pipe(p[-1] - .025 * Z, .057, GOLD, GILT, 8, anchor=Z)
                pipe(p[0] - .014 * Z, .046, BRASS, GILT, 7, anchor=Z)
                pipe(p[1] + .012 * Z, .015, PETAL if front else GOLD, GILT, 6, anchor=Z)
                with at((.0, .785 if front else .752, .657)):
                    cap(ZERO, .241, .062, GOLD, GILT, 20)
                    cap(.031 * Z, .212, .038, RED, OAK, 21)
                    paw(Z * .051, .163)
        for s in (-1., 1.):
            with at((1.052 * s, .687, .0)):
                egg(ZERO, (.114, .109, .221), "173558", OAK, 11, 5)
                cap(X * .078 * s, .098, .114, GOLD, GILT, 11, ACROSS)
                cap(X * .134 * s, .065, .033, JADE, GLASS, 9, ACROSS)
        feather()


def uniform():
    egg(Y * 1.063, (.647, .648, .474), NAVAL, OAK, 21, 12)
    hoop(Y * 1.371, (.592, 1., .46), .122, RED, OAK, 24, 8)
    hoop(Y * 1.317, (.59, 1., .456), .047, SCARLET, OAK, 22, 6)
    for s in (-1., 1.):
        with at(scale=(s, 1., 1.)):
            with at((.592, 1.104, .146), turn(.0, -.469, -.204)):
                egg(ZERO, (.263, .379, .23), OCEAN, OAK, 14, 7)
            with at((.572, 1.008, .381), turn(.102, -.217)):
                cap((.0, .0, -.05), .239, .132, RED, OAK, 13)
                cap(ZERO, .249, .057, GOLD, GILT, 13)
                egg(Z * .111, (.218, .205, .2), FUR, OAK, 14, 7)
                for n in (-1, 0, 1):
                    egg((n * .117, -.046, .243), (.079, .114, .066), FUR, OAK, 9, 5)
        # The gold epaulettes are visible looking forward from the quarterdeck.
        with at((s * .549, 1.256, .0), turn(roll=-.283 * s)):
            egg(ZERO, (.31, .092, .356), GOLD, GILT, 14, 6)
            for a in angles(9, .263):
                p = radial(a) * [.261, 1., .331]
                rod(p, p - Y * .163, .026, LIGHT, GILT, 6)
    with at((.0, 1.241, -.434), turn(pi)):
        egg(ZERO, (.176, .106, .088), SCARLET, OAK, 11, 6)
        for s in (-1., 1.):
            p = soften([(s * .037, -.055, .0), (s * .132, -.181, .036),
                        (s * .105, -.337, .015), (s * .283, -.476, -.103)])
            sweep(p, .154, .043, RED, OAK, .017, Z)


def compass():
    with at((.0, .769, .587)):
        cap(ZERO, .423, .221, BRASS, GILT, 22)
        cap(.109 * Z, .383, .061, LIGHT, GILT, 24)
        cap(.147 * Z, .343, .05, MARINE, OAK, 24)
        tablet(Z * .191, points(8, .323, .477, .1), .047, GOLD, GILT)
        egg(Z * .214, (.134, .134, .081), JADE, GLASS, 15, 8)
    for s in (-1., 1.):
        with at(scale=(s, 1., 1.)):
            spiral = soften([(.027, -.469, .14), (.128, -.079, .281), (.31, .394, .374),
                             (.567, .641, .424), (.872, .614, .277), (.934, .43, .117),
                             (.824, .311, .079), (.708, .429, .18)], 5)
            r = np.linspace(.158, .089, len(spiral))
            pipe(spiral, r, BRASS, GILT, 10, anchor=Z)
            pipe(spiral + r[:, None] * Z, r * .437, LIGHT, GILT, 7, anchor=Z)


def figurehead():
    with at((15.143, .0, .0), turn(.5 * pi), (1., 1., .938)):
        uniform()
        compass()
        with at((.0, 1.942, .025), turn(-.061, -.066, .042)):
            face_cast()
            snout()
            eye()
            patch()
            tricorn()
