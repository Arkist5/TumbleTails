"""Mansard roofs, shop displays and the small stories visible over the awnings."""
from signs import *  # noqa: F403
from promenade import lane
from rooftops import animal, corner_bay, crescent, garland, macaron, stargazer, terrace, weathercock
from market import deliveries


def eye(pos, width, height, sunny, sash=True):
    paint = ("ffbe59", "fff099") if sunny else ("284164", "67a9cc")
    kind = WARM if sunny else GLASS
    panel(pos, width, height, paint[0], kind, top=paint[1])
    x, y, z = pos
    if sash:
        panel((x, y, z + .027), .073, height, BONE)
        panel((x, y + .19 * height, z + .031), width, .068, BONE)


def french_window(x, y, w, h, shutters, color, sun, ornate, detail):
    with at((x, y, .0)):
        panel((.0, .0, .026), w * 1.17, h + .22, BONE)
        panel((.0, .0, .048), w, h, SHADOW)
        eye((.0, .035, .069), w - .17, h - .14, sun)
        if shutters:
            for s in (-1., 1.):
                x0 = .735 * s * w
                panel((x0, .0, .077), w * .276, h, color)
                panel((x0, .0, .091), w * .199, h - .201, mix(color, NIGHT, .33))
                for line_y in ((-.21, .0, .21) if detail else (.0,)):
                    panel((x0, line_y * h, .109), w * .197, .069 if detail else .13, color)
        if ornate:
            tile((.0, .5 * h + .163, .107), (1.229 * w, .118, .265), BONE, underside=True)
            face((.0, .5 * h + .18, .15), [(-.576 * w, .0), (.576 * w, .0), (.0, .266)], BUFF)
            panel((.0, h * .558, .166), .19, .246, BONE)


def balcony(z, y, width, plant, random, detail):
    """A slim wrought balcony with a rolled cap and little boxes of geraniums."""
    with at((0., y, z)):
        tile((0., .0, .236), (width, .157, .628), BONE, underside=True)
        tile((0., .745, .504), (width, .065, .064), IRON, underside=True)
        panel((.0, .217, .507), width, .038, IRON)
        posts = max(4, int(width * (1.861 if detail else 1.209)))
        for x in np.linspace(-width * .483, width * .483, posts):
            panel((x, .375, .509), .072 if detail else .092, .68, IRON if detail else "57465c")
        for s in (-1., 1.):
            tile((width * .483 * s, .742, .252), (.071, .068, .519), IRON)
        if plant:
            x0 = random.uniform(-.27, .27) * width
            tile((x0, .593, .626), (1.577, .304, .375), BRICK, underside=True)
            tile((x0, .741, .621), (1.656, .057, .423), BISQUE)
            for a, x in enumerate(np.linspace(-.643, .645, 5)):
                tuft((x0 + x, .835, .625), (.311, .186, .253), LEAF if a % 2 else LIME, 6, 3)
                tuft((x0 + x, .967 + random.uniform(-.054, .124), .741), (.155, .163, .149),
                     BERRY if a % 3 else "ff9a9e", 6, 3)


def skylight(x, y, z, w, h, sunny, arched):
    with at((x, y, z)):
        tile((0., .465 * h, -.42), (w, .93 * h, .969), BUFF)
        if arched:
            shape = arch(w * 1.137, h * 1.295, h * .414)
            silhouette(shape, -.378, 1.043, BONE)
            face(Z * .18, arch(w * .813, h * 1.129, h * .319), SHADOW)
            face(Z * .21, arch(w * .657, h * 1.054, h * .301),
                 "ffcf6d" if sunny else WINDOW, WARM if sunny else GLASS)
            panel((0., .513 * h, .234), .058, h, BONE)
            panel((0., .695 * h, .236), .671 * w, .061, BONE)
            tile((0., -.02, .088), (w * 1.15, .125, .447), BONE)
            disk((0., h * 1.247, .149), .112, GOLD, SHINE, 7)
        else:
            panel((.0, h * .51, .086), w, h * 1.053, BONE)
            eye((.0, h * .474, .105), w * .699, h * .806, sunny)
            tile((.0, .0, .01), (w * 1.133, .115, .404), BONE)
            face((0., h, .12), [(-.59 * w, .0), (.59 * w, .0), (.0, .434)], BONE)
            for s in (-1, 1):
                beam((s * w * .638, h - .027, -.376), (0., h + .453, -.376),
                     .125, IRON, 1.163)


