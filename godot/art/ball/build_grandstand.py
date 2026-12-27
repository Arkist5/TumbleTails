"""The galleries and the little broadcast airship at Paw Ball Park.

blender -b --factory-startup -P godot/art/ball/build_grandstand.py
Two opaque surfaces. Geometry is in metres, +Y up. Each gallery is built with
the pitch in front of it (+Z), then turned about the first row in layout.json.
"""
import json
import math
import sys
from pathlib import Path

import numpy as np

HERE = Path(__file__).resolve().parent
OUT = HERE.parents[1] / "modes/ball"
STAND = json.loads((OUT / "layout.json").read_text())["stand"]
sys.path.insert(0, str(HERE.parent / "arena"))
from kit import Kit, TAU, export, lathe, to_object, tube, turn

# UV.x is the finish in gallery.gdshader. UV.y carries the weight of a free flag tip.
FELT, LIGHT, CHASE, BADGE, FLAG, HILL, ROTOR = range(7)


def ink(hex_code):
    v = np.array(list(bytes.fromhex(hex_code))) / 255
    return np.where(v < 0.04045, v / 12.92, ((v + 0.055) / 1.055) ** 2.4)


NAVY, PLUM, SHADE = map(ink, ("30375d", "805077", "482f56"))
GOLD, BUTTER, ROPE, WOOD = map(ink, ("f9aa40", "ffefca", "deb886", "ad6856"))
PETROL, LEAF, WARM, AMBER = map(ink, ("25667a", "6ec796", "ffdfaa", "ffac66"))
BLUE = list(map(ink, ("428bf1", "87c9ff", "354689", "304476")))
RED = list(map(ink, ("e64264", "ff93a0", "943d5f", "703952")))


def box(k, at, size, paint, kind=FELT, spin=None):
    v = np.array([(-1, -1, -1), (1, -1, -1), (1, 1, -1), (-1, 1, -1),
                  (-1, -1, 1), (1, -1, 1), (1, 1, 1), (-1, 1, 1)]) * np.array(size) * 0.5
    faces = [(0, 3, 2, 1), (4, 5, 6, 7), (0, 4, 7, 3),
             (1, 2, 6, 5), (3, 7, 6, 2), (0, 1, 5, 4)]
    tris = [(a, b, c) for a, b, c, d in faces] + [(a, c, d) for a, b, c, d in faces]
    k.add((v if spin is None else v @ spin.T) + at, tris, paint, (kind, 0))


def cord(k, path, radius, paint, kind=FELT, sides=6):
    tube(k, path, radius, sides, paint, (kind, 0), caps=False)


def roundel(k, at, radii, paint, kind=FELT, sides=12, roll=0):
    """A padded applique with its back buried in the cloth."""
    a = np.linspace(0, TAU, sides, endpoint=False)
    ring = np.stack([np.cos(a), np.sin(a), np.zeros(sides)], -1)
    p = np.vstack((ring, (0, 0, 1))) * radii
    k.add(p @ turn(roll=roll).T + at, [(i, (i + 1) % sides, sides) for i in range(sides)],
          paint, (kind, 0))


def star(k, at, r, paint, kind=FELT):
    a = np.arange(10) * math.pi / 5 + math.pi / 2
    xy = np.stack([np.cos(a), np.sin(a), np.zeros(10)], -1)
    p = xy * np.tile([1, 0.51], 5)[:, None]
    k.add(np.vstack((p, (0, 0, 0.21))) * r + at, [(i, (i + 1) % 10, 10) for i in range(10)],
          paint, (kind, 0))


def puff(k, at, radii, paint, kind=FELT, sides=10):
    profile = [(.002, -1), (.68, -.75), (1, 0), (.68, .75), (.002, 1)]
    lathe(k, profile, sides, paint, (kind, 0), lambda p, a, j: p * radii + at)


def paw(k, at, size):
    # The same four toes as the embroidered panel of the game ball.
    def pad(x, y, w, h):
        n = 26 if w > .5 else 18
        a = np.linspace(0, TAU, n, endpoint=False)
        ring = np.stack([w * np.cos(a), h * np.sin(a), np.zeros(n)], -1)
        v = np.vstack((ring, .86 * ring + (0, 0, .048), (0, 0, .086)))
        f = []
        for i in range(n):
            j = (i + 1) % n
            f += [(i, j, j + n), (i, j + n, i + n), (i + n, j + n, 2 * n)]
        glaze = np.r_[np.full(n, .55), np.full(n, .94), 1.0]
        k.add((v + (x, y, 0)) * size + at, f, glaze[:, None] * BUTTER, (BADGE, 0))
    pad(0, -.28, .62, .48)
    for s in (-1, 1):
        pad(s * .70, .21, .21, .29)
        pad(s * .26, .55, .22, .30)


