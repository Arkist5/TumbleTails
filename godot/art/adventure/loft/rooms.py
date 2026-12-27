"""Sewing machines, toy soldiers, yarn and amber lamps in the galleries."""

import numpy as np

from timber import GALLERY, LOW, bays
from playthings import cube, friend, gift, sentry
from workshop import (BRASS, BRONZE, CEDAR, CHERRY, CREAM, DEEP, ENAMEL, FRONT, GILT, GOLD,
                      HONEY, HOT, INK, IRON, Kit, MAHOGANY, METAL, MILK, PETROL, PLUM, RED, SIDE,
                      TEAL, WALNUT, WOOD, arch, archivolt, block, cord, drum, joist, mix, orb,
                      pane, spin, trim, turn)


def pendant(k,at,size=1,tint=TEAL):
    spin(k,at,[(.26,-.151),(1.11,-.134),(1.18,-.042),(.87,.241),(.44,.52),(.241,.741)],
         [BRONZE,CREAM,GOLD,tint,tint,BRASS],10,scale=(size,)*3,uv=ENAMEL)
    orb(k,np.add(at,[0,-.22*size,0]),(.373*size,.429*size,.373*size),
        MILK,8,4,uv=HOT)


def sewing_machine(k,x,y,z,tint):
    block(k,(x,y+.136,z),(3.07,.318,1.31),BRONZE)
    block(k,(x+1.01,y+1.084,z),(.772,1.693,1.064),tint,bevel=.127,uv=ENAMEL)
    block(k,(x,y+1.81,z),(2.82,.748,1.067),tint,bevel=.21,uv=ENAMEL)
    block(k,(x-1.11,y+.974,z),(.124,1.528,.129),BRASS)
    drum(k,(x+1.51,y+1.76,z),.693,.269,HONEY,9,SIDE,METAL)
    drum(k,(x+.861,y+2.431,z),.221,.541,RED,7)
    cord(k,[(x+.87,y+2.68,z),(x-.96,y+2.29,z),(x-1.194,y+1.38,z)],.037,CREAM,4,False)
    drum(k,(x-1.09,y+1.71,z+.557),.214,.133,GILT,8,FRONT,METAL)
    pane(k,x,y+1.864,z+.553,1.27,.071,GILT)


def spool(k,at,h,tint):
    x,y,z = at
    spin(k,(x,y,z),[(.471,0),(.472,.169),(.398,.22),(.386,h-.21),(.453,h-.16),
                    (.468,h),(0,h)],
         [BRONZE,HONEY,tint,tint,BRONZE,HONEY,BRONZE],7)


def mannequin(k,at):
    # A little red coat on a tailor's stand with a gold button at its throat.
    drum(k,np.add(at,[0,.706,0]),.122,1.44,MAHOGANY,7)
    drum(k,np.add(at,[0,.061,0]),.553,.193,BRASS,7)
    spin(k,at,[(1.47,.74),(1.46,.909),(.613,2.13),(.737,2.381),
               (1.12,3.133),(.393,3.426),(.3,3.69),(0,3.72)],
         [GOLD,CHERRY,RED,GILT,RED,PLUM,GOLD,BRONZE],10,scale=(1,1,.59))
    orb(k,np.add(at,[0,3.071,.627]),(.178,)*3,GOLD,7,4,uv=METAL)


def station(wall,x,width,index,job):
    k = Kit()
    radius = min(5.64,.381*width)
    # The panelling is pushed into the recess behind the actual workbenches.
    arch(k,(0,.731,.24),radius,2.11,PLUM,n=14)
    arch(k,(0,.937,.344),radius-.17,2.34,"a35c48",(0,.217),14)
    archivolt(k,(0,.718,.32),radius+.43,2.11,.63,.89,WALNUT,14)
    archivolt(k,(0,.718,1.19),radius+.26,2.11,.184,.184,HONEY,14)
    for j in (-1,0,1):
        dx = j*radius*.556
        hi = (5.741 if j else 7.311)-.313*(5.64-radius)
        shape = mix("663242", "ffc668", [.17,.17,.83,.83])
        pane(k,dx,(hi+1.34)/2,.416,radius*.494,hi-1.34,shape,(0,.43))
        pane(k,dx,hi-.492,.531,radius*.546,.164,MAHOGANY)
        for side in (-1,1):
            pane(k,dx+side*radius*.254,(hi+1.34)/2,.452,.118,hi-1.34,MAHOGANY)
    for side in (-1,1):
        block(k,(radius*.779*side,1.131,3.07),(.55,2.35,1.12),MAHOGANY)
    block(k,(0,2.393,2.91),(radius*1.88,.379,2.04),CEDAR,bevel=.073,uv=WOOD)
    block(k,(0,1.441,2.87),(radius*1.79,1.76,1.31),DEEP)
    for j in range(-2,3):
        pane(k,j*1.66,1.76,3.537,1.54,.69,WALNUT)
        pane(k,j*1.66,1.76,3.543,.428,.108,BRASS)
    sign = 1 if index%2 else -1
    if job=="sew":
        sewing_machine(k,-1.243*sign,2.55,3.133,PETROL if index%2 else MAHOGANY)
    elif job=="coat":
        mannequin(k,(-1.688*sign,2.571,2.718))
    elif job in ("bear","soldier"):
        if job=="bear":
            k.merge(friend(HONEY,False,TEAL),turn(.26)*1.346,(2.093,2.58,2.85))
        else:
            k.merge(sentry(RED),turn(-.196)*1.042,(1.796,2.58,2.93))
        cube(k,(-1.636,2.56,3.12),1.813,TEAL,-.084)
        spool(k,(-3.14,2.577,3.24),1.28,CHERRY)
    elif job=="fold":
        # A cutting table with folded bolts of cloth.
        for i in range(4):
            block(k,(-1.727*sign,2.762+.432*i,3.26),(3.483-.19*i,.427,1.223),
                  (PLUM,TEAL,HONEY,IRON)[i],turn(.14*i),.083,WOOD)
    else:
        k.merge(gift(CHERRY),turn(.168)*1.416,(1.668,2.573,3.121))
        k.merge(gift(TEAL),turn(-.216)*1.129,(-1.041,2.573,3.072))
        cube(k,(-3.327,2.572,3.014),1.653,TEAL,.17)
    if job in ("sew","coat","fold"):
        for j in (0,1,2):
            spool(k,((1.053+1.26*j)*sign,2.57,3.091),1.231+.451*((j+index)%3),
                  (CHERRY,TEAL,GILT)[(index+j)%3])
    x0 = -sign*(1.63 if index%3 else 2.79)
    if job in ("pack","bear","soldier"):
        x0 = -2.11
    if job=="coat":
        x0 = sign*2.16
    drum(k,(x0,7.317,3.264),.081,2.59,BRONZE,5)
    pendant(k,(x0,5.991,3.264),.911,DEEP if index%2 else CHERRY)
    wall.lamp((x+x0,GALLERY+5.33,3.6),7.261,1.24,"ffad56")
    wall.add(k,at=(x,GALLERY,0))


