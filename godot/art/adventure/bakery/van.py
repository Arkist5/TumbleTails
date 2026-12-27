"""A little rolling patisserie, with a shaded serving hatch and a strawberry crest."""
from patisserie import *  # noqa: F403

CAR = "68d5b8"
BODY = "39b79e"
CREST = "0c716a"
RUBBER = "27233b"
GLASS = "24435b"
GLINT = "6db4cb"
CENTER = -.715


def wheel(x, side):
    with at((x, .455, .848 * side), scale=(1, 1, side)):
        lathe(ZERO, [(0, -.11), (.376, -.11), (.43, -.085), (.455, -.045), (.455, .075),
              (.43, .116), (.38, .129), (.22, .128), (0., .124)], RUBBER, CRUMB, 32, FRONT)
        lathe(ZERO, [(.337, .128), (.328, .141), (.256, .143), (.228, .127)], MILK, CREAM, 32, FRONT)
        drum(Z * .137, .232, .048, GOLD, BRASS, .019, 24, FRONT)
        lathe(ZERO, [(.201, .153), (.18, .178), (.126, .208), (.07, .214), (0., .214)],
              CAR, ENAMEL, 24, FRONT)
        drum(Z * .217, .079, .023, HONEY, BRASS, .009, 12, FRONT)
        for a in angles(5):
            egg((.146 * cos(a), .146 * sin(a), .198), .019, GOLD, BRASS, 6, 3)
        # A rolled arch in the coachwork, and a narrow gilt edge.
        a = np.linspace(-.14, pi + .14, 23)
        for rad, tube, tint, finish, offset in ((.515, .076, CREST, ENAMEL, .061),
                                                 (.55, .041, CAR, ENAMEL, .122),
                                                 (.503, .014, HONEY, BRASS, .135)):
            pipe(np.stack([rad * np.cos(a), rad * np.sin(a), a * 0. + offset], -1),
                 tube, tint, finish, 7, anchor=Z)


def metalwork():
    box(ZERO + Y * .415, (4.14, .21, 1.46), NIGHT, CRUMB, .096)
    box((-.005, .917, 0), (4.365, .968, 1.674), CAR, ENAMEL, .193)
    box((-.005, .585, 0), (4.388, .226, 1.70), BODY, ENAMEL, .18, .04)
    box((-.005, .49, 0), (4.411, .092, 1.745), MILK, ENAMEL, .19, .03)
    box((-.005, .695, 0), (4.39, .045, 1.71), HONEY, BRASS, .18, .01)
    for s in (-1, 1):
        wheel(-1.453, s)
        wheel(1.484, s)
        box((0., .408, .884 * s), (1.47, .102, .217), CREST, ENAMEL, .085, .036, 2)
        box((0., .416, .968 * s), (1.41, .045, .084), GOLD, BRASS, .03, .014, 2)
        for x in (-2.17, 2.17):
            box((x, .522, .531 * s), (.26, .228, .22), MILK, ENAMEL, .087, .046, 2)
        box((s * 2.197, .543, 0), (.174, .16, 1.68), MILK, ENAMEL, .077, .04, 3)
        box((s * 2.222, .546, 0), (.145, .046, 1.60), GOLD, BRASS, .066, .02, 2)
    with at((2.173, 0., 0.), turn(pi / 2)):
        panel((0., .889, .03), (.834, .50), .086, GOLD, BRASS)
        panel((0., .889, .081), (.78, .454), .064, NIGHT)
        for i in range(5):
            panel((0., .724 + .082 * i, .115), (.602 if i in (0, 4) else .70, .032), .019,
                  HONEY, BRASS, .014, 1)
        for s in (-1, 1):
            for r, z, tint in ((.17, .03, CREST), (.144, .08, HONEY), (.117, .11, PEARL)):
                drum((s * .578, 1.023, z), r, .069, tint, BRASS if tint == HONEY else ENAMEL,
                     .025, 16, FRONT)
            egg((s * .575, .767, .064), (.058, .054, .052), "ff792e", GLAZE, 10, 4)
        fleuron((0, 1.227, .084), .078, GOLD)
    # The little service ladder doors in the tail.
    with at((-2.17, 0., 0.), turn(-pi / 2)):
        for s in (-1, 1):
            egg((s * .633, .917, .04), (.067, .14, .072), BERRY, GLAZE, 10, 6)
            panel((s * .328, 1.717, .031), (.604, 1.597), .042, CAR, ENAMEL, .086, 3)
            trim((s * .328, 1.717, .052), (.602, 1.595), .087, .014, CREST, ENAMEL)
            panel((s * .326, 2.116, .061), (.484, .53), .041, GLASS)
            trim((s * .326, 2.116, .081), (.497, .541), .078, .023, GOLD)
            for offset, reach in ((-.131, .248), (-.061, .179)):
                x = s * .326 + offset
                pipe([(x, 2.283 - reach, .084), (x + reach * .47, 2.283, .084)],
                     .011, GLINT, GLAZE, 5)
            for y in (1.28, 1.72):
                panel((s * .633, y, .073), (.148, .082), .069, GOLD, BRASS, .027, 2)
            pipe([(s * .093, 1.533, .074), (s * .093, 1.533, .16), (s * .093, 1.757, .16),
                  (s * .093, 1.757, .074)], .023, HONEY, BRASS, 7)


