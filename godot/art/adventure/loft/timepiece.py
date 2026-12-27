"""The double-bell grandfather clock above the north gallery."""
import math

import numpy as np

from wheels import train
from workshop import (BRASS, BRONZE, CEDAR, CHERRY, COPPER, CREAM, DEEP, ENAMEL, FRONT, GILT,
                      GOLD, HONEY, INK, IVORY, Kit, MAHOGANY, METAL, MIDNIGHT, MILK, MINT,
                      PETROL, RED, TAU, TEAL, WOOD, arch, archivolt, block, cord, drum, hoop,
                      orb, plaque, rim, ring, spin, sunstar, turn)

Y = 11.71
Z = 7.11


def cabinet(k):
    # The clock recedes behind its pendulum. Inside the opening a
    # lacquered panel fades into dark plum above the velvet pedestal.
    arch(k,(0,-7.13,.44),8.64,18.35,MAHOGANY)
    archivolt(k,(0,-7.11,.51),8.53,18.35,.67,2.63,CEDAR,uv=WOOD)
    archivolt(k,(0,-6.66,.88),5.36,13.64,1.16,4.77,PETROL,uv=ENAMEL)
    arch(k,(0,-6.67,1.913),4.61,9.41,MIDNIGHT)
    for s in (-1,1):
        for offset in (1.43,2.83,3.78):
            block(k,(offset*s,-.36,2.14),(.143,12.54,.24),DEEP)
        shape = [(.93,-6.49),(.91,-5.58),(.76,-5.09),(.86,-4.79),(.83,-4.42),
                 (.532,-3.77),(.46,.24),(.57,1.38),(.93,2.16),(.81,2.59),(.69,2.73),
                 (.61,4.21),(.91,4.32),(.93,5.5)]
        spin(k,(s*4.53,0,5.39),shape,[BRONZE,GOLD,TEAL,MINT,DEEP,TEAL,PETROL,TEAL,
                                         DEEP,BRASS,GILT,TEAL,BRASS,BRONZE],10,uv=ENAMEL)
        for y,r in [(-5.41,.934),(-4.41,.88),(1.72,.83),(4.22,1.03)]:
            drum(k,(s*4.53,y,5.42),r,.28,GOLD,11,uv=METAL)
        for i in range(4):
            sunstar(k,(s*(2.21+.51*(i%2)),-4.52+i*2.03,2.69),
                    .281 if i%2 else .39,BRASS,4,.33,(0,.13))
        # Two little brass volutes under the outer hubs tie the case into
        # the plinth. They sit behind the sweep of the brass wheels.
        path = np.array([[4.91,-6.41,4.83],[6.71,-6.21,4.91],[7.981,-5.03,4.89],
                         [8.071,-4.09,4.86],[7.461,-3.81,4.79],[7.118,-4.23,4.82]])
        path[:,0] *= s
        cord(k,path,.274,BRASS,7,True,METAL)
        block(k,(s*8.14,-2.97,2.89),(.51,8.592,.584),BRONZE,bevel=.073,uv=METAL)
        for i in range(4):
            orb(k,(s*(.961+i*1.19),-6.324,7.894),(.151,.141,.108),GILT,6,3,uv=METAL)
    for y,w,h,d,shade in [(-7.21,12.83,.852,8.83,MAHOGANY),(-6.81,12.46,.331,8.42,GOLD),
                          (-6.29,11.29,.79,7.83,PETROL),(-5.86,11.43,.287,7.94,HONEY)]:
        block(k,(0,y,d/2),(w,h,d),shade,bevel=.12,uv=METAL if shade==GOLD else WOOD)


