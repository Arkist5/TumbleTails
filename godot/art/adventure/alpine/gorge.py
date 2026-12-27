"""Continuous 144 m stretch of river, banks, and terraces.

Both the channel and the upland contours are periodic in X. Houses, pines,
and lamps leave shadow or light marks on the shared snow before export.
"""
import numpy as np

from enamel import TAU, Kit, mix, rgb, rng, smooth, surface, unit

RIVER = -28.0
POND = (20.0, 37.0, -12.4)
MILL = -29.0
X = np.linspace(-72, 72, 97)
LOW = np.array([-0.14, 0, 0.065, 0.16, 0.205, 0.32, 0.43, 0.51, 0.58, 0.75, 0.81, 0.90, 1])
HIGH = np.r_[np.arange(26, 58, 2), 59, 62, 65, 68, 72, 76, 80, 85, 91, 97, 104, 111, 117, 124]


def shore(x, side):
    a = np.asarray(x)*(TAU/144)
    middle = 1.52*np.sin(a-0.3) + 0.79*np.cos(3*a+0.4)
    return 12.3 + 1.59*np.sin(2*a+side*0.7) + 1.05*np.cos(5*a+side) + side*middle


def tributary(d):
    """Centre, half-width, surface height of the mill stream."""
    t = np.maximum(0.0, np.asarray(d)-24.0)
    x = MILL + 8.3*np.sin(t*0.082)*smooth(0, 24, t) + 0.21*t
    width = 2.8 + 0.65*np.sin(t*0.21) + 0.32*np.cos(t*0.37)
    h = -15.15 + 0.113*t + 7.4*smooth(19, 29, t)
    return x, width, h


def rink(x, z):
    return np.hypot((x-POND[0])/14.3, (z-POND[1])/8.05)


def height(x, z):
    x, z = np.asarray(x), np.asarray(z)
    d, side = np.abs(z), np.sign(z)
    a = x*(TAU/144)
    b = shore(x, side)
    u = np.minimum((d-b)/(24-b), 1)
    h = np.interp(u, LOW, [-30.8, RIVER, -27.28, -26.86, -26.62, -23.02, -22.18, -21.86,
                           -21.2, -17.47, -16.77, -15.73, -15.2])
    rough = 0.74*np.cos(6*a+side+3*u) + 0.42*np.sin(13*a-2*u) + 0.22*np.cos(27*a+6*u)
    h += smooth(0, 0.25, u)*(1-smooth(0.76, 1, u))*rough*1.42
    roll = 1.28*np.cos(2*a+side*1.54+d*0.125) + 0.84*np.sin(4*a-0.32*side-d*0.095)
    roll += 0.49*np.sin(7*a+side*d*0.23) + 0.23*np.sin(15*a-0.25*d)
    h += smooth(0.16, 0.94, u)*roll*(1.03 + 1.08*smooth(24, 77, d))
    h += 5.7*smooth(24, 44, d) + 11.32*smooth(45, 86, d) - 16*smooth(88, 124, d)

    def terrace(cx, cz, rx, rz, pad, inner, outer):
        mask = smooth(outer, inner, np.hypot((x-cx)/rx, (z-cz)/rz))
        return h + (pad-h)*mask

    # Wind-sheltered market and frozen skating rink on the sunny side.
    h = terrace(-25.5, 45, 23, 10.4, -8.8 + 0.17*(d-44), 0.84, 1.69)
    h = terrace(20, 37, 14.3, 8.05, POND[2]+0.31, 1.25, 1.67)
    h -= 1.57*smooth(1.06, 0.92, rink(x, z))
    h = terrace(34, -44.5, 18, 11.7, -9.25 + 0.13*(d-44), 0.83, 1.54)

    # Leave a notch below the water. The glacial stream rises into the
    # tree line, disappears behind a ridge, and spills over the near bank.
    stream, width, level = tributary(d)
    shoulder = smooth(width+13, width+4, np.abs(x-stream))
    shoulder *= (side < 0) * smooth(21, 24, d) * smooth(88, 78, d)
    h += np.maximum(0, level+1.5+0.52*np.sin(x)-h)*shoulder
    mask = smooth(width+2.35, width-0.42, np.abs(x-stream))
    mask *= (side < 0) * smooth(16, 21, d) * smooth(85, 76, d)
    h += (level - 1.05 - h)*mask
    return h


def marks(c, x, z, stamps):
    for px, pz, rx, rz, shade, strength in stamps:
        dx = np.abs(x-px)
        dx = np.minimum(dx, 144-dx)
        weight = np.maximum(0, 1 - (dx/rx)**2 - ((z-pz)/rz)**2)
        c = mix(c, shade, weight**2*strength)
    return c


def bank_grid(side, foundations):
    bank = shore(X, side)
    z = np.vstack([bank + LOW[:, None]*(24-bank), np.broadcast_to(HIGH[:, None], (len(HIGH), len(X)))])
    z *= side
    x = np.broadcast_to(X, z.shape)
    y = height(x, z)
    # A shallow flat grade in front of each chalet gives the steps a
    # landing even on the steeper hills. Keep the water contours intact.
    stream, width, _ = tributary(np.abs(z))
    safe = smooth(1.06, 1.42, rink(x, z)) if side > 0 else smooth(width+1, width+3.5, np.abs(x-stream))
    safe *= smooth(23, 28, np.abs(z))
    for cx, cy, cz, scale, yaw in foundations:
        if cz*side < 0:
            continue
        dx, dz = (x-cx)/scale, (z-cz)/scale
        along = np.sin(yaw)*dx+np.cos(yaw)*dz
        across = np.cos(yaw)*dx-np.sin(yaw)*dz
        pad = smooth(6.4, 3.1, np.abs(across))*smooth(6.5, 4.0, np.abs(along-0.74))
        rise = (0.1 - 0.71*smooth(2, 4.05, along))*scale
        y += (cy+rise-y)*pad*safe
    return np.stack([x, y, z], -1)


