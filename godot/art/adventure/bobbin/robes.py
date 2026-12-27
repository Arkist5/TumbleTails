"""The fur-trimmed brocade robe, order of the golden paw, and a long, ribbon-bound tail."""
from math import cos, pi, sin

import numpy as np

from loom import (BODY, BRASS, CARAMEL, CINNAMON, CONKER, DATE, FACE, FLUFF, GILT, GLOSS, GOLD,
                  HONEY, IVORY, KNIT, LION, METAL, PALE, PURPLE, ROYAL, SCARLET, VELVET, VIOLET,
                  WINE, X, Y, Z, ZERO, along, angles, applique, bezel, braid, cloth, dash, dye,
                  ease, egg, frame, orient, plum, radial, ring, rounded, soft_star, star, turn,
                  unit, v3)
from limbs import depth
from royal_gold import brilliant, paw_seal, pink_cut

TAIL_ROOT = v3(-.090, .890, -1.202)
TAIL_TIP = v3(-2.58, 1.687, -2.182)


def stole():
    """A collar of thick white ermine with an open lapel for the medal."""
    parts = []
    path = np.array([(.345, 2.584, 1.42), (.725, 2.623, 1.365), (1.17, 2.744, 1.14),
                     (1.56, 2.852, .925), (1.936, 3.032, .818), (2.139, 3.273, .572),
                     (2.20, 3.421, .138), (2.06, 3.44, -.401), (1.644, 3.303, -.78),
                     (1.094, 3.213, -1.008), (.02, 3.213, -1.184)])
    widths = (.195, .223, .240, .245, .263, .27, .283, .229, .24, .209, .212)
    roll = braid(path, widths, IVORY, FLUFF, n=18, per=4, out=Y, caps=4, nap=.077)

    def wave(p):
        p[:, 1] += .023*np.sin(13.8*p[:, 0]+2.*p[:, 2])+.009*np.sin(24.*p[:, 2])
        p[:, 2] += .016*np.sin(16.*p[:, 0]+p[:, 2])
        return p
    parts.append(roll.warp(wave))
    # Each fleck is pierced a little way into the pile.
    for j, (i, amount, y) in enumerate(((0, .76, -.03), (1, .59, -.075), (2, .314, .031),
                                       (3, .23, -.071), (3, .77, .014), (4, .54, -.023),
                                       (5, .58, -.04), (6, .48, -.071), (7, .58, -.01),
                                       (8, .091, -.021))):
        a = path[i]+amount*(path[i+1]-path[i])
        along_ = unit(path[i+1]-path[i])
        out = unit(np.cross(along_, Y)+Y*y)
        d = widths[i]+amount*(widths[i+1]-widths[i])
        p = a+out*(d+.036)+Y*y
        parts.append(plum(p, (.036, .064, .073), DATE, 10,
                          frame(out)@turn(z=22.*sin(j*2.41)), nap=.008))
    # A simple hook and a chain along each lapel.
    clasp = (1.392, 2.71, 1.302)
    parts += brilliant(clasp, .116, .129, pink_cut(), turn(y=30.), 10)
    chain = [(1.392, 2.688, 1.323), (1.685, 2.495, 1.244), (1.914, 2.457, 1.146),
             (2.214, 2.553, .994), (2.372, 2.868, .744)]
    parts.append(braid(chain, .033, GOLD, METAL, n=8, per=4, out=Z))
    for i, spot in enumerate(chain[1:-1]):
        parts.append(plum(spot, .055 if i == 1 else .044, PALE, 9, kind=METAL))
    return parts + [q.flip() for q in parts]


