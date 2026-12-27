"""Cargo and hardware for the Midnight Express. Run from the project root.

    blender -b --factory-startup --threads 2 -P godot/art/adventure/freight/build_freight.py

Append '-- proof=qa/cargo.png px=384' for a CPU contact sheet instead of exporting.
Add 'only=ticket,lamp' or 'source=glb view=back' to check particular pieces.
'source=glb train=1 view=rim' fits the parts on the exported train.
Use --check with regular Python and NumPy to verify scale and triangle counts.
"""
import sys
from pathlib import Path

import numpy as np

sys.dont_write_bytecode = True
HERE = Path(__file__).resolve().parent
sys.path[:0] = [str(HERE), str(HERE.parent / "rail")]
from works import GODOT, clean, finish, materials, rgb  # noqa: E402
from fixtures import bumper, coupler, lamp, piston  # noqa: E402
from tickets import punch, ticket  # noqa: E402
from luggage import cases, post  # noqa: E402
from dining import dining  # noqa: E402

OUT = GODOT / "adventure/express/freight.glb"
PARTS = {
    "cases": (cases, (2.70, 1.42, 1.46)),
    "post": (post, (2.50, 1.57, 1.85)),
    "dining": (dining, (2.80, 1.52, 1.50)),
    "punch": (punch, (1.24, 1.26, 1.14)),
    "ticket": (ticket, (1.27, 0.79, 0.14)),
    "bumper": (bumper, (2.82, 0.73, 0.32)),
    "lamp": (lamp, (0.60, 1.0, 0.60)),
    "coupler": (coupler, (1.34, 0.80, 2.36)),
    "piston": (piston, (4.32, 0.60, 0.22)),
}


def stock():
    palette = materials()
    lantern = palette[3].node_tree.nodes["Principled BSDF"]
    lantern.inputs["Emission Color"].default_value = (*rgb("ff9318"), 1)
    lantern.inputs["Emission Strength"].default_value = 0.94
    for name, shade, power, metal in [("Moon foil", "ffb038", 0.167, 0.39),
                                      ("Station jewel", "31ffed", 0.63, 0.079)]:
        mat = palette[1].copy()
        mat.name = "Express " + name
        node = mat.node_tree.nodes["Principled BSDF"]
        node.inputs["Metallic"].default_value = metal
        node.inputs["Emission Color"].default_value = (*rgb(shade), 1)
        node.inputs["Emission Strength"].default_value = power
        palette.append(mat)
    return palette


def build(name):
    sculpt, size = PARTS[name]
    model = clean(sculpt())
    v = model.v[0]
    if name not in ("piston", "coupler"):
        midpoint = (v.max(0) + v.min(0))/2
        midpoint[1] = v[:, 1].min()
        v -= midpoint
        v *= np.asarray(size)/np.ptp(v, axis=0)
    v[np.abs(v)<1e-10] = 0
    v, f, c, uv = model.arrays()
    print(f"{name:8s} {len(f):6d} tris  {len(np.unique(uv[:, 1]))} finishes   "
          f"min {v.min(0).round(4)}   max {v.max(0).round(4)}", flush=True)
    assert len(f) <= 14000
    assert np.allclose(np.ptp(v, axis=0), size, atol=0.0001)
    assert np.isfinite(c).all() and np.all(uv[f, 1]==uv[f[:, :1], 1])
    if name == "piston":
        assert np.allclose(v.min(0), (-2.16, -0.3, -0.035))
        assert len(np.unique(uv[:, 1])) == 1
    elif name == "coupler":
        assert v[:, 1].max() == 0 and np.all(v[np.abs(v[:, 0]) > 0.591, 1] < 0)
    else:
        assert v[:, 1].min() == 0
    return model


def main():
    args = dict(s.split("=", 1) for s in sys.argv[1:] if "=" in s)
    names = args["only"].split(",") if args.get("only") else list(PARTS)
    checking = "--check" in sys.argv
    if not checking:
        import bpy
        bpy.ops.wm.read_factory_settings(use_empty=True)
        if "proof" in args:
            from display import proof
            if args.get("source") == "glb":
                bpy.ops.import_scene.gltf(filepath=str(OUT))
                proof({k: bpy.data.objects[k] for k in PARTS}, names, args)
                return
        palette = stock()
    objects = {}
    for name in names:
        model = build(name)
        if not checking:
            samples = int(args.get("rays", 10 if "proof" in args else 32))
            objects[name] = finish(name, model, palette, samples)
    if checking:
        return
    if "proof" in args:
        proof(objects, names, args)
        return
    assert len(objects) == len(PARTS) == 9
    OUT.parent.mkdir(parents=True, exist_ok=True)
    bpy.ops.export_scene.gltf(filepath=str(OUT), export_format="GLB", export_yup=True,
                              export_materials="EXPORT", export_animations=False,
                              export_cameras=False, export_lights=False, export_texcoords=False,
                              export_tangents=False, export_apply=False, export_extras=False,
                              export_vertex_color="ACTIVE", export_all_vertex_colors=False)


if __name__ == "__main__":
    main()
