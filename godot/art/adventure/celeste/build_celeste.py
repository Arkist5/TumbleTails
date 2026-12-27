"""The cloud kingdom. Build from the repository root in Blender or run a bounds check.

    python -B godot/art/adventure/celeste/build_celeste.py --check
    blender -b --factory-startup --threads 2 -P godot/art/adventure/celeste/build_celeste.py

Append -- proof=qa/celeste.png views=palace,entry,above for CPU proofs.
Add source=glb to inspect the exported file and its animation metadata.
"""
import json
import math
from pathlib import Path
import sys

import numpy as np

sys.dont_write_bytecode = True
sys.path.insert(0,str(Path(__file__).resolve().parent))
from silks import GODOT, Sky, clean
from twilight import bake

OUT = GODOT/"adventure/throne/celeste.glb"
MOTORS = OUT.with_suffix(".json")
SECTIONS = ("palace","needles","midnight","aerostat","quilters","patisserie",
            "boulevard","distance","banks")


def build(which=SECTIONS):
    sky = Sky()
    for section in which:
        if section not in SECTIONS:
            raise ValueError(f"Unknown district {section!r}")
        __import__(section).build(sky)
    sky.parts = {name:clean(k) for name,k in sky.parts.items() if k.n}
    return sky


def clearance(v,f,uv,motor):
    # Per-triangle lower bound on horizontal distance to the battle.
    p = v[:,[0,2]][f]
    gap = np.maximum(0,np.maximum(p.min(1),-p.max(1)))
    near = np.linalg.norm(gap,axis=1).min()
    if motor:
        axis = np.array(motor["axis"])
        pivot = np.array(motor["pivot"])
        reach = np.linalg.norm(np.cross(v-pivot,axis),axis=1).max()
        # Every angle, including extremes outside the proof poses.
        along = (v-pivot) @ axis
        horizontal = axis[[0,2]]
        point = pivot[[0,2]]
        closest = -(point @ horizontal)/max(1.e-12,horizontal @ horizontal)
        u = np.clip(closest,along.min(),along.max())
        whole = np.linalg.norm(point+u*horizontal)-reach
        if abs(axis[1])<1.e-6:
            # The component along a horizontal axle is invariant.
            ax = v @ axis
            whole = max(whole,ax.min(),-ax.max())
        if "period" in motor:
            excursion = 2*reach*math.sin(motor["amplitude"]*.5)
            whole = max(whole,near-excursion)
        near = whole
    return near-.72*max(0,-uv[:,0].min())


def check(sky):
    moving = sky.moving()
    assert set(moving)<=set(sky.parts)
    assert len(moving)==sum(map(len,sky.motion.values()))
    for motor in moving.values():
        assert np.isfinite([motor["pivot"],motor["axis"]]).all()
        assert abs(np.linalg.norm(motor["axis"])-1)<2.e-6
        if "period" in motor:
            assert 0<motor["amplitude"]<math.pi and motor["period"]>0
        else:
            assert 0<abs(motor["speed"])<math.tau
    total = 0
    nearest = math.inf
    reach = 0
    for name,k in sky.parts.items():
        v,f,c,uv = k.arrays()
        assert all(np.isfinite(q).all() for q in (v,c,uv))
        assert np.min(uv[:,0])>=-1 and np.min(uv[:,1])>=0 and np.max(uv)<=1
        # A thin seam can survive the sculpt in doubles and disappear in glTF.
        p = v.astype(np.float32)[f]
        area = np.cross(p[:,1]-p[:,0],p[:,2]-p[:,0])
        assert np.min(np.linalg.norm(area,axis=1))>1.e-7,name
        gap = clearance(v,f,uv,moving.get(name))
        nearest = min(nearest,gap)
        reach = max(reach,np.linalg.norm(v,axis=1).max())
        radius = np.linalg.norm(v[:,[0,2]],axis=1)
        count = len(f)
        total += count
        print(f"{name:19s} {count:6d} tris {len(v):6d} verts  "
              f"r {gap:5.1f}..{radius.max():5.1f} y {v[:,1].min():6.1f}..{v[:,1].max():5.1f}")
        assert gap>33,(name,gap)
        assert len(v)<65535 and np.linalg.norm(v,axis=1).max()<337
    print(f"{total} triangles, {len(sky.parts)} meshes, {len(moving)} moving",flush=True)
    print(f"Clear radius {nearest:.2f} m, outer reach {reach:.2f} m at rest",flush=True)
    assert total<260000 and len(sky.parts)<34


def main():
    args = dict(item.split("=",1) for item in sys.argv[1:] if "=" in item)
    checking = "--check" in sys.argv
    which = args["only"].split(",") if args.get("only") else SECTIONS
    if not checking:
        import bpy
        from kit import export, to_object, tree_of
        bpy.ops.wm.read_factory_settings(use_empty=True)
        if args.get("proof"):
            from skyproof import proof
            if args.get("source")=="glb":
                bpy.ops.import_scene.gltf(filepath=str(OUT))
                objects = {o.name:o for o in bpy.data.objects if o.type=="MESH"}
                proof(objects,args,json.loads(MOTORS.read_text(encoding="utf8")))
                return
    sky = build(which)
    check(sky)
    if checking:
        return
    rays = int(args.get("rays",0 if "proof" in args else 12))
    moving = sky.moving()
    solids = [k for name,k in sky.parts.items() if not name.startswith("cloud_")
              and name!="horizon" and name not in moving]
    common = tree_of(solids) if rays and solids else None
    objects = {}
    for name,k in sky.parts.items():
        tree = tree_of([k]) if rays and name in moving else common
        model = bake(sky,name,k,tree,rays)
        objects[name] = to_object(name,model,sharp=180,weighted=False)
    if "proof" in args:
        proof(objects,args,sky.motion)
        return
    assert which==SECTIONS
    OUT.parent.mkdir(parents=True,exist_ok=True)
    export(str(OUT),list(objects.values()))
    MOTORS.write_text(json.dumps(sky.motion,indent=2)+"\n",encoding="utf8")


if __name__=="__main__":
    main()