def patch(k, at, width, height, colour, kind=FELT):
    x, y = width / 2, height / 2
    v = [(-x, -y, 0), (x, -y, 0), (x, y, 0), (-x, y, 0)]
    k.add(np.add(v, at), [(0, 1, 2), (0, 2, 3)], colour, (kind, 0))


def fruit(k, at, side):
    """The Blueberries and the Strawberries on their own pennants."""
    badge = Kit()
    if side is BLUE:
        for x, y, z in ((-.28, .08, .0), (.28, .11, .02), (.02, -.26, .13)):
            roundel(badge, (x, y, z), (.34, .34, .13), BLUE[0])
            star(badge, (x, y + .01, z + .14), .17, NAVY)
            roundel(badge, (x - .15, y + .15, z + .10), (.055, .06, .02), BUTTER, sides=6)
        for s in (-1, 1):
            roundel(badge, (s * .18, .48, .13), (.26, .11, .04), LEAF, roll=s * .5)
    else:
        ring = np.array([(0, -.62), (.28, -.43), (.52, -.07), (.52, .21), (.37, .39), (0, .39),
                         (-.37, .39), (-.52, .21), (-.52, -.07), (-.28, -.43)])
        v = np.vstack((np.c_[ring, np.zeros(len(ring))], (0, 0, .14)))
        badge.add(v, [(i, (i + 1) % 10, 10) for i in range(10)], RED[0])
        for x, y in ((-.28, .12), (0, .12), (.28, .12), (-.14, -.10), (.14, -.10), (0, -.35)):
            roundel(badge, (x, y, .14), (.04, .07, .01), BUTTER, sides=5)
        for s in (-1, 0, 1):
            roundel(badge, (s * .19, .40, .15), (.115, .265, .04), LEAF, roll=-s * 1.05)
    k.merge(badge, at=at)


def pennant(k, x, y, z, side, way):
    """A double-sided forked pennant. Only the end lifts in the wind."""
    cord(k, [(x, y - .6, z), (x, y + 2.45, z)], .065, GOLD)
    puff(k, (x, y + 2.45, z), (.145, .16, .145), BUTTER, sides=7)
    v, c, uv, f = [], [], [], []
    for j, (length, depth, tint) in enumerate(((0, 0, side[1]), (.33, .13, side[0]), (.48, .12, BUTTER),
                                               (.64, .06, side[0]), (1.2, -.12, side[0]), (1.86, .08, side[1]))):
        for off in (-1, 0, 1):
            notch = .4 if j == 5 and off == 0 else 0
            v.append((x + way * (length - notch), y + 1.67 + off * .49 + depth, z + depth))
            c.append(tint)
            uv.append((FLAG, length / 1.86))
        if j > 0:
            for a in (3 * j, 3 * j + 1):
                f += [(a - 3, a, a + 1), (a - 3, a + 1, a - 2)]
    k.add(v, f, c, uv)
    k.add(v, [tri[::-1] for tri in f], c, uv)


def footing(k, width, steps, rise, start, spacing=1.02):
    """The cushions in park.glb finish at the tread. Sink the risers all the way into the stuffing."""
    for i in range(steps):
        top = start + i * rise - .48
        box(k, (0, (top - 3) / 2, -i * spacing), (width - .16, top + 3, spacing), PLUM * .71)


def rail(k, start, end, z, y, count):
    for x in np.linspace(start, end, count):
        cord(k, [(x, -2.6, z), (x, y, z)], .087, ROPE)
        cord(k, [(x, y - .23, z), (x, y, z)], .125, GOLD)
        cord(k, [(x, y - .23, z), (x, y - .64, z - .38)], .06, WOOD)


