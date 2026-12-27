"""The Royal Music Box. A working carousel under the King's paw seal."""
import math

import numpy as np

import exhibits
from playthings import horse
from wheels import gear
from workshop import (BRASS, BRONZE, CEDAR, CHERRY, CREAM, DEEP, ENAMEL, FRONT, GILT, GOLD,
                      HONEY, INK, IRON, IVORY, Kit, METAL, MIDNIGHT, MILK, MINT, PETROL, PLUM,
                      RED, TAU, TEAL, UP, WALNUT, WOOD, archivolt, block, cord, drum, joist, mix,
                      orb, plaque, rim, ring, sheet, spin, sunstar, turn)


CENTER = 7.14


def tent(k):
    # The scallops are folded pieces of fabric, with gold braid at every seam.
    for j in range(16):
        a = (j+np.linspace(0,1,5))*TAU/16
        pleat = np.sin(np.linspace(0,math.pi,5))
        r = np.array([6.08,5.87,4.56,2.84,1.09,.47])[:,None]
        y = np.array([4.79,5.12,5.49,6.34,7.84,8.96])[:,None]
        d = r+.13*pleat
        v = np.stack([d*np.cos(a),y+.121*pleat,d*np.sin(a)],-1)
        tint = CHERRY if j%2==0 else IVORY
        shade = mix(tint,WALNUT,(1-pleat)*.27)
        sheet(k,v,shade[None,:,:],WOOD)
        cord(k,v[:,0],.065,GOLD,4,False,METAL)
        hem = v[0].copy()
        hem[:,1] -= .413+.659*pleat
        sheet(k,np.stack([hem,v[0]]),tint,WOOD,back=True)
        cord(k,hem,.062,BRASS,4,False,METAL)
        p = hem[0]+[0,-.091,0]
        orb(k,p,(.186,.219,.186),MILK,7,4,uv=(0,.71))
    # Dark underside and spokes of the canopy.
    drum(k,(0,4.49,0),5.83,.36,PLUM,24)
    for j in range(8):
        angle = j*TAU/8
        block(k,(0,4.334,0),(11.21,.257,.182),BRASS,turn(angle*.5),uv=METAL)
    drum(k,(0,8.51,0),1.22,.74,TEAL,16,uv=ENAMEL,bevel=.17)
    orb(k,(0,9.54,0),(.82,.962,.82),GOLD,12,6,uv=METAL)


def carousel():
    k = Kit()
    spin(k,(0,0,0),[(0,-6.76),(5.04,-6.76),(6.23,-6.21),(6.33,-5.88),
                    (6.21,-5.66),(6.16,-4.84),(6.25,-4.68),(6.12,-4.41),(0,-4.41)],
         [IRON,DEEP,TEAL,BRASS,GILT,CHERRY,GOLD,HONEY,CEDAR],40,uv=ENAMEL)
    for i in range(24):
        a = i*TAU/24
        orb(k,(6.18*math.sin(a),-5.27,6.18*math.cos(a)),(.183,)*3,GILT,6,3,uv=(0,.51))
    spin(k,(0,0,0),[(2.41,-4.82),(2.19,-3.86),(1.93,-3.46),(1.63,-2.88),
                    (1.43,1.91),(1.49,2.99),(1.88,3.88),(2.81,4.45)],
         [BRONZE,BRASS,TEAL,GOLD,PETROL,TEAL,GILT,GOLD],14,uv=ENAMEL)
    # Polished ribbon twists up the central column between the runners.
    t,u = np.meshgrid(np.linspace(0,1,21),[0,.072,.241,.387,.487,.558])
    y = -2.89+t*5.89
    r = 1.483+np.interp(y,[-2.89,1.91,3],[.202,0,.06])
    for j in range(4):
        a = j*TAU/4+t*2.407+u
        pts = np.stack([r*np.cos(a),y,r*np.sin(a)],-1)
        sheet(k,pts,[GOLD,IVORY,CREAM,TEAL,TEAL,DEEP],ENAMEL,reverse=True)
    for y,r in [(-2.91,1.87),(2.96,1.74)]:
        drum(k,(0,y,0),r,.361,GOLD,16,uv=METAL,bevel=.113)
    for j,inks in enumerate([(IVORY,CHERRY,TEAL),("b97d50",INK,RED),("99c8bd",MIDNIGHT,PLUM),
                             (CREAM,CEDAR,PETROL),("a16444",WALNUT,MINT)]):
        a = j*TAU/5
        x,z = 4.45*math.sin(a),4.45*math.cos(a)
        drum(k,(x,-.16,z),.128,9.17,BRASS,8,uv=METAL)
        for y in (-4.17,4.11):
            drum(k,(x,y,z),.33,.516,GOLD,8,uv=METAL,bevel=.1)
        k.merge(horse(*inks),turn(a,.02,.094*math.cos(2*a))*1.093,
                (x,-3.16+.673*math.sin(2*a),z))
    tent(k)
    return k


