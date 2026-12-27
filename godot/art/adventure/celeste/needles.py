"""The two royal winding houses and the bridges to the seamstress court."""
import math

import numpy as np

from embroidery import cushion, pendant, ports, star
from palace import BEARING, DISTANCE
from silks import (BRASS, BRICK, BRONZE, CARAMEL, CHINA, CRIMSON, GILT, GLOW, GOLD, HONEY,
                   INDIGO, Kit, LILAC, MAUVE, METAL, NAVY, PATINA, PEARL, PLUM, PORT, ROSE, RUBY,
                   SATIN, TAU, TEAL, UP, VIOLET, WALNUT, WISTERIA, WOOD, ZERO, breeze, cord,
                   drum, joist, mix, orb, polar, sheet, smooth, spin, tones, turn, unit, walkway)


def needle(k, side, tint):
    """A polished gold needle threaded through the eye with an extra-wide satin scarf."""
    spin(k,ZERO,[(.072,0),(.423,2.91),(.71,8),(.927,10.418),(1.119,10.967),
                 (.953,11.657),(.543,12.117),(0,12.117)],
         [BRONZE,GOLD,HONEY,GOLD,GILT,GOLD,GOLD,GILT],14,uv=(.873,.176))
    # Long oval eye, sectioned into a flat face, a rolled edge and a gold lining.
    a = np.arange(28)*TAU/28
    outline = np.stack([np.sin(a),np.cos(a),0*a],-1)
    profile = np.array([(1.302,3.38,-.417),(1.391,3.421,.141),(1.629,3.69,.57),
                        (2.141,4.042,.581),(2.513,4.471,.29),
                        (2.473,4.407,-.264),(2.184,4.08,-.601),(1.302,3.38,-.417)])
    q = outline[None,:,:]*profile[:,None]+np.stack([np.zeros(len(profile))]*2+
                                                     [profile[:,2]],-1)[:,None]
    q[...,1] += 15.579
    q[...,0] *= 1+.103*np.cos(a)
    sheet(k,q,[BRONZE,BRASS,GOLD,GILT,HONEY,BRONZE,BRONZE,BRONZE],
          (.815,.141),wrap=True,reverse=True)
    star(k,(-1.793,17.841,.681),.918,GILT,4,(0,.511))

    # One end trails behind and the other end drapes over the upper spindle.
    # The centre crosses the eye nearly at right angles, leaving daylight around it.
    path = np.array([
        (-6.421,1.132,-1.673),(-6.929,2.816,-2.892),(-6.917,4.399,-3.562),
        (-6.318,6.159,-3.818),(-5.521,7.486,-3.781),(-4.453,8.411,-3.341),
        (-3.111,9.043,-3.138),(-2.036,9.884,-3.046),(-1.001,10.773,-2.917),
        (-.425,11.972,-2.614),(-.067,12.687,-1.621),(.062,13.136,.051),
        (.083,13.617,1.12),(.529,13.872,2.317),(1.701,13.903,3.186),
        (3.166,13.653,3.437),(4.375,12.919,3.233),(5.358,11.787,2.716),
        (6.544,10.913,2.038),(7.611,10.631,1.19),(8.894,10.819,.836),
        (10.074,11.35,.751),(11.511,11.878,1.082)])
    path[:,0] *= side
    path[:7,0] *= .793
    t = np.r_[np.linspace(-1,0,12),np.linspace(0,1,len(path)-11)[1:]]
    tangent = unit(np.gradient(path,axis=0))
    frame = unit(np.cross(tangent,UP))
    tilt = .37+.963*smooth(.11,.751,np.abs(t))
    slit = np.array([-1,-.961,-.835,-.772,0,.772,.835,.961,1])
    cross = frame*np.cos(tilt[:,None])+np.cross(frame,tangent)*np.sin(tilt[:,None])
    radius = .738+.586*smooth(.086,.501,np.abs(t))
    v = path[:,None]+slit[None,:,None]*(radius[:,None]*cross)[:,None]
    v[0] += (1-np.abs(slit))[:,None]*tangent[0]*1.053
    v[-1] -= (1-np.abs(slit))[:,None]*tangent[-1]*1.184
    uv = breeze(smooth(.287,.911,np.abs(t)))[:,None]
    dye = tones(tint,GOLD,HONEY,tint,mix(tint,ROSE,.633),tint,HONEY,GOLD,tint)
    sheet(k,v,dye[None],uv,back=True)


