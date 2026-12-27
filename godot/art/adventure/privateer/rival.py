"""Dreadfin, a fast, deep-bellied shark corsair for the broadside in Sharkbait Bay.
Three draws at a distance. The keel has the same waterline as the Islander.
"""
from foundry import *  # noqa: F403

PITCH, PLUM, INKWOOD = "0f1022", "362037", "201329"
CLARET, CRIMSON, ROUGE = "861737", "b61c3c", "e03645"
RUBY, DUSK, SUN = "ef4246", "481630", "ffc965"
ASH, IVORY_BONE, TARNISH = "35334d", "ffedc1", "bf723e"
FIRE = "ffac49"
BROAD = (-7.6, -3.8, .0, 3.8, 7.6)
PORT_Y = .413
AMIDSHIPS = 4.286
OUTLET = 5.046
RUN = np.array([
    [-15.2, 2.833, 1.325], [-14.26, 3.798, 1.287], [-11.06, 4.229, .957],
    [-9.177, 4.296, .326], [-8.692, AMIDSHIPS, .0], [8.692, AMIDSHIPS, .0],
    [9.959, 4.031, .11], [11.443, 3.487, .273], [12.739, 2.217, .316],
    [13.736, .996, .048], [14.585, .257, -.294],
])
XMIN, XMAX = RUN[[0, -1], 0]
DRAFT = -5.53


def gunwale(x, y=.0, z=.0):
    up = np.interp(x, RUN[:, 0], RUN[:, 2])
    out = np.interp(x, RUN[:, 0], RUN[:, 1])
    return np.stack(np.broadcast_arrays(x, up + y, out + z), -1)


def plank(x, height, offset=.0):
    keel = gunwale(x)
    t = np.clip(-height / (keel[..., 1] - DRAFT), .0, 1.)
    shift = 2.84 * smooth(-8.12, XMIN, x) - 3.29 * smooth(8.694, XMAX, x)
    x1 = x + shift * t ** 1.447
    z = .126 + (keel[..., 2] - .126) * (1. - t ** 2.383) ** .655
    return np.stack(np.broadcast_arrays(x1, keel[..., 1] + height, z + offset), -1)


def strakes(x):
    # Crimson broadside with a black gun deck. The plum hull curves into a tarred keel.
    seams = np.array([.0, -.234, -.41, -1.238, -1.822, -2.413, -2.877, -3.266, -3.581])
    colors = (RIBBON, CRIMSON, CLARET, DUSK, INKWOOD, PITCH, PLUM, CLARET, DUSK, PLUM, INKWOOD, PITCH)
    p = [plank(x, t) for t in seams]
    low = DRAFT - gunwale(x)[:, 1]
    for t in (.626, .848, 1.):
        p.append(plank(x, seams[-1] + t * (low - seams[-1])))
    sheet(p, np.array([rgb(c) for c in colors])[:, None], VILLAIN, close=False, flip=True)
    mid = np.stack([np.array(p)[:, i] for i in (0, -1)])
    # Close each end. The straight run below the last plank closes to centreline.
    for side, row in enumerate(mid):
        sheet([row, row * [1., 1., .0]], PLUM, VILLAIN, close=False, flip=side == 0)
    sheet([p[-1], p[-1] * [1., 1., .0]], PITCH, VILLAIN, close=False, flip=True)
    for y, w, h, paint in ((-.107, .143, .159, GOLD), (-.341, .116, .141, INKWOOD),
                            (-1.409, .202, .243, PITCH), (-1.394, .253, .069, TARNISH),
                            (-2.437, .161, .107, BRASS), (-2.557, .14, .06, SUN)):
        center = plank(x, y, .036)
        if y == -1.394 and paint == TARNISH:
            center += .065 * Z
        sweep(center, w, h, paint, VILLAIN, corner=.021)
    # Broadside heraldry. Teeth and curved red fields between the stations.
    for i, x0 in enumerate(np.arange(-8.55, 8.551, .95)):
        depth = .681 if not i % 2 else .843
        with at((x0, -.374, .0)):
            def side(q):
                return plank(q[:, 0] + x0, q[:, 1] - .374, q[:, 2] + .074) - [x0, -.374, .0]
            with relief(side):
                face(ZERO, [(-.473, .0), (.0, -depth), (.473, .0)], PITCH, VILLAIN)
                face(Z * .017, [(-.163, .0), (.0, -.493), (.163, .0)], TARNISH, VILLAIN)
    for x0 in BROAD:
        p0 = plank(x0, -1.989, .046)
        with at(p0, turn(pitch=.297)):
            rim(ZERO, .334, TAR, VILLAIN, 11)
            hoop(ZERO, .319, .055, BRASS, VILLAIN, 12, 5, FRONT)
            rim(Z * .031, .221, PLUM, VILLAIN, 12)
            p = np.array([[-.237, .051, .048], [-.178, .16, .048], [-.059, .21, .048]])
            pipe(p, .023, TARNISH, VILLAIN, 5)


