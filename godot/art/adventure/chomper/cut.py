"""Loft Chomper's hide and lower jaw as padded, continuous shells. Metres, Y up, +Z forward."""
from math import pi

import numpy as np

from loom import FELT, Part, ease, srgb, unit, v3

# Two face cloths, blue and milk, with plum corduroy inside the mouth.
DEEP, BLUE, COVE = "284292", "3068bc", "58b8e1"
SKY, ICE, MILK = "84d6ef", "cef4f3", "fff7e0"
NAVY, PLUM, WINE = "122047", "43142e", "6e2042"
CORAL, PINK, RED = "ed5e66", "ff92a2", "ed263e"
GOLD, LIGHT, WHITE = "ffb829", "ffe495", "fffef4"
SEAM = .584
HINGE = v3(0., -.070, SEAM)
TAIL = v3(0., .058, -1.562)
CHEEK = .944
RIM = .978
CHIN = .916
LIP = .943


def wash(a, b, t):
    a = np.asarray(srgb(a) if isinstance(a, str) else a)
    b = np.asarray(srgb(b) if isinstance(b, str) else b)
    return a + (b-a) * np.clip(np.asarray(t, float), 0., 1.)[..., None]


class Shell:
    """Sew the matching edges of several panels and smooth their shared seam."""
    def __init__(self):
        self.v, self.points, self.dyes, self.pile, self.tris = {}, [], [], [], []

    def sew(self, p, shade, nap, outward, loop=False):
        rows, columns, _ = p.shape
        ids = np.zeros((rows, columns), dtype=int)
        dye = np.broadcast_to(srgb(shade) if isinstance(shade, str) else shade, p.shape)
        nap = np.broadcast_to(nap, (rows, columns))
        for i, j in np.ndindex(rows, columns):
            key = tuple(np.round(p[i, j], 8))
            if key not in self.v:
                self.v[key] = len(self.points)
                self.points.append(p[i, j])
                self.dyes.append(dye[i, j])
                self.pile.append(nap[i, j])
            ids[i, j] = self.v[key]
        faces = []
        for i in range(1, rows):
            for j in range(0 if loop else 1, columns):
                a, b, c, d = ids[i-1, j-1], ids[i-1, j], ids[i, j], ids[i, j-1]
                for tri in ((a, b, d), (d, b, c)):
                    if len(set(tri)) == 3:
                        faces.append(tri)
        # Test the winding against an outward reference for this panel.
        xyz = np.asarray(self.points)[faces]
        normal = np.cross(xyz[:, 1]-xyz[:, 0], xyz[:, 2]-xyz[:, 0])
        hint = outward(xyz.mean(1)) if callable(outward) else outward
        if np.sum(normal*hint) < 0.:
            faces = [f[::-1] for f in faces]
        self.tris.extend(faces)

    def finish(self, kind=FELT):
        p = np.asarray(self.points)
        faces = np.asarray(self.tris)
        opposite = {(a, b) for row in self.tris for a, b in zip(row, (*row[1:], row[0]))}
        assert len(opposite) == len(faces)*3 and all((b, a) in opposite for a, b in opposite)
        a, b, c = p[faces[:, 0]], p[faces[:, 1]], p[faces[:, 2]]
        normals = np.zeros_like(p)
        nf = unit(np.cross(b-a, c-a))
        for i, (x, y, z) in enumerate(((a, b, c), (b, c, a), (c, a, b))):
            dot = (unit(y-x)*unit(z-x)).sum(1)
            weights = np.arccos(np.clip(dot, -1., 1.))
            np.add.at(normals, faces[:, i], nf*weights[:, None])
        return Part(p, normals, faces, np.asarray(self.dyes), kind, trim=self.pile)


def wave(p):
    """The rear half bends, the sewn smile stays on the head."""
    return ease((-.422-p[..., 2])/1.091)


def arch(rows, angle):
    """Each front row is a half oval with a dipped smile along its forward edge."""
    w, y, deep, dip = np.array(rows, dtype=float).T[..., None]
    c = np.maximum(0., np.cos(angle))
    return np.stack([w*np.sin(angle), y+dip*c*c, SEAM+deep*c], -1)


def top_stitch(phi):
    return np.array([CHEEK*np.sin(phi), -.055-.097*np.cos(phi)**2, SEAM+RIM*np.cos(phi)])


def bottom_stitch(phi):
    return np.array([CHIN*np.sin(phi), -.089-.397*np.cos(phi)**2, SEAM+LIP*np.cos(phi)])


def upper(k, c):
    return -.055+.123*(1.-k*k)-.097*k*c*c


def lower(k, c):
    return -.089-.172*(1.-k*k)-.397*k*c*c


def inside(r, d, y, phi, k):
    k = k[:, None]
    s, c = np.sin(phi), np.maximum(0., np.cos(phi))
    return np.stack([r*k*s, y(k, c), SEAM+d*k*c], -1)


def flesh(phi, scale):
    r = scale[:, None] + phi*0.
    shade = wash(PLUM, WINE, .61*r)
    shade = wash(shade, "af3756", ease((r-.68)*4.4))
    return wash(shade, CORAL, ease((r-.90)*11.))


