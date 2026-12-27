"""Five little souvenirs on the same table. Dimensions in Godot metres.
The train runs on a stadium-shaped brass loop set into the scalloped cloth.
"""
from sugar import *  # noqa: F403
from patisserie import cream, paw, strawberry

DENIM, NAVY, AQUA, CHERRY = "265092", "1b2b58", "07b3c2", "d81349"
R, HALF = .958, 1.46
GIRTH = 4 * HALF + tau * R


def rail(s):
    """Evenly spaced stations and outward normals all the way around."""
    s = np.asarray(s) % GIRTH
    bends = 2 * HALF, 2 * HALF + pi * R, 4 * HALF + pi * R
    arc = np.clip((s - bends[0]) / R, 0., pi) + np.clip((s - bends[2]) / R, 0., pi)
    x = -HALF + np.clip(s, 0., 2 * HALF) - np.clip(s - bends[1], 0., 2 * HALF)
    return x[..., None] * X, plan(arc), arc


def around(distance, level=.0, count=120):
    x, normal, _ = rail(np.arange(count) * GIRTH / count)
    return x + distance * normal + Y * level


def star_outline(radius, pinch=.553):
    a = angles(10)
    rim = np.where(np.arange(10) % 2 == 0, 1., pinch) * radius
    return curve(np.stack([rim * np.sin(a), rim * np.cos(a)], -1), 4, True)


def table():
    # Padded top, below it a green pleated skirt. Backing hides the train
    # when it disappears behind the table. The loop has two independent rails.
    bands = ((0., 0.), (.756, 0.), (.813, .046), (.786, .676), (.739, .87),
             (.765, 1.115), (.735, 1.16), (0., 1.16))
    for a, b in zip(bands, bands[1:]):
        # Join the centre of the table along its entire straight, with no hole.
        sheet([around(*a), around(*b)], "08878d" if a[1] < .68 else AQUA, CLOTH)
    box((0., 1.11, 0.), (HALF * 2 + .013, .14, 1.51), "fff3e0", CLOTH, .069)
    # Doily under every plate. A row of scallops trimmed with a twisted cord.
    n = 280
    s = np.arange(n) * GIRTH / n
    center, normal, _ = rail(s)
    a = s / GIRTH * tau * 20
    wave = np.cos(a)
    def edge(amount, h):
        return center + normal * np.broadcast_to(amount, (n,))[:, None] + np.broadcast_to(h, (n,))[:, None] * Y
    bottom = .99 + .061 * wave
    lip = .765 + .014 * np.sin(a * 2)
    frill = [edge(.747, bottom), edge(lip + .02, bottom), edge(lip + .017, 1.069),
             edge(.775, 1.132), edge(.769, 1.168), edge(.722, 1.182), edge(.0, 1.182)]
    sheet(frill, "fff1d6", CLOTH)
    pipe(edge(lip + .019, bottom + .014), .016, GOLD, BRASS, 6, True)
    pipe(edge(.776, 1.136), .022, CHERRY, CLOTH, 7, True)
    pipe(around(.637, 1.182), .009, ROSE_GOLD, BRASS, 6, True)
    for i in range(20):
        anchor, out, ang = rail((i + .5) * GIRTH / 20.)
        with at(anchor + out * .793 + Y * 1.04, turn(ang)):
            tablet(ZERO, star_outline(.069), .016, CHERRY if i % 2 else GOLD, BRASS, .18)
    # Chasing stripes and little brass studs on a heavy teal velvet base.
    for radius, y, thick, colour in ((.799, .042, .031, COPPER), (.813, .094, .033, GOLD),
                                     (.814, .568, .035, GOLD), (.894, .606, .027, NAVY),
                                     (1.144, .611, .035, GOLD), (1.137, .64, .012, HONEY)):
        pipe(around(radius, y), thick, colour, BRASS, 8, True)
    sheet([around(r, y) for r, y in ((.766, .528), (1.12, .568), (1.151, .603), (1.121, .64), (.751, .64))], DENIM, ENAMEL)
    for i in range(64):
        anchor, out, ang = rail(i * GIRTH / 64)
        box(anchor + R * out + Y * .651, (.089, .04, .345), "a95329", CRUMB, .013, rotation=turn(ang))
    for d in (-.116, .116):
        pipe(around(R + d, .684), .015, HONEY, BRASS, 7, True)
    for i in range(80):
        anchor, out, ang = rail(i * GIRTH / 80)
        egg(anchor + out * .808 + Y * .154, .018, HONEY, BRASS, 7, 4)
    for i in range(20):
        anchor, out, ang = rail((i + .5) * GIRTH / 20)
        with at(anchor + out * .799 + Y * .364, turn(ang)):
            if i % 2:
                paw(ZERO, .169, GOLD, finish=BRASS)
            else:
                tablet(ZERO, star_outline(.148), .023, HONEY, BRASS, .13)


