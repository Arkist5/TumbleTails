"""Low bulwarks, the two clear gun positions on each side and swinging coach lanterns."""
from dock import *  # noqa: F403
from islander import GUNS, LIGHTS, OPENING

RADIUS = .175
# The deadeyes sit directly below these two pairs of chain wales.
CABLES = ((-6.201, -5.021), (5.019, 6.183))


def baluster(p, color, knob=True):
    """Dark turned posts with a brass button that reads from the far end of the ship."""
    with at(p):
        lathe(ZERO, [(.154, -.017), (.158, .104), (.126, .142), (.116, .19), (.089, .249),
              (.117, .326), (.112, .407), (.142, .443), (.137, .511), (.0, .513)],
              [IRON, IRON, MARINE, color, color, color, MARINE, INK, MARINE, INK], OAK, 8)
        if knob:
            lathe(Y * .483, [(.152, .0), (.16, .043), (.154, .069), (.126, .128),
                                  (.084, .163), (.0, .177)],
                  [BRASS, GOLD, GOLD, LIGHT, GOLD, GOLD], GILT, 9)
        else:
            cap(Y * .469, .151, .055, GOLD, GILT, 9, I)


def panel(a, b, color, insignia):
    """A leather panel, gilded on both faces, suspended below a rounded handrail."""
    direction = b - a
    length = np.linalg.norm(direction)
    t = unit(direction)
    n = unit(np.cross(t, Y))
    mid = (a + b) * .5
    basis = np.column_stack([unit(np.cross(Y, n)), Y, n])
    with at(mid, basis):
        # Only the raised ends have panels. The middle of the ship has open rails.
        box(Y * .253, (length - .088, .319, .117), color, OAK, .033, n=1)
        for s in (-1., 1.):
            with at(Y * .252, turn(pi if s < 0 else .0)):
                if insignia:
                    tablet(Z * .061, points(4, .114, .442) * [1.743, 1.], .037, GOLD, GILT, .121)
                    rim(Z * .082, .041, MINT if color == MARINE else RED, OAK, 7)
                for side in (-1., 1.):
                    a0 = .213 if insignia else .042
                    b0 = .5 * length - .171
                    rod((side * a0, .0, .052), (side * b0, .0, .052), .021, MAPLE, GILT, 5)


def rail(p, color, ends, plain=()):
    # The deck corners are hard stations rather than one interpolated path. Keep the beam
    # exactly on those stations so that it meets the rounded posts at the ramp transitions.
    sweep(p + Y * .072, .209, .139, MARINE, OAK, .034)
    sweep(p + Y * .387, .173, .099, EBONY, OAK, .026)
    sweep(p + Y * .447, .211, .082, MAPLE, OAK, .03)
    for i, v in enumerate(p):
        if i not in plain:
            baluster(v, color)
    for i, (a, b) in enumerate(zip(p[:-1], p[1:])):
        if i in ends:
            panel(a, b, color, i % 2 == 0)
        else:
            p = np.array([a, (a + b) * .5, b]) + np.array([[.0, .311, .0], [.0, .203, .025], [.0, .311, .0]])
            pipe(soften(p, 3), .044, HEMP, OAK, 6)


