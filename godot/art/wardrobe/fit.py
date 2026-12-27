"""Measures every animal where clothes touch it, and writes animals/wardrobe/fits.json.
blender -b --factory-startup -P godot/art/wardrobe/fit.py
All numbers are metres in the skeleton's rest space (+Y up, +Z forward), after the head has been grown."""
import json
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path[:0] = [HERE, os.path.join(HERE, "..", "animals"), os.path.dirname(HERE)]
sys.dont_write_bytecode = True

import numpy as np

import face
import species
from sdf import cast, v3

skulls = []
plain_head = species.head



def head_all(a, *args):
    skulls.append(args[0] if args else ((0, 1.315, -0.01), (0.372, 0.305, 0.335)))
    plain_head(a, *args)


species.head = head_all


def fit(name):
    skulls.clear()
    a = species.ALL[name](name)
    centre, size = skulls[0]
    field = face.head_of(a)
    up = lambda p: a.grow(np.asarray(p, dtype=np.float64).reshape(1, 3))[0]
    eye = up(cast(field, a.eye["x"], a.eye["y"]).reshape(3))
    nose = getattr(a, "nose", None) or {}
    ny = nose.get("y", dict(pip=1.232, kiwi=1.228, jelly=1.212).get(name, 1.2))
    tip = v3(0, ny, 0.525) if name == "pip" else cast(field, 0, ny).reshape(3)
    tip = up(tip)
    trunk = lambda p: a.clay(p, ["trunk"])
    ahead = lambda y: float(cast(trunk, 0, y).reshape(3)[2])
    behind = lambda y: float(cast(lambda p: trunk(p * (1, 1, -1)), 0, y).reshape(3)[2])
    side = lambda y: float(cast(lambda p: trunk(p[:, [2, 1, 0]]), 0, y).reshape(3)[2])
    return dict(
        skull=[float(x) for x in up(centre)], size=[float(x * 1.11) for x in size],
        eyes=[float(x) for x in eye], eye=[float(a.eye["rx"] * 1.11), float(a.eye["ry"] * 1.11)],
        nose=[float(x) for x in tip],
        neck=[side(0.93), ahead(0.93), behind(0.93)], chest=[ahead(0.80), ahead(0.72)], back=[behind(0.88), behind(0.76), behind(0.62)])


out = {}
for name in species.ALL:
    out[name] = {k: [round(x, 4) for x in v] for k, v in fit(name).items()}
    print(name, out[name], flush=True)
with open(os.path.join(HERE, "..", "..", "animals", "wardrobe", "fits.json"), "w", newline="\n") as f:
    f.write("{\n" + ",\n".join('"%s": %s' % (k, json.dumps(v)) for k, v in out.items()) + "\n}\n")
