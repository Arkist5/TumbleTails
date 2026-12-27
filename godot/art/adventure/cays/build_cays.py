"""Build Sharkbait Bay from the repository root.

    blender -b --factory-startup --threads 2 -P godot/art/adventure/cays/build_cays.py

Append -- proof=qa/cays.png views=0,90,180,270 for a CPU proof instead.
Use source=glb to reimport the shipped geometry or --check under regular
Python with NumPy to check clearance, UV data and geometry budgets.
"""
import sys
from pathlib import Path

import numpy as np

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).resolve().parent))
from trade import Bay, GODOT, Kit, SEA, SUN, clean, mix, smooth, unit, vertex_normals  # noqa: E402

OUT = GODOT / "adventure/bay/cays.glb"
DISTRICTS = ("islets", "harbor", "horizon")
DETAILS = ("cascade", "citadel", "skull", "volcano")


def carve(only=DISTRICTS):
    bay = Bay()
    for name in only:
        if name not in DISTRICTS + DETAILS:
            raise ValueError(f"Unknown district {name!r}")
        __import__(name).build(bay)
    return {name: clean(k) for name,k in bay.parts.items() if k.n}


def verify(parts):
    total = 0
    for name, k in parts.items():
        v, f, c, uv = k.arrays()
        total += len(f)
        # The closest point can lie partway along a long edge.
        a = v[f][:, :, [0,2]]
        step = np.roll(a,-1,axis=1)-a
        t = np.clip(-np.sum(a*step,-1)/np.maximum(1e-9,np.sum(step*step,-1)), 0, 1)
        near = np.linalg.norm(a+t[...,None]*step,axis=-1).min()
        far = np.linalg.norm(v[:,[0,2]],axis=1).max()
        print(f"{name:10s} {len(f):6d} tris  {len(v):6d} verts  "
              f"radius {near:5.2f}..{far:5.2f}  y {v[:,1].min():6.2f}..{v[:,1].max():6.2f}")
        assert np.isfinite(v).all() and np.isfinite(c).all()
        assert np.isfinite(uv).all() and uv.min()>=0 and uv.max()<=1
        # Reserving the larger gap leaves room for the rival vessel.
        assert near >= 37.0 and far <= 165
        assert len(v) < 65535, "Each draw should still use 16-bit indices"
        if name == "surf":
            assert abs(v[:,1].max()-(SEA+0.13))<1e-5
            assert np.allclose(uv.max(0),1) and np.allclose(uv.min(0),0)
            edge = (uv[:,0] == 0) | (uv[:,0] == 1)
            assert v[edge,1].max() < SEA-.085
            # The seam duplicates both edges. The UV phase changes by
            # exactly one turn, while position and colour stay continuous.
            for prop in (v,c):
                assert np.allclose(prop[uv[:,1]==0],prop[uv[:,1]==1])
    print("Total", total, flush=True)
    assert total <= 230000


def paint(name, k, rays):
    """Bake soft light once. The animation masks have no lighting data."""
    v, f, c, uv = k.arrays()
    if name != "surf":
        n = vertex_normals(v, f)
        sun = np.clip(n @ unit(SUN), 0, 1)
        high = np.clip(n[:,1]*0.5+0.5,0,1)
        ambient = mix([0.37,0.45,0.65], [0.77,0.84,0.94], high)
        exposure = ambient + sun[:,None]*[0.47,0.397,0.23]
        if rays and name != "plume":
            from kit import ambient as openness, tree_of
            from mathutils import Vector
            tree = tree_of([k])
            occ = openness(v,n,tree,rays=rays,reach=1.9)
            lit = np.flatnonzero(sun>0.12)
            # A broader key on the nearest islands keeps the shadows of
            # palm tips, loose coins and shells soft on the sloping beach.
            offsets = [[0,0,0]]
            if name == "islets":
                offsets += [[-.19,-.09,0],[.19,.09,0],[0,-.09,.19],[0,.09,-.19]]
            casts = [Vector(unit(SUN+shift)) for shift in offsets]
            blocked = [sum(tree.ray_cast(Vector(p),direction,17)[0] is not None
                           for direction in casts)/len(casts) for p in (v[lit]+.035*n[lit])]
            exposure[lit] *= mix([1,1,1],[.69,.76,.89],blocked)
            exposure *= (0.48+0.52*occ)[:,None]
        lit = c*exposure
        lit = mix(lit,c,uv[:,1])
        dist = np.linalg.norm(v[:,[0,2]],axis=1)
        haze = smooth(38,161,dist)*(0.31-0.16*uv[:,1])
        c = mix(lit, "74b2c2", haze)
    else:
        c = mix(c, "74b2c2", smooth(38,161,np.linalg.norm(v[:,[0,2]],axis=1))*0.31)
    # Authoring uses glTF UVs, Blender V starts at the bottom.
    uv[:,1] = 1-uv[:,1]
    result = Kit()
    result.add(v, f, np.clip(c,0,1), uv)
    return result


def main():
    args = dict(arg.split("=",1) for arg in sys.argv[1:] if "=" in arg)
    check = "--check" in sys.argv
    only = args["only"].split(",") if args.get("only") else DISTRICTS
    if not check:
        import bpy
        from kit import export, to_object
        bpy.ops.wm.read_factory_settings(use_empty=True)
        if "proof" in args:
            from proof import proof
            if args.get("source") == "glb":
                bpy.ops.import_scene.gltf(filepath=str(OUT))
                proof({obj.name: obj for obj in bpy.data.objects if obj.type=="MESH"}, args)
                return

    models = carve(only)
    verify(models)
    if check:
        return
    rays = int(args.get("rays", "0" if "proof" in args else "10"))
    objects = {name: to_object(name, paint(name,k,rays), sharp=180, weighted=False)
               for name,k in models.items()}
    if "proof" in args:
        proof(objects,args)
        return
    assert only == DISTRICTS and set(objects)==set(Bay().parts)
    OUT.parent.mkdir(parents=True,exist_ok=True)
    export(str(OUT), list(objects.values()))


if __name__ == "__main__":
    main()