def railings():
    xs = np.array([-14.826, -13.274, -11.064, -9.518, -8.692, 8.692, 9.959, 11.443, 12.739])
    p = np.stack([gunwale(xs, -.057, -.017), gunwale(xs, 1.114, .0),
                  gunwale(xs, 1.114, -.196), gunwale(xs, -.057, -.196)])
    sheet(p, np.array([rgb(c) for c in (PITCH, PLUM, CLARET, INKWOOD)])[:, None],
          VILLAIN, close=False)
    for h, r, tint in ((.063, .121, PLUM), (1.084, .123, CRIMSON), (1.168, .09, SUN)):
        sweep(gunwale(xs, h, -.031), .206, r, tint, VILLAIN, .029)
    xs = np.r_[xs[:3], np.linspace(-9.5, 9.5, 6), xs[-2:]]
    for x in xs:
        p = gunwale(x, .0, -.017)
        seat(p, p + 1.212 * Y, .143, INK, VILLAIN, 7)
        seat(p + 1.153 * Y, p + 1.307 * Y, .171, TARNISH, VILLAIN, 7)
        with at(p + Y * .649 + Z * .157):
            face(ZERO, points(4, .371) * [.565, 1.], SUN, VILLAIN)
            rim(.018 * Z, .061, CRIMSON, VILLAIN, 6)
    for x in BROAD:
        with at((x, PORT_Y, AMIDSHIPS)):
            box((.0, .0, .037), (1.689, 1.249, .117), CLARET, VILLAIN, .076, n=1)
            face(Z * .101, rounded(1.364, 1.038, .173, 2), TAR, VILLAIN)
            lathe(ZERO, [(.488, .081), (.461, .231), (.339, .517), (.356, .608),
                         (.408, .643), (.398, .714), (.344, OUTLET - AMIDSHIPS),
                         (.256, OUTLET - AMIDSHIPS), (.239, .68), (.213, .347), (.0, .328)],
                  [VELVET, PLUM, ASH, IRON, BRASS, GOLD, SUN, TARNISH, PITCH, INK, TAR],
                  VILLAIN, 12, FRONT)
            hoop(Z * .251, .435, .039, TARNISH, VILLAIN, 12, 5, FRONT)
            for sign in (-1., 1.):
                rim((.761 * sign, .381, .111), .057, LIGHT, VILLAIN, 6)
            # The matching breech and truck are visible from high on the waves.
            box((.0, -.242, -.625), (.986, .315, 1.342), SEPIA, VILLAIN, .096, n=1)
            lathe(ZERO, [(.0, -1.219), (.179, -1.214), (.338, -.996),
                         (.377, -.656), (.423, -.142)],
                  [BRASS, TARNISH, ASH, PITCH, PLUM], VILLAIN, 9, FRONT)
            seat((.0, .0, -.963), (.0, .0, -.869), .361, BRASS, VILLAIN, 9)


