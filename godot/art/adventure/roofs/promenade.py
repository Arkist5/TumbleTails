"""The first deliveries are happening down in the market, beneath the bakery tables."""
from brick import *  # noqa: F403


def sidewalk(z, span, width, y, seed):
    """Roughly squared limestone. The long edges have a course of darker edging stones."""
    random = np.random.default_rng(seed)
    n, m = round(span / 1.341), round(width / .89)
    u, v = np.meshgrid(np.arange(n), np.arange(m))
    x = ((u.ravel() + .5) / n - .5) * span
    z0 = ((v.ravel() + .5) / m - .5) * width + z
    p = np.stack([x, np.full(len(x), BASE + y), z0], -1)
    blocks = p[:, None] + BLOCK[:4] * [span / n - .029, .0, width / m - .027]
    warm = .197 + .185 * np.sin(.39 * x + seed) + random.uniform(.0, .619, len(x))
    base = mix("ad8985", "e7c4a6", warm)
    edge = np.where(v.ravel() == m - 1, .42, .0)
    tile((.0, BASE + y - .091, z), (span, .14, width), "917673", PAVING)
    panel_grid(blocks, mix(base, "ac7f6a", edge), PAVING)


def paving():
    """Rounded courses of warm and cool cobbles at the four gaps in the tables."""
    random = np.random.default_rng(493)
    x, z = np.meshgrid(np.r_[-120., np.linspace(-58., 58., 67), 120.],
                       np.r_[120., np.linspace(46., -46., 55), -120.])
    ground = np.stack([x, np.full_like(x, BASE - .076), z], -1)
    tint = .4 + .28 * noise(ground, .264, 12)
    sheet(ground, mix("666778", "a4837c", tint), PAVING, close=False)
    # Pave the visible plaza with individual blocks. Thin grout cuts are geometry,
    # keeping the unlit material free of texture reads in the split view.
    xi, zi = np.meshgrid(np.arange(-33, 34), np.arange(-30, 31))
    y = BASE - .016
    row = zi.ravel()
    x = (xi.ravel() + (row % 2) * .5) * .896
    z = row * .525 + .097 * np.cos(x * .33) + .046 * np.sin(x * .67 + .29 * row)
    points = np.stack([x, np.full(len(x), y), z], -1)
    pavement = points[:, None] + BLOCK[:4][None] * [.854, .0, .489]
    pavement[:, :, 1] += random.uniform(-.008, .009, len(x))[:, None]
    stain = noise(points, .17, 611) * .16 + random.uniform(.12, .75, len(x))
    color = mix("948793", "c79f93", stain)
    border = np.minimum(np.abs(x * .21 + z + 7.44), np.abs(x * .21 + z - 7.44))
    color = mix(color, "d6b29c", .68 * smooth(.56, .025, border))
    panel_grid(pavement, color, PAVING)
    for i in range(4):
        with at(rotation=turn(-pi * .5 * i)):
            long = i % 2 == 0
            half = 30.12 if long else 15.654
            z0 = -15.82 if long else -29.94
            sidewalk(z0 - 2.14, 2. * half, 4.56, .096, 111 + i)
            for x0 in np.arange(-half + .53, half, 1.061):
                tile((x0, BASE + .042, z0 + .13), (1.033, .167, .312), BUFF, PAVING)
    for x in (-8.07, 8.07):
        for z in (-3.68, 3.68):
            with at((x, BASE - .001, z)):
                disk_color = "b68f79" if z * x < 0 else "807b8f"
                with at(rotation=FRONT.T):
                    disk(ZERO, 1.865, disk_color, PAVING, 16)
                    disk(Z * .016, 1.781, BUFF, PAVING, 16)
                    disk(Z * .029, 1.66, disk_color, PAVING, 16)
                    star(Z * .046, 1.44, BONE, 8, PAVING)
                    star(Z * .065, 1.12, GOLD, 8, PAVING)


