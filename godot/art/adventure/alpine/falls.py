"""Glacial run-off and the ledges along the viaduct."""
import numpy as np

from enamel import TAU, mix, rgb, rng, smooth, spin, surface
from gorge import MILL, RIVER, height, shore, streak, tributary


def stone(kit, rand, at, width, depth, rise, base, pale=False):
    count = int(rand.integers(5, 8))
    a = (np.arange(count)+rand.uniform())*TAU/count
    r = rand.uniform(0.88, 1.12, count)
    dx, dz = np.cos(a)*r*width, np.sin(a)*r*depth
    # The snow patch on the flat crown is just wider than the rock.
    s = np.array([1.07, 1.0, 0.98, 0.76, 0.0])[:, None]
    lip = min(0.42, 0.29*rise)
    h = np.array([-base, rise*0.47, rise-lip, rise*0.94, rise])[:, None]
    h = h + (dx*0.62+dz*0.46)*s*min(0.17, 0.4*rise/width)
    x = dx*s + rand.uniform(-0.12, 0.12)*h
    z = dz*s + rand.uniform(-0.09, 0.09)*h
    if pale:
        paint = ("275064", "3383a5", "74bacb", "b1dbea", "c0deef")
    else:
        paint = ("192543", "2b345a", "394876", "7e9fc8", "91b2dc")
    c = np.array([rgb(t) for t in paint])[:, None] * (1-0.3*np.cos(a))[None, :, None]
    surface(kit, np.stack([x, h, z], -1)+at, c, wrap=True)


def ledges(kit, stamps):
    rand = rng(1911)
    for side in (-1, 1):
        for row, count in [(0.02, 21), (0.43, 17), (0.81, 13)]:
            for x in rand.uniform(-66.7, 66.7, count):
                if side < 0 and abs(x-MILL) < 6.6:
                    continue
                b = shore(x, side)
                z = side*(b+(24-b)*(row+rand.uniform(-0.11, 0.09)))
                y = height(x, z)
                w = rand.uniform(1.29, 3.45)
                dz, h = rand.uniform(0.43, 0.91)*w, rand.uniform(0.28, 1.04)*w
                stone(kit, rand, (x, y-0.35, z), w, dz, h, 1.85 if row < 0.1 else 6.1)
                stamps.append((x, z, 2.1*w, 1.91*dz, "1d2c4f", 0.74))
        for _ in range(12):
            x = rand.uniform(-69, 69)
            if side < 0 and abs(x-MILL) < 6.7:
                continue
            z = side*(shore(x, side) - rand.uniform(0.64, 3.8))
            w = rand.uniform(0.42, 1.64)
            stone(kit, rand, (x, RIVER, z), w, w*0.62, rand.uniform(0.13, 0.39), 0.56, pale=True)


def cascades(kit):
    rand = rng(8513)
    # A lip of spray curves over the ledge, joins the upper millpond
    # without a seam and disappears in the little gorge above the town.
    run = np.array([12.45, 12.81, 13.42, 14.44, 15.68, 16.93, 18.08, 19.05, 20, 21, 22, 23])
    heights = [-28.26, -27.26, -24.58, -21.42, -18.46, -16.31, -15.49, -15.16,
               -15.09, -15.16, -15.15, -15.15]
    d = np.r_[run, np.arange(24, 85, 1)]
    x0, width, level = tributary(d)
    level[:len(run)] = heights
    width += 1.03 + 0.64*smooth(19, 12, d)
    q = np.linspace(-1, 1, 27)[None, :]
    x = x0[:, None] + width[:, None]*q
    z = -d[:, None] + 0.19*np.sin(q*19)*smooth(22, 15, d[:, None])
    y = level[:, None] + np.sin(q*23.7 - d[:, None])*0.058
    y += 0.065*np.cos(q*9.5)*smooth(25, 19, d[:, None])
    foam = np.cos(q*28 + np.sin(q*9) + 0.7*np.cos(d[:, None]*0.82)) + 0.54*np.sin(q*17+d[:, None])
    fall = smooth(22, 18, d[:, None]) + 0.74*smooth(7, 2, np.abs(d[:, None]-47))
    ripple = 0.12*foam + 0.75*fall + 0.18*smooth(0.46, 0.9, np.abs(q))
    c = mix("245683", "77c8d8", np.clip(ripple, 0, 1))
    c = mix(c, "c6e9ec", smooth(0.7, 1.18, foam)*fall*0.78)
    surface(kit, np.stack([x, y, z], -1), c, reverse=True)

    for side in (-1, 1):
        for i in range(6):
            x = MILL + side*rand.uniform(4.4, 5.4)
            d = 15 + i*2.1
            h = 4.9 + (i*0.49) - (2.2 if i == 0 else 0)
            if side < 0 and i >= 3:
                # The lower paddles dip into the mill stream at this bank.
                h = 3.72
            stone(kit, rand, (x, -20, -d), 2.02, 2.12, h, 9.4)
        for d in rand.uniform(28, 58, 8):
            x, w, y = tributary(d)
            stone(kit, rand, (x+side*(w+2.3), y, -d), 1.72, 2.78, rand.uniform(1.13, 2.85), 3.4)
    for j in range(22):
        x = MILL+rand.uniform(-4.8, 4.8)
        d = rand.uniform(11.3, 13.9)
        w = rand.uniform(0.43, 1.25)
        spin(kit, (x, RIVER, -d), [(w, -0.31), (w*1.04, w*0.45), (0, w*1.13)], 6,
             ["519bbf", "92cedc", "c5e1ea"], phase=j*0.52)
    # Concentric broken ripples where the falls reach the river.
    for radius in (3.6, 4.75, 5.84):
        t = np.linspace(0.12, 3, 16)
        streak(kit, MILL + np.cos(t)*radius, -12.6 + np.sin(t)*radius*0.68,
               RIVER+0.085, 0.134*np.sin(t), "a0d4e0")
