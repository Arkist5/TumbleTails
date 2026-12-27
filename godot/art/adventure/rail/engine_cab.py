"""The engineer's cab, seen most often from behind on the approach to the engine."""
import numpy as np

from carriages import vestibule
from works import (
    ABYSS, BLUE, BRASS, BRONZE, CORAL, CREAM, ENAMEL, GILT, GLASS, GOLD, I, INK,
    NIGHT, PALE, POPPY, PORT, RED, TAU, TWINS, UP, Z, Rail, badge, blend,
    corners, joins, rgb, turn,
)

CAB_X = -4.793


def crown_y(z):
    return 2.021 - 0.378*(z/4.11)**2


def eave(g, x, half_length, half_width, thick, offset, paint, finish):
    """Sweep the rolled eave to avoid faceting across the long span."""
    corner = 0.283
    inside = half_width - corner
    slices = [inside + corner*np.sin(a) for a in np.linspace(0, TAU/4, 6)[1:]]
    sections = np.r_[-np.array(slices[::-1]), np.linspace(-inside, inside, 21), slices]
    rows = []
    for z in sections:
        excess = max(abs(z)-inside, 0)
        length = 2 * (half_length - corner + np.sqrt(max(corner**2-excess**2, 0)))
        xy = corners(length, thick, min(0.049, thick*0.31), steps=2)
        row = np.column_stack((xy, np.full(len(xy), z)))
        rows.append(row + (x, crown_y(z) - thick/2 + offset, 0))
    v = np.vstack(rows)
    n = len(rows[0])
    a, t = np.arange(n), len(v) - n
    b = np.roll(a, -1)
    f = np.vstack([joins(n, len(rows)), np.stack((b, a, np.full(n, len(v))), 1),
                   np.stack((a+t, b+t, np.full(n, len(v)+1)), 1)])
    g.add(np.vstack([v, rows[0].mean(0), rows[-1].mean(0)]), f, paint, (1, finish))


def canopy(g):
    eave(g, CAB_X, 2.279, 3.963, 0.326, -0.261, ABYSS, ENAMEL)
    eave(g, CAB_X, 2.355, 4.027, 0.124, -0.223, GOLD, GILT)
    eave(g, CAB_X, 2.402, 4.105, 0.252, 0, CORAL, ENAMEL)
    for side in TWINS:
        x = CAB_X + side*1.723
        z = side*3.711
        g.rod((CAB_X-2.238, crown_y(z), z), (CAB_X+2.238, crown_y(z), z), 0.036, BRASS, GILT, n=8)
        path = [(x, crown_y(z_)-0.006, z_) for z_ in np.linspace(-4.094, 4.094, 22)]
        g.pipe(path, 0.067, RED, ENAMEL, n=8)
        g.pipe(np.add(path, (0, 0.05, 0)), 0.028, GOLD, GILT, n=7)
        for j in np.linspace(-3.67, 3.67, 7):
            g.stud((x, crown_y(j)+0.051, j), 0.082, BRASS, spin=UP)
        for j in np.linspace(-1.39, 1.39, 5):
            g.stud((CAB_X + j, crown_y(z)+0.009, z), 0.076, GOLD, spin=UP)
        # Recessed ventilators face the player looking forward from the last car.
        louvre = Rail()
        louvre.box((0, 0, 0.005), (1.904, 1.248, 0.088), PORT, 0.176, ENAMEL, steps=3)
        louvre.lip((0, 0, 0.041), 1.877, 1.214, 0.148, 0.054, 0.029, BRASS)
        for i in range(-2, 3):
            louvre.box((i*0.322, 0, 0.064), (0.219, 0.966, 0.071), RED, 0.072, ENAMEL)
        g.place(louvre, (CAB_X, crown_y(1.801), side*1.801), turn(pitch=-TAU/4+side*0.08))
    # A chased ridge along the centre of the curved roof.
    g.rod((CAB_X-2.38, crown_y(0)-0.008, 0), (CAB_X+2.38, crown_y(0)-0.008, 0),
          0.052, RED, n=8)


def driver_window():
    pane = Rail()
    pane.arch((0, 0, 0.042), 1.574, 1.907, 0.146, ABYSS)
    pane.arch((0, 0, 0.107), 1.482, 1.817, 0.135, GOLD, GILT)
    pane.arch((0, -0.011, 0.16), 1.302, 1.654, 0.116, BRONZE, GILT)
    pane.arch((0, -0.016, 0.211), 1.208, 1.542, 0.084, CREAM, GLASS)
    v = pane.v[-1]
    pane.c[-1] = blend(rgb("ed9549"), rgb("fff3b6"), np.clip(0.57+0.66*v[:, 1], 0, 1))
    pane.box((0, -0.014, 0.255), (0.063, 1.576, 0.066), BRASS, 0.016, GILT)
    pane.box((0, 0.177, 0.256), (1.215, 0.069, 0.069), BRASS, 0.014, GILT)
    pane.box((0, -0.921, 0.132), (1.693, 0.139, 0.309), BRASS, 0.043, GILT)
    for side in TWINS:
        pane.rod((0.021*side, 0.186, 0.266), (0.434*side, 0.591, 0.266), 0.021, BRASS, GILT, n=7)
        pane.stud((side*0.689, -0.665, 0.178), 0.036, PALE)
    return pane


