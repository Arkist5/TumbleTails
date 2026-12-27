"""Uninterrupted fighting surface. Real seams, beveled planks and inlaid marquetry."""
from dock import *  # noqa: F403

ROWS = 11
PITCH = 5.76 / ROWS
TAN = "dfa268"


def run(z):
    """Intersect a plank's straight inner edge with the two curved ends of the deck."""
    x, w = DECK[:, 0], DECK[:, 1]
    lo = np.interp(z, w[:5], x[:5])
    hi = np.interp(z, w[5:][::-1], x[5:][::-1])
    return lo, hi


def deck_surface(x, z, rise=.0):
    return np.stack([x, height(x) + rise, z], -1)


def brushed(x0, x1, z0, z1, stain, random):
    """A few tapered woodgrain strokes. Keep the contrast low under little paws."""
    if x1 - x0 < .711:
        return
    center = random.uniform(z0 + .117, z1 - .117)
    start = random.uniform(x0 + .14, x0 + .38 * (x1 - x0))
    end = random.uniform(x1 - .49 * (x1 - x0), x1 - .147)
    if end < start + .274 or min(width(start), width(end)) < center + .27:
        return
    u = np.linspace(.0, 1., 7)
    x = start + (end - start) * u
    grain = center + .019 * np.sin(9.73 * u + center * 3.) + .014 * np.cos(u * 6.2)
    r = .0034 + .01 * np.sin(pi * u)
    stain = mix(stain, WALNUT if center % .27 > .112 else PEACH, .203)
    sheet([deck_surface(x, grain + r, .004), deck_surface(x, grain - r, .004)], stain, OAK, close=False)


def plank(x0, x1, z0, z1, stain, random):
    """Sample long edges densely enough to bake contact shadows, including the ramp breaks."""
    cuts = [x for x in stations(x0, x1, .641) if x0 + .074 < x < x1 - .074]
    x = np.r_[x0, x0 + .034, cuts, x1 - .034, x1]
    outer = np.clip(width(x) - .043, z0 + .024, z1)
    # Round over the ends and the long edges separately. A darker edge defines the seam.
    t = np.asarray([.0, .0, .066, .252, .626, .934, 1., 1.])
    z = z0 + np.outer(outer - z0, t)
    bevel = np.array([-.079, -.028, -.003, .0, .0, -.003, -.028, -.079])
    y = height(x)[:, None] + bevel
    y[[0, -1]] -= .021
    p = np.stack([np.broadcast_to(x[:, None], y.shape), y, z], -1)
    brushed_oak = noise(p, [.672, .31, 11.92], 63)
    light = 1. + .077 * brushed_oak + .043 * np.sin(z * 43.2 + .841 * p[:, :, 0])
    c = colour(stain) * light[..., None]
    c[:, [0, 7]] *= .365
    c[:, [1, 6]] *= .862
    c[[0, -1]] *= .781
    sheet(p, c, OAK, close=False)
    if random.random() < .68:
        brushed(x0, x1, z0, z1, stain, random)
    # Flush oak plugs in some of the butt joints. No bright repeating metallic noise.
    if random.random() < .653 and min(outer[0], outer[-1]) > z1 - .052:
        x = x0 + .147
        slope = (height(x + .04) - height(x - .04)) / .08
        for z in (z0 + .116, z1 - .116):
            with at((x, height(x) + .004, z), turn(roll=math.atan(slope)) @ FRONT.T):
                rim(ZERO, .029, mix(stain, SEPIA, .522), OAK, 7)


def boards(s):
    random = np.random.default_rng(1042 + int(s))
    for i in range(ROWS):
        z0, z1 = i * PITCH + .008, (i + 1) * PITCH - .008
        a, b = run(z0 + .044)
        # Stagger the seams. No single plank folds at the crest or foot of a ramp.
        interior = [-11., -8., 8., 10.7]
        knots = [a] + [x for x in interior if a + .061 < x < b - .061] + [b]
        for first, last in zip(knots, knots[1:]):
            cuts = [first]
            if last - first > 5.4:
                current = first + random.uniform(1.278, 4.123)
                while current < last - 1.314:
                    cuts.append(current)
                    current += random.uniform(3.791, 5.406)
            cuts.append(last)
            for left, right in zip(cuts, cuts[1:]):
                amount = random.uniform(.189, .848) + .154 * (first > 8. or last < -8.)
                paint = mix("c77643", "f0af6e", amount)
                plank(left + .009, right - .009, z0, z1, paint, random)


