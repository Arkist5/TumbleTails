"""The Islander's sewn patches. Work in flat sail coordinates, in metres.
Each applique is subdivided before lofting so it bends with the cloth at runtime.
"""
from dock import *  # noqa: F403
from crest import TOES, cushion

SEA = "0e4971"


def patch(outline, tint, z, steps=1, origin=None, bevel=.003):
    """A shallow padded patch with its visible side towards +Z."""
    p = np.asarray(outline, float)
    if np.sum(p[:, 0] * np.roll(p[:, 1], -1) - p[:, 1] * np.roll(p[:, 0], -1)) > 0:
        p = p[::-1]
    pivot = np.asarray(origin) if origin is not None else p.mean(0)
    radius = np.linspace(.0, 1., steps + 1)[:, None, None]
    xy = pivot + (p - pivot) * radius
    d = np.zeros(xy.shape[:2]) + z + bevel * (1. - radius[:, :, 0] ** 2)
    color = colour(tint) * (1.055 - .115 * radius ** 3)
    sheet(np.dstack([xy, d]), color, DUCK)


def drop(center, radii, tint, z, n=16, steps=2, tilt=.0):
    circle = np.array([np.sin(angles(n)), np.cos(angles(n))]).T * radii
    p = np.asarray(center) + circle @ turn(roll=tilt)[:2, :2].T
    patch(p, tint, z, steps, center)


def trim(path, t, base, tint, z, height=.009, loop=False):
    """Convex satin stitch. At most two small triangles on either side of the highlight."""
    p = np.asarray(path, float)
    guide = unit(np.roll(p, -1, 0) - np.roll(p, 1, 0)) if loop else unit(np.gradient(p, axis=0))
    margin = .5 * np.asarray(t)[..., None] * guide[:, ::-1] * [1., -1.]
    lines = np.array([p - margin, p, p + margin])
    relief = np.zeros(lines.shape[:2]) + np.array([z, z + height, z])[:, None]
    colors = np.array([colour(base), colour(tint), colour(base)])[:, None]
    sheet(np.dstack([lines, relief]), colors, DUCK, close=loop, flip=True)


def border(r, width, base, tint, z, n=60):
    a = angles(n)
    trim(r * np.column_stack([np.sin(a), np.cos(a)]), width, base, tint, z, loop=True)


def piping(r, weight, z, color, n, phase=.0):
    for a in angles(n, phase):
        with at((sin(a) * r, cos(a) * r, z), turn(roll=-a + .087)):
            face(ZERO, rounded(weight, weight * .331, weight * .147, 1), color, DUCK)


def coin(r, accents, small=False):
    """An indigo disk with scalloped gold cord and cream running stitches."""
    n = 48 if small else 68
    a = angles(n)
    v = np.column_stack([np.sin(a), np.cos(a)])
    # All the dark underlay, the inset edge and the central field share one grid.
    stops = ((.0, SEA), (.17, SEA), (.34, SEA), (.51, MARINE), (.66, MARINE), (.801, INK),
             (.873, INK), (.903, SEA), (.938, SEA), (.951, TAR), (.97, TAR), (1., SEA))
    q = np.array([k for k, _ in stops])[:, None, None]
    p = q * v * r
    paint = np.array([rgb(c) for _, c in stops])[:, None]
    sheet(np.dstack([p, .066 + np.zeros(p.shape[:2])]), paint, DUCK)
    border(.933 * r, .064 * r, GOLD, LIGHT, .08, n)
    border(.99 * r, .014 * r, MARINE, JADE, .072, n)
    piping(.861 * r, .036 * r, .081, PEARL, 54 if small else 74)
    for side in (-1, 1):
        with at(scale=(side, 1., 1.)):
            for x, y, d in accents:
                if x == .0 and side < .0:
                    continue
                patch(points(4, d, .33) * [1., 1.31] + [x, y], LIGHT, .081, 2)


def chew(angle, z):
    """One of the crossed dog biscuits. The forked ends are deliberately overlarge."""
    with at((.0, -.112, z), turn(roll=angle)):
        x = np.linspace(-1.882, 1.882, 18)
        r = .096 + .052 * (x / 1.882) ** 2
        trim(np.column_stack([x, x * .0]), r * 2., PEARL, MILK, .0, .009)
        for k in (1., -1.):
            for t in (1., -1.):
                drop((1.849 * k, .138 * t), (.197, .18), IVORY, .008 + .005 * t, 13)


