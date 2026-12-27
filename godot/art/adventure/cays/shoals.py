"""An island's outline is shared by its wet sand, terraces and breakers."""
import numpy as np

from trade import TAU, color, mix, noise, rng, sheet, smooth, spin

BEACH = ("99695b", "cf855e", "efae69", "f8cb84", "ffdfa3", "ffe4a5")
REEF = ("3c5160", "678079", "bd8b62", "eab871", "f6d092", "fad595")
SHALE = ("343b59", "454761", "686077", "887180", "b78975", "db9d74")
BASALT = ("343553", "484563", "615875", "75647b", "977777")
LIME = ("68596a", "886a67", "b5826d", "d5a480", "efc48a")
RED = ("4b3b5d", "68425d", "985963", "bb6c58", "d88861")


class Shore:
    def __init__(self, center, radii, height, seed, n=64, tint=BEACH, lump=1.0):
        self.cx, self.cz = center
        self.rx, self.rz = radii
        self.high, self.seed, self.n = height, seed, n
        self.a = np.linspace(0, TAU, n+1)
        self.lump = lump
        self.ink = tint
        self.shadows = []

    def ripple(self, a):
        return 1.0 + self.lump*(0.063*np.sin(3*a+self.seed) + 0.044*np.cos(5*a-self.seed)
                                 + 0.027*np.sin(7*a+0.7*self.seed) + 0.018*np.cos(11*a+self.seed))

    def radius(self, x, z):
        u, v = (x-self.cx)/self.rx, (z-self.cz)/self.rz
        return np.hypot(u, v) / self.ripple(np.arctan2(v, u))

    def level(self, r, a):
        h = np.interp(r, [0, 0.33, 0.58, 0.70, 0.84, 0.92, 0.97, 1, 1.11],
                      [1.0, 0.987, 0.961, 0.86, 0.55, 0.25, 0.125, 0, -1.42])
        h = h + 0.024*np.sin(a*5+self.seed)*smooth(0.04, 0.72, r)*smooth(1, 0.79, r)
        return h*self.high

    def y(self, x, z):
        a = np.arctan2((z-self.cz)/self.rz, (x-self.cx)/self.rx)
        return self.level(self.radius(x, z), a)

    def ground(self, x, z, bury=0.0):
        return x, self.y(x, z)-bury, z

    def shadow(self, x, z, rx, rz, strength=0.39):
        self.shadows.append((x, z, rx, rz, strength))

    def sand(self, k, close=False):
        knots = np.array([1.11, 1.00, 0.97, 0.92, 0.84, 0.70, 0.58, 0.47, 0.33, 0.19, 0])
        # On the little cays the shell and crab shadows fall right
        # across the sand. Keep enough samples to preserve a soft edge.
        r = knots
        if close:
            r = np.sort(np.r_[knots,.885,.813,.778,.735,.651,.619,.535,.412,.371,.273])[::-1]
        r = r[:,None]
        a = self.a[None, :-1]
        x, z = self.cx+r*np.cos(a)*self.ripple(a)*self.rx, self.cz+r*np.sin(a)*self.ripple(a)*self.rz
        y = self.level(r, a)
        # Windrows are part of the sand, with open gaps between them.
        f = .84+.032*np.sin(6*a+self.seed)+.01*np.sin(21*a)
        mark = np.exp(-((r-f)/.033)**2)*np.maximum(0,np.cos(7*a+self.seed)) if close else 0.
        if close:
            y += .055*mark
        v = np.stack([x, y, z], -1)
        c = color(self.ink)[np.minimum(np.searchsorted(-knots,-r[:,0]),5), None]
        c = c*(1+0.049*noise(v, 1.41, self.seed)[..., None])
        if close:
            c = mix(c,"fff4bd",mark*.38)
        for px, pz, rx, rz, amount in self.shadows:
            shade = np.maximum(0, 1-((x-px)/rx)**2-((z-pz)/rz)**2)
            c = mix(c, "53435b", shade*shade*amount)
        sheet(k, v, c, wrap=True)

    def breakers(self, foam, width=2.05, chop=1.0):
        a = self.a[None, :]
        t = np.array([0, 0.11, 0.26, 0.44, 0.69, 0.87, 1])[:, None]
        # The crest is 13 cm above the still sea. Both edges are below
        # low tide. UV runs outward first, then once around the entire cay.
        wave = 0.18*np.cos(8*a+self.seed)+0.08*np.sin(19*a+0.7*self.seed)
        extent = width*(1+0.24*np.sin(4*a-self.seed)+wave)
        off = (t-0.095)*extent
        ripple = self.ripple(a)
        x = self.cx + np.cos(a)*(ripple*self.rx+off)
        z = self.cz + np.sin(a)*(ripple*self.rz+off)
        y = np.array([-0.29, 0.088, 0.13, 0.091, 0.069, 0.103, -0.26])[:, None]
        y = y - (0.25+wave)*np.array([0, 0.21, 0, 0.11, 0.37, 0.25, 0])[:, None]*chop
        c = color(["45bfb0", "96e5cd", "f2fbdb", "79e5cf", "36c8bb", "a1efd4", "47c6c2"])
        c = c[:, None, :]*(0.93-wave[..., None]*0.34)
        uv = np.stack(np.broadcast_arrays(t, a/TAU), -1)
        sheet(foam, np.stack([x, y, z], -1), c, uv, reverse=True)


