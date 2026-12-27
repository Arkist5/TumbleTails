"""Bake The Great Bakery Heist from bakery.json, shared with the collisions.

blender -b -t 2 -P godot/art/adventure/terrace/build_terrace.py
"""
import pathlib
import sys

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
from boards import *  # noqa: F403
from sweets import bpy, export, shade, say, to_object


def stand():
    kit = Kit()
    x, h, z = M["cake"]
    turned(kit, (x,0,z), [(.89,-.04),(.955,.06),(.95,.108),(.83,.128),(.529,.19),
                      (.532,.281),(.968,.346),(1.121,.423),(1.128,h),(.001,h)],
           rgb("fff6da"), 64, SHINY)
    for r, y, t, c in ((.862,.11,.041,BRASS),(.558,.203,.051,BERRY),
                       (.566,.269,.052,BRASS),(1.071,.39,.055,BERRY),(1.116,.466,.061,BRASS)):
        hoop(kit, (x,y,z), r,t,c,n=64)
    # Cream linen around the stand, stitched onto the red-and-white tablecloth.
    for a in np.linspace(0, 2*pi, 30, endpoint=False):
        ball(kit, (x+1.32*cos(a),.021,z+1.32*sin(a)), (.169,.012,.244),
             SUGAR, CANVAS, turn(-a), sides=10, rows=4)
        dome(kit, (x+1.39*cos(a),.028,z+1.39*sin(a)),.048,BERRY,.25,ICING,sides=7)
    for r, colour in ((1.05,RED),(1.2,BERRY),(1.25,BRASS)):
        hoop(kit, (x,.022,z), r,.033,colour,n=64)
    return kit


def hatch():
    kit = Kit()
    x, _, z = M["van"]
    turned(kit,(x,0,z),[(2.129,-.13),(2.149,.012),(2.109,.039),(.01,.039)],TEAL,72,CANVAS)
    for r, c, thick in ((2.11,INK,.05),(1.992,BRASS,.023),(1.685,IVORY,.039)):
        hoop(kit,(x,.043,z),r,thick,c,n=64)
    for a in np.arange(36)*pi/18:
        beam(kit,(x+1.85*cos(a),.042,z+1.85*sin(a)),(.068,.016,.147),IVORY,.006,SHINY,yaw=-a)
    badge(kit,x,.046,z,2.92,SUGAR,pi*.5,CANVAS)
    # A pair of contrasting chevrons embroidered in front of the loading door.
    for i in range(2):
        for k in DOUBLE:
            beam(kit,(x+2.572+.588*i,.019,z+.358*k),(.278,.024,.942),INK,.009,
                 CANVAS,yaw=k*.595)
            beam(kit,(x+2.599+.588*i,.036,z+.358*k),(.177,.012,.872),LEMON,
                 .005,CANVAS,yaw=k*.595)
    return kit


def traces():
    kit = Kit()
    for sign in DOUBLE:
        # A little flour spilled around each sack and a pawprint trail.
        for i in range(39):
            rad = R.uniform(.011,.05)
            theta = R.uniform(0,2*pi)
            dome(kit, (sign*(14.54+cos(theta)*R.uniform(1.2,2.2)), .019,
                       sign*(4.69+sin(theta)*R.uniform(.68,1.3))),rad,SUGAR,.32,CANVAS,6)
        for i in range(6):
            x = 14.51-i*.43
            z = 3.38-.366*i + (-1)**i*.223
            badge(kit, sign*x,.013,sign*z,.48-.026*i, SUGAR, (.91 if sign>0 else pi+.91)+.14*(-1)**i,DUST)
        for i in range(16):
            x = sign*R.uniform(.1,2.59)
            z = sign*R.uniform(.99,1.68)
            if i < 10:
                dome(kit,(x,.016,z),R.uniform(.017,.048),SUGAR,.52,CANVAS,6)
            else:
                ball(kit, (x,.02,z),(.088,.03,.029),[BERRY,TEAL,SUGAR,LEMON][i%4],
                     SHINY,turn(R.uniform(0,6.28)),sides=8,rows=5)
        for i in range(5):
            dome(kit, (sign*R.uniform(15.8,16.7),.023,sign*R.uniform(-3.87,-2.85)),
                 R.uniform(.023,.144),CHERRY,.264,SHINY)
    return kit


def main():
    pieces = {"Marble": island(), "Pickup": board(-1), "Patisserie": board(1),
              "Rails": Kit(), "Plate": stand(), "Drop": hatch(), "Flour": traces()}
    for x, z, width in M["rail"]:
        ironwork(pieces["Rails"], x, M["high"] if abs(x)<M["mid"] else 0, z, width,
                 TEAL if x < -M["mid"] else RED)
    for s in DOUBLE:
        for n in (-1,0,1):
            pieces[f"Bridge_{s}_{n}"] = bridge(s,n)
    for label, piece in pieces.items():
        verts, tris, paint, uv = piece.arrays()
        points = verts[tris]
        areas = np.linalg.norm(np.cross(points[:,1]-points[:,0],points[:,2]-points[:,0]),axis=1)
        assert np.isfinite(verts).all() and np.min(areas) > 1e-10, (label,areas.min())
    say("triangles", {label: sum(len(f) for f in obj.f) for label,obj in pieces.items()})
    if "--test" in sys.argv:
        return
    shade(pieces.values(), list(pieces.values()), 9, 1.37)
    # Keep the inlays bright where they meet the floor.
    for key, item in pieces.items():
        item.uv[0][:,0] = np.clip(item.uv[0][:,0] * .78 + .22, .29,1)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    objects = [to_object(label,piece,54,True) for label,piece in pieces.items()]
    say("total", sum(len(obj.data.polygons) for obj in objects))
    export(str(FOLDER/"terrace.glb"),objects)
    say("ok")


if __name__ == "__main__":
    main()
