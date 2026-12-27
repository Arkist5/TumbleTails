"""Cubbyholes for the finished toys, and a balloon with a single tiny passenger."""
import math

import numpy as np

from generators import casing, plinth
from playthings import cube, friend, gift, horse, sentry
from workshop import (BRASS, BRONZE, CEDAR, CHERRY, COPPER, CREAM, DEEP, ENAMEL, FRONT, GILT,
                      GOLD, HONEY, INK, IVORY, Kit, MAHOGANY, METAL, PETROL, PLUM, RED, ROSE,
                      TAU, TEAL, WALNUT, WOOD, arc, arch, block, cord, drum, hoop, mix, orb,
                      pane, pipe, rim, sheet, spin, sunstar, trim, turn)


def cubbies(wall,x,side):
    k = Kit()
    heights = [-7.08,-.63,6.16,13.43,20.37]
    arch(k,(0,heights[0],.45),6.44,27.56,MAHOGANY)
    for s in (-1,1):
        block(k,(6.39*s,6.88,3.29),(.839,28.83,5.78),WALNUT,bevel=.131)
        block(k,(6.39*s,6.88,6.06),(.464,28.89,.477),PETROL,bevel=.083)
        block(k,(5.94*s,6.89,6.17),(.159,28.58,.21),HONEY)
    for j,y in enumerate(heights):
        block(k,(0,y-.336,3.32),(13.56,.697,6.51),CEDAR,bevel=.093,uv=WOOD)
        trim(k,(0,y-.41,6.56),(13.76,.43,.37),DEEP,ENAMEL)
        trim(k,(0,y-.191,6.681),(13.88,.148,.34),BRASS)
        if j==4:
            continue
        h = heights[j+1]-y-.51
        wall.lamp((x,y+h-.1,4),8.53,1.27,"ffaf64")
        for ii in (-1,1):
            tint = mix(WALNUT,"df8c54",[.12,.12,.94,.94])
            pane(k,ii*2.94,y+h*.5,.68,5.66,h,tint)
            block(k,(ii*2.91,y+h-.38,4),(2.189,.258,1.01),IVORY,uv=(0,.64))
        block(k,(0,y+h*.5,.79),(.337,h,.41),BRONZE)
    # A carved fan and a brass star sit above the highest shelf.
    arc(k,(0,20.39,.94),6.08,.497,0,math.pi,BRONZE,22)
    arc(k,(0,20.37,1.21),5.61,.124,0,math.pi,GOLD,22)
    for j in range(-3,4):
        a = j*math.pi/8
        block(k,(2.81*math.sin(a),20.39+2.81*math.cos(a),1.06),
              (.157,5.54,.23),HONEY,turn(roll=-a))
    drum(k,(0,21.94,1.66),2.19,1.08,TEAL,18,FRONT,ENAMEL,.27)
    sunstar(k,(0,21.94,2.25),1.81,GILT)
    for s in (-1,1):
        for y in heights:
            orb(k,(6.388*s,y-.327,6.798),(.294,.294,.225),GOLD,7,3,uv=METAL)
    def toy(piece, x, level, scale, yaw=0, z=3.82):
        k.merge(piece,turn(yaw)*scale,(x,heights[level],z))
    if side<0:
        toy(sentry(TEAL),-3.71,0,1.391,-.14)
        toy(sentry(RED),-.01,0,1.394)
        toy(sentry(TEAL),3.71,0,1.391,.14)
        toy(friend(CREAM,True),-2.83,1,1.706,-.16)
        toy(friend(HONEY),2.31,1,1.93,.21)
        toy(gift(CHERRY),3.146,2,2.24,.114)
        toy(gift(TEAL),-.573,2,1.32,-.19)
        cube(k,(-3.83,heights[2],4.46),2.78,RED,-.12)
        cube(k,(-3.24,heights[2]+2.75,4.34),1.934,DEEP,.23)
        toy(horse(IVORY,CHERRY),.38,3,1.58,.29)
    else:
        toy(friend(HONEY),-3.24,0,1.96,.27)
        toy(gift(TEAL),2.59,0,2.17,-.16)
        toy(horse(CEDAR,PLUM,TEAL),0,1,1.53,.13)
        toy(friend("bc734b"),-2.77,2,2.17,-.294)
        toy(sentry(RED),2.84,2,1.57,-.184)
        toy(friend("80baa9",True,CHERRY),2.76,3,1.67,.17)
        cube(k,(-4.21,heights[3],3.79),2.41,CHERRY,-.23)
        cube(k,(-1.59,heights[3],4.61),2.447,DEEP,.059)
        cube(k,(-2.48,heights[3]+2.389,4.22),2.61,ROSE,-.049)
    wall.add(k,"shelves",(x,0,0))


