"""Rebuild with Blender -b --factory-startup -t 2 -P godot/art/practice/build_ring.py
The mat, posts and windows use the same metre grid as the real drivers.
"""
import sys
from pathlib import Path
import numpy as np

HERE = Path(__file__).resolve().parent
sys.path[:0] = [str(HERE), str(HERE.parent / "adventure/bakery")]
import build_bakery as studio  # noqa: E402

studio.OUT = HERE.parents[1] / "front/practice/ring.glb"
studio.NAMES = {name: ("tailor", (None, None, None)) for name in (
    "mat", "club", "rope", "bag", "gong", "weights", "mitts", "decor", "ridge")}


def local_mesh(name):
    # Preserve the origin for the floor, the lodge and suspended toys.
    import tailor
    studio.model.start()
    getattr(tailor, name)()
    xyz = np.concatenate(studio.model.v)
    mid = (xyz.min(0)+xyz.max(0))*.5
    mid[1] = xyz[:, 1].min()
    v, *buffers = studio.model.pack(name, (None, None, None))
    return (v+mid, *buffers)


if __name__ == "__main__":
    if "bpy" in sys.modules:
        import bpy
        studio.bpy = bpy
        studio.sculpt = local_mesh
        studio.build()
    else:
        names = sys.argv[1:] or studio.NAMES
        print("Triangle total", sum(len(local_mesh(name)[1]) for name in names))
