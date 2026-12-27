"""The little stories at the edge of play."""
import math

import numpy as np

from trade import (BAMBOO, CORAL, CORD, EBONY, GOLD, HONEY, IVORY, LEMON, OCEAN, TAU, Kit, block,
                   cord, drum, hoop, mix, orb, rng, sheet, spin, turn, unit)
from palms import GREEN, JADE, LIME, palm, rosette, thicket, vine
from roost import colony
from shoals import LIME as LIMESTONE, REEF, RED, Shore, mound, rock, scree
from treasure import FRONT, barrel, coin, coffer, crab, skiff, star


def plant(k, bank, x, z, h, drift, seed, detail=0):
    palm(k, bank.ground(x,z,.16), h, drift, seed, detail)
    bank.shadow(x,z,h*.36,h*.29,.51)


def garden(k, bank, sites):
    for i,(x,z,w) in enumerate(sites):
        base = bank.ground(x,z,.14)
        thicket(k,base,w,bank.seed+i,3,True)
        rosette(k,np.add(base,[-.47*w,.13*w,.57*w]),w*1.14,94+i,LIME if i%2 else JADE)
        bank.shadow(x,z,w*2.4,w*1.8,.58)


def slope(bank,x,z):
    right = unit(np.array([.22,bank.y(x+.11,z)-bank.y(x-.11,z),0]))
    toward = np.array([0,bank.y(x,z+.11)-bank.y(x,z-.11),.22])
    normal = unit(np.cross(toward,right))
    return np.stack([right,np.cross(normal,right),normal],-1)


def scallop(k,bank,x,z,seed):
    t,a = np.meshgrid(np.array([0,.51,.87,1]),np.linspace(-1.24,1.24,15),indexing="ij")
    rib = np.cos(a*math.pi*7/1.24)
    r = t*(1+.061*rib)
    xx,yy = r*np.sin(a),r*np.cos(a)-.46
    dome = .371*np.sin(t*math.pi*.84)+.084*rib*t+.095
    tint = ("ff8c72","61bdb1","f28857")[seed%3]
    c = mix(tint,IVORY,.28+.31*t+.203*rib)
    v = np.stack([xx,yy,dome],-1)
    tilt = slope(bank,x,z) @ turn(roll=3.82*seed)
    sheet(k,v*.61 @ tilt.T+bank.ground(x,z),c,reverse=True)
    bank.shadow(x,z,.93,.84,.14)


def tidepools(k, bank, seed, positions):
    """Little tide pools full of starfish and shells."""
    rand = rng(seed)
    for i,(x,z) in enumerate(positions):
        tilt = slope(bank,x,z) @ turn(roll=rand.uniform(0,TAU))
        star(k, bank.ground(x,z,-.047), rand.uniform(.46,.79), CORAL if i%2 else LEMON, tilt)
        bank.shadow(x,z,.99,.94,.17)
        for _ in range(2):
            sx,sz = x+rand.uniform(-.78,.78),z+rand.uniform(-.64,.64)
            orb(k,bank.ground(sx,sz),(.22,.142,.17),rand.choice([IVORY,LEMON,"ff9566"]),6,3)


def finish(bay, k, bank, angle, distance, foam=1.94):
    bank.sand(k,close=True)
    surf = Kit()
    bank.breakers(surf,foam)
    bay.add("islets",angle,distance,k)
    bay.add("surf",angle,distance,surf)


