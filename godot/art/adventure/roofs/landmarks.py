"""The clock arcade, sugar spire, festival wheel and flour mill."""
from brick import *  # noqa: F403


SITES = [
    (-13.718, -2.846, -59.91, 27.65, BONE),
    (62.47, -2.058, 12.711, 31.226, "ffd597"),
    (12.423, -4.524, 58.126, 28.941, "ffd2bc"),
    (-62.173, -2.349, 15.13, 25.46, "ffe39c"),
]
HUB_HEIGHT = 11.184
RIDE_RADIUS = 9.114
GONDOLAS = 14


def terrace(width, color, h):
    depth = 11.94
    tile((.0, -.5 * h, .0), (width - .45, h, depth), mix(color, SHADOW, .58), top=color)
    for y, extent, ink in ((-.268, .214, BUFF), (-.702, -.154, BONE), (.0, .451, BONE)):
        tile((.0, y, .0), (width + extent, .333, depth + extent + .39), ink)
    # Deep shop galleries beneath the terraces.
    with at((0., -7.72, depth * .502)):
        for x in np.linspace(-width * .418, width * .418, 7):
            span = width * .126
            face(X * x, arch(span, 6.64, 1.421), BUFF)
            face(X * x + Z * .071, arch(span - .301, 6.467, 1.392), WINDOW)
            face(X * x + Z * .153, arch(span - .707, 6.151, 1.184), "fdae43", WARM)
            panel((x, 3.124, .189), .207, 6.242, LAGOON)
            panel((x, 4.874, .207), span - .468, .212, LAGOON)
            tile((x + .545 * span, 3.398, .219), (.413, 6.843, .49), BONE)
    for x in np.linspace(-width * .481, width * .481, 14):
        tile((x, .51, .458 * depth), (.252, .812, .271), BUFF)
    tile((0., .96, .458 * depth), (width - .588, .186, .442), BONE)


def feature(side):
    x, y, z, width, color = SITES[side]
    with at((x, y, z), toward(x, z)):
        terrace(width, color, y - BASE + .588)
        with at(scale=(1., .812 if side == 0 else 1., 1.)):
            (lattice, palace, fair, windmill)[side]()


def gallery(y, w, d):
    """An observation deck with a luminous band under the handrail."""
    with at(Y * y):
        for level, lip, h, color in ((-.388, -.526, .34, BRONZE), (-.135, -.214, .367, RUSSET),
                                      (.0, .113, .134, HONEY), (.419, -.204, .719, LAGOON),
                                      (.798, .095, .17, GOLD)):
            tile(Y * level, (w + lip, h, d + lip), color, STONE, underside=True)
        for s in (-1., 1.):
            with at((0., .364, s * .501 * d), turn(0. if s > 0 else pi)):
                for x in np.linspace(-.448 * w, .448 * w, max(6, int(w * 1.031))):
                    panel(X * x, .683, .458, BONE, WARM)
                panel((0., 1.057, 0.), w * .952, .113, GOLD, SHINE)
                for x in np.linspace(-.461 * w, .461 * w, max(6, int(w * 1.29))):
                    panel((x, .834, .0), .077, .488, BRONZE)


