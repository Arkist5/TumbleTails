"""A lantern harbour and a flying miniature of the Islander."""
import math

import numpy as np

from cetacean import build_whale
from embroidery import cushion, dome, pendant, star, swallow, window
from palace import paw
from silks import (BRASS, BRICK, BRONZE, CARAMEL, CHERRY, CHINA, COPPER, CRIMSON, DEEP, FRONT,
                   GILT, GLOW, GOLD, HONEY, HOT, INDIGO, INK, JADE, Kit, LIGHT, LIT, METAL, NAVY,
                   OUT, PARCHMENT, PEARL, PORT, ROSE, RUBY, SATIN, SHELL, TAU, WALNUT, WARM,
                   WOOD, ZERO, block, cord, drum, hoop, joist, lathe, mix, orb, plaque, polar,
                   ring, sheet, smooth, spin, tones, turn)

# Plank stations, depth to the rail, height of the rail above deck level.
HULL = np.array([[-12.44,2.617,1.183],[-11.916,3.197,1.037],[-9.948,3.827,.927],
                 [-8.127,4.019,.689],[-6.305,4.081,.364],[-3.743,4.061,.193],
                 [.461,3.979,.141],[4.637,3.936,.167],[7.284,3.594,.348],
                 [9.811,2.921,.673],[11.761,1.474,1.12],[12.986,.112,1.682]])


def hull(k):
    x,w,h = HULL.T
    profile = np.array([[.994,.012,-5.616],[1.05,.121,-5.318],[1.032,.427,-4.787],
                        [1.042,.819,-3.403],[1.049,.901,-3.119],[1.043,.941,-2.934],
                        [1.017,.991,-1.353],[1.016,1,-1.189],[1,1,-.764],[1,.978,-.093],
                        [1.028,1.058,.027],[1.018,1.063,.301],[1,1.017,.438]])
    vertical = h+profile[:,2:3]+.812*(x/12)**4
    along = x*(.964+.017*profile[:,2:3])*profile[:,0:1]
    athwart = w*profile[:,1:2]
    pigment = [INK,PORT,CHERRY,CARAMEL,GOLD,BRONZE,NAVY,BRASS,GOLD,JADE,BRASS,GOLD,HONEY]
    port = np.stack([along,vertical,athwart],-1)
    uv = np.asarray([WOOD,WOOD,WOOD,WOOD,METAL,WOOD,CHINA,METAL,METAL,CHINA,WOOD,
                     METAL,SATIN])[:,None]
    for side in (-1,1):
        board = port*[1,1,side]
        sheet(k,board,pigment,uv,reverse=side>0)
        # Golden portholes and a pair of lantern rails just beyond the bow.
        for x0 in np.linspace(-8.627,8.39,9):
            if abs(x0)<1:
                continue
            y = np.interp(x0,along[6],vertical[6])-.594
            z = np.interp(x0,along[6],athwart[6])-.031
            ring(k,(x0,y,z*side),.71,.201,.317,HONEY,10)
            drum(k,(x0,y,(z+.031)*side),.576,.219,GLOW,10,FRONT,(0,.463))
        for j,(x0,h0) in enumerate([(-9.816,2.881),(8.334,2.169)]):
            z = np.interp(x0,along[-1],athwart[-1])*side
            y = np.interp(x0,along[-1],vertical[-1])
            drum(k,(x0,y+h0/2-.177,z),.141,h0,BRASS,7,uv=METAL)
            pendant(k,(x0,y+h0+.78,z),.604,GLOW,.529,ornate=True)
            orb(k,(x0,y+h0+.73,z),(.268,)*3,GILT,7,4,uv=METAL)
        # The paw on a red roundel is shared with the keep.
        paw_side = Kit()
        paw(paw_side,ZERO,1.437)
        for j in (-1,1):
            path = np.array([[.941,-.17,.01],[1.958,-.251,0],[2.875,-.061,-.079],
                              [3.512,.327,-.163],[3.802,.643,-.176]])
            path[:,0] *= j
            cord(paw_side,path,.246,GOLD,5,True,METAL)
        k.merge(paw_side,turn(0 if side>0 else math.pi),(0,-.569,4.259*side))
    # Close the ends, and deck over the beam.
    for i in (0,-1):
        v = port[:,i]
        shape = np.stack([v*[1,1,-1],v],1)
        sheet(k,shape,tones(*pigment),SATIN,reverse=i==0)
    sheet(k,np.stack([port[-1]*[1,1,-1],port[-1]]),CARAMEL,WOOD)
    for j in (-7.134,5.952):
        for side in (-1,1):
            drum(k,(j,.814,3.491*side),.268,.773,GOLD,6,uv=METAL)
    block(k,(0,-4.816,0),(14.127,1.046,.821),WALNUT,bevel=.159)


