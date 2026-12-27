"""The Islander's sewn flying-whale balloon. X runs along its spine to the nose."""
import math

import numpy as np

from embroidery import star
from silks import (BLACKBERRY, BRASS, BRONZE, CHINA, FRONT, GILT, GOLD, HONEY, ICE, INDIGO, INK,
                   JADE, Kit, LIGHT, LILAC, LIT, METAL, MINT, PEARL, PINK, PORT, ROSE, RUBY,
                   SATIN, SHELL, TAU, UP, WARM, WOOD, ZERO, cord, drum, mix, orb, sheet, smooth,
                   spin, turn, unit)

# Station, waterline, depth of the rounded flank, height of the cotton filling.
BODY = np.array([
    [-18.23,16.73,.17,.17],[-17.37,16.38,1.066,1.132],[-16.61,15.826,1.28,1.342],
    [-15.872,15.124,1.449,1.546],[-14.31,14.143,1.922,2.083],
    [-12.73,13.338,2.839,2.964],[-11.427,12.841,3.968,3.742],
    [-9.736,12.299,4.93,4.697],[-7.134,12.303,6.123,5.936],
    [-5.366,12.303,6.743,6.664],[-3.083,12.411,7.328,7.273],
    [-1.281,12.446,7.673,7.727],[.867,12.453,7.896,8.131],
    [3.518,12.522,7.912,8.358],[5.952,12.624,7.749,8.241],
    [7.999,12.645,7.34,7.85],[9.747,12.678,6.892,7.103],
    [11.54,12.637,6.016,6.184],[13.14,12.68,4.85,5.038],
    [14.628,12.661,3.019,3.211],[15.196,12.685,1.794,1.784],[15.561,12.728,0,0],
])
BLUEBELL = "2b8bbd"
SEAGLASS = "45cfc7"


def skin(x, a, offset=0):
    x,a = np.broadcast_arrays(x,a)
    waterline,z,y = (np.interp(x,BODY[:,0],col) for col in BODY[:,1:].T)
    padding = 1-.019*(.5+.5*np.cos(12*a))**2
    z = (z*padding+offset)*np.sin(a)
    y = waterline+(y*padding+offset)*np.cos(a)
    return np.stack([x,y,z],-1)


def body(k):
    x,a = np.meshgrid(BODY[:,0],np.arange(48)*TAU/48,indexing="ij")
    c = mix(SEAGLASS,INDIGO,.409+.397*np.cos(a))
    c = mix(c,BLUEBELL,.278+.122*np.cos(a*12))
    front = np.minimum(a,TAU-a)
    # The patchwork belly is a pale warm silk with a stitched seam.
    c = mix(c,PEARL,smooth(1.989,2.103,front))
    c = mix(c,MINT,.196*(.5+.5*np.cos(a*12))**2*smooth(1.96,2.2,front))
    sheet(k,skin(x,a),c,(.411,.107),wrap=True,reverse=True)
    for sign in (-1,1):
        line = 2.036*sign
        cord(k,skin(BODY[2:-1,0],line,.069),.093,HONEY,5,False,SATIN)
        for u in np.linspace(-12.29,11.657,23):
            cord(k,skin([u-.211,u+.222],sign*np.array([1.931,2.068]),.152),
                 .061,PEARL,4,False,WOOD)
    # The belts follow the two round sections of the envelope.
    for x in (-7.134,5.952):
        xs = np.array([-.625,-.47,-.416,-.293,0,.293,.416,.47,.625])
        xx,a = np.meshgrid(x+xs,TAU*np.arange(32)/32,indexing="ij")
        v = skin(xx,a,.206)
        sheet(k,v,[BRONZE,BRASS,GOLD,BRASS,RUBY,BRASS,GOLD,BRASS,BRONZE],
              (.674,.151),wrap=True,reverse=True)
        for sign in (-1,1):
            t = sign*1.313
            p = skin(x,t,.183)
            half = Kit()
            drum(half,ZERO,.887,.363,BRASS,10,FRONT,METAL)
            drum(half,(0,0,.197),.737,.131,PORT,10,FRONT,SATIN)
            star(half,(0,0,.286),.636,GILT,5,WARM)
            k.merge(half,turn(0 if sign>0 else math.pi,pitch=-.247),p)
            # The four mooring lines fork below the belly.
            p = skin(x,sign*2.267,.163)
            orb(k,p,(.411,)*3,HONEY,7,4,uv=METAL)
            for dx in (-1.019,1.019):
                shoe = np.array([x+dx,.287,sign*(3.371+.176*dx)])
                cord(k,[p,shoe],.127,BRASS,5,False,METAL)
            p = skin(x,sign*2.731,.121)
            cord(k,[p,(x*.35,.258,sign*3.392)],.089,HONEY,5,False,WOOD)