def lattice():
    """Four ranks of interwoven chocolate ironwork, under a brass sugar star."""
    copper, dark = "bf6540", "73303b"
    # Radius, depth, width of an individual lattice foot at each height.
    legs = [(0., 9.92, 4.473, 2.453), (3.66, 8.001, 4.0, 2.131),
            (8.99, 6.173, 3.272, 1.792), (12.626, 4.397, 2.893, 1.372),
            (16.877, 3.111, 2.19, 1.203), (20.531, 2.206, 1.396, .919),
            (24.949, 1.341, .974, .703), (27.29, .731, .731, .491)]
    for s in (-1., 1.):
        for z in (-1., 1.):
            with at(scale=(s, 1., z)):
                for j in range(len(legs) - 1):
                    low, high = legs[j], legs[j + 1]
                    bottom = np.array([low[1], low[0], low[2]])
                    top = np.array([high[1], high[0], high[2]])
                    w0, w1 = low[3] * .5, high[3] * .5
                    for x in (-1., 1.):
                        beam(bottom + X * x * w0, top + X * x * w1, .301 if j < 4 else .194,
                             copper if x > 0 else dark, .43)
                    for k in range(2):
                        u = np.array([k, k + 1]) * .5
                        a, b = bottom + (top - bottom) * u[:, None]
                        wa, wb = w0 + (w1 - w0) * u
                        beam(a - X * wa, b + X * wb, .156, dark)
                        beam(a + X * wa, b - X * wb, .151, copper)
                        beam(b - X * wb, b + X * wb, .127, GOLD)
                    if z > 0:
                        beam(top, top * [1., 1., -1.], .219, dark)
                tile((9.898, .599, 4.397), (3.474, 1.409, 2.451), BONE)
                tile((9.898, 1.244, 4.397), (3.648, .266, 2.615), BRONZE)
        # Enclosing arch under the first etage.
        with at((0., .0, 3.713 * s), turn(0. if s > 0 else pi)):
            a = np.linspace(.057, pi - .057, 22)
            for rx, ry, r, paint in ((8.917, 7.154, .283, dark), (8.99, 7.837, .208, copper),
                                     (8.89, 6.857, .083, HONEY)):
                p = np.column_stack([rx * np.cos(a), 1.241 + ry * np.sin(a), .546 * np.cos(a) ** 2])
                pipe(p, r, paint, STONE, 6, anchor=Z)
            for x in np.linspace(-7.149, 7.149, 21):
                y = 1.143 + 7.154 * math.sqrt(1. - (x / 8.92) ** 2)
                beam((x, y, .482 * (x / 8.917) ** 2), (x, 8.894, -.16), .116, BRONZE)
    for h, w, d in ((9.046, 15.112, 8.335), (17.096, 8.986, 6.144), (27.104, 4.407, 3.267)):
        gallery(h, w, d)
    for s in (-1., 1.):
        for y, w, d in ((10.411, 5.488, 3.149), (17.427, 2.952, 2.287),
                        (20.365, 2.198, 1.456), (22.627, 1.798, 1.244), (24.63, 1.369, .959)):
            beam((-w, y, d * s), (w, y, d * s), .172, dark)
            for side in (-1., 1.):
                beam((side * w, y, d * s), (-side * w * .756, y + 2.397, (d - .447) * s),
                     .153, copper)
    # The gilded medallion and bright jam centre stand out through the open truss.
    with at((0., 13.559, 3.381)):
        hoop(ZERO, 2.239, .156, GOLD, SHINE, 30, 6, FRONT)
        hoop(ZERO, 2.025, .052, HONEY, WARM, 30, 5, FRONT)
        heart = curve([(0., .75), (-.64, 1.289), (-1.453, 1.061), (-1.571, .316),
                       (-.968, -.539), (.0, -1.501), (1.042, -.537), (1.556, .303),
                       (1.404, 1.112), (.673, 1.295)], 3, True)
        silhouette(heart, .0, .37, ROUGE)
        face(Z * .21, heart * .87, BERRY, WARM)
        star((-.918, .55, .238), .324, BONE, 4, WARM)
    tile((0., 28.627, .0), (1.566, 2.44, 1.541), BRONZE)
    lathe(Y * 29.45, [(1.719, .0), (1.241, .364), (.446, 1.253), (.176, 2.067), (.08, 3.197)],
          GOLD, SHINE, 12)
    with at((.0, 32.627, .0)):
        a = angles(10)
        shape = np.column_stack([np.sin(a), np.cos(a)]) * np.where(np.arange(10) % 2, .654, 1.414)[:, None]
        silhouette(shape, .0, .248, GOLD, SHINE)
        face(Z * .136, shape * .761, HONEY, WARM)


