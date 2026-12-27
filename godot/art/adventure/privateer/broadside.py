"""The Basset. A black-powder deck gun that barks through a gilded puppy muzzle."""
from foundry import *  # noqa: F403
from crest import paw


def truck():
    """Wooden truck, bronze trim and a six-lobed iron axle cap. Faces +Z."""
    lathe(ZERO, [(.0, -.061), (.178, -.061), (.211, -.033), (.211, .043),
                 (.194, .069), (.139, .069), (.118, .063), (.0, .063)],
          [SEPIA, SEPIA, IRON, IRON, SEPIA, TEAK, OCHRE, SEPIA], WOOD, 13, FRONT)
    hoop(Z * .059, .172, .022, GOLD, METAL, 13, 5, FRONT)
    disk(Z * .077, .087, .049, MARINE, False, 7)
    stud(Z * .104, .051, LIGHT, 8)


def bracket():
    """The cheeks of the carriage wrap the bore. The brass pivots meet inside it."""
    path = np.array([[-.671, .274], [-.661, .402], [-.529, .594], [-.328, 1.011],
                     [-.274, 1.232], [-.193, 1.323], [-.061, 1.339], [.084, 1.292],
                     [.162, 1.161], [.182, .931], [.337, .681], [.578, .514],
                     [.674, .464], [.716, .361], [.682, .274]])
    center = np.array([-.09, .583, .0])
    tablet(center, path - center[:2], .156, MARINE, WOOD, .089)
    table = path * [.871, .862] + [.0, .113]
    tablet(center + Z * .067, table - center[:2], .059, GOLD, METAL, .064)
    tablet(center + Z * .092, table * [.927, .926] + [.0, .058] - center[:2], .039, TIDE, WOOD, .068)
    for x, y in ((-.468, .486), (.462, .493)):
        stud((x, y, .114), .041, PALE)
    with at((-AXLE[2], AXLE[1], .0)):
        disk(-Z * .059, .153, .247, BRASS, True, 13)
        disk(Z * .111, .209, .067, MARINE, False)
        hoop(Z * .151, .163, .028, GOLD, METAL, 13, 5, FRONT)
        disk(Z * .157, .11, .057, RIBBON, False, 11)
        needle(Z * .188, .086, .374, LIGHT)
    # A curling gilt brace and two stars read below the broad trunnion.
    path = soften([(.423, .396, .115), (.056, .416, .115), (-.231, .507, .115),
                   (-.256, .619, .115), (-.159, .658, .115), (-.123, .593, .115)], 2)
    pipe(path, .021, GOLD, METAL, 6, anchor=Z)
    needle((.051, .633, .118), .105, .362, PALE)
    needle((.209, .569, .118), .044, .362, LIGHT)


def cannon_carriage():
    # The width and length apply to the carriage at rest, at the centre of the port.
    box(Y * .214, (1.097, .219, 1.667), WALNUT, WOOD, .074, n=1)
    box(Y * .188, (1.142, .062, 1.683), BRASS, METAL, .036, n=1)
    box(Y * .312, (1.148, .079, 1.718), "c23b30", WOOD, .059, n=2)
    box(Y * .353, (1.039, .038, 1.576), SEPIA, WOOD, .04, n=1)
    for side in (-1., 1.):
        # Bronze wear strips protect the timber when the breech drops.
        box((.248 * side, .376, .0), (.086, .027, 1.444), GOLD, METAL, .017, n=1)
        for z in (-.624, .0, .624):
            disk((.248 * side, .394, z), .026, .018, IRON, False, 7, I)
        with at(X * (.454 * side), turn(.5 * pi * side), (side, 1., 1.)):
            bracket()
        for s in (-1., 1.):
            with at((.615 * side, .211, .523 * s), turn(.5 * pi * side)):
                truck()
        with at(Z * (.836 * side), turn(.0 if side > 0 else pi)):
            for x in (-.452, .452):
                stud((x, .256, .009), .036)
            face((.0, .252, .015), points(4, .051) * [4.1, 1.], PALE, METAL)
    with at(Y * .375, turn(pitch=-.5 * pi)):
        for z in (-.581, .581):
            face((.0, z, .0), points(4, .12, .317), MAPLE, WOOD)


