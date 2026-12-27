"""A vaulted conservatory roof with laminated ribs and a suspended rose."""
import math

import numpy as np

from workshop import (AX, AZ, BRASS, BRONZE, CHERRY, DEEP, ENAMEL, FRONT, GILT, GOLD, IVORY, Kit,
                      MAHOGANY, METAL, PETROL, PLUM, ROSE, TAU, TEAL, TOP, WALNUT, block, cord,
                      drum, face, joist, mix, rim, sheet, sunstar, trim, turn)

RISE = 20.6


def roof(k):
    a = np.linspace(-math.pi/2,math.pi/2,41)
    along = np.linspace(-AZ-.54,AZ+.54,25)
    t,z = np.meshgrid(a,along)
    x = (AX+.64)*np.sin(t)
    y = TOP+RISE*np.cos(t)
    v = np.stack([x,y,z],-1)
    inset = (np.cos(14*t)**2*.23+np.sin(.47*z)**2*.11)
    c = mix(PETROL,"ea8659",np.maximum(0,np.cos(t*1.31))**2)
    c = mix(c,"ffdf97",inset)
    heat = .12+.43*np.cos(t)**2
    sheet(k,v,c,np.stack([t*0,heat],-1),reverse=True)
    # Close both curved gables with a fan of panels.
    for side in (-1,1):
        face(k,np.stack([x[0],y[0],x[0]*0+side*AZ],-1)[::side],WALNUT)
        for j in range(-6,7):
            theta = j*math.pi/14
            xx,yy = (AX-.27)*math.sin(theta),TOP+RISE*math.cos(theta)
            joist(k,(0,TOP+.731,(AZ-.28)*side),(xx,yy,(AZ-.27)*side),.81,.861,BRONZE)
    for theta in np.linspace(-1.4,1.4,15):
        x,y = (AX+.27)*math.sin(theta),TOP+(RISE-.27)*math.cos(theta)
        block(k,(x,y,0),(.437,.574,2*AZ),BRONZE,turn(roll=-theta))


def truss(k,z):
    theta = np.linspace(-1.51,1.51,33)
    x = (AX-.91)*np.sin(theta)
    y = TOP+RISE*np.cos(theta)-.893
    pts = np.stack([x,y,x*0+z],-1)
    cord(k,pts,.783,MAHOGANY,7)
    cord(k,pts-[0,.651,0],.283,BRASS,5,False,METAL)
    block(k,(0,46.16,z),(AX*2,.827,1.176),WALNUT)
    trim(k,(0,45.71,z),(AX*2,.144,1.291),BRONZE)
    # Adjacent diagonals meet at a square shoe on the tie beam.
    for j in range(2,30,4):
        x0,_,_ = pts[j+2]
        pos = (x0,46.21,z)
        for i in (j,j+4):
            joist(k,pos,pts[i],.54,.591,PETROL)
        block(k,(x0,46.11,z),(2.17,1.39,1.378),DEEP,bevel=.173,uv=ENAMEL)
        for side in (-1,1):
            drum(k,(x0,46.11,z+side*.719),.341,.331,GOLD,8,FRONT,METAL)


def rose():
    k = Kit()
    # A double ring of amber facets, seen from the clockwork below.
    rim(k,(0,0,0),9.79,.61,.71,BRASS,48)
    rim(k,(0,0,.19),7.16,.34,.421,TEAL,36)
    for j in range(24):
        a = np.linspace(j,j+1,3)*TAU/24
        r = np.array([.38,2.34,6.91,7.11,9.53])[:,None]
        v = np.stack([r*np.cos(a),r*np.sin(a),np.zeros_like(r*a)],-1)
        c = [GILT,IVORY,ROSE if j%2 else GILT,PLUM,CHERRY if j%2 else ROSE]
        sheet(k,v,c,(0,.61))
        block(k,(4.67*math.cos(a[0]),4.67*math.sin(a[0]),.118),(9.28,.143,.264),
              BRONZE,turn(roll=a[0]),uv=METAL)
    drum(k,(0,0,.32),2.524,.68,DEEP,24,FRONT,ENAMEL)
    sunstar(k,(0,0,.71),2.14,IVORY,8,.42,(0,.64))
    return k


def build(hall):
    k = Kit()
    roof(k)
    for z in (-43,-27,-11,11,27,43):
        truss(k,z)
    # The glass rosette lies above the crane runways.
    k.merge(rose(),FRONT,(0,56.46,0))
    for a in np.arange(6)*TAU/6:
        drum(k,(9.47*math.cos(a),60.96,9.47*math.sin(a)),.123,9.37,BRONZE,6)
    for side in (-1,1):
        block(k,(side*15.11,45.319,0),(1.117,.818,AZ*2),PETROL)
        trim(k,(side*15.11,44.86,0),(1.57,.267,AZ*2),BRASS)
    hall.add("vault",k)