def gondola(index):
    """Cup-shaped gondolas with handles and gilded rims."""
    tint = ACCENT[(index % 4) * 2]
    lathe(ZERO, [(.0, -.642), (.447, -.581), (.684, -.465), (.853, -.147), (.926, .313),
                 (.93, .411), (.814, .419), (.811, -.017), (.0, -.186)],
          [LAGOON, tint, tint, tint, tint, BONE, MILK, BONE, TEAK], STONE, 13)
    hoop(Y * .367, .91, .076, GOLD, SHINE, 15, 5)
    p = np.linspace(pi * -.59, pi * .589, 10)
    handle = np.column_stack([.921 + .425 * np.cos(p), .004 + .312 * np.sin(p), p * .0])
    pipe(handle, .087, tint, STONE, 5, anchor=Z)
    for s in (-1., 1.):
        beam((s * .81, .259, -.074), (s * .121, 1.093, -.074), .087, BRONZE)
    star((0., .004, .891), .309, MILK, 5, WARM)
    if index % 3 == 1:
        tuft((0., .488, .286), (.342, .357, .321), BUFF, 8, 4)
        for s in (-1., 1.):
            tuft((s * .223, .757, .278), .112, BUFF, 6, 3)
            tuft((s * .14, .547, .563), .057, NIGHT, 5, 3)


def fair():
    """A hero silhouette with a rose-window structure and a ring of tiny cups."""
    for sign in (-1., 1.):
        with at((.0, .0, sign * 1.819)):
            for s in (-1., 1.):
                beam((s * 5.79, .0, .0), (.0, 10.884, .0), .583, ROUGE)
                beam((s * 5.12, .0, sign * .42), (.0, 10.671, .0), .143, GOLD)
            beam((-4.256, 3.512, .0), (4.256, 3.512, .0), .362, ROUGE)
    for x in (-7.85, 7.85):
        with at((x, .0, 4.167)):
            wheel(Y * 1.492, 2.053, 2.932, BERRY, STONE, 12, I)
            for j, a in enumerate(angles(12)):
                quad([radial(a) * 2.616 + Y * 2.949, radial(a + pi / 6) * 2.616 + Y * 2.949,
                      radial(a + pi / 6) * .736 + Y * 4.218, radial(a) * .736 + Y * 4.218],
                     BONE if j % 2 else ROUGE)
            tuft(Y * 4.18, .641, GOLD)


def ride(name):
    """Two draws. The ring rotates around the hub, the cups only translate.
    Each cup has a constant exported UV, its mount direction in the plane of the wheel
    mapped from [-1, 1] to [0, 1]. All vertices are stored in world space.
    """
    x, y, z, _, _ = SITES[2]
    with at((x, y + HUB_HEIGHT, z), toward(x, z)):
        if name == "carriages":
            mounts = []
            for i, a in enumerate(angles(GONDOLAS)):
                start = model.count
                direction = np.array([sin(a), cos(a), .0])
                with at(direction * RIDE_RADIUS - Y * 1.074, turn(.199 * cos(a))):
                    gondola(i)
                mounts.append(np.broadcast_to(.5 * direction[:2] + .5, (model.count - start, 2)))
            return np.vstack(mounts)
        for s in (-1., 1.):
            hoop(Z * s * 1.243, 9.113, .185, "b83353", STONE, 56, 6, FRONT)
            hoop(Z * s * 1.223, 8.442, .097, GOLD, SHINE, 56, 5, FRONT)
            hoop(Z * s * 1.196, 5.654, .113, LAGOON, STONE, 36, 5, FRONT)
        for a in angles(GONDOLAS):
            direction = np.array([sin(a), cos(a), .0])
            for s in (-1., 1.):
                beam(s * Z * 1.17, direction * 9.169 + s * 1.224 * Z, .121, BONE)
                tilt = a + s * .416
                beam(direction * 8.441 + Z * s * 1.226,
                     [sin(tilt) * 5.64, cos(tilt) * 5.64, 1.195 * s], .116, ROUGE)
            wheel(direction * RIDE_RADIUS, .185, 2.695, GOLD, SHINE, 8)
        wheel(ZERO, 1.73, 4.243, BERRY, STONE, 24)
        with at(Z * 2.162):
            for a in angles(10):
                with at(rotation=turn(roll=a)):
                    tuft(Y * 1.46, (.51, .782, .286), "ff9b8c" if a > pi else SALMON, 8, 5)
            disk(Z * .31, 1.173, HONEY, WARM, 22)
            disk(Z * .347, .982, LAGOON, STONE, 22)
            star(Z * .371, .773, GOLD, 5, WARM)