def place(colour):
    # Gilded plate with a pink napkin and three-tined dessert fork.
    lathe(ZERO, [(0, .0), (.213, .0), (.249, .016), (.302, .064), (.3, .078), (.269, .07),
                 (.218, .034), (0., .032)], PEARL, GLAZE, 42)
    hoop((0, .075, 0), .3, .009, GOLD)
    hoop((0, .036, 0), .219, .009, colour, GLAZE)
    for i, sign in enumerate([-1, 1]):
        with at((sign * .397, .0, .021), turn(-sign * .08)):
            box((0, .013, .005), (.127, .028, .523), colour, CLOTH, .015)
            box((0, .049, .074), (.053, .029, .339), HONEY, BRASS, .018)
            box((0, .068, .117), (.035, .014, .214), PEARL, ENAMEL, .014)
            if i:
                egg((0., .056, -.157), (.059, .019, .106), GOLD, BRASS, 12, 5)
            else:
                box((0., .052, -.112), (.108, .026, .061), HONEY, BRASS, .021)
                for k in range(-1, 2):
                    box((k * .043, .06, -.19), (.022, .018, .14), HONEY, BRASS, .008, rotation=turn(pitch=.12))
    # Fizzy fruit punch with a drinking straw in a tall striped mug.
    with at((.526, .0, -.212), turn(.165)):
        lathe(ZERO, [(0., .0), (.111, .0), (.126, .02), (.169, .354), (.165, .38),
                     (.157, .38), (.149, .368), (.111, .021)], colour, ENAMEL, 24)
        for y, r in ((.032, .126), (.076, .135), (.256, .156), (.36, .167)):
            hoop(Y * y, r, .01, PEARL if y < .35 else HONEY, GLAZE if y < .35 else BRASS)
        paw((0., .161, .15), .089, PEARL, turn(pitch=.12))
        drum(Y * .355, .153, .025, BERRY, GLAZE)
        cream((-.034, .367, .0), .127, .117, PEARL, 12)
        with at((.038, .35, -.033), turn(roll=-.342)):
            drum(Y * .118, .018, .256, PEARL, GLAZE)
            for k in range(5):
                drum(Y * (.067 + k * .036), .019, .018, CHERRY, GLAZE, n=10)


def banquet():
    table()
    for side, colour in zip((-1., 1.), (ROSE, AQUA)):
        with at((side * 1.31, 1.183, -.012), turn(-side * .174), (side, 1., 1.)):
            place(colour)
    with at((0., 1.18, 0.)):
        lathe(ZERO, [(0., .0), (.456, .0), (.487, .024), (.461, .05), (.251, .067),
                     (.552, .102), (.655, .121), (.66, .15), (0., .15)], "fcecdb", GLAZE, 64)
        hoop(Y * .145, .653, .015, HONEY, BRASS, 64)
        hoop(Y * .034, .48, .013, GOLD, BRASS, 64)


