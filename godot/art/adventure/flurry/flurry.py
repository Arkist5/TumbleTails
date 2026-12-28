"""Build Flurry, the snow globe yeti. Shares King Bobbin's loom, cloth channels and packaging.

blender -b --factory-startup -t 2 --python-exit-code 1 -P godot/art/adventure/flurry/flurry.py -- export
blender -b --factory-startup -t 2 --python-exit-code 1 -P godot/art/adventure/flurry/flurry.py -- proof=qa/globe/flurry.png views=idle@0,idle@-35,idle@150
"""
from math import cos, pi, sin
from pathlib import Path
import sys
sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).resolve().parents[1]/"bobbin"))

import numpy as np

from loom import (BODY, FACE, GLOSS, HEAD, INK, IVORY, KNIT, PAW, SHOULDER, SIDES, SOLE, WHITE, Y, Z, ZERO,
                  Lion, along, applique, braid, dash, dye, hand, orient, paired, pile, plum, rounded,
                  turn, unit, v3)
from monarch import bead, eyelid
from species import srgb

HERE = Path(__file__).resolve().parent
MODEL = HERE.parents[2]/"adventure"/"globe"/"flurry.glb"

SNOW, FROST, SHADE, BLUE = "f4faff", "cfe6fb", "8fb9ea", "5b88d3"
SKIN, SKIN_LIT, SKIN_DEEP = "4a86d8", "7fb6f2", "2d529f"
HORN, HORN_TIP = "f3d9a2", "8a5a3c"
CORAL, GOLD, CHERRY, MOUTH = "f2584f", "ffc64a", "ff5a5f", "24275c"
EYE = v3(.52, 1.17, 1.21)
rng = np.random.default_rng(24)


def lock(root, out, length, width, tone=SNOW, curl=0.):
    """One heavy tapering tuft, hanging off the surface and flicking up at the end."""
    out = unit(np.asarray(out, float))
    side = np.cross(out, Y)
    width = min(width, length*.36)
    path = [root-out*width*.2+Y*length*.12, root+out*width*.45-Y*length*.27,
            root+out*width*.62-Y*length*.66+side*curl*.5, root+out*width*1.05-Y*length+side*curl]
    q = braid(path, (width*.8, width, width*.72, width*.11), tone, n=9, per=3, caps=3, nap=.05)
    dye(q, SHADE, np.clip((root[1]-length*.45-q.p[:, 1])/length, 0., .75))
    return q


def skirt(centre, radii, y, count, length, width, start=0., arc=2*pi):
    """A ring of tufts around an ellipsoid at one height."""
    parts = []
    t = (y-centre[1])/radii[1]
    rim = np.sqrt(max(.05, 1.-t*t))
    for i in range(count):
        a = start+arc*(i+.5*(count % 2))/count+rng.uniform(-.04, .04)
        root = v3(centre[0]+sin(a)*radii[0]*rim, y+rng.uniform(-.07, .07), centre[2]+cos(a)*radii[2]*rim)
        out = v3(sin(a), .1, cos(a))
        parts.append(lock(root, out, length*rng.uniform(.86, 1.14), width*rng.uniform(.88, 1.1),
                          SNOW if i % 3 else FROST, rng.uniform(-.12, .12)))
    return parts


def body():
    c, r = v3(0, 1.98, 0), v3(1.80, 1.80, 1.56)
    base = plum(c, r, SNOW, 48, nap=.075, rows=26)
    dye(base, SHADE, (1.5-base.p[:, 1])*.5)
    tummy = plum((0, 1.72, 1.06), (1.10, 1.12, .60), SKIN_LIT, 34, nap=.03)
    dye(tummy, SKIN, (1.6-tummy.p[:, 1])*.6)
    parts = [base, tummy]
    # Belly button, stitched as a cross.
    for k in (-1, 1):
        parts.append(braid([(-.09, 1.52+.09*k, 1.655), (0, 1.52, 1.69), (.09, 1.52-.09*k, 1.655)],
                           .024, SKIN_DEEP, n=7, per=2))
    # Leave the front open around the tummy, let the back carry three full rows.
    gap = .80
    for y, n, long, wide in ((2.95, 17, .66, .24), (2.30, 19, .74, .27), (1.62, 19, .72, .27)):
        parts += skirt(c, r, y, n, long, wide, gap, 2*pi-2*gap)
    parts += skirt(c, r, 1.02, 22, .55, .23)
    return parts


def foot():
    main = plum((0, .06, .20), (.80, .50, .98), SKIN, 28, nap=.02, e=.9)
    dye(main, SKIN_LIT, np.clip(main.p[:, 1]*1.4, 0, .8))
    parts = [main, plum((.10, .55, -.16), (.68, .66, .66), SNOW, 24, nap=.07)]
    for j in (-1, 0, 1):
        toe = plum((.45*j, -.05, 1.02-.10*abs(j)), (.31, .33, .36), SKIN_LIT, 18, nap=.015)
        parts.append(toe)
        parts.append(plum((.45*j, .06, 1.31-.10*abs(j)), (.13, .10, .11), IVORY, 12, kind=GLOSS))
    parts += skirt(v3(.10, .55, -.10), v3(.74, .66, .74), .46, 13, .42, .19)
    return along(parts, ZERO, turn(y=12))