def side_wall(window):
    g = Rail()
    for side in TWINS:
        x = side*0.892
        g.place(window, (x, 0.176, 0))
        g.lip((x, -1.356, 0.024), 1.605, 0.724, 0.126, 0.055, 0.027, GOLD)
        g.box((x, -1.356, 0.01), (1.616, 0.727, 0.051), INK, 0.1, ENAMEL)
        for k in range(3):
            g.box((x, -1.228-k*0.138, 0.061), (1.071-k*0.141, 0.071, 0.055), NIGHT,
                  0.024, ENAMEL)
        g.bent([(side*1.754, -1.702, 0), (side*1.756, -1.64, 0.17),
                (side*1.756, -0.628, 0.17), (side*1.754, -0.566, 0)], 0.048, BRASS)
    g.box((0, -0.269, 0.05), (0.143, 3.031, 0.177), CORAL, 0.045, ENAMEL)
    for y in (-1.66, -0.916, 1.131):
        g.stud((0, y, 0.147), 0.056)
    return g


def stern_wall(window):
    g = Rail()
    g.place(vestibule(), (0, -0.706, 0), scale=(1.093, 0.985, 1.116))
    g.drum((0, 0.981, 0.091), 0.366, 0.198, ABYSS, 0.013, spin=Z)
    g.place(badge(), (0, 0.981, 0.188), scale=0.984)
    for side in TWINS:
        x = 2.327*side
        g.place(window, (x, 0.146, 0), scale=(0.973, 1, 1))
        # Recessed side lights beneath the two rear windows.
        g.box((x, -1.393, 0.067), (1.493, 0.737, 0.149), ABYSS, 0.128, ENAMEL)
        g.lip((x, -1.393, 0.131), 1.39, 0.654, 0.121, 0.047, 0.035, BRASS)
        g.drum((x, -1.393, 0.181), 0.265, 0.124, GOLD, 0.024, GILT, n=20, spin=Z)
        g.drum((x, -1.393, 0.242), 0.216, 0.07, PORT, 0.019, n=20, spin=Z)
        g.orb((x, -1.393, 0.259), (0.184, 0.184, 0.096), POPPY, n=16, rows=9)
        for s in TWINS:
            g.stud((x+s*0.466, -1.393, 0.157), 0.062, GOLD)
        # Copper corner passengers' handles outside the window frames.
        hand = [(side*3.214, -1.429, 0.01), (side*3.214, -1.358, 0.207),
                (side*3.214, -0.279, 0.207), (side*3.214, -0.201, 0.01)]
        g.bent(hand, 0.049, BRASS, n=8)
    return g


def cab(g):
    g.moulding((CAB_X, 0, 0), [(3.941, 6.984, 0.315, -2.178), (4.044, 7.14, 0.389, -2.001),
                                (4.044, 7.14, 0.389, 1.361), (4.064, 7.134, 0.394, 1.684)],
               NIGHT, ENAMEL, UP, 6, close=True)
    for y, length, width, h, col, kind in [
            (-1.967, 4.203, 7.315, 0.138, BRASS, GILT),
            (-1.873, 4.143, 7.247, 0.082, RED, ENAMEL),
            (1.253, 4.166, 7.291, 0.093, BRASS, GILT),
            (1.358, 4.211, 7.337, 0.136, BLUE, ENAMEL)]:
        g.board((CAB_X, y, 0), (length, h, width), col, 0.375, kind, steps=4)
    window = driver_window()
    side = side_wall(window)
    g.place(stern_wall(window), (CAB_X-2.022, 0, 0), turn(-TAU/4))
    for s in TWINS:
        g.place(side, (CAB_X, 0, s*3.57), I if s > 0 else turn(TAU/2))
        g.place(window, (CAB_X+2.021, 0.172, s*2.619), turn(TAU/4), (0.816, 1, 1))
        for f in TWINS:
            x, z = CAB_X+f*1.901, s*3.463
            g.drum((x, -0.287, z), 0.161, 3.266, CORAL, 0.041, n=16)
            for y in (-1.668, -0.906, 1.093):
                g.drum((x, y, z), 0.181, 0.109, GOLD, 0.023, GILT, n=16)
    canopy(g)