def taper():
    # The red stripe follows the spiral pressed into the wax.
    a = angles(20)
    t = np.linspace(.0, .5, 37)
    u = a[None] - t[:, None] * tau * 6.
    ring = (.044 + .002 * np.sin(a))[None] + t[:, None] * 0.
    sheet(plan(u, ring, t[:, None]), mix(PEARL, CHERRY, np.clip((np.sin(a) - .05) * 9., .0, 1.)), GLAZE)
    drum(Y * .5, .045, .023, "fff1d3", CREAM, n=20)
    drum(Y * .128, .052, .057, GOLD, BRASS)
    hoop(Y * .157, .05, .007, HONEY, BRASS, 16)
    pipe([[0., .482, 0.], [0., .538, .0], [.008, .558, 0.]], .008, COCOA, CRUMB, 8)


def flame():
    profile = [(0., .0), (.031, .013), (.051, .045), (.048, .092), (.031, .119), (.016, .149), (0., .203)]
    with relief(lambda p: p + X * (.051 * (p[:, 1:] / .2)[:, :1] ** 3)):
        lathe(ZERO, profile, ["ff8520", "fff9b1", "ffffb4", "ffee4e", "ff9b1d", "ff4720", "ff2720"], GLOW, 19)


def present():
    # A tin surprise box. The lid and spring are independent moving toys.
    size = (.962, .65, .94)
    box((0., .325, 0.), size, AQUA, ENAMEL, .089)
    box((0., .052, 0.), (.985, .104, .955), JADE, ENAMEL, .06)
    box((0., .604, 0.), (1., .076, .968), HONEY, BRASS, .054)
    box((0., .649, 0.), (.876, .028, .85), NAVY, CLOTH, .062)
    for i in range(4):
        with at((0., .0, .0), turn(i * pi / 2)):
            box((0., .318, .478), (.191, .622, .042), CHERRY, CLOTH, .014)
            for side in (-1., 1.):
                box((side * .074, .313, .503), (.011, .602, .009), ROSE, CREAM, .004)
                for h in (.166, .504):
                    egg((side * .343, h, .475), .027, HONEY, BRASS, 9)
            with at((0., .328, .506)):
                tablet(ZERO, star_outline(.236), .084, GOLD, BRASS, .15)
                tablet((0, .0, .047), star_outline(.172), .046, HONEY, BRASS, .15)
                paw((0, .0, .078), .088, CHERRY, finish=GLAZE)


def ribbon():
    box((0., .093, 0.), (1.034, .186, 1.028), "09bfd1", ENAMEL, .077)
    box((0., .031, 0.), (1.043, .049, 1.037), GOLD, BRASS, .043)
    for r in (0., pi / 2.):
        with at(rotation=turn(r)):
            box((0., .107, 0.), (.204, .21, 1.059), CHERRY, CLOTH, .025)
            for side in (-1., 1.):
                box((side * .084, .113, 0.), (.01, .211, 1.06), ROSE, CREAM, .004)
    with at((0., .225, 0.), turn(-.28)):
        for s in (-1., 1.):
            with at(scale=(s, 1., s)):
                loop = curve([[.02, .008, 0.], [.243, -.01, .0], [.364, .063, .0], [.303, .218, .0],
                              [.2, .201, .0], [.038, .034, .0]], 6)
                pipe(loop, .102, CHERRY, CLOTH, 14, narrow=.213)
                for k in [-1., 1.]:
                    pipe(loop + [0., .0, k * .085], .008, BLUSH, CREAM, 6)
                tail = curve([[.022, .0, .019], [.22, -.02, .113], [.489, -.035, .178],
                              [.601, -.099, .222], [.701, -.1, .19]], 5)
                pipe(tail, .096, ROSE, CLOTH, 12, narrow=.183)
        egg((0., .026, 0.), (.108, .104, .129), BERRY, CLOTH, 18)
        egg((0., .032, .098), .068, HONEY, BRASS, 13)


def slinky():
    t = np.linspace(0., 1., 138)
    pipe(plan(t * tau * 6, .152, t), .024, HONEY, BRASS, 9)
    for h in (.0, 1.):
        hoop(Y * h, .155, .032, GOLD, BRASS, 26)


