"""Build the Midnight Express from the repository root.

    blender -b --factory-startup --threads 2 -P godot/art/adventure/rail/build_ironhorse.py

Append -- proof=qa/train.png for a CPU studio proof instead of exporting.
Optional proof arguments: source=glb, only=coach,wagon,engine, view=side, night=1.
Use --check with regular Python and NumPy to verify bounds and triangle budgets.
"""
import sys
from pathlib import Path

import numpy as np

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).resolve().parent))
from works import GODOT, clean, finish, materials, wheel  # noqa: E402
from carriages import coach, wagon  # noqa: E402
from locomotive import engine  # noqa: E402

OUT = GODOT / "adventure/express/ironhorse.glb"
BUILDERS = {"coach": coach, "wagon": wagon, "engine": engine, "wheel": wheel}
BUDGET = {"coach": 43000, "wagon": 43000, "engine": 110000, "wheel": 1700}


def verify(name, model):
    v, f, c, uv = model.arrays()
    lo, hi = v.min(0), v.max(0)
    print(f"{name:8s} {len(f):6d} tris  {len(np.unique(uv[:, 1]))} finishes   "
          f"min {lo.round(4)}   max {hi.round(4)}", flush=True)
    assert len(f) < BUDGET[name]
    assert np.isfinite(c).all() and np.all(uv[f, 1] == uv[f[:, :1], 1])
    if name == "wheel":
        assert np.allclose(lo[:2], [-1, -1]) and np.allclose(hi[:2], [1, 1])
        assert np.max(np.linalg.norm(v[:, :2], axis=1)) <= 1.00001
        assert np.allclose([lo[2], hi[2]], [-0.22, 0.22], atol=0.002)
        assert len(np.unique(uv[:, 1])) == 1
        return
    assert np.max(np.abs(v[:, 2])) <= 4.30001
    if name == "engine":
        assert np.max(np.abs(v[:, 0])) <= 7.20001
        assert lo[1] >= -4.05 and 3.9 <= hi[1] <= 4.1
    else:
        assert np.allclose(lo[[0, 2]], [-5.4, -4.3])
        assert np.allclose(hi, [5.4, 0.0, 4.3]) and hi[1] == 0
        assert -4.05 < lo[1] < -3.9  # The axle hangers extend below the frame.
    # Keep the wheel and crank swept volumes free all along the chassis.
    assert np.max(np.abs(v[v[:, 1] < -3.08, 2])) <= 3.02001
    q = v[f]
    a, b = q, np.roll(q, -1, axis=1)
    crossing = (a[:, :, 1] < -3.08) & (b[:, :, 1] >= -3.08)
    a, b = a[crossing], b[crossing]
    t = (-3.08-a[:, 1]) / (b[:, 1]-a[:, 1])
    assert np.max(np.abs(a[:, 2] + t*(b[:, 2]-a[:, 2]))) <= 3.02001


def main():
    args = dict(s.split("=", 1) for s in sys.argv[1:] if "=" in s)
    checking = "--check" in sys.argv
    names = args["only"].split(",") if args.get("only") else list(BUILDERS)
    jobs = list(dict.fromkeys(names))
    if not checking:
        import bpy
        bpy.ops.wm.read_factory_settings(use_empty=True)
        if "proof" in args:
            from studio import proof
            if args.get("source") == "glb":
                bpy.ops.import_scene.gltf(filepath=str(OUT))
                proof({k: bpy.data.objects[k] for k in BUILDERS}, names, args)
                return
            if "wheel" not in names:
                jobs.append("wheel")
        palette = materials()
    objects = {}
    for name in jobs:
        model = clean(BUILDERS[name]())
        verify(name, model)
        if not checking:
            rays = int(args.get("rays", 10 if "proof" in args else 32))
            objects[name] = finish(name, model, palette, rays)
    if checking:
        return
    if "proof" in args:
        proof(objects, names, args)
        return
    assert set(objects) == {"coach", "wagon", "engine", "wheel"}
    OUT.parent.mkdir(parents=True, exist_ok=True)
    bpy.ops.export_scene.gltf(filepath=str(OUT), export_format="GLB", export_yup=True,
                              export_materials="EXPORT", export_animations=False,
                              export_cameras=False, export_lights=False, export_texcoords=False,
                              export_tangents=False, export_apply=False, export_extras=False,
                              export_vertex_color="ACTIVE", export_all_vertex_colors=False)


if __name__ == "__main__":
    main()
