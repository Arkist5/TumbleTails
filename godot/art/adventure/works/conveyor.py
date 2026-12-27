"""Two working belts. They share the same 80 cm link pitch and drum speed.

The frame is static. Spin the two roller roots by -travel_m / .8 around Z.
Keep travel_m continuous for the rollers, only reducing it mod path_m for the
tread shader. Vertex albedo lives in COLOR. The UVs store arc length and radius.
Use uncompressed coordinates. The following is the Godot spatial vertex stage.

    uniform float path_m = 27.2; // use 14.4 for belt_short
    uniform float travel_m = 0.0;
    vec3 track(float m) {
        float h = path_m * 0.5;
        float a = (h - PI * 0.8) * 0.5;
        float k = mod(m, path_m);
        float d = k < h ? 1.0 : -1.0;
        float f = mod(k, h);
        float t = max(f - 2.0 * a, 0.0) / 0.8;
        return vec3(min(f, 2.0 * a) - a, sin(t), cos(t)) * d;
    }
    void vertex() {
        float m = UV.x * path_m;
        vec3 a = track(m);
        vec3 b = track(m + travel_m);
        VERTEX.xy = vec2(b.x, -0.812) + UV.y * b.yz;
        float c = dot(a.yz, b.yz);
        float s = dot(vec2(a.z, -a.y), b.yz);
        NORMAL.xy = mat2(vec2(c, -s), vec2(s, c)) * NORMAL.xy;
    }
"""
from jig import *  # noqa: F403


def track(s, length):
    h = length * .5
    a = (h - pi * RADIUS) * .5
    k = np.mod(s, length)
    d = np.where(k < h, 1., -1.)
    f = np.mod(k, h)
    theta = np.maximum(f - 2. * a, .0) / RADIUS
    return np.stack([np.minimum(f, 2. * a) - a, np.sin(theta), np.cos(theta)], -1) * d[:, None]


def deform(v, normal, uv, length, travel):
    """Reference implementation for inspection and clearance sweeps."""
    m = uv[:, 0] * length
    a = track(m, length)
    b = track(m + travel, length)
    p = v.copy()
    p[:, 0] = b[:, 0] + uv[:, 1] * b[:, 1]
    p[:, 1] = AXLE + uv[:, 1] * b[:, 2]
    if normal is None:
        return p, None
    c = a[:, 1] * b[:, 1] + a[:, 2] * b[:, 2]
    s = a[:, 2] * b[:, 1] - a[:, 1] * b[:, 2]
    nx, ny, nz = normal.T
    return p, np.stack([c * nx + s * ny, -s * nx + c * ny, nz], -1)


def project(v, length):
    uv = v[:, :2].copy()
    uv[:, 0] /= length
    return deform(v, None, uv, length, .0)[0], uv


# Cut every stencil and surface along the same bend lines. This keeps all the
# little inlays on the rubber, including the frame where a corner enters the turn.
KNOTS = np.array([-.388, -.35, -.316, -.164, -.008, .152, .316, .35, .388])
LANDS = KNOTS[2:-2]


def ribbon(s, inner, outer, r, color):
    # Columns along +Z followed by rows along +X. The printed patch faces +Y.
    z = np.broadcast_to(outer, s.shape)
    line = np.column_stack([s, np.full_like(s, r), z])
    inside = line.copy()
    inside[:, 2] = inner
    sheet(np.stack([inside, line], 1), color, RUBBER, close=False)


def link(index):
    shade = ("3b6585", "446f8e")[index % 2]
    shoulder = ("245c73", "286779")[index % 2]
    rim_z = np.array([-REACH, -REACH, -2.441, -2.274, -2.113,
                      2.113, 2.274, 2.441, REACH, REACH])
    r = np.array([.71, .766, .809, .812, .812, .812, .812, .809, .766, .71])
    paint = [INK, IRON, PETROL, shoulder, shade, shade, shoulder, PETROL, IRON, INK]
    edge = np.zeros_like(KNOTS)
    edge[[0, -1]], edge[[1, -2]] = .044, .006
    radii = r - edge[:, None] * np.array([.0, .21, .813, 1., 1., 1., 1., .813, .21, .0])
    p = np.stack(np.broadcast_arrays(KNOTS[:, None], radii, rim_z), -1)
    tone = 1. - 8.172 * edge
    col = np.array([rgb(shade) for shade in paint])[None] * tone[:, None, None]
    sheet(p, col, RUBBER)
    # Seal both ends down to the continuous drive web.
    k = np.arange(len(r), dtype=np.int32)
    f = np.column_stack([k, np.roll(k, -1), np.full_like(k, len(r))])
    for end in (0, -1):
        rings = np.vstack([p[end], p[end].mean(0)])
        model.batch(rings, f if end == -1 else f[:, ::-1], np.broadcast_to(rgb(INK), rings.shape), RUBBER)

    for side in (-1., 1.):
        with at(scale=[1., 1., side]):
            if index % 2:
                # One bold ivory-on-aqua chevron every two links.
                outer = [1.112, .938, .649, .318, .0]
                inner = [.864, .491, .0, .0, .0]
                ribbon(LANDS, inner, outer, .821, mix("82d4ca", FOAM, [.0, .394, .723, 1., 1.])[:, None])
            # A broken edge line and a single inset pin on either side.
            ribbon(LANDS, [2.218, 2.164, 2.164, 2.164, 2.218], [2.246, 2.293, 2.293, 2.293, 2.246],
                   .818, "68b6bd" if index % 2 else "5696a8")
            with at([.0, .82, 1.867], UP):
                rim(ZERO, .067, INK, RUBBER, 8)
                rim(Z * .005, .043, "88bdbf", RUBBER, 7)