def hat():
    # Little cone with stitched stars, a chenille rim and a fuzzy pompom.
    lathe(ZERO, [(0., .0), (.252, .0), (.263, .028), (.025, .537), (0., .545)], AQUA, CLOTH)
    for i in range(21):
        egg(radial(i * tau / 21) * .252 + Y * .018, .049, PEARL, CLOTH, 9, 4)
    for h, r, n, offset in [(.131, .214, 9, .0), (.253, .159, 6, .78), (.371, .104, 5, .0)]:
        for a in angles(n, offset):
            tablet(radial(a) * r + Y * h, star_outline(.048), .012, HONEY, BRASS, .15, turn(a, -.44))
    egg((0., .561, .0), .094, ROSE, CLOTH, 16)
    for a in angles(9):
        egg(radial(a) * .074 + Y * .567, .032, CHERRY, CLOTH, 8)


def balloon():
    """A stitched satin paw balloon, a tied weighted string hangs below."""
    cord = curve([(.02, .0, .0), (-.044, .524, -.009), (.052, 1.143, .042), (-.007, 1.596, -.07),
                  (-.011, 1.849, -.031), (.0, 2., .0)], 8)
    pipe(cord, .009, MILK, CLOTH, 7)
    with at(Y * 2.):
        profile = [(0., -.02), (.059, -.02), (.048, .018), (.022, .036), (.057, .09),
                   (.172, .189), (.302, .372), (.356, .562), (.339, .723), (.27, .842),
                   (.142, .927), (0., .946)]
        lathe(ZERO, curve(profile[3:], 5).tolist(), "fffeff", GLAZE, 36)
        lathe(ZERO, profile[:4], "faf6f6", GLAZE, 18)
        hoop(Y * .039, .026, .013, "fff7db", BRASS, 14)
        # A raised same-colour thumbprint and two bright specular spots.
        with relief(lambda p: p - Z * (p[:, :1] ** 2 + .74 * (p[:, 1:2] - .555) ** 2) * 1.45):
            paw((0., .555, .36), .235, "cce8f8", finish=ENAMEL)
        egg((-.182, .722, .224), (.035, .092, .036), PEARL, GLAZE, 10, rotation=turn(roll=-.6))


def star():
    # Quilted five-point inflatable with piped edges and a gathered seam.
    shape = star_outline(.503, .661)
    depths = [(.0, -.212), (.52, -.181), (.886, -.098), (.982, -.038), (1., .0),
              (.982, .038), (.886, .098), (.52, .181), (0., .212)]
    p = np.array([np.column_stack([shape * t, np.full(len(shape), z)]) for t, z in depths])
    sheet(p, HONEY, BRASS, flip=True)
    pipe(p[4], .016, GOLD, BRASS, 7, True, anchor=Z)
    pipe(p[-2], .012, PEARL, GLAZE, 6, True, anchor=Z)
    for v in p[6][::2]:
        egg(v, .016, PEARL, GLAZE, 7, 4)
    with at(Z * .212):
        paw(ZERO, .172, GOLD, finish=BRASS)


def gift():
    with at(scale=.286):
        present()
        with at(Y * .647):
            ribbon()


def sundae():
    lathe(ZERO, [(0., .0), (.093, .0), (.107, .036), (.151, .148), (.151, .186), (0., .186)],
          "e13862", ENAMEL, 28)
    for h, r in [(.041, .109), (.151, .149)]:
        hoop(Y * h, r, .011, HONEY, BRASS)
    cream((0., .164, .0), .146, .127, PEARL, 12)
    strawberry((.016, .288, 0.), .081, turn(.24, .39, -.21), 13, seeds=False)


def chassis(length):
    box((0., .063, .0), (length, .094, .313), CHERRY, ENAMEL, .033)
    box((0., .114, .0), (length - .031, .027, .293), HONEY, BRASS, .012)
    for side in (-1., 1.):
        for edge in (-1., 1.):
            drum((side * (length * .5 + .011), .062, .083 * edge), .033, .071, NAVY, ENAMEL, rotation=ACROSS)