def cab():
    # The leading edge of the driver cab slopes back to the visor.
    start = len(model.v)
    box((1.383, 1.857, -.017), (1.368, 1.235, 1.598), MILK, ENAMEL, .162, .12, 4)
    for p in model.v[start:]:
        p[:, 0] -= np.maximum(0., p[:, 1] - 1.455) * .339 * smooth(1.29, 1.86, p[:, 0])
    box((1.385, 1.391, -.017), (1.632, .19, 1.706), BODY, ENAMEL, .165, .062)
    box((1.355, 1.461, -.017), (1.65, .065, 1.718), GOLD, BRASS, .144, .02)
    box((1.24, 2.443, -.017), (1.162, .156, 1.77), BODY, ENAMEL, .178, .071, 4)
    box((1.218, 2.491, -.017), (1.175, .114, 1.69), CAR, ENAMEL, .161, .05, 4)
    for z in (-.49, -.25, -.01, .23, .47):
        egg((1.241, 2.542, z), (.402, .033, .043), CAR, ENAMEL, 10, 4, power=.73)
    # Windscreen with painted sky reflection and a split down the middle.
    with at((1.897, 1.943, -.017), turn(pi / 2, -.324)):
        panel((0., 0., .013), (1.397, .821), .084, CREST)
        panel((0., 0., .053), (1.337, .762), .074, GLASS)
        trim(Z * .083, (1.345, .772), .087, .015, HONEY)
        panel(Z * .103, (.053, .758), .026, MILK, corner=.02, n=2)
        for s in (-1., 1.):
            for x in (.0, .076):
                pipe([(s * .359 + x, -.041, .094), (s * .359 - .14 + x, .244, .094)],
                     .013, GLINT, GLAZE, 5)
            pipe([(s * .427, -.32, .113), (s * .104, -.148, .125)], .012, NIGHT, ENAMEL, 5)
    for s in (1, -1):
        with at((0, 0, -.017), scale=(1, 1, s)):
            ring = rounded(.789, .707, .098, 4)
            ring[:, 0] -= (ring[:, 1] + .1) * .30 * smooth(-.05, .33, ring[:, 0])
            tablet((1.356, 1.95, .798), ring * 1.10, .054, CREST, ENAMEL)
            tablet((1.356, 1.95, .823), ring, .043, GLASS, GLAZE)
            pipe(np.column_stack([ring * 1.026 + [1.356, 1.95], np.full(len(ring), .848)]),
                 .018, HONEY, BRASS, 6, loop=True, anchor=Z)
            for x in (1.126, 1.193):
                pipe([(x, 1.89, .846), (x + .135, 2.16, .846)], .014, GLINT, GLAZE, 6)
            panel((1.031, 1.246, .882), (.231, .084), .044, GOLD, BRASS, .024, 2)
            pipe([(1.853, 1.619, .70), (1.902, 1.67, .954), (1.88, 1.874, .965)],
                 .029, GOLD, BRASS, 7)
            egg((1.88, 1.89, .964), (.076, .15, .096), CREST, ENAMEL, 10, 6)
            egg((1.839, 1.895, .964), (.04, .122, .084), GLINT, GLAZE, 10, 6)