def tread(length):
    start = len(model.v)
    count = round(length / PITCH)
    # The continuous web prevents glimpses of the internal drive through the links.
    s = np.linspace(0., length, count * 5, endpoint=False)
    section = [[.69, -2.409], [.715, -2.409], [.715, 2.409], [.69, 2.409]]
    rows = np.stack([np.column_stack([s, .0 * s + r, .0 * s + z]) for r, z in section], 1)
    sheet(rows, IRON, RUBBER, loop=True)
    for k in range(count):
        with at(X * (k + .5) * PITCH):
            link(k)
    wrap(start, lambda v: project(v, length))


def roller(pivot):
    """One lathed gas-blue drum with brass cheeks and a five-spoke star key."""
    with at(pivot):
        lathe(ZERO, [(.0, -2.459), (.612, -2.459), (.675, -2.372),
                     (.675, 2.372), (.612, 2.459), (.0, 2.459)],
              [PETROL, TEAL, IRON, IRON, TEAL, PETROL], TURNED, 28, FRONT)
        for side in (-1., 1.):
            with at(scale=[1., 1., side]):
                lathe(ZERO, [(.143, 2.437), (.143, 3.011), (.522, 3.011), (.576, 3.062),
                             (.576, 3.124), (.531, 3.163), (.446, 3.163), (.411, 3.121),
                             (.0, 3.121)],
                      [BRONZE, GOLD, COPPER, BRONZE, GOLD, GILT, BRONZE, INK, PETROL], TURNED, 28, FRONT)
                for i, a in enumerate(angles(5)):
                    with at(Z * 3.129, turn(roll=a)):
                        face(Y * .291, [[-.075, .051], [.13, .096], [.146, .054],
                                       [-.034, -.112], [-.118, -.062]], GOLD, TURNED)
                        if i == 0:
                            rim([.0, .491, .037], .051, INK, TURNED, 12)
                            rim([.0, .491, .041], .04, CYAN, TURNED, 12)
                        else:
                            rim([.0, .491, .037], .028, UMBER, TURNED, 7)
                lathe(ZERO, [(.229, 3.113), (.214, 3.172), (.18, 3.188), (.0, 3.188)],
                      [COPPER, GOLD, BUTTER, GOLD], TURNED, 15, FRONT)
                face(Z * 3.194, points(5, .146, .557), COPPER, TURNED)


def draw(key):
    base = next(k for k in BELTS if key.startswith(k))
    if key == base:
        chassis(PIVOTS[base + "_right"][0], RUN if key == "belt_long" else RUN * .5)
    elif key.endswith("_tread"):
        tread(BELTS[base])
    else:
        roller(PIVOTS[key])


def transfer(a, half):
    """Two comb plates shelter the turnaround. Leave room for a moving pin head."""
    for end in (-1., 1.):
        with at(scale=[end, 1., 1.]):
            x = a + .082
            w = half - x
            rail([x + w * .5, .039, .0], (w, .036, 5.282), .049, .015, GOLD, METAL, 2)
            # Close the eye-level gap to the neighbouring tile. The roller curves
            # away under this overhang, leaving the return run visible below.
            rail([half - .086, -.062, .0], (.172, .194, 4.997), .061, .021, TEAL, n=2)
            for side in (-1., 1.):
                with at([x + w * .5, .0, side * 2.618]):
                    rail(Y * .007, (w - .036, .083, .228), .091, .027, BRONZE, METAL)
                    with at(Y * .06, UP):
                        inlay(ZERO, (.44, .052), GILT, METAL, .021)
            with at([x + w * .575, .061, .0], UP):
                inlay(ZERO, (.461, 4.782), TEAL, PAINT, .064)
                inlay(Z * .003, (.272, 4.616), PETROL, PAINT, .054)
                for side in (-1., 1.):
                    screw([.0, side * 2.157, .006], .087, n=10)
                # Recessed diagonal striations across the end of the travel path.
                for i in range(-8, 9):
                    with at([.0, i * .228, .007], turn(roll=-.479)):
                        inlay(ZERO, (.171, .072), TEAL, PAINT, .017)
            # The comb fingers are gold at their tips, with a little burnt copper between.
            for z in np.linspace(-2.284, 2.284, 21):
                with at([x + .123, .061, z], UP):
                    inlay(ZERO, (.132, .041), BRONZE, METAL, .013)