def clock(radius):
    """Morning service at ten past ten. Gilt framing and a navy enamel dial."""
    with at(scale=radius):
        wheel(ZERO, 1.138, .268, BONE, STONE, 30)
        wheel(Z * .159, 1.081, .111, BRONZE, SHINE, 30)
        disk(Z * .221, .963, "1c4762", STONE, 36)
        hoop(Z * .231, .996, .046, GOLD, SHINE, 36, 6, FRONT)
        hoop(Z * .231, .677, .016, GOLD, SHINE, 30, 5, FRONT)
        for i, a in enumerate(angles(12)):
            with at(rotation=turn(roll=a)):
                panel((.0, .813, .242), .079 if i % 3 == 0 else .045,
                      .189 if i % 3 == 0 else .127, HONEY, WARM)
        for a, reach in ((.962, .543), (-1.028, .767)):
            with at(rotation=turn(roll=a)):
                face(Z * .263, [(-.061, -.112), (.061, -.112), (.05, reach * .754),
                                (.091, reach * .761), (0., reach), (-.088, reach * .76), (-.05, reach * .742)],
                     MILK, WARM)
        disk(Z * .274, .126, GOLD, WARM, 14)


def cupola(pos, radius, h, color, big=False):
    """Standing seams over the rounded zinc roof and an open belvedere."""
    with at(pos):
        r = radius
        rows = [(1.043, .0), (1.047, .087), (1., .128), (.91, .165),
                (.861, .328), (.804, .465), (.677, .61), (.549, .703), (.372, .791),
                (.241, .834), (.203, .959), (.0, .994)]
        profile = np.asarray(rows) * [r, h]
        lathe(ZERO, profile, [BONE, BUFF, color, LAGOON] + [color] * 5 + [LAGOON, GOLD, HONEY],
              STONE, 32 if big else 18)
        for a in angles(14 if big else 8):
            points = profile[2:10, 0, None] * radial(a) + profile[2:10, 1, None] * Y
            pipe(points, r * .014, GOLD if big else BONE, SHINE, 5)
        hoop(Y * h * .16, r * .933, r * .023, GOLD, SHINE, 28 if big else 18, 5)
        lathe(Y * (h * .87), [(r * .209, .0), (.246 * r, .104 * h),
              (.132 * r, .163 * h), (.069 * r, .221 * h), (.035 * r, .35 * h)], GOLD, SHINE, 13)
        tuft(Y * h * 1.16, r * .12, GOLD, 9, 5)
        if big:
            # Tiny gables just above the clock.
            for a in angles(9):
                with at(radial(a) * r * .861 + Y * .197 * h, turn(a, -.127)):
                    silhouette(arch(1.317, 1.559, .652), .0, .652, BONE)
                    face(Z * .35, arch(.914, 1.294, .491), "ffbe5f", WARM)
                    panel((0., .59, .372), .101, 1.291, LAGOON)
            with at(Y * h * 1.284):
                # Swallow-tail silk pennant.
                sections = np.linspace(.0, 1., 6)
                length = 2.43
                flag = np.column_stack([length * sections, np.sin(5.3 * sections) * .184,
                                        .233 * np.sin(6.22 * sections + .47)])
                rows = np.array([flag + Y * k for k in (-.51, .0, .54)])
                rows[1, -1, 0] -= .573
                for back in (False, True):
                    sheet(rows + Z * (.015 if back else .0), BERRY, STONE, close=False, flip=back)