def medal():
    """The six turquoise gems, with the same paw seal as the King's mantle."""
    k = Kit()
    k.merge(gear(22,.548,BRASS),at=(0,0,-.161))
    drum(k,(0,0,0),5.11,1.261,PETROL,32,FRONT,ENAMEL,.453)
    rim(k,(0,0,.63),5.07,.494,.371,GOLD,32)
    drum(k,(0,0,.653),4.58,.251,PLUM,32,FRONT,WOOD)
    for i in range(6):
        a = i*TAU/6
        x,y = 3.716*math.cos(a),3.716*math.sin(a)
        orb(k,(x,y,.84),(.523,.718,.431),TEAL,8,4,turn(roll=a),ENAMEL)
        for b in [a+.21,a-.21]:
            orb(k,(3.799*math.cos(b),3.799*math.sin(b),.84),
                (.154,)*3,GILT,6,3,uv=(0,.24))
    orb(k,(0,-1.039,.934),(1.844,1.271,.541),GOLD,14,7,uv=METAL)
    for j in (0,1):
        sign = 1 if j else -1
        for x,y in [(1.972,.692),(.76,1.789)]:
            orb(k,(x*sign,y,1.18),(.668,.863,.427),GILT,9,5,
                turn(roll=-.36*sign),METAL)
    # Small crown above the cog.
    plaque(k,[(-2.41,5.878),(2.41,5.878),(2.66,6.912),(-2.66,6.912)],
           (0,0,1.12),.753,GOLD,BRONZE,METAL)
    for side in (-1,0,1):
        x,y = side*2.948,(8.277 if side else 9.254)
        base = side*1.72
        plaque(k,[(base-.92,6.81),(base+.92,6.81),(x,y)],
               (0,0,1.12),.688,GILT,BRONZE,METAL)
        orb(k,(x,y,1.144),(.368,)*3,GILT,8,4,uv=METAL)
    orb(k,(0,6.864,1.55),(.669,.921,.456),MINT,9,5,uv=ENAMEL)
    return k


def scenery(k):
    """A starry painted drop fades from dusty plum to velvet behind the runners."""
    x,y = np.meshgrid(np.linspace(-9.41,9.41,10),[-7.16,-4,0,4.2,7,11,14,17.56])
    z = np.full_like(x,.36)
    falloff = np.exp(-((x/5.67)**2+((y-4.16)/8.81)**2))
    c = mix("292037","695379",falloff)
    sheet(k,np.stack([x,y,z],-1),c,reverse=True)
    for side in (-1,1):
        for j,(x,y) in enumerate([(5.81,7.31),(4.61,9.87),(6.1,3.17),
                                  (2.81,11.47),(6.39,.31),(5.38,-2.07),
                                  (6.91,5.47),(1.15,9.781)]):
            sunstar(k,(side*x,y+.19*side*(j%3),.441),.269 if j%2 else .17,
                    CREAM,4,.409,(0,.28))
    # Inlaid studs on the archivolt pick up the light from the carousel below.
    for a in np.linspace(.126,math.pi-.126,13):
        p = (9.711*math.cos(a),16.67+9.711*math.sin(a),4.091)
        drum(k,p,.174,.211,BRASS,7,FRONT,METAL)


def theatre(wall):
    k = Kit()
    archivolt(k,(0,-6.96,.15),10.48,23.63,1.16,3.88,TEAL,28,ENAMEL)
    archivolt(k,(0,-6.96,4.12),10.37,23.63,.245,.27,BRASS,28,METAL)
    scenery(k)
    # Fans of burgundy velour tied back on either side of the music box.
    for s in (-1,1):
        t,u = np.meshgrid(np.linspace(0,1,12),np.linspace(0,1,16),indexing="ij")
        waist = np.exp(-((t-.36)*6)**2)
        x = s*(10.31-u*(4.42+1.83*t-3.46*waist))
        y = -7.16+t*25.23+u*u*3.7*t+.28*np.cos(28*u)
        z = 1.94+.65*np.cos(9*math.pi*u)+.68*np.sin(t*8)
        c = mix(PLUM,RED,(.67+.29*np.sin(25*u+.3))*smooth_weight(t))
        cloth = np.stack([x,y,z],-1)
        sheet(k,cloth,c,reverse=s<0,back=True)
        cord(k,cloth[:,-1],.09,HONEY,5,False,METAL)
        at = np.array([8.97*s,2.66,2.98])
        block(k,at,(2.41,.62,.371),GOLD,bevel=.117,uv=METAL)
        cord(k,[at,at+[-.94*s,-1.36,.24],at+[-1.06*s,-2.48,.34]],.106,BRASS,5)
        spin(k,at+[-1.06*s,-2.61,.34],[(.382,-.8),(.194,.13),(0,.24)],GOLD,8)
    k.merge(medal(),at=(0,18.18,5.23))
    # The turntable overhangs the balcony. Brace it back into the wall.
    drum(k,(0,-7.227,CENTER),6.668,.874,PETROL,32,uv=ENAMEL,bevel=.17)
    ring(k,(0,-7.314,CENTER),6.717,.22,.331,BRASS,32,np.eye(3))
    for s in (-1,1):
        joist(k,(3.41*s,-13.51,3.71),(3.41*s,-7.36,12.58),1.24,.817,BRONZE)
    wall.add(k,"proscenium")
    wall.add(carousel(),"carousel",at=(0,0,CENTER))
    wall.hall.motor("carousel",wall.point((0,0,CENTER)),UP,speed=.193)
    wall.lamp((0,2.73,CENTER),9.26,.93,"ffbb65")
    wall.lamp((0,21.66,10.61),12.4,.483)


def smooth_weight(t):
    return .47+.33*np.sin(2*t)+.13*t


def build(hall):
    theatre(hall.south)
    exhibits.build(hall)
