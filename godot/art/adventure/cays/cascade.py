"""Tamarind Falls. Two pouring pools, a sagging bridge and fig-covered shoulders."""
import math

import numpy as np

from trade import (BAMBOO, CHESTNUT, CORAL, CORD, HONEY, IVORY, LEMON, WINE, Kit, block, cord,
                   drum, face, mix, orb, rng, sheet, smooth, spin, turn)
from islets import pennant
from palms import LIME, palm, rosette, thicket, vine
from shoals import BASALT, RED, REEF, Shore, rock, scree

TUFF = ("343054", "504264", "6e546a", "8c6468", "bb8157")
DEEP = "1a8897"
RUSH = "47d9cd"
FROTH = "e7f8de"


def veil(k, origin, end, width, seed):
    """Curve over a shelf and fall straight. Roll the foam around the edges."""
    rand = rng(seed)
    ox,oy,oz = origin
    dx,dy,dz = np.subtract(end,origin)

    def point(t,u,pad=0):
        r = t**1.41
        fold = .16*np.cos(12*u+seed+1.5*t) + .11*np.sin(29*u+seed*.5)
        x = ox+dx*t + u*width*(.46+.067*r+.03*np.sin(6*t+seed))
        x += .14*np.sin(1.5*u+4*t)+.22*fold
        y = oy+dy*t*t + .41*fold-.21*u*u + .26*(1-t)**6
        z = oz+dz*(1-(1-t)**2.79-.22*t*(1-t)) + fold+pad
        z -= np.abs(u)**6*width*.15
        return np.stack([x,y,z],-1)

    t,u = np.meshgrid(np.linspace(0,1,18),np.linspace(-1,1,21),indexing="ij")
    v = point(t,u)
    c = mix(DEEP,RUSH,.13+.28*np.cos(seed+14*u+2*t)**2+.46*np.cos(6*t)**2)
    c = mix(c,FROTH,smooth(.42,.02,t)*.63+smooth(.68,1,t)*.83)
    sheet(k,v,c,back=True)
    # A handful of tapered glints suggest velocity even in a still.
    for i in range(12):
        top = rand.uniform(.53,.81) if i%2 else rand.uniform(.048,.33)
        bottom = min(.99, top+rand.uniform(.16,.44))
        lengths = np.linspace(top,bottom,7)
        t,u = np.meshgrid(lengths,[-1,1],indexing="ij")
        u = u*np.sin((t-top)*math.pi/(bottom-top))*.038 + (i//2-2.5)*.31
        sheet(k,point(t,u,.136),FROTH if i%3 else "98f4e2")

    # Puffs of spray gather in the pool, especially at either edge.
    for j in (0,1):
        for i in range(8-j):
            radius = width*rand.uniform(.089,.19)
            xx = end[0]+width*((i+rand.random()*.57)/(7-j)-.5)
            yy = end[1]+radius*(.41-.32*j)
            zz = end[2]+radius*(1.34*j-.14)-abs(xx-end[0])*.16
            orb(k,(xx,yy,zz),(radius,radius*(1.07-.29*j),radius*.84),
                rand.choice([FROTH,"9af1db","9aeada","c7f4d8"]),8,4)
            if not j and i%3:
                orb(k,(xx+.17,yy+radius*1.32,zz+.48),(.23,.32,.23),FROTH,6,3)


def basins(k):
    # Broad shoulders rise above the high pool. Leave a gap where
    # the water spills out over the red tuff.
    spin(k,(-1.13,0,-6.48),[(1,-.45),(1,.56),(.96,.89),(.94,.99),(.84,1),(0,1)],
         [TUFF[0],TUFF[1],TUFF[2],TUFF[3],DEEP,RUSH],22,scale=(6.42,24.57,6.08))
    spin(k,(.14,0,2.56),[(1,-.46),(1,.74),(.94,.96),(.88,1),(.68,1.04),(0,1.08)],
         [TUFF[0],TUFF[1],TUFF[2],DEEP,RUSH,DEEP],22,scale=(9.76,8.54,5.63))
    veil(k,(-1.31,24.72,-3.26),(-.42,8.94,3.21),8.02,50)
    veil(k,(-2.45,8.94,4.27),(-2.84,.02,12.46),6.48,52)
    veil(k,(3.68,8.86,4.08),(4.31,.02,12.59),3.26,44)
    rock(k,(1.27,0,6.89),(1.94,8.76,2.64),392,TUFF,n=9,green=.3)


def swing(k):
    """A rope bridge. Keep the lower deck visibly open above the pool."""
    def sling(t):
        x = 25.2*t-14.28
        y = 15.06-.65*t-2.64*np.sin(t*math.pi)
        z = 4.49+1.64*t
        return np.stack([x,y,z],-1)

    path = sling(np.linspace(0,1,27))
    for i,(p,q) in enumerate(zip(path,path[1:])):
        roll = math.atan2(q[1]-p[1],q[0]-p[0])
        block(k,(p+q)/2,(.864,.26,2.36+.24*np.sin(i)),
              (HONEY,BAMBOO,CHESTNUT)[i%3],turn(-.065,.04*np.sin(4*i),roll))
    for sign in (-1,1):
        for height in (-.16,1.39):
            cord(k,path+[0,height,sign*.89],.103 if height<0 else .081,
                 CHESTNUT if height<0 else CORD,5,False)
        for i,p in enumerate(path):
            if i in (0,len(path)-1):
                length = 5.81 if sign==1 else 2.86
                drum(k,p+[0,length/2-1,sign*.89],.21,length,CHESTNUT,7)
                for y in (1.4,.31):
                    drum(k,p+[0,y,sign*.89],.25,.32,CORD,7)
                if sign==1:
                    orb(k,p+[0,4.84,.89],(.36,.36,.36),LEMON,7,4)
                    pennant(k,p+[0,4.56,.89],3.39,1.41,CORAL,.45)
            elif i%2==1:
                cord(k,[p+[0,-.067,sign*.89],p+[0,1.43,sign*.89]],.058,CORD,4,False)
    # Little strips of cloth tied on for luck.
    for i in (5,6,12,19,21):
        p = path[i]+[0,-.16,.87]
        face(k,[p+[-.24,0,0],p+[.16,-1.3,.16],p+[.45,-1.16,.13],p+[.31,0,0]],
             (LEMON,CORAL,IVORY,WINE)[i%4],[(0,0),(.69,0),(.69,0),(0,0)],True)


def build(bay):
    k,foam=Kit(),Kit()
    bank = Shore((0,-1),(24,12.63),1.31,221,96,REEF,.51)
    bank.sand(k)
    bank.breakers(foam,3.21)
    scree(k,bank,403,16,BASALT,span=(1.87,5.96),size=(1.54,2.63))
    scree(k,bank,314,12,BASALT,span=(-.27,1.21),size=(.96,2.12))
    basins(k)
    # Tallest shoulder on the left. The sand-coloured strata break up
    # the vertical mass of the tuff without a hard line along the rim.
    columns = [
        (-9.1,-5.1,31.53,6.43,6.27),(-15.7,-4.6,23.72,4.56,4.31),
        (7.34,-5.4,25.62,5.36,6.72),(14.65,-6.1,19.05,4.35,4.65),
        (-12.12,.42,18.14,4.69,5.37),(9.23,1.75,16.29,4.98,5.24),
        (-16.04,4.23,15.39,4.65,4.11),(12.75,4.16,14.74,4.22,4.34),
        (-19.69,-.36,9.86,4.26,4.76),(18.92,.32,10.36,4.82,5.61),
        (-8.46,5.84,8.98,3.97,4.61),(8.79,7.51,6.66,2.49,3.42),
        (-14.89,8.35,7.24,3.16,2.79),(17.94,6.56,6.24,3.15,4.14),
        (-22.46,1.49,5.87,2.64,3.49),(22.65,1.58,4.88,2.87,3.45),
    ]
    for i,(x,z,h,w,d) in enumerate(columns):
        rock(k,(x,0,z),(w,h,d),107+i,RED if i%4==1 else TUFF,10,.96)
        thicket(k,(x,h*.953,z+.36*d),w*.58,624+i,6,i in (5,8,10,11,12))
        if i%2==0:
            vine(k,(x,h*.861,z+d*.826),min(6.6,h*.47),667+i)
        if i in (0,2,3,7,8,10,13,15):
            sign = math.copysign(1,x)
            palm(k,(x,h*.914,z),min(8.91,w*1.74),(sign*w*.71,.51),58+i,2)
        if i in (1,4,8,9,10,12):
            rosette(k,(x,h*.957,z+.4*d),w*.59,713+i,LIME)
    for i,(x,z,h,d) in enumerate([(-20.9,4,4.51,3.26),(18.41,8.62,3.68,3.38),
                                  (-8.54,9.26,5.16,1.61),(12.36,9.71,3.93,1.77)]):
        rock(k,(x,0,z),(2.31,h,d),191+i,RED,7,1.0)
        thicket(k,(x,h*.84,z),1.56,849+i,4)
    swing(k)
    bay.add("horizon",126,119,k)
    bay.add("surf",126,119,foam)
