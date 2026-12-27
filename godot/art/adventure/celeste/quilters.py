"""Two thimble mills with reversible quilt sails on the western cloud farms."""
import math

import numpy as np

from embroidery import cushion, dome, ports, star, window
from silks import (BLUE, BRASS, BRICK, BRONZE, CHERRY, CHINA, CORAL, CRIMSON, DEEP, FRONT, GILT,
                   GLOW, GOLD, HONEY, IDENTITY, INDIGO, IRIS, JADE, Kit, LIT, METAL, MINT, NAVY,
                   OUT, PATINA, PEARL, PLUM, PORT, ROSE, RUBY, SATIN, SHELL, TAU, VIOLET, WALNUT,
                   WOOD, ZERO, block, cord, drum, hoop, joist, mix, orb, pane, plaque, polar,
                   sheet, spin, turn)

HUB = np.array([0,29.276,10.467])
BUTTON_HOLE = "331530"


def blade(k, patches):
    """A twisted patchwork vane. Stitch across the seam, not along the wind."""
    def bend(u,t):
        u,t = np.broadcast_arrays(np.asarray(u),np.asarray(t))
        x = -.463+u*(2.31+3.36*t)
        y = 3.831+11.416*t-.738*u*t
        z = (u-.566)*1.248+.416*np.sin(u*math.pi)+.243*np.sin(t*TAU+.561*u)
        return np.stack([x,y,z],-1)

    for i in range(2):
        for j in range(3):
            u,t = np.meshgrid(np.linspace(i/2,(i+1)/2,4),np.linspace(j/3,(j+1)/3,4))
            v = bend(u,t)
            # Each square has a soft centre and a raised seam around its neighbours.
            bump = np.sin(math.pi*(2*u-i))*np.sin(math.pi*(3*t-j))
            v[...,2] += .211*bump
            dye = mix(patches[(2*i+j)%len(patches)],SHELL,.144*bump)
            sheet(k,v,dye,(.53,.076),reverse=True,back=True)
    u = np.linspace(0,1,9)
    for t in (0,1/3,2/3,1):
        cord(k,bend(u,t),.119,HONEY,4,False,METAL)
    for t in (0,.5,1):
        cord(k,bend(t,u),.124,BRASS if t==0 else HONEY,4,False,WOOD)
    # The spar runs to the tip from the bearing, complete with its brass ferrule.
    block(k,(-.421,7.721,-.647),(.611,15.213,.741),WALNUT,uv=WOOD)
    block(k,(-.421,8.09,-.309),(.303,14.283,.227),BRASS,uv=METAL)
    drum(k,(-.421,15.183,-.647),.552,.674,GOLD,7,uv=METAL)
    for j in range(3):
        pos = bend(.745,(j+.5)/3)+[0,0,.34]
        badge = Kit()
        star(badge,ZERO,.632,GILT,4,(.417,.257))
        k.merge(badge,turn(-.113),pos)


def pinwheel(patches):
    k = Kit()
    a = Kit()
    blade(a,patches)
    for j in range(4):
        k.merge(a,turn(roll=TAU*j/4))
    # A four-hole mother-of-pearl button closes each axle.
    spin(k,ZERO,[(0,-1.62),(1.921,-1.62),(2.263,-1.037),(2.341,-.431),
                 (2.197,.361),(2.041,.499),(1.764,.353),(1.562,.173),(0,.173)],
         [BRONZE,BRASS,HONEY,GOLD,GILT,PEARL,HONEY,RUBY,CHERRY],20,basis=FRONT,uv=CHINA)
    for x in (-.577,.577):
        for y in (-.577,.577):
            drum(k,(x,y,.296),.327,.262,BUTTON_HOLE,8,FRONT,SATIN)
    for sign in (-1,1):
        cord(k,[(-.599,.597*sign,.336),(-.323,.331*sign,.727),(0,0,.747),
                (.323,-.327*sign,.654),(.578,-.593*sign,.341)],.147,PEARL,5,False,WOOD)
    return k


def thimble(tint,roof,ink):
    k = Kit()
    # A broad band of dimpled enamel turns into a spool just below the eaves.
    spin(k,ZERO,[(9.118,-.549),(9.316,.41),(9.074,1.392),(8.764,1.941),
                 (8.011,3.346),(7.274,12.441),(7.719,13.127),(7.184,14.449),
                 (6.338,21.393),(6.711,21.887),(6.867,22.776),
                 (6.094,23.127),(5.993,30.744),(6.976,30.549),(7.152,31.796),(0,32.121)],
         [BRONZE,BRASS,GILT,HONEY,ink,tint,BRASS,HONEY,tint,BRASS,HONEY,
          INDIGO,ink,BRASS,GOLD,NAVY],20,uv=CHINA)
    # Five warm bays face the western lantern walk.
    for a in np.linspace(-1.621,1.621,7):
        p = Kit()
        window(p,ZERO,1.872,5.523,rich=True,energy=.528)
        k.merge(p,turn(a,pitch=-.083),polar(a,8.094,4.77))
    for a in np.linspace(-1.349,1.349,6):
        joist(k,polar(a,8.062,3.13),polar(a,7.32,12.64),.396,.443,HONEY)
    for j in range(3):
        for a in np.linspace(-1.771,1.771,12):
            angle = a+j*.159
            p = polar(angle,7.086-.196*j,15.94+j*2.097)
            drum(k,p,.611,.332,BRASS,7,turn(angle) @ FRONT,METAL)
            drum(k,p+polar(angle,.174),.49,.246,ink,7,turn(angle) @ FRONT,CHINA)
    for j in range(9):
        a = (j-4)*.427
        drum(k,polar(a,6.027,26.817),.404,8.763,JADE,7,uv=CHINA)
    ports(k,(0,24.367,0),6.074,np.linspace(-1.409,1.409,8),1.118,4.604,energy=.417)
    dome(k,(0,31.817,0),6.915,8.841,roof,silhouette="bell",flutes=8)
    # Fixed spindle stops just short of the turning button.
    drum(k,(0,HUB[1],7.112),1.298,3.421,BRASS,12,FRONT,METAL)
    return k