def glasshouse(center, width, length, rise):
    """Curved greenhouse with a luminous end window and fan-shaped ribs."""
    with at(center):
        a = np.linspace(-pi * .5, pi * .5, 13)
        arc = np.column_stack([np.sin(a) * width * .5, np.cos(a) * rise, a * .0])
        for i in range(len(a) - 1):
            l, r = arc[i:i + 2]
            quad([l + Z * length * .5, r + Z * length * .5,
                  r - Z * length * .5, l - Z * length * .5],
                 "67b9bd" if i % 2 else "3c869a", GLASS)
        for z in np.linspace(-.5, .5, 5):
            pipe(arc + Z * length * z, .111, LAGOON, STONE, 5)
        face(Z * length * .5, arc[:, :2], "ffce72", WARM)
        for p in arc[::2]:
            beam(Z * (length * .5 + .106), p + Z * (length * .5 + .106), .121, LAGOON)
        beam((-width * .5, .0, length * .5), (width * .5, .0, length * .5), .302, GOLD)
        beam((-.422, rise, -.5 * length), (-.422, rise, .5 * length), .164, GOLD)


def palace():
    """The grand confectioners' arcade, with paired conservatories and a clock."""
    tile((.0, 2.82, .0), (28.249, 5.626, 7.312), "fccd98")
    tile((.0, 5.466, .0), (28.769, .54, 7.641), BONE)
    for s in (-1., 1.):
        glasshouse((s * 8.191, 5.715, .0), 8.361, 7.386, 3.43)
        for x in (5.588, 8.104, 10.629):
            with at((x * s, .0, 3.705)):
                silhouette(arch(2.396, 5.034, 1.26), .0, .313, BONE)
                face(Z * .169, arch(2.001, 4.832, 1.041), LAGOON)
                face(Z * .221, arch(1.719, 4.673, .862), "ffd98f", WARM)
                panel((0., 2.417, .24), .148, 4.741, LAGOON)
                panel((0., 3.792, .271), 1.764, .139, LAGOON)
        with at((s * 13.009, .0, 1.029)):
            tile((.0, 4.176, .0), (4.071, 8.01, 6.399), BUFF)
            for y in (.857, 4.453, 7.781):
                tile(Y * y, (4.311, .365, 6.633), BONE)
            for x in (-1.75, 1.75):
                tile((x, 4.17, 3.239), (.344, 7.119, .468), BONE)
            for x in (-.655, .655):
                face((x, 4.721, 3.229), arch(1.15, 2.621, .572), WINDOW)
                face((x, 4.716, 3.268), arch(.886, 2.378, .429), "ffd177", WARM)
            disk((0., 2.977, 3.217), 1.359, LAGOON)
            star((.0, 2.977, 3.266), 1.131, GOLD, 8, WARM)
            cupola((.0, 7.918, .0), 2.827, 4.965, "328c88")
    with at((.0, .0, .183)):
        tile(Y * 4.977, (9.826, 9.781, 9.433), BONE)
        tile(Y * 9.727, (10.49, .558, 9.972), BUFF)
        for s in (-1., 1.):
            tile((s * 4.171, 5.069, 4.751), (.479, 9.788, .696), BONE)
            tile((s * 3.683, 5.069, 4.759), (.186, 9.788, .654), GOLD)
            lathe((s * 4.35, 9.664, 4.181), [(.434, .0), (.37, 1.381), (.041, 3.171)], LAGOON, STONE, 9)
            tuft((s * 4.35, 12.491, 4.181), .213, GOLD)
        silhouette(arch(7.745, 10.517, 3.444), 4.759, .623, "d88855")
        face(Z * 5.136, arch(6.665, 10.083, 3.14), LAGOON)
        face(Z * 5.166, arch(5.769, 9.473, 2.661), "ffb354", WARM)
        for x in (-2.19, -1.267, .0, 1.267, 2.19):
            panel((x, 3.078, 5.197), .241, 6.126, LAGOON)
        for y in (2.03, 4.088):
            panel((0., y, 5.209), 6.411, .178, LAGOON)
        with at((0., 8.227, 5.429)):
            clock(2.979)
        cupola((0., 9.777, .0), 5.698, 7.828, "39aba6", True)


