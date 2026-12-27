"""Distant city, rolls of cloud, and three silk balloons above the morning deliveries."""
from brick import *  # noqa: F403


def distant_house(pos, rotation, w, d, cornice, palette, random, distant):
    with at(pos, rotation):
        h = cornice - BASE + .21
        wall = mix(PLASTER[palette % 8], "b68699", random.uniform(.103, .526))
        slate = SLATES[(palette * 5 + 1) % 7]
        kind = FAR if distant else STONE
        tile((.0, .5 * h - .21, .0), (w, h, d), mix(wall, SHADOW, .61), kind, top=wall)
        tile((.0, h - .201, .0), (w + .432, .53, d + .462), BONE, kind)
        height = random.uniform(1.924, 4.676)
        roof((.0, h + .5 * height, .0), (w + .266, height, d + .211), (1.581, 1.864), slate, kind)
        if not distant:
            tile((0., h + height, .0), (w - 2.83, .239, d - 3.616), "658da9", SHINE)
        columns = 4 if not distant else 3
        for j, x in enumerate(np.linspace(-.339 * w, .339 * w, columns)):
            if not distant:
                a = (x * .926, h, d * .5 - .323)
                with at(a):
                    panel(Y * 1.041, 1.564, 1.938, BONE)
                    face(Y * 1.943, [(-.929, .0), (.929, .0), (.0, .693)], BUFF)
                    panel(Y * .917 + Z * .048, 1.039, 1.147, NIGHT, GLASS)
                    panel(Y * .975 + Z * .081, .107, 1.43, BONE)
            for level in range(2 if distant else 5):
                bright = (level * 3 + j + palette * 2) % 7 == 0
                panel((x, h - 1.842 - 2.733 * level, d * .5 + .083),
                      1.261 if distant else 1.473, 1.573,
                      "ffdb7e" if bright else WINDOW, WARM if bright else GLASS)
        if not distant:
            for y in (h - 3.063, h - 10.942):
                tile((.0, y, d * .5), (w + .112, .222, 1.086), BONE)
                panel((.0, y + .517, d * .5 + .53), w - .237, .497, IRON)
        x = (.258 if palette % 2 else -.229) * w
        if distant:
            # At this distance only the silhouette of the stack reads over the ridge.
            panel((x, h + height + .719, .032), 1.579, 1.998, "ba7262", kind)
            panel((x, h + height + 1.59, .161), 1.833, .32, BUFF, kind)
        else:
            tile((x, h + height, -.397), (1.579, 3.53, .851), "ba7262", kind)
            tile((x, h + height + 1.59, -.397), (1.833, .32, 1.116), BUFF, kind)
        if palette % 4 == 1:
            r = w * .228
            with at((-x * .843, h + height - .377, .281)):
                lathe(ZERO, [(r, -1.9), (r, .647), (r * 1.049, .912), (r * .993, 1.564),
                            (r * .744, 2.495), (r * .161, 4.189), (.096, 5.217), (.01, 5.676)],
                      slate, SHINE, 11)
                tuft(Y * 5.156, .331, GOLD, 7, 4)


def ridge(side):
    random = np.random.default_rng(1536 + side)
    centre = pi - side * .5 * pi
    # A continuous crown of terracotta blocks. Different radii prevent a uniform skyline.
    for ring, (count, radius) in enumerate(((9, 79.36), (16, 102.4), (21, 131.3))):
        for i in range(count):
            a = centre + ((i + .484) / count - .5) * pi * .5 + random.uniform(-.017, .017)
            dist = radius + random.uniform(-3.473, 2.614)
            w = pi * .5 * radius / count * random.uniform(.72, 1.046)
            d = random.uniform(8.33, 11.64)
            h = random.uniform(.4, 5.34) + 3.679 * ring + 2.406 * sin(4.61 * a + 2.03)
            distant_house(radial(a) * dist + Y * BASE, turn(a + pi + random.uniform(-.14, .145)),
                          w, d, h, 7 * side + i + 3 * ring, random, ring > 0)
    a = centre + np.linspace(-pi * .25, pi * .25, 59)
    high = 12.91 + 4.468 * np.sin(4 * a + .56) + 1.76 * np.cos(9 * a) + 1.444 * np.cos(14 * a + .14)
    close = 5.813 + 2.6 * np.sin(6 * a - .912) + 1.182 * np.cos(14 * a - .54)
    for r, lift, tone in ((116., close, "7986a4"), (145., high, "826e9b"), (181., high * 1.24 + 3.87, "aa798c")):
        profile = []
        for depth, height in ((-.127, BASE * 2.), (.0, lift - 5.4), (.046, lift - 1.433), (.103, lift)):
            profile.append(plan(a, r * (1. + depth), height))
        sheet(profile, tone, FAR, close=False, flip=True)