def gables(k,tint):
    # Small glazier's cottages huddle under the arc of the sails.
    block(k,(0,3.256,0),(7.437,6.544,8.318),SHELL,bevel=.291)
    plaque(k,[(-3.68,6.163),(3.68,6.163),(0,10.618)],ZERO,8.143,tint,BRICK)
    for sign in (-1,1):
        joist(k,(0,10.74,0),(sign*4.557,5.778,0),.651,9.346+.071*sign,tint)
        joist(k,(0,10.943,4.63),(sign*4.636,5.789,4.63),.382,.531+.063*sign,HONEY)
        block(k,(sign*3.433,3.26,4.119),(.412,6.467,.318),BRICK,uv=WOOD)
        window(k,(sign*2.139,1.93,4.224),1.281,3.106,energy=.557)
        pane(k,sign*2.139,3.716,4.338,.127,2.771,BRICK)
    block(k,(0,2.177,4.17),(1.919,4.479,.539),WALNUT,bevel=.193)
    block(k,(0,6.204,4.15),(7.718,.527,.483),BRASS)
    drum(k,(0,7.576,4.16),.734,.328,GLOW,9,FRONT,LIT)
    block(k,(-2.128,8.026,-2.046),(1.613,4.761,1.743),BRICK)
    block(k,(-2.128,10.634,-2.046),(2.156,.781,2.261),BRASS)


def wool(k,tint):
    orb(k,ZERO,(1,1,1),tint,10,6,uv=SATIN)
    # A little bundle with two winds crossing over its coloured core.
    for angle in (.736,-.931):
        for y in (-.28,.067,.424):
            basis = turn(.241,pitch=.214,roll=angle)
            hoop(k,basis @ [0,y,0],math.sqrt(1-y*y)*.983,.091,
                 mix(tint,PEARL,.143),9,basis,4,WOOD)


def ground(k):
    cushion(k,ZERO,37.432,20.219,9.746,INDIGO,BRASS,18)
    spin(k,(0,-.616,0),[(37.076,-1.571),(37.116,-.243),(36.691,.434),
                         (35.513,.763),(28.729,.958),(0,.958)],
         [BRASS,BRONZE,GOLD,PATINA,JADE,INDIGO],40,(1,1,.536),uv=CHINA)
    for x,y,z,s,angle,tint in [
            (-24.148,0,2.031,.874,.334,CRIMSON),
            (-3.427,0,3.682,1.074,-.173,PORT),
            (5.236,0,4.67,.876,.091,VIOLET),
            (26.074,0,4.873,.811,-.227,CRIMSON)]:
        house = Kit()
        gables(house,tint)
        k.merge(house,turn(angle)*s,(x,y,z))
    for j,(x,z,r,tint) in enumerate([
            (-26.796,8.236,2.771,RUBY),(-21.527,10.71,3.486,VIOLET),
            (-16.713,13.713,2.327,PATINA),(1.096,11.823,2.897,ROSE),
            (6.839,11.537,1.627,HONEY),(19.018,10.352,3.134,INDIGO)]):
        ball = Kit()
        wool(ball,tint)
        k.merge(ball,turn(.181*j)*r,(x,.917*r,z))
    # A long loose end, ready for the next roll of cloth.
    line = np.array([[-22.39,2.05,12.7],[-21.48,1.361,13.667],[-19.38,.659,14.482],
                     [-16.74,.433,15.129],[-12.375,.611,15.168],[-7.989,.624,14.567],
                     [-5.373,.349,15.273],[-5.636,.643,16.478],[-10.641,.751,17.571],
                     [-12.784,.167,18.171],[-13.86,-1.242,18.964],[-13.86,-3.48,19.42],
                     [-12.779,-5.471,19.691],[-10.221,-7.817,19.33]])
    cord(k,line,.218,IRIS,6,True,SATIN)


def build(sky):
    site = sky.site("windmills",-108.91,122,-28.34)
    plinth = Kit()
    ground(plinth)
    site.add(plinth)
    for name,x,z,scale,angle,speed,base,roof,ink,patches in [
            ("rose_sails",-13.646,-1.65,1,.437,-.227,IRIS,PLUM,INDIGO,
             [CRIMSON,CORAL,PEARL,ROSE]),
            ("mint_sails",15.317,-2.381,.767,-.571,.283,BLUE,JADE,DEEP,
             [PATINA,MINT,PEARL,JADE])]:
        pos = (x,0,z)
        site.add(thimble(base,roof,ink),pos,IDENTITY*scale)
        site.light((x,9.641*scale,7.476*scale+z),12.37,.963)
        site.light((x,29.886*scale,18*scale+z),28.3*scale,.926,"ffdfc0")
        site.moving(name,pinwheel(patches),pos+scale*HUB,OUT,turn(roll=angle)*scale,speed=speed)