def treasure_key(bay):
    k = Kit()
    bank = Shore((0,0),(10.63,7.34),2.08,31,n=80)
    mound(k,(-1.7,.32,-2.88),(6.64,2.58,3.14),GREEN,14)
    plant(k,bank,-5.54,-1.31,7.41,(-2.82,-.24),345)
    plant(k,bank,-3.36,-2.24,6.19,(1.98,.57),70,1)
    plant(k,bank,5.18,-.97,7.06,(1.96,.62),26)
    rock(k,(4.31,.65,-2.04),(3.14,3.24,2.98),713,LIMESTONE,n=10,green=.65)
    rock(k,(-7.65,.3,-1.32),(2.74,2.21,2.16),720,LIMESTONE,green=.9)
    scree(k,bank,71,11,span=(2.4,5.9))
    garden(k,bank,[(-5.9,.18,1.2),(-1.98,-1.1,1.19),(2.21,-1.06,1.54),
                   (5.92,.67,1.23),(7.63,.33,.84)])
    k.merge(coffer(),turn(-.19)*1.18,bank.ground(.82,1.38,.12))
    bank.shadow(.8,1.48,3.9,2.74,.69)
    k.merge(skiff(5.94),turn(.31,-.34,.03),bank.ground(-4.65,2.15,.22))
    bank.shadow(-4.65,2.15,4.67,1.97,.59)
    barrel(k,bank.ground(3.99,1.91,.14),1.04,turn(.42,0,.15))
    for i,(x,z) in enumerate([(-.3,3.53),(1.34,3.66),(2.68,2.93),(1.85,3.21),(-1.07,3.82)]):
        for j in range(1+i%3):
            coin(k,(x,bank.y(x,z)+.08+j*.127,z),turn(0,.06),1.32)
    k.merge(crab(1.05),turn(-.23,.16),bank.ground(4.03,3.63,-.02))
    tidepools(k,bank,85,[(-2.14,4.37),(6.72,2.57),(-6.74,2.17),(2.22,5.82)])
    for j,(x,z) in enumerate([(-4.82,4.01),(-.91,5.76),(4.71,4.71)]):
        scallop(k,bank,x,z,j+1)
    finish(bay,k,bank,347,47.6,2.35)


def hammock(k, left, right):
    # End rings, braided bridles and a red striped sling. The stitched
    # folds dip around the sleeping crab instead of cutting through it.
    t,u = np.meshgrid(np.linspace(0,1,17),np.linspace(-1,1,11),indexing="ij")
    x = (1-t)*left[0]+t*right[0]
    sag = np.sin(np.pi*t)**0.89
    y = (1-t)*left[1]+t*right[1] - sag*(1.69-0.68*u*u)
    z = (1-t)*left[2]+t*right[2] + 1.36*sag*u
    uv = np.stack([sag*.23,sag*0],-1)
    for i in range(10):
        v = np.stack([x,y,z],-1)[:,i:i+2]
        sheet(k,v,IVORY if i%2 else CORAL,uv[:,i:i+2],reverse=True,back=True)
    for j in (0,10):
        cord(k,np.stack([x[:,j],y[:,j],z[:,j]],-1),.068,CORD,5,False)
    for anchor in (left,right):
        hoop(k,anchor,.328,.074,CORD,10,sides=5)


def snooze(bay):
    k = Kit()
    bank = Shore((0,0),(9.42,6.26),1.84,54,n=68)
    for sign, seed in [(-1,306),(1,31)]:
        x = sign*4.42
        plant(k,bank,x,0,7.68-0.62*sign,(2.63*sign,-.76),seed)
        rock(k,(6.83*sign,.51,-1.63),(1.83,2.16,2.17),617+sign,LIMESTONE,green=.7)
    hammock(k,(-5.10,5.24,-.17),(5.28,5.12,-.23))
    k.merge(crab(1.55,True),turn(.03),(.2,3.72,-.1))
    # A straw sun hat, cocked over one eye.
    hat = Kit()
    drum(hat,(0,0,0),.86,.095,BAMBOO,14)
    spin(hat,(0,0,0),[(.56,0),(.46,.39),(.3,.45),(0,.45)],CORD,12)
    drum(hat,(0,.12,0),.55,.131,OCEAN,12)
    k.merge(hat,turn(-.3,.06,-.19),(.38,4.89,-.02))
    bank.shadow(0,0,5,2.49,.47)
    garden(k,bank,[(-5.41,.55,1.05),(5.47,.81,1.13),(1.21,-3.33,1.23),(-2.69,-3.11,.84)])
    tidepools(k,bank,81,[(-3.34,2.93),(3.12,3.31),(-.51,4.62)])
    scallop(k,bank,-1.43,3.33,6)
    scallop(k,bank,4.37,2.28,7)
    scree(k,bank,51,9,span=(2.47,5.83),size=(.86,1.7))
    finish(bay,k,bank,211,46.6,2.11)


