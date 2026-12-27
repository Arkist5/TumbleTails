"""Loft the keel, clinker strakes, wales and brass portholes, then close the transom."""
from dock import *  # noqa: F403
from islander import TILLER

BOTTOM = -5.686


def sheer(x):
    """Gentle sweep to the waterline, independent of the steeper walking ramps."""
    return -.431 + .832 * smooth(-7.53, -12.7, x) + .761 * smooth(7.04, 12.41, x)


def skin(x, y, out=.0):
    """Point on the starboard side. x is measured at the deck station above."""
    top = height(x) - .071
    t = np.clip((top - y) / (top - BOTTOM), .0, 1.)
    # Tuck each end back over the keel. Leave some wood round the keelson at full draft.
    overhang = 3.419 * smooth(-7.21, STERN, x) - 3.717 * smooth(5.03, BOW, x)
    u = x + overhang * t**1.69
    w = .184 + (width(x) - .184) * (1. - t**2.813)**.624
    w += .056 * np.sin(4.784 * t) * (1. - t)
    return np.stack(np.broadcast_arrays(u, y, w + out), -1)


def belts(x):
    """Two upper cloth colours, broad ink-blue strake, five courses of warm walnut,
    a narrow ochre boot stripe near the waves and the copper painted underside.
    """
    a = height(x) - .071
    q = sheer(x)
    b = q - 1.671
    return [(a, "7d322e"), (q + .074, "972a31"),
            (q - .156, "123b56"), (q - .656, "123852"), (q - 1.115, "193f5a"),
            (b, "20314b"), (b - .424, "9e4c27"), (b - .848, "8a3824"),
            (b - 1.282, "ad5127"), (b - 1.677, "893323"),
            (-3.976 + .452 * (q + .431), "946037"), (-4.317 + .237 * (q + .431), "9d3431"),
            (-4.717 + .157 * (q + .431), "9f3033"), (-5.086 + .142 * (q + .431), "932830"),
            (-5.416 + .101 * (q + .431), "882334"), (-5.601 + .038 * q, "79232e"),
            (np.full_like(x, BOTTOM), "592335")]


def planking():
    x = stations(step=.649)
    guides = belts(x)
    for i, ((high, _), (low, paint)) in enumerate(zip(guides[:-1], guides[1:])):
        # Shared edges with tiny rolled shoulders give each plank its own highlight.
        fraction = np.array([.0, .116, .778, .906, 1.])
        shoulder = np.array([.0, .012, .021, .019, .0]) * (1. if i < 13 else .637)
        p = np.stack([skin(x, high + (low - high) * t, d) for t, d in zip(fraction, shoulder)])
        wear = noise(p, [.762, 4.563, .879], i + 645)
        tone = np.array([.611, .976, 1., .965, .657])[:, None] + .079 * wear
        sheet(p, colour(paint) * tone[..., None], OAK, close=False, flip=True)
    # Close the slope from the last strake to the centerline of the keel.
    lower = skin(x, np.full_like(x, BOTTOM))
    sheet([lower, lower * [1., 1., .0]], EBONY, OAK, close=False, flip=True)


def stem(stern):
    """Close one end and tie it into the curved solid timber carrying the rudder or hound."""
    station = STERN if stern else BOW
    levels = [y for y, _ in belts(station)]
    path = []
    for i, (a, b) in enumerate(zip(levels, levels[1:])):
        for u, d in zip((.0, .116, .778, .906), (.0, .012, .021, .019)):
            path.append(skin(station, a + u * (b - a), d if i < 13 else .637 * d))
    path.append(skin(station, BOTTOM))
    edge = np.array(path)
    t = (edge[0, 1] - edge[:, 1]) / (edge[0, 1] - BOTTOM)
    # A narrow apron arches out beyond the skin at the bow.
    if stern:
        end = np.minimum(edge[:, 0] - .076, -14.893 + 2.897 * smooth(.613, 1., t))
        profile = "582734"
    else:
        end = edge[:, 0] + 1.157 * (1. - t**3.21) * (.614 + .349 * np.sin(pi * t))
        profile = "844332"
    outer = np.stack([end, edge[:, 1], np.full_like(t, .138)], -1)
    sheet([edge, outer], profile, OAK, close=False, flip=stern)
    sheet([outer, outer * [1., 1., .0]], profile, OAK, close=False, flip=stern)
    # Closing the top here also covers the gap when the high prow is cut away.
    q = np.stack([edge[0], outer[0]])
    sheet([q, q * [1., 1., .0]], WALNUT, OAK, close=False, flip=stern)
    # Keep the post's broad faces in the side elevation and the spine in the centre.
    return outer * [1., 1., .0]


