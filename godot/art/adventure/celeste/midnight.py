"""The pocket-watch terminus. The toy express runs on its own circular viaduct."""
import math
import sys

import numpy as np

from embroidery import cushion, dome, pendant, ports, star
from silks import (BLACKBERRY, BRASS, BRONZE, CARAMEL, CHINA, DEEP, FRONT, GILT, GLOW, GOLD,
                   HERE, HONEY, INDIGO, INK, JADE, Kit, LIGHT, LILAC, METAL, NAVY, OUT, PATINA,
                   PEARL, PLUM, RUBY, SATIN, TAU, TEAL, UP, WALNUT, WISTERIA, ZERO, block, cord,
                   drum, hoop, joist, mix, orb, pane, plaque, polar, ring, spin, sunstar, turn)

# The train that leaves the factory finally makes it through to the palace.
sys.path.insert(0,str(HERE.parent/"loft"))
from railway import GAUGE, RADIUS, Y, carrier, engine, span
sys.path.pop(0)


CLOCK = (0,2.461,9.812)


def viaduct(k):
    # Hollow lip, inset brass railheads and arched glazing in the trestles.
    r = RADIUS
    spin(k,(0,Y,0),[(r+2.118,-2.217),(r+2.394,-1.791),(r+2.503,-1.313),
                     (r+2.431,-.766),(r+2.279,-.457),(r-2.047,-.457),
                     (r-2.266,-.861),(r-2.241,-2.217),(r+2.118,-2.217)],
         [BRONZE,JADE,PATINA,BRASS,GOLD,WALNUT,BRASS,INDIGO,BRONZE],80,uv=CHINA)
    for sign in (-1,1):
        rr = r+GAUGE*sign
        spin(k,(0,Y,0),[(rr+.154,-.526),(rr+.151,0),(rr-.157,0),(rr-.146,-.526)],
             [BRONZE,HONEY,GILT,BRONZE],96,uv=METAL)
    row = Kit()
    for sign in (-1,1):
        joist(row,(0,-6.731,0),(4.417*sign,-1.764,-.351),.621,2.64,JADE)
    spin(row,ZERO,[(1.21,-11.91),(1.34,-10.28),(1.069,-9.662),
                   (.729,-3.196),(.978,-2.943),(1.296,-2.683),(1.51,-1.814)],
         [INDIGO,GOLD,BRASS,JADE,TEAL,GOLD,BRASS],8,(1,1,1.46),uv=SATIN)
    pendant(row,(0,-2.141,2.166),.687,GLOW,.671)
    for j in range(16):
        a = j*TAU/16
        k.merge(row,turn(a),span(a))
    for j in range(60):
        a = j*TAU/60
        block(k,span(a)+[0,-.429,0],(.767,.247,4.013),CARAMEL,turn(a))


def express():
    train = Kit()
    a = .436
    prev = previous = None
    for i,(car,length) in enumerate([(engine(),7.23),(carrier(6.09,0),6.09),
                                     (carrier(5.78,1),5.78),(carrier(5.91,2),5.91)]):
        if i:
            a -= (.5*prev+.5*length+.788)/RADIUS
        inset = .069 if i==0 else RADIUS-math.sqrt(RADIUS**2-(length*.31)**2)
        right = turn(a)
        p = span(a)-right[:,2]*inset
        # On the outdoor ring this coach faces the public instead of the workshop.
        train.merge(car,turn(a+math.pi) if i==1 else right,p)
        if previous is not None:
            joist(train,previous,p+right @ [length*.48,1.297,0],.364,.496,BRONZE)
        previous = p+right @ [-length*.48,1.297,0]
        prev = length
    # Puffs of wool are fixed to this model locomotive, as in a wind-up toy.
    a = .436
    angle = turn(a)
    stack = span(a)-angle[:,2]*.069
    for j,(x,y,z,r) in enumerate([(2.13,6.263,0,.409),(1.527,6.906,.024,.586),
                                  (.824,7.231,-.103,.68),(-.047,7.646,.084,.859),
                                  (-1.093,7.746,.357,.439),(-1.831,8.061,.297,.244)]):
        orb(train,stack+angle @ [x,y,z],(r*1.187,r,r),mix(PEARL,LILAC,.21+.107*j),
            8,4,uv=(.076,.328))
    return train