def bell():
    k = Kit()
    spin(k,(0,0,0),[(0,.66),(2.49,.63),(3.16,-.28),(3.23,-.197),(3.32,.03),
                    (3.23,.36),(2.98,.48),(2.77,1.36),(2.25,2.07),(1.44,2.51),
                    (.671,2.71),(0,2.73)],
         [BRONZE,CHERRY,MAHOGANY,HONEY,GOLD,GILT,CHERRY,RED,RED,"e88755",CHERRY,COPPER],
         20,uv=ENAMEL)
    drum(k,(0,2.61,0),.884,.42,BRASS,12,uv=METAL,bevel=.121)
    hoop(k,(0,.629,0),2.957,.081,BRASS,20,sides=5,uv=METAL)
    orb(k,(0,3.29,0),(.527,.62,.527),GOLD,10,5,uv=METAL)
    drum(k,(0,-1.89,0),.376,4.92,BRASS,8,uv=METAL)
    return k


def tapper():
    """Bell hammer coupled to the pendulum's escapement."""
    k = Kit()
    drum(k,(0,1.16,0),.121,2.53,CEDAR,7)
    drum(k,(0,2.383,0),.313,1.843,BRASS,10,basis=turn(roll=math.pi/2),
         uv=METAL,bevel=.073)
    for s in (-1,1):
        orb(k,(s*.888,2.381,0),(.319,.421,.421),GILT,9,5,uv=METAL)
    drum(k,(0,0,0),.343,.781,BRONZE,10,FRONT,METAL)
    drum(k,(0,0,.412),.213,.211,GILT,8,FRONT,METAL)
    return k


def chimes(k):
    dome = bell()
    for s in (-1,1):
        k.merge(dome,turn(0,.26,-s*.54),(s*5.78,19.53,6.42))
        # The rolled walnut scrolls beneath the bells support their axles.
        path = np.array([[4.52,16.2,2.86],[7.61,18.19,2.91],[8.71,20.45,3.19],
                         [8.58,21.45,3.53],[7.72,21.97,3.87],[6.93,21.55,4.26]])
        path[:,0]*=s
        cord(k,path,.391,CEDAR,8,True,WOOD)
    drum(k,(0,20.87,6.67),.46,5.88,BRONZE,9,uv=METAL)
    drum(k,(0,22.12,6.67),.82,.61,GOLD,10,uv=METAL,bevel=.14)
    for s in (-1,1):
        hoop(k,(s*1.353,23.98,6.67),1.419,.414,GOLD,19,FRONT,7,METAL)


def faceplate(k):
    # Twelve pearl shoulders and forty-eight small inlaid marks.
    boss = Kit()
    spin(boss,(0,0,0),[(0,-3.82),(7.77,-3.68),(8.22,-2.85),(8.37,-1.73),
                       (8.27,-.49),(7.94,-.26),(7.71,-.15),(7.24,.134),
                       (7.02,.217),(6.97,.41),(6.78,.61),(0,.61)],
         [INK,MAHOGANY,TEAL,DEEP,TEAL,GOLD,GOLD,TEAL,MINT,BRASS,GILT,BRONZE],
         48,basis=FRONT,uv=ENAMEL)
    ring(boss,(0,0,.493),7.48,.43,.34,CHERRY,48,uv=ENAMEL)
    rim(boss,(0,0,.641),7.168,.468,.61,GOLD,48)
    # Enamel dial. The cutouts behind the hands form a loose flower.
    spin(boss,(0,0,.75),[(6.78,0),(6.29,.016),(5.43,.03),(4.91,.043),
                         (4.83,.038),(3.14,.046),(0,.05)],
         [INK,MIDNIGHT,PETROL,DEEP,MIDNIGHT,PETROL,DEEP],48,basis=FRONT)
    ring(boss,(0,0,.809),4.97,.066,.068,BRASS,48)
    for j in range(60):
        a = j*TAU/60
        x,y = math.cos(a),math.sin(a)
        if j%5:
            block(boss,(6.24*x,6.24*y,.82),(.351,.098,.146),CREAM,turn(roll=a),uv=(0,.24))
            continue
        # A shorter diamond for each quarter, capped by a small lamp.
        if j%15:
            shape = [[.13,-.19],[.69,0],[.13,.19],[-.54,0]]
            ink = IVORY
        else:
            shape = [[.16,-.36],[.69,0],[.16,.36],[-.68,0]]
            ink = GILT
            orb(boss,(7.31*x,7.31*y,.69),(.32,)*3,MILK,8,4,uv=(0,.67))
        points = np.array(shape) @ turn(roll=a)[:2,:2].T
        plaque(boss,points,(5.89*x,5.89*y,.88),.221,ink,BRASS,(0,.32))
        drum(boss,(7.77*x,7.77*y,.137),.184,.371,BRASS,8,FRONT,METAL)
        if j%10:
            sunstar(boss,(3.91*x,3.91*y,.822),.289,BRASS,4,.41,(0,.19))
    sunstar(boss,(0,0,.814),2.66,BRONZE,12,.48,ENAMEL)
    drum(boss,(0,0,1.24),1.75,.191,PETROL,24,FRONT,ENAMEL,.07)
    ring(boss,(0,0,1.34),1.41,.124,.151,GOLD,24)
    k.merge(boss,at=(0,Y,Z))


