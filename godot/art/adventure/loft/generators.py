"""The power wall. A geared escapement, boiler, brass organ and a pair of spindles."""
import math

import numpy as np

from wheels import train
from workshop import (BRASS, BRONZE, CHERRY, COPPER, CREAM, DEEP, ENAMEL, FRONT, GILT, GOLD,
                      HONEY, INK, IRON, IVORY, Kit, MAHOGANY, METAL, MIDNIGHT, MINT, PETROL, RED,
                      ROSE, TAU, TEAL, WALNUT, WOOD, arch, archivolt, block, cord, drum, face,
                      hoop, mix, orb, pane, pipe, plaque, rim, spin, sunstar, tones, trim, turn)


def gauge():
    k = Kit()
    drum(k,(0,0,0),1.68,.391,IRON,18,FRONT,ENAMEL)
    rim(k,(0,0,.19),1.6,.249,.33,BRASS,18)
    drum(k,(0,0,.248),1.34,.142,IVORY,18,FRONT,(0,.17))
    for angle in np.linspace(-.24,math.pi+.24,11):
        tick = [1.09*math.cos(angle),1.09*math.sin(angle),.346]
        ink = CHERRY if angle<.71 else INK
        block(k,tick,(.257,.096,.067),ink,turn(roll=angle))
    for x in (-.641,.641):
        drum(k,(x,-.628,.34),.071,.083,BRONZE,7,FRONT,METAL)
    drum(k,(0,0,.461),.212,.217,BRONZE,9,FRONT,METAL)
    drum(k,(0,0,.583),.116,.074,GOLD,9,FRONT,METAL)
    return k


def needle(wall,name,at,scale,angle,amplitude,period):
    face = Kit()
    xy = [(-.341,-.097),(.593,-.089),(1.129,0),(.596,.089),(-.341,.097)]
    plaque(face,xy,(0,0,0),.084,CHERRY,MAHOGANY,ENAMEL)
    pivot = np.add(at,[0,0,.433*scale])
    wall.moving(face,name,pivot,turn(roll=angle)*scale,
                amplitude=amplitude,period=period)


def casing(k,r,h,y,depth=3.66):
    arch(k,(0,y,1.26),r+.27,h,MAHOGANY)
    arch(k,(0,y,1.98),r-.72,h,INK)
    archivolt(k,(0,y,1.27),r,h,.821,depth,TEAL,24,ENAMEL)
    archivolt(k,(0,y,1.31+depth),r-.08,h,.207,.216,BRASS,24,METAL)
    archivolt(k,(0,y,1.31+depth),r-.68,h,.17,.11,MINT,24,ENAMEL)
    for a in np.linspace(.11,math.pi-.11,11):
        p = ((r-.481)*math.cos(a),y+h+(r-.481)*math.sin(a),depth+1.43)
        drum(k,p,.108,.147,GILT,6,FRONT,METAL)


def plinth(k,x,width,y=-7.51,z=4.21):
    """Rolled edges around the blue castings. The lowest foot meets the rail deck."""
    block(k,(x,y+1.92,z),(width,3.92,6.33),PETROL,bevel=.41,uv=ENAMEL)
    for h,w,d,shade in [(.31,.61,6.77,IRON),(.72,.19,6.65,BRASS),
                         (3.64,.21,6.6,GOLD),(3.97,.53,6.68,TEAL)]:
        block(k,(x,y+h,z),(width+.26,w,d),shade,bevel=.076,uv=ENAMEL)
    for side in (-1,1):
        x0 = x+side*width*.359
        pane(k,x0,y+2.07,z+3.185,width*.174,1.98,DEEP)
        for j in range(4):
            pane(k,x0,y+1.58+j*.331,z+3.218,width*.126,.171,INK)
    pane(k,x,y+2.1,z+3.211,width*.329,1.927,BRONZE)
    pane(k,x,y+2.1,z+3.231,width*.296,1.739,MIDNIGHT)
    for j in (-1,0,1):
        drum(k,(x+j*width*.091,y+2.1,z+3.28),.32,.194,
             GILT if j==0 else RED,8,FRONT,(0,.49 if j==0 else .08))