def skybox(k, x, y, z, w, h, side, number):
    """A glazed loge with soft amber light caught by the fabric of the arch."""
    box(k, (x, y, z - .33), (w, h, .64), side[3])
    # Warm edges, dark centre posts and a sill under the panes.
    box(k, (x, y - .36 * h, z + .045), (w, .13, .29), ROPE)
    box(k, (x, y + .32 * h, z + .045), (w, .13, .29), SHADE)
    gap = (w - .45) / 4
    for i in range(4):
        centre = x + (i - 1.5) * gap
        c = (AMBER, WARM, WARM, AMBER, AMBER, WARM, AMBER)[(number * 3 + i) % 7]
        pane = c * (.38 if (i + 2 * number) % 5 == 2 else .78)
        a = np.linspace(0, math.pi, 7)
        radius = .5 * gap - .065
        outline = [(-radius, -.29 * h, 0), (radius, -.29 * h, 0)]
        outline += [(radius * math.cos(t), (.086 + .183 * math.sin(t)) * h, 0) for t in a]
        colours = [pane * .48] * 2 + [pane * (.44, .28, .39)] * 7 + [pane]
        v = np.array(outline + [(0, -.075 * h, .014)])
        k.add(v + (centre, y, z + .025), [(j, (j + 1) % 9, 9) for j in range(9)], colours, (LIGHT, 0))
        patch(k, (centre, y + .088 * h, z + .06), radius * 2, h * .021, side[3] * .76)
        # A few little silhouettes watching from the upper boxes.
        if h > 2.0 and (number * 2 + i) % 4 == 1:
            r = min(radius * .59, h * .12)
            head = np.array([centre, y - .19 * h, z + .073])
            dusk = ink("71435a")
            roundel(k, head, (r, r * .91, .04), dusk)
            for s in (-1, 1):
                bunny = number % 2 == 0
                ear = (.28, .67, .05) if bunny else (.38, .38, .03)
                p = head + (s * r * (.46 if bunny else .72), r * (1.1 if bunny else .72), .015)
                roundel(k, p, np.array(ear) * r, dusk, sides=8, roll=-s * .27)
    for s in (-1, 1):
        box(k, (x + s * (w * .5 - .075), y, z + .04), (.146, h + .1, .26), side[2])


def awning(k, x, y, z, w, depth, side, left, right):
    """Padded team-colour canopy with a rolled leading edge and scalloped valance."""
    def bow(u):
        return y + .40 * (1 - (2 * u - 1) ** 2)

    strips = 5
    # Each cloth strip bows out between the staves, with a tucked hem underneath.
    profile = [(0, -.24), (.07, -.03), (depth * .41, .61), (depth * .75, .86),
               (depth, .81), (depth, .61), (depth * .41, .37), (0, -.38)]
    for i in range(strips):
        tint = side[0] if i % 2 == 0 else ROPE
        v, c, f = [], [], []
        for j in range(3):
            u = (i + j / 2) / strips
            height = bow(u)
            for n, (d, h) in enumerate(profile):
                v.append((x + (u - .5) * w, height + h + (.12 if j == 1 and n < 5 else 0), z - d))
                c.append(tint * ((1.0 if j == 1 else .78) if n < 5 else .26))
                if j and n:
                    a = len(v) - 1
                    f += [(a - 1, a, a - 8), (a - 1, a - 8, a - 9)]
        for s, start in ((-1, 0), (1, 16)):
            if not ((s < 0 and left and i == 0) or (s > 0 and right and i == strips - 1)):
                continue
            for t in ((0, 1, 2), (0, 2, 6), (0, 6, 7), (2, 3, 4), (2, 4, 5), (2, 5, 6)):
                tri = tuple(start + j for j in t)
                f.append(tri if s < 0 else tri[::-1])
        k.add(v, f, c)
        hem = []
        for j in range(5):
            u = (i + j / 4) / strips
            top = (x + (u - .5) * w, bow(u) - .15, z + .02)
            bottom = (top[0], top[1] - .18 - .22 * math.sin(math.pi * j / 4), z + .025)
            hem += [bottom, top]
        k.add(hem, [(j, j + 2, j + 1) for j in range(0, 8, 2)] +
              [(j + 2, j + 3, j + 1) for j in range(0, 8, 2)], tint * .77)
        cord(k, hem[::2], .036, GOLD, sides=4)
    cord(k, [(x + (u - .5) * w, bow(u) - .12, z + .045) for u in np.linspace(0, 1, 11)], .085, BUTTER)
    for u in np.linspace(.08, .92, 9):
        roundel(k, (x + w * (u - .5), bow(u) - .105, z + .14), (.071, .071, .047), WARM, CHASE, sides=8)