def stern(k):
    spin(k,(-9.973,.917,0),[(2.113,.027),(2.153,.776),(2.006,2.974),
                            (2.287,3.196),(2.367,3.651),(2.319,3.852),(0,3.85)],
         [BRONZE,COPPER,JADE,BRASS,GOLD,NAVY,INDIGO],12,(1,1,1.426),uv=CHINA)
    for side in (-1,1):
        w = Kit()
        window(w,ZERO,.994,1.774,energy=.519)
        k.merge(w,turn(0 if side>0 else math.pi),(-9.954,2.099,3.071*side))
    # The ensign sits over the stern with a spar flying out into the breeze.
    cord(k,[(-11.484,3.598,0),(-13.41,8.612,0)],.131,BRASS,7,False,METAL)
    swallow(k,(-13.327,8.368,0),6.219,2.017,-1,RUBY)
    orb(k,(-13.442,8.768,0),(.347,)*3,GOLD,7,4,uv=METAL)
    # Turned scroll under the bowsprit, with a brass bell on the last link.
    path = [(8.614,-1.63,0),(11.629,-.832,0),(13.72,.678,0),
            (14.747,2.319,0),(14.864,3.46,0),(14.528,3.988,0),
            (13.967,4.091,0),(13.463,3.562,0)]
    cord(k,path,.397,BRASS,8,True,METAL)
    joist(k,(10.427,1.194,0),(17.594,5.257,0),.389,.514,GOLD)
    pendant(k,(17.197,4.924,0),.697,GLOW,.584,ornate=True)
    for s in (-1,1):
        cord(k,[(9.517,.737,s*2.842),(15.073,2.588,s*.881),(17.336,4.984,0)],
             .097,BRASS,5,False,METAL)


def ship():
    k = build_whale()
    hull(k)
    stern(k)
    return k


def beacon(k):
    # A brick-candy lighthouse, with a choice of warm and cool reflected stripes.
    y = np.array([-.49,1.613,2.872,4.446,21.394,22.681,23.815,24.319,24.596])
    r = np.array([7.617,7.613,6.761,6.18,4.516,4.681,5.844,5.891,5.342])
    spin(k,ZERO,lathe(r[:4],y[:4]),[PORT,BRONZE,BRASS,PARCHMENT],24,uv=CHINA)
    spin(k,ZERO,lathe(r[4:],y[4:]),[SHELL,BRONZE,BRASS,GOLD,BRONZE],24,uv=CHINA)
    a,t = np.meshgrid(TAU*np.arange(24)/24,np.linspace(y[3],y[4],23))
    band = a-(t-y[3])*math.pi/(y[4]-y[3])
    c = mix(CRIMSON,ROSE,.236+.227*np.cos(2*a))
    d = mix(c,PEARL,smooth(-.27,.131,np.sin(2*a)))
    sheet(k,polar(band,np.interp(t,y,r),t),d,SATIN,wrap=True,reverse=True)
    for q in [3,4]:
        drum(k,(0,y[q],0),r[q]+.16,.356,BRASS,24,uv=METAL)
    for a,t in [(-.639,8.617),(.387,13.239),(-.261,17.468)]:
        hole = Kit()
        ring(hole,ZERO,1.064,.294,.526,BRASS,14)
        drum(hole,ZERO,.886,.443,GILT,12,FRONT,(0,.561))
        k.merge(hole,turn(a,pitch=-.084),polar(a,np.interp(t,y,r)+.306,t))

    # Crown lantern, complete with the catwalk and the low glass roof.
    spin(k,(0,24.373,0),[(4.413,0),(4.533,.581),(4.453,1.114),(4.041,5.238),
                           (4.519,5.638),(4.922,6.153),(4.728,6.894),(0,6.964)],
         [BRONZE,BRASS,GLOW,LIGHT,GILT,BRASS,JADE,INDIGO],16,
         uv=np.asarray([METAL,METAL,LIT,HOT,WARM,METAL,CHINA,WOOD])[:,None])
    for j in range(12):
        a = TAU*j/12
        drum(k,polar(a,4.312,27.76),.217,6.033,BRONZE,6,uv=METAL)
        drum(k,polar(a,5.816,25.689),.117,2.557,HONEY,6,uv=METAL)
    hoop(k,(0,26.847,0),5.812,.157,HONEY,24,sides=5,uv=METAL)
    dome(k,(0,31.264,0),4.817,5.042,INDIGO,flutes=7,silhouette="round")
    drum(k,(0,38.403,0),.134,4.646,BRASS,7,uv=METAL)
    swallow(k,(0,40.348,0),8.48,2.94,-1,RUBY)
    orb(k,(0,40.696,0),(.399,)*3,GILT,7,4,uv=METAL)