def plush_fin(k,path,wide,thick,tint):
    """Loft soft stuffed cross-sections, with a cord sewn along the leading edge."""
    spine = np.asarray(path)
    t = unit(np.gradient(spine,axis=0))
    n = unit(np.cross(t,UP))
    b = np.cross(n,t)
    a = np.arange(12)*TAU/12
    side = n[:,None]*np.asarray(wide)[:,None,None]*np.cos(a)[None,:,None]
    high = b[:,None]*np.asarray(thick)[:,None,None]*np.sin(a)[None,:,None]
    v = spine[:,None]+side+high
    c = mix(tint,SEAGLASS,.121+.293*(1+np.cos(a)[None,:]))
    sheet(k,v,c,(.314,.099),wrap=True)
    for j in (0,6):
        cord(k,v[:,j],.093,GOLD,5,False,SATIN)


def fins(k):
    pair = Kit()
    for side in (-1,1):
        stations = np.array([[-16.246,0,0],[-17.986,.019,.673],[-18.693,.031,1.859],
                             [-19.276,.098,3.231],[-19.778,.012,4.641],
                             [-19.466,-.21,6.173],[-18.973,-.38,7.217]])
        stations[:,2] *= side
        plush_fin(pair,stations,[.711,1.837,1.977,1.743,1.146,.746,.037],
                  [1.162,.952,.79,.62,.476,.227,.021],BLUEBELL)
        stations = np.array([[-.14,10.841,6.768],[-.897,10.323,7.64],[-2.171,9.824,8.518],
                             [-3.612,9.64,9.314],[-4.816,9.858,10.101],
                             [-5.782,10.511,10.416],[-6.176,10.857,10.616]])
        stations[:,2] *= side
        plush_fin(k,stations,[1.72,2.319,2.147,1.73,1.137,.557,.029],
                  [.621,.879,.816,.759,.581,.283,.047],INDIGO)
    k.merge(pair,turn(pitch=-.594,roll=-.193),at=(-.264,13.792,0))


def features(k):
    for sign in (-1,1):
        a = 1.589*sign
        center = skin(10.981,a,.041)
        patch = Kit()
        orb(patch,ZERO,(1.109,1.166,.344),BLUEBELL,12,5,uv=SATIN)
        orb(patch,(0,0,.252),(.843,.957,.383),INK,12,5,uv=CHINA)
        orb(patch,(-.228,.373,.536),(.294,.333,.14),LIGHT,8,4,uv=LIT)
        orb(patch,(.284,-.281,.58),(.109,.124,.077),ICE,7,3,uv=WARM)
        k.merge(patch,turn(.493 if sign>0 else math.pi-.493),center)
        p = skin(9.368,sign*1.803,.128)
        orb(k,p,(1.198,.691,.167),PINK,10,4,
            turn(.32 if sign>0 else math.pi-.32,pitch=.218),(.44,.139))
        for j in (-1,0,1):
            q = skin(9.46+.386*j,sign*(1.749+.018*j),.283)
            orb(k,q,(.123,.229,.108),ROSE,6,3,turn(roll=-.547))
        # A crescent smile follows the curvature on the underside of the muzzle.
        u = np.linspace(0,1,14)
        x = 12.237+2.726*u
        path = skin(x,sign*(1.721+.171*np.sin(u*1.94)),.167)
        cord(k,path,.132,PORT,6)
        orb(k,path[0],(.197,)*3,PORT,7,3)
        # Scattered, embroidered stars pick out the largest fabric panel.
        for x,a,r in [(1.571,1.129,.931),(-1.467,1.334,.436),
                      (-3.436,1.167,.276),(2.968,1.456,.351),(3.784,.954,.281)]:
            badge = Kit()
            star(badge,ZERO,r,GILT,4,(.426,.317))
            k.merge(badge,turn(0 if sign>0 else math.pi,pitch=a-math.pi*.5),
                    skin(x,a*sign,.193))
    # A tiny brass valve and a collar of warm air at the crown of the envelope.
    spin(k,(3.214,20.473,0),[(1.213,-.313),(1.318,.144),(.941,.378),(.78,.481),
                             (.69,.876),(.917,1.276),(.863,1.592),(.535,1.682),(0,1.414)],
         [BRONZE,GOLD,BRASS,BRONZE,JADE,GOLD,HONEY,PORT,BLACKBERRY],14,uv=METAL)
    for i,(x,y,z,r) in enumerate([(3.214,22.686,0,.479),(3.064,23.629,.053,.673),
                                  (2.893,24.828,.138,.914),(2.13,25.431,.209,.711),
                                  (3.614,25.753,.219,.786),(1.947,26.737,.42,.277)]):
        orb(k,(x,y,z),(r,r,r*.88),mix(SHELL,LILAC,.389+.045*i),9,5,uv=(.29,.279))


def build_whale():
    k = Kit()
    body(k)
    fins(k)
    features(k)
    return k
