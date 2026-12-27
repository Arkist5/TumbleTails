"""The Parcel Special circles the workshop on an elevated, narrow-gauge railway."""
import math

import numpy as np

from playthings import cube, friend, gift
from workshop import (BRASS, BRONZE, CEDAR, CHERRY, CREAM, DEEP, ENAMEL, FRONT, GILT, GOLD,
                      HONEY, INK, IRON, Kit, METAL, MIDNIGHT, PETROL, RED, SIDE, TAU, TEAL, UP,
                      WALNUT, block, cord, drum, joist, mix, orb, pane, sheet, spin, trim, turn)

RADIUS = 25.55
Y = -15.47
GAUGE = 1.31


def span(angle):
    return np.array([RADIUS*math.sin(angle),Y,RADIUS*math.cos(angle)])


def viaduct():
    k = Kit()
    spin(k,(0,Y,0),[(RADIUS+2.02,-2.21),(RADIUS+2.21,-1.96),(RADIUS+2.21,-1.11),
                    (RADIUS+2.29,-.91),(RADIUS+2.19,-.686),(RADIUS-2.17,-.686),
                    (RADIUS-2.27,-.91),(RADIUS-2.19,-1.16),(RADIUS-2.14,-2.11),
                    (RADIUS+2.02,-2.21)],
         [INK,DEEP,PETROL,BRONZE,BRASS,WALNUT,HONEY,PETROL,DEEP,INK],112)
    for side in (-1,1):
        r = RADIUS+GAUGE*side
        spin(k,(0,Y,0),[(r+.141,-.483),(r+.111,-.09),(r+.146,0),(r-.141,0),
                        (r-.116,-.09),(r-.137,-.5)],
             [IRON,BRONZE,CREAM,BRASS,BRONZE,IRON],128,uv=METAL)
    for j in range(96):
        a = j*TAU/96
        block(k,span(a)+[0,-.54,0],(.663,.346,4.19),CEDAR if j%3 else WALNUT,turn(a))
    # Trestle brackets face both away from and into the well.
    trestle = Kit()
    block(trestle,(0,-6.41,0),(1.38,8.69,3.46),DEEP)
    block(trestle,(0,-10.15,0),(1.87,1.12,4.01),IRON)
    for h,d,w,ink in [(-2.58,4.27,2.61,TEAL),(-3.14,3.9,1.89,BRONZE),
                      (-9.39,3.93,1.96,BRONZE)]:
        block(trestle,(0,h,0),(w,.45,d),ink)
    for sign in (-1,1):
        joist(trestle,(0,-6.37,0),(4.05*sign,-1.52,0),.82,2.94,PETROL)
    for j in range(16):
        a = j*TAU/16
        k.merge(trestle,turn(a),span(a))
    return k


def axle(k,x):
    drum(k,(x,.639,0),.183,GAUGE*2,IRON,7,FRONT)
    for s in (-1,1):
        drum(k,(x,.649,s*GAUGE),.65,.357,INK,12,FRONT)
        drum(k,(x,.649,s*(GAUGE+.18)),.507,.164,CHERRY,10,FRONT,ENAMEL)
        drum(k,(x,.649,s*(GAUGE+.287)),.249,.117,BRASS,8,FRONT,METAL)


def deck(k,length,tint,dx):
    block(k,(0,1.301,0),(length,.612,2.843),MIDNIGHT,bevel=.11)
    block(k,(0,1.681,0),(length+.08,.41,3.23),tint,bevel=.095,uv=ENAMEL)
    for s in (-1,1):
        axle(k,dx*s)
        trim(k,(0,1.747,s*1.598),(length,.099,.12),GOLD)


def cabin(k,x,w,tint,roof):
    block(k,(x,3.05,0),(w,2.52,3.11),tint,bevel=.146,uv=ENAMEL)
    count = 3 if w>4 else 1
    for side in (-1,1):
        windows = Kit()
        for j in range(count):
            u = w*((j+.5)/count-.5)
            pane(windows,u,3.214,.028,1.476,1.561,INK)
            tint = mix("e0773a","ffc769",[.16,.11,.93,.96])
            pane(windows,u,3.214,.068,1.179,1.31,tint,(0,.49))
            pane(windows,u,3.38,.086,.11,1.287,BRONZE)
            pane(windows,u,3.31,.09,1.21,.089,BRONZE)
        k.merge(windows,turn(0 if side>0 else math.pi),(x,0,side*1.557))
        for xoff in (-.423,.423):
            block(k,(x+w*xoff,3.051,side*1.54),(.169,2.43,.137),BRASS,uv=METAL)
        block(k,(x+w*side*.5,3.32,0),(.13,1.02,2.46),INK)
        for s in (-1,1):
            block(k,(x+(w*.5+.11)*side,3.32,s*.586),(.08,.906,1.047),GLOW_TINT,
                  uv=(0,.48))
    # Slight barrel vault to catch the light from the upper windows.
    xz = np.linspace(-1,1,11)
    rows = np.stack([np.column_stack([np.full_like(xz,u),4.371+.404*(1-xz*xz),xz*1.89])
                     for u in (x-w*.5-.321,x+w*.5+.321)])
    sheet(k,rows,roof,ENAMEL,reverse=True,back=True)
    block(k,(x,4.301,0),(w+.693,.214,3.711),roof,bevel=.087)
    for row in rows:
        cord(k,row,.116,GOLD,5,True,METAL)