def express(gilded=False):
    """Pearl firebox, enamel cab, fluted funnel and a tiny brass bell."""
    chassis(.695)
    with at((.092, .241, .0), ACROSS):
        drum(ZERO, .134, .409, "ffb51f" if gilded else DENIM, BRASS if gilded else ENAMEL, .011, 32)
        for h in (-.162, -.078, .058, .192):
            hoop(Y * h, .135, .011, "fff4c9" if gilded else GOLD, BRASS)
        drum((0., .213, .0), .125, .033, NAVY, ENAMEL)
        hoop(Y * .232, .101, .012, HONEY, BRASS)
        drum(Y * .239, .067, .029, "ffbd48", GLOW)
    with at((.203, .367, .0)):
        lathe(ZERO, [(0., -.021), (.084, -.012), (.081, .014), (.053, .031), (.058, .121),
                     (.093, .148), (.087, .177), (.057, .18), (.048, .151), (.04, .017), (0., .0)],
              NAVY, ENAMEL)
        hoop(Y * .155, .092, .012, GOLD)
        hoop(Y * .051, .058, .009, HONEY)
    egg((.021, .371, 0.), (.063, .082, .066), GOLD, BRASS, 16)
    with at((-.219, .286, .0)):
        box(ZERO, (.217, .324, .291), HONEY if gilded else AQUA, BRASS if gilded else ENAMEL, .025)
        box((0., .168, 0.), (.291, .055, .366), CHERRY, ENAMEL, .023)
        for edge in (-1., 1.):
            with at(rotation=turn(.0 if edge > 0 else pi)):
                panel((.0, .063, .145), (.15, .129), .018, NAVY, GLAZE, .032)
                trim((0., .063, .159), (.155, .136), .031, .009, HONEY)
                tablet((0., -.07, .154), star_outline(.06), .018, CHERRY if gilded else GOLD, BRASS)
    for edge in (-1., 1.):
        box((.106, .163, edge * .146), (.372, .053, .049), NAVY, ENAMEL, .016)


def gold_express():
    express(True)
    for side in (-1., 1.):
        with at((.098, .252, .134 * side), turn(pi if side < 0 else 0.)):
            tablet(ZERO, star_outline(.054), .015, CHERRY, BRASS, .1)


def gold_trolley():
    trolley(True)


def trolley(gilded=False):
    chassis(.463)
    box((0., .134, .0), (.447, .134, .317), "ffb82a" if gilded else JADE, BRASS if gilded else ENAMEL, .032)
    box((0., .191, .0), (.464, .042, .335), HONEY, BRASS, .016)
    for side in (-1., 1.):
        for j in range(-2, 3):
            egg((j * .087, .129, .161 * side), .019, CHERRY if gilded else PEARL, BRASS, 7, 4)


def wheel():
    drum((0., .0, .0), .094, .053, NAVY, ENAMEL, .008, 22, FRONT)
    for a in [0., pi]:
        with at(rotation=turn(a)):
            hoop(Z * .026, .074, .011, HONEY, BRASS, 19, 5, FRONT)
            drum(Z * .029, .031, .029, GOLD, BRASS, .008, 14, FRONT)
            for angle in angles(6)[:3]:
                box((0., .0, .023), (.015, .139, .014), ROSE_GOLD, BRASS, .004, rotation=turn(roll=angle))


def bench():
    # Deep, tufted two-tone seat, with room for the spring box at one end.
    for x in (-2.61, -1.07, 1.07, 2.61):
        lathe((x, .0, .0), [(0., .0), (.198, .0), (.213, .062), (.137, .149),
                             (.148, .704), (.18, .741), (0., .75)], "984540", CRUMB, 20)
        hoop((x, .101, 0.), .172, .036, GOLD, BRASS, 18)
    box((0., .783, .0), (5.879, .142, .851), "ab3154", CLOTH, .07)
    box((0., .947, .0), (6.05, .398, 1.027), "eb4263", CLOTH, .176)
    ring = rounded(6.053, 1.026, .211, 7)
    pipe(np.column_stack([ring[:, 0], np.full(len(ring), .972), ring[:, 1]]), .016, BUTTER,
         CLOTH, 8, loop=True, anchor=Y)
    for side in (1., -1.):
        for i in range(4):
            egg((side * (2.29 + .174 * i), .861, .494), .023, HONEY, BRASS, 8, 4)