def spine(heel, knee):
    # The run tapers smoothly to straight grain beneath the cabin and the forecastle.
    def simplify(p):
        return np.vstack([p[:-1:4], p[-1]])

    profile = np.vstack([simplify(heel), simplify(knee)[::-1]])
    sweep(profile, .372, .499, EBONY, OAK, .042, Z)
    sweep(profile[8:], .394, .252, "bc6534", GILT, .053, Z)
    # Bronze straps tying the steering post to the stern.
    for y in (-2.68, -3.672):
        beam((-15.144, y, .0), (-14.061, y, .0), .182, .432, WALNUT, OAK)
        cap((-15.095, y, .0), .201, .233, BRASS, GILT, 14, I)
    for y in (-1.436, -1.061):
        p = sample(knee, np.array([(.779 - y) / 7.489]))[0]
        cap(p, .282, .131, BRASS, GILT, 13, I)


def wales():
    """Longitudinal guard timbers, a stripe of green lacquer and an edge of gold leaf."""
    x = np.r_[stations(STERN, -8., .389)[:-1], np.arange(-8., 8., 1.), stations(8., BOW, .394)]
    y = sheer(x)
    for dy, depth, h, out, paint, kind in (
            (.071, .091, .169, .045, TURQUOISE, OAK),
            (.156, .126, .067, .062, GOLD, GILT),
            (-.072, .124, .092, .062, LIGHT, GILT),
            (-1.642, .196, .217, .036, EBONY, OAK),
            (-1.604, .105, .084, .112, GOLD, GILT),
            (-1.819, .12, .071, .051, BRASS, GILT),
            (-2.757, .117, .074, .065, MAPLE, OAK)):
        sweep(skin(x, y + dy, out), depth, h, paint, kind, min(h * .351, .03))
    sweep(edge(x, -.127, .027), .226, .229, WALNUT, OAK, .041)
    sweep(edge(x, -.067, .117), .094, .097, GOLD, GILT, .02)


def port(x, lit):
    """A sealed porthole with a rolled brass rim and blue glass."""
    c = sheer(x) - .836

    def projection(p):
        return skin(x + p[:, 0], c + p[:, 1], p[:, 2])

    with relief(projection):
        cap((.0, .0, .052), .616, .085, EBONY, OAK, 24)
        lathe(ZERO, [(.585, .081), (.597, .108), (.569, .141), (.446, .148), (.418, .171),
                     (.378, .182), (.343, .157), (.341, .132)],
              [BRASS, GOLD, GOLD, BRASS, LIGHT, LIGHT, BRASS, SHADOW], GILT, 24, FRONT)
        a = angles(24)
        disk = np.column_stack([.354 * np.sin(a), .354 * np.cos(a), np.full_like(a, .149)])
        base = mix("11243e", "157e88" if not lit else "288d94", smooth(.168, -.316, disk[:, 1]))
        sheet([disk, np.broadcast_to(Z * .172, disk.shape)], [base, np.tile(rgb("224867"), (len(a), 1))],
              GLASS, flip=True)
        for a0 in angles(8, .233):
            p = np.array([.496 * sin(a0), .496 * cos(a0), .156])
            egg(p, (.038, .038, .02), LIGHT, GILT, 6, 3)
        # A glint caught in the curved glass.
        u = np.linspace(.213, 1.164, 8)
        pipe(np.column_stack([-.281 * np.sin(u), .277 * np.cos(u), np.full_like(u, .17)]),
             np.linspace(.027, .012, 8), ICE, GLASS, 5)
        rim((-.268, .018, .178), .023, IVORY, GLASS, 6)
        cap((.0, .593, .123), .074, .261, GOLD, GILT, 9, ACROSS)


def rosette(x):
    """Pierced brass lozenge between neighbouring windows."""
    y = sheer(x) - .836
    with relief(lambda p: skin(x + p[:, 0], y + p[:, 1], p[:, 2])):
        tablet(Z * .047, points(4, .417, .354) * [1.344, .876], .076, GOLD, GILT)
        tablet(Z * .092, points(4, .277, .467) * [1.347, .899], .043, BRASS, GILT)
        cap(Z * .123, .111, .042, OCEAN, GLASS, 11)
        for s in (-1., 1.):
            rim((s * .669, .0, .063), .049, LIGHT, GILT, 7)
            rim((s * .8, .0, .053), .025, GOLD, GILT, 6)


def hull():
    import gallery
    for sign in (-1., 1.):
        with at(scale=(1., 1., sign)):
            planking()
            heel, knee = stem(True), stem(False)
            wales()
            centers = np.linspace(-9.3, 9.3, 7)
            for i, x in enumerate(centers):
                port(x, i % 3 == 0)
            for x in .5 * (centers[1:] + centers[:-1]):
                rosette(x)
            anchor()
            trail_boards()
    spine(heel, knee)
    for x in (STERN, BOW):
        box((x, height(x) - .082, .0), (.255, .187, 2. * width(x) + .149), WALNUT, OAK, .033, n=2)
    gallery.stern()