def paw():
    base = plum((0, -.10, -.06), (.84, .76, .70), SKIN, 30, nap=.02, e=.9)
    dye(base, SKIN_LIT, .3+.5*base.p[:, 1])
    parts = [base]
    pad = rounded([(-.44, -.10), (-.36, .17), (0, .26), (.36, .17), (.44, -.10), (.25, -.33), (-.25, -.33)], 2)
    parts.append(pile(applique((0, -.18, .60), pad, .2, SKIN_DEEP, rings=4), .01))
    for i in (-1, 0, 1):
        spin = turn(z=-i*22., y=6*i)
        at = v3(.52*i, .60-.12*abs(i), .02)
        parts.append(plum(at, (.33, .45, .42), SKIN_LIT, 20, spin, nap=.02))
        parts.append(plum(at+spin@v3(0, .43, .10), (.14, .15, .12), IVORY, 12, spin, GLOSS))
    parts.append(plum((-.74, -.12, .12), (.31, .41, .37), SKIN_LIT, 18, turn(z=26), nap=.02))
    # A knitted wristband of fur keeps the join tidy through a big swing.
    cuff = v3(0, -.52, -.34)
    for i in range(15):
        a = 2*pi*i/15
        parts.append(plum(cuff+v3(.66*sin(a), -.05*cos(3*a), .56*cos(a)), (.24, .25, .24), SNOW, 12, nap=.07))
    return parts


def arm():
    end = PAW-SHOULDER
    path = [(-.41, .21, -.12), (-.11, .03, -.04), (.17, -.29, .09), (.45, -.73, .32), (.71, -1.16, .67), end]
    sleeve = braid(path, (.52, .69, .72, .68, .58, .50), SNOW, n=28, per=4, caps=5, out=Z, nap=.078)
    dye(sleeve, SHADE, np.clip(-.35-sleeve.p[:, 1], 0, .7)*.6)
    parts = [sleeve, plum((-.14, .07, -.04), (.82, .76, .74), SNOW, 24, nap=.078)]
    line = np.asarray(path, float)
    for k, (a, b) in enumerate(zip(line[1:-1], line[2:])):
        axis = unit(b-a)
        spin = orient(Y, axis)
        for i in range(8):
            t = 2*pi*(i+.5*(k % 2))/8
            out = spin@v3(sin(t), 0, cos(t))
            parts.append(lock((a+b)*.5+out*.66, out, .62, .22, FROST if (i+k) % 3 == 0 else SNOW))
    return parts


def head():
    c, r = v3(0, 1.06, 0), v3(1.42, 1.28, 1.24)
    skull = plum(c, r, SNOW, 48, nap=.075, rows=26)
    dye(skull, SHADE, (.55-skull.p[:, 1])*.7)
    mask = plum((0, .93, .70), (1.03, .83, .66), SKIN_LIT, 36, nap=.018)
    dye(mask, SKIN, np.clip(.75-mask.p[:, 1], 0, .8))
    parts = [skull, mask]
    for s in (-1, 1):
        parts.append(plum((s*.80, .72, 1.02), (.24, .17, .19), "ff9aa8", 16, nap=.018))
    parts += skirt(c, r, 1.42, 17, .62, .24, 1.02, 2*pi-2.04)
    parts += skirt(c, r, .72, 15, .60, .25, .98, 2*pi-1.96)
    # A swept fringe, longest over the outer corners of the eyes.
    for i in range(9):
        x = (i-4)*.235
        root = v3(x, 1.98-.09*abs(i-4)**1.2, .98-.05*abs(i-4))
        parts.append(lock(root, v3(x*.35, .25, 1.), .27+.055*abs(i-4), .185, SNOW if i % 2 else FROST, .05*np.sign(x)))
    # A cowlick that never lies flat.
    for i in range(8):
        a = 2*pi*i/8
        way = v3(sin(a), 0, cos(a))
        parts.append(braid([way*.10+Y*2.18, way*.20+Y*2.42, way*.36+Y*2.60, way*(.56+.10*(i % 2))+Y*2.71],
                           (.16, .15, .10, .02), SNOW if i % 2 else FROST, n=9, per=3, nap=.05))
    # Mouth lining behind the moving jaw.
    parts.append(plum((0, .34, 1.12), (.62, .22, .20), MOUTH, 20))
    return parts


