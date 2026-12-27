"""Common dimensions, inlays and finishes for the toy works. Godot axes, metres."""
import json
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "frigate"))
from dock import (FRONT, I, X, Y, Z, ZERO, ambient, angles, at, colour, cos,
                  egg, face, lathe, math, mix, model, motion, np, pi, pipe,
                  plan, points, quad, radial, radians, relief, rgb, rim, rounded, sheet, sin,
                  tablet, tau, turn, vertex_normals, wrap)  # noqa: E402


OUT = Path(__file__).resolve().parents[3] / "adventure/factory/works.glb"
TILES = ("deck", "press")
BELTS = {"belt_long": 27.2, "belt_short": 14.4}
CONVEYORS = tuple(k + suffix for k in BELTS for suffix in ("", "_tread", "_left", "_right"))
SWITCH = ("shutdown", "shutdown_cap", "shutdown_1", "shutdown_2", "shutdown_3")
PRIZE = ("crate",) + tuple("crate_" + str(i) for i in range(1, 7))
NAMES = TILES + CONVEYORS + SWITCH + PRIZE
RUN = 6.4
REACH = 2.48
AXLE = -.812
RADIUS = .8
PITCH = .8
STROKE = .16
HALF = .725
UP = turn(pitch=-pi / 2)
WALLS = (I, turn(pi), turn(pi / 2), turn(-pi / 2), UP, FRONT)
PIVOTS = {"shutdown_cap": Y * .68}
for i, basis in enumerate(WALLS):
    PIVOTS[PRIZE[i + 1]] = basis @ Z * .636
for key, length in BELTS.items():
    offset = (length - tau * RADIUS) / 4
    PIVOTS[key + "_left"] = np.array([-offset, AXLE, .0])
    PIVOTS[key + "_right"] = np.array([offset, AXLE, .0])

PAINT = "Works • brushed shellac"
METAL = "Works • spun brass"
RUBBER = "Works • tread"
TURNED = "Works • spindle"
LACQUER = "Works • lacquer"
CAP = "Works • cap"
HALO = "Works • halo"
BULB = "Works • lamp"
SURFACES = {
    PAINT: (.436, .062),
    METAL: (.312, .525),
    RUBBER: (.553, .043),
    TURNED: (.32, .389),
    LACQUER: (.269, .128),
    CAP: (.211, .037),
    HALO: (.241, .044),
    BULB: (.224, .092),
}
# Base colour factor multiplies neutral lacquer relief. Override in game to change state.
TINT = {CAP: "eb1729", HALO: "ff4d1d", BULB: "ffd23c"}
LUMEN = {HALO: ("ff3617", 1.64), BULB: ("ffbb24", 1.52)}
BLACK, STEEL, INK, IRON = "171832", "344061", "1b2b49", "242d47"
PETROL, TEAL, AZURE, CYAN = "124258", "0a6471", "167f88", "34b9b4"
FOAM = "e4fff0"
EBONY, WALNUT, CHERRY, PECAN = "452334", "75382a", "a85428", "b26e41"
HONEY, MAPLE, OAT = "da8e47", "c87939", "efa965"
UMBER, COPPER, BRONZE, GOLD = "75342d", "b85926", "ce7928", "f6ab3e"
GILT, LIME, BUTTER, CREAM = "ffcb56", "ffe379", "ffe1a2", "fff6cf"
PLUM, VIOLET, IRIS = "3c244d", "6235ac", "8242d4"


def parameters():
    result = {
        "tile_m": RUN, "ram_radius_m": 2.2,
        "belt": {},
        "shutdown": {
            "stroke_m": STROKE, "cap": CAP, "halo": HALO, "lamp": BULB,
            "lamp_order": list(SWITCH[2:]), "height_m": 1.05, "radius_m": .8,
        },
        "crate": {"half_extent_m": HALF, "pieces": list(PRIZE[1:])},
        "origins": {k: PIVOTS.get(k, ZERO).round(7).tolist() for k in NAMES},
    }
    for k, length in BELTS.items():
        result["belt"][k] = {
            "length_m": round((length - 1.6) * .5, 1), "path_m": length,
            "roller_m": RADIUS, "pitch_m": PITCH, "half_width_m": REACH,
            "axle_y_m": AXLE, "axle_x_m": round(PIVOTS[k + "_right"][0], 7),
            "tread": k + "_tread", "rollers": [k + "_left", k + "_right"],
        }
    return result


def write_constants(target):
    target.with_suffix(".json").write_text(json.dumps(parameters(), indent=2) + "\n", encoding="utf8")


def rectangle(pos, profile, paint, kind=PAINT, n=2, lid=True, bottom=True):
    """Stack rounded rings around Y. Trim can span the same plane without decals."""
    rows = []
    colors = []
    if not isinstance(paint, list):
        paint = [paint] * len(profile)
    assert len(profile) == len(paint)
    for (width, depth, r, y), c in zip(profile, paint):
        ring = rounded(width, depth, r, n)
        rows.append(np.column_stack([ring[:, 0], np.full(len(ring), y), ring[:, 1]]))
        colors.append(colour(c))
    if bottom:
        rows.insert(0, np.broadcast_to(Y * profile[0][3], rows[0].shape))
        colors.insert(0, colors[0])
    if lid:
        rows.append(np.broadcast_to(Y * profile[-1][3], rows[0].shape))
        colors.append(colors[-1])
    sheet(np.asarray(rows) + pos, np.asarray(colors)[:, None], kind)


def rail(pos, size, r, bevel, paint, kind=PAINT, n=1, lid=True, bottom=True):
    """Bevelled bar with optional hidden caps. Suitable for long stair-step trims."""
    w, h, d = size
    b = min(bevel, h * .49, r * .91)
    rectangle(pos, [(w - 2 * b, d - 2 * b, r - b, -.5 * h),
                    (w, d, r, -.5 * h + b), (w, d, r, .5 * h - b),
                    (w - 2 * b, d - 2 * b, r - b, .5 * h)],
              paint, kind, n, lid, bottom)


def inlay(pos, size, paint, kind=METAL, corner=.0):
    """A thin inset. Local +Z faces the viewer."""
    w, h = size
    if corner:
        face(pos, rounded(w, h, corner, 1), paint, kind)
    else:
        quad(np.asarray(pos) + [[-w / 2, -h / 2, 0.], [w / 2, -h / 2, 0.],
                               [w / 2, h / 2, 0.], [-w / 2, h / 2, 0.]], paint, kind)


def screw(pos, r, kind=METAL, tilt=.49, n=12):
    """Recess and slot in a polished screw head, seen along +Z."""
    with at(pos, turn(roll=tilt), r):
        rim(Z * .006, 1.19, BLACK, kind, n)
        lathe(ZERO, [(1., .041), (.807, .175), (.0, .175)], [BRONZE, GILT, GOLD], kind, n, FRONT)
        inlay(Z * .189, (1.362, .285), UMBER, kind, .097)


def clock_star(pos, size, paint, kind=METAL):
    with at(pos, scale=size):
        face(ZERO, points(4, 1., .387), paint, kind)


def disk(pos, radius, width, paint, kind=METAL, n=40):
    """Circular inlay in XZ viewed from above. No seams or tangent faces."""
    theta = angles(n)
    sheet(np.stack([plan(theta, radius), plan(theta, radius - width)]) + pos, paint, kind)