def rudder():
    with at(TILLER):
        blade = [(.0, .114), (-.539, .0), (-.742, -.467), (-.824, -2.829),
                 (-.717, -3.124), (.186, -3.126), (.181, -.349)]
        tablet(ZERO, blade, .334, "692830", OAK, .087)
        lathe(ZERO, [(.0, -3.177), (.138, -3.15), (.137, .587), (.0, .587)],
              IRON, OAK, 12)
        for s in (-1., 1.):
            with at(scale=(1., 1., s)):
                tablet(Z * .165, np.array(blade) * [.89, .899] + [-.043, -.196], .05, RED, OAK)
                for y in (-.473, -1.49, -2.78):
                    beam((.152, y, .214), (-.77, y, .214), .122, .075, BRASS, GILT, .013)
                    for x in (-.626, -.281):
                        rim((x, y, .253), .033, LIGHT, GILT, 7)
        for y in (-.517, -1.543, -2.787):
            cap((.0, y, .0), .213, .144, GOLD, GILT, 13, I)


def anchor():
    """The two bower anchors are secured to the outside of the hull, clear of the foredeck."""
    with relief(lambda p: skin(11.39 + p[:, 0], -.886 + p[:, 1], p[:, 2])):
        with at(Z * .251, turn(roll=.274)):
            cap((.0, .917, -.13), .285, .146, WALNUT, OAK, 14)
            cap((.0, .917, -.051), .176, .216, BRASS, GILT, 11)
            hoop((.0, .818, .027), .204, .067, GOLD, GILT, 14, 6, FRONT)
            rod((.0, -.914, .0), (.0, .649, .0), .119, IRON, GILT, 11, .033)
            for y in (-.614, .477):
                cap(Y * y, .155, .074, BRASS, GILT, 10, I)
            beam((-.833, .393, .0), (.833, .393, .0), .182, .293, WALNUT, OAK)
            lash((.0, .038, .0), .128, .29, 4, HEMP, n=12, sides=5)
            arc = np.linspace(-1.327, 1.327, 17)
            p = np.column_stack([.867 * np.sin(arc), -.063 - .817 * np.cos(arc), .0 * arc])
            pipe(p, .103 + .023 * np.cos(arc), IRON, GILT, 8, anchor=Z)
            cap((.0, -.846, .083), .156, .148, GOLD, GILT, 11)
            for s in (-1., 1.):
                with at(scale=(s, 1., 1.)):
                    cap((.71, .393, .0), .174, .091, GOLD, GILT, 10, ACROSS)
                    # Sharply swept flukes, with a brass edge to catch the sun.
                    fluke = np.array([[.579, -.141], [.957, .169], [1.067, -.38], [.84, -.414]])
                    tablet(ZERO, fluke, .184, "27344a", GILT)
                    face(Z * .1, [[.623, -.159], [.936, .091], [.882, -.197]], GOLD, GILT)
                    cap((.619, .393, -.138), .175, .125, BRASS, GILT, 9)
        with at((-.264, 1.061, .424), turn(roll=.16)):
            # Rope tightly belayed over the horse of the anchor.
            p = soften([(-.264, .19, -.328), (-.211, .083, -.119),
                        (-.058, -.133, -.023), (.173, -.101, -.062), (.247, .103, -.391)])
            braid(p, .068, LINEN, 9, .249)


def trail_boards():
    """A curling pair of gilt boards continues the figurehead's collar down the bow."""
    with relief(lambda p: skin(13.331 + p[:, 0], -.462 + p[:, 1], p[:, 2])):
        for path, thickness, color in (
                ([(-.966, -.51), (-.833, -.283), (-.647, -.343), (-.67, -.512), (-.906, -.552),
                  (-1.061, -.367), (-.896, -.067), (-.468, .057), (-.078, .128),
                  (.187, .416), (.569, .404), (.757, .137), (.724, -.187)], .078, GOLD),
                ([(-.642, -.739), (-.272, -.535), (-.019, -.132), (.234, -.094),
                  (.34, -.311), (.207, -.421), (.126, -.307)], .053, LIGHT),
                ([(.618, -.114), (.764, -.37), (.638, -.802), (.158, -.941),
                  (-.146, -.735), (-.049, -.55), (.121, -.688)], .066, GOLD)):
            p = soften([(x, y, .113) for x, y in path], 3)
            r = thickness * (.437 + .63 * np.sin(np.linspace(.0, pi, len(p))))
            pipe(p, r, color, GILT, 7, anchor=Z)
        for x, y, r in ((-.429, .337, .094), (-.318, -.168, .081), (.399, .16, .133), (.413, -.643, .084)):
            tablet((x, y, .079), points(4, r), .067, LIGHT, GILT)
    p = soften([(14.261, .37, 1.227), (14.498, .316, .949), (14.881, .094, .584),
                (14.991, -.172, .383), (14.791, -.612, .336)], 4)
    pipe(p, .137, BRASS, GILT, 8, anchor=Y)
    pipe(p + Z * .109, .052, LIGHT, GILT, 6, anchor=Y)
    cap(p[-1] + Z * .082, .164, .174, GOLD, GILT, 13)
    cap(p[-1] + Z * .177, .094, .049, OCEAN, GLASS, 11)