def crest(pos, size, rotation=I):
    with at(pos, rotation, size):
        egg(ZERO, (1.18, .619, .078), GOLD, BRASS, 28, 12)
        egg(Z * .031, (1.088, .544, .082), CREST, ENAMEL, 28, 12)
        # A little berry in a gilt cartouche. It repeats on the display cases.
        strawberry((0, -.056, .133), .342, turn(.1, 0., -.11), 14)
        for s in (-1, 1):
            with at(scale=(s, 1, 1)):
                trace = curve([(.315, -.132, .131), (.622, -.226, .129), (.877, -.108, .103),
                               (.83, .058, .113), (.697, .041, .137)], 4)
                pipe(trace, .022, HONEY, BRASS, 6)
                fleuron((.537, .139, .125), .142, HONEY)
                egg((.695, .047, .13), .051, HONEY, BRASS, 6, 3)


def canopy():
    # The fabric curves over the roof and drops into alternating scallops.
    left, right, count = -2.174, .748, 11
    span = (right - left) / count
    rim = [(-.85, 2.71), (-.837, 2.79), (-.73, 2.828), (.19, 2.852), (.548, 2.796),
           (.765, 2.685), (.981, 2.548), (1.113, 2.444), (1.115, 2.389)]
    for k in range(count):
        u = np.linspace(-1., 1., 9)
        rise = np.sqrt(np.maximum(0., 1. - u * u))
        x = left + (k + .5 + u * .5) * span
        fabric = []
        for z, y in rim:
            fabric.append(np.stack([x, y + .017 * rise, z + .011 * rise], -1))
        hem = np.stack([x, 2.36 - .113 * rise, 1.126 + .016 * rise], -1)
        fabric.append(hem)
        tint = MILK if k % 2 else "ec4b61"
        sheet(fabric, tint, CLOTH, close=False, flip=True)
        sheet(np.array(fabric) - [0., .013, .016], tint, CLOTH, close=False)
        pipe(hem, .014, "fff0c4" if k % 2 else "ff8c89", CREAM, 6, end=False)
    for x in (left, right):
        pipe([(x, y, z) for z, y in rim], .023, GOLD, BRASS)
        pipe([(x, 2.10, .708), (x, 2.41, 1.10)], .021, GOLD, BRASS)
        # Soft side panels close the gap under the curved lip.
        roof = [(.34, 2.65), (.66, 2.67), (.82, 2.59), (1.09, 2.416), (.34, 2.416)]
        with at((x, 2.53, .75), turn(pi / 2)):
            tablet(ZERO, np.array([[.75 - z, y - 2.53] for z, y in roof]), .031, BERRY, CLOTH, .015)
    # A crown on the roof so a high camera can spot the getaway van instantly.
    with at((CENTER, 2.817, -.056)):
        egg(ZERO, (.82, .091, .499), CREST, ENAMEL, 28, 10)
        hoop((0, .035, 0), (.76, 1, .473), .02, HONEY, BRASS, 36, 6)
        cream(ZERO, .355, .23, PEARL, 16, .07)
        strawberry((0, .365, 0), .274, turn(.22, -.07, -.16), 20)
        for s in (-1, 1):
            cream((s * .43, .049, 0), .17, .21, PEARL, 12, s * .36)
            dome((s * .417, .246, 0), .090, BERRY, 10)
            leaf((s * .49, .092, -.013), .289, turn(s * 1.23, -.3), LEAF, 6)


