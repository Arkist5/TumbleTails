"""A hand-cranked bilge pump with an answering beacon on the piston."""
from foundry import *  # noqa: F403


def dial():
    """Mechanical pressure dial facing outboard. Its needle points into the safe arc."""
    disk(ZERO, .173, .094, MARINE, False, 14)
    disk(Z * .038, .162, .062, GOLD, True, 14)
    rim(Z * .071, .129, IVORY, WOOD, 17)
    for s in (-1., 1.):
        t = np.linspace(.0, s * 1.693, 7)
        q = np.column_stack([.099 * np.sin(t), .099 * np.cos(t), .074 + t * .0])
        pipe(q, .014, TIDE if s > .0 else RIBBON, WOOD, 5)
    with at(rotation=turn(roll=-.578)):
        face(Z * .088, [[.0, .118], [-.019, -.061], [.018, -.061]], INK, WOOD)
    stud(Z * .094, .026, BRASS, 8)


def outlet():
    """An open pipe, with its lip just beneath the bottom of the handwheel."""
    with at(NOZZLE, turn(pi)):
        lathe(ZERO, [(.099, -.217), (.091, -.181), (.072, -.117), (.064, -.079),
                     (.069, -.053), (.068, -.009), (.06, .0), (.042, .0), (.039, -.018)],
              [COPPER, BRASS, LIGHT, BRASS, GOLD, GOLD, LIGHT, BRASS, "60282b"], METAL, 13, FRONT)
        rim(Z * -.016, .041, TAR, WOOD, 11)
        disk(-Z * .106, .074, .039, OCEAN, False, 10)


def pump():
    # The turned foot, a varnished pressure vessel and the guide for the plunger.
    with at(Z * ROD[2]):
        lathe(ZERO, [(.0, .0), (.403, .0), (.434, .024), (.432, .064),
                     (.403, .088), (.329, .109), (.303, .132), (.278, .214),
                     (.25, .282), (.253, .533), (.269, .634), (.291, .683),
                     (.294, .725), (.275, .754), (.209, .787), (.151, .821),
                     (.118, .821), (.118, .572), (.0, .572)],
              [IRON, INK, MARINE, NAVAL, MARINE, INK, LAGOON, TIDE, JADE,
               TIDE, OCEAN, LAGOON, MARINE, MARINE, NAVAL, IRON, IRON, TAR, INK], WOOD, 18)
        for y, r, d, tint in ((.072, .444, .036, GOLD), (.206, .299, .05, BRASS),
                              (.623, .287, .036, GOLD), (.73, .308, .042, BRASS),
                              (.81, .182, .048, GOLD)):
            if y < .6:
                disk(Y * y, r, d, tint, True, 18, I)
            else:
                # A real machined bore. No cap passes through the rising piston.
                inner = .114 if y > .79 else r - .045
                lathe(Y * y, [(inner, -.5 * d), (r - .008, -.5 * d), (r, -.3 * d),
                              (r, .3 * d), (r - .008, .5 * d), (inner, .5 * d), (inner, -.5 * d)],
                      tint, METAL, 18)
        for a in angles(7, .228):
            p = radial(a) * .355
            seat(p + .088 * Y, p + .121 * Y, .029, PALE, METAL, 6)
        # Copper bypass pipes join the cap to the lower reservoir.
        for sign in (-1., 1.):
            with at(scale=(sign, 1., 1.)):
                p = soften([(.286, .135, .0), (.384, .172, .0), (.405, .349, .0),
                            (.402, .593, .0), (.375, .662, .0), (.287, .692, .0)], 3)
                pipe(p, .049, COPPER, METAL, 8)
                for y in (.277, .557):
                    disk((.404, y, .0), .062, .067, GOLD, True, 9, I)
                with at((.216, .42, -.121), turn(2.073)):
                    tablet(ZERO, points(4, .121, .492) * [.72, 1.33], .039, PALE, METAL, .178)
    # Wheel bearing, dial and flanged outlet.
    disk((.0, HAND[1], -.248), .132, .137, LAGOON, False, 12)
    seat((.0, HAND[1], -.217), HAND, .082, GOLD, METAL, 10)
    with at((.0, .46, .308)):
        dial()
    outlet()


def pump_wheel():
    # The bearing faces inboard. The exposed handle turns clear of the pipes.
    with at(HAND, turn(pi)):
        hoop(ZERO, .262, .037, RIBBON, WOOD, 22, 7, FRONT)
        hoop(Z * .026, .279, .009, PETAL, WOOD, 22, 4, FRONT)
        for i, a in enumerate(angles(5)):
            with at(rotation=turn(roll=a)):
                seat(Y * .041, Y * .265, .023, GOLD, METAL, 6)
                seat(Y * .181, Y * .257, .032, BRASS, METAL, 7)
                if i:
                    stud(Y * .223 + Z * .033, .019, LIGHT)
                else:
                    # Turned walnut grip with a dark blue enamel cap.
                    lathe(Y * .197, [(.036, -.028), (.043, .011), (.035, .036), (.032, .069),
                          (.052, .093), (.061, .114), (.047, .133), (.0, .135)],
                          [BRASS, GOLD, WALNUT, SEPIA, MARINE, LAPIS, NAVAL, MARINE], WOOD, 10, FRONT)
                    stud((.0, .197, .137), .029, LIGHT, 8)
        disk(ZERO, .094, .092, GOLD, True, 11)
        disk(Z * .034, .071, .051, MARINE, False, 11)
        needle(Z * .061, .057, .42, LIGHT)


def pump_plunger():
    with at(ROD):
        # The steel piston never leaves the guide, even at full stroke.
        lathe(ZERO, [(.107, -.226), (.107, .008), (.154, .023),
                     (.161, .04), (.154, .067), (.0, .069)],
              [STEEL, IRON, COPPER, BRASS, LIGHT, GOLD], METAL, 13)
        lathe(ZERO, [(.128, .052), (.151, .081), (.148, .178), (.131, .221), (.084, .237)],
              ["373737", "606060", "858585", "707070", "424242"], BEACON, 14)
        lathe(ZERO, [(.138, .205), (.153, .22), (.127, .248),
                     (.064, .268), (.047, .291), (.024, .315), (.0, .317)],
              [BRASS, LIGHT, GOLD, BRASS, OCHRE, PALE, LIGHT], METAL, 13)
        for a in angles(4, .25 * pi):
            p = radial(a) * .144
            seat(p + Y * .045, p + Y * .221, .011, BRASS, METAL, 6)
