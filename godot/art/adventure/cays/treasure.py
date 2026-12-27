"""Front-row details for Treasure Key and the castaway shoals."""
import math

import numpy as np

from trade import (BAMBOO, CHESTNUT, CORAL, EBONY, GOLD, HONEY, IVORY, LAGOON, LEMON, PITCH, TAU,
                   WINE, Kit, block, color, cord, drum, face, mix, orb, rng, sheet, spin, turn)

FRONT = turn(pitch=math.pi/2)


def star(k, at, size, paint, basis=None):
    a = np.arange(10)*TAU/10
    r = size*np.tile([1,0.41],5)
    v = np.stack([-r*np.sin(a), r*np.cos(a), np.zeros_like(r)],-1)
    v = np.vstack([v, [0,0,0.36*size]])
    if basis is not None:
        v = v @ basis.T
    tri = [(i,(i+1)%10,10) for i in range(10)]
    c = mix(paint, IVORY, np.r_[np.tile([0.21,0],5),0.44])
    k.add(v+at,tri,c)


def barrel(k, at, size=1.0, basis=None):
    b = Kit()
    spin(b, (0,0,0), [(0,0), (0.62,0), (0.71,.61), (0.71,.87), (0.61,1.52), (0,1.52)],
         [EBONY,CHESTNUT,HONEY,"ac5433","bf6741",BAMBOO], 10)
    for y in (0.22,1.27):
        drum(b, (0,y,0), .692,.136,"484261",10)
    for i in range(8):
        dx,dz = math.sin(i*TAU/8),math.cos(i*TAU/8)
        cord(b, [(.626*dx,0,.626*dz),(.716*dx,.61,.716*dz),(.71*dx,.90,.71*dz),(.616*dx,1.53,.616*dz)],
             .017, CHESTNUT, 3, False)
    drum(b, (.22,1.51,.13),.118,.069,CHESTNUT,8)
    k.merge(b,(turn() if basis is None else basis)*size,at)


def coin(k, at, tilt, scale=1.0):
    spin(k, at, [(0,-.048),(.21,-.048),(.23,.025),(.19,.067),(0,.067)],
         [HONEY,GOLD,LEMON,"ffe080",GOLD],8,(scale,scale,scale),tilt)


def lid(k):
    # Canvas lining inside a bent walnut lid. The straps continue over it.
    l = Kit()
    for left,right,r,tints,flip in [
            (-1.63,1.63,1.04,[CHESTNUT,HONEY],False),
            (-1.6,1.6,0.91,[WINE,"7c234a"],True),
            *[(x-.115,x+.115,1.075,[GOLD,LEMON],False) for x in (-1.49,-.78,.78,1.49)]]:
        a,x = np.meshgrid(np.linspace(0,math.pi,13), [left,right], indexing="ij")
        v = np.stack([x,r*np.sin(a),1-r*np.cos(a)],-1)
        sheet(l,v,mix(*tints,0.25+0.18*np.cos(10*a)),reverse=flip)
    for side in (-1,1):
        a = np.linspace(0,math.pi,13)
        v = np.stack([np.full_like(a, side*1.63), np.sin(a)*1.04, 1-1.04*np.cos(a)],-1)
        face(l,v[::side],HONEY)
        cord(l,v,.083,GOLD,6)
        for i in range(5):
            orb(l,(side*1.47,-.068,.15+.43*i),(.092,.092,.092),LEMON,6,3)
    for z in (0,2):
        block(l,(0,0,z),(3.37,.18,.19),GOLD,bevel=.04)
    # The compass rose is stitched into the curved lining.
    def lining(a,r):
        x,z=r*np.cos(a),1.331+r*np.sin(a)
        y=np.sqrt(.91**2-(z-1)**2)-.054
        return np.stack([x,y,z],-1)
    cord(l,lining(np.linspace(0,TAU,21),.438),.027,BAMBOO,4,False)
    edge=lining(np.arange(16)*TAU/16,np.tile([.556,.112,.284,.112],4))
    centre=lining(0,0)-[0,.036,0]
    tri=np.array([(i,(i+1)%16,16) for i in range(16)])
    l.add(np.vstack([edge,centre]),tri,color([LEMON,HONEY]*8+[IVORY]))
    k.merge(l,turn(pitch=-1.72),(0,1.52,-1.03))