def escapement(wall):
    k = Kit()
    casing(k,9.95,20.86,-3.98,4.26)
    plinth(k,0,19.93)
    # The gear train is backed by an arched cage of brass flues.
    for j in range(-4,5):
        h = 21.57-.284*j*j
        x = j*1.924
        pipe(k,[(x,-3.39,3.1),(x,h,3.1),(x,h,.79)],.39,COPPER,n=7)
    for side in (-1,1):
        path = [(side*9.73,2.25,3.17),(side*10.41,2.25,5.75),
                (side*10.41,16.26,5.75),(side*9.4,17.21,3.14)]
        pipe(k,path,.39,BRASS)
    k.merge(gauge(),np.eye(3)*1.437,(0,-1.06,7.44))
    needle(wall,"pressure",(0,-1.06,7.44),1.437,.819,.489,2.746)
    for x in (-5.71,5.71):
        block(k,(x,-1.34,5.86),(4.42,4.09,2.75),DEEP,bevel=.45,uv=ENAMEL)
        for i in (-1,0,1):
            pane(k,x,-1.36+i*.712,7.26,3,.329,INK)
            pane(k,x,-1.36+i*.712,7.28,2.69,.137,ROSE,(0,.29))
    wall.add(k,"dynamo")
    train(wall,"drive",(-2.23,8.15,8.34),.409,.273,
          [(32,0,BRASS),(18,.86,GOLD),(13,2.28,COPPER)],2.71)
    wall.lamp((-6.45,15.4,10.8),15.5,.49)
    wall.lamp((1,-1.01,9.48),8.16,.41)


def boiler(wall):
    k = Kit()
    plinth(k,0,11.99)
    spin(k,(0,0,4.97),[(3.21,-3.94),(4.16,-3.18),(4.62,-2.36),(4.72,.49),
                        (4.62,5.82),(4.56,9.86),(4.51,11.67),(4.23,12.16),
                        (3.61,12.95),(2.41,13.38),(1.54,13.57),(0,13.57)],
         [IRON,DEEP,PETROL,DEEP,TEAL,PETROL,BRONZE,BRASS,TEAL,MINT,GOLD,DEEP],
         20,uv=ENAMEL)
    for y,r in [(-1.74,4.72),(2.09,4.81),(9.9,4.74),(11.47,4.61)]:
        drum(k,(0,y,4.96),r,.421,BRASS,20,uv=METAL)
        for a in np.linspace(-1.45,1.45,11):
            x,z = r*math.sin(a),4.96+r*math.cos(a)
            orb(k,(x,y,z),(.177,)*3,GILT,5,3,uv=METAL)
    k.merge(gauge(),np.eye(3)*1.52,(0,6.1,9.43))
    needle(wall,"steam",(-35,6.1,9.43),1.52,1.681,.328,4.291)
    # A striped stack disappears into the ridge above the upper gallery.
    for j in range(8):
        r = 1.67-j*.057
        drum(k,(0,14.21+j*1.41,4.94),r,1.461,RED if j%2==0 else CREAM,13,uv=WOOD)
    pipe(k,[(0,24.21,4.94),(0,26.2,4.94),(0,26.2,.37)],1.16,BRONZE,n=10)
    for s in (-1,1):
        x = s*5.67
        path = [(3.82*s,.42,6.01),(x,.42,6.01),(x,11.73,6.01),(x,16.6,4.41),(.91*s,16.6,4.41)]
        pipe(k,path,.43)
        for y in (3.47,9.53):
            drum(k,(x,y,6.01),.64,.5,GOLD,8,uv=METAL)
        # A glowing level tube between two caps.
        x = s*3.18
        drum(k,(x,5.97,8.68),.21,6.71,IVORY,7,uv=(0,.49))
        for y in (2.51,9.31):
            drum(k,(x,y,8.62),.482,.689,COPPER,8,uv=METAL)
    return k


