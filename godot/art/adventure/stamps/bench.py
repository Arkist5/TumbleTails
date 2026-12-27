"""The factory's die, screw, bead and curved pinstripe tools. Metres, Y up, Z out."""
from math import cos, pi, radians, sin
from pathlib import Path
import sys

import numpy as np

HERE = Path(__file__).resolve().parent
sys.dont_write_bytecode = True
sys.path.insert(0, str(HERE.parent/"rail"))

from works import ENAMEL, GILT, I, SATIN, TAU, Rail, blend, rgb, soft_path, turn  # noqa: E402
from carving import axis, joins  # noqa: E402

GLASS, LENS = 3, 4
ZERO, X, Y, Z = np.zeros(3), *np.eye(3)
FACE = turn(pitch=pi/2)
UP = turn(pitch=-pi/2)
MIRROR = np.diag((-1., 1., 1.))
BROW = np.array((.702, 2.27, 1.568))
JAW = np.array((0., 1.24, 1.475))
SIDES = ((1., "L"), (-1., "R"))

INK, PLUM, RUBBER, NIGHT, SLATE = map(rgb, ("12132a", "371728", "232339", "1b2941", "435372"))
IRON, STEEL, SHINE = map(rgb, ("535778", "8d9fb7", "d3e7ec"))
VERDIGRIS, DEEP, PETROL, TEAL, MINT = map(rgb, ("163d4b", "115869", "117780", "24a29f", "a3ecdd"))
WINE, OXBLOOD, RED, SCARLET, CORAL, ROSE = map(rgb, ("651530", "a41e31", "df2932", "f74531", "ff7152", "ff9691"))
UMBER, BRONZE, COPPER, HONEY, GOLD, PALE = map(rgb, ("5b2727", "8e482a", "cf6d2c", "eb992e", "ffc042", "ffe495"))
OCHRE, AMBER, LIGHT = map(rgb, ("f3a91d", "ff831b", "fff197"))
TAN, BUFF, CREAM, CHINA = map(rgb, ("cb8951", "f9c57b", "ffe6b1", "fff6d9"))


def v(x, y, z):
    return np.array([x, y, z], dtype=float)


def angles(n, start=0.):
    return np.arange(n)*TAU/n+start


def rot(x=0., y=0., z=0.):
    return turn(yaw=radians(y), pitch=radians(x), roll=radians(z))


def around(a, r=1., y=.0):
    return v(sin(a)*r, y, cos(a)*r)


def norm(q):
    q = np.asarray(q, float)
    return q/np.maximum(1.e-12, np.linalg.norm(q, axis=-1, keepdims=True))


def soft(points, count=1, weight=.225):
    q = np.array(points, float)
    for _ in range(count):
        d = np.roll(q, -1, axis=0)-q
        q = np.stack((q+weight*d, q+(1.-weight)*d), 1).reshape(-1, 2)
    return q


def curl(path, steps=3):
    return soft_path(path, steps)


def smooth(t):
    t = np.clip(t, .0, 1.)
    return t*t*(3.-2.*t)


def cross(u, w):
    return u[..., 0]*w[..., 1]-u[..., 1]*w[..., 0]


def fill(points):
    """Triangulate a counterclockwise profile, including crowns with deep notches."""
    ids = list(range(len(points)))
    result = []
    while len(ids) > 3:
        q = points[ids]
        prev, nxt = np.roll(q, 1, 0), np.roll(q, -1, 0)
        bend = cross(q-prev, nxt-q)
        for j in np.argsort(-bend):
            if bend[j] < 1.e-10:
                break
            a, b, c = prev[j], q[j], nxt[j]
            inside = ((cross(b-a, q-a) >= -1.e-11) & (cross(c-b, q-b) >= -1.e-11)
                      & (cross(a-c, q-c) >= -1.e-11))
            if inside.sum() == 3:
                result.append((ids[j-1], ids[j], ids[(j+1)%len(ids)]))
                ids.pop(j)
                break
        else:
            raise ValueError("crossing cutout")
        if len(ids) == len(q):
            raise ValueError(f"bad profile {q}")
    result.append(tuple(ids))
    return np.asarray(result)


def inset(p, distance):
    tangent = norm(np.roll(p, -1, axis=0)-p)
    normal = tangent[:, ::-1]*(-1., 1.)
    avg = norm(normal+np.roll(normal, 1, axis=0))
    return p+avg*(distance/np.maximum((avg*normal).sum(1), .37))[:, None]


def loop(q):
    return np.vstack((q, q[0]))


def curve_band(path, wide):
    spine = np.array(path, float)
    edge = norm(np.gradient(spine, axis=0))[:, ::-1]*(-1., 1.) * np.asarray(wide)[..., None]
    return np.vstack((spine+edge, (spine-edge)[::-1]))


