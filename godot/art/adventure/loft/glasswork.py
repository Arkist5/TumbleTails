"""Prismatic amber fanlights, daisy rosettes and the clerestory."""
import math

import numpy as np

from timber import bays
from workshop import (BRASS, BRONZE, CEDAR, FRONT, GOLD, Kit, MAHOGANY, METAL, MILK, PLUM, TAU,
                      WALNUT, WOOD, arch, archivolt, block, color, drum, face, mix, pane, rim,
                      sheet, smooth, sunstar, trim, turn)

# Light at the middle, shoulders and edge of each came. The upper panes
# take most of the light so the area directly behind the players stays calm.
GLASS = {
    "amber": ("fff6c7","ffc574","f7794d","9b4b55","503553"),
    "rose": ("ffdc95","ff9a68","ce605f","8e455b","573551"),
    "plum": ("ffb472","ed8066","bc5963","714260","3b3550"),
}


def panes(k, r, h, kind):
    centre, honey, peach, edge, foot = GLASS[kind]
    strength = {"amber":.94,"rose":.68,"plum":.49}[kind]
    cuts = [-1,-.89,-.61,-.32,0,.32,.61,.89,1]
    lengths = [0,.095,.39,.56,.76,1]
    x = np.array(cuts)
    y = np.array(lengths)
    for j,(a,b) in enumerate(zip(x,x[1:])):
        # The vertical bands vary in value like hand-blown glass.
        u,t = np.meshgrid([a,(a+b)/2,b],y)
        v = np.stack([u*r,t*h,t*0+.257],-1)
        side = np.abs(u)
        light = smooth(.035,1,t)*(.79+.21*np.cos(u*2.6))
        upper = mix(honey,centre,smooth(.61,.07,side)*.73)
        upper = mix(upper,peach,smooth(.56,1,side))
        c = mix(foot,upper,smooth(-.08,.96,t)**1.51)
        c = mix(c,edge,(side>.88)*.45)
        c *= .93+.065*np.cos(12*u[...,None]+j)
        heat = strength*(.12+.86*light)
        sheet(k,v,c,np.stack([t*0,heat],-1),reverse=True)
    # A broad cross bar and the narrower vertical mullions cast real rebates.
    for i,x in enumerate([-.87,-.59,-.31,.31,.59,.87]):
        w = .224 if i in (1,4) else .126
        block(k,(x*r,h*.5,.428),(w,h,.28),MAHOGANY)
        if i in (1,4):
            pane(k,x*r+.065,h*.5,.59,.057,h,BRASS,METAL)
    for t in (.084,.38,.755,.994):
        block(k,(0,t*h,.45),(2*r,.136,.38),MAHOGANY)
    # Jewelled lozenges in the border.
    for side in (-1,1):
        for i in range(6):
            x, y = side*r*.741,h*(.154+.128*i)
            coords = np.array([[x,y-1.07],[x+.809,y],[x,y+1.07],[x-.809,y]])
            v = np.column_stack([coords,np.full(4,.381)])
            tint = edge if i%2 else peach
            face(k,v,mix(tint,honey,[0,.17,.39,.22]),(0,.29*strength))


def fan(k, r, h, kind):
    centre,honey,peach,edge,_ = GLASS[kind]
    power = {"amber":.97,"rose":.71,"plum":.52}[kind]
    angles = np.linspace(0,math.pi,21)
    for j,(a,b) in enumerate(zip(angles,angles[1:])):
        t,u = np.meshgrid([.0,.36,.64,.84,.96,1],[a,b],indexing="ij")
        v = np.stack([r*t*np.cos(u),h+r*t*np.sin(u),t*0+.28],-1)
        c = color([centre,centre,honey,peach,edge,peach])[:,None,:]
        heat = power*(.87+.12*np.cos(u*10-j*.5))*(1-.36*t*t)
        sheet(k,v,c*(.98+.13*math.sin(j*4)),np.stack([t*0,heat],-1))
    # Sunburst of narrow bronze leads.
    for angle in angles[2:-1:2]:
        x,y = math.cos(angle),math.sin(angle)
        block(k,(r*x*.64,h+r*y*.64,.472),(.77*r,.142,.19),MAHOGANY,turn(roll=angle))
    a = np.linspace(0,math.pi,21)
    for radius in (.81,.96):
        y,rho = np.meshgrid(a,np.array([radius-.013,radius+.013]))
        pts = np.stack([rho*r*np.cos(y),h+rho*r*np.sin(y),rho*0+.55],-1)
        sheet(k,pts,MAHOGANY)