def sample(bank, field, x, z):
    """Bilinear lookup in the bank's nonuniform depth rows."""
    col = np.clip(((x-X[0])/(X[1]-X[0])).astype(int), 0, len(X)-2)
    t = (x-X[col])/(X[1]-X[0])
    rows = np.abs(bank[..., 2])
    depths = rows[:, col]*(1-t) + rows[:, col+1]*t
    row = np.clip(np.sum(depths <= np.abs(z), axis=0)-1, 0, len(rows)-2)
    def along(i, values):
        return values[i, col]*(1-t) + values[i, col+1]*t
    a, b = along(row, rows), along(row+1, rows)
    u = np.clip((np.abs(z)-a)/(b-a), 0, 1)
    return along(row, field)*(1-u) + along(row+1, field)*u


def flank(kit, side, stamps, v):
    x, y, z = np.moveaxis(v, -1, 0)
    across = np.gradient(v, axis=1)
    across[:, 0] = across[:, -1] = (v[:, 1]-v[:, -2]+[144, 0, 0])*0.5
    n = side*unit(np.cross(np.gradient(v, axis=0), across))
    light = smooth(0.02, 1.07, 0.72*n[..., 1] - 0.75*n[..., 0] - 0.25*n[..., 2])
    rock = mix("202846", "4c4b72", light)
    snow = mix("405893", "93b3dd", light)
    frost = smooth(0.36, 0.61, n[..., 1])
    frost[:len(LOW)] *= np.array([0, 0, 0.95, 0.9, 0.28, 0, 0.21, 0.85, 0.2, 0, 0.54, 1, 1])[:, None]
    c = mix(rock, snow, frost)
    c = mix(c, "273962", smooth(37, 102, np.abs(z))*0.53)
    c = mix(c, "172952", smooth(-17.5, -28, y)*0.32)
    c = mix(c, "81a1cd", smooth(1.52, 1.02, rink(x, z)))
    c = marks(c, x, z, stamps)
    surface(kit, v, c, reverse=side < 0)
    return c


def streak(kit, x, z, y, half, paint):
    """A broken line on the water or the ice. The ends taper to a point."""
    x, z = np.asarray(x), np.asarray(z)
    d = unit(np.stack([-np.gradient(z), np.gradient(x)], -1))
    offset = d*np.asarray(half)[..., None]
    row = np.stack([x, z], -1)
    ribbon = np.stack([row-offset, row+offset])
    v = np.insert(ribbon, 1, y, axis=2)
    surface(kit, v, rgb(paint))


def channel(kit):
    south, north = shore(X, -1), shore(X, 1)
    width = np.array([0, 0.022, 0.06, 0.14, 0.23, 0.37, 0.5, 0.63, 0.77, 0.86, 0.94, 0.978, 1])
    z = -south - 0.45 + width[:, None]*(north+south+0.90)
    x = np.broadcast_to(X, z.shape)
    v = np.stack([x, np.full_like(x, RIVER), z], -1)
    r = 2*np.abs(width[:, None]-0.5)
    glint = 0.18*np.sin(x*TAU/36+z*1.22) + 0.075*np.cos(x*TAU/12-z*1.5)
    c = mix("142856", "3276a0", smooth(0.1, 1.06, r+glint))
    c = mix(c, "67b8d0", smooth(0.6, 0.96, r)*0.34)
    c = mix(c, "153960", smooth(0.90, 1, r)*0.73)
    surface(kit, v, c)
    rand = rng(887)
    for _ in range(220):
        side = rand.choice([-1, 1])
        x0 = rand.uniform(-66, 66)
        extent = rand.uniform(0.9, 5.8)
        offset = rand.uniform(0.29, 0.97)
        t = np.linspace(-1, 1, 5)
        sx = x0 + t*extent
        sz = offset*(shore(x0, side)*0.7 + shore(sx, side)*0.30) + 0.22*np.sin(x0+t*2)
        color = rand.choice(["4578a7", "5f98bb", "488cb3", "234c7a", "66b9c7"])
        h = RIVER + rand.uniform(0.012, 0.058)
        streak(kit, sx, side*sz, h, rand.uniform(0.045, 0.17)*(1-t**2), color)


def valley():
    from falls import cascades, ledges
    from firs import woodland
    from skaters import gathering, ice
    from village import villages

    kit = Kit()
    stamps = []
    channel(kit)
    cascades(kit)
    ledges(kit, stamps)
    foundations = []
    forbidden = villages(kit, stamps, foundations)
    gathering(kit, stamps, forbidden)
    banks = {s: bank_grid(s, foundations) for s in (-1, 1)}
    woodland(kit, stamps, forbidden, banks)
    flank(kit, -1, stamps, banks[-1])
    snow = flank(kit, 1, stamps, banks[1])
    ice(kit, banks[1], snow)
    return kit