def jolly():
    """The captain's paw. Scarf, star patch and grin match the carved lookout on the bow."""
    coin(2.57, ((.0, 1.944, .111), (1.664, .18, .13), (1.001, -1.682, .087),
                (.642, -1.844, .054), (1.728, -.367, .077)))
    chew(.638, .094)
    chew(-.638, .112)
    with at(Y * .266, turn(roll=.053), [1.438, 1.462, 1.]):
        pad = cushion()
        # Contrasting shadow between the emblem and the two chews.
        patch(pad * [1.102, 1.127] + [.0, .043], INK, .139, 6)
        patch(pad, IVORY, .16, 6)
        for x, y, rx, ry, tilt in TOES:
            drop((x, y), (rx + .037, ry + .041), INK, .143, 19, 3, tilt)
            drop((x, y), (rx, ry), MILK, .157, 19, 3, tilt)
        # Embroidered smile, warm cheek thread and a black button nose.
        for k in (-1., 1.):
            with at(scale=(k, 1., 1.)):
                p = soften([(.0, -.536), (.107, -.637), (.204, -.638), (.291, -.571)], 4)
                trim(p, .054, MARINE, INK, .197)
                drop((.287, -.579), .026, MARINE, .202, 9, 1)
                drop((.481, -.543), (.077, .039), PETAL, .193, 11, 1)
        drop((-.32, -.355), (.088, .129), INK, .191)
        drop((-.344, -.291), .025, MILK, .207, 9, 1)
        patch(curve([(-.099, -.482), (.0, -.459), (.107, -.489),
                     (.054, -.563), (-.019, -.566)], 3, loop=True), INK, .204, 2)
        # Leather star patch and the sloping cord that holds it on.
        trim(soften([(-.113, -.083), (.237, -.239), (.458, -.282), (.57, -.269)], 4),
             .073, TAR, EBONY, .196)
        drop((.31, -.333), (.197, .205), GOLD, .211, 19, 3)
        drop((.31, -.333), (.177, .184), INK, .222, 19, 3)
        patch(points(4, .122, .393, .116) + [.31, -.333], LIGHT, .237, 2)
        # A scarlet bandana, two split ends and a gilt bead under the knot.
        p = soften([(-.56, -.227), (-.404, -.129), (.01, -.064),
                    (.334, -.054), (.495, -.129)], 5)
        trim(p, .235, WINE, RED, .243, .019)
        trim(p + [0., .025], .148, RED, SCARLET, .25, .019)
        for q, spread, z in (([(-.512, -.197), (-.793, -.063), (-1.032, -.115)],
                              [.122, .167, .046], .253),
                             ([(-.532, -.212), (-.726, -.356), (-.933, -.474)],
                              [.107, .21, .068], .265)):
            trim(soften(q), soften(np.array(spread)[:, None])[:, 0], WINE, SCARLET, z)
        drop((-.542, -.187), (.129, .109), SCARLET, .278, 15, 2)
        drop((-.536, -.17), .041, LIGHT, .286, 10, 1)


def rose():
    """A two-tone compass rose, matching the inlay in the quarterdeck."""
    coin(1.87, ((1.244, .519, .091), (1.238, -.519, .081)), True)
    border(1.069, .102, BRASS, LIGHT, .099, 38)
    for i, a in enumerate(angles(8)):
        with at(rotation=turn(roll=a)):
            d = 1.499 if not i % 2 else 1.337
            w = .282 if not i % 2 else .202
            for side in (-1, 1):
                s = np.linspace(.0, 1., 8)
                x = side * w * (1. - s)
                y = .273 + (d - .273) * s
                mid = np.column_stack([.0 * s, y, .149 - .012 * s])
                edge = np.column_stack([x, y, .127 + .01 * s])
                tint = (MILK if side > 0 else GOLD) if not i % 2 else (LIGHT if side > 0 else BRASS)
                sheet([mid, edge], tint, DUCK, close=False, flip=side > 0)
    drop((.0, .0), .464, GOLD, .154, 23, 4)
    drop((.0, .0), .389, OCEAN, .17, 23, 4)
    drop((.0, .0), .287, JADE, .18, 19, 3)
    drop((-.099, .111), .09, MINT, .191, 12, 2)