def tower(bright):
    """An angular firelit stern gallery in three parts, with tall mullions and finials."""
    if not bright:
        box((-12.73, 2.291, .0), (4.54, 2.522, 7.241), INKWOOD, VILLAIN, .289, n=1)
        for y, x, w, d, paint in ((1.793, -12.73, 5.09, 7.777, CLARET),
                                 (1.932, -12.73, 5.171, 7.892, TARNISH),
                                 (3.587, -12.73, 5.118, 7.978, PLUM),
                                 (3.76, -12.73, 5.197, 7.897, GOLD),
                                 (3.927, -12.73, 4.916, 7.636, CRIMSON)):
            box((x, y, .0), (w, .221, d), paint, VILLAIN, .107, n=1)
        # High lacquered ridge roof with an axial gold cap.
        profile = []
        for x, z, y in ((4.962, 7.582, 3.989), (4.327, 6.932, 4.231),
                        (3.245, 5.466, 4.628), (2.613, 4.827, 4.853), (2.484, 4.647, 5.002)):
            q = rounded(x, z, .256, 1)
            profile.append(np.column_stack([q[:, 0] - 12.73, np.zeros(len(q)) + y, q[:, 1]]))
        shade = [PITCH, PLUM, INK, PLUM, INK]
        sheet(np.array(profile), np.array([rgb(c) for c in shade])[:, None], VILLAIN)
        box((-12.73, 4.955, .0), (2.704, .096, 4.853), TARNISH, VILLAIN, .047, n=1)
    for pos, angle, n in (((-12.73, 2.022, 3.703), 0., 4), ((-12.73, 2.022, -3.703), pi, 4),
                          ((-15.097, 2.022, .0), -.5 * pi, 6), ((-10.363, 2.022, .0), .5 * pi, 6)):
        with at(pos, turn(angle)):
            for i in range(n):
                x = ((n - 1) * .5 - i) * 1.101
                with at(X * x):
                    if bright:
                        shape = arch(.938, 1.389, .361, 7)
                        face(ZERO, shape, (FIRE, "ffa94d", "f37738")[i % 3], EMBER)
                    else:
                        shape = arch(.952, 1.392, .365, 7)
                        p = np.column_stack([shape, np.ones(len(shape)) * .041])
                        pipe(p, .052, TARNISH, VILLAIN, 5, loop=True)
                        seat((.0, .0, .03), (.0, 1.351, .03), .045, PLUM, VILLAIN, 5)
                        seat((-.484, .883, .04), (.484, .883, .04), .044, INKWOOD, VILLAIN, 5)
                        seat((.551, -.086, .041), (.551, 1.673, .041), .097, CLARET, VILLAIN, 6)
            if not bright:
                seat((-.55 * n, -.086, .041), (-.55 * n, 1.673, .041), .094, CLARET, VILLAIN, 6)
    for s in (-1., 1.):
        for x in (-14.986, -10.491):
            lantern((x, 4.037, s * 3.413), 1.09, bright)
        lantern((11.467, 1.531, s * 3.469), .866, bright)


def lantern(p, scale, bright):
    with at(p, scale=scale):
        if bright:
            lathe(ZERO, [(.217, .386), (.322, .781), (.299, .891)], FIRE, EMBER, 7)
        else:
            lathe(ZERO, [(.161, -.126), (.108, .287), (.294, .351), (.273, .417)],
                  [INK, ASH, TARNISH, GOLD], VILLAIN, 8)
            lathe(ZERO, [(.321, .837), (.372, .93), (.276, .988), (.106, 1.234), (.0, 1.435)],
                  [BRASS, GOLD, INK, PLUM, CRIMSON], VILLAIN, 8)
            for a in angles(4, .235):
                seat(Y * .357 + radial(a) * .222, Y * .925 + radial(a) * .341, .036,
                     PITCH, VILLAIN, 5)