def organ():
    k = Kit()
    plinth(k,0,12.34)
    for j in range(-3,4):
        x = j*1.79
        top = 24.44-3.41*abs(j)
        spin(k,(x,0,3.63),[(.69,-3.56),(.714,4.52),(.73,top-1.61),(.97,top-.39),
                           (.97,top-.14),(.81,top-.08),(.678,top-.42),(.46,top-1.97),(0,top-2.1)],
             [COPPER,BRASS,GOLD,BRONZE,GILT,BRASS,BRONZE,MAHOGANY,INK],
             10,uv=METAL)
        for y in (4.51,top-1.83):
            drum(k,(x,y,3.63),.811,.371,COPPER,10,uv=METAL)
        arch(k,(x,top-4.42,4.39),.413,1.388,MAHOGANY,n=7)
        pane(k,x,top-4.34,4.41,.923,.217,GILT,METAL)
    for y in (-2.66,2.01,9.13):
        block(k,(0,y,4.33),(13.31,.53,.77),DEEP,bevel=.15,uv=ENAMEL)
    for j in range(-2,3):
        h = 4.76+abs(j)*2.07
        x = j*2.27
        pipe(k,[(x,-3.41,6.1),(x,h,6.1),(x,h,2.98)],.51,n=7)
        drum(k,(x,1.74,6.11),.725,.48,BRASS,8,uv=METAL)
    # Two octaves on an angled console in front of the brass pipes.
    keys = Kit()
    block(keys,(0,0,-.044),(10.72,1.84,.68),WALNUT,bevel=.16)
    for j in range(14):
        x = (j-6.5)*.689
        block(keys,(x,.019,.381),(.641,1.398,.231),IVORY,bevel=.057,uv=ENAMEL)
        if j%7 not in (2,6):
            block(keys,(x+.346,.343,.596),(.347,.891,.249),INK,bevel=.048,uv=ENAMEL)
    for sign in (-1,1):
        block(keys,(sign*5.164,0,.196),(.42,1.98,.92),DEEP,bevel=.113,uv=ENAMEL)
        trim(keys,(0,.853*sign,.34),(10.21,.129,.184))
    k.merge(keys,turn(pitch=-.461),(0,-2.347,7.638))
    return k


def bobbin(paint):
    k = Kit()
    drum(k,(0,1.99,0),1.99,11.14,paint,14)
    for y in np.linspace(-2.94,6.96,16):
        spin(k,(0,y,0),[(1.99,-.35),(2.044,-.066),(2.03,.21),(1.98,.39)],
             tones(mix(paint,INK,.36),paint,mix(paint,GOLD,.064),paint),12)
    # The wooden flanges are slightly larger than the thread.
    for y in (-3.13,7.23):
        drum(k,(0,y,0),2.33,.749,HONEY,14,uv=WOOD,bevel=.15)
        drum(k,(0,y-.111,0),2.39,.193,BRASS,14,uv=METAL)
    drum(k,(0,9.51,0),.597,4.15,BRONZE,9,uv=METAL)
    return k


def loom(wall):
    k = Kit()
    casing(k,6.63,19.9,-2.83)
    plinth(k,0,12.26)
    for side in (-1,1):
        x = side*2.96
        k.merge(bobbin(CHERRY if side<0 else TEAL),at=(x,0,5.22))
        pipe(k,[(x,10.64,5.22),(x,11.71,5.22),(x,11.71,.651)],.459,BRASS)
        hoop(k,(x,15.22,4.71),1.02,.207,GOLD,12,FRONT,5,METAL)
        drum(k,(x,17.53,4.71),.19,2.62,COPPER,8,uv=METAL)
        cord(k,[(x-1.63*side,4.23,6.21),(x+.16*side,15.36,4.76),
                (x+.23*side,16.14,4.72),(.43*side,20.69,3.68)],.128,
             ROSE if side<0 else CREAM,5,False)
    drum(k,(0,20.89,3.32),2.135,2.32,BRONZE,12,FRONT,METAL)
    rim(k,(0,20.89,4.33),2.28,.43,.66,BRASS,16)
    drum(k,(0,20.89,4.53),1.79,.3,DEEP,16,FRONT,ENAMEL)
    rimmed = Kit()
    sunstar(rimmed,(0,0,0),1.32,CREAM)
    for j in range(10):
        a = j*TAU/10
        x,y = 1.539*math.cos(a),1.539*math.sin(a)
        drum(rimmed,(x,y,0),.123,.163,GILT,6,FRONT,METAL)
    wall.moving(rimmed,"winder",(-19,20.89,4.771),speed=-.411)
    return k


def build(hall):
    escapement(hall.east)
    for x,model in ((-35,boiler(hall.east)),(35,organ())):
        hall.east.add(model,at=(x,0,0))
        hall.east.lamp((x,10.46,13.72),17.3,.63)
    hall.west.add(loom(hall.west),at=(-19,0,0))
    hall.west.lamp((-19,11.42,11.68),15.8,.59)
