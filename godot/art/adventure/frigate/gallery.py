"""The captain's wraparound gallery below the quarterdeck and its hand-lettered sign."""
from dock import *  # noqa: F403

LETTER = {
    "I": ("0040", "2026", "0646"),
    "S": ("40100102133344453606",),
    "L": ("000646",),
    "A": ("062046", "1333"),
    "N": ("06004640",),
    "D": ("06002041453606",),
    "E": ("40000646", "0323"),
    "R": ("06003041423303", "2346"),
}


def letters():
    """Raised brass lettering tucked into the transom's top rail."""
    for i, char in enumerate("ISLANDER"):
        for stroke in LETTER[char]:
            p = []
            for j in range(0, len(stroke), 2):
                x, y = (int(k) for k in stroke[j:j + 2])
                p.append([(i - 3.5) * .422 + .065 * (x - 2), .057 * (3 - y), .0])
            pipe(np.array(p), .028, LIGHT, GILT, 6, anchor=Z)


def nameboard():
    path = [(-2.379, .0), (-2.098, -.326), (-1.08, -.286), (.0, -.316),
            (1.08, -.286), (2.098, -.326), (2.379, .0),
            (2.098, .336), (1.743, .289), (.0, .362), (-1.743, .289), (-2.098, .336)]
    tablet(ZERO, path, .093, GOLD, GILT, .112)
    tablet(Z * .051, np.array(path) * [.962, .837], .067, MARINE, OAK, .064)
    with at(Z * .102):
        letters()
    for s in (-1., 1.):
        tablet((2.046 * s, .0, .083), points(4, .124), .037, LIGHT, GILT)


def pane(w, h, fan):
    # A carved arch with a warm glow, two lights and a fan above the upper sash.
    cap_height = h * .274
    tablet(Z * .023, arch(w, h, cap_height), .139, GOLD, GILT)
    tablet((.0, .049, .101), arch(w * .91, h - .115, cap_height - .016), .053, MARINE, OAK)
    path = arch(w * .803, h - .199, cap_height - .071)
    face((.0, .11, .134), path, "ffd569", LAMP)
    # The thin glazing bars are cast metal. A wider mullion separates the bays.
    for y in (.333 * h, .691 * h):
        rod((-.427 * w, y, .149), (.427 * w, y, .149), .034, "95501c", GILT, 6)
    rod((.0, .077, .148), (.0, .815 * h, .148), .038, BRASS, GILT, 6)
    count = 4 if fan else 3
    for a in np.linspace(.0, pi, count + 1)[1:-1]:
        p = (.417 * w * cos(a), h - cap_height + .022 + (cap_height - .085) * sin(a), .151)
        rod((.0, .69 * h, .152), p, .027, BRASS, GILT, 6)
    cap((.0, h * .69, .173), .075, .052, LIGHT, GILT, 8)
    cap((.0, h, .103), .093, .053, GOLD, GILT, 8)
    cap((.0, h, .139), .051, .046, JADE, GLASS, 7)


def lintel(span, count, h, depth):
    """A gallery bay in its own vertical plane. Positive Z points out to sea."""
    box((.0, .833, -.5 * depth), (span + .021, 2.317, depth), MARINE, OAK, .061, n=2)
    for y, protrude, width, tall, ink, finish in (
            (-.164, .068, .219, .143, TEAK, OAK), (-.059, .099, .242, .072, LIGHT, GILT),
            (h + .113, .044, .218, .053, GOLD, GILT), (h + .216, .031, .137, .172, TURQUOISE, OAK),
            (h + .343, .091, .257, .106, GOLD, GILT)):
        box((.0, y, protrude), (span + .147, tall, width), ink, finish, .023, n=1)
    spacing = (span - .119) / count
    for i in range(count):
        x = (i - (count - 1) * .5) * spacing
        with at((x, .0, .0)):
            pane(spacing * .852, h, count > 1)
    for x in np.linspace(-spacing * .5 * count, spacing * .5 * count, count + 1):
        # A turned stanchion below the cornice, with a gilded foot and capital.
        lathe((x, .0, .062), [(.127, .0), (.118, .18), (.085, .246), (.06, .292),
              (.077, h - .088), (.111, h), (.136, h + .11)],
              [BRASS, GOLD, GOLD, BRASS, BRASS, GOLD, GOLD], GILT, 8)


def corbel(x, scale=1.):
    with at((x, -.171, .04), scale=scale):
        path = [(-.113, -.054), (-.112, -.26), (-.024, -.626), (.106, -.944),
                (.175, -1.109), (.482, -1.191), (.77, -.634), (.814, -.023)]
        tablet(ZERO, path, .296, WALNUT, OAK, .089, turn(.5 * pi))
        roll = soften([(.011, .0, .109), (.104, -.292, .134), (.071, -.55, .053),
                       (-.037, -.883, -.094), (-.219, -1.121, -.184)])
        pipe(roll, np.linspace(.117, .061, len(roll)), GOLD, GILT, 8, anchor=X)
        cap((.0, -.213, .171), .112, .089, GOLD, GILT, 10)
        cap((.0, -.213, .226), .067, .041, OCEAN, GLASS, 9)


def apron():
    """A continuous return from the windows to the curved shell, behind the brackets."""
    ledge = np.array([[-15.495, -1.564, .0], [-15.495, -1.564, 3.486], [-13.976, -1.523, 4.936],
                     [-10.875, -1.399, 5.544], [-10.256, -1.404, 5.196]])
    inner = np.array([[-13.88, -3.189, .0], [-13.87, -3.195, 2.37], [-12.66, -3.063, 3.447],
                      [-10.34, -2.885, 4.216], [-9.704, -2.751, 4.177]])
    def inset(u):
        return ledge + (inner - ledge) * [u**2.691, u, u**2.663]
    levels = [.0, .128, .357, .49, .586, .666, .743, .817, .903, 1.]
    for i, (a, b) in enumerate(zip(levels, levels[1:])):
        sheet([inset(a), inset(b)], "283753" if i < 6 else EBONY, OAK, close=False, flip=True)
    for t, r, ink in ((.616, .065, GOLD), (.717, .084, BRASS)):
        pipe(inset(t), r, ink, GILT, 8, anchor=Y, end=False)
    # Narrow knuckle to seal the end of the apron against the side planking.
    contour = np.array([inset(t)[-1] for t in levels])
    sheet([contour, contour - Z * .561], WALNUT, OAK, close=False)


def stern():
    with at((-15.553, -1.412, .0), turn(-.5 * pi)):
        lintel(6.883, 5, 1.636, 1.869)
        for x in (-3.219, -2.021, -.683, .683, 2.021, 3.219):
            corbel(x)
        with at((.0, 1.992, .227)):
            nameboard()
        for s in (-1., 1.):
            with at((s * 2.883, 1.921, .249), scale=(s, 1., 1.)):
                path = soften([(-.627, .143, .0), (-.316, -.029, .0), (.043, -.131, .0),
                               (.271, -.014, .0), (.159, .097, .0), (.053, .044, .0)])
                pipe(path, .046, LIGHT, GILT, 6, anchor=Z)
    for s in (-1., 1.):
        with at(scale=(1., 1., s)):
            apron()
            with at((-14.721, -1.357, 4.282), turn(-.764)):
                lintel(2.282, 1, 1.602, 2.195)
                corbel(.0, .924)
            with at((-12.505, -1.267, 5.263), turn(-.203)):
                lintel(3.461, 3, 1.558, 1.054)
                for x in (-1.571, -.509, .509, 1.571):
                    corbel(x, .891)