def loading(wall,x,width,index):
    k = Kit()
    r = min(width*.322,6.93)
    # In the low light the large sliding warehouse doors read mostly
    # as a rhythm of dark recesses and small amber transom panes.
    pane(k,0,3.879,.267,r*2+.75,7.76,INK)
    for side in (-1,1):
        block(k,((r+.37)*side,3.906,1.114),(.724,7.791,1.42),DEEP)
    block(k,(0,7.743,1.531),(2*r+2.16,.576,1.792),MAHOGANY)
    if index in (1,5,9,11,14,16,18):
        # A crate or two wait in the spill of light under a part-open shutter.
        height = 3.91+.311*(index%4)
        glow = mix("402439","d77946",[.23,.23,.82,.89])
        pane(k,0,height*.5,.36,r*1.98,height,glow,(0,.196))
        pane(k,0,(height+6.731)*.5,.449,r*1.98,6.75-height,DEEP)
        count = 5-index%3
        for h in np.linspace(height,6.771,count):
            trim(k,(0,h,.581),(r*1.978,.174,.217),BRONZE)
        for i in range(1+index%3):
            dx = ((i%2)*2.53-r*.439)*(-1 if index%2 else 1)
            y = 1.226+(1.941 if i==2 else 0)
            h = 2.431 if i!=2 else 1.381
            w = 2.23 if i!=2 else 1.71
            block(k,(dx,y,2.397),(w,h,2.312),WALNUT if i else PETROL,bevel=.103)
            for side in (-1,1):
                block(k,(dx,y+side*h*.329,2.403),(w+.097,.169,2.471),BRONZE)
            if i==2:
                pane(k,dx,y,3.573,.709,.579,CREAM)
        wall.lamp((x,LOW+height,2.63),6.18,.687,"f99845")
    elif index%4==1:
        pane(k,0,3.321,.41,r*1.986,6.61,MAHOGANY)
        for i in range(6):
            pane(k,0,.516+i*.97,.47,r*1.87,.702,WALNUT if i%2 else DEEP)
    else:
        for side in (-1,1):
            xx = .5*r*side
            pane(k,xx,3.382,.419,r-.13,6.672,PETROL if index%2 else WALNUT)
            joist(k,(.31*side,.217,.528),((r-.263)*side,5.521,.528),.347,.231,IRON)
            block(k,(side*.38,3.27,.671),(.191,1.29,.229),BRONZE)
    for j in range(-2,3):
        glow = (0,.19+.114*((index+j)%3))
        pane(k,j*.371*r,6.314,.556,.312*r,.988,
             mix("ab5a4b","ffb04e",[0,.23,.68,.73]),glow)
    wall.add(k,at=(x,LOW,0))


def build(hall):
    jobs = {"north":{0:"pack",1:"sew",3:"bear",4:"fold"},
            "east":{1:"coat",3:"soldier"}, "south":{1:"bear",3:"coat"},
            "west":{0:"sew",2:"pack",4:"fold"}}
    for j,wall in enumerate(hall.walls):
        stops = bays(wall)
        for i,(left,right) in enumerate(zip(stops,stops[1:])):
            x,width = (left+right)/2,right-left
            if i in jobs[wall.name]:
                station(wall,x,width,j*5+i,jobs[wall.name][i])
            if wall is not hall.south or i!=2:
                loading(wall,x,width,j*5+i)