def coach():
    box((CENTER, 1.959, -.734), (2.908, 1.526, .206), CAR, ENAMEL, .095, .053)
    box((CENTER, 2.588, -.005), (2.938, .337, 1.64), MILK, ENAMEL, .124, .086)
    box((CENTER, 2.703, -.005), (2.998, .097, 1.73), CREST, ENAMEL, .138, .041)
    for x in (-2.092, .666):
        box((x, 1.936, -.016), (.203, 1.411, 1.58), CAR, ENAMEL, .092)
        box((x, 1.976, .741), (.213, 1.242, .137), MILK, ENAMEL, .062)
        box((x, 1.96, .801), (.053, 1.175, .034), GOLD, BRASS, .015, .009, 1)
    panel((CENTER, 1.927, -.613), (2.564, 1.068), .096, PINE)
    trim((CENTER, 1.926, -.552), (2.414, .917), .1, .018, GOLD)
    for x in (-1.646, CENTER, .218):
        pipe([(x, 2.43, .102), (x, 2.277, .102)], .015, GOLD, BRASS, 6)
        lathe((x, 2.237, .102), [(0, -.029), (.126, -.026), (.12, 0), (.064, .043), (.034, .084), (0, .086)],
              GOLD, BRASS, 12)
        egg((x, 2.192, .102), .066, BUTTER, GLAZE, 10, 4)
    box((CENTER, 1.332, .068), (2.92, .197, 1.768), CREST, ENAMEL, .08, .051)
    box((CENTER, 1.428, .683), (2.941, .106, .733), MILK, ENAMEL, .086, .038)
    box((CENTER, 1.422, .688), (2.957, .028, .742), GOLD, BRASS, .086, .011, 2)
    for x in (-1.816, .422):
        with at((x, 1.351, .8)):
            pipe(curve([(0, -.234, .02), (0, -.16, .097), (0, -.079, .126), (0, 0, .21)]),
                 .041, GOLD, BRASS, 6)
    crest((-.318, .975, .843), .445)
    for x in (-1.81, -1.614, .437, .58):
        fleuron((x, 1.166, .839), .05, MILK)
    with at((CENTER, 1.903, -.858), turn(pi)):
        panel(ZERO, (2.53, 1.013), .067, MILK)
        trim(Z * .061, (2.46, .948), .086, .019, GOLD)
        crest((0, 0., .062), .661)
        for x in (-1., 1.):
            fleuron((x, .06, .07), .115, BODY)
            fleuron((x - .064, -.15, .07), .049, GOLD)
    canopy()


def service():
    # A petite gateau and a stack of macarons on the counter.
    at_cake = np.array([-1.546, 1.484, .669])
    plate(at_cake, .30, "bee8e3", 20)
    with at(at_cake + Y * .036):
        drum((0, .121, 0.), .214, .222, BISCUIT, CRUMB, .022, 20)
        drum((0, .117, 0.), .216, .059, PEARL, CREAM, .018, 20)
        drip(.222, .236, "f87d90", .081, 6, 39, 42)
        cream((0, .233, 0), .135, .09, PEARL, 12)
        strawberry((0, .395, 0), .088, turn(-.47, -.35), 10, False)
    plate((.007, 1.484, .642), .325, MILK, 20)
    for i, (x, y, c) in enumerate(((-.129, 0., BLUSH), (.122, 0., ICE), (-.141, .116, BUTTER),
                                   (.136, .12, ROSE), (-.02, .226, BLUSH))):
        with at((x, 1.565 + y, .647), turn(.1 * i, .01, sin(i) * .094)):
            drum(ZERO, .113, .053, PEARL, CREAM, .011, 12)
            for s in (-1., 1.):
                egg((0, .03 * s, 0.), (.124, .032, .116), c, CREAM, 12, 4, power=.65)
    # Scalloped wrapping boxes, just visible in the shade behind the serving opening.
    for i, (x, y, c) in enumerate(((-1.594, 1.536, BLUSH), (-.926, 1.536, CAR), (-1.25, 1.754, PEARL),
                                   (-.296, 1.536, MILK), (.216, 1.536, BLUSH))):
        box((x, y, -.22), (.46, .208, .409), c, CREAM, .025, .012, 1)
        box((x, y + .084, -.22), (.479, .071, .421), mix(c, MILK, .26), CREAM, .018, .009, 1)
        box((x, y + .016, -.22), (.062, .223, .431), GOLD, BRASS, .011, .006, 1)


def cart():
    metalwork()
    cab()
    coach()
    service()