def windmill():
    """A flour mill on the hill. Open lattice tips on the canvas sails."""
    # The miller's apartment and the cylindrical granary.
    for s in (-1., 1.):
        with at((s * 8.614, .0, -.122)):
            tile(Y * 2.29, (7.231, 4.639, 6.717), "ffd697")
            tile(Y * 4.63, (7.711, .544, 7.231), BONE)
            roof(Y * 5.744, (7.681, 1.947, 7.124), (.934, 2.795), "b83e3e")
            tile(Y * 6.673, (6.209, .23, 1.754), BRICK)
            for x in (-2.21, 0., 2.21):
                face((x, .0, 3.433), arch(1.736, 3.9, .832), MAHOGANY)
                face((x, .0, 3.486), arch(1.344, 3.612, .688), "ffbc47", WARM)
                panel((x, 1.822, 3.541), .141, 3.709, BONE)
                panel((x, 2.757, 3.554), 1.415, .171, BONE)
            for x in (-1.266, 1.259):
                tile((x, 6.98, -.65), (.972, 3.685, .885), TEAK)
                tile((x, 8.566, -.65), (1.302, .441, 1.167), BUFF)
    sections = [(5.199, .0), (5.123, .527), (4.091, 7.091), (3.671, 11.376),
                (3.679, 12.141), (3.914, 12.531), (3.111, 12.835)]
    lathe(ZERO, sections, [MAHOGANY, ROUGE, BRICK, "cd4141", ROUGE, BONE, BUFF], STONE, 30)
    for y, r, dy, c in ((.47, 5.286, .436, BUFF), (6.671, 4.584, .416, BONE),
                       (7.146, 4.341, .263, GOLD), (11.85, 3.996, .452, GOLD)):
        wheel(Y * y, r, dy, c, STONE, 28, I)
    for a in angles(11, .15):
        with at(radial(a) * 4.743 + Y * 1.434, turn(a, -.134)):
            silhouette(arch(1.479, 3.854, .886), -.078, .516, BONE)
            face(Z * .193, arch(1.115, 3.581, .737), LAGOON)
            face(Z * .222, arch(.752, 3.31, .481), HONEY, WARM)
    for i, a in enumerate(angles(12)):
        right = radial(a + tau / 12.)
        left = radial(a)
        quad([left * 4.104 + Y * 12.163, right * 4.104 + Y * 12.163,
              right * .313 + Y * 17.419, left * .313 + Y * 17.419], ROUGE if i % 2 else BRICK)
    hoop(Y * 12.17, 4.089, .215, BONE, STONE, 28, 6)
    tuft(Y * 17.345, .532, GOLD)
    # Fabric occupies only half of each wing so the timber stays visible.
    with at((.0, 10.782, 4.807)):
        wheel(-Z * .667, .741, 1.992, TEAK, STONE, 12)
        for a in angles(4, .633):
            with at(rotation=turn(roll=a)):
                beam((0., .0, 0.), (.0, 11.326, .0), .379, MAHOGANY)
                beam((.0, .858, .212), (.0, 11.287, .212), .121, GOLD)
                for x in (-1.673, 1.061):
                    beam((x * .19, 2.314, -.047), (x, 11.184, -.047), .168, TEAK)
                for y in np.linspace(2.283, 11.136, 9):
                    beam((-1.694 * y / 11.136, y, .016), (1.097 * y / 11.136, y, .016), .098, BRONZE)
                u = np.linspace(3.5, 11.15, 10)
                cloth = []
                for y in u:
                    cloth.append([[-1.661 * y / 11.136, y, .118], [-.891 * y / 11.136, y, .291],
                                  [-.112, y, .14]])
                sheet(cloth, BONE, STONE, close=False)
                tuft((0., 11.284, .0), .239, GOLD, 7, 4)
        wheel(Z * .212, 1.621, .53, BONE, STONE, 22)
        wheel(Z * .512, 1.356, .359, LAGOON, STONE, 22)
        disk(Z * .707, 1.14, GOLD, SHINE, 22)
        star(Z * .752, .961, BERRY, 8, WARM)