def pots(pos, n):
    with at(pos):
        tile((0., .51, .0), (n * .366 + .189, 1.034, .649), "ba5b41")
        tile((0., .97, .0), (n * .366 + .29, .177, .772), BONE)
        for i in range(n):
            x = .36 * (i - .5 * (n - 1))
            h = .528 if i % 2 else .71
            lathe((x, 1.022, .0), [(.133, .0), (.128, h - .114), (.167, h - .081),
                  (.165, h), (.112, h), (.108, h - .206)],
                  [RUSSET, BRICK, BISQUE, BRICK, MAHOGANY, IRON], STONE, 7)


def dormers(width, depth, rise, color, detail, random, motif):
    w, d = width + .484, depth + .469
    taper = min(rise * .479, 1.532)
    roof((.0, rise * .5, .0), (w, rise, d), (taper, taper), color)
    tile((.0, rise, .0), (w - 2. * taper + .16, .163, d - 2. * taper + .167), mix(color, CYAN, .16), SHINE)
    # The folded seams run straight up either side of the hipped roof.
    a, b = .503 * d, .504 * d - taper
    count = 3 if w > 9.1 else 2
    for x in np.linspace(.5 * -w + taper, .5 * w - taper, count * 3 + 1):
        path = [[x - .027, .0, a], [x + .027, .0, a],
                [x + .027, rise, b], [x - .027, rise, b]]
        quad(path, mix(color, ROBIN, .46), SHINE)
    for s in (-1., 1.):
        beam((s * .5 * w, .0, .5 * d), (s * (.5 * w - taper), rise, .5 * d - taper),
             .097, mix(color, ROBIN, .42), kind=SHINE)
    for i, x in enumerate(np.linspace(-.278 * w, .278 * w, count)):
        skylight(x, rise * .157, .5 * d - taper * .226, 1.22, rise * .495,
                 (i + motif) % 3 == 1, motif % 2 == 0 or (i == 1 and count == 3))
    pots((w * (-.252 if motif % 2 else .25), rise - .134, -.57), 2 if detail else 1 + motif % 3)
    if detail:
        # Zinc ridge cap and a glass hatch on the reverse slope.
        tile((.0, rise + .095, .0), (w - 2. * taper, .068, .097), "87a9c1", SHINE)
        x = w * (.149 if motif % 2 else -.16)
        with at((x, rise + .116, -.662), turn(pitch=-.145)):
            tile(ZERO, (1.945, .241, 1.186), IRON, SHINE)
            for xi in (-.622, .0, .622):
                strip((xi, .142, .0), .545, .994, "78bddd", GLASS)
        for s in (-1., 1.):
            beam((s * .5 * w, .0, -.5 * d), (s * (.5 * w - taper), rise, -.5 * d + taper),
                 .088, mix(color, ROBIN, .34), kind=SHINE)