def annulus(inner, outer, h, paint, n=64, kind=OAK):
    a = angles(n)
    ring = np.column_stack([np.cos(a), np.sin(a), np.zeros_like(a)])
    sheet([ring * outer + Z * h, ring * inner + Z * h], paint, kind)


def compass():
    """An eight-point wind rose of rosewood and pale ash, flush with the waist."""
    with at(rotation=FRONT.T):
        annulus(1.896, 1.963, .009, WALNUT)
        annulus(1.871, 1.898, .011, LIGHT, kind=GILT)
        annulus(1.727, 1.873, .009, "98513a")
        annulus(1.674, 1.729, .011, "f4bd73")
        annulus(1.527, 1.677, .009, "94563a")
        annulus(1.508, 1.533, .011, "d99756")
        rim(Z * .008, 1.51, TAN, OAK, 64)
        for i, a in enumerate(angles(48)):
            with at(rotation=turn(roll=a)):
                if i % 6:
                    y = 1.8
                    face((.0, y, .014), [(-.035, .0), (0., -.046), (.035, .0), (0., .046)], MAPLE)
                else:
                    rim((.0, 1.806, .016), .076, GOLD, GILT, 9)
                    rim((.0, 1.806, .018), .042, SHADOW, OAK, 8)
        # A low-contrast tonal motif so it reads as floor, even when the camera looks down.
        for i, a in enumerate(angles(8)):
            with at(rotation=turn(roll=a)):
                length = 1.672 if i % 2 == 0 else 1.279
                for s in (-1., 1.):
                    tint = ("904426" if i % 2 == 0 else "b26636") if s < 0 else "f5bb75"
                    face(Z * .015, [(.0, .21), (.214 * s, .516), (.0, length)], tint)
        rim(Z * .018, .674, WALNUT, OAK, 28)
        rim(Z * .02, .603, "dc8d48", OAK, 28)
        rim(Z * .023, .533, "995331", OAK, 28)
        face((.0, .0, .025), points(8, .456, .524), "efae5b")
        rim(Z * .027, .188, "c47537", OAK)
        rim(Z * .029, .113, LIGHT, GILT)


def transition(x):
    """Slim brass nosing at each change of gradient."""
    span = width(x) - .21
    z = np.linspace(-span, span, 17)
    for sign in (-1., 1.):
        a, b = sorted([x, x + sign * .077])
        p = np.vstack([np.full_like(z, a), np.full_like(z, b)])
        sheet(np.stack([p, height(p) + .006, np.broadcast_to(z, p.shape)], -1), "8b4931", OAK, close=False)
        a, b = sorted([x + sign * .039, x + sign * .06])
        p = np.vstack([np.full_like(z, a), np.full_like(z, b)])
        sheet(np.stack([p, height(p) + .011, np.broadcast_to(z, p.shape)], -1), MAPLE, GILT, close=False)
    for v in z[1:-1:2]:
        with at((x, height(x) + .013, v), FRONT.T):
            rim(ZERO, .037, GOLD, GILT, 7)


def border():
    x = stations()
    # Offset the trim in the deck plane. Its outside edge meets the rail posts.
    for outside, inside, color, kind in (
            (.0, -.247, SEPIA, OAK), (-.245, -.279, GOLD, GILT), (-.277, -.327, WALNUT, OAK)):
        sheet([edge(x, .008, outside), edge(x, .008, inside)], color, kind, close=False)
    for station in (-11., -8., 8., 10.7):
        for x in (station - .313, station + .313):
            with at(edge(x, .014, -.139), FRONT.T):
                rim(ZERO, .061, LIGHT, GILT, 8)


def deck():
    x = stations()
    sheet([edge(x, -.071), edge(x, -.071) * [1., 1., -1.]], EBONY, OAK, close=False)
    compass()
    for station in (-11., -8., 8., 10.7):
        transition(station)
    for s in (-1., 1.):
        with at(scale=(1., 1., s)):
            boards(s)
            border()