def lapels():
    """Cut the shoulder cape into red scallops, closed by a spool of golden thread."""
    u, t = np.meshgrid(np.linspace(0., 1., 37), np.linspace(0., 1., 9))
    x = .283+1.998*u+.061*t*(1.-u)+.114*t*u**4
    fold = .049*np.sin(7*pi*u)*np.sin(t*pi)
    y = 2.65+.357*u*u+.306*u**5-t*(.263+.345*np.sin(pi*u*.91)+.124*u)
    y += .061*(np.cos(u*5.*pi)+.39)*t**3*(1.-.59*(1.-u)**6)
    z = np.interp(u, (0., .27, .5, .69, .838, 1.), (1.488, 1.357, 1.078, .841, .799, .451))
    z += t*(.112+.127*np.sin(pi*u)+.155*u)+fold
    # Give the inner edge a rolled return past the belly's pile. The collar lies on top.
    shape = np.sqrt(np.maximum(.06, 1.-(x/1.242)**2-((y-1.79)/1.243)**2))
    soft = 1.177+.563*shape+.056+.037*t+fold*.52
    z += ease((.595-u)*3.95)*(.5*(soft-z+np.hypot(soft-z, .061)))
    outside = np.stack([x, y, z], -1)
    direction = unit(np.stack((.24*u, t*.14-.03, z*.81), -1))
    parts = cloth(outside, direction, .129, SCARLET, WINE, grain=(u*2.19).ravel())
    dye(parts[0], VELVET, (.30+.33*np.sin(u*7*pi)+.30*t).ravel())
    parts.append(braid(outside[-1]-.023*Z, .036, GOLD, METAL, n=7, per=1, out=Z))
    parts.append(dash(outside[-2]-.011*Z, direction[-2], PALE, .064, .011))
    for j in (10, 16, 22, 28):
        parts.append(applique(outside[5, j], star(.072, .415, 4, soft=1), .037,
                              "ff8050", frame(direction[5, j]), KNIT, rings=2))
    # Bent brocade and circular end rolled into the shoulder, visible in profile.
    ends = outside[:, -1]-.046*Z
    parts.append(braid(ends, .046, VELVET, KNIT, n=8, per=1, out=X))
    parts.append(bezel((.365, 2.532, 1.673), .092, .062, GILT, n=18))
    parts.append(plum((.365, 2.536, 1.711), (.051, .052, .024), WINE, 10, kind=GLOSS))
    parts.append(braid([(.35, 2.524, 1.728), (.254, 2.493, 1.767), (.09, 2.481, 1.779)],
                       .033, GILT, METAL, n=7))
    parts.extend([q.flip() for q in parts])
    c = v3(0, 2.481, 1.775)
    parts.append(bezel(c, .081, .201, BRASS, turn(z=90), n=14))
    for x in (-.098, .098):
        parts.append(bezel(c+x*X, .099, .038, PALE, turn(z=90), n=16))
    for j in range(5):
        parts.append(ring(c+X*(.035*(j-2)), .078, .019, GILT, turn(z=90),
                          around=12, sides=6, kind=METAL))
    return parts


def sash():
    """An angled, padded silk sash fitted to the belly rather than a straight plane."""
    t, u = np.meshgrid(np.linspace(-1., 1., 47), np.linspace(-1., 1., 11))
    x = 1.398*t-.120*u
    under = np.maximum(.0, -t)**5
    y = 1.947+.809*t+.226*u-.12*under
    z = depth(x, y)+.114+.026*(1-u**2)+.22*np.abs(t)**5-.269*under
    # Bridge the join between the cream belly patch and the tawny hip. A snug ribbon
    # spans that groove and disappears behind the near thigh.
    drape = 1.882-.978*np.maximum(-t, 0.)**3.16-.031*u**2
    z += ease((-t-.44)*5.)*.5*(drape-z+np.hypot(drape-z, .042))
    front = np.stack((x, y, z), -1)
    normals = unit(np.stack((.773*x, .419*(y-1.711), z-.172), -1))
    parts = cloth(front, normals, .091, PURPLE, ROYAL,
                  grain=(1.84*t-.025*u).ravel())
    dye(parts[0], VIOLET, .28*(1.-u**2).ravel())
    for i in (0, -1):
        parts.append(braid(front[i], .035, GILT, METAL, n=7, per=1, out=Y))
        j = 1 if i == 0 else -2
        parts.append(dash(front[j], normals[j], PALE, .077, .011))
    # Low-contrast brocade along the centre of the sash.
    for i in (3, 8, 13, 18, 23, 33, 38, 43):
        p, n = front[5, i], normals[5, i]
        parts.append(applique(p+n*.008, star(.097, .37, 4, soft=1), .027, VIOLET,
                              frame(n)@turn(z=32), KNIT, rings=2))
    return parts