def small_cloud(pos, yaw, width, height, seed):
    """Each cloud has a soft underbelly and several rising puffs on a single outline."""
    random = np.random.default_rng(seed)
    u = np.linspace(-1., 1., 32)
    h = np.full_like(u, .147)
    direction = float(random.choice([-1., 1.]))
    for center, width0, rise in ((-.59, .325, .381), (-.251, .423, .632),
                                 (.15, .414, .995), (.55, .314, .539), (.79, .181, .205)):
        center += random.uniform(-.092, .096)
        radius = width0 * random.uniform(.941, 1.194)
        bell = np.sqrt(np.maximum(.0, 1. - ((u - direction * center) / radius)**2))
        bulge = rise * random.uniform(.859, 1.151) * bell
        h = np.maximum(h, bulge) + .077 * np.maximum(.0, 1. - np.abs(h - bulge) / .308)**2
    a = angles(10)
    cap = np.sqrt(1. - u * u)
    group, colors = [], []
    with at(pos, turn(yaw, .0, random.uniform(-.034, .036))):
        for i, t in enumerate(u):
            x = width * t + height * .09 * h[i] * np.cos(a) * cap[i]
            lit = np.maximum(.0, np.cos(a))
            y = .052 * np.sin(5.81 * t + seed) + cap[i] * np.cos(a) * np.where(np.cos(a) > .0, h[i], .193)
            z = np.sin(a) * (.583 + .397 * h[i]) * cap[i]
            group.append(np.column_stack([x, height * y, height * .694 * z]))
            colors.append(mix("cfb3c2", "fff9db", np.clip(.433 + lit * 1.5 + .428 * np.cos(a), .0, 1.)))
        sheet(group, colors, AIR)


def clouds():
    random = np.random.default_rng(21)
    for i, a in enumerate(angles(14, .177)):
        a += random.uniform(-.17, .12)
        dist = random.uniform(86., 128.)
        size = random.uniform(11.1, 20.73)
        y = random.uniform(15.22, 34.71)
        p = radial(a) * dist + Y * y
        small_cloud(p, a + pi, size, random.uniform(4.23, 8.123), 217 + i)
        if i % 2:
            small_cloud(p + radial(a + pi * .5) * (size * 1.121) + Y * random.uniform(-4.1, 2.6),
                        a + pi, size * .53, 2.829, 1485 - i)


def envelope(color, trim, motif):
    """Joined gores carry a scalloped band around the silk."""
    count = 12
    u = angles(count * 6)
    groove = np.cos(count * u)
    outer = .981 - .034 * groove
    profile = [(.204, 1.047), (.244, 1.203), (.47, 1.436), (.716, 1.72), (.908, 2.01),
               (.986, 2.251), (1., 2.47), (.952, 2.719), (.836, 2.933), (.677, 3.102),
               (.461, 3.216), (.186, 3.285), (.0, 3.291)]
    colors = []
    for i in range(len(u)):
        stripe = ((i + 3) // 6) % 2 == 0
        colors.append(colour(color if stripe else BONE) * (.901 + .099 * groove[i]))
    sheet([plan(u, outer * r, y) for r, y in profile], colors, STONE)
    # A cloud-shaped belt at the shoulder, repeated around the back.
    waves = []
    r, y = np.array(profile).T
    for center in (1.764, 1.818, 2.033, 2.079):
        h = center + .058 * np.cos(6 * u)
        waves.append(plan(u, outer * np.interp(h, y, r) + .01, h))
    sheet(waves[:2], HONEY, SHINE)
    sheet(waves[1:3], trim, STONE)
    sheet(waves[2:], HONEY, SHINE)
    for a in angles(6):
        with at(radial(a) * .867 + Y * 1.929, turn(a, -.481)):
            star(Z * .032, .097, HONEY, 5, WARM)
    for y, r in ((1.124, .229), (3.261, .267)):
        wheel(Y * y, r, .083, trim, STONE, 18, I)
    tuft(Y * 3.305, (.117, .104, .117), HONEY, 9, 4)
    # Basket, straps, sandbags and the burner.
    roof(Y * .177, (.541, .366, .497), (-.042, -.039), TEAK)
    for y0 in (.036, .199, .345):
        w = .58 + y0 * .292
        tile(Y * y0, (w, .045, w * .923), GOLD, SHINE, underside=True)
    for s in (-1., 1.):
        for q in (-1., 1.):
            beam((.291 * s, .33, .273 * q), (.145 * s, 1.107, .143 * q), .021, BRONZE)
            tuft((.256 * s, .216, .263 * q), (.063, .122, .058), BONE, 7, 4)
    tile(Y * .924, (.327, .08, .294), BRONZE, SHINE, underside=True)
    tuft(Y * .979, (.071, .132, .071), HONEY)
    for side in (.0, pi):
        with at(rotation=turn(side)):
            star((.0, .253, .302), .094, color, 5, WARM)
    # A small passenger waving over the rim.
    fur = [BONE, "b87142", "ffae74"][motif]
    tuft((.0, .476, .114), (.169, .146, .159), fur, 11, 5)
    for s in (-1., 1.):
        tuft((s * .114, .59, .113), .066, fur, 7, 3)
        tuft((s * .066, .496, .259), .024, NIGHT, 6, 3)
    tuft((.0, .453, .271), (.064, .049, .037), MILK, 6, 4)
    tuft((.0, .463, .31), .021, NIGHT, 6, 3)
    tuft((.17, .429, .169), (.059, .104, .071), fur)


def balloon(motif):
    # Leave room at the lowest point of the shader's 1.12 m bob, even at full drift.
    x, y, z, r, color, trim = [
        (43.2, 6.0, -24.7, 3.33, BERRY, ROUGE),
        (-44.4, 5.61, -24.27, 3.598, MINT, LAGOON),
        (-23.5, 3.744, 46.3, 2.972, GOLD, COBALT)][motif]
    with at((x, y, z), toward(x, z), r):
        envelope(color, trim, motif)