def seam(a, half):
    # Slim walkable rails. Running stitches match the other two tile types.
    rail([.0, -.094, 2.856], (2. * half, .188, .688), .145, .058, AZURE, n=3)
    rail([.0, -.031, 2.611], (2. * half - .182, .096, .142), .069, .027, GOLD, METAL, 2)
    with at([.0, .005, 2.934], UP):
        for i in range(1, 21 if half > RUN * .51 else 9):
            for side in (-1., 1.):
                inlay([side * (i * .254 + .159), .0, .0], (.155, .036), BUTTER, PAINT, .014)
        clock_star(ZERO, [.153, .118, 1.], GILT)
        for side in (-1., 1.):
            rim([side * .244, .0, .0], .026, GOLD, METAL, 7)
            for x in [a + .535, a + .159]:
                screw([side * x, .0, .0], .118, n=12)


def bearing(a):
    with at([a, AXLE, .0]):
        # The axle passes completely through this bushing without meeting a static face.
        lathe(ZERO, [(.18, 2.557), (.552, 2.557), (.654, 2.68), (.685, 2.75),
                     (.685, 2.948), (.633, 2.991), (.18, 2.991), (.18, 2.557)],
              [IRON, PETROL, TEAL, TEAL, PETROL, INK, STEEL, IRON], PAINT, 24, FRONT)
        lathe(ZERO, [(.613, 2.976), (.618, 3.003), (.617, 3.054),
                     (.601, 3.072)], [UMBER, COPPER, GOLD, BRONZE], METAL, 24, FRONT)


def apron(a):
    # A stepped cabinet between the bearings with a brass maker's plate.
    width = 2. * a - .906
    rail([.0, -.773, 2.813], (width, 1.33, .521), .231, .084, PETROL, n=2)
    rail([.0, -.341, 2.887], (width - .183, .175, .566), .087, .053, GOLD, METAL)
    rail([.0, -1.293, 2.917], (width - .128, .192, .48), .091, .051, BRONZE, METAL)
    with at([.0, -.822, 3.097], FRONT):
        rail(ZERO, (width - .362, .142, .842), .272, .044, TEAL, n=3, bottom=False)
        rail(Y * .053, (width - .529, .086, .664), .258, .029, IRON, n=2, bottom=False)
    with at([.0, -.822, 3.194]):
        face(Z * .001, points(12, .382, .852), BRONZE, METAL)
        rim(Z * .003, .29, TEAL, PAINT, 18)
        face(Z * .005, points(5, .227), GILT, METAL)
    # Rounded vents cast intermittent highlights, like the teeth of a rack.
    for side in (-1., 1.):
        with at(scale=[side, 1., 1.]):
            with at([width * .5 - .512, -.826, 3.194], scale=[1., 1., .199]):
                screw(ZERO, .124, n=10)
            count = 9 if a > 3. else 2
            for x in np.linspace(.639, width * .5 - .894, count):
                with at([x, -.814, 3.194], turn(roll=-.435)):
                    inlay(Z * .001, (.217, .369), PETROL, PAINT, .082)
                    inlay(Z * .004, (.178, .263), TEAL, PAINT, .052)


def trestle(x):
    rail([x, -1.866, .0], (.754, .346, 5.979), .184, .059, INK, n=2)
    for side in (-1., 1.):
        with at([x, .0, .0], scale=[1., 1., side]):
            rail([.0, -1.523, 2.787], (.619, .522, .493), .114, .057, COPPER, METAL)
            rail([.0, -1.762, 2.851], (.827, .271, .451), .087, .062, GOLD, METAL)
            screw([.0, -1.751, 3.079], .083, n=10)
            with at(Z * 2.027):
                lathe(ZERO, [(.0, -2.934), (.397, -2.934), (.452, -2.867), (.452, -2.688),
                             (.316, -2.619), (.316, -2.229), (.503, -2.149), (.498, -1.967)],
                      [IRON, BRONZE, GOLD, BRONZE, COPPER, BUTTER, COPPER, UMBER], METAL, 12)
                lathe(ZERO, [(.316, -2.421), (.397, -2.39), (.405, -2.19),
                             (.511, -2.143), (.509, -2.011)], [IRON, PETROL, INK, TEAL, BLACK], PAINT, 12)


def chassis(a, half):
    transfer(a, half)
    for side in (-1., 1.):
        with at(rotation=turn(pi if side < 0 else .0)):
            seam(a, half)
            bearing(a)
            bearing(-a)
            apron(a)
        trestle(side * (a - .844))