GLOW_TINT = "ffab49"


def engine():
    k = Kit()
    deck(k,7.23,CHERRY,2.47)
    axle(k,.18)
    cabin(k,-2.28,2.64,TEAL,CHERRY)
    spin(k,(.91,2.831,0),[(1.046,-2.14),(1.218,-1.66),(1.177,2.12),
                           (1.247,2.279),(1.239,2.573),(1.083,2.738),(0,2.749)],
         [BRONZE,PETROL,MIDNIGHT,CHERRY,GOLD,BRASS,DEEP],16,basis=SIDE,uv=ENAMEL)
    for x in (-.51,1.07,2.77):
        drum(k,(x,2.831,0),1.241,.147,BRASS,14,SIDE,METAL)
    drum(k,(3.732,2.831,0),.842,.191,CHERRY,14,SIDE,ENAMEL)
    drum(k,(3.851,2.831,0),.481,.163,GILT,12,SIDE,(0,.56))
    spin(k,(2.11,3.833,0),[(.66,-.21),(.61,.24),(.461,.39),(.57,.97),(.986,1.64),
                           (.97,1.951),(.763,2.015),(.602,1.873),(.449,1.47),(0,1.41)],
         [BRONZE,BRASS,IRON,MIDNIGHT,PETROL,GOLD,HONEY,IRON,INK,INK],14,uv=ENAMEL)
    drum(k,(.281,4.12,0),.475,.68,BRASS,10,uv=METAL,bevel=.201)
    orb(k,(.281,4.562,0),(.275,)*3,CHERRY,7,4)
    for side in (-1,1):
        block(k,(.027,.81,1.65*side),(5.41,.196,.196),GILT,bevel=.047,uv=METAL)
        drum(k,(3.643,1.761,side*1.166),.27,.288,BRONZE,8,SIDE)
        drum(k,(3.836,1.761,side*1.166),.214,.133,GILT,8,SIDE,(0,.57))
    return k


def carrier(length,style):
    k = Kit()
    dx = length*.31
    deck(k,length,TEAL if style==1 else RED,dx)
    if style==2:
        cabin(k,0,length-.266,CHERRY,DEEP)
        for side in (-1,1):
            drum(k,(-length*.51,1.93,1.12*side),.198,.141,RED,8,SIDE,(0,.58))
    else:
        for side in (-1,1):
            block(k,(side*length*.475,2.273,0),(.28,1.17,3.179),HONEY,bevel=.061)
            block(k,(0,2.197,1.454*side),(length,.71,.201),BRASS,bevel=.081)
        if style==0:
            k.merge(friend(CREAM,True,TEAL),turn(math.pi+.24)*1.23,(-1.093,1.859,-.13))
            k.merge(gift(TEAL),turn(.204)*1.23,(1.31,1.87,-.129))
        else:
            k.merge(gift(RED),turn(-.096)*1.48,(1.126,1.89,0))
            cube(k,(-1.317,1.841,.19),1.871,TEAL,math.pi-.071)
            cube(k,(-1.103,3.662,.066),1.332,CHERRY,math.pi+.18)
    return k


def delivery():
    k = Kit()
    a = math.pi+.436
    last = None
    for n,(car,length) in enumerate([(engine(),7.23),(carrier(6.09,0),6.09),
                                       (carrier(5.78,1),5.78),(carrier(5.91,2),5.91)]):
        if n:
            a -= (prev*.5+length*.5+.788)/RADIUS
        # The long chassis is a chord of the track. Inset the axle centre
        # so the outer wheels still sit on the rails through the whole turn.
        inset = .069 if not n else RADIUS-math.sqrt(RADIUS**2-(length*.31)**2)
        right = turn(a)
        p = span(a)-right[:,2]*inset
        k.merge(car,right,p)
        if last is not None:
            joist(k,last,p+right @ [length*.48,1.297,0],.364,.496,BRONZE)
        last = p+right @ [-length*.48,1.297,0]
        prev = length
    return k


def build(hall):
    hall.add("running_track",viaduct())
    hall.add("parcel_special",delivery())
    hall.motor("parcel_special",(0,Y,0),UP,speed=.237)
