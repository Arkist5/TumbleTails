"""The four larger silhouettes and a distant two-boat convoy."""
import math

import numpy as np

import cascade
import citadel
import skull
import volcano
from trade import (BAMBOO, CHESTNUT, CORAL, CORD, EBONY, GOLD, HONEY, IVORY, LAGOON, PITCH, WINE,
                   Kit, block, cord, drum, mix, sheet, turn)
from islets import pennant
from treasure import FRONT


def dhow(trim):
    k=Kit()
    # Deep sheer, pointed prow and a short raised stern cabin.
    t=np.linspace(-1,1,17)[None,:]
    y=np.array([-2.12,-.32,.19,.57,1.74,1.91,2.22])[:,None]
    x=(6.51+.51*y)*t
    h=y+1.15*t**4-.39*t
    beam=(1.84+.24*y)*(1-.89*np.abs(t)**2.71)
    for sign in (-1,1):
        sheet(k,np.stack([x,h,sign*beam],-1),[EBONY,PITCH,GOLD,trim,trim,BAMBOO,GOLD],
              reverse=sign>0)
    deck=np.array([np.stack([x[-1],h[-1],side*beam[-1]],-1) for side in (-1,1)])
    sheet(k,deck,HONEY)
    for j in (0,-1):
        face=np.stack([np.stack([x[:,j],h[:,j],side*beam[:,j]],-1) for side in (-1,1)])
        sheet(k,face,trim,reverse=j<0)
    block(k,(5.64,2.68,0),(2.75,1.69,2.51),HONEY,bevel=.217)
    block(k,(5.61,3.56,0),(3.24,.33,2.96),WINE)
    for x in (-3.11,-1.555,0,1.555,3.11):
        r=x/7.12
        drum(k,(x,1.21+.446*r*r,2.14-1.56*abs(r)**2.71),.236,.227,PITCH,7,FRONT)
    block(k,(5.61,3.13,1.26),(2.41,.38,.06),PITCH)
    for j in (5.01,5.63,6.25):
        block(k,(j,3.13,1.31),(.121,.47,.069),BAMBOO)
    main=(-.74,14.74,.09)
    cord(k,[(-.18,2,.09),main],.17,CHESTNUT,6)
    cord(k,[(-8.89,3.96,0),(-4.46,2,0)],.18,BAMBOO,5)
    cord(k,[(-8.62,3.97,0),main,(6.34,3.52,0)],.071,CORD,4)
    pennant(k,main,4.81,1.21,CORAL,.42)
    # Taut tapered edges and full bellies facing the afternoon sun.
    t,u=np.meshgrid(np.linspace(0,1,9),np.linspace(0,1,7),indexing="ij")
    for side in (-1,1):
        x=-.26-.41*t+.13*side+side*(7.64 if side<0 else 6.37)*u*(1-t)
        y=3.48+9.41*t+u*(1-t)*(.72 if side<0 else 1.48)
        swell=np.sin(u*math.pi)*(1-t)**.69
        z=.21+swell*1.38
        v=np.stack([x,y,z],-1)
        uv=np.stack([swell*.52,t*0],-1)
        cord(k,v[0],.089,CHESTNUT,5,False)
        cord(k,[v[-1,0],main],.068,CORD,4,False)
        for i in range(6):
            cloth=trim if side>0 and i in (1,4) else IVORY
            sheet(k,v[:,i:i+2],mix(cloth,BAMBOO,u[:,i:i+2]*.16),uv[:,i:i+2],
                  reverse=side>0,back=True)
    return k


def build(bay):
    skull.build(bay)
    cascade.build(bay)
    citadel.build(bay)
    volcano.build(bay)
    for bearing,distance,yaw,scale,trim in [(319,143,.34,1.06,CORAL),(325.6,154,-.13,.686,LAGOON)]:
        trader=Kit()
        trader.merge(dhow(trim),turn(yaw,0,.031)*scale)
        bay.add("horizon",bearing,distance,trader)
