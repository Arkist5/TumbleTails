"""The standing and running rig. All attachment points are in the ship's rest space."""
from dock import *  # noqa: F403
from bulwarks import CABLES
from canvas import Canvas, CLEW, LEAD, TACK, THROAT
from spars import COLLAR, PEAK, SETS, STAFF, mast

CORD, BROWN, FLAX = "aa6642", "623830", "e8b16b"
# The yards are braced round. On starboard the chain plates are set farther aft,
# to pass behind those yards and leave both gun ports unobstructed.
WALES = ((-9.273, -8.154), (1.146, 2.31))
SHEETS = {(-1, 0): -.837, (-1, 1): 8., (1, 0): -11., (1, 1): .837}


def eye(pos):
    """A tarred wooden deadeye, three eyes and a braided sling."""
    with at(pos):
        cap(ZERO, .138, .119, WALNUT, OAK, 10)
        hoop(ZERO, .138, .024, CORD, OAK, 10, 5, FRONT)
        for a in angles(3, pi):
            p = np.array([sin(a), cos(a), 0.]) * .071
            for d in (1., -1.):
                with at(p, turn(pi if d < 0 else 0.)):
                    rim(Z * .061, .033, TAR, OAK, 7)


def shackle(x, side):
    foot = edge(x, .0, .042)
    with at(foot * [1., 1., side], scale=(1., 1., side)):
        # A small bronze chain plate right outside the low handrail.
        box(Y * .157, (.116, .942, .092), MARINE, OAK, .028, n=1)
        for h in (-.221, .019, .423):
            cap(Y * h + Z * .052, .047, .056, GOLD, GILT, 7)
        cap(Y * .52, .101, .069, GOLD, GILT, 9, I)
        eye(Y * .691)
        eye(Y * 1.237)
        for u in (-.073, .0, .073):
            rod((u, .717, .029), (u, 1.189, .029), .023, FLAX, OAK, 5)
        rod((-.123, .954, .041), (.118, .954, .041), .041, BRASS, GILT, 7)
        rod(Y * 1.33, Y * 1.535, .066, BROWN, OAK, 6)
        lash(Y * 1.478, .073, .172, 4, LINEN, n=9, sides=5)
    return (foot + Y * 1.482) * [1., 1., side]


def line(a, b, radius=.037, tint=CORD, sag=.0, steps=8):
    a, b = np.asarray(a), np.asarray(b)
    if not sag:
        rod(a, b, radius, tint, OAK, 6)
    else:
        t = np.linspace(.0, 1., steps + 1)[:, None]
        p = a + (b - a) * t - Y * sag * np.sin(pi * t)
        pipe(p, radius, tint, OAK, 6)


def bind(a, b, r, l=.151, paint=LINEN):
    axis = unit(b - a)
    cap(a + axis * (l * .5), r, l, paint, OAK, 8, orient(axis))


def shrouds(i, side):
    bases = []
    heads = []
    for j, x in enumerate((CABLES if side < 0 else WALES)[i]):
        p = shackle(x, side)
        head = mast(i, COLLAR[i] - .44)
        q = head + [-.263 + .221 * j, .0, side * .17]
        # Bridge from each sling to the iron collar, including the aft pair
        # where the timber has narrowed below the diameter of the spreader.
        rod(head, q, .062, BRASS, GILT, 8)
        cap(q, .079, .116, GOLD, GILT, 9, I)
        bases.append(p)
        heads.append(q)
        line(p, q, .056, BROWN)
        bind(q + unit(p - q) * .266, p, .067, .233, RED)
    # Slight slack in the ratlines, warm light at each end. Keep them high
    # enough to clear an animal standing at the edge of the quarterdeck.
    for y in np.arange(max(p[1] for p in bases) + .724, heads[0][1] - .759, .526):
        a, b = (p + (q - p) * (y - p[1]) / (q[1] - p[1]) for p, q in zip(bases, heads))
        line(a, b, .027, CORD, .041, 3)
        for p in (a, b):
            rod(p - Y * .033, p + Y * .033, .067, FLAX, OAK, 6)


