"""Tiny second valley and winter town lights beyond the vanishing rails."""
import numpy as np

from enamel import COLD, TAU, Kit, box, mix, rgb, rng, smooth, spin, surface, tile, turn
from village import eaves, pane

HAZE = "435383"


def ridge(s, side):
    t = s*side
    h = -7.18 + 13.7*np.exp(-((t+28.5)/17.3)**2) + 9.8*np.exp(-((t-22.4)/13.6)**2)
    h += 0.82*np.sin(0.48*s-1.2*side) + 1.72*np.cos(0.22*s+0.78) + 0.22*np.cos(0.89*s)
    h += 2.36*smooth(12, 4, np.abs(s))
    return h - 8*smooth(38, 60, np.abs(s))


def point(s, r, y, side):
    angle = s/117 + side*TAU/4
    return np.stack([r*np.sin(angle), y, r*np.cos(angle)], -1)


def house(rand, width, upper, spire):
    result = Kit()
    wall = rand.choice(["485381", "5d5781", "4a4975", "545886"])
    high = 4.97 if spire else 3.12 if upper else 1.94
    w = width/2
    box(result, (0, (high-3.15)/2, 0), (width, high+3.15, 1.48), wall)
    pane(result, 0, -0.92, 0.755, width, 1.88, "42476c")
    pane(result, 0, -0.52, 0.767, 0.69, 1.97, "3b4168")
    pane(result, 0, 0.10, 0.784, 0.33, 0.45, "df976c")
    pane(result, 0, high-0.12, 0.774, width, 0.21, "3c456a")
    if spire:
        spin(result, (0, high, 0), [(1.75, 0), (1.32, 0.56), (0, 4.7)], 4,
             ["494777", "6175a4", "a0a4c8"], phase=TAU/8)
        box(result, (0, high+4.48, 0), (0.21, 0.51, 0.21), "ffbb83")
        pane(result, 0, high-0.29, 0.79, width+0.22, 0.12, "8192b5")
    else:
        result.add([(-w, high, 0.74), (w, high, 0.74), (0, high+w*0.84, 0.74)],
                  [(0, 1, 2)], rgb(wall), COLD)
        roof = Kit()
        eaves(roof, w+0.17, 0.92, high-0.21, 0.27, True)
        for c in roof.c:
            c[:] = mix(c, HAZE, 0.67)
        result.merge(roof)
        if rand.random() < 0.54:
            box(result, (w*0.52, high+0.52, 0.1), (0.31, 1.23, 0.35), "535584")
    for y in ([high-0.96, high-2.22] if upper or spire else [high-0.96]):
        for x in (-w*0.43, w*0.43):
            paint = rand.choice(["e09c6b", "efba83", "ce7970", "68749c"])
            pane(result, x, y, 0.78, 0.66, 0.89, "40446c")
            pane(result, x, y, 0.795, 0.47, 0.69, paint)
            pane(result, x, y-0.39, 0.798, 0.76, 0.087, "7d90b6")
    return result


def towns(kit):
    for side in (-1, 1):
        rand = rng(165+side)
        s = np.linspace(-69, 69, 222)
        cap = ridge(s, side)
        h = np.stack([np.full_like(s, -41), cap-6.9, cap-5.7, cap-5.05, cap-4.6,
                      cap-2.4, cap-0.21, cap])
        r = np.array([115.5, 116.21, 116.43, 116.55, 116.73, 117.2, 118.15, 119.53])[:, None]
        v = point(s, r, h, side)
        c = mix(HAZE, "7789b4", smooth(cap-6.9, cap+0.33, h)*smooth(-14, 2, cap)*0.62)
        c = mix(c, "454c7b", 0.25*smooth(-5, 3, h)*(0.5+0.5*np.sin(s*0.7)))
        path = smooth(7, 10, np.abs(s))*smooth(48, 44, np.abs(s))
        pools = (0.5 + 0.5*np.cos((np.abs(s)-8.5)*(TAU/2.2)))**2
        c[3] = mix(c[3], "c79792", path*(0.122+0.19*pools))
        # Keep the vanishing point the *same* blue as the end of the rails.
        c = mix(HAZE, c, smooth(6.25, 13.5, np.abs(s)))
        surface(kit, v, c)
        for distance in (-1, 1):
            for s in np.arange(11.2, 46, 3.64):
                s = (s + rand.uniform(-0.61, 0.61))*distance
                if rand.random() < 0.19:
                    continue
                spire = side*distance < 0 and 24 < abs(s) < 28.3
                w = 1.93 if spire else rand.uniform(2.4, 3.62)
                at = point(s, 118.14, ridge(s, side)-1.04, side)
                yaw = s/117 + side*TAU/4 + TAU/2
                hut = house(rand, w, rand.random() < 0.44, spire)
                kit.merge(hut, turn(yaw), at)
            for s in rand.uniform(9, 51, 23)*distance:
                h = rand.uniform(1.64, 3.86)
                at = point(s, 117.48, ridge(s, side)-2.79, side)
                spin(kit, at, [(0.14, -1.91), (0.13, h*0.24), (0.94, h*0.13),
                               (0.37, h*0.51), (0.68, h*0.41), (0.15, h*0.74),
                               (0.39, h*0.61), (0, h)], 5,
                     [HAZE, "374065", "374b71", "637ca2", "354b73", "60789d", "435481", "8ba2c3"])
            # Lamplight halfway up the lower terrace.
            for s in np.arange(8.5, 47.5, 2.2)*distance:
                h = ridge(s, side)-3.48
                body = Kit()
                pane(body, 0, -0.82, 0, 0.098, 2.06, "374871")
                tile(body, [(-0.12, 0.05, 0.02), (0.12, 0.05, 0.02),
                            (0.175, 0.47, 0.02), (-0.175, 0.47, 0.02)], "eea66d")
                body.add([(-0.224, 0.442, 0.041), (0.224, 0.442, 0.041), (0, 0.683, 0.041)],
                         [(0, 1, 2)], rgb("8697ba"), COLD)
                kit.merge(body, turn(s/117 + side*TAU/4 + TAU/2), point(s, 116.47, h, side))
