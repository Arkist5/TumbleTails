"""The morning round: fruit, flowers, a drinking fountain and a delivery scooter."""
from signs import *  # noqa: F403
from rooftops import animal, flowers


def barrow(flowers_only):
    color, pinstripe = (VIRIDIAN, SALMON) if flowers_only else (ROUGE, BERRY)
    tile((0., .869, .0), (3.691, .861, 1.61), color)
    for y, w, d in ((.549, 3.799, 1.72), (1.179, 3.91, 1.78)):
        tile((0., y, .0), (w, .145, d), BUFF)
    for x in (-1.414, 1.415):
        wheel((x, .488, -.847), .507, .113, IRON, STONE, 12)
        wheel((x, .488, -.914), .369, .061, BUFF, STONE, 10)
        with at((x, .488, .883)):
            hoop(ZERO, .453, .071, IRON, STONE, 13, 5, FRONT)
            for a in angles(4):
                beam(ZERO, (.447 * cos(a), .447 * sin(a), .0), .056, GOLD)
            wheel(ZERO, .124, .23, BRONZE, STONE, 7)
    for s in (-1., 1.):
        for x in (-1.653, 1.653):
            beam((x, 1.191, s * .576), (x, 3.61, s * .576), .111, TEAK)
        with at((0., 3.653, .0), turn(pi if s < 0 else 0.)):
            awning(ZERO, 4.38, 1.241, pinstripe, 7)
    tile(Y * 3.656, (4.516, .076, .125), GOLD)
    for x in (-2.17, 2.17):
        tuft((x, 3.666, .0), .139, HONEY)
    with at((.0, 2.826, 1.229)):
        disk(ZERO, .553, GOLD, SHINE, 12)
        disk(Z * .021, .48, color, STONE, 12)
        icon(1 if not flowers_only else 0, Z * .039, .53)
    if flowers_only:
        for i, x in enumerate((-1.127, .0, 1.127)):
            flowers((x, 1.224, -.124 if i % 2 else .0), 1.04, (HONEY, BERRY, LAVENDER)[i])
    else:
        for i, x in enumerate((-1.127, .0, 1.127)):
            with at((x, 1.346, .134), turn(.0, .183)):
                tile(ZERO, (1.011, .192, 1.061), TEAK)
                tile((.0, .115, .478), (1.028, .193, .093), BISQUE)
                for j in range(3):
                    for k in range(2):
                        tuft(((j - 1) * .29, .229 + j * .034, .235 - k * .451), .182,
                             (BERRY, GOLD, CHART)[i], 6, 3)
        for s in (-1., 1.):
            beam((2.778, .997, s * .449), (1.716, .662, s * .449), .116, TEAK)
    animal((-2.822 if flowers_only else 2.743, .0, .319), 1.384, flowers_only,
           "ffbe75" if flowers_only else "ad7958", pinstripe, .337 if flowers_only else -.498)


def fountain():
    """A stone lily, with six arcs of turquoise water landing inside its bowl."""
    pewter = "639998"
    lathe(ZERO, [(.0, .0), (2.17, .0), (2.286, .195), (2.073, .293),
                 (2.064, .617), (2.226, .683), (2.216, .844), (1.913, .834),
                 (1.805, .578), (1.479, .344), (.0, .328)],
          [BUFF, BISQUE, BUFF, BONE, pewter, BUFF, BONE, BONE, LAGOON, LAGOON, LAGOON], STONE, 24)
    wheel(Y * .717, 2.006, .032, CYAN, GLASS, 26, I)
    lathe(ZERO, [(.681, .271), (.569, .879), (.277, .923), (.206, 1.334),
                 (.327, 1.622), (.731, 1.671), (1.057, 1.918), (1.116, 2.098), (1.0, 2.221), (.0, 2.119)],
          [LAGOON, pewter, BONE, pewter, BUFF, LAGOON, pewter, BONE, GOLD, CYAN], STONE, 18)
    wheel(Y * 2.197, 1.023, .046, CYAN, GLASS, 22, I)
    for a in angles(6, .168):
        u = np.linspace(.0, 1., 8)
        p = (1.02 + u * .52)[:, None] * radial(a) + (2.172 + .366 * u - 1.841 * u**2)[:, None] * Y
        pipe(p, np.linspace(.071, .054, len(p)), "a3effb", GLASS, 6)
        tuft(p[-1], (.26, .112, .193), MILK, 7, 3)
        with at(rotation=turn(a)):
            tuft((0., 2.267, .362), (.26, .327, .306), GOLD, 8, 4)
    tuft((0., 2.916, .0), (.472, .564, .472), GOLD, 10, 6)
    tuft((0., 3.594, .0), (.193, .302, .197), GOLD, 8, 5)
    hoop(Y * 3.017, .627, .057, GOLD, SHINE, 18, 6, turn(roll=.391))


def delivery():
    """A little vermilion scooter with the first cake boxes on its luggage rack."""
    for x in (-1.176, 1.054):
        with at((x, .49, .0)):
            wheel(ZERO, .491, .292, NIGHT, STONE, 16)
            for s in (-1., 1.):
                wheel(Z * .167 * s, .321, .062, BONE, STONE, 12)
                wheel(Z * .221 * s, .179, .101, GOLD, SHINE, 10)
            u = np.linspace(-1.22, 1.194, 11)
            p = np.column_stack([.541 * np.sin(u), .541 * np.cos(u), u * .0])
            pipe(p, .095, BERRY, SHINE, 7, anchor=Z, narrow=2.399)
    tile((-.117, .597, .0), (1.791, .166, .787), BERRY, underside=True)
    tuft((-.806, .837, .0), (.807, .514, .536), ROUGE, 11, 5)
    tuft((-.577, 1.347, .0), (.651, .123, .438), TEAK, 11, 5)
    beam((.726, .636, .0), (.959, 1.886, .0), .312, BERRY, .871)
    beam((.799, 1.777, -.69), (.799, 1.777, .69), .137, TEAK)
    tuft((.907, 1.832, .0), (.283, .252, .259), BERRY)
    wheel((1.198, 1.835, .0), .201, .14, HONEY, WARM, 12, ACROSS)
    for s in (-1., 1.):
        beam((.855, 1.799, .454 * s), (.978, 2.246, .689 * s), .057, GOLD)
        tuft((.986, 2.231, .691 * s), (.059, .157, .154), BONE, 7, 4)
    tile((-1.567, 1.219, .0), (1.692, .111, 1.25), TEAK)
    for i, (w, z, color, ribbon) in enumerate(((1.277, .004, BONE, LAGOON), (1.113, -.068, SALMON, HONEY))):
        with at((-1.623, 1.541 + .515 * i, z), turn(i * .193)):
            tile(ZERO, (w, .516, w), color)
            tile(Y * .159, (w + .081, .138, w + .081), mix(color, BONE, .38))
            tile(Y * .011, (.167, .527, w + .094), ribbon)
    animal((.006, 1.031, .0), 1.163, False, "bb633d", MINT, 1.179)


def deliveries(index):
    x, z, yaw = [(-4.736, -21.116, -.346), (-1.729, -34.94, .0),
                 (-7.137, -21.61, .222), (.481, -35.474, -.377)][index]
    with at((x, BASE, z), turn(yaw)):
        if index == 1:
            fountain()
        elif index == 3:
            delivery()
        else:
            barrow(index == 2)