def rig(side):
    heel = shackle(-14., side)
    head = mast(0, 16.468) + [-.101, .0, side * .057]
    line(heel, head, .047, BROWN)
    bind(heel, head, .083, .241)
    bind(heel + .254 * unit(head - heel), head, .069, .083, RED)
    for i in (0, 1):
        shrouds(i, side)
        # The lower corner of each sail is hauled aft to a pin on the rail.
        # The top sails are sheeted directly to the yard below.
        for yard in SETS[i]:
            cloth = Canvas(yard)
            clew = cloth.project(np.array([[-side * cloth.w, -cloth.h, .0]]))[0][0]
            lower = SETS[i][0]
            b = lower.point(-side * (yard.clew - .147)) if yard.upper else (
                edge(SHEETS[side, i], .57, -.023) * [1., 1., side])
            if i == 1 and side < 0 and not yard.upper:
                root = edge(SHEETS[side, i], .49, -.112) * [1., 1., side]
                b = b + [.0, .147, -.109]
                rod(root, b, .073, BRASS, GILT, 8)
                cap(b, .098, .112, GOLD, GILT, 9)
            line(clew, b, .032, CORD, .05)
            bind(clew, b, .056)
            bind(b, clew, .059, .159, BRASS)
            # Lift from the end of the spar to the masthead.
            a = yard.point(-side * (yard.span - .22))
            if yard.upper:
                b = mast(i, PEAK[i] - .418) + .131 * yard.normal
            else:
                b = mast(i, COLLAR[i] + (.616 if not i else .392)) + .027 * yard.normal
            line(a, b, .035, BROWN, .061, 7)
            bind(a, b, .047, .209)


def port_lines():
    rig(-1)


def starboard_lines():
    rig(1)


def stays():
    for i, h in enumerate(COLLAR):
        cap(mast(i, h - .441), STAFF[i] * .819, .23, MARINE, OAK, 14, I)
        for offset in (-.542, -.338):
            cap(mast(i, h + offset), STAFF[i] * .86, .042, GOLD, GILT, 14, I)
    # The upper line is just to port of the foremast, so the two signal flags
    # fly freely above the lower yard. A lesser stay runs in the gap between sails.
    a = mast(0, 17.625)
    b = SETS[1][1].point(.89) + .073 * Y
    line(a, b, .046, BROWN, .163, 13)
    bind(b, a, .069, .272)
    a = mast(0, 12.917)
    b = mast(1, 10.45)
    line(a, b, .035, CORD, .076, 9)
    # Forestay, bolt rope, brass hanks and a sheet made fast below the foresail.
    a, b = LEAD
    cap(mast(1, a[1]), .171, .203, MARINE, OAK, 11, I)
    rod(mast(1, a[1]), a, .081, BRASS, GILT, 8, .019)
    # The short cathead carries the tack clear of the bow, above a player's ears.
    root = edge(13.8, .172, -.007) * [1., 1., -1.]
    with at(root):
        lathe(ZERO, [(.143, .0), (.172, .143), (.112, .352), (.123, .728), (.071, .916)],
              [MARINE, INK, MARINE, NAVAL, NAVAL], OAK, 11)
        for y, r in ((.397, .128), (.703, .138)):
            cap(Y * y, r, .083, GOLD, GILT, 11, I)
    bracket = soften([root + Y * .651, root + Y * .924,
                      b + [-.223, -.06, .0], b], 4)
    pipe(bracket, .084, NAVAL, OAK, 9)
    rod(root + Y * .524, b - Y * .104, .046, BRASS, GILT, 6)
    cap(b, .143, .173, GOLD, GILT, 10)
    for angle in (.0, pi):
        with at(b, turn(angle)):
            rim(Z * .089, .079, MARINE, OAK, 8)
    line(a, b, .049, BROWN)
    bind(a, b, .069, .269)
    bind(b, a, .081, .272)
    for t in np.linspace(.011, .99, 9):
        p = THROAT + (TACK - THROAT) * t
        cap(p, .079, .09, GOLD, GILT, 9, orient(b - a))
    anchor = mast(1, 4.412) + [.092, .0, -.147]
    line(CLEW, anchor, .039, BROWN, .083, 7)
    bind(CLEW, anchor, .062)
    bind(anchor, CLEW, .068, .294)