def dial(k):
    """Sapphire face with a compass rose behind two independently turning hands."""
    spin(k,ZERO,[(0,-3.124),(8.27,-2.473),(9.183,-1.934),(9.406,-1.277),
                 (9.463,-.571),(9.213,.334),(8.889,.573),(8.415,.61),
                 (8.157,.439),(8.074,.081),(7.989,.018),(0,.018)],
         [NAVY,BLACKBERRY,BRONZE,HONEY,GOLD,GILT,BRASS,HONEY,GILT,BRASS,NAVY,INDIGO],
         48,basis=FRONT,uv=METAL)
    spin(k,ZERO,[(8.107,.096),(7.657,.155),(6.576,.184),(5.879,.211),
                 (3.462,.242),(0,.264)],
         [INK,DEEP,NAVY,INDIGO,JADE,PATINA],48,basis=FRONT,uv=(.427,.221))
    ring(k,(0,0,.254),6.226,.117,.096,BRASS,42)
    ring(k,(0,0,.606),8.915,.316,.176,BRONZE,48)
    # A sewn star-chart compass, a sapphire and twelve glints of ivory.
    for j,a in enumerate(np.arange(12)*TAU/12):
        key = Kit()
        if j%3==0:
            star(key,(0,7.068,.431),.876,LIGHT,4,(0,.536))
        else:
            plaque(key,[(0,6.463),(.311,7.133),(0,7.646),(-.311,7.133)],
                   (0,0,.364),.146,GOLD,BRASS,(.411,.363))
        k.merge(key,turn(roll=-a))
        t = a+TAU/24
        orb(k,(7.471*math.sin(t),7.471*math.cos(t),.348),(.121,.119,.079),
            PEARL,6,3,uv=(.554,.348))
    dial_star = Kit()
    sunstar(dial_star,ZERO,5.826,PATINA,8,.244,(.547,.119))
    k.merge(dial_star,np.diag([1,1,.218]),(0,0,.299))
    # The pendant crown and the bow above it identify the railway pocket watch.
    spin(k,(0,9.204,-.691),[(.935,-.441),(.899,.189),(1.721,.729),(1.954,1.11),
                           (1.849,2.263),(1.363,2.616),(.786,2.616),(.672,2.823),(0,2.91)],
         [BRONZE,GOLD,BRASS,GOLD,HONEY,GOLD,BRONZE,GILT,BRASS],20,uv=METAL)
    for i in range(12):
        a = i*TAU/12
        drum(k,polar(a,1.897,10.913)-[0,0,.691],.141,.934,BRASS,6,uv=METAL)
    hoop(k,(0,13.968,-.694),3.106,.554,GOLD,24,FRONT,8,(.891,.141))
    drum(k,(0,15.786,-.627),.093,2.461,BRASS,6,uv=METAL)
    star(k,(0,13.998,-.438),1.279,GILT,5,(0,.601))
    # Raised centre stone hides the turning sleeves, leaving a little daylight.
    drum(k,(0,0,1.816),.855,.214,HONEY,16,FRONT,METAL)
    orb(k,(0,0,1.938),(.548,.548,.363),RUBY,12,6,uv=(.612,.284))


def hand(length, broad=False):
    k = Kit()
    r = .521 if broad else .367
    plaque(k,[(-r,-1.376),(r,-1.376),(r*.637,length*.793),(-r*.637,length*.793)],
           ZERO,.181,BRASS,BRONZE,METAL)
    plaque(k,[(0,length*.403),(1.89*r,length*.716),(0,length),(-1.89*r,length*.716)],
           ZERO,.237,GILT,HONEY,(.811,.273))
    ring(k,(0,-1.113,0),r*1.593,r*.624,.213,GOLD,14)
    pane(k,0,length*.261,.101,r*.719,length*.581,GOLD,(.654,.306))
    return k


