"""A lantern walk below the royal box. Leave the sky open between the strands."""
import math

import numpy as np

import balloons

from embroidery import gem, pendant, star
from silks import (BRASS, BRICK, BRONZE, CHINA, CRIMSON, DEEP, GILT, GOLD, HONEY, IDENTITY,
                   INDIGO, JADE, Kit, METAL, NAVY, OUT, PEARL, RUBY, SATIN, TAU, TEAL, UP,
                   VIOLET, WOOD, ZERO, breeze, cord, drum, joist, mix, orb, polar, sheet, spin,
                   tones, turn, unit)

FLAME = "ffad68"
AMBER = "ea815c"
MARIGOLD = "f19062"
LAMP = "fdc47f"


def wings(k,tint):
    """A pair of repoussé wings support each hanging weight of the garland."""
    for sign in (-1,1):
        for j in range(3):
            p = np.array([[1.113,-.24,.384],[1.817,.261,.781],[3.417,.591,.817],
                          [5.431,1.743,.564],[5.29,.679,.494],[4.313,-.329,.427],
                          [2.271,-.991,.291]])
            size = 1-.099*j
            p *= [sign*size,1,1]
            p += [0,-.756*j,-.217*j]
            q = p[2].copy()
            q += [0,-.876,.339]
            f = np.array([(i,(i+1)%len(p),len(p)) for i in range(len(p))])
            colour = tones(tint,BRASS,GOLD,PEARL,HONEY,BRONZE,INDIGO,
                           GILT if j==0 else BRASS)
            k.add(np.vstack([p,q]),f[:,::-sign],colour,(.763,.097))
            cord(k,p[:4],.133,HONEY,5,False,METAL)


def mooring(tint):
    """A turned finial like the gilt corner of a jewellery casket."""
    k = Kit()
    spin(k,ZERO,[(0,-15.6),(1.188,-14.581),(1.492,-13.369),(1.941,-12.877),
                  (2.381,-12.316),(2.267,-11.518),(3.207,-10.417),
                  (3.481,-9.69),(3.414,-9.139),(2.914,-8.813),
                  (2.337,-8.272),(1.668,-6.171),(1.389,-4.941),
                  (1.851,-4.352),(1.734,-3.718),(.978,-3.29),
                  (.858,-.413),(1.227,0),(1.246,.378),(.716,.783),(0,.786)],
         [BRONZE,DEEP,INDIGO,BRASS,GILT,BRONZE,tint,BRASS,HONEY,NAVY,INDIGO,
          tint,INDIGO,BRASS,GOLD,BRONZE,JADE,BRASS,HONEY,BRASS,INDIGO],12,uv=CHINA)
    for i in range(8):
        a = TAU*i/8
        low = polar(a,2.41,-8.23)
        high = polar(a,1.569,-4.337)
        joist(k,low,high,.193,.239,BRASS)
        p = polar(a+.393,2.174,-6.687)
        patch = Kit()
        gem(patch,ZERO,.731,1.47,TEAL,(.263,.154))
        k.merge(patch,turn(a+.393,pitch=-.239),p)
    # The pearl at the cap is a warm pilot light. Its value stays well below
    # the jewels on the playable box, especially looking steeply down.
    orb(k,(0,1.521,0),(1.143,1.393,1.143),LAMP,10,5,uv=(.437,.438))
    for a in (1.131,2.27,3.913,5.159):
        rib = polar(a,np.array([.659,1.127,.681]),[.507,1.483,2.764])
        cord(k,rib,.116,BRONZE,5,False,METAL)
    drum(k,(0,2.748,0),.679,.334,BRASS,8,uv=METAL)
    orb(k,(0,3.104,0),(.387,)*3,HONEY,7,4,uv=(.539,.117))
    wings(k,tint)
    spin(k,(0,-15.364,0),[(0,-3.597),(.893,-3.146),(.571,-2.121),(.431,-1.017),
                           (.716,-.966),(.637,-.547),(.314,-.318),(.317,.671)],
         [GOLD,RUBY,CRIMSON,tint,BRONZE,GOLD,BRASS,BRONZE],8,uv=SATIN)
    return k


