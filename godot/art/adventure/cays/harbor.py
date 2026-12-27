"""Goldfinch Quay, a tumbling village of verandas and painted fishing sheds."""

import numpy as np

from trade import (BAMBOO, CHESTNUT, CORAL, CORD, EBONY, GOLD, HONEY, IVORY, LAGOON, Kit, block,
                   cord, drum, hoop, joist, orb, rng, sheet, turn)
from islets import pennant
from palms import GREEN, palm, thicket
from shoals import LIME, REEF, Shore, mound, rock, scree
from treasure import FRONT, barrel, skiff
from verandas import bunting, daymark, house


def pile(k,x,z,top=2.77):
    drum(k,(x,(top-1.67)/2,z),.26,top+1.67,CHESTNUT,7)
    drum(k,(x,top-.29,z),.278,.28,CORD,7)
    drum(k,(x,top+.036,z),.31,.12,HONEY,7)


def pier(k,x,z,w,d,rand,long=False):
    # The long beams have a little daylight between the piles.
    block(k,(x,1.47,z),(w,.46,d),EBONY)
    count = int((d if long else w)/.54)
    for i in range(count):
        t = (i+.5)/count-.5
        pos = (x if long else x+t*w,1.77,z+t*d if long else z)
        dims = (w+.19,.23,d/count-.043) if long else (w/count-.033,.23,d+.11)
        block(k,pos,dims,rand.choice(["b76337",HONEY,"e68f4c","cc7040"]))
    for sign in (-1,1):
        for s in np.linspace(-.43,.43,max(3,int((d if long else w)/2.7))):
            pile(k,x+w*(.5*sign if long else s),z+d*(s if long else .5*sign))


def crate(k,at):
    block(k,at,(1.79,1.66,1.73),HONEY,bevel=.109)
    for y in (-.66,.66):
        block(k,np.add(at,[0,y,0]),(1.92,.161,1.84),BAMBOO)
    for s in (-1,1):
        block(k,np.add(at,[s*.67,0,0]),(.17,1.75,1.91),CHESTNUT)
    block(k,np.add(at,[0,0,.924]),(.188,1.88,.134),BAMBOO,turn(roll=.75))


def crane(k):
    m = Kit()
    drum(m,(0,3.72,0),.47,8.2,HONEY,9)
    for y in (.27,5.26,7.37):
        drum(m,(0,y,0),.52,.37,EBONY,9)
    joist(m,(-.87,6.58,0),(5.41,8.84,0),.58,.51,BAMBOO,.089)
    joist(m,(0,2.23,0),(3.65,8.02,0),.45,.47,CHESTNUT)
    cord(m,[(-.51,6.62,0),(.43,8.78,0),(5.16,8.94,0),(5.16,4.39,0)],.083,CORD,6)
    for x,y in [(0,8.14),(5.16,8.72)]:
        drum(m,(x,y,0),.61,.45,EBONY,12,FRONT)
        drum(m,(x,y,.27),.37,.16,GOLD,12,FRONT)
    for x in (-.79,.79):
        cord(m,[(5.16,4.41,0),(5.16+x,3.32,0)],.084,CORD,5)
    crate(m,(5.16,2.55,0))
    k.merge(m,turn(2.86),(-18.24,1.79,14.46))


def cutter(k):
    boat=skiff(6.8)
    mast=Kit()
    drum(mast,(0,2.61,0),.13,5.78,HONEY,7)
    cord(mast,[(0,5.29,0),(3.17,.96,0)],.045,CORD,4)
    cord(mast,[(-2.44,1.52,0),(.21,1.52,0)],.1,CHESTNUT,6)
    t,u = np.meshgrid(np.linspace(0,1,9),np.linspace(0,1,6),indexing="ij")
    x = -.11-(1-t)*2.53*u
    y = 1.69+t*3.4
    z = .51*np.sin(np.pi*u)*(1-t)
    uv = np.stack([(1-t)*np.sin(np.pi*u)*.49,t*0],-1)
    for i in range(5):
        v = np.stack((x,y,z),-1)[:,i:i+2]
        sheet(mast,v,IVORY if i%2 else LAGOON,uv[:,i:i+2],back=True)
    pennant(mast,(0,5.36,0),1.33,.57,CORAL,.25)
    boat.merge(mast)
    k.merge(boat,turn(.27,-.03,.02),(-11.95,-.14,14.67))


