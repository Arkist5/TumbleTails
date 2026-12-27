"""The two playable surfaces. All patterns, bolts and seams are inset below Y=0.

The brass, enamel and paint bands meet edge to edge, so there is no stack of
coplanar decorations shimmering at a grazing angle. Draw in XY, then lay flat.
"""
import numpy as np

from works import (
    ABYSS, BLACK, BRASS, BRONZE, CHESTNUT, CORAL, CREAM, DEEP, ENAMEL, GILT, GOLD,
    NIGHT, OAK, PALE, PORT, SATIN, SEA, TAU, TWINS, UP, Rail, blend, grid, joins, rgb,
)

# Centres of the rounded corners, also the half extents of the open playing field.
A, B = 4.74, 3.64


def contour(r, z):
    arc = np.linspace(0, TAU/4, 7)
    sections = []
    for i, (x, y) in enumerate(((A, B), (-A, B), (-A, -B), (A, -B))):
        angles = i*TAU/4 + arc
        sections.append(np.column_stack((x+r*np.cos(angles), y+r*np.sin(angles), np.full(7, z))))
    return np.vstack(sections)


def band(g, start, end, paint, finish=ENAMEL):
    inner, outer = contour(*end), contour(*start)
    g.add(np.vstack((outer, inner)), joins(len(outer), 2), paint, (1, finish))


def stripe(g, side):
    """Cream bars angle toward the ends of the train."""
    x0, x1 = A + 0.12, A + 0.55
    if side == -1:
        x0, x1 = -x1, -x0
    edges = [(-B, -B)]
    for i, centre in enumerate(np.linspace(-3.05, 3.05, 7)):
        shift = 0.112*side * (1 if i >= 3 else -1)
        edges += [(centre-0.194-shift, centre-0.194+shift), (centre+0.194-shift, centre+0.194+shift)]
    edges.append((B, B))
    # A few scuffs across the brushed paint at the step, strongest at its lip.
    rng = np.random.default_rng(627 + side)
    u, v = np.meshgrid([0, 0.078, 0.263, 0.471, 0.524, 0.767, 0.941, 1],
                       [0, 0.066, 0.22, 0.663, 0.93, 1])
    for i, ((a, b), (c, d)) in enumerate(zip(edges, edges[1:])):
        colour = CREAM if i%2 else CORAL
        exposed = np.abs(u-0.5)**4 * 16
        worn = 0.941 - 0.165*exposed + rng.uniform(-0.04, 0.04, u.shape)
        worn[0, rng.integers(1, u.shape[1]-1)] *= 0.71
        worn[1:-1, rng.integers(2, u.shape[1]-2)] += rng.uniform(-0.084, 0.058)
        y = ((1-u)*a+u*b)*(1-v) + ((1-u)*c+u*d)*v
        g.patch(np.stack((x0+(x1-x0)*u, y, u*0), 2), worn[..., None]*colour)


def fastener(g, x, y, dx, dy, col, r, finish=ENAMEL):
    """A countersunk head fitted flush into a rectangular metal strip."""
    rect = np.array([(dx, 0), (dx, dy), (0, dy), (-dx, dy), (-dx, 0),
                     (-dx, -dy), (0, -dy), (dx, -dy)])
    t = np.arange(8)*TAU/8
    radial = np.stack((np.cos(t), np.sin(t)), 1) * r
    last = np.column_stack((rect, np.zeros(8)))
    for scale, depth, paint, kind in ((1.16, 0, col, finish), (0.94, -0.022, BLACK, ENAMEL),
                                       (0.8, -0.021, BRONZE, GILT), (0.66, -0.003, GOLD, GILT)):
        next_ = np.column_stack((radial*scale, np.full(8, depth)))
        g.add(np.vstack((last, next_)) + (x, y, 0), joins(8, 2), paint, (1, kind))
        last = next_
    a = np.arange(8)
    g.add(np.vstack((last, (0, 0, 0))) + (x, y, 0),
          np.stack((a, np.roll(a, -1), np.full(8, 8)), 1), PALE, (1, GILT))


def edging(g, wood):
    """A rolled metal edge with a continuous dark silhouette and a brass highlight."""
    colour = PORT if wood else NIGHT
    for start, end, paint, finish in [
            ((0.66, -0.061), (0.652, -0.028), BRASS, GILT),
            ((0.652, -0.028), (0.625, 0), GOLD, GILT),
            ((0.625, 0), (0.58, 0), BRASS, GILT),
            ((0.58, 0), (0.55, 0), ABYSS, ENAMEL),
            ((0.12, 0), (0.097, 0), BLACK, ENAMEL),
            ((0.097, 0), (0.058, 0), GOLD, GILT),
            ((0.058, 0), (0.012, 0), OAK if wood else DEEP, SATIN),
            ((0.012, 0), (0, 0), CHESTNUT if wood else SEA, SATIN)]:
        band(g, start, end, paint, finish)
    # The corners join two different inlays. Leave the straight portions open.
    for side in TWINS:
        stripe(g, side)
        count = 10
        step = A*2 / count
        for i in range(count):
            fastener(g, -A + step*(i+0.5), side * (B+0.335), step/2, 0.215,
                     colour, 0.081)
    for section in range(4):
        subset = slice(section*7, section*7+7)
        for r0, r1, paint, finish in ((0.55, 0.423, colour, ENAMEL), (0.423, 0.264, BRASS, GILT),
                                     (0.264, 0.12, colour, ENAMEL)):
            a = contour(r0, 0)[subset]
            b = contour(r1, 0)[subset]
            g.add(np.vstack((a, b)), grid(7, 2), paint, (1, finish))