def station(k):
    spin(k,ZERO,[(17.47,-26.89),(17.91,-25.33),(16.812,-23.16),(16.51,-16.61),
                 (17.76,-14.32),(17.389,-13.56),(16.456,-12.76),(10.996,-10.634),
                 (6.63,-9.44),(0,-9.44)],
         [BLACKBERRY,BRASS,INDIGO,NAVY,JADE,BRASS,GOLD,INDIGO,WISTERIA,INDIGO],32,uv=CHINA)
    ports(k,(0,-22.656,0),16.92,np.linspace(-1.53,1.53,13),1.626,6.66)
    for j in range(13):
        a = (j-6)*.31
        drum(k,polar(a,16.562,-19.263),.361,10.218,JADE,7,uv=CHINA)
    spin(k,(0,-12.91,0),[(11.29,0),(11.17,.717),(10.947,1.858),(9.379,2.279),
                          (8.867,2.826),(7.992,6.76),(6.23,9.67),(0,9.67)],
         [NAVY,INDIGO,GOLD,BRASS,INDIGO,JADE,DEEP,BLACKBERRY],20,uv=CHINA)
    for y,r in [(-10.714,10.664),(-9.882,8.813),(-6.758,8.12)]:
        drum(k,(0,y,0),r,.337,GOLD,22,uv=METAL)
    for a in np.linspace(-1.759,1.759,13):
        joist(k,polar(a,10.352,-11.361),polar(a,7.091,-5.173),.393,.61,BRASS)
    for j in range(14):
        a = j*TAU/14
        drum(k,polar(a,15.319,-13.014),.337,.467,GILT,6,uv=(.533,.259))
    # Arched windows on the side turrets carry the station's warm light.
    for side in (-1,1):
        p = np.array([side*13.846,-14.842,-1.041])
        spin(k,p,[(3.927,0),(3.426,1.832),(3.286,9.733),(3.657,10.561),
                  (3.847,10.889),(3.569,11.264),(0,11.264)],
             [INDIGO,NAVY,INDIGO,BRASS,HONEY,BRASS,PLUM],14)
        ports(k,p+[0,3.171,0],3.447,np.linspace(-1.131,1.131,5),1.052,5.923)
        dome(k,p+[0,11.019,0],3.573,5.693,JADE,flutes=6,silhouette="round")
        star(k,p+[0,17.588,.52],1.083,GILT,4,(0,.487))
        # A lanyard strung from the crown back to each platform.
        path = np.array([[1.962,14.683,9.397],[2.711,14.376,9.374],
                         [5.321,13.637,8.716],[7.649,12.507,7.431],
                         [9.731,10.764,5.82],[11.437,8.389,3.742],
                         [12.794,5.856,.997],[13.414,2.431,-.311]])
        path[:,0] *= side
        cord(k,path,.298,GOLD,6,False,(.854,.127))
        for pos in path[2:-1]:
            orb(k,pos,(.46,.461,.423),GILT,7,4,uv=(.784,.241))


def build(sky):
    site = sky.site("terminus",86.31,116)
    k = Kit()
    cushion(k,(0,-26.437,0),32.08,31.39,8.141,INDIGO,BRASS,19)
    viaduct(k)
    station(k)
    plate = Kit()
    dial(plate)
    k.merge(plate,at=CLOCK)
    site.add(k)
    site.light((0,-7.413,8.43),12.48,.791,TEAL)
    site.light((0,2.382,15.711),17.19,.796,"ffddaa")
    for side in (-1,1):
        site.light((side*11.726,-12.179,6.478),9.73,.68)
    # At the neutral pose the hands indicate ten past ten.
    site.moving("watch_hour",hand(4.956,True),np.add(CLOCK,[0,0,1.011]),
                OUT,turn(roll=11*TAU/72),speed=-TAU/720)
    site.moving("watch_minute",hand(6.527),np.add(CLOCK,[0,0,1.431]),
                OUT,turn(roll=-TAU/6),speed=-TAU/60)
    site.moving("mail_train",express(),(0,.031,0),UP,speed=.199)