def order():
    # Bobbin's order of the golden paw, double-backed so it can swing away from the chest.
    parts = []
    for s in (1., -1.):
        outline = [(-.119, -.17), (.119, -.17), (.14, -.943), (.0, -.844), (-.14, -.963)]
        parts.append(applique((s*.086, 0, -.023), rounded(outline), .092, SCARLET,
                               spin=turn(z=s*16.), middle=(0, -.494), rings=3, kind=KNIT))
        strand = braid([(s*.086, -.334, .028), (s*.083, -.902, .00)], .014,
                       PALE, n=6, per=1)
        parts.append(strand.move((s*.086, 0., -.011), turn(z=s*16.)))
    parts.append(ring((0, -.063, .028), .119, .034, GILT, FACE, 20, 8, kind=METAL))
    c = v3(0., -.461, .089)
    parts.append(applique(c, star(.382, .825, 14, soft=1), .131, GOLD, kind=METAL, rings=4))
    parts.append(bezel(c+Z*.061, .301, .099, BRASS, n=32))
    parts.append(bezel(c+Z*.106, .248, .079, VELVET, n=32, kind=GLOSS))
    parts.append(ring(c+Z*.12, .265, .027, PALE, FACE, 29, 7, kind=METAL))
    parts += paw_seal(c+Z*.154, .174, turn(z=7.))
    for a in angles(12):
        parts.append(plum(c+v3(.312*cos(a), .312*sin(a), .055), .021, PALE, 7, kind=METAL))
    return parts


def curtain(u, v, extra=.0):
    """Rest surface. Pleats broaden toward the hem. The tail has its own high arch."""
    u, v = np.broadcast_arrays(np.asarray(u, float), np.asarray(v, float))
    theta = (1.51-.272*v)*u
    fold = ((.087*v+.033)*np.cos(13.4*u)+.056*v*np.cos(23.*u))*(.31+.69*ease(3.3*np.abs(u)))
    width = 1.743 + .554*np.sin(v*1.68) + .46*fold
    back = 1.015+1.19*v**.685+fold
    scallop = (.163+.089*(1.-np.cos(13.4*u)))*v**5
    tail = .39*np.exp(-((u+.055)/.224)**2)*v**4
    y = 3.239-2.933*v+.149*u*u*(1.-v)**2+scallop+tail
    return np.stack([np.sin(theta)*(width+extra), y, -np.cos(theta)*(back+extra)], -1)


def pin(q, center, scale):
    """Sew flat ornament coordinates onto the robe. Reuse its arch and wind weights."""
    q.move(ZERO, turn(y=180), scale)
    u, v = center
    s = u+q.p[:, 0]/2.871
    t = v-q.p[:, 1]/2.892
    q.warp(lambda p: curtain(s, t, .012-p[:, 2]))
    q.sway = np.clip(t, .0, 1.)
    return q


def crest():
    # A domed, pointed velvet shield with a raised metal paw and a little coronet above it.
    shield = rounded([(-.721, .273), (-.602, .479), (-.264, .515), (0., .599),
                      (.264, .515), (.602, .479), (.721, .273), (.672, -.149),
                      (.418, -.422), (0., -.634), (-.418, -.422), (-.672, -.149)], 2)
    parts = [applique(ZERO, shield, .070, GOLD, kind=METAL, rings=5, flat=5.0),
             applique(Z*.045, shield*.875, .061, WINE, kind=KNIT, rings=5, flat=6.0)]
    parts += paw_seal(Z*.089, .367)
    for s in (1., -1.):
        points = [(s*.287, -.615, .021), (s*.624, -.475, .021), (s*.820, -.230, .021),
                  (s*.912, .024, .021), (s*.916, .326, .021)]
        parts.append(braid(points, (.018, .024, .031, .020, .011), GILT, METAL, n=6, per=3, out=Z))
        for j, pos in enumerate(points[1:-1]):
            parts.append(applique(pos, egg(.063, .172, 10, (.02*s, .083), pull=.34), .040,
                                  GOLD, turn(z=s*(35.-j*29.)), METAL, rings=2))
        parts.append(soft_star((s*.907, .425, .010), .117, PALE, rings=2))
    return [pin(q, (0., .485), .916) for q in parts]


