"""Build the Midnight Express landscape from the repository root.

    blender -b --factory-startup --threads 2 -P godot/art/adventure/alpine/build_alpine.py

Optional -- proof=qa/panorama.png views=town,pond,river shows a CPU proof
without exporting. Use source=glb to reimport the delivered mesh. A regular
Python with NumPy can run --check without Blender.

The two identity meshes have one colour surface and 16-bit indices each.
Keep the peaks still. Tile loop_valley three times on X every 144 metres.
In pass.gdshader the terrain converges on the same blue as the rail tips
and loses height at the far edge to keep trees out of the static skyline.
"""
import sys
from pathlib import Path

import numpy as np

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).resolve().parent))
from enamel import GODOT, clean  # noqa: E402
from gorge import valley  # noqa: E402
from summits import peaks  # noqa: E402

OUT = GODOT / "adventure/express/alpine.glb"
NAMES = ["peaks", "loop_valley"]


def verify(name, model):
    v, f, c, uv = model.arrays()
    print(f"{name:12s} {len(f):6d} tris {len(v):6d} verts  "
          f"min {v.min(0).round(3)}   max {v.max(0).round(3)}", flush=True)
    assert np.isfinite(v).all() and np.isfinite(c).all()
    assert len(v) <= 65535
    assert np.all(uv[:, 1] == 1) and np.isin(uv[:, 0], [0, 1]).all()
    assert np.all(uv[f, 0] == uv[f[:, :1], 0])
    if name == "peaks":
        r = np.linalg.norm(v[:, [0, 2]], axis=1)
        assert r.min() > 115 and r.max() < 225
        return
    assert len(f) <= 80000
    assert np.any(uv[:, 0] == 1)
    assert np.max(np.abs(v[:, 0])) == 72
    # Exact geometric and colour continuity. No duplicate caps at the seam.
    edge_data = np.column_stack((v[:, 1:], c, uv)).round(6)
    left, right = [edge_data[v[:, 0] == x].tolist() for x in (-72, 72)]
    assert len(left) > 40 and sorted(left) == sorted(right)
    # Leave every camera and the complete viaduct envelope clear, even
    # through the edges of long triangles spanning the clipping planes.
    strip = v[f]
    assert np.max(v[np.abs(v[:, 2]) <= 23, 1]) <= -5.9
    for z in (-23, 23):
        a, b = strip, np.roll(strip, -1, axis=1)
        edges = (a[:, :, 2] < z) & (b[:, :, 2] >= z)
        a, b = a[edges], b[edges]
        t = (z-a[:, 2]) / (b[:, 2]-a[:, 2])
        assert np.max(a[:, 1] + t*(b[:, 1]-a[:, 1])) <= -5.9


def main():
    args = dict(s.split("=", 1) for s in sys.argv[1:] if "=" in s)
    checking = "--check" in sys.argv
    names = args["only"].split(",") if args.get("only") else NAMES
    if not checking:
        import bpy
        from kit import export, to_object
        bpy.ops.wm.read_factory_settings(use_empty=True)
        if "proof" in args:
            from proof import proof
            if args.get("source") == "glb":
                bpy.ops.import_scene.gltf(filepath=str(OUT))
                proof({k: bpy.data.objects[k] for k in names}, args)
                return
    objects = {}
    cost = 0
    for name in names:
        model = clean(peaks() if name == "peaks" else valley())
        verify(name, model)
        cost += len(model.f[0])
        if not checking:
            objects[name] = to_object(name, model, sharp=180, weighted=False)
    assert cost <= 250000
    if checking:
        return
    if "proof" in args:
        proof(objects, args)
        return
    assert names == NAMES
    export(str(OUT), list(objects.values()))


if __name__ == "__main__":
    main()