def tree(pos, size, seed, close=True):
    random = np.random.default_rng(seed)
    with at(pos, turn(random.uniform(-pi, pi)), size):
        if close:
            tile(Y * .151, (1.525, .292, 1.525), BUFF)
            strip(Y * .32, 1.309, 1.309, MAHOGANY)
        else:
            wheel(Y * .129, .721, .202, BUFF, STONE, 10, I)
            wheel(Y * .211, .623, .067, MAHOGANY, STONE, 10, I)
        for a in angles(3, seed * .132):
            seed_fan(Y * (.304 if close else .236) + radial(a) * .366, .321, CHART, random, 4)
        lathe(ZERO, [(.217, .0), (.154, .673), (.123, 2.551)], TEAK, STONE, 7 if close else 5)
        for s in (-1, 1):
            beam((0., 1.33, .0), (.697 * s, 2.441, .05 * s), .106, TEAK)
        if seed % 6 == 1:
            colors = ["9a4151", "db727a", "f37f8b", "ffbdba"]
        elif seed % 6 == 3:
            colors = ["18654b", "2d8063", "3e9c67", "7bba58"]
        else:
            colors = [PINE, "438155", "74a861", "96bc5b"]
        # Irregular tiered foliage, shaded cooler towards the underside.
        r0 = random.uniform(1.207, 1.47)
        height = random.uniform(1.156, 1.78)
        a = angles(20 if close else 15)
        rings, shades = [], []
        for h, rad in ((-1., .0), (-.876, .552), (-.53, .866), (-.151, .968), (.172, 1.),
                       (.494, .824), (.79, .663), (.92, .343), (1., .0)):
            lobes = .089 * np.cos(a * 4. + h + seed) + .068 * np.sin(a * 6. - h * 2.22)
            skirt = 1. - .111 * h * (seed % 3)
            p = plan(a, r0 * rad * (skirt + lobes), 2.745 + (h + lobes * rad) * height)
            p[:, 0] += h * .216
            scatter = random.uniform(-.163, .177, len(a)) + lobes * 2.52
            col = mix(colors[0], colors[1], smooth(-.927, .038, h + scatter))
            col = mix(col, colors[2], smooth(-.56, .441, h + scatter))
            shades.append(mix(col, colors[3], smooth(.138, .96, h + scatter)))
            rings.append(p)
        sheet(rings, shades, FLOWER)
        # Paired leaves and petals spring from the actual crown, following its contour.
        for i in range(0, len(a), 2):
            level = random.integers(3, 7)
            p = rings[level][i]
            with at(p, turn(a[i], -.38 * (level - 3), random.uniform(-.722, .722))):
                for s in (-1., 1.):
                    p0 = np.array([(.0, -.063, -.052), (.147, -.063, .067),
                                   (.216, .045, .137), (.081, .089, .043)])
                    paint = (BONE if s > 0 else BLUSH) if seed % 6 == 1 else colors[2 + (s > 0)]
                    q = p0 if s > 0 else (p0[::-1] * [-.77, 1.3, 1.])
                    quad(q, paint, FLOWER)


def lamp(pos, size=1.):
    with at(pos, scale=size):
        lathe(ZERO, [(.247, .0), (.207, .173), (.185, .425), (.091, .627),
                     (.073, 2.631), (.17, 2.767), (.233, 2.828)], IRON, STONE, 7)
        lathe(Y * 2.763, [(.211, 0.), (.384, .611), (.347, .747), (.0, .766)], "ffe38d", WARM, 6)
        lathe(Y * 3.39, [(.42, .0), (.415, .09), (.09, .368), (.054, .493), (.0, .551)], IRON, SHINE, 6)
        for a in angles(3):
            beam(Y * 2.782 + radial(a) * .207, Y * 3.48 + radial(a) * .392, .042, BRONZE)
        tuft(Y * 3.936, .106, GOLD, 6, 3)


def parasol(pos, radius, color, height):
    with at(pos, scale=radius):
        h = height / radius
        lathe(ZERO, [(.196, .0), (.176, .129), (.039, .162), (.036, h)],
              TEAK, STONE, 6)
        for i, a in enumerate(angles(12)):
            u = np.linspace(a, a + tau / 12., 4)
            ripple = np.sin((u - a) * 6)
            edge = np.array([plan(u, .987, h - .634 - .112 * ripple), plan(u, 1., h - .588),
                             plan(u, .747, h - .27 + .031 * ripple), plan(u, .28, h - .081),
                             plan(u, .0, h)])
            sheet(edge, color if i % 2 else BONE, STONE, close=False)
        tuft(Y * h, .096, HONEY, 7, 3)