def brackets(pivot, aft):
    """The eye on the hanging lantern is free to swing at the tip of a wrought hook."""
    root = np.array([STERN + .081, 1., 2.754]) if aft else edge(12.4, .0, -.109)
    head = pivot + Y * .149
    diff = (head - root) * [1., .0, 1.]
    with at(root):
        h = head[1] - root[1]
        a = math.atan2(diff[0], diff[2])
        d = np.linalg.norm(diff)
        lathe(ZERO, [(.159, .0), (.16, .536), (.133, .673), (.085, .781),
                     (.072, h - .497), (.093, h - .421), (.082, h - .303), (.0, h - .303)], MARINE, OAK, 10)
        for y, r, thick in ((.544, .169, .073), (.744, .124, .113), (h - .439, .108, .087)):
            cap(Y * y, r, thick, GOLD, GILT, 10, I)
        with at(rotation=turn(a)):
            arm = soften([(.0, h - .39, .0), (.0, h + .016, .0), (.0, h + .197, d * .313),
                          (.0, h + .196, d * .757), (.0, h + .104, d), (.0, h - .086, d)])
            pipe(arm, .067, MARINE, OAK, 7, anchor=X)
            curl = soften([(.0, h - .276, .0), (.0, h - .177, .207), (.0, h + .032, .286),
                           (.0, h + .019, .491), (.0, h - .104, .458), (.0, h - .09, .389)])
            pipe(curl, .041, GOLD, GILT, 6, anchor=X)
            cap(arm[-1], .081, .084, GOLD, GILT, 8, I)


def barrier(sign):
    color = MARINE if sign > 0 else "982838"
    # End posts are entirely outside the required 2.15 m opening.
    a, b = GUNS
    gap = .5 * OPENING + RADIUS
    with at(scale=(1., 1., sign)):
        aft = [STERN + .081, -14., -12.505, -11., -9.5, -8., CABLES[0][0], a - gap]
        mid = [a + gap, -.837, .837, b - gap]
        fore = [b + gap, CABLES[1][1], 8., 9.35, 10.7, 12.4, 13.8, BOW - .081]
        for x, ends, plain in ((aft, (0, 1, 2), ()), (mid, (), ()), (fore, (4, 5, 6), (5,))):
            p = edge(np.array(x), .0, -.114)
            rail(p, color, ends, plain)
        # The central post belongs to starboard. Both wooden beams end under that post.
        p = np.array([(STERN + .081, 1., z) for z in (.013, 1.347, 2.754)])
        rail(p, color, (0, 1), (2,) if sign > 0 else (0, 2))
        rod(p[-1] + Y * .42, edge(aft[0], .42, -.114), .079, TEAK, OAK, 7)
        brackets(np.array(LIGHTS["lantern_aft_starboard"]), True)
        brackets(np.array(LIGHTS["lantern_fore_starboard"]), False)


def port():
    barrier(-1)


def starboard():
    barrier(1)


def lantern(name):
    aft = "aft" in name
    with at(LIGHTS[name], turn(.23 if aft else -.143), 1. if aft else .879):
        hoop(Y * -.053, .121, .031, GOLD, GILT, 12, 5, ACROSS)
        # Six warmly lit panes framed in dark metal and a rolled brass lip.
        lathe(ZERO, [(.0, -1.156), (.086, -1.123), (.087, -1.056), (.216, -1.012),
                      (.254, -.933), (.254, -.881), (.211, -.867)],
              [GOLD, GOLD, BRASS, IRON, MARINE, GOLD, GOLD], GILT, 12)
        lathe(ZERO, [(.218, -.896), (.201, -.833), (.261, -.458), (.302, -.411)],
              ["ff952e", "ffdc7f", "fff68b", LIGHT], LAMP, 6)
        for a in angles(6):
            p = radial(a)
            rod(p * .216 - Y * .918, p * .302 - Y * .388, .029, IRON, GILT, 6)
            rod(p * .207 - Y * .766, p * .256 - Y * .547, .032, GOLD, GILT, 6)
        u = angles(6)
        for r, y, thick in ((.217, -.789, .014), (.278, -.524, .015)):
            pipe(plan(u, r, y), thick, BRASS, GILT, 6, loop=True, anchor=Y)
        lathe(Y * -.406, [(.0, -.04), (.334, -.027), (.349, .023), (.277, .061),
              (.213, .109), (.157, .186), (.086, .224), (.081, .291), (.0, .307)],
              [BRASS, GOLD, GOLD, IRON, MARINE, IRON, BRASS, GOLD, LIGHT], GILT, 12)
        cap(Y * -.334, .272, .047, BRASS, GILT, 9, I)
