"""Open-spoked spur wheels, a common tooth pitch and timed mesh contacts."""
import math

import numpy as np

from workshop import (BRASS, BRONZE, CREAM, ENAMEL, FRONT, GILT, GOLD, IRON, Kit, METAL, TAU,
                      TEAL, block, drum, mix, ring, sheet, tones, turn)


def profile(count,module):
    # Taper the tips, widen the roots and leave running clearance at the flanks.
    pitch = count*module*.5
    sector = np.array([-.50, -.292, -.146, .146, .292])
    a = (np.arange(count)[:,None]+sector).ravel()*TAU/count
    r = pitch+module*np.tile([-1.03, -1.03, .74, .74, -1.03], count)
    return a,r


def gear(count, module, paint=GOLD, spokes=6):
    k = Kit()
    a, outer = profile(count,module)
    r = count*module*.5
    h = module*.83
    inside = np.full_like(outer,r*.64)
    steps = [(outer,-h), (outer,h*.48), (outer-module*.137,h),
             (inside+module*.15,h), (inside,h*.52), (inside,-h), (outer,-h)]
    v = np.stack([np.stack([radius*np.cos(a),radius*np.sin(a),
                            np.full_like(a,z)],-1) for radius,z in steps])
    c = tones(BRONZE,paint,mix(paint,CREAM,.24),paint,BRONZE,BRONZE,BRONZE)
    sheet(k,v,c,METAL,wrap=True,reverse=True)
    for j in range(spokes):
        phase = j*TAU/spokes
        point = np.array([math.cos(phase),math.sin(phase),0])
        block(k,point*r*.39,(r*.556,r*.117,h*1.28),paint,turn(roll=phase),
              min(r*.039,h*.42),METAL)
        if count>=18:
            pin = point*(r*.817)+[0,0,h*1.093]
            drum(k,pin,module*.298,module*.264,BRASS,7,FRONT,METAL)
            drum(k,pin+[0,0,module*.131],module*.177,module*.131,GILT,6,FRONT,METAL)
    ring(k,(0,0,h*.848),r*.769,module*.16,h*.45,BRONZE,max(20,count),uv=METAL)
    drum(k,(0,0,0),r*.234,2.21*h,paint,14,FRONT,METAL,h*.394)
    drum(k,(0,0,h*1.12),r*.142,h*.44,IRON,12,FRONT,ENAMEL)
    drum(k,(0,0,h*1.49),r*.089,h*.54,GILT,6,FRONT,METAL)
    block(k,(0,0,h*1.78),(r*.122,r*.033,module*.069),BRONZE)
    return k


def train(wall, prefix, center, module, speed, wheels, base=.58):
    """Each wheel follows the previous, at an angle measured from its right.

    The receiving wheel offers a space when the driving wheel offers a
    tooth. The tooth count fixes the ratio and each mesh reverses direction.
    """
    axle = Kit()
    pivot = np.array(center,float)
    phase = .0
    previous = 0
    for j,(count,direction,tint) in enumerate(wheels):
        if previous:
            contact = (direction-phase)*previous/TAU
            phase = direction+math.pi-(.5-contact)*(TAU/count)
            phase = math.remainder(phase,TAU/count)
            speed *= -previous/count
            pitch = (previous+count)*module*.5
            pivot = pivot+pitch*np.array([math.cos(direction),math.sin(direction),0])
        x,y,z = pivot
        model = gear(count,module,tint,6 if count>16 else 5)
        wall.moving(model, f"{prefix}_{j}", pivot, turn(roll=phase), speed=speed)
        r = module*count*.5
        drum(axle,(x,y,(base+z)/2),r*.145,z-base,IRON,9,FRONT)
        drum(axle,(x,y,base+.279),r*.47,.68,TEAL,12,FRONT,ENAMEL,.11)
        previous = count
    wall.add(axle)