def balloon():
    k = Kit()
    # Eight padded gores, each slightly convex between the seams.
    radius = np.array([.32,1.67,3.38,4.12,4.39,4.29,3.79,2.22,.74,.0])
    y = np.array([-13.67,-12.19,-10.18,-8.36,-6.62,-5.49,-3.69,-2.47,-1.96,-1.86])
    for j in range(8):
        u = np.linspace(0,1,7)
        a = (u+j)*TAU/8
        p = np.sin(math.pi*u)
        r = radius[:,None]*(.952+.066*p)
        pts = np.stack([r*np.cos(a),r*0+y[:,None],r*np.sin(a)],-1)
        tint = [RED,IVORY,TEAL,IVORY][j%4]
        c = mix(tint,MAHOGANY,.274*(1-p)+np.linspace(.16,0,len(y))[:,None])
        sheet(k,pts,c)
        cord(k,pts[:,0],.073,HONEY,4,False)
        # The scalloped braid follows the curvature of each padded gore.
        waist = -6.08-1.786*p
        r = np.interp(waist,y,radius)*(.952+.066*p)+.091
        hem = np.stack([r*np.cos(a),waist,r*np.sin(a)],-1)
        cord(k,hem,.131,GOLD,6,False,METAL)
        cord(k,hem+[0,.34,0],.047,CREAM,4,False)
        orb(k,hem[0],(.286,.367,.286),GILT,7,4,uv=METAL)
        orb(k,hem[0]-[0,.511,0],(.129,.314,.129),GOLD,6,3,uv=METAL)
        if tint==TEAL:
            badge = Kit()
            sunstar(badge,(0,0,0),.829,GILT)
            k.merge(badge,turn(math.pi/2-a[3],-.274),
                    (4.207*math.cos(a[3]),-4.649,4.207*math.sin(a[3])))
    # A pair of gold hoops ties the load to the envelope.
    for height,r in [(-2.16,1.383),(-12.27,1.742)]:
        hoop(k,(0,height,0),r,.182,GOLD,18,sides=6,uv=METAL)
    drum(k,(0,-1.016,0),.139,2.37,GOLD,7,uv=METAL)
    for x,z in [(-1.29,1.29),(1.29,1.29),(1.29,-1.29),(-1.29,-1.29)]:
        cord(k,[(1.713*x,-10.124,1.713*z),(.762*x,-14.48,.762*z),(x,-18.671,z)],
             .092,COPPER,5,False)
    drum(k,(0,-14.041,0),.671,1.263,BRONZE,9,uv=METAL)
    orb(k,(0,-14.53,0),(.54,.673,.54),GILT,8,4,uv=(0,.76))
    # Woven parcel basket. A little pair of ears breaks its silhouette.
    spin(k,(0,-19.981,0),[(0,-1.29),(1.34,-1.28),(1.71,.16),(1.89,1.32),
                           (1.61,1.32),(1.38,-.29),(0,-.34)],
         [MAHOGANY,BRONZE,HONEY,CREAM,HONEY,WALNUT,WALNUT],12)
    for h,r in [(-21.06,1.37),(-20.12,1.66),(-18.717,1.88)]:
        hoop(k,(0,h,0),r,.136,RED,12,sides=5)
    for j in range(12):
        angle = j*TAU/12
        x,z = math.cos(angle), math.sin(angle)
        cord(k,[(1.39*x,-21.09,1.39*z),(1.737*x,-19.847,1.737*z),
                (1.893*x,-18.73,1.893*z)],.064,BRONZE,4,False)
    k.merge(friend(CREAM,True,TEAL),turn(-.16)*1.383,(0,-20.04,.12))
    return k