def rock(k, base, shape, seed, paint=LIME, n=7, green=0.0, scale=1.0):
    """A worn headland with slanted strata and a bevel below the grass."""
    rand = rng(seed)
    w, h, d = shape
    a = (np.arange(n)+rand.random())*TAU/n
    edge = rand.uniform(0.83, 1.15, n)
    r = np.array([0.97, 1, 0.975, 0.92, 0.71, 0.0])[:, None]
    dx = r*w*np.cos(a)*edge
    dz = r*d*np.sin(a)*edge
    tilt = np.cos(a+seed)*0.063 + rand.uniform(-0.045, 0.045, n)
    y = (np.array([-0.39, 0.25, 0.60, 0.79, 0.973, 1.0])[:, None] + r*tilt[None, :])*h
    x = dx + rand.uniform(-0.22, 0.22)*w*y/h
    z = dz + rand.uniform(-0.21, 0.21)*d*y/h
    c = color(paint)[[0,1,2,2,3,4], None]*rand.uniform(0.85, 1.12, (1,n,1))*scale
    c[3] = mix(c[3],paint[3],0.76)
    points = np.stack([x, y, z], -1)+base
    if h>4.5:
        # A soft little ledge splits broad cliff faces. Bend it along
        # the strata so several neighbours never line up at the same height.
        t = rand.uniform(.29,.72)+.13*np.cos(2*a+seed)
        lip = points[1]+t[:,None]*(points[2]-points[1])
        lip[:,0] += .038*w*np.cos(a)
        lip[:,2] += .038*d*np.sin(a)
        shelf = lip + .095*(points[2]-points[1])
        shelf[:,0] -= .062*w*np.cos(a)
        shelf[:,2] -= .062*d*np.sin(a)
        layer = mix(c[1],c[2],t)
        body = np.stack([*points[:2],lip,shelf,*points[2:4]])
        tones = np.stack([*c[:2],layer*.86,layer*1.27,*c[2:4]])
        sheet(k,body,tones,wrap=True)
    else:
        sheet(k,points[:4],c[:4],wrap=True)
    if green > 0:
        c[3] = mix(c[3], "287d54", green)
        c[4] = mix(c[4], "71b93c", green)
        c[5] = mix(c[5], "a2cc43", green)
    sheet(k,points[3:],c[3:],wrap=True)


def mound(k, at, radii, paint, seed, scale=1.0):
    """A high grassy lip above the beach."""
    def roll(v, a):
        s = np.sin(4*a+seed)*0.10 + np.sin(9*a-seed)*0.054
        v[:, :, 0] *= 1+s
        v[:, :, 2] *= 1+s
        v[:, :, 1] += s[None, :]*np.array([0, 0.48, 0.92, 0.96, 0])[:, None]
        return v

    spin(k, at, [(0.94,-0.6), (1,0.17), (0.92,0.51), (0.68,0.91), (0,1)],
         color(paint)*scale, 28, radii, warp=roll)


def scree(k, bank, seed, count, paint=LIME, span=(0, TAU), size=(0.39, 1.48)):
    rand = rng(seed)
    for i in range(count):
        a = rand.uniform(*span)
        r = bank.ripple(a)*rand.uniform(0.86, 1.09)
        x, z = bank.cx + r*np.cos(a)*bank.rx, bank.cz + r*np.sin(a)*bank.rz
        w = rand.uniform(*size)
        rock(k, (x, -0.25, z), (w, w*rand.uniform(0.72, 1.38), w*rand.uniform(0.63, 1.24)),
             seed*10+i, paint, n=6)