def boutique(index, width, color, detail, label):
    second = ACCENT[index % len(ACCENT)]
    panel((0., 1.491, .097), width - .113, 2.994, color)
    tile((0., .117, .34), (width + .101, .228, 1.046), BUFF)
    wing = (width - 2.12) * .25
    for s in (-1., 1.):
        for i in range(2):
            x = s * (1.044 + wing * (i + .5))
            panel((x, 1.476, .125), wing - .117, 1.903, GOLD, SHINE)
            eye((x, 1.501, .174), wing - .215, 1.742, (i + index) % 3 != 0, False)
            panel((x, 1.991, .21), wing - .199, .078, color)
            if detail:
                # Cakes in the window.
                for j in range(3):
                    xx = x + .25 * wing * (j - 1.)
                    panel((xx, .95, .231), .20 * wing, .415, BONE)
                    disk((xx, 1.192, .247), .104, second, WARM, 6)
        tile((s * .951, 1.436, .156), (.139, 2.951, .296), BUFF)
    panel((0., 1.536, .154), 1.39, 2.67, MAHOGANY)
    eye((.0, 1.765, .176), 1.136, 1.684, True)
    disk((.511, .939, .258), .079, GOLD, SHINE, 7)
    awning((0., 2.877, .209), width - .337, 1.177, second, 11 if detail else 9)
    if detail:
        sign(index, (.0, 3.169, .698), 3.261, color, label)


def stucco(w, h, tint, detail):
    """Give each storey enough samples for the shadows of balconies and awnings."""
    x, y = np.meshgrid(np.linspace(-w * .492, w * .492, 14),
                       np.linspace(.0, h - .038, 10 if detail else 14))
    p = np.stack([x, y, np.full_like(x, .008)], -1)
    weather = .104 * noise(p, .715, 26) + .31 * (1. - y / h)
    sheet(p, mix(tint, RUSSET, np.clip(weather, .0, .493)), STONE, close=False)


def town_house(pos, yaw, width, depth, eave, tiers, index, detail, random, design="classic", label=None):
    color = SHOP[index % len(SHOP)]
    wall = PLASTER[(index * 5 + 2) % len(PLASTER)]
    slate = SLATES[(index * 2 + 1) % len(SLATES)]
    h = eave - BASE
    with at(pos, turn(yaw)):
        tile((0., h * .5 - .152, 0.), (width, h + .304, depth), mix(wall, RUSSET, .29), top=wall)
        tile((0., h - .079, 0.), (width + .485, .223, depth + .526), BONE, underside=True)
        tile((0., h - .293, 0.), (width + .266, .246, depth + .351), BUFF)
        tile((0., 2.916, 0.), (width + .22, .304, depth + .244), BONE)
        gap = (h - 3.412) / tiers
        bays = 3 if width < 10.6 else 4
        with at(Z * depth * .5):
            stucco(width, h, wall, detail)
            boutique(index, width, color, detail, label)
            for level in range(tiers):
                center = 3.144 + (level + .5) * gap
                lit = random.integers(0, bays)
                for j, x in enumerate(np.linspace(-.353 * width, .353 * width, bays)):
                    french_window(x, center, min(1.396, width / bays * .46), gap * .675,
                                  (index + level) % 2 == 0, color, lit == j, level == tiers - 1, detail)
                if level in (0, tiers - 1):
                    balcony(.0, center - .402 * gap, width - .61, level == tiers - 1, random, detail)
                else:
                    tile((.0, center - gap * .402, .032), (width + .07, .109, .345), BONE)
            for s in (-1., 1.):
                tile((s * (width * .5 - .126), h * .526, .06), (.209, h * .934, .179), BUFF)
        # Side walls face the avenues. A painted medallion occupies the blind bay.
        for s in (-1., 1.):
            if not detail and s * pos[0] > 0.0:
                continue
            with at((s * width * .5, 0., .0), turn(s * pi / 2)):
                for level in range(tiers):
                    y = 3.144 + (level + .5) * gap
                    for x in (-depth * .341, depth * .341):
                        eye((x, y, .029), .913, gap * .61, (level + index) % 3 == 1)
                with at((0., h * .69, .061)):
                    disk(ZERO, 1.295, BONE)
                    disk(Z * .026, 1.185, color)
                    icon(index, Z * .049, 1.053)
                if not detail:
                    sign(index, (.0, h * .69 - 1.833, .13), 3.055, color)
        if design == "turret":
            x = (.343 if pos[0] < .0 else -.343) * width
            corner_bay(x, .47 * depth, h, 1.354 if detail else 1.724, slate, detail)
        with at(Y * h):
            if design in ("garden", "hive", "cup", "tart"):
                terrace(width, depth, design)
            else:
                dormers(width, depth, 2.59 if detail else 3.146, slate, detail, random, index)
            if design == "cat":
                cat = "efa75f" if label == "COCO" else "baa598"
                animal((.176, 2.725, depth * .246), .888, True, cat, LAGOON, -.294)