def spool(ink, silk, *, side):
    k = Kit()
    cushion(k,ZERO,10.317,9.356,6.29,ink,BRASS,12)
    drum(k,(0,.023,0),9.411,.603,BRASS,26,uv=METAL)
    drum(k,(0,.379,0),9.253,.344,ink,26,uv=SATIN)
    # A ring of warm windows in the plinth beneath the thread.
    spin(k,ZERO,[(7.349,.462),(7.473,1.092),(6.146,1.617),(5.866,5.961),
                 (6.336,6.214),(6.483,6.817),(5.236,7.336)],
         [VIOLET,BRASS,INDIGO,WISTERIA,MAUVE,BRASS,PLUM],18,uv=SATIN)
    a = np.arange(-3,4)*.458
    ports(k,(0,2.319,0),6.13,a,1.037,3.167,rich=True,energy=.569)
    for j in range(8):
        a = (j-3.5)*.458
        drum(k,polar(a,6.074,3.96),.229,4.893,LILAC,6)
    for y,scale in [(7.357,1),(14.928,.94)]:
        spin(k,(0,y,0),[(4.551,-1.037),(6.037,-.781),(7.029,-.454),(7.167,-.149),
                         (7.203,.196),(6.944,.581),(5.837,.913),(4.083,.936),(0,.936)],
             [WALNUT,BRASS,GOLD,CARAMEL,BRICK,HONEY,GOLD,HONEY,BRONZE],24,
             scale=(scale,1,scale),uv=CHINA)

    # The full thread pack is wound slightly unevenly. Thin contrails of thread
    # cross over as the winding drum changes direction.
    t = np.linspace(0,1,19)[:,None]
    a = np.arange(20)*TAU/20
    ripple = np.sin(a+.562+side*t*TAU)
    y = 8.058+t*6.337+.34*ripple*np.sin(t*math.pi)
    r = 5.687+.246*np.cos(t*TAU*9)+.229*np.sin(t*math.pi)+.058*ripple
    dye = mix(silk,NAVY,.11+.182*np.sin(t*TAU*9-.788)+.049*ripple)
    sheet(k,polar(a,r,y),dye,SATIN,wrap=True,reverse=True)
    u = np.linspace(0,1,31)
    for i,y in enumerate([10.265,11.511]):
        angle = side*(u*TAU*1.343+2.178)
        cord(k,polar(angle,6.132,y+1.251*np.sin(u*TAU*1.271+i*1.382)),
             .133,mix(silk,PEARL,.211+i*.136),5,False,SATIN)

    # Pincushion with pearl pins supporting the needle.
    spin(k,(0,15.383,0),[(5.121,.14),(4.147,1.326),(3.116,1.947),
                         (2.14,2.323),(.951,2.454),(0,2.479)],
         [PORT,CRIMSON,RUBY,ROSE,CRIMSON,PORT],16,uv=SATIN)
    for x,y,z,bead in [(-3.428,19.601,1.342,GILT),(2.918,20.543,1.386,TEAL),
                       (4.652,18.436,.691,GOLD)]:
        p = np.array([x,y,z])
        cord(k,[(x*.47,16.143,z*.47),p],.107,BRASS,5,False,METAL)
        orb(k,p,(.591,)*3,bead,7,4,uv=(.557,.196))
    gold = Kit()
    needle(gold,side,RUBY)
    k.merge(gold,turn(roll=-side*.087),(0,14.678,0))
    return k


def bridge(k, start, end, width=3.73, sag=3.01, span=22, tint=CRIMSON, lamps=5):
    """A planked suspension span. The parapet curves independently from the deck."""
    a,b = np.asarray(start),np.asarray(end)
    u = np.linspace(0,1,span+1)
    s = 4*u*(1-u)
    floor = mix(a,b,u)-s[:,None]*np.array([0,sag,0])
    side = unit(np.cross(b-a,UP))
    run = np.linalg.norm(b-a)
    walkway(k,floor,width,.537,[CARAMEL,HONEY,CARAMEL])
    # A central runner bordered on both sides, dipping gently between moorings.
    v = floor[:,None]+[0,.287,0]+width*np.array([-.271,-.226,0,.226,.271])[None,:,None]*side
    dye = tones(BRASS,tint,mix(tint,ROSE,.211),tint,BRASS)
    sheet(k,v,dye[None],SATIN,reverse=True)
    for sign in (-1,1):
        edge = floor+sign*side*width*.486
        top = edge+np.array([0,1,0])*(2.037+(1-s)*(run*.18))[:,None]
        cord(k,edge,.249,BRONZE,5,False,WOOD)
        cord(k,top,.183,GOLD,5,False,(.73,.133))
        for j in range(0,span+1,2):
            term = j in (0,span)
            r = .293 if term else .106
            joist(k,edge[j],top[j],2*r,2*r,BRASS)
            if term:
                orb(k,top[j],(.539,)*3,GILT,8,4,uv=(.57,.338))
        # Individual lamps alternate with long loose ribbons beneath the web.
        if lamps:
            for j,i in enumerate(np.linspace(2,span-2,lamps).round().astype(int)):
                if (j+int(sign>0))%2==0:
                    point = edge[i]-[0,.29,0]
                    pendant(k,point,.624,GLOW,.416)
        for j in range(0,span,4):
            strand = edge[j:j+5]
            u = np.linspace(0,1,len(strand))
            if len(u)<3:
                continue
            drop = ((.313+np.sin(math.pi*u))*1.536)[:,None]
            q = strand-drop*np.array([0,1,0])
            sheet(k,np.stack([q,q+[0,.37,0],strand]),[HONEY,tint,PORT],SATIN,back=True)


def build(sky):
    palace = sky.site("royal_court",BEARING,DISTANCE)
    for side,angle,dist,y,cloth,thread,name in [
            (-1,-29.34,86.15,-21.671,PLUM,PATINA,"spindle"),
            (1,43.061,91.68,-23.819,INDIGO,VIOLET,"shuttle")]:
        site = sky.site(name,angle,dist,y)
        k = spool(cloth,thread,side=side)
        site.add(k)
        for x in (-3.261,3.261):
            site.light((x,3.751,7.017),6.436,.91,GLOW)
        start = palace.at((side*36.49,-28.36,11.874))
        local = site.basis.T @ (start-site.position)
        aim = unit(local*[1,0,1])
        end = site.at(aim*8.674+[0,.711,0])
        k = Kit()
        bridge(k,start,end,sag=3.836,span=24)
        sky.add(name,k)