def coffer():
    k = Kit()
    for i in range(3):
        block(k,(0,.246+i*.452,0),(3.28,.48,2.06),[CHESTNUT,"b55831","c66534"][i],bevel=.056)
    for y in (.151,1.385):
        block(k,(0,y,0),(3.41,.22,2.18),GOLD,bevel=.059)
    block(k,(0,1.512,0),(3.04,.04,1.81),"51283b")
    for x in (-1.48,-.76,.76,1.48):
        block(k,(x,.79,0),(.208,1.41,2.23),GOLD,bevel=.044)
        for y in (.31,.92,1.28):
            orb(k,(x,y,1.128),(.071,.071,.036),LEMON,6,3)
    lid(k)
    block(k,(0,1.06,1.16),(.82,.83,.18),GOLD,bevel=.072)
    drum(k,(0,1.16,1.267),.143,.05,EBONY,10,FRONT)
    block(k,(0,1.02,1.275),(.12,.28,.05),EBONY)
    orb(k,(0,1.51,.095),(1.53,.612,.973),GOLD,12,6)
    r = rng(560)
    for _ in range(39):
        x,z = r.uniform(-1.29,1.29),r.uniform(-.57,.94)
        y = 1.59+.49*np.exp(-x*x-z*z)+r.uniform(-.031,.067)
        coin(k,(x,y,z),turn(r.uniform(-1,1),r.uniform(-.48,.5),r.uniform(-.54,.61)),
             r.uniform(.87,1.39))
    for x,y,z,gem in [(-.99,1.94,.21,LAGOON),(.18,2.11,.42,CORAL),(.91,1.91,-.04,"8b66df")]:
        spin(k,(x,y,z),[(0,-.21),(.37,.09),(.263,.35),(0,.35)], [PITCH,gem,gem,IVORY],6,
             basis=turn(x,.28,x*.36))
    for a in np.linspace(0,math.pi,11):
        orb(k,(.91+.35*np.cos(a),1.62-.81*np.sin(a),1.175-.25*np.cos(a)**4),
            (.108,.108,.108),IVORY,7,4)
    return k


def skiff(length=5.6):
    boat = Kit()
    t = np.linspace(-1,1,14)
    # Transverse rows run from the port gunwale to the exposed keel and
    # back up the other side. Rolled trim and two recessed thwart planks.
    beam = 0.96*(1-0.93*np.abs(t)**2.4)
    x = length*0.5*t
    lift = 0.39*t*t+0.09*t
    profile = [(-.89,.73),(-1,.78),(-1,.57),(-.81,.28),(0,-.16),
               (.81,.28),(1,.57),(1,.78),(.89,.73),(.7,.24),(-.70,.24),(-.89,.73)]
    rows = np.array([np.stack([x,lift+y,beam*z],-1) for z,y in profile])
    c = [BAMBOO,GOLD,WINE,CORAL,CHESTNUT,CORAL,WINE,GOLD,BAMBOO,EBONY,EBONY,BAMBOO]
    sheet(boat,rows,c,reverse=True)
    for i in (-1,1):
        cord(boat, np.stack([x,lift+.78,i*beam],-1),.079,IVORY,6)
        block(boat,(length*.17*i,.63,0),(.43,.135,1.62),HONEY,bevel=.035)
    cord(boat, [(-1.39,.84,-.73),(1.52,.85,.65)],.074,BAMBOO,6)
    orb(boat,(1.73,.85,.76),(.61,.082,.23),HONEY,8,4,turn(-.44))
    return boat


def crab(size, asleep=False):
    b = Kit()
    orb(b,(0,.34,0),(.66,.39,.46),"f74938",10,6)
    for sign in (-1,1):
        orb(b,(.218*sign,.62,.29),(.163,.187,.154),IVORY,7,4)
        if asleep:
            cord(b,[(.21*sign-.098,.606,.434),(.21*sign,.576,.451),(.21*sign+.098,.606,.434)],
                 .027,PITCH,4)
        else:
            orb(b,(.215*sign,.65,.412),(.073,.10,.06),PITCH,7,4)
        for i in range(3):
            z = -.36+i*.28
            cord(b,[(.43*sign,.25,z),(.67*sign,.22,z+.09),(.83*sign,.015,z+.07)],
                 [.085,.081,.029],CORAL,5)
        cord(b,[(.5*sign,.29,.16),(.79*sign,.48,.22),(.95*sign,.73,.32)],.096,CORAL,6)
        orb(b,(.97*sign,.74,.35),(.239,.28,.19),"e73839",8,4)
        for j in (-1,1):
            spin(b,(.974*sign+.12*j,.856,.36),[(.13,0),(0,.243)],"ff7642",6,basis=turn(roll=-j*.34))
    cord(b,[(-.14,.38,.456),(0,.32,.461),(.14,.38,.456)],.025,PITCH,4)
    result=Kit()
    result.merge(b,np.eye(3)*size)
    return result