def needle(length, width, paint):
    k = Kit()
    # Split at the narrow waist so every bevel has its own face normal.
    block(k,(0,.189*length,0),(.454*width,length*.998,.22),paint,
          bevel=.071,uv=METAL)
    diamond = np.array([[0,.538],[.66,.742],[0,1],[-.66,.742]])*[width,length]
    plaque(k,diamond,(0,0,.041),.252,paint,BRONZE,(.72,.22))
    drum(k,(0,length*.737,.19),width*.231,.092,CHERRY,9,FRONT,ENAMEL)
    hoop(k,(0,-.37*length,0),width*.351,.141,paint,12,FRONT,5,METAL)
    return k


def bob():
    k = Kit()
    for x in (-.26,.26):
        drum(k,(x,-3.91,0),.178,7.92,BRASS,8,uv=METAL)
    for y in (-1.1,-4.23,-6.92):
        block(k,(0,y,0),(.981,.283,.427),GILT,bevel=.087,uv=METAL)
    center = (0,-8.31,0)
    drum(k,center,1.55,.69,GOLD,24,FRONT,METAL,.241)
    rim(k,(0,-8.31,.31),1.54,.225,.291,GILT,24)
    drum(k,(0,-8.31,.36),1.19,.24,CHERRY,18,FRONT,ENAMEL)
    sunstar(k,(0,-8.31,.516),.94,GILT,5,.46,(.61,.26))
    return k


def build(hall):
    wall = hall.north
    k = Kit()
    cabinet(k)
    chimes(k)
    faceplate(k)
    for side in (-1,1):
        a = math.pi*.5-side*.303
        train(wall, "clock_left" if side<0 else "clock_right", (7.61*side,-.37,7.36),
              .323, side*.241, [(18,0,GOLD),(12,a,COPPER)], 2.1)
    wall.moving(needle(5.81,.738,GILT),"minute",(0,Y,Z+1.64),turn(roll=-1.09),
                speed=-TAU/60)
    wall.moving(needle(4.29,1.06,CREAM),"hour",(0,Y,Z+2.14),turn(roll=.93),
                speed=-TAU/720)
    drum(k,(0,Y,Z+2.37),.701,.71,GOLD,16,FRONT,METAL,.181)
    orb(k,(0,Y,Z+2.78),(.42,.42,.342),CHERRY,10,6,uv=ENAMEL)
    wall.moving(bob(),"pendulum",(0,4.36,6.46),amplitude=.213,period=2.97)
    wall.moving(tapper(),"hammer",(0,19.632,8.253),amplitude=.626,period=2.97)
    drum(k,(0,19.632,7.476),.217,1.586,GOLD,8,FRONT,METAL)
    wall.lamp((0,2.74,7.61),10.16,.44)
    wall.add(k,"timepiece")