def anchor():
    k = Kit()
    hoop(k,(0,3.35,0),.47,.147,"344462",16,FRONT)
    block(k,(0,1.43,0),(.36,3.21,.37),"324662",bevel=.063)
    block(k,(0,2.51,0),(2.41,.33,.38),HONEY,bevel=.071)
    for side in (-1,1):
        block(k,(1.01*side,2.51,0),(.21,.41,.45),GOLD,bevel=.051)
        v = [(0,0,0),(.74*side,.08,0),(1.23*side,.43,0),(1.57*side,1.14,0)]
        cord(k,v,[.233,.199,.183,.137],"364965",8)
        spin(k,(side*1.54,1.09,0),[(0,0),(.429,0),(0,.69)],"435677",4,basis=turn(roll=-.28*side))
    return k


def pennant(k, at, width, drop, paint, tip=0.0):
    a,b = np.meshgrid(np.linspace(0,1,10),np.array([0,.5,1]),indexing="ij")
    x = a*width*(1-tip*(1-2*np.abs(b-.5))*a*a)
    y = -b*drop + drop*np.sin(a*5.1)*a*.15
    z = np.sin(9*a+.44*b)*a*width*.086
    uv = np.stack([a*.97, a*0],-1)
    sheet(k,np.stack([x,y,z],-1)+at,paint,uv,reverse=True,back=True)


def wreck(bay):
    k = Kit()
    bank = Shore((0,0),(6.91,4.81),1.53,61,n=56,tint=REEF)
    mast = Kit()
    spin(mast,(0,0,0),[(.28,-.7),(.22,6.73),(0,6.73)],BAMBOO,9)
    for y in (.38,1.53,5.28,6.4):
        drum(mast,(0,y,0),.28,.19,EBONY,8)
    orb(mast,(0,6.71,0),(.31,.31,.31),GOLD,8,4)
    pennant(mast,(0,6.44,0),2.68,1.21,CORAL,.39)
    k.merge(mast,turn(.13,-.06,.32),bank.ground(-1.89,-1.17))
    k.merge(skiff(6.36),turn(-.13,.07,-.34),(.88,1.71,-.72))
    k.merge(anchor(),turn(.22,.18,-.28),(-2.47,1.61,1.25))
    barrel(k,bank.ground(2.45,1.47,.25),.91)
    rock(k,(-4.83,.37,-1.72),(1.79,3.52,2.73),437,RED,green=.39)
    plant(k,bank,3.35,-1.95,5.41,(1.65,.42),352)
    garden(k,bank,[(-4.21,.12,.97),(4.77,.24,.95)])
    tidepools(k,bank,32,[(.32,2.3),(2.32,3.4)])
    scallop(k,bank,-2.15,2.47,10)
    scree(k,bank,31,7,span=(2.52,5.71))
    finish(bay,k,bank,99,46.5)


def roost(bay):
    k = Kit()
    bank = Shore((0,0),(6.61,4.97),1.4,38,n=54,tint=REEF)
    rock(k,(-1.25,0,-1.25),(3.59,8.63,3.74),239,LIMESTONE,9,.96)
    rock(k,(1.79,0,.26),(2.63,4.22,2.93),238,LIMESTONE,8,.64)
    rock(k,(-4.18,0,.73),(1.65,3.52,1.57),237,RED,7,.68)
    palm(k,(-1.47,8.09,-1.05),4.96,(-1.88,.46),91,1)
    thicket(k,(-1.38,8.25,-.74),1.09,98,4,True)
    colony(k)
    vine(k,(-2.19,8.14,.85),3.89,761)
    thicket(k,(-2.53,7.87,.65),.72,765,4)
    rosette(k,(-3.91,3.21,1.37),1.17,765)
    thicket(k,(-4.08,3.14,.88),.81,213,3,True)
    garden(k,bank,[(4.21,1.91,1.13),(-2.52,2.56,.81)])
    scallop(k,bank,-.58,3.31,11)
    scree(k,bank,14,11,size=(.71,1.67))
    finish(bay,k,bank,298,47.25,1.85)


def build(bay):
    treasure_key(bay)
    snooze(bay)
    wreck(bay)
    roost(bay)