def lamp(tint):
    k = Kit()
    spin(k,ZERO,[(0,-8.233),(.261,-7.771),(.217,-6.86),(.821,-6.584),
                  (.786,-6.253),(1.293,-5.824),(1.207,-5.482),(1.864,-4.491),
                  (2.106,-3.611),(1.871,-2.623),(1.287,-1.887),
                  (1.48,-1.691),(1.487,-1.383),(.789,-.934),(.374,-.614),(.219,.074)],
         [BRASS,HONEY,tint,BRONZE,BRASS,HONEY,BRONZE,MARIGOLD,LAMP,FLAME,AMBER,
          BRASS,GOLD,BRASS,tint,BRONZE],
         12,uv=np.asarray([METAL,WOOD,WOOD,METAL,METAL,METAL,METAL,
                           (0,.417),(0,.443),(0,.397),(0,.358),
                           METAL,METAL,WOOD,SATIN,WOOD])[:,None])
    for j in range(6):
        a = TAU*(j+.5)/6
        line = polar(a,np.array([1.144,1.873,2.157,1.881,1.241]),
                     [-5.618,-4.491,-3.611,-2.623,-1.886])
        cord(k,line,.124,BRONZE,5,False,METAL)
    for sign in (-1,1):
        bank = Kit()
        star(bank,ZERO,.681,BRONZE,4,WOOD)
        k.merge(bank,turn(0 if sign>0 else math.pi),(0,-3.661,2.134*sign))
    return k


def thread(k,p,q,drop,amount,tint):
    """Two slightly different bows under the pull of a central brass pendant."""
    p,q = np.asarray(p),np.asarray(q)
    t = np.linspace(0,1,amount*4+1)
    v = mix(p,q,t)
    bow = np.sin(math.pi*t)**.916
    v[:,1] -= drop*(.617*bow+.383*(1-np.abs(2*t-1)))
    side = unit(np.cross(p-q,UP))
    cord(k,v,.149,BRASS,5,False,(.456,.118))
    w = v+np.array([0,.147,0])+bow[:,None]*(np.array([0,2.146,0])+.273*side)
    cord(k,w,.067,HONEY,4,False,(.331,.119))
    for j in range(1,amount):
        i = j*4
        a,b = v[i],w[i]
        cord(k,[a,b],.062,BRASS,4,False,WOOD)
        if j==amount//2:
            drum(k,a,.413,.541,BRASS,7,uv=METAL)
            continue
        if j%2:
            pendant(k,a,.504,AMBER,.398)
            continue
        # Little tails of silk at the knots. Each root remains pinned to its tie.
        path = v[i-1:i+2]
        sash = np.stack([path,path-[0,.544,0],path-[0,1.527,0]])
        sash[2,1,1] -= .593
        sheet(k,sash,[GOLD,tint,BRICK],breeze(np.array([0,.23,.61])[:,None]),back=True)
        cord(k,sash[0]-[0,.193,0],.119,HONEY,4,False,METAL)
    return v[amount*2]


def walk(sky,label,p,q,drop,tint,*,amount=8,period=0):
    name = "strand_"+label
    at = []
    k = Kit()
    post = mooring(tint)
    for bearing,rad,y,scale in (p,q):
        site = sky.site(name,bearing,rad,y)
        site.add(post,basis=IDENTITY*scale*.851)
        site.light((0,2.139,1.472),9.916,.659)
        at.append(site.position)
    center = thread(k,*at,drop,amount,tint)
    sky.add(name,k)
    angle = math.degrees(math.atan2(center[0],-center[2]))
    site = sky.site(name,angle,0)
    offset = site.basis.T @ center-[0,.403,0]
    shade = lamp(tint)
    if period:
        site.moving("lantern_"+label,shade,offset,OUT,amplitude=.147,period=period)
    else:
        site.add(shade,offset)


def build(sky):
    # Keep a full gap at each cardinal and a different interval on every side.
    walk(sky,"rose",(-39.2,57,-19.6,.926),(15.8,54,-27.81,1.19),
         6.724,CRIMSON,period=5.47)
    walk(sky,"jade",(56.6,62,-19.8,1.086),(109.3,58,-24.1,.917),
         8.17,JADE,amount=10,period=6.33)
    walk(sky,"amber",(146.3,63,-24.3,.916),(202.1,55,-20.67,1.11),
         6.689,INDIGO,period=5.91)
    walk(sky,"iris",(-130.7,56,-22.114,1.21),(-78.3,64,-24.84,.953),
         5.742,VIOLET,amount=8)
    balloons.build(sky)