def ear():
    """One hanging ear with a folded inner lip, tucked behind the muzzle casting."""
    p = curve([(-.081, .248), (.02, .324), (.104, .272), (.143, .031),
               (.114, -.173), (.014, -.297), (-.116, -.273), (-.114, -.146), (-.089, .077)],
              2, loop=True)
    tablet(ZERO, p, .212, "ae602a", METAL, .215)
    tablet(Z * .099, p * [.703, .816] + [.0, -.021], .047, "ec993e", METAL, .198)
    pipe(soften([(.022, .193, .117), (.066, .012, .125), (.053, -.11, .123),
                 (-.0, -.157, .119)], 2), .013, PALE, METAL, 5)


def dog():
    # The cast bronze cheeks follow the upper arc of the circular opening.
    a = np.linspace(1.167, -1.167, 13)
    lower = np.column_stack([.42 * np.sin(a), .42 * np.cos(a)])
    upper = np.array([[-.448, .291], [-.416, .526], [-.258, .705],
                      [.0, .756], [.26, .704], [.4, .532], [.457, .282]])
    # Two surfaces span the arch. The inside of the bore stays empty.
    b = np.linspace(.0, 1., len(a))
    outer = sample(upper[::-1], b)
    p = np.stack([lower, mix(lower, outer, .58), outer])
    z = np.array([1.241, 1.279, 1.209])[:, None]
    c = np.array([rgb(GOLD), rgb(LIGHT), rgb(OCHRE)])[:, None]
    sheet(np.dstack([p, np.broadcast_to(z, p.shape[:2])]), c, METAL, close=False, flip=True)
    side = np.column_stack([outer, .0 * b + 1.209])
    back = np.column_stack([unit(outer), .0 * b]) * .327 + Z * .741
    crown = np.array([side, side - Z * .191 + Y * .011, side * [.888, .822, 1.] - Z * .357, back])
    sheet(crown, np.array([rgb(MAPLE), rgb(PALE), rgb(GOLD), rgb(BRASS)])[:, None],
          METAL, close=False, flip=True)
    for i in (0, -1):
        boundary = np.vstack([np.append(p[0, i], z[0, 0]), np.append(p[1, i], z[1, 0]), crown[:, i]])
        pipe(boundary, .042, OCHRE, METAL, 6)
    for s in (-1., 1.):
        with at(scale=(s, 1., 1.)):
            with at((.473, .172, 1.022), turn(.0, .174, .138)):
                ear()
            # Curled whisker pads, freckles and a brass eyelet.
            egg((.335, .37, 1.252), (.139, .086, .066), LIGHT, METAL, 11, 6, turn(roll=-.769))
            for x, y in ((.31, .384), (.36, .38), (.353, .34)):
                rim((x, y, 1.316), .013, SHADOW, WOOD, 7)
    # Shiny glass button eye, compass patch and the nose on the top edge of the ring.
    egg((-.19, .544, 1.268), (.061, .077, .049), INK, WOOD, 11, 6)
    rim((-.205, .565, 1.317), .018, MILK, WOOD, 8)
    rod((-.079, .648, 1.276), (.294, .523, 1.254), .019, EBONY, WOOD, 6)
    disk((.186, .544, 1.267), .108, .062, MARINE, False, 12)
    needle((.186, .544, 1.3), .079, .356, PALE)
    nose = curve([(-.084, .032), (.0, .046), (.081, .031), (.037, -.036),
                  (.0, -.047), (-.047, -.026)], 2, loop=True)
    tablet((.0, .514, 1.28), nose, .079, TAR, WOOD, .142)
    # A tied red kerchief. Each rank of the hem is a slightly different cherry.
    path = soften([(-.433, .431, 1.066), (-.316, .568, 1.192),
                   (-.081, .616, 1.208), (.176, .607, 1.201),
                   (.35, .543, 1.141), (.424, .424, 1.007)], 3) + .068 * Y
    pipe(path, .076, RIBBON, WOOD, 8)
    pipe(path + [0., .046, .043], .019, PETAL, WOOD, 6)
    egg((-.356, .637, 1.15), (.103, .079, .085), RED, WOOD, 9, 5)
    with at((-.442, .657, 1.117), turn(roll=.261)):
        tablet(ZERO, [(-.177, .106), (.073, .046), (.113, -.018),
                      (-.171, -.084), (-.103, -.014)], .066, SCARLET, WOOD, .169)