def rosette(k, r, h, kind):
    centre,honey,peach,edge,_ = GLASS[kind]
    scale = .43*r
    y = h-.371
    drum(k,(0,y,.65),scale,.23,edge,24,FRONT,(0,.21))
    rim(k,(0,y,.801),scale*1.04,.226,.26,GOLD,24)
    for j in range(8):
        a = j*TAU/8
        tap = np.array([[.17,0],[.656,-.212],[.91,0],[.656,.212]])
        v = np.column_stack([tap*scale,np.zeros(4)]) @ turn(roll=a).T + [0,y,.787]
        face(k,v,[peach,honey,centre,honey],(0,.63 if kind=="amber" else .46))
    drum(k,(0,y,.91),scale*.37,.23,BRONZE,12,FRONT,METAL)
    sunstar(k,(0,y,1.038),scale*.317,MILK,6,.51,(0,.69))


def light(wall, x, y, radius, height, kind):
    k = Kit()
    arch(k,(0,-.09,.11),radius+.61,height+.12,PLUM)
    panes(k,radius,height,kind)
    fan(k,radius,height,kind)
    rosette(k,radius,height,kind)
    archivolt(k,(0,0,.162),radius+.84,height,.823,1.047,WALNUT)
    archivolt(k,(0,0,1.195),radius+.62,height,.327,.254,BRASS,uv=METAL)
    archivolt(k,(0,0,1.206),radius+.14,height,.19,.232,MAHOGANY,uv=WOOD)
    block(k,(0,.124,.971),(2*radius+1.85,.65,2.089),CEDAR,bevel=.143)
    trim(k,(0,.47,1.11),(2*radius+1.93,.18,2.14))
    for side in (-1,1):
        trim(k,(side*(radius+.404),height,1.056),(1.321,.538,1.52),BRONZE)
    block(k,(0,height+radius+.27,1.24),(1.08,1.69,1.02),BRASS,bevel=.163,uv=METAL)
    wall.add(k,at=(x,y,0))
    wall.lamp((x,y+height-1,3.45),radius*2.86,.91 if kind=="amber" else .54,"ffad68")


def clerestory(wall):
    k = Kit()
    spans = bays(wall)
    for i,(l,r) in enumerate(zip(spans,spans[1:])):
        for j in range(-1,2):
            x = (l+r)*.5+j*(r-l)*.222
            y = 32.09
            radius = (r-l)*.093
            h = 5.92 if not j else 4.54
            tint = "c16a56" if i%2 else "d4855b"
            arch(k,(x,y,.12),radius,h,tint,(0,.39),8)
            archivolt(k,(x,y,.21),radius+.19,h,.271,.49,WALNUT,8)
            pane(k,x,y+h*.59,.29,.147,h*1.18,MAHOGANY)
            pane(k,x,y+h*.68,.27,radius*2,.192,MAHOGANY)
    wall.add(k)


def build(hall):
    for wall in hall.walls:
        clerestory(wall)
        if wall is hall.north:
            for x,kind in [(-36,"rose"),(-20,"amber"),(20,"amber"),(36,"rose")]:
                light(wall,x,1.69,6.07,17.92,kind)
                direction = 11.16 if x<30 else 7.16
                wall.shaft((x-1.17,22.46,1.29),(x+direction,-11.6,12.62),
                           8.26 if kind=="amber" else 6.08,"ff9d52")
        elif wall is hall.south:
            for x in (-20,20):
                light(wall,x,1.69,5.81,17.78,"plum")
        elif wall is hall.west:
            for x,kind in [(-35,"rose"),(0,"amber"),(35,"plum")]:
                light(wall,x,1.69,8.87 if not x else 5.81,15.83 if not x else 17.6,kind)
                if kind!="plum":
                    wall.shaft((x,20.5,1.31),(x-9.84,-12.22,13.56),9.8,"ff9b5c")
        else:
            for x in (-19,19):
                light(wall,x,1.69,5.83,17.87,"rose" if x<0 else "plum")