def mantle():
    us, vs = np.linspace(-1, 1, 60), np.linspace(0., 1., 26)
    u, v = np.meshgrid(us, vs)
    outer = curtain(u, v)
    hint = outer*(1., .0, 1.)
    parts = cloth(outer, hint, .061, SCARLET, WINE, weight=v.ravel(), grain=(v*2.91).ravel())
    # Velvet darkens inside the pleats. A seam of brocade follows each high fold.
    dye(parts[0], VELVET, (.41-.24*np.cos(u*13.4)+.33*np.exp(-(u*3.)**2)).ravel())
    for j, s in enumerate((-.82, -.53, -.365, .365, .53, .82)):
        for i, t in enumerate((.214, .386, .557, .729)):
            if abs(s) < .44 and i in (1, 2):
                continue
            diamond = applique(ZERO, star(.188, .446, 4, soft=1), .042,
                                VELVET if (i+j)%2 else "f14c37", kind=KNIT, rings=2)
            parts.append(pin(diamond, (s, t+.049*(j%2)), 1.))
    # Sew a gold inner chord and wrap the whole border in ermine.
    def ribbon(s, t, width, color, kind, nap=.0):
        path = curtain(s, t, .016)
        q = braid(path, width, color, kind, n=9, per=1, out=Y if t[0] else Z, nap=nap)
        meter = np.r_[0., np.linalg.norm(np.diff(path, axis=0), axis=1).cumsum()]
        q.sway = np.interp(q.grain, meter, t)
        parts.append(q)
    ribbon(us, np.ones_like(us), .146, IVORY, FLUFF, .064)
    ribbon(us, np.ones_like(us)*.912, .048, GOLD, METAL)
    for s in (-1., 1.):
        ribbon(np.ones_like(vs)*s, vs, .135, IVORY, FLUFF, .052)
        ribbon(np.ones_like(vs)*s*.936, vs, .039, GILT, METAL)
    # Slender teardrop spots, the same stitching as the collar.
    for j, s in enumerate(np.linspace(-.928, .928, 17)):
        outward = radial(-s*1.24)*-1.
        pt = curtain(s, 1., .151)+Y*(.021*cos(j*1.83))
        stamp = plum(pt, (.033, .064, .054), DATE, 10, frame(outward)@turn(z=23*sin(j*2.468)))
        stamp.sway[:] = 1.
        parts.append(stamp)
    parts += crest()
    return parts


def train():
    path = [TAIL_ROOT, (-.051, .583, -1.658), (-.13, .407, -2.158),
            (-.595, .398, -2.699), (-1.416, .529, -2.926), (-2.142, .871, -2.805),
            (-2.503, 1.346, -2.458), TAIL_TIP]
    q = braid(path, (.243, .197, .169, .165, .166, .181, .191, .173),
              LION, n=19, per=6, caps=4, out=(.9, .85, 0), nap=.043)
    q.sway = np.clip((q.grain-.749)/(q.grain.max()-.749), 0., 1.)
    dye(q, HONEY, np.clip(q.sway*1.76, 0., .69))
    return [q]


def tassel():
    def curl(p):
        p[:, 0] += .274*p[:, 1]**2
        p[:, 0] *= 1.-.221*p[:, 1]
        p[:, 2] *= 1.-.265*p[:, 1]
        return p
    direction = unit(v3(-.515, .75, .536))
    spin = orient(Y, direction)
    parts = [plum((0, .382, 0), (.361, .568, .354), CINNAMON, 24, nap=.050, warp=curl),
             plum((.183, .383, .113), (.232, .431, .204), CARAMEL, 20,
                  turn(z=-20), KNIT, nap=.031, warp=curl),
             plum((-.182, .395, -.083), (.244, .435, .293), CONKER, 22,
                  turn(z=20), KNIT, nap=.032, warp=curl),
             plum((.036, .417, -.186), (.211, .535, .246), "b4421c", 20,
                  turn(z=-4), KNIT, nap=.031, warp=curl)]
    parts.append(braid([(-.168, .032, -.155), (-.065, .339, -.397),
                        (.093, .639, -.384), (.182, .795, -.319)],
                       (.034, .084, .071, .026), CARAMEL, KNIT, n=8, per=3, nap=.023))
    # A satin binding hides where the tuft meets the cord.
    parts.append(bezel(-.114*Y, .257, .158, SCARLET, None, KNIT, n=24))
    for h, rad in ((-.187, .248), (-.044, .271)):
        parts.append(ring(Y*h, rad, .034, GILT, around=24, sides=7, kind=METAL))
    return along(parts, ZERO, spin)


def dress(lion):
    # The hem takes exactly the cape's transform and weights. Separating it lets
    # shell rendering omit the lining, pleats, crest and metallic threads.
    robe = mantle()
    lion.add("mantle", "body", v3(0, 2.14, -1.06), [q for q in robe if q.trim.max() <= 0.], whole=True)
    lion.add("hem", "mantle", ZERO, [q for q in robe if q.trim.max() > 0.], whole=True)
    lion.add("ermine", "body", v3(0, 1.91, 0), stole(), whole=True)
    lion.add("sash", "body", ZERO, sash()+lapels(), whole=True)
    lion.add("medal", "body", v3(.451, 2.286, 1.815)-BODY, order())
    lion.add("tail", "body", TAIL_ROOT-BODY, train(), whole=True)
    lion.add("tuft", "tail", TAIL_TIP-TAIL_ROOT, tassel())