def jaw():
    chin = plum((0, -.18, .13), (.70, .31, .36), SKIN_LIT, 26, nap=.018)
    dye(chin, SKIN, np.clip(-chin.p[:, 1]*1.4, 0, .7))
    lip = plum((0, .00, .16), (.60, .14, .30), MOUTH, 22)
    tongue = plum((0, .04, .22), (.33, .09, .22), "ff7d92", 18, nap=.01)
    parts = [chin, lip, tongue]
    for s in (-1, 1):
        fang = rounded([(-.10, -.04), (.10, -.04), (.07, .16), (0, .30), (-.07, .16)], 2)
        parts.append(applique((s*.42, .03, .40), fang, .15, IVORY, rings=4, kind=GLOSS))
    for i in range(7):
        x = (i-3)*.19
        parts.append(lock(v3(x, -.30, .22-.03*abs(i-3)), v3(x*.4, 0, 1), .46-.05*abs(i-3), .16, SNOW if i % 2 else FROST))
    return parts


def horn():
    path = [(-.12, -.10, 0), (.14, .10, .02), (.42, .22, .06), (.63, .46, .08), (.66, .78, .04)]
    q = braid(path, (.30, .30, .25, .17, .045), HORN, n=20, per=5, caps=4)
    dye(q, HORN_TIP, np.clip((q.p[:, 1]-.45)*2.6, 0, .85))
    parts = [q]
    for a, b, w in ((.12, .09, .305), (.31, .17, .275), (.48, .28, .235)):
        parts.append(braid([(a-.12, b+w*.92, .02), (a+.02, b, w*1.05), (a+.14, b-w*.90, .04)], .032, HORN_TIP, n=7, per=5))
    return parts


def scarf():
    parts = []
    n = 30
    for i in range(n):
        a = 2*pi*i/n
        c = v3(1.30*sin(a), .06*cos(2*a), 1.15*cos(a))
        parts.append(plum(c, (.21, .30, .24), CORAL if i % 6 < 4 else GOLD, 12, turn(y=np.degrees(a)), KNIT, .012))
    parts.append(plum((.62, -.10, 1.18), (.30, .30, .23), CORAL, 18, kind=KNIT, nap=.012))
    return parts


def tail():
    parts = []
    for row in range(8):
        for col in (-1, 0, 1):
            c = v3(.13*col+.05*row*.6, -.16*row-.10, .02+.035*sin(row*1.1))
            parts.append(plum(c, (.115, .105, .085), GOLD if row in (5, 6) else CORAL, 10, kind=KNIT, nap=.01))
    for i in range(5):
        x = .22+(i-2)*.095
        parts.append(braid([(x, -1.30, .02), (x+.01, -1.44, .03), (x+.02, -1.58, .02)], (.05, .045, .015), GOLD, n=7))
    for q in parts:
        q.sway = np.clip(-q.p[:, 1]/1.6, 0, 1)
    return parts


def make():
    toy = Lion()
    toy.add("body", "", BODY, body(), whole=True)
    for s, k in SIDES:
        toy.add("foot_"+k, "", hand(SOLE, s), paired(foot(), s))
        toy.add("arm_"+k, "body", hand(SHOULDER, s)-BODY, paired(arm(), s))
        toy.add("paw_"+k, "", hand(PAW, s), paired(paw(), s))
    toy.add("head", "body", HEAD-BODY, head())
    toy.add("scarf", "body", v3(0, 2.32, .05), scarf())
    toy.add("tail", "scarf", v3(.70, -.22, 1.28), tail())
    for s, k in SIDES:
        toy.add("eye_"+k, "head", hand(EYE, s), along(bead(), ZERO, size=.88))
        for name, low in (("lid_", False), ("lower_", True)):
            lid = along(eyelid(s, low), ZERO, size=.88)
            lid[0].color[:] = srgb(SKIN)
            for q in lid[1:]:
                q.color[:] = srgb(SKIN_DEEP)
            toy.add(name+k, "head", hand(EYE, s), lid)
        arch = braid([(-.34, -.06, .15), (-.15, .02, .15), (.05, .10, .07), (.24, .11, -.07), (.40, .03, -.22)],
                     (.09, .15, .17, .14, .05), BLUE, n=14, per=4, caps=4, out=Z, nap=.05)
        toy.add("brow_"+k, "head", hand(v3(.52, 1.58, 1.17), s), paired([arch], s))
        toy.add("horn_"+k, "head", hand(v3(1.10, 1.66, .02), s), paired(horn(), s))
    toy.add("jaw", "head", v3(0, .30, 1.10), jaw())
    snout = plum(ZERO, (.35, .29, .30), CHERRY, 28, kind=GLOSS)
    shine = plum((-.11, .13, .235), (.085, .05, .03), WHITE, 12, kind=GLOSS)
    toy.add("nose", "head", v3(0, .86, 1.46), [snout, shine])
    return toy


if __name__ == "__main__":
    from package import export, shade
    from studio import preview
    args = sys.argv[sys.argv.index("--")+1:] if "--" in sys.argv else []
    options = {a.partition("=")[0]: a.partition("=")[2] for a in args}
    yeti = make()
    table, issues = yeti.check("details" in options)
    assert sum(table.values()) <= 230000
    if "export" in options:
        assert not issues
        shade(yeti)
        export(yeti, output=MODEL, label="Flurry", material="Snow plush")
    if "proof" in options:
        preview(yeti, options)