def enamel(g):
    """Five large lacquered panels, with the brightest paint in the inner field."""
    width = 2*A/5
    for i in range(5):
        # A narrow beaded seam between panels, then a long quiet gradient.
        local = np.array([0, 0.012, 0.027, 0.049, 0.123, 0.326, 0.623])
        outline = np.array([0.153, 0.169, 0.188, 0.205])
        u = np.r_[local, width/2, width-local[::-1]]
        if i == 0 or i == 4:
            u = np.sort(np.r_[u, outline if i == 0 else width-outline])
        ends = [0, 0.071, 0.123, 0.153, 0.169, 0.188, 0.205]
        x, y = np.meshgrid(-A + width*i + u,
                           np.r_[np.subtract(ends, B), np.linspace(-B+0.341, B-0.341, 15), B-np.array(ends[::-1])])
        dist = np.minimum(u, width-u)
        z = -0.011 * np.clip(1-dist/0.024, 0, 1)
        paint = blend(rgb("70b5bc"), rgb("97d8d0"), 1 - 0.53*(x/A)**2 - 0.47*(y/B)**2)
        paint *= 0.99 + 0.014*np.cos(i*2.8)
        paint *= (1 + 0.012*np.sin(x*11 + 0.8*y) * np.cos(1.9*y))[..., None]
        # A broad inset bordered by pale pinstriping, with no raised trim to catch a paw.
        margin = np.minimum(A-np.abs(x), B-np.abs(y))
        paint *= np.interp(margin, [0, 0.08, 0.15, 0.205, 0.325], [0.73, 0.86, 0.94, 0.958, 1])[..., None]
        paint = blend(paint, rgb("d9ebc2"), np.interp(
            margin, [0.152, 0.168, 0.188, 0.205], [0, 0.48, 0.48, 0]))
        response = np.interp(dist, local, [0.57, 0.80, 1.11, 1.032, 0.996, 1, 1])
        paint *= response[None, :, None]
        g.patch(np.stack((x, y, np.broadcast_to(z, x.shape)), 2), paint)


def marquetry(g):
    """Broad wooden boards with staggered end grain, pinched knots and sun-bleached edges."""
    width = 2*B/11
    rng = np.random.default_rng(711)
    palette = [rgb(hex_) for hex_ in ("eaa155", "e29554", "eea45b", "e69d54", "efa965", "dc904d")]
    for board in range(11):
        seam = [-2.83, 0.835, -0.984, 2.514, -0.285][board % 5]
        for k, (lo, hi) in enumerate(((-A, seam), (seam, A))):
            colour = palette[(board*3 + k*5 + board//2) % len(palette)]
            length = hi - lo
            xs = np.r_[lo, lo+0.015, lo+0.039, np.linspace(lo+0.101, hi-0.101, int(length/0.36)+1),
                       hi-0.039, hi-0.015, hi]
            rows = np.array([0, 0.013, 0.031, 0.058, 0.092, 0.153, 0.192, 0.206, 0.24, 0.328,
                             0.39, 0.428, 0.447, 0.493, 0.549, width-0.056, width-0.033, width-0.013, width])
            x, y = np.meshgrid(xs, rows)
            inner = ((rows > 0.04) & (rows < width-0.04))[:, None]
            flex = 0.011*np.cos(1.17*x + board*1.83) + 0.008*np.sin(2.88*x + 6.5*y + k)
            knot = (lo + length*rng.uniform(0.17, 0.83), rng.uniform(0.19, width-0.19))
            d2 = ((x-knot[0])/0.47)**2 + ((y-knot[1])/0.128)**2
            bend = (y-knot[1]) * np.exp(-d2)
            # Keep the outside edges straight, including where the butt joints meet.
            y += inner * (flex + 0.366*bend)
            end = np.minimum(x-lo, hi-x)
            edge = np.minimum(y, width-y)
            z = -0.018 * np.clip(1-np.minimum(edge, end)/0.029, 0, 1)
            wash = 0.98 + 0.068 * np.sin(0.8*x + 3*y - k) + 0.052*np.cos(1.64*x - 29.5*y)
            wash += np.array([0, 0, 0, 0.01, 0, 0.02, 0.035, -0.07, 0.034, 0,
                              0.035, -0.074, 0, 0.03, -0.016, 0.011, 0, 0, 0])[:, None]
            wash += 0.096*np.cos(d2*2.8)*np.exp(-0.388*d2) - 0.261*np.exp(-5*d2)
            wash *= np.interp(end, [0, 0.014, 0.038, 0.078], [0.41, 0.76, 1.05, 1])
            wash *= np.interp(edge, [0, 0.013, 0.03, 0.06], [0.445, 0.77, 1.075, 1])
            g.patch(np.stack((x, y + board*width-B, z), 2), wash[..., None] * colour)


def roof(wood=False):
    g, top = Rail(), Rail()
    # Wrapped steel nosing sits beneath the inlays and encloses the whole deck.
    g.moulding((0, 0, 0), [(10.61, 8.41, 0.565, -0.261), (10.764, 8.564, 0.642, -0.219),
                            (10.8, 8.6, 0.66, -0.174), (10.8, 8.6, 0.66, -0.061)],
               PORT if wood else NIGHT, ENAMEL, UP, 6, close=True)
    edging(top, wood)
    if wood:
        marquetry(top)
    else:
        enamel(top)
    g.place(top, spin=UP)
    return g