class Foundry(Rail):
    """Individual reliefs keep their own origin until merged and painted."""
    def attach(self, other, at=ZERO, spin=I, size=1.):
        p, f, c, uv = other.arrays()
        basis = spin*np.asarray(size)
        if np.linalg.det(basis) < 0:
            f = f[:, ::-1]
        self.add(p@basis.T+at, f, c, uv)

    def twins(self, other, at=ZERO, spin=I, size=1.):
        self.attach(other, at, spin, size)
        self.attach(other, MIRROR@at, MIRROR@spin, size)

    def panel(self, at, outline, depth, paint, lip=.013, finish=ENAMEL, spin=I):
        """Cut, bevel and cap a plate. The front is normal to +Z."""
        poly = np.asarray(outline, float)
        if cross(poly, np.roll(poly, -1, axis=0)).sum() < 0:
            poly = poly[::-1]
        h, b = depth*.5, min(lip, .39*depth)
        inner = inset(poly, b)
        # Short vertices at a rounded tip must keep their order after the inset.
        for _ in range(6):
            advances = np.roll(inner, -1, 0)-inner
            if ((advances*(np.roll(poly, -1, 0)-poly)).sum(1) > 0.).all():
                break
            b *= .68
            inner = inset(poly, b)
        rings = ((inner, -h), (poly, -h+b), (poly, h-b), (inner, h)) if b else ((inner, -h), (inner, h))
        count = len(poly)
        points = np.vstack([np.column_stack((xy, np.full(count, z))) for xy, z in rings])
        cap = fill(inner)
        faces = np.vstack((cap[:, ::-1], joins(count, len(rings)), cap+(len(rings)-1)*count))
        self.add(points@spin.T+at, faces, paint, (1., finish))

    def rollers(self, at, profile, paints, finish=ENAMEL, n=48, spin=I, scale=1., shape=None):
        """Body of revolution with colour changes along the curvature of the metal."""
        assert len(paints) == len(profile)
        self.turned(at, profile, np.repeat(np.asarray(paints), n, axis=0), finish,
                    n, spin, scale, shape)

    def smooth_cord(self, path, radius, paint, finish=GILT, n=8, per=3):
        pts = curl(path, per)
        w = np.asarray(radius)
        if w.ndim:
            w = np.interp(np.linspace(0, len(path)-1, len(pts)), np.arange(len(w)), w)
        self.pipe(pts, w, paint, finish, n)

    def sew(self, path, paint=CHINA, length=.069, radius=.010, finish=SATIN):
        p = np.asarray(path, float)
        arc = np.r_[.0, np.linalg.norm(np.diff(p, axis=0), axis=1).cumsum()]
        count = max(1, int(arc[-1]/(1.69*length)))
        for k in range(count):
            q = np.array([.18, .82])+k
            a, b = np.stack([np.interp(q*arc[-1]/count, arc, line) for line in p.T], 1)
            self.rod(a, b, radius, paint, finish, 4)

    def screw(self, at, radius=.066, spin=I, paint=GOLD, theta=22., cross_slot=False):
        """Large, safe toy screw with a dark recessed slot."""
        self.turned(at, [(1., -.206), (1., .09), (.803, .351), (.472, .395), (0., .403)],
                    paint, GILT, 8 if radius < .082 else 10, spin@FACE, radius)
        for a in ([theta, theta+90.] if cross_slot else [theta]):
            x, y = np.meshgrid((-.682, .0, .682), (-.108, .108))
            p = np.stack((x, y, .415-.069*x*x), -1)
            self.patch((p*radius)@(spin@rot(z=a)).T+at, INK, GILT)

    def gem(self, at, size, tint=AMBER, spin=I, finish=LENS, sides=8):
        """Faceted cabochon. Its broad flashes are painted as well as reflected."""
        a = angles(sides, pi/sides)
        circle = np.stack([np.sin(a), np.cos(a), np.zeros(sides)], 1)
        stages = ((.70, -.52), (1., -.04), (.965, .135), (.643, .449), (.43, .504))
        rows = [circle*r+Z*h for r, h in stages]
        points = np.vstack(rows+[Z[None, :]*.506])
        caps = np.array([(j, (j+1)%sides, len(points)-1-sides*(len(rows)-1)) for j in range(sides)])
        faces = np.vstack((joins(sides, len(rows)), caps+sides*(len(rows)-1)))[:, ::-1]
        xyz = points[faces].reshape(-1, 3)
        normals = norm(np.cross(points[faces[:, 1]]-points[faces[:, 0]], points[faces[:, 2]]-points[faces[:, 0]]))
        light = np.clip(normals@v(-.76, .882, .331), .0, 1.)
        paint = blend(tint*.81, LIGHT, light**3)
        self.add((xyz*size)@spin.T+at, np.arange(len(xyz)).reshape(-1, 3),
                 np.repeat(paint, 3, axis=0), (1, finish))

    def warning(self, radius, bottom, height, count, paint=OCHRE, spin=I, at=ZERO, skew=.48, phase=.0):
        """Wrap diagonal safety stripes exactly once around the drum."""
        arc = TAU/count
        # Follow the constant radius closely enough to sit above the backing.
        edge = np.linspace(0., 1., 3 if count >= 22 else 4)
        t, u = np.meshgrid(edge, edge, indexing="ij")
        for i in range(count):
            a = phase+arc*(i+u*.516+skew*t)
            q = np.stack((radius*np.sin(a), bottom+height*t, radius*np.cos(a)), -1)
            self.patch(q@spin.T+at, paint, ENAMEL)

    def ridge(self, at, radius, z, thick, paint=GOLD, spin=I, finish=GILT, n=30):
        self.hoop(at+z*spin[:, 2], radius, thick, paint, finish, n, spin@FACE, 6)

    def hoop(self, at, radius, thickness, paint, finish=GILT, n=22, spin=I, sides=None):
        sections = sides or (5 if thickness < .036 else 6)
        super().hoop(at, radius, thickness, paint, finish, n, spin, sections)
