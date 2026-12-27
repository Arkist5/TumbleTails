"""Build the Toy Factory atrium from the repository root.

    blender -b --factory-startup --threads 2 -P godot/art/adventure/loft/build_loft.py

Append -- proof=qa/loft.png views=front,shared for CPU proofs.
Add source=glb for a round trip of the shipped model and its pivot data.
Use --check with regular Python and NumPy for bounds and layout tests.
"""
import json
import sys
from pathlib import Path

import numpy as np

sys.dont_write_bytecode = True
sys.path.insert(0,str(Path(__file__).resolve().parent))
from workshop import GODOT, Hall, clean
from finish import bake, shafts

OUT = GODOT / "adventure/factory/loft.glb"
PIVOTS = OUT.with_suffix(".json")
MODULES = ("timber", "glasswork", "timepiece", "generators", "emperor",
           "rooms", "works", "railway", "vault", "garlands")


def build(which=MODULES):
    hall = Hall()
    for name in which:
        if name not in MODULES:
            raise ValueError(f"Unknown hall section {name!r}")
        __import__(name).build(hall)
    shafts(hall)
    hall.parts = {name: clean(k) for name,k in hall.parts.items() if k.n}
    return hall


def check(hall):
    total = 0
    moving = hall.moving()
    assert set(moving) <= set(hall.parts)
    assert len(moving) == sum(map(len,hall.motion.values()))
    for motor in moving.values():
        assert np.isfinite([motor["pivot"],motor["axis"]]).all()
        if "period" in motor:
            assert np.isfinite([motor["period"],motor["amplitude"]]).all()
            assert motor["period"]>0 and motor["amplitude"]>0
        else:
            assert np.isfinite(motor["speed"]) and motor["speed"]!=0
    for name, model in hall.parts.items():
        v, f, c, uv = model.arrays()
        total += len(f)
        assert all(np.isfinite(a).all() for a in (v,c,uv))
        assert np.min(uv) >= 0 and np.max(uv) <= 1
        assert len(v) < 65535, f"{name} needs more than 16-bit indices"
        print(f"{name:17s}{len(f):7d} tris  {len(v):6d} verts  "
              f"y {v[:,1].min():6.2f}..{v[:,1].max():6.2f}")
        outside = np.column_stack([abs(v[:,0])>37, (v[:,1]<-8)|(v[:,1]>44), abs(v[:,2])>33])
        if name in moving:
            # The axis component is constant for every possible pose.
            vec = np.array(moving[name]["axis"])
            assert np.count_nonzero(vec)==1 and np.linalg.norm(vec)==1
            outside[:,vec==0] = False
            # Some attractions turn on an eccentric axis beside a wall.
            # Use a swept cylinder test for every point on the rim.
            pivot = np.array(moving[name]["pivot"])
            radius = np.linalg.norm((v-pivot)*(1-np.abs(vec)),axis=1).max()
            if (not vec[0] and abs(pivot[0])-radius>37) or \
               (not vec[2] and abs(pivot[2])-radius>33):
                continue
        triangle = v[f]
        separated = np.all(outside[f],axis=1)
        same_side = (triangle.min(1)>0)|(triangle.max(1)<0)
        safe = (separated & same_side).any(1)
        if not safe.all():
            raise AssertionError(f"{name} enters the camera box at {triangle[~safe][0]}")
    print(f"Total {total} triangles in {len(hall.parts)} meshes. "
          f"{len(moving)} animated.", flush=True)
    assert total <= 280000 and len(hall.parts) <= 45


def main():
    args = dict(arg.split("=",1) for arg in sys.argv[1:] if "=" in arg)
    checking = "--check" in sys.argv
    which = args["only"].split(",") if args.get("only") else MODULES
    if not checking:
        import bpy
        from kit import export, to_object, tree_of
        bpy.ops.wm.read_factory_settings(use_empty=True)
        if "proof" in args:
            from proof import proof
            if args.get("source")=="glb":
                bpy.ops.import_scene.gltf(filepath=str(OUT))
                objects = {o.name:o for o in bpy.data.objects if o.type=="MESH"}
                proof(objects,args,json.loads(PIVOTS.read_text(encoding="utf8")))
                return
    hall = build(which)
    check(hall)
    if checking:
        return

    rays = int(args.get("rays",0 if "proof" in args else 12))
    moving = hall.moving()
    fixed = [k for name,k in hall.parts.items() if name!="shafts" and name not in moving]
    tree = tree_of(fixed) if fixed and rays else None
    objects = {}
    for name,model in hall.parts.items():
        surfaces = tree_of([model]) if name in moving and rays else tree
        kit = bake(hall,name,model,surfaces,rays)
        objects[name] = to_object(name,kit,sharp=180,weighted=False)
    if "proof" in args:
        proof(objects,args,hall.motion)
        return
    assert which == MODULES
    OUT.parent.mkdir(parents=True,exist_ok=True)
    export(str(OUT),list(objects.values()))
    PIVOTS.write_text(json.dumps(hall.motion,indent=2)+"\n",encoding="utf8")


if __name__=="__main__":
    main()