def cannon_barrel():
    with at(AXLE):
        # The turned, tapering chaser has a thick rim and a genuinely recessed bore.
        lathe(ZERO, [(.0, -.761), (.138, -.742), (.286, -.673), (.348, -.546),
                     (.344, -.472), (.327, -.264), (.312, .32), (.316, .57),
                     (.351, .742), (.397, .829), (.391, 1.041)],
              [MARINE, INK, MARINE, NAVAL, MARINE, "143551", LAPIS, MARINE, NAVAL, INK, IRON],
              WOOD, 20, FRONT)
        for z, r, d, tint in ((-.546, .362, .096, BRASS), (-.311, .352, .052, GOLD),
                              (.492, .333, .05, GOLD), (.673, .353, .137, BRASS)):
            disk(Z * z, r, d, tint, True, 16)
        # Stepped muzzle face. The gold ring ends at the muzzle point in the rig.
        lathe(ZERO, [(.329, .715), (.41, .78), (.437, .876), (.441, .982),
                     (.458, 1.189), (.49, 1.261), (.471, 1.307), (.436, MUZZLE[2]),
                     (.397, MUZZLE[2]), (.388, 1.268), (.386, 1.161)],
              [BRASS, BRASS, GOLD, LIGHT, OCHRE, GOLD, LIGHT, GOLD, PALE, BRASS, SHADOW],
              METAL, 24, FRONT)
        lathe(ZERO, [(.386, 1.161), (.353, .996), (.296, .907), (.0, .897)],
              [IRON, TAR, "0a1022", "06051c"], WOOD, 22, FRONT)
        dog()
        # Inboard station face. A glowing fuse button is visible to the crew.
        with at(-Z * .728, turn(pi)):
            disk(ZERO, .188, .089, GOLD, True, 15)
            disk(Z * .041, .154, .052, RIBBON, False, 15)
            egg(Z * .076, (.11, .11, .069), "f9be54", POWDER, 11, 6)
        for s in (-1., 1.):
            with at((.0, .0, .661), turn(.5 * pi * s)):
                needle((.0, .0, .356), .052, .41)
        # The maker's mark is on top, where the player sees it from the deck.
        with at((.0, .0, .081), turn(pi, pitch=-pi * .5)):
            def curve_stamp(v):
                r = .327 - .015 * (v[:, 1] + .081 + .264) / .584
                return v + np.sqrt(r * r - v[:, 0] ** 2)[:, None] * Z
            with relief(curve_stamp):
                hoop(Z * .003, .183, .012, GOLD, METAL, 21, 5, FRONT)
                paw(Z * .007, .133, PALE, METAL)
        # A brass sight aligned behind the kerchief.
        box((.0, .35, -.42), (.136, .113, .197), GOLD, METAL, .031, n=1)
        box((.0, .418, -.423), (.051, .063, .124), RIBBON, WOOD, .018, n=1)


def cannonball():
    # Dark blue steel, a copper equator and one burnished highlight.
    t = np.linspace(.0, pi, 13)
    p = np.column_stack([.38 * np.sin(t), -.38 * np.cos(t)])
    p[[0, -1], 0] = .0
    c = ["100f21", TAR, INK, INK, MARINE, IRON, NAVAL, NAVAL, STEEL, MARINE, INK, MARINE, NAVAL]
    lathe(ZERO, p, c, METAL, 19)
    for y in (-.031, .031):
        r = .37976
        ring = np.array([[r - .006, y - .011], [r - .0017, y - .006],
                         [r - .0017, y + .006], [r - .006, y + .011]])
        lathe(ZERO, ring, BRASS, METAL, 19)