def shark(bright):
    """Hammered silver jaws with a lacquer dorsal, split gills and garnet eyes."""
    top = np.array([[12.091, .926, .0, .0], [12.446, .988, .977, 1.529],
                    [13.228, 1.337, 1.205, 1.466], [14.118, 1.693, .991, 1.177],
                    [15.228, 1.777, .609, .869], [15.734, 1.713, .343, .527],
                    [15.96, 1.576, .0, .0]])
    chin = np.array([[12.086, .23, .0, .0], [12.567, .096, .43, 1.393],
                     [13.213, .114, .43, 1.232], [14.223, .037, .382, 1.094],
                     [15.211, .116, .217, .786], [15.551, .288, .144, .483],
                     [15.742, .367, .0, .0]])

    def contour(boundary, x, t):
        c, r, w = (np.interp(x, boundary[:, 0], col) for col in boundary[:, 1:].T)
        return np.stack([x, c + r * np.cos(t), w * np.sin(t)], -1)

    if not bright:
        for boundary, upper in ((top, True), (chin, False)):
            u = angles(16)
            p = np.stack([contour(boundary, np.full_like(u, x), u) for x in boundary[:, 0]])
            c = mix("6d7286", PITCH, np.clip(.433 + .8 * np.cos(u), .0, 1.))
            sheet(p, c if upper else colour(TARNISH), VILLAIN)
        with at((13.539, 2.687, .0), turn(roll=.237)):
            dorsal = np.array([[-1.117, .96], [-.635, .341], [-.637, -.512], [.948, -.423],
                                [.56, .097], [-.24, .707]])
            tablet(ZERO, dorsal, .373, PITCH, VILLAIN, .143)
            for sign in (-1., 1.):
                with at(scale=(1., 1., sign)):
                    face(Z * .188, dorsal * [.767, .799], CLARET, VILLAIN)
            pipe(soften([(-1.117, .96, .0), (-.232, .705, .0), (.539, .121, .0),
                         (.947, -.407, .0)], 3), .082, GOLD, VILLAIN, 6)
    for s in (-1., 1.):
        with at(scale=(1., 1., s)):
            with at((14.496, 1.957, 1.003), turn(.374, -.139, .185)):
                if bright:
                    drop = np.array([[-.389, .199], [.247, .104], [.389, -.036],
                                     [.029, -.166], [-.238, -.102]])
                    face(Z * .152, drop, "ff6b34", EMBER)
                else:
                    egg(ZERO, (.481, .288, .15), PITCH, VILLAIN, 11, 5)
                    face(Z * .155, points(4, .169, .421) * [.56, 1.], INK, VILLAIN)
                    p = soften([(-.579, .258, .014), (-.173, .251, .203),
                                (.197, .111, .172), (.516, -.013, .006)], 3)
                    pipe(p, .078, TARNISH, VILLAIN, 6)
            if bright:
                continue
            # Brass teeth interlock within the open bow.
            for boundary, sign, y, xs in ((top, -1., 2.326, np.linspace(13.678, 15.568, 7)),
                                          (chin, 1., .812, np.linspace(13.831, 15.393, 6))):
                a = contour(boundary, xs, y)
                for j, p in enumerate(a):
                    d = (.281 if not j % 2 else .205) + (.23 if j > 2 else .121)
                    with at(p, turn(.0, .0, -.187), scale=(1., sign, 1.)):
                        lathe(ZERO, [(.133, -.17), (.17, .0), (.117, .162), (.0, d)],
                              [GOLD, IVORY_BONE, IVORY_BONE, GOLD], VILLAIN, 6)
            for x in (.0, .316, .634):
                p = soften([(13.061 + x, 1.864, 1.367 - .297 * x),
                            (13.269 + x, 1.359, 1.487 - .288 * x),
                            (13.056 + x, .808, 1.385 - .307 * x)], 3)
                pipe(p, .066, ROUGE, VILLAIN, 5)
            with at((12.577, .863, 1.71), turn(.61, .0, -.127)):
                wing = np.array([[-1.777, -.476], [-.857, -.137], [-.251, .421], [.973, .483],
                                 [.83, -.014], [.152, -.392], [-.696, -.483]])
                tablet(ZERO, wing, .373, INKWOOD, VILLAIN, .154)
                face(.189 * Z, wing * [.867, .619], CLARET, VILLAIN)
                pipe(soften([(1.023, .137, .0), (.351, -.369, .0), (-.496, -.442, .0),
                             (-1.776, -.482, .0)]), .064, GOLD, VILLAIN, 6)


