"""Low-poly architectural strokes. Work in Godot axes, local fronts toward +Z.
The roofs use the same curves, colours and coordinate transforms as the bakery props.
"""
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "bakery"))
from sugar import (ACROSS, FRONT, I, X, Y, Z, ZERO, ambient, angles, at, colour, cos, curve, egg,
                   hoop, lathe, math, mix, model, noise, np, pi, pipe, plan, radial, rgb, sheet,
                   sin, smooth, tau, turn, unit, vertex_normals)  # noqa: E402

# These describe how sunlight bakes, not material slots in the finished GLB.
STONE, SHINE, GLASS, WARM, FLOWER, AIR, PAVING, FAR = range(8)
BASE = -13.
SUN = unit([-.58, .95, .52])
BONE, MILK, BUFF, BISQUE = "ffebc5", "fffaef", "e4b87d", "dd9362"
HONEY, GOLD, BRONZE, RUSSET = "ffe986", "f9aa39", "c47439", "944242"
ROUGE, BERRY, SALMON, BLUSH = "b62d43", "ee4055", "ff7866", "ffbbac"
LAGOON, MINT, VIRIDIAN, CYAN = "217483", "61c7ad", "2c967d", "7bd5de"
ROBIN, LAVENDER, COBALT, AMETHYST = "68b2e6", "a28ae1", "355ba4", "886399"
PINE, LEAF, CHART, LIME = "1c674f", "469357", "85bc53", "b7d550"
IRON, NIGHT, SHADOW, WINDOW = "3d384f", "232944", "53435d", "386387"
BRICK, TEAK, MAHOGANY = "c45339", "9d5a39", "68373d"
SLATES = ["396497", "506d94", "735982", "365480", "3b8589", "595988", "577baa"]
PLASTER = ["ffd398", "ffe5b2", "ffb388", "f6d2b7", "f2b38c", "ffd8be", "fff0ca", "f9b6a6"]
SHOP = [ROUGE, VIRIDIAN, COBALT, LAGOON, BERRY, MINT, AMETHYST, BRICK]
ACCENT = [BERRY, MINT, ROBIN, GOLD, SALMON, LAGOON, LAVENDER, ROUGE]

# Four separate vertices per face keep a crisp edge through the light bake.
QUAD = np.array([[0, 1, 2], [0, 2, 3]], np.int32)
SIDES = np.array([[0, 1, 5, 4], [1, 2, 6, 5], [2, 3, 7, 6], [3, 0, 4, 7],
                  [4, 5, 6, 7], [0, 3, 2, 1]], np.int32)
CUBE = (QUAD + np.arange(6, dtype=np.int32)[:, None, None] * 4).reshape(-1, 3)
CORNERS = np.array([[-1., 1.], [1., 1.], [1., -1.], [-1., -1.]]) * .5
BLOCK = np.vstack([np.column_stack([CORNERS[:, 0], np.full(4, h), CORNERS[:, 1]]) for h in (-.5, .5)])


def quad(points, paint, kind=STONE):
    model.batch(np.asarray(points, float), QUAD, np.broadcast_to(colour(paint), (4, 3)), kind)


def panel(pos, w, h, paint, kind=STONE, top=None):
    """A front face, with an optional lighter colour towards the lintel."""
    p = np.array(pos) + [[-w * .5, -h * .5, 0.], [w * .5, -h * .5, 0.],
                         [w * .5, h * .5, 0.], [-w * .5, h * .5, 0.]]
    quad(p, paint if top is None else [colour(paint)] * 2 + [colour(top)] * 2, kind)


def panel_grid(points, paints, kind=STONE):
    """Many independent quads for paving blocks, a railing, or the windows on the horizon."""
    p = np.asarray(points).reshape(-1, 4, 3)
    t = (QUAD + np.arange(len(p), dtype=np.int32)[:, None, None] * 4).reshape(-1, 3)
    col = np.broadcast_to(np.asarray(paints, float).reshape(-1, 1, 3), p.shape)
    model.batch(p.reshape(-1, 3), t, col.reshape(-1, 3), kind)


def face(pos, outline, paint, kind=STONE):
    """A star-shaped XY placard. Positive winding faces the square."""
    ring = np.asarray(outline, float)
    if np.sum(ring[:, 0] * np.roll(ring[:, 1], -1) - np.roll(ring[:, 0], -1) * ring[:, 1]) < 0:
        ring = ring[::-1]
    p = np.column_stack([np.vstack([ring, ring.mean(0)]), np.zeros(len(ring) + 1)]) + pos
    t = np.arange(len(ring), dtype=np.int32)
    model.batch(p, np.column_stack([t, np.roll(t, -1), 0 * t + len(t)]),
                np.broadcast_to(colour(paint), p.shape), kind)


