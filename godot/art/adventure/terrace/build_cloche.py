"""The Royal Bakery's bell lock. Local origin is on the cake stand, +Z faces the thieves."""
import sys
import pathlib
sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
from tableware import *  # noqa: F403
from sweets import bpy, export, say, to_object, berry

case = Kit()
turned(case,(0,0,0),[(1.01,.026),(1.008,.112),(.995,.198),(.992,1.056),
       (.987,1.269),(.982,1.391),(.957,1.512),(.901,1.608),(.819,1.681),
       (.726,1.741),(.615,1.796),(.478,1.827),(.232,1.862),(.002,1.876)],
       rgb("d5fffc"),64,SHINY)

metal = Kit()
turned(metal,(0,0,0),[(1.012,.011),(1.078,.042),(1.08,.104),(1.048,.119),(1.005,.128)],
       BRASS,64,SHINY)
for y,r,thick,c in ((.07,1.08,.019,SUGAR),(.145,1.023,.033,BRASS),(.204,1,.012,BUTTER),
                     (1.62,.894,.021,BRASS),(1.839,.422,.051,BRASS)):
    hoop(metal,(0,y,0),r,thick,c,n=64)
turned(metal,(0,0,0),[(.412,1.799),(.437,1.851),(.333,1.902),(.211,1.926),(.157,1.961),
       (.122,2.015),(.156,2.079),(.154,2.131),(.013,2.14)], BRASS,36,SHINY)
hoop(metal,(0,2.038,0),.133,.029,BUTTER,n=24)
hoop(metal,(0,2.259,0),.227,.051,BRASS,n=26,basis=turn(0,pi/2))
# A strawberry finial.
berry(metal, (0,2.107,0), (.136,.29), sides=12, rows=9, seeds=False)
for i in range(22):
    a = i * pi/11
    dome(metal,(.822*cos(a),1.703,.822*sin(a)),.024,BUTTER,sides=8)
# Brass hasp and lock with a key slot facing the bridge.
hoop(metal, (0,.87,1.015), .183,.043,BRASS,basis=turn(0,pi/2),n=26)
beam(metal,(0,.637,1.015),(.57,.493,.153),BRASS,.065,SHINY)
beam(metal,(0,.637,1.078),(.48,.4,.071),BERRY,.041,ICING)
ball(metal,(0,.692,1.108),(.084,.084,.021),WALNUT,sides=18,rows=8)
beam(metal,(0,.612,1.114),(.075,.152,.035),WALNUT,.013)
for s in DOUBLE:
    hoop(metal,(s*.46,.631,.94),.133,.03,BRASS,n=24,basis=turn(.445*s,pi/2))
    for y in [.476,.754]:
        for i in range(3):
            a = (.368+.091*i)*s
            dome(metal,(1.025*sin(a),y,1.025*cos(a)),.017,BUTTER,sides=6)

bpy.ops.wm.read_factory_settings(use_empty=True)
objects = [to_object("glass",case,71,False),to_object("brass",metal,52,True)]
say("triangles", sum(len(obj.data.polygons) for obj in objects))
export(str(SOURCE.parents[2] / "adventure" / "bakery" / "cloche.glb"),objects)