def cargo(roots):
    # Fore and aft powder kegs with heavy stave rings.
    for x, y, z in ((-8.19, .0, -1.793), (-7.183, .0, -1.134), (-8.313, .0, 1.751),
                    (8.898, .0, 1.341), (9.932, .119, 1.698), (10.454, .161, -1.283)):
        with at((x, y, z)):
            lathe(ZERO, [(.466, -.074), (.552, .144), (.599, .622), (.483, 1.122),
                         (.441, 1.19), (.0, 1.19)],
                  [PLUM, SEPIA, RUSSET, SEPIA, OCHRE, CHESTNUT], VILLAIN, 9)
            for h, r in ((.158, .572), (.917, .551)):
                seat(Y * (h - .073), Y * (h + .081), r, IRON, VILLAIN, 9)
    for x in roots:
        with at(X * x):
            lathe(ZERO, [(.62, -.076), (.624, .179), (.466, .253),
                         (.389, .747), (.326, .882), (.211, .882)],
                  [PLUM, GOLD, DUSK, CLARET, BRASS, TARNISH], VILLAIN, 11)
    # A hatch gives the centre some value contrast when looking down on the ship.
    with at((.439, .0, .0)):
        box(Y * .052, (3.948, .194, 3.072), PITCH, VILLAIN, .094, n=1)
        box(Y * .129, (3.746, .183, 2.796), ASH, VILLAIN, .076, n=1)
        for i in range(12):
            x = (i - 5.5) * .311
            seat((x, .207, -1.34), (x, .207, 1.34), .073, PLUM, VILLAIN, 5)
        for i in range(6):
            z = (i - 2.5) * .517
            seat((-1.846, .233, z), (1.846, .233, z), .061, TARNISH, VILLAIN, 5)


def transom():
    def contour(q):
        return np.column_stack([plank(XMIN, q[:, 1] - RUN[0, 2])[:, 0] - q[:, 2], q[:, 1], q[:, 0]])

    # Wrap a set of narrow gold mouldings right around the tapered stern.
    with relief(contour):
        for y, t, r, paint in ((1.158, 2.83, .081, GOLD), (.96, 2.833, .07, CLARET),
                               (-.11, 2.792, .121, PITCH), (-1.111, 2.677, .088, GOLD),
                               (-1.232, 2.645, .047, TARNISH)):
            seat((-t, y, .064), (t, y, .064), r, paint, VILLAIN, 7)
        for s in (-1., 1.):
            with at(scale=(s, 1., 1.)):
                p = soften([(.41, -.187, .169), (1.142, .024, .146),
                            (1.918, .757, .145), (2.392, .691, .134),
                            (2.496, .171, .131), (2.123, .066, .14), (2.067, .383, .113)], 3)
                pipe(p, .096, TARNISH, VILLAIN, 6, anchor=Z)
                face((1.61, -.431, .093), points(4, .312, .401), GOLD, VILLAIN)
        for r, z, tint in ((1.179, .176, BRASS), (1.038, .252, PLUM)):
            tablet(Z * z, points(8, r, .691), .195, tint, VILLAIN, .137)
        for x in (-.347, .0, .347):
            face((x, .0, .46), np.array([[-.238, -.491], [-.127, .131],
                                         [.231, .47], [.117, -.123]]), IVORY_BONE, VILLAIN)
    # A short hinged rudder sits below the three-stripe crest, behind the keel.
    with at((-14.565, -2.554, .0)):
        tablet(ZERO, [[-.198, 1.277], [.616, 1.249], [.556, -1.836],
                      [-.403, -2.179], [-.523, -.423]], .38, CLARET, VILLAIN)
        for y in (-.517, .628):
            box(Y * y, (1.15, .137, .507), BRASS, VILLAIN, .052, n=1)


def enemy():
    x = space(RUN[:, 0], .988)
    for sign in (-1., 1.):
        with at(scale=(1., 1., sign)):
            strakes(x)
            railings()
    p = gunwale(x)
    shade = mix("46233b", "a24438", np.cos(.992 * x) * .223 + .518)
    sheet([p, p * [1., 1., -1.]], shade, VILLAIN, close=False)
    tower(False)
    shark(False)
    transom()
    from rival_rig import ROOT, spars
    cargo(ROOT)
    spars()


def enemy_lights():
    tower(True)
    shark(True)


def enemy_sails():
    from rival_rig import sailmaker
    sailmaker()