def midnight(k):
    """A crescent and two layers of painted, scallop-edged clouds."""
    t = np.linspace(0,1,19)
    a = math.radians(55)
    b = a+t*(TAU-2*a)
    outer = np.stack([np.cos(b),np.sin(b),t*0],-1)
    rim = np.cos(a)-.93*np.sin(math.pi*t)
    inner = np.stack([rim,np.sin(a)*np.cos(math.pi*t),t*0],-1)
    moon = np.stack([outer,inner],1)*1.31 @ turn(roll=-.481).T
    sheet(k,moon+[-3.62,20.84,2.13],GILT,(0,.31))
    for j,(x,y) in enumerate([(-4.79,18.62),(-1.53,22.13),(1.94,21.78),
                              (3.87,20.17),(4.92,16.21),(-5.21,14.22),
                              (4.68,10.53),(-3.81,8.16),(-2.67,10.23),(2.81,6.71)]):
        sunstar(k,(x,y,2.14),.211 if j%2 else .318,CREAM,4,.326,(0,.31))
    x = np.linspace(-6.021,6.021,53)
    for row,shade in enumerate(("45446b","294363")):
        heights = np.full_like(x,-1.94)
        for c,y,r in [(-5.43,3.19,2.21),(-3.31,2.23,1.59),(-.56,1.38,2.32),
                      (2.07,2.61,1.71),(4.41,3.64,1.82),(5.79,4.89,1.46)]:
            h = r*r-(x-c)**2
            heights = np.maximum(heights,np.where(h>0,y+np.sqrt(np.maximum(0,h)),-1.8))
        if row:
            heights = heights[::-1]-1.34
        xx = np.broadcast_to(x,(3,len(x)))
        yy = np.stack([x*0-2.12,heights-.183,heights])
        pts = np.stack([xx,yy,xx*0+2.077+.051*row],-1)
        sheet(k,pts,[INK,shade,"73607b"],reverse=True)


def dispatch(wall):
    k = Kit()
    casing(k,6.741,20.831,-2.36)
    midnight(k)
    plinth(k,0,12.34)
    for side in (-1,1):
        pipe(k,[(side*4.66,-3.88,5.32),(side*4.66,.89,5.32),(side*4.66,1.91,1.27)],
             .51,COPPER)
        tube = np.array([side*4.66,-.88,5.33])
        drum(k,tube,.607,1.41,GILT,9,uv=(0,.41))
        for s in (-1,1):
            drum(k,tube+[0,s*.686,0],.719,.294,BRONZE,10,uv=METAL,bevel=.043)
        for a in np.arange(5)*TAU/5:
            drum(k,tube+[.603*math.cos(a),0,.603*math.sin(a)],.067,1.29,BRASS,5)
    drum(k,(0,23.797,5.28),.29,7.98,BRONZE,9,FRONT,METAL)
    drum(k,(0,23.797,9.01),.713,.42,GILT,10,FRONT,METAL)
    wall.add(k,at=(19,0,0))
    wall.moving(balloon(),"balloon",(19,23.797,8.11),amplitude=.079,period=7.14)
    wall.lamp((19,6.66,8.84),12.93,.876,"ffb460")


def build(hall):
    cubbies(hall.south,-36,-1)
    cubbies(hall.south,36,1)
    dispatch(hall.west)
