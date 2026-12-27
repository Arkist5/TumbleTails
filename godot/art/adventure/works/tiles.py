"""A miniature parquet stage and a matching ram press anvil."""
from jig import *  # noqa: F403


def plinth():
    # The articulated floor looks bolted to the clockwork below, even from a gap.
    rectangle(ZERO, [(5.36, 5.36, .42, -1.334), (5.78, 5.78, .464, -1.176),
                     (5.964, 5.964, .437, -1.071), (6.11, 6.11, .322, -.982),
                     (6.11, 6.11, .322, -.466), (6.244, 6.244, .294, -.319)],
              [BLACK, IRON, PETROL, TEAL, TEAL, INK], PAINT, 3, lid=False)
    for side in range(4):
        with at(rotation=turn(side * pi / 2)):
            # An indigo moulding framing a vent with soft lozenge-shaped louvres.
            with at([.0, -.735, 3.071], FRONT):
                rail(ZERO, (4.879, .105, .523), .236, .038, PETROL, n=3, bottom=False)
                rail(Y * .051, (4.692, .059, .397), .174, .024, INK, n=2, bottom=False)
            for j in range(-3, 4):
                if j:
                    with at([j * .51 + np.sign(j) * .137, -.73, 3.163], turn(roll=.324)):
                        inlay(ZERO, (.296, .269), BLACK, PAINT, .064)
                        with at(Y * .023, turn(pitch=-.098) @ FRONT):
                            rectangle(ZERO, [(.279, .201, .047, -.041), (.27, .19, .043, .019),
                                             (.24, .162, .031, .024)], [INK, TEAL, AZURE], PAINT, 1, bottom=False)
            for j in (-1., 1.):
                screw([j * 2.134, -.734, 3.16], .077, n=8)
            with at([.0, -.732, 3.154]):
                face(Z * .006, points(8, .241, .843), BRONZE, METAL)
                rim(Z * .011, .185, PETROL, PAINT)
                clock_star(Z * .016, .139, GILT)
            # Rosy brass caps around each corner and a descending telescopic strut.
            with at([2.73, .0, 2.73], turn(yaw=pi / 4)):
                rail([.0, -.766, .249], (.358, .812, .287), .11, .054, BRONZE, METAL)
                screw([.0, -.793, .394], .099, tilt=.03, n=8)
            with at([1.986, .0, 1.986]):
                lathe(ZERO, [(0., -2.67), (.391, -2.67), (.476, -2.577), (.476, -2.417),
                             (.334, -2.334), (.334, -1.646), (.61, -1.426), (.61, -1.281)],
                      [IRON, BRONZE, GOLD, BRONZE, COPPER, BUTTER, BRONZE, UMBER], METAL, 12)
                lathe(ZERO, [(.41, -2.126), (.46, -2.057), (.46, -1.586),
                             (.628, -1.488), (.628, -1.313)], [IRON, PETROL, INK, TEAL, BLACK], PAINT, 12)
                lathe(ZERO, [(.334, -2.11), (.471, -2.112), (.469, -2.007)],
                      [UMBER, GOLD, BRONZE], METAL, 12)
    # A glimpse of the movement beneath the floor when the camera looks up.
    with at(Y * -1.323, FRONT):
        outline = points(12, 1.38, .824)
        tablet(Z * .028, outline, .114, BRONZE, METAL, .067)
        rim(Z * .091, 1.034, IRON, PAINT, 24)
        screw(Z * .101, .631, tilt=.814, n=16)
    # Metallic witness lines below the thick top. Keep the playable seam light.
    rectangle(ZERO, [(5.94, 5.94, .457, -1.115), (6.101, 6.101, .383, -1.06),
                     (6.115, 6.115, .365, -1.007)], [UMBER, BRONZE, GOLD], METAL, 3, False, False)
    rectangle(ZERO, [(6.147, 6.147, .336, -.459), (6.348, 6.348, .289, -.397),
                     (6.348, 6.348, .289, -.284), (6.204, 6.204, .257, -.246)],
              [BRONZE, GOLD, GILT, BRONZE], METAL, 3, lid=False, bottom=False)


def edge():
    rectangle(ZERO, [(6.231, 6.231, .277, -.316), (6.376, 6.376, .216, -.254),
                     (6.4, 6.4, .198, -.192), (6.4, 6.4, .198, -.113),
                     (6.364, 6.364, .168, -.048), (6.266, 6.266, .117, .0),
                     (5.391, 5.391, .331, .0), (5.223, 5.223, .267, -.094)],
              [PETROL, TEAL, TEAL, TEAL, AZURE, AZURE, TEAL, INK],
              PAINT, 4, lid=False)
    rectangle(ZERO, [(5.461, 5.461, .345, .003), (5.442, 5.442, .335, .012),
                     (5.338, 5.338, .283, .012), (5.191, 5.191, .215, -.067)],
              [BRONZE, GOLD, GILT, COPPER], METAL, 4, False, False)
    for side in range(4):
        with at(rotation=turn(side * pi / 2)):
            with at([.0, .006, 2.954], UP):
                for j in range(9):
                    for sign in (-1., 1.):
                        inlay([sign * (.41 + j * .265), .0, .0], (.160, .035), BUTTER, PAINT, .016)
                clock_star(ZERO, [.142, .119, 1.], GILT)
                for s in (-1., 1.):
                    rim([s * .217, .0, .0], .029, GOLD, METAL, 7)
            with at([2.873, .0, 2.873], UP):
                screw(Z * .004, .176, tilt=(.78 if side % 2 else -.78), n=16)


