"""Wind-swept evergreens in three silhouettes plus the skating tree."""
import numpy as np

from enamel import HOT, TAU, Kit, rgb, rng, spin, surface, turn
from gorge import MILL, height, rink, sample, tributary
from village import star

# Each flare has a cool black underskirt, a teal band of needles, a pale
# draping edge in moonlight and a blue contact shadow under the next tier.
FIR = [
    [(0.102, -0.41, "382a3d"), (0.102, 0.17, "34243c"),
     (1.0, 0.113, "12344d"), (0.854, 0.19, "194f59"), (0.34, 0.426, "254964"),
     (0.787, 0.346, "103447"), (0.675, 0.422, "24586a"), (0.217, 0.666, "214461"),
     (0.542, 0.578, "173c51"), (0.45, 0.655, "2b6875"), (0, 1, "aecde1")],
    [(1.0, -0.08, "183556"), (0.36, 0.361, "397d86"),
     (0.79, 0.267, "102d49"), (0.63, 0.384, "5589a5"), (0.19, 0.638, "285673"),
     (0.515, 0.532, "12334d"), (0, 1, "8ab2ce")],
    [(1.0, -0.13, "16284b"), (0.31, 0.40, "355679"),
     (0.67, 0.33, "173153"), (0.23, 0.613, "3c6891"), (0, 1, "7694c2")],
]


def evergreen(kit, rand, at, w, h, detail, festive=False):
    n = 16 if festive else (8, 6, 5)[detail]
    r, y, _ = zip(*FIR[detail])
    angle = (np.arange(n) + rand.random())*TAU/n
    sway = rand.uniform(-0.07, 0.086)
    lobes = np.cos(np.arange(n)*np.pi)
    reach = np.asarray(r)[:, None]*rand.uniform(0.93, 1.06, n)*(1+0.078*lobes)
    bend = rand.uniform(-0.018, 0.018, n) - 0.037*lobes
    v = np.stack([w*np.cos(angle)*reach + sway*w*np.array(y)[:, None],
                  h*(np.array(y)[:, None]+bend*reach),
                  w*np.sin(angle)*reach], -1)
    c = np.array([rgb(p) for _, _, p in FIR[detail]])[:, None]
    light = (1-0.4*np.cos(angle))[None, :, None]
    if festive:
        light = light*[0.62, 1.22, 0.63]
    else:
        light = light*rand.uniform(0.72, 1.16)*rand.uniform([0.73, 0.85, 0.96], [1.03, 1.12, 1.05])
    if detail > 0:
        surface(kit, v + at, c*light, wrap=True)
    else:
        # Separate rings for a crisp edge where snow overhangs the boughs.
        for begin, end in ((0, 3), (3, 6), (6, 9), (9, 10)):
            paint = c[begin:end+1].copy()
            if begin:
                paint[0, 0] = rgb("368381" if festive else "779fc4")
            surface(kit, v[begin:end+1] + at, paint*light, wrap=True)


def skating_tree(kit, stamps):
    rand = rng(412)
    x, z = 34.4, 44.1
    y = float(height(x, z))
    evergreen(kit, rand, (x, y, z), 4.35, 12.43, 0, True)
    bulbs = ("ff7459", "ffe188", "56c6de", "ffb250", "f95b78", "ffdc83")
    for row, (radius, lift, count) in enumerate([(4.12, 2.42, 16), (3.06, 5.66, 13), (2.03, 8.21, 10)]):
        for i in range(count):
            a = (i + row*0.71)*TAU/count
            at = (x+np.sin(a)*radius, y+lift+np.cos(3*a+row)*0.53, z+np.cos(a)*radius)
            spin(kit, at, [(0, -0.34), (0.33, 0), (0, 0.31)], 5, bulbs[(i+row)%6], HOT)
    topper = Kit()
    star(topper, (0, 0, 0), 1.11)
    kit.merge(topper, turn(np.pi), (x, y+12.85, z-0.12))
    stamps.append((x, z, 7, 7, "ffa152", 0.55))
    return x, z, 5.2


def woodland(kit, stamps, forbidden, banks):
    rand = rng(50102)
    taken = list(forbidden)

    def plant(x, z, h, detail):
        w = h*rand.uniform(0.195, 0.30)
        if abs(x)+w*1.29 > 71.99 or rink(x, z) < 1.15+w/11:
            return False
        d = abs(z)
        if z < 0:
            stream, width, _ = tributary(d)
            if (d < 85 and abs(x-stream) < width+w+1.7) or (17 < x < 44 and 29 < d < 34):
                return False
        if any((x-cx)**2+(z-cz)**2 < (w+r)**2*0.78 for cx, cz, r in taken):
            return False
        y = float(height(x, z))
        if y+h > 16 or (d-w*1.28 < 23 and y+h > -6.4):
            return False
        taken.append((x, z, w))
        bank = banks[np.sign(z)]
        y = min(y, sample(bank, bank[..., 1], x, z))
        evergreen(kit, rand, (x, y, z), w, h, detail)
        stamps.append((x+w*0.31, z, 2.65*w, 2.38*w, "1e3359", 0.94))
        return True

    for side in (-1, 1):
        # Isolated pines on the ledges, taller woodland in sheltered folds.
        for low, high, short, tall, count, detail in [
                (19.2, 24.5, 3.3, 6.6, 20, 0),
                (27, 54, 5.5, 11.7, 23, 0),
                (28, 59, 3, 9.1, 32, 1),
                (58, 89, 6.3, 13.8, 43, 1),
                (64, 99, 4.1, 12.2, 97, 2)]:
            made = 0
            for _ in range(count*16):
                x, d = rand.uniform(-71, 71), rand.uniform(low, high)
                if side < 0 and d < 29 and abs(x-MILL) < 6.3:
                    continue
                if side > 0 and d < 39 and -39 < x < -6 and low > 25:
                    continue
                if plant(x, d*side, rand.uniform(short, tall), detail):
                    made += 1
                    if made == count:
                        break