def cafe_table(pos, color):
    with at(pos):
        lathe(ZERO, [(.361, .0), (.117, .104), (.072, .207), (.091, .816)], NIGHT, STONE, 7)
        wheel(Y * .874, .693, .123, MILK, STONE, 14, I)
        for s in (-1, 1):
            with at((.112 * s, .0, 1.093 * s), turn(pi if s > 0 else 0.)):
                wheel(Y * .496, .353, .105, color, STONE, 8, I)
                for x in (-.177, .177):
                    for z in (-.187, .19):
                        beam((x, .0, z), (x, .524 if z > 0 else 1.163, z), .044, IRON)
                tile((.0, 1.119, -.218), (.57, .173, .086), color)
        for x in (-.34, .33):
            wheel((x, .952, .08), .157, .03, BONE, STONE, 8, I)
            wheel((x, 1.059, .097), .098, .183, color, STONE, 8, I)
        tuft((.0, 1.124, -.251), .174, BERRY)


def square():
    paving()
    for side in range(4):
        long = side % 2 == 0
        z = -16.44 if long else -30.428
        with at(rotation=turn(-side * pi * .5)):
            # Frame the shop signs and the stalls in the gaps between the houses.
            offsets = [(-23.45, -12.46, -.031, 8.11, 20.69, 25.63), (-12.397, -5.21, 10.515),
                       (-24.14, -19.425, -12.784, 5.379, 16.681, 21.694), (-11.746, -4.572, 10.515)][side]
            for i, x in enumerate(offsets):
                if (side + i) % 2:
                    lamp((x, BASE + .053, z), 1.154)
                else:
                    tree((x, BASE + .061, z), 1.067 + .146 * cos(i * .91), 51 + i + side)
            shop_x = [(-19.41, 10.9), (5.54,), (-9.313, 18.628), (-5.771,)][side]
            for i, x in enumerate(shop_x):
                parasol((x, BASE, z + 1.929), 1.522, ACCENT[i + side * 2], 3.44)
                cafe_table((x - 1.327, BASE, z + 1.873), SHOP[(i + side * 3) % 8])
                cafe_table((x + 1.307, BASE, z + 1.859), SHOP[(i + side * 3) % 8])
    for s in (-1., 1.):
        parasol((s * 8.087, BASE, 3.767 * s), 1.106, MINT if s == 1 else BERRY, 2.771)
        with at((s * 8.087, BASE + .057, 3.767 * s), turn(.496 * s), .868):
            cafe_table(ZERO, BERRY if s == 1 else MINT)


def lane(index):
    """Sidewalks, an alley of linden trees, and the paving in the big openings."""
    random = np.random.default_rng(717 + index)
    long = index % 2 == 0
    x0 = [-5.17, -.97, -6.79, -.96][index]
    z0 = -26.1 if long else -37.46
    span = 69.973 if long else 51.372
    # The two sidewalks along the boulevard.
    for i, z in enumerate((z0 - 8.88, z0 + 1.69)):
        sidewalk(z, span * .989, 3.627, .074 - index * .006, index + i * 4)
    for x in np.linspace(-.475 * span, .475 * span, 9 if long else 7):
        tree((x, BASE, z0 - 7.16), random.uniform(1.266, 1.972), random.integers(32, 227), False)
    # The painted shop fronts frame a small fan of staggered paving.
    rows = 17 if long else 20
    u, v = np.meshgrid(np.arange(-10, 10), np.arange(rows))
    x = (u.ravel() + .5 * (v.ravel() % 2)) * .962 + x0
    z = z0 + 8.226 - .711 * v.ravel()
    p = np.stack([x, np.full(len(x), BASE - .023), z], -1)
    stones = p[:, None] + BLOCK[:4] * [.911, .0, .674]
    color = mix("947f82", "caab94", random.uniform(.0, .85, len(x)))
    panel_grid(stones, color, PAVING)
    # Patchwork of shaded and sunny small courtyards.
    for s in (-1., 1.):
        angle = s * .483
        x = s * (27.92 if long else 13.32)
        z = z0 - random.uniform(1.272, 2.371)
        with at((x, BASE, z), turn(angle)):
            tile(Y * .133, (6.47, .334, 3.019), BONE)
            for k in (-1., 0., 1.):
                tuft((k * 2.168, .764, .0), (1.523, .739, 1.334), LEAF if k else CHART, 7, 4)
            tree((.27, .18, .0), random.uniform(1.647, 2.04), random.integers(11, 512), False)