def tile(pos, size, paint, kind=STONE, rotation=I, underside=False, top=None):
    p = (BLOCK * np.asarray(size)) @ rotation.T + pos
    walls = SIDES if underside else SIDES[:5]
    vertices = p[walls].reshape(-1, 3)
    col = np.broadcast_to(colour(paint), vertices.shape)
    if top is not None:
        col = col.copy()
        col[walls.ravel() >= 4] = colour(top)
    model.batch(vertices, CUBE[:len(walls) * 2], col, kind)


def roof(pos, size, inset, paint, kind=STONE, rise=None):
    """Hipped mansard. The eave and the crown can have different pitches."""
    p = BLOCK * size
    p[4:, (0, 2)] -= CORNERS * (np.asarray(inset) * 2.)
    if rise is not None:
        p[4:, 0] += rise
    points = (p + pos)[SIDES[:5]].reshape(-1, 3)
    model.batch(points, CUBE[:10], np.broadcast_to(colour(paint), points.shape), kind)


def beam(a, b, width, paint, depth=None, kind=STONE):
    """Rectangular member with local depth approximately along Z."""
    d = np.asarray(b) - a
    y = unit(d)
    x = unit(np.cross(y, Z if abs(y[2]) < .995 else X))
    basis = np.column_stack([x, y, np.cross(x, y)])
    tile(.5 * (np.asarray(a) + b), (width, np.linalg.norm(d), depth or width), paint, kind, basis, True)


def wheel(pos, radius, depth, paint, kind=STONE, n=18, rotation=FRONT):
    lathe(pos, [(.0, -depth * .5), (radius, -depth * .5), (radius, depth * .5),
                (.0, depth * .5)], paint, kind, n, rotation)


def disk(pos, radius, paint, kind=STONE, n=16):
    a = angles(n)
    face(pos, np.column_stack([np.sin(a), np.cos(a)]) * radius, paint, kind)


def star(pos, radius, paint=HONEY, arms=5, kind=SHINE):
    a = angles(arms * 2)
    r = np.where(np.arange(len(a)) % 2, .415, 1.) * radius
    face(pos, np.column_stack([r * np.sin(a), r * np.cos(a)]), paint, kind)


def arch(w, h, cap, n=8):
    a = np.linspace(0., pi, n + 1)
    top = np.column_stack([.5 * w * np.cos(a), h - cap + cap * np.sin(a)])
    return np.vstack([[-w * .5, 0.], [w * .5, 0.], top])


def silhouette(path, z, thickness, paint, kind=STONE):
    """Extrude a vertical outline. End caps are kept separate for a flat bevel."""
    p = np.asarray(path)
    if np.sum(p[:, 0] * np.roll(p[:, 1], -1) - np.roll(p[:, 0], -1) * p[:, 1]) < 0:
        p = p[::-1]
    points = np.column_stack([p, np.zeros(len(p))])
    sheet([points + Z * (z - .5 * thickness), points + Z * (z + .5 * thickness)], paint, kind)
    face(Z * (z + .5 * thickness), p, paint, kind)
    with at((0., 0., z - .5 * thickness), turn(pi)):
        face(ZERO, p * [-1., 1.], paint, kind)


def strip(pos, width, depth, paint, kind=STONE):
    p = CORNERS * [width, depth]
    quad(np.column_stack([p[:, 0], np.zeros(4), p[:, 1]]) + pos, paint, kind)


def toward(x, z):
    """A facade facing the player at the centre of the square."""
    return turn(math.atan2(-x, -z))


def tuft(pos, size, paint, n=7, rows=4):
    egg(pos, size, paint, FLOWER, n, rows)


def seed_fan(pos, width, paint, random, count=5):
    """A few plumes of herb, curved away from the stem."""
    for a in angles(count, random.uniform(0, pi)):
        h = random.uniform(.55, 1.05) * width
        blade = radial(a) * h
        perp = np.cross(Y, blade) * .175
        p = np.array(pos) + [[.0, .0, .0], blade * .33 + Y * (.49 * h) - perp,
                             blade * .85 + Y * (.729 * h), blade * .33 + Y * (.49 * h) + perp]
        quad(p, paint, FLOWER)
        quad(p[::-1] - Y * .005, PINE, FLOWER)
