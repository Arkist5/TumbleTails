"""The eight-spoke helm and its bearing. Built around the real steering axis."""
from dock import *  # noqa: F403
from crest import paw
from islander import HELM, JOURNAL


def helm():
    with at(HELM, turn(.5 * pi)):
        # The grip at the bottom passes over the beveled base at every angle.
        box(Y * .033, (2.243, .091, 1.131), MARINE, OAK, .042, n=4)
        box(Y * .074, (2.152, .043, 1.039), BRASS, GILT, .019, n=3)
        box(Y * .091, (2.06, .032, .948), WALNUT, OAK, .013, n=3)
        for s in (-1., 1.):
            for z in (-.383, .394):
                cap((s * .911, .108, z), .069, .018, LIGHT, GILT, 9, I)
        # A narrow pedestal behind the wheel leaves room for a player in front.
        shape = [(-.87, .074), (.87, .074), (.805, .212), (.526, .311), (.348, .882),
                 (.316, 1.291), (.196, 1.453), (.0, 1.525), (-.196, 1.453),
                 (-.316, 1.291), (-.348, .882), (-.526, .311), (-.805, .212)]
        tablet(-Z * .5, shape, .167, "773527", OAK, .044)
        tablet(-Z * .417, np.array(shape) * [.871, .918] + [.0, .044], .046, NAVAL, OAK, .039)
        for s in (-1., 1.):
            p = soften([(.778 * s, .162, -.341), (.489 * s, .263, -.341),
                        (.288 * s, .656, -.341), (.273 * s, 1.133, -.341)])
            pipe(p - .059 * Z, .034, GOLD, GILT, 7, anchor=Z)
            pipe(p - .242 * Z, .022, BRASS, GILT, 6, anchor=Z)
        cap((.0, 1.238, -.401), .297, .101, BRASS, GILT, 20)
        cap((.0, 1.238, -.469), .226, .249, MARINE, OAK, 18)
        cap((.0, 1.238, -.361), .137, .126, IRON, GILT, 17)
        with at((.0, 1.238, -.593), turn(pi)):
            rim(Z * .004, .179, GOLD, GILT, 20)
            rim(Z * .008, .153, TURQUOISE, OAK, 20)
            face(Z * .013, points(8, .14, .486), LIGHT, GILT)
            rim(Z * .016, .052, RED, OAK, 12)
        # Two inlaid feet beside the wheel and a low toe rail across the front.
        for s in (-1., 1.):
            with at((.924 * s, .107, -.126)):
                box(Y * .094, (.274, .177, .542), MARINE, OAK, .064, n=2)
                cap((.0, .17, .0), .163, .076, GOLD, GILT, 11, I)
                cap((.0, .212, .0), .096, .077, "44313a", GILT, 10, I)
            rod((s * .692, .107, .421), (s * .964, .107, .421), .021, GOLD, GILT, 7)


def spoke(index):
    lathe(ZERO, [(.083, .164), (.087, .257), (.094, .289), (.089, .321),
          (.064, .383), (.056, .476), (.093, .563), (.095, .607),
          (.079, .646), (.093, .753)],
          [SEPIA, SEPIA, OCHRE, MAPLE, CHESTNUT, WALNUT, TEAK, CHESTNUT, WALNUT, WALNUT], OAK, 10)
    for y, r in ((.278, .112), (.598, .103)):
        cap(Y * y, r, .047, GOLD, GILT, 10, I, .009)
    wood = RED if index == 0 else "883c27"
    lathe(ZERO, [(.094, .721), (.074, .801), (.063, .856), (.082, .936),
                 (.078, 1.017), (.061, 1.064), (.043, 1.074), (.0, 1.078)],
          [WALNUT, wood, wood, wood, wood, wood, wood, SEPIA], OAK, 11)
    cap(Y * .815, .097, .071, GOLD, GILT, 11, I)
    cap(Y * 1.064, .081, .064, GOLD, GILT, 11, I)
    if index == 0:
        # White turk's head for finding amidships by touch.
        lash(Y * .947, .084, .104, 3, IVORY, n=14, sides=5)


def wheel():
    with at(JOURNAL, turn(.5 * pi)):
        for i, a in enumerate(angles(8)):
            with at(rotation=turn(roll=a)):
                spoke(i)
        profile = [(.673, -.092), (.781, -.092), (.815, -.071), (.828, -.042),
                   (.828, .042), (.815, .071), (.781, .092), (.673, .092),
                   (.631, .067), (.619, .043), (.619, -.043), (.631, -.067), (.673, -.092)]
        lathe(ZERO, profile, "843728", OAK, 47, FRONT)
        cap(ZERO, .238, .231, CHESTNUT, OAK, 23)
        for s in (-1., 1.):
            with at(rotation=turn(.0 if s > .0 else pi)):
                for r in (.648, .797):
                    hoop(Z * .079, r, .022, GOLD, GILT, 43, 5, FRONT)
                for a in angles(8):
                    with at(rotation=turn(roll=a)):
                        cap((.0, .725, .094), .065, .027, GOLD, GILT, 10)
                        cap((.0, .725, .109), .032, .018, LIGHT, GILT, 7)
                cap(Z * .108, .246, .063, GOLD, GILT, 21)
                cap(Z * .148, .199, .054, TURQUOISE, GLASS, 21)
                if s > 0:
                    paw(Z * .178, .144)
                else:
                    tablet(Z * .176, points(8, .171), .028, LIGHT, GILT)
