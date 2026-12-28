"""Everything standing inside the globe. One mesh per node, all pivots on the ground.

blender -b --factory-startup -t 2 --python-exit-code 1 -P godot/art/adventure/flurry/village.py -- export
"""
from math import cos, pi, sin
from pathlib import Path
import sys
sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).resolve().parents[1]/"bobbin"))

import numpy as np

from loom import (FACE, GLOSS, GLOW, IVORY, KNIT, METAL, Y, Z, ZERO, Lion, along, applique, braid, dye, pile, plum,
                  ring, rounded, turn, v3)
from needle import box

HERE = Path(__file__).resolve().parent
MODEL = HERE.parents[2]/"adventure"/"globe"/"village.glb"
SNOW, FROST, SHADE = "f7fbff", "d5e9fb", "93bde9"
PINE, FIR, BARK = "1f8a72", "36b58d", "8d5434"
CANDY, CREAM, GOLD, LAMP = "ef4b55", "fff3df", "ffc64a", "ffd98a"
rng = np.random.default_rng(6)


def drift(c, r, n=20):
    q = plum(c, r, SNOW, n, nap=.02)
    dye(q, SHADE, np.clip((c[1]-q.p[:, 1])/max(.01, r[1])*.6, 0, .7))
    return q


def pine():
    parts = [braid([(0, -.3, 0), (0, .8, 0)], .19, BARK, n=10)]
    for k, (y, r, h) in enumerate(((.95, 1.10, .74), (1.70, .86, .66), (2.36, .60, .56))):
        def tier(p):
            wave = 1.+.10*np.cos(7*np.arctan2(p[:, 0], p[:, 2]))*(p[:, 1] < .2)
            narrow = np.clip(1.02-.62*(p[:, 1]+.35), .16, 1.1)
            p[:, 0] *= narrow*wave
            p[:, 2] *= narrow*wave
            return p
        q = plum((0, y, 0), (r, h, r), PINE, 28, nap=.05, warp=tier)
        dye(q, FIR, .5+.7*(q.p[:, 1]-y))
        parts.append(q)
        for i in range(6):
            a = 2*pi*(i+.5*(k % 2))/6
            parts.append(drift(v3(sin(a)*r*.66, y+.02, cos(a)*r*.66), v3(.27, .13, .27)*(1.1-.17*k), 12))
    parts.append(drift(v3(0, 2.94, 0), v3(.21, .23, .21), 14))
    return parts


def cabin():
    parts = [box((0, .65, 0), (.95, .68, .75), "b9623f", edge=.12)]
    for y in (.28, .62, .96):
        parts.append(braid([(-.98, y, .76), (0, y, .80), (.98, y, .76)], .045, "8b432f", n=8))
    for s in (-1, 1):
        parts.append(box((s*.58, 1.68, 0), (.86, .13, .98), SNOW, turn(z=-s*40), edge=.12))
        pane = rounded([(-.2, -.2), (.2, -.2), (.2, .2), (-.2, .2)], 2)
        parts.append(applique((s*.55, .72, .80), pane, .08, LAMP, kind=GLOW))
        parts.append(braid([(s*.55-.2, .72, .86), (s*.55+.2, .72, .86)], .02, CREAM, n=6))
        parts.append(braid([(s*.55, .52, .86), (s*.55, .92, .86)], .02, CREAM, n=6))
    door = rounded([(-.2, -.36), (.2, -.36), (.2, .24), (0, .37), (-.2, .24)], 2)
    parts.append(applique((0, .43, .80), door, .10, CANDY))
    parts.append(plum((.11, .42, .87), .035, GOLD, 10, kind=METAL))
    parts.append(box((.55, 2.02, -.28), (.17, .42, .17), "7b4a55", edge=.05))
    parts.append(drift(v3(.55, 2.46, -.28), v3(.25, .13, .25), 14))
    parts.append(drift(v3(0, .02, .15), v3(1.5, .26, 1.3), 24))
    return parts


def post():
    """A candy cane you can brace against. Its collision is a plain cylinder of radius .5."""
    parts = [drift(v3(0, .02, 0), v3(.86, .30, .86), 22)]
    for i in range(13):
        parts.append(plum((0, .22+.19*i, 0), (.40, .145, .40), CANDY if i % 2 else CREAM, 22, turn(z=7), GLOSS))
    parts.append(ring((0, 2.62, 0), .33, .08, GOLD, around=26, kind=METAL))
    parts.append(plum((0, 2.93, 0), (.33, .37, .33), LAMP, 22, kind=GLOW))
    parts.append(drift(v3(0, 3.28, 0), v3(.42, .20, .42), 18))
    return parts


def ball():
    def lumps(p):
        d = p/np.maximum(.001, np.linalg.norm(p, axis=1))[:, None]
        k = 1.+.020*np.sin(d[:, 0]*7.1+1.2)*np.cos(d[:, 1]*6.3)+.016*np.sin(d[:, 2]*9.4+d[:, 0]*3)
        return p*k[:, None]
    q = plum(ZERO, .985, SNOW, 48, rows=26, nap=.03, warp=lumps)
    dye(q, SHADE, .30+.30*np.sin(q.p[:, 0]*5.+q.p[:, 1]*7.))
    parts = [q]
    # Packed-in odds and ends make the spin easy to read at a distance.
    for i in range(18):
        d = rng.normal(size=3)
        d /= np.linalg.norm(d)
        if i % 3 == 0:
            side = np.cross(d, Y if abs(d[1]) < .8 else Z)
            side /= np.linalg.norm(side)
            parts.append(braid([d*.93-side*.15, d*1.03, d*.99+side*.17], (.022, .026, .012), BARK, n=6))
        else:
            parts.append(plum(d*.965, .055+.03*rng.random(), "6b7f9f" if i % 2 else PINE, 10))
    return parts


def crust():
    """An eighth of the snowy lip around the ice, radius 14.4 metres, centred on +Z."""
    parts = []
    for i in range(12):
        a = (i+.5)/12*pi/4-pi/8
        r = 14.42+.07*sin(i*2.4)
        parts.append(drift(v3(sin(a)*r, -.03, cos(a)*r), v3(.66, .20+.05*cos(i*1.7), .42), 14))
    for i in range(7):
        a = (i+.5)/7*pi/4-pi/8
        h = .7+.55*rng.random()
        c = v3(sin(a), 0, cos(a))*14.5
        parts.append(braid([c-Y*.05, c-Y*h*.5, c-Y*h], (.17, .12, .015), "bfe6ff", kind=GLOSS, n=8))
    return parts


def make():
    toy = Lion()
    for name, fn in (("pine", pine), ("cabin", cabin), ("post", post), ("ball", ball), ("crust", crust)):
        toy.add(name, "", ZERO, fn())
    return toy


if __name__ == "__main__":
    from package import export, shade
    args = sys.argv[sys.argv.index("--")+1:] if "--" in sys.argv else []
    toy = make()
    table, issues = toy.check()
    if "export" in args:
        assert not issues
        shade(toy, 8, independent=("pine", "cabin", "post", "ball", "crust"))
        export(toy, output=MODEL, label="Snow globe village", material="Village plush")