def waterfront(k):
    rand = rng(5402)
    pier(k,-6.72,10.33,28.53,3.91,rand)
    pier(k,-18.36,15.41,2.98,6.56,rand,True)
    pier(k,-6.41,14.45,2.38,4.55,rand,True)
    pier(k,4.46,16.03,3.42,7.71,rand,True)
    for x in [-19,-15.4,-11,-5.9,-2,2,5.89]:
        hoop(k,(x,1.54,12.52),.49,.145,CORAL if x<0 else CORD,12,FRONT,5)
    for x,z in [(-13.2,10.84),(-12.04,10.53),(-4.41,11.08),(3.78,13.53),(5.23,17.65)]:
        barrel(k,(x,1.84,z),.92)
    crate(k,(3.92,2.71,15.79))
    crane(k)
    cutter(k)
    cord(k,[(-14.87,1.14,15.41),(-15.77,1.31,15.71),(-16.9,2.61,15.43)],.058,CORD,4)
    k.merge(skiff(),turn(-.56),(.28,-.13,17.68))
    cord(k,[(2.34,.88,18.86),(2.61,1.36,19.06),(2.82,2.44,19.32)],.061,CORD,4)


def buildings(k,bank):
    sites = [
        # position, scale, yaw, paint, balcony and shop front
        ((-17.2,1.92,5.92),1.07,.096,3,True,True),
        ((-9.9,1.94,5.61),.96,-.055,1,False,True),
        ((-2.51,1.95,5.66),1.12,.03,0,True,True),
        ((5.14,2.16,4.57),.91,-.23,2,False,False),
        ((-19.3,4.32,-2.3),1.19,.29,5,False,False),
        ((-11.6,6.41,-2.84),1.08,.17,4,True,False),
        ((-3.36,7.28,-4.76),1.26,-.138,6,False,False),
        ((4.26,5.52,-3.61),1.03,-.158,5,True,False),
    ]
    for pos,scale,yaw,style,tall,shop in sites:
        k.merge(house(style,tall,shop),turn(yaw)*scale,pos)
        x,y,z = pos
        block(k,(x,y-.5,z),(6.71*scale,.94,5.84*scale),CHESTNUT,turn(yaw))
        bank.shadow(x,z,5.38,5.42,.61)
        for side in (-1,1):
            pile(k,x+side*2.52,z+1.7,y-.26)
    bunting(k,(-20.38,8.91,8.47),(-5.8,8.42,8.74),.82,10,2)
    bunting(k,(-5.8,8.42,8.74),(6.96,7.69,7.96),1.42,9,1)
    for x,y,z in [(-20.38,8.91,8.47),(-5.8,8.42,8.74),(6.96,7.69,7.96)]:
        drum(k,(x,y/2,z),.094,y+.51,CHESTNUT,6)
        orb(k,(x,y+.27,z),(.221,)*3,GOLD,6,3)


def build(bay):
    k, foam = Kit(), Kit()
    bank = Shore((-1.72,.35),(24.75,11.62),2.53,50,n=112,tint=REEF,lump=.72)
    mound(k,(-6.3,.52,-4.76),(17.93,7.51,8.96),GREEN,12,.63)
    for i,(x,z,w,h) in enumerate([(-21,-2,6,5.24),(-13,-3,6,7.82),(-5,-5,7.62,8.72),
                                   (2,-4,5,6.25),(14,-.7,7.2,6.26),(19,-1,4.71,4.61),
                                   (11,3,5.25,3.94),(8.5,5.6,3.1,2.61),(17,4,3.56,2.77)]):
        rock(k,(x,0,z),(w,h,w*.91),80+i,LIME,n=10,green=.95 if i>=4 else .25)
    scree(k,bank,52,13,LIME,span=(-1.2,.86),size=(.82,2.36))
    scree(k,bank,57,9,LIME,span=(2.61,4.39),size=(.82,2.36))
    k.merge(daymark(),turn(-.28),(14.49,5.83,-.81))
    for i,(x,y,z,h,dx) in enumerate([(-23.3,1.21,2,8.45,-3.21),(-17.68,4.32,-6.7,9.56,-2.37),
                                      (-9.43,6.94,-6.6,9.17,2.96),(-3.1,6.56,-7.6,10.63,-4.36),
                                      (8.41,3.95,-2,9.17,1.31),(10.6,2.79,5.61,7.27,-2.73),
                                      (19.52,2.85,2.16,8.42,2.59)]):
        palm(k,(x,y,z),h,(dx,.44),481+i,1)
    for i,(x,y,z) in enumerate([(-23.4,1.35,2.53),(-21.4,1.16,4.61),(8.09,2.36,5.6),
                                (12.44,2.68,5.63),(18.27,2.86,1.71),(19.64,1.58,3.71),
                                (-13.17,4.36,.57),(.95,5.61,.06),(.26,5.23,1.17),
                                (-10.71,5.19,1.26),(-12.11,5.07,1.62),(2.66,4.68,.74)]):
        thicket(k,(x,y,z),1.47,521+i,5,True)
    buildings(k,bank)
    waterfront(k)
    bank.sand(k)
    bank.breakers(foam,2.72)
    bay.add("harbor",165,69.5,k)
    bay.add("surf",165,69.5,foam)