def canopy(k, span, bays, y, z, depth, side, base):
    """An open cantilever over the back rows with a box in every bay."""
    w = span / bays
    for i in range(bays):
        x = (i - (bays - 1) * .5) * w
        team = side if side else BLUE if x < 0 else RED
        rear = z - depth
        box(k, (x, (base - 3.0) / 2, rear + .42), (w, base + 3, .96), team[3])
        skybox(k, x, (base + y) * .5, rear + .84, w, y - base, team, i)
        awning(k, x, y, z, w, depth, team, i == 0, i == bays - 1)
        for s in ((-1, 1) if i == 0 else (1,)):
            post = x + s * w * .5
            cord(k, [(post, -2.7, rear + .96), (post, y + .5, rear + .96)], .126, WOOD)
            cord(k, [(post, y - 1.1, rear + .96), (post, y - .2, z - .09)], .072, ROPE)
            cord(k, [(post, y - .2, z - .09), (post, y + .55, rear + .92)], .08, team[2])


def steps(k, x, z, width, rows, height, side, rise=.31):
    """Short flights with an outer handrail, up to the last cushion on either side."""
    run = rows * 2
    for j in range(run):
        y = height + rise * j
        depth = z - .51 * j
        box(k, (x, (y - 3) * .5, depth), (width, y + 3, .51), side[3] if j % 2 else SHADE)
        box(k, (x, y, depth), (width + .012, .08, .53), ROPE if j % 2 else WOOD)
    rail_x = x + math.copysign(width * .46, x)
    line = []
    for j in (0, run // 2, run - 1):
        at = (rail_x, height + rise * j + .65, z - .51 * j)
        cord(k, [np.add(at, (0, -.94, 0)), at], .065, GOLD)
        line.append(at)
    # Turn onto a landing at the back row. The little balustrade wraps the open sides.
    end_y, end_z = line[-1][1] - .65, line[-1][2] - .845
    box(k, (x, (end_y - 3) / 2, end_z), (width, end_y + 3, 1.19), side[3])
    box(k, (x, end_y, end_z), (width + .02, .10, 1.2), ROPE)
    last = (rail_x, end_y + .7, end_z - .49)
    cord(k, line + [last], .079, BUTTER)
    back = (2 * x - rail_x, last[1], last[2])
    cord(k, [last, back], .078, BUTTER)
    cord(k, [np.add(last, (0, -.31, 0)), np.add(back, (0, -.31, 0))], .052, side[1])
    for p in (last, back):
        cord(k, [np.add(p, (0, -.73, 0)), p], .084, WOOD)
        puff(k, p, (.12, .12, .12), GOLD, sides=6)


def standard(k, at, side):
    """A little fork-tailed banner buttoned to the valance."""
    small = Kit()
    v = [(-.84, .89, -.08), (-.84, -.56, 0), (0, -1.02, 0), (.84, -.56, 0), (.84, .89, -.08), (0, 0, .08)]
    for scale, depth, coat in ((1, 0, GOLD), (.89, .02, side[3])):
        small.add(np.array(v) * scale + (0, 0, depth), [(i, (i + 1) % 5, 5) for i in range(5)], coat)
    for s in (-1, 1):
        roundel(small, (s * .64, .68, .04), (.075, .075, .025), BUTTER, sides=8)
    fruit(small, (0, 0, .13), side)
    k.merge(small, at=at)


def shield(k, at):
    """The park's stitched crest, with a blue scarf and a red scarf tied behind it."""
    badge = Kit()
    for s, team in ((-1, BLUE), (1, RED)):
        v = [(s, -.34, -.10), (s * 3.75, -.69, -.24), (s * 3.35, -.09, -.18),
             (s * 3.75, .55, -.24), (s, .85, -.10)]
        f = [(0, 1, 2), (0, 2, 4), (4, 2, 3)]
        badge.add(v, f if s == 1 else [a[::-1] for a in f], team[0])
        for dx in (2.08, 2.79):
            star(badge, (s * dx, .12 - .12 * (dx - 2), -.085), .27, BUTTER, CHASE)
    v = np.array([(0, -1.58, 0), (1.00, -1.11, 0), (1.49, -.60, 0), (1.60, .46, 0),
                  (1.39, 1.07, 0), (0, 1.43, 0), (-1.39, 1.07, 0), (-1.60, .46, 0),
                  (-1.49, -.60, 0), (-1.00, -1.11, 0), (0, 0, .23)])
    badge.add(v, [(i, (i + 1) % 10, 10) for i in range(10)], NAVY)
    cord(badge, v[[*range(10), 0]], .112, GOLD, sides=8)
    for i in range(10):
        a, b = v[i] * .83, v[(i + 1) % 10] * .83
        count = round(np.linalg.norm(a - b) / .23)
        for j in range(count):
            p = a + (b - a) * ((j + .5) / count)
            roll = math.atan2(b[1] - a[1], b[0] - a[0])
            roundel(badge, p + (0, 0, .06), (.08, .022, .016), ROPE, sides=6, roll=roll)
    paw(badge, (0, .04, .25), 1.14)
    k.merge(badge, at=at)


def sign(k, x, w, side):
    y, z = 5.48, -4.10
    box(k, (x, y, z), (w, 1.57, .30), side[3])
    for s in (-1, 1):
        cord(k, [(x - w / 2, y + .76 * s, z + .12), (x + w / 2, y + .76 * s, z + .12)], .079, GOLD)
        cord(k, [(x + s * w * .5, y - .75, z + .12), (x + s * w * .5, y + .75, z + .12)], .079, GOLD)
        for j in (-1, 1):
            roundel(k, (x + s * (w * .5 - .18), y + j * .59, z + .17), (.069, .069, .04), WARM, CHASE, sides=8)


def far_end():
    k = Kit()
    footing(k, 36.5, 6, .62, .15)
    for s, team in ((-1, BLUE), (1, RED)):
        rail(k, s * .25, s * 16.4, .72, .62, 6)
        steps(k, s * 19.5, .18, 2.5, 6, 1.56, team, .155)
        pennant(k, s * 14.5, 7.32, -6.1, team, s)
    canopy(k, 36.0, 6, 6.48, -4.36, 2.27, None, 3.22)
    sign(k, -12.68, 9.78, BLUE)
    sign(k, 12.4, 6.42, RED)
    shield(k, (0, 5.98, -3.94))
    return k


def ends(s, team):
    k = Kit()
    footing(k, 19, 5, .62, .15)
    rail(k, -9.16, 9.16, .75, .62, 7)
    canopy(k, 19.1, 3, 5.17, -2.94, 3.15, team, 2.58)
    for x in (-6.35, 6.35):
        standard(k, (x, 4.76, -2.75), team)
    steps(k, s * 10.17, .17, 1.3, 5, .045, team)
    return k


def home_end():
    """Keep the low seats and open vista between the two galleries for the shared camera."""
    k = Kit()
    footing(k, 34, 2, .1, -.55, 1.05)
    rail(k, -16.6, 16.6, .7, -.16, 11)
    cord(k, [(-16.6, -.16, .70), (16.6, -.16, .70)], .066, ROPE)
    box(k, (0, -1.79, -4.54), (40, 2.64, 6.18), PLUM)
    # A low, glazed press box in the middle with a cord of team-colour wool on top.
    for i in range(4):
        x = (i - 1.5) * 4.0
        team = RED if i < 2 else BLUE
        skybox(k, x, .30, -4.20, 4.0, 1.58, team, i)
        box(k, (x, 1.09, -4.48), (4, .21, 1.31), team[0])
        cord(k, [(x - 2, 1.15, -3.83), (x + 2, 1.15, -3.83)], .09, GOLD)
        for j in range(9):
            patch(k, (x + (j - 4) * .42, 1.07, -3.81), .24, .054, BUTTER)
    for s, team in ((-1, RED), (1, BLUE)):
        wing = Kit()
        canopy(wing, 12.0, 2, 3.12, -4.88, 2.49, team, -.49)
        standard(wing, (0, 2.61, -4.64), team)
        pennant(wing, s * 5.42, 3.74, -6.35, team, s)
        k.merge(wing, at=(s * 14, 0, 0))
        # A second, lower terrace leads down to the two spectators' rows.
        for j in range(4):
            x, depth = s * (8 + (j + .5) * 3), -3.46
            skybox(k, x, .27, depth, 3, 1.50, team, j)
            box(k, (x, 1.02, depth - .36), (3.0, .16, 1.08), team[2])
            cord(k, [(x - 1.5, 1, depth + .16), (x + 1.5, 1, depth + .16)], .077, GOLD)
    return k


def pine(k, at, h, paint):
    cord(k, [at, at + (0, 1.8, 0)], .18, WOOD, HILL)
    for j in range(3):
        r = (.33 - .06 * j) * h
        foot = at + (0, 1.52 + .25 * h * j, 0)
        lathe(k, [(.84 * r, 0), (r, .12), (.92 * r, .28), (.01, .46 * h)],
              10, paint * (.85 + .07 * j), (HILL, 0), lambda p, a, t: p + foot)


def hills(k):
    """Two offset rows of quilted ridges. The low saddle frames the airship."""
    rng = np.random.default_rng(724)
    trees = list(map(ink, ("3f6f8d", "487698", "548492", "75678b")))
    hills = list(map(ink, ("705b99", "8e669c", "a6749d", "615585")))
    for layer, count in enumerate((24, 20)):
        for i in range(count):
            a = TAU * (i + .49 * layer + rng.uniform(-.22, .22)) / count
            direction = np.array([math.sin(a), 0, math.cos(a)])
            centre = direction * ((38, 0, 30) if not layer else (53, 0, 46))
            centre += direction * rng.uniform(-2, 2) + np.array([0, -4.0, 0])
            size = rng.uniform(8.0, 11.0) * (1.4 if layer else 1)
            height = size * rng.uniform(.62, .93)
            if direction[2] > .73:
                height = min(height, (3.25 if layer else 4.3) + .22 * max(abs(centre[0]) - 9, 0))
            radii = np.array([size, height, .8 * size])
            if layer == 0 and i == 0:
                # The central saddle covers the far edge of the stuffing even at pitch height.
                radii *= (1.6, 1.0, 1.45)
            colour = hills[(i + layer) % len(hills)] * (1.16 if layer else .79)
            n = 19 if direction[2] > .65 else 12
            profile = [(math.cos(t), math.sin(t)) for t in np.linspace(0, 1.569, 7 if n == 19 else 5)]
            lathe(k, profile, n, colour, (HILL, 0), lambda p, a, j: p * radii + centre)
            k.c[-1] *= np.repeat(np.linspace(.58, 1.35, len(profile)), n)[:, None]
            if layer or direction[2] > .85 or i % 3 == 1:
                continue
            # Put the trunk firmly in the hill, even between the rings of the profile.
            at = centre + (0, height - 1.3, 0) - direction * 1.8
            pine(k, at, rng.uniform(2.0, 4.4), trees[i % 4])
    for x, h, z in ((-10.5, 3.6, 29.4), (-8.6, 2.1, 27.5), (9.1, 2.8, 27.8), (11.1, 4.1, 30.0)):
        pine(k, np.array([x, -1.15, z]), h, trees[int(abs(x)) % len(trees)])


def fins(k):
    # A plump rudder, two tail planes and a keel, each bound in gold cord.
    outline = np.array([(-5.13, .20, 0), (-5.34, 2.12, 0), (-5.10, 2.45, 0),
                        (-4.57, 2.39, 0), (-3.30, 1.32, 0), (-3.89, .49, 0)])
    for angle, paint in ((0, RED[0]), (math.pi, BLUE[0]), (math.pi * .5, RED[2]), (-math.pi * .5, BLUE[2])):
        part = Kit()
        for s in (-1, 1):
            v = np.vstack((outline, (-4.53, 1.53, s * .22)))
            f = [(i, (i + 1) % 6, 6) for i in range(6)]
            part.add(v, [a[::-1] for a in f] if s > 0 else f, paint)
        cord(part, outline, .068, GOLD)
        k.merge(part, turn(pitch=angle))
    cord(k, [(-5.98, 0, 0), (-5.21, 0, 0)], .09, WOOD)
    puff(k, (-5.97, 0, 0), (.22, .21, .21), GOLD)
    for s in (-1, 1):
        puff(k, (-5.91, s * .66, 0), (.09, .70, .19), PETROL, ROTOR)
        puff(k, (-5.91, s * 1.28, 0), (.086, .13, .11), GOLD, ROTOR)


def cabin(k):
    """A small, softly glowing commentary booth slung on crossed stays."""
    for s in (-1, 1):
        cord(k, [(s * 1.88, -1.56, .65), (s * 1.24, -2.37, .47)], .052, ROPE)
        cord(k, [(s * .51, -1.73, .65), (s * .94, -2.37, .47)], .052, ROPE)
    box(k, (0, -2.76, 0), (2.74, .83, .94), NAVY)
    box(k, (0, -2.34, 0), (3.06, .16, 1.22), GOLD)
    puff(k, (0, -3.06, 0), (1.46, .40, .51), PETROL, sides=16)
    cord(k, [(-1.39, -3.05, .54), (1.39, -3.05, .54)], .069, GOLD)
    for j in range(5):
        x = (j - 2) * .52
        roundel(k, (x, -2.72, .48), (.21, .22, .05), ROPE)
        roundel(k, (x, -2.72, .52), (.153, .16, .045), WARM if j % 2 else AMBER, LIGHT)


def airship():
    k = Kit()
    # Twill panels stretched over the gas bag with a raised hem down each gore.
    stations = [(-5.55, .025), (-5.3, .57), (-4.76, 1.08), (-4.08, 1.41), (-3.83, 1.53),
                (-3.09, 1.76), (-2.86, 1.805), (-2.40, 1.9), (-1.53, 1.99), (0, 2.06),
                (1.63, 2.04), (2.82, 1.91), (3.10, 1.86), (3.9, 1.63), (4.15, 1.52),
                (4.8, 1.13), (5.19, .58), (5.32, .025)]
    canvas = [PETROL, PETROL, BLUE[0], GOLD, BUTTER, RED[0], GOLD, NAVY, NAVY, NAVY, NAVY,
              GOLD, BLUE[0], BUTTER, RED[0], RED[0], GOLD]
    a = np.linspace(0, TAU, 32, endpoint=False)
    ring = np.stack([np.zeros_like(a), np.sin(a), np.cos(a)], -1)
    seam = np.tile([.79, 1, 1.06, 1], 8)
    for i, tint in enumerate(canvas):
        v = np.vstack([ring * r + (x, 0, 0) for x, r in stations[i:i + 2]])
        f = []
        for j in range(32):
            b = (j + 1) % 32
            f += [(j, j + 32, b + 32), (j, b + 32, b)]
        k.add(v, f, np.tile(seam, 2)[:, None] * tint)
    for i in (3, 7, 11, 14):
        x, radius = stations[i]
        cord(k, np.vstack((ring, ring[:1])) * radius + (x, 0, 0), .043, GOLD, sides=4)
    fins(k)
    cabin(k)
    panel = Kit()
    paw(panel, (0, -.02, .03), 1.42)
    for s in (-1, 1):
        star(panel, (s * 1.88, .02, 0), .39, GOLD, CHASE)
        for j in range(5):
            roundel(panel, (s * (1.42 + j * .21), -.68, 0), (.051, .054, .03), BUTTER, CHASE, sides=7)
        for j in range(20):
            x = -2.3 + .253 * j
            tilt = s * (.074 - .15 * j / 19)
            roundel(panel, (x, s * (1.38 - .034 * x * x), 0), (.082, .021, .015), ROPE, sides=6, roll=tilt)
    # Sew directly onto the curved surface.
    xy = np.array(stations)
    for v in panel.v:
        r = np.interp(v[:, 0], xy[:, 0], xy[:, 1])
        v[:, 2] += np.sqrt(r ** 2 - v[:, 1] ** 2) + .027
    k.merge(panel)
    return k


def build():
    k = Kit()
    k.merge(far_end(), at=(0, 0, STAND["z"]))
    k.merge(home_end(), turn(math.pi), (0, 0, STAND["near"]))
    for s, team in ((-1, BLUE), (1, RED)):
        k.merge(ends(s, team), turn(-s * math.pi * .5), (s * STAND["x"], 0, -.6))
    hills(k)
    return {"Gallery": k, "Airship": airship()}


if __name__ == "__main__":
    import bpy

    bpy.ops.wm.read_factory_settings(use_empty=True)
    objects = []
    for name, kit in build().items():
        print(name, len(kit.arrays()[1]), "triangles")
        objects.append(to_object(name, kit, 54, False))
    export(str(OUT / "meshes/gallery.glb"), objects)
