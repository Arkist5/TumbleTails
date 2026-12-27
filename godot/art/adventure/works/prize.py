"""A brass-star prize box with six individually pivoted mitred sides."""
from jig import *  # noqa: F403


def pine(index):
    # The wood thickens toward the outside of each mitre. Keep a slight saw kerf.
    with at(rotation=FRONT):
        rectangle(ZERO, [(1.054, 1.054, .046, .529), (1.082, 1.082, .041, .543),
                         (1.351, 1.351, .053, .678), (1.402, 1.402, .066, .705),
                         (1.363, 1.363, .063, .709), (1.32, 1.32, .053, .713),
                         (1.121, 1.121, .048, .713), (1.016, 1.016, .061, .696),
                         (.969, .969, .079, .664), (.943, .943, .061, .622)],
                  [CHERRY, PECAN, WALNUT, PECAN, HONEY, OAT, HONEY, MAPLE, CHERRY, WALNUT], PAINT, 3)
    for k, tone in enumerate((MAPLE, HONEY, "d27a35", "bf6133")):
        with at([.235 * (k - 1.5), .0, .633]):
            with at(rotation=FRONT):
                rectangle(ZERO, [(.232, .943, .024, -.021), (.231, .945, .023, .004),
                                 (.215, .926, .017, .015), (.201, .911, .014, .015)],
                          [WALNUT, CHERRY, tone, tone], PAINT, 1, bottom=False)
            for j, y in enumerate((-.266, .198)):
                x = (.064 if j else -.063) * sin(k + .786 * index + 1.)
                with at([x, y, .018], turn(roll=.026 * sin(2.132 * k))):
                    face(ZERO, [[-.003, -.14], [-.018, .01], [.002, .143], [.006, -.014]],
                         mix(tone, PECAN, .431), PAINT)
    for side in range(4):
        with at(rotation=turn(roll=side * pi / 2)):
            # Four sunk brass screws and a small cut glint along the moulding.
            with at([.604, .604, .715], scale=[1., 1., .73]):
                screw(ZERO, .068, tilt=(-.63 if side % 2 else .731), n=11)
            inlay([.0, .658, .716], (.817, .013), "f3bb6b", PAINT, .005)
            inlay([.0, .552, .715], (.621, .018), "bc6a30", PAINT, .006)
    # Mark the backs so even the debris has a finished interior.
    with at(Z * .525, turn(pi)):
        for s in (-1., .0, 1.):
            inlay([.247 * s, .0, .0], (.012, .948), WALNUT, PAINT)
        for x in (-.451, .451):
            for y in (-.452, .452):
                rim([x, y, .0], .032, EBONY, PAINT, 8)


def ribbons():
    for sign in (-1., 1.):
        # Purple bindings cross beneath the star. The cream stitching echoes the stage.
        with at(Z * (.662 + sign * .006), turn(roll=sign * pi / 4)):
            outline = np.array([[.0, -.7], [.122, -.572], [.122, .572], [.0, .7],
                                [-.122, .572], [-.122, -.572]])
            tablet(ZERO, outline, .038, PLUM, PAINT, .125)
            face(Z * .022, outline * [.831, .879], IRIS, PAINT)
            for side in (-1., 1.):
                for i in range(3):
                    y = side * (.291 + i * .089)
                    for edge in (-.074, .074):
                        inlay([edge, y, .026], (.013, .061), "d395e7", PAINT, .005)


def medal():
    # A softly cut five-point star. The faceted gold crown catches the light when tossed.
    base = points(5, .424, .538)
    tablet(Z * .688, base, .037, PLUM, PAINT, .079)
    face(Z * .709, base * .919, VIOLET, PAINT)
    tip = points(5, .396, .538)
    outline = np.stack([.906 * tip + .094 * np.roll(tip, 1, 0),
                        .906 * tip + .094 * np.roll(tip, -1, 0)], 1).reshape(-1, 2)[::-1]
    rings, shades = [], []
    for scale, z, top, below in ((.982, .693, BRONZE, UMBER), (1., .71, GOLD, COPPER),
                                 (.844, .721, CREAM, GOLD), (.697, .723, LIME, GOLD),
                                 (.0, HALF, "ffde38", "ffde38")):
        rings.append(np.column_stack([outline * scale, np.full(len(outline), z)]))
        shades.append(mix(below, top, np.clip(.48 + outline[:, 1] * 1.7, .0, 1.)))
    sheet(rings, np.array(shades), METAL)


def panel(index):
    with at(rotation=WALLS[index]):
        pine(index)
        ribbons()
        medal()


def draw(key):
    if key == "crate":
        for index in range(len(WALLS)):
            panel(index)
    else:
        panel(int(key[-1]) - 1)