def street(index):
    """Leave gaps between the near blocks for sightlines to the shops on the other side."""
    random = np.random.default_rng(409 + index)
    near = [(-26.1, -15.41, 5.19, 17.4, 27.61), (-10.06, 6.83),
            (-27.14, -16.21, -.05, 10.77, 24.67), (-8.94, 7.667)][index]
    long_side = index % 2 == 0
    middle = (-38.03, -25.21, -12.617, -.263, 12.344, 25.31, 38.01) if long_side else (
        -26.413, -13.228, -.213, 12.935, 26.377)
    designs = [("turret", "hive", "cat", "garden", "classic"), ("turret", "garden"),
               ("classic", "tart", "cup", "classic", "turret"), ("cat", "turret")][index]
    vendors = [[(6, "THÉ"), (0, "MIEL"), (2, "COCO"), (1, "ROSE"), (7, "CHOU")],
               [(3, "PAIN"), (5, "FLEUR")],
               [(7, "CHOU"), (1, "FRUIT"), (2, "CAFÉ"), (4, "SUCRE"), (3, "PAIN")],
               [(6, "LAIT"), (5, "PRUNE")]][index]
    spans = [(1, 2), (0, 1), (1, 2), (0, 1)][index]
    anchors = []
    with at(rotation=turn(-index * pi * .5)):
        lane(index)
        deliveries(index)
        for i, x in enumerate(near):
            depth = (22.07 if long_side else 33.21) + random.uniform(-.913, .694)
            pos = (x, BASE, -depth)
            design = designs[i]
            w, d = random.uniform(8.56, 9.47), random.uniform(5.32, 6.503)
            eave = random.uniform(-7.413, -6.706) if design != "cat" else -7.049
            motif, label = vendors[i]
            town_house(pos, -.0036 * x, w, d, eave, 1, motif, True, random, design, label)
            if i in spans:
                top = np.array([x + (.381 if i == spans[0] else -.381) * w, eave + 2.468, -depth + .397 * d])
                beam(top, top - Y * 2.562, .097, TEAK)
                tuft(top, .137, GOLD)
                anchors.append(top)
        garland(*anchors, ACCENT[index], drop=1.421 if long_side else 1.25)
        for i, x in enumerate(middle):
            depth = (39.651 if long_side else 50.54) + random.uniform(-1.471, 2.57) - abs(x) * .107
            if index == 3 and i == 0:
                depth += .64  # Keep the eaves separate at the corner of the south arcade.
            pos = (x, BASE, -depth)
            tall = (i + index) % 3 != 0
            low = i == (2, 3, 2, 1)[index]
            height = -4.429 if low else random.uniform(-1.491, 1.457) if tall else random.uniform(-3.6, -2.81)
            design = "turret" if (i + index) % 4 == 1 and not low else "classic"
            town_house(pos, -.0058 * x, random.uniform(9.2, 11.667), random.uniform(7.11, 8.46),
                       height, 2 if low else 4 if tall else 3, 6 + i + 2 * index, False, random, design)
            if i == (4, 1, 4, 3)[index]:
                with at((x, height + 3.219, -depth + .515), turn(-.012 * x)):
                    (macaron, crescent, stargazer, weathercock)[index]()