def boathouse(k):
    """A little covered customs shed behind the end of the pier."""
    w = 5.141
    block(k,(0,3.917,0),(w*2,7.837,8.073),JADE,bevel=.247,uv=CHINA)
    plaque(k,[(-w,7.705),(w,7.705),(0,11.876)],ZERO,8.041,DEEP,WALNUT)
    for side in (-1,1):
        joist(k,(0,11.986,0),(side*6.137,7.097,0),.628,9.531+.071*side,CHERRY)
        for j in range(5):
            z = j*2.224-4.448
            joist(k,(0,12.239,z),(side*6.146,7.311,z),.462,.464+.053*side,GOLD)
        window(k,(side*2.943,3.641,4.051),1.993,3.084,rich=True)
        block(k,(side*4.847,3.917,4.057),(.47,7.84,.423),BRASS,uv=METAL)
    block(k,(0,7.498,4.128),(10.473,.529,.427),HONEY,uv=WOOD)
    # Mooring ring picked out on the gable.
    ring(k,(0,9.178,4.138),1.194,.337,.357,GOLD,14)
    drum(k,(0,9.178,4.103),.913,.176,INDIGO,14,FRONT,CHINA)
    star(k,(0,9.178,4.267),.686,LIGHT,4,WARM)
    block(k,(0,2.638,4.219),(2.844,5.268,.338),WALNUT,bevel=.116)
    window(k,(0,3.01,4.415),1.472,1.967,energy=.384)
    for i in range(9):
        x = (i-4)*1.126
        c = PEARL if i%2 else RUBY
        v = np.stack([np.array([(x-.563,7.319,4.158),(x+.563,7.319,4.158)]),
                      np.array([(x-.563,6.666,5.507),(x+.563,6.666,5.507)]),
                      np.array([(x-.563,6.413,6.524),(x+.563,6.413,6.524)]),
                      np.array([(x-.563,5.714,6.543),(x+.563,5.714,6.543)])])
        sheet(k,v,c,SATIN,back=True)
        orb(k,(x,5.691,6.51),(.554,.409,.137),c,8,4,uv=SATIN)


def moorings(k):
    w = 7.49
    left = -16
    posts = left+np.arange(6)*w
    for x in np.linspace(left,posts[-1],21):
        block(k,(x,-21.116,8.458),(1.843,.82,8.812),CARAMEL,uv=WOOD)
    for x in posts:
        for z in (4.517,12.263):
            drum(k,(x,-23.375,z),.48,8.736,WALNUT,8,uv=WOOD)
            drum(k,(x,-19.161,z),.621,.477,BRASS,9,uv=METAL)
        orb(k,(x,-18.907,12.263),(.42,.353,.42),GILT,7,4,uv=(.574,.278))
    for z in (4.516,12.264):
        block(k,(posts.mean(),-21.696,z),(w*5+1.79,.967,.742),WALNUT,uv=WOOD)
    for x in posts[:-1]:
        for side in (-1,1):
            joist(k,(x+3.74,-22.07,12.26),(x+3.74+side*3.76,-27.181,12.26),
                  .697,.658+.086*side,BRICK)
        t = np.linspace(0,1,9)
        path = np.stack([x+t*w,-19.44-4*t*(1-t),t*0+12.278],-1)
        cord(k,path,.126,HONEY,4,False,WOOD)
        joist(k,path[4],path[4]+[0,0,.747],.149,.21,BRASS)
        pendant(k,path[4]+[0,0,.747],.651,GLOW,.584)
    for x,z in [(7.84,6.621),(14.991,9.216),(18.837,6.733)]:
        block(k,(x,-19.241,z),(3.271,2.93,3.109),BRICK,bevel=.143)
        for dx in (-.97,.97):
            block(k,(x+dx,-19.241,z),(.331,3.144,3.324),HONEY)
        joist(k,(x-1.427,-20.583,z+1.577),(x+1.427,-17.961,z+1.577),.361,.213,CARAMEL)
    for x in [-.466,2.604]:
        spin(k,(x,-20.71,8.191),[(1.13,0),(1.237,.382),(1.367,1.388),
                                 (1.281,2.897),(1.257,3.277),(1.031,3.532),(0,3.532)],
             [WALNUT,BRONZE,CARAMEL,BRICK,WALNUT,BRONZE,CARAMEL],10,uv=WOOD)
        for y in (-20.019,-17.827):
            drum(k,(x,y,8.191),1.376,.29,BRASS,10,uv=METAL)


def jetty(k):
    cushion(k,(0,-26.58,0),35.347,18.68,8.793,JADE,BRASS,17)
    spin(k,(0,-26.71,0),[(33.31,-.581),(33.136,.423),(32.771,.726),(0,.727)],
         [WALNUT,BRASS,CARAMEL,BRICK],40,(1,1,.52),uv=CHINA)
    light = Kit()
    beacon(light)
    k.merge(light,at=(-21.086,-25.887,-1.241))
    # A protected timber landing beyond the beacon.
    moorings(k)
    shed = Kit()
    boathouse(shed)
    k.merge(shed,turn(-.093),(-8.833,-25.942,-.967))


def build(sky):
    site = sky.site("skyhaven",171.86,108)
    dock = Kit()
    jetty(dock)
    site.add(dock)
    site.light((-21.086,1.471,-1.241),15.741,1.284,"ffbf71")
    site.moving("islander",ship(),(8.466,-8.216,11.671),OUT,turn(-.284),
                hinge=(-67,0,0),amplitude=.02417,period=9.43)