# Lip, swept brow and domed crown of the head.
NOSE = [(CHEEK, -.055, RIM, -.097), (.983, -.006, 1.097, -.111),
        (1.003, .073, 1.168, -.104), (1.006, .123, 1.188, -.094),
        (.998, .173, 1.191, -.081), (.969, .277, 1.155, -.063),
        (.917, .408, 1.059, -.044), (.840, .537, .912, -.027),
        (.714, .669, .803, -.021), (.558, .778, .654, -.028),
        (.388, .851, .476, -.025), (.221, .889, .288, -.014),
        (.109, .901, .159, -.005), (0., .905, 0., 0.)]

# The last, much narrower sections flow under the tail joint.
BACK = [(SEAM, 1., 1., 0.), (.443, 1.000, 1.002, .002), (.285, .992, .988, -.001),
        (.08, .955, .950, -.014), (-.148, .891, .893, -.038),
        (-.389, .786, .800, -.059), (-.617, .650, .668, -.066),
        (-.858, .493, .525, -.050), (-1.062, .363, .394, -.017),
        (-1.283, .248, .307, .019), (-1.43, .193, .268, .044),
        (-1.564, .158, .248, .064), (-1.650, .124, .193, .070),
        (-1.707, .070, .107, .082), (-1.734, .0, .0, .086)]


def sea_dye(h):
    surf = wash(COVE, BLUE, ease((h-.121)*1.87))
    surf = wash(surf, DEEP, ease((h-.565)*2.82)*.88)
    # The pale countershading continues in one unbroken sweep under the chin.
    cream = wash(MILK, ICE, ease((h+.64)*1.60))
    return wash(cream, surf, ease((h-.070)*18.))


def body():
    shell = Shell()
    phi = np.linspace(-pi*.5, pi*.5, 29)
    throat = np.linspace(-pi*.5, pi*.5, 21)
    dist = np.sin(throat[len(throat)//2:])
    upper_head = arch(NOSE, phi)
    shade = sea_dye(np.asarray(NOSE)[:, 1, None])
    shade[0] = srgb("ffa792")
    shell.sew(upper_head, shade, .037, v3(0, .51, .72))
    palate = inside(CHEEK, RIM, upper, phi, dist)
    shell.sew(palate, flesh(phi, dist), .011, v3(0, -1, 0))

    x = np.sin(throat)
    cheek = np.stack((CHEEK*x, -.055-.792*np.cos(throat), x*0+SEAM), -1)
    seam = np.vstack((upper_head[::-1, -1], cheek[-2::-1], upper_head[1:-1, 0]))
    z, width, height, shift = np.array(BACK).T[..., None]
    hide = np.stack((width*seam[:, 0], shift+height*seam[:, 1], z+seam[:, 0]*0), -1)
    colors = np.broadcast_to(sea_dye(seam[:, 1]), hide.shape).copy()
    # Four broad, faint reef bars in the blue nap along the narrowing back.
    stripes = .5+.5*np.cos(16.8*(z-.19*seam[:, 1]**2))
    bars = stripes**2 * ease((.29-z)*2.4) * ease((seam[:, 1]-.12)*2.54)
    colors = wash(colors, DEEP, .31*bars)
    # Fade the white countershading into the blue tail sock before the swivel.
    sock = wash(COVE, BLUE, ease(.39+.64*seam[:, 1]))
    cuff = ease((-z-1.12+.046*seam[:, 1])*3.23)
    colors = wash(colors, sock, cuff)
    shell.sew(hide, colors, .041, lambda q: q*(1, 1, 0), loop=True)

    # A dark, deeply curved throat keeps the open jaw solid when viewed in profile.
    t = np.linspace(0, 1, 9)[:, None]
    mouth = np.stack([CHEEK*x, upper(np.abs(x), 0.), x*0.+SEAM], -1)
    back = mouth+(cheek-mouth)*t[..., None]
    back[:, :, 2] += .489*np.sin(pi*t)*np.cos(throat)*(1.-.22*t)
    colors = wash(PLUM, WINE, (.51+np.sin(pi*t)*-.48)*np.ones_like(x))
    shell.sew(back, colors, .008, v3(0, 0, 1))
    return shell.finish().swaying(wave)


def mandible():
    shell = Shell()
    phi = np.linspace(-pi*.5, pi*.5, 27)
    rows = [(CHIN, -.089, LIP, -.397), (.927, -.147, 1.012, -.382),
            (.907, -.226, 1.04, -.355), (.858, -.334, 1.019, -.302),
            (.777, -.46, .947, -.235), (.665, -.581, .846, -.175),
            (.512, -.704, .687, -.112), (.331, -.793, .502, -.059),
            (.163, -.832, .268, -.025), (0., -.852, 0., .0)]
    outside = arch(rows, phi)
    shade = wash(ICE, MILK, np.linspace(.25, 1., len(rows))[:, None])
    shade[0] = srgb("ff907c")
    shell.sew(outside, shade, .034, v3(0, -.44, .69))
    dist = np.array([0., .27, .51, .68, .81, .91, .96, 1.])
    tray = inside(CHIN, LIP, lower, phi, dist)
    shell.sew(tray, flesh(phi, dist), .010, v3(0, 1, 0))
    # Rear padding slides inside the throat as the jaw turns.
    edge = np.vstack((tray[:, -1], outside[1:, -1], outside[-2::-1, 0], tray[-2:0:-1, 0]))
    stop = np.broadcast_to(v3(0., -.471, .339), edge.shape)
    shell.sew(np.stack((edge, stop)), ICE, .021, v3(0, 0, -1), loop=True)
    return shell.finish()
