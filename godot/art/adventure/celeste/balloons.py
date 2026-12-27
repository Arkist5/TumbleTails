"""The last post balloons float through the two quieter gaps in the skyline."""

import numpy as np

from embroidery import star, swallow
from silks import (BRASS, BRONZE, CARAMEL, GILT, GLOW, GOLD, HONEY, JADE, Kit, LIT, METAL, OUT,
                   PEARL, PORT, RUBY, TAU, WALNUT, WARM, WOOD, ZERO, cord, drum, mix, orb, polar,
                   sheet, smooth, spin, turn)


def welt(k,center,r,tint):
    n = 24
    profile = [(r,-.198),(r+.127,-.074),(r+.147,.081),(r,.209)]
    spin(k,center,profile,[BRASS,tint,GOLD,HONEY],n,uv=(.482,.212))


def envelope(k,ink,other,small):
    n = 10
    # Filled at the equator, stitched at every pole-to-pole seam.
    profile = np.array([[1.596,-8.576],[1.673,-8.23],[2.796,-7.179],
                        [4.371,-5.019],[5.726,-2.247],[6.284,.113],
                        [6.041,2.131],[5.144,4.053],[3.947,5.214],
                        [2.523,5.963],[.694,6.368],[0,6.423]])
    if small:
        profile = profile[[0,2,3,4,5,7,9,11]]
    r,y = profile.T
    for j in range(n):
        a = (j+np.linspace(0,1,3 if small else 6))*TAU/n
        crease = .5+.5*np.cos(n*a)
        v = polar(a,r[:,None]*(1-.076*crease),y[:,None])
        tint = ink if j%2 else other
        band = mix(tint,BRASS,.336*crease)
        red = smooth(-4.413,1.816,-y)
        dye = mix(band[None],ink,red[:,None]*.577)
        dye *= .907+.119*np.sin(a)[None,:,None]
        sheet(k,v,dye,(.539,.21),reverse=True)
        if not small:
            cord(k,v[:,0],.089,HONEY,4,False,(.661,.143))
    welt(k,(0,-5.356,0),4.19,PEARL)
    if not small:
        # The swag and its coins are raised clear of the envelope.
        a = np.linspace(0,TAU,n*6+1)
        y = -.417-1.349*np.abs(np.sin(.5*n*a))
        v = polar(a,np.interp(y,profile[:,1],profile[:,0])+.136,y)
        cord(k,v,.113,GOLD,5,False,(.56,.191))
        for q in v[:-1:6]:
            orb(k,q,(.33,.411,.343),GOLD,7,3,uv=(.439,.379))
    spin(k,(0,-8.496,0),[(1.464,-.437),(1.814,-.223),(1.893,.183),
                          (1.771,.461),(0,.331)],
         [BRONZE,BRASS,GILT,GOLD,BRONZE],14,uv=METAL)
    spin(k,(0,6.113,0),[(1.631,-.114),(1.406,.219),(.627,.529),(.293,.727),(0,1.079)],
         [BRASS,GOLD,BRASS,BRONZE,HONEY],10,uv=METAL)
    if not small:
        # A loose pennant identifies the leading courier in each flight.
        drum(k,(0,8.008,0),.141,3.171,BRASS,6,uv=METAL)
        swallow(k,(0,9.798,0),4.838,1.81,-1,ink)
        orb(k,(0,9.783,0),(.247,)*3,BRASS,7,3)


def basket(k,ink,small):
    spin(k,(0,-13.133,0),[(0,-1.216),(1.324,-1.088),(1.667,-.323),
                          (1.691,1.143),(1.921,1.287),(1.788,1.748),
                          (1.487,1.691),(1.326,.948),(0,.924)],
         [PORT,WALNUT,CARAMEL,ink,GOLD,BRASS,HONEY,BRONZE,WALNUT],10,uv=WOOD)
    for j in range(5):
        a = j*TAU/5
        p = polar(a,1.687,-11.738)
        q = polar(a,1.649,-8.454)
        cord(k,[p,q],.091,BRASS,4,False,WOOD)
        if not small:
            orb(k,p,.381*np.array([.74,1.11,.81]),GLOW,6,3,uv=(.311,.486))
    orb(k,(0,-9.144,0),(.621,.957,.621),GLOW,8,5,uv=LIT)
    if not small:
        star(k,(0,-13.073,1.794),.69,GILT,5,WARM)


def flight(sky,name,angle,radius,y,tint,other,escort,offset,span,period):
    site = sky.site(name,angle,radius,y)
    k = Kit()
    envelope(k,tint,other,False)
    basket(k,tint,False)
    for pos,scale,roll in escort:
        friend = Kit()
        envelope(friend,other,tint,True)
        basket(friend,other,True)
        k.merge(friend,turn(roll=roll)*scale,pos)
    site.moving(name,k,ZERO,OUT,hinge=(offset,0,0),amplitude=span,period=period)


def build(sky):
    flight(sky,"letters",-40.316,153,10.469,RUBY,PEARL,
           [((-17.866,-4.217,-12.087),.597,.064)],-72.4,.0277,12.417)
    flight(sky,"parcels",134.813,151,16.48,JADE,"ffc277",
           [((18.917,6.141,-21.213),.836,-.067),
            ((33.112,-3.782,-35.766),.476,.078)],83.7,.0317,16.76)