def timber():
    """Seven mellow waxed boards with irregular cut grain and four corner inlays."""
    for j, shade in enumerate(("d59049", "df944e", "e6a358", "e19a50", "de9651", "e8a45d", "d99249")):
        with at([.0, .0, (j - 3) * .755]):
            rectangle(ZERO, [(5.365, .759, .029, -.19), (5.34, .753, .023, -.029),
                             (5.306, .732, .019, -.009), (5.279, .719, .012, .0), (5.196, .679, .009, .0)],
                      [WALNUT, PECAN, mix(shade, MAPLE, .28), shade, shade], PAINT, 1, bottom=False)
            for k in range(3):
                # Small brush marks in the direction of the cut. Kept away from seams.
                half = .46 + .44 * sin((j + 3 * k) * 1.95) ** 2
                x = (-1.56 + k * 1.559) + .167 * sin(j * 2.51 + k * 1.16)
                z = (-.196 + k * .196) + .058 * cos(2.1 * j + k)
                u = np.linspace(-1., 1., 7)
                dz = .035 * np.sin(3.6 * u + j * .91 + k)
                stroke = np.column_stack([x + u * half, u * 0. + .003, z + dz])
                width = (.014 + .021 * (k == j % 3)) * (1. - u ** 2)
                tint = mix(shade, GOLD if (k + j) % 2 else CHERRY, .208)
                sheet(np.stack([stroke + width[:, None] * Z, stroke - width[:, None] * Z]),
                      tint, PAINT, close=False)
            if j in (1, 3, 6):
                with at([1.251 if j == 3 else -.596, .004, .109 if j == 3 else -.147], UP):
                    # Slender grain folded back around a pin knot.
                    a = angles(16)
                    for layer in (1., .535):
                        ring = np.stack([.324 * np.sin(a), .065 * np.cos(a) * (1. + .42 * np.sin(a)),
                                         np.zeros_like(a)], -1) * layer
                        sheet(np.stack([ring, ring * [.9, .766, 1.]]), mix(shade, PECAN, .389), PAINT,
                              flip=True)
    for j in range(4):
        with at(rotation=turn(j * pi / 2)):
            with at([2.397, .005, 2.397], turn(pi / 4) @ UP):
                clock_star(ZERO, [.105, .164, 1.], MAPLE, PAINT)


def anvil():
    # The centre reads as a single landing disc. The moving hazard is drawn in game.
    rectangle(ZERO, [(5.382, 5.382, .169, -.172), (5.371, 5.371, .162, -.057),
                     (5.303, 5.303, .126, -.017), (5.224, 5.224, .124, -.017)],
              STEEL, PAINT, 2, bottom=False)
    lathe(ZERO, [(2.386, -.038), (2.355, -.008), (2.311, .003),
                 (2.224, .003), (2.2, -.006)], [UMBER, BRONZE, GILT, GOLD, COPPER], METAL, 64)
    lathe(ZERO, [(2.212, -.018), (2.185, .0), (1.916, .0),
                 (1.842, -.015), (1.806, .0), (.0, .0)],
          [BLACK, INK, INK, BLACK, "466079", "688096"], PAINT, 64)
    disk(Y * .004, 1.929, .033, BRONZE, n=64)
    for i in range(24):
        a = i * tau / 24
        with at(radial(a) * 2.062 + .006 * Y, turn(yaw=a) @ UP):
            if i % 6 == 0:
                clock_star(ZERO, [.149, .124, 1.], GILT)
            elif i % 3 == 0:
                inlay(ZERO, (.091, .16), GOLD, corner=.044)
            else:
                inlay(ZERO, (.041, .098), BRONZE)
    for a in angles(4, pi / 4):
        with at(radial(a) * 3.075 + .0 * Y, turn(yaw=a) @ UP):
            screw(Z * -.014, .148, tilt=.012)
            for sign in (-1., 1.):
                inlay([sign * .392, .131, -.012], (.211, .054), PETROL, PAINT, .019)
    monogram()


def monogram():
    """A restrained ram seal, pressed in steel blue to echo the sculpted die."""
    with at(Y * .005, UP, 1.04):
        for sign in (-1., 1.):
            with at(scale=[sign, 1., 1.]):
                # A fluted horn, then a scallop of wool and a bright round eye.
                t = np.linspace(-.012, 1., 29)
                a = .047 + t * tau * 1.12
                r = .556 - .456 * t
                normal = np.column_stack([-np.cos(a), np.sin(a), a * 0.])
                spine = np.array([.736, .197, .0]) + r[:, None] * normal
                width = .149 * (1. - t) ** .5
                sheet(np.stack([spine - width[:, None] * normal, spine + width[:, None] * normal]),
                      "40566d", PAINT, close=False)
                path = np.array([[.188, .41], [.453, .302], [.437, -.045], [.345, -.365],
                                 [.213, -.587], [.0, -.625], [.0, .41]])
                face(Z * .004, path, "45576d", PAINT)
                rim([.224, .292, .006], .239, "40566d", PAINT, 16)
                rim([.211, -.077, .011], .091, "91a7b2", PAINT, 14)
                rim([.098, -.354, .011 + sign * .001], .172, "8095a4", PAINT, 16)
        rim([.0, .368, .007], .227, "40566d", PAINT, 18)
        face([.0, -.312, .019], [[-.134, .048], [.134, .048], [.0, -.083]], "45576d", PAINT)
        clock_star([.0, .869, .0], [.171, .21, 1.], "839497", PAINT)
        for s in (-1., 1.):
            clock_star([s * .881, -.706, .0], .112, "8c9fa9", PAINT)


def draw(key):
    plinth()
    edge()
    (timber if key == "deck" else anvil)()
