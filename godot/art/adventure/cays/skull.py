"""The Grinning Gate, carved through a honey-coloured sea stack."""

import numpy as np

from carve import gouge, oval, smooth_merge, surface
from trade import (CORAL, GOLD, IVORY, LEMON, WINE, Kit, block, drum, hoop, mix, noise, orb,
                   sheet, smooth, spin, turn)
from palms import palm, thicket
from shoals import BASALT, LIME, REEF, Shore, rock, scree
from treasure import FRONT, star


def hollows(x,y,z):
    # Round eyes, dimpled nose and a sea cave under the upper teeth.
    eye = oval(np.abs(x)-5.21,y-15.46-x*.045,z-5.63,(3.24,3.02,4.62),2.25)
    nose = oval(np.abs(x)-.53,y-11.97,z-5.44,(.97,1.03,2.49))
    nose = smooth_merge(nose,oval(x,y-12.47,z-5.55,(.84,1.36,2.27)),.54)
    gate = ((x/7.39)**2+(np.maximum(y-2.56,0)/6.67)**2)**.5
    return eye,nose,(gate-1)*6.67


def cranium(x,y,z):
    crown = oval(x,y-15.17,z+.42,(12.68,10.66,7.41),2.27)
    cheeks = oval(np.abs(x)-8.14,y-10.31,z-1.16,(5.18,4.38,4.52),2.65)
    jaw = oval(np.abs(x)-9.65,y-7.72,z+.83,(3.58,4.66,4.24),2.54)
    head = smooth_merge(smooth_merge(crown,cheeks,1.33),jaw,1.34)
    eye,nose,gate = hollows(x,y,z)
    head = gouge(gouge(gouge(head,gate,.89),eye,.58),nose,.42)
    return head+.089*np.sin(x*1.29-z*.63)*np.cos(.99*y+.36*x)


def carved(k):
    v,f=surface(cranium,(-15.3,1.5,-9.24),(15.3,27.1,9.31),.51)
    x,y,z=v.T
    eye,nose,gate=hollows(x,y,z)
    rock=mix("c19278","fff0b9",smooth(4.5,16,y+1.61*np.sin(x*.58)))
    rock*=1+noise(v,.71,471)[:,None]*.069
    recess=mix("302743","805557",smooth(1.48,5.41,z)*.68)
    shadow=smooth(.68,.043,np.minimum(eye,nose))
    c=mix(rock,recess,shadow)
    c=mix(c,"82525a",smooth(1.0,.05,gate)*.58)
    k.add(v,f,c)
    # One gold tooth and a gap on the opposite side.
    for i in [-2,-1,0,2]:
        x=i*2.21
        y=8.68-.074*x*x
        shade=GOLD if i==2 else "ffebba"
        block(k,(x,y,4.36),(2.16,2.79,1.76),shade,turn(.054*x,.02,-.048*x),.302)
    hoop(k,(-12.06,7.15,4.76),1.89,.33,GOLD,22,FRONT)
    orb(k,(-11.86,8.94,4.78),(.61,.62,.63),LEMON,9,5)


def bandanna(k):
    # A slanted cotton wrap, tied on one side. Leave the rim of the
    # sockets and the soft crown of the carving visible.
    def cloth(v,a):
        v[...,1]+=.104*v[...,0]+.22*np.sin(a*4)
        v[...,0]+=np.sin(a*3)*.21
        return v
    spin(k,(0,0,-.47),[(10.35,19.66),(12.21,19.83),(12.42,20.29),(12.03,21.44),
                         (11.72,21.62),(11.54,22.29),(10.53,23.24),(8.08,23.89),(0,24)],
         [WINE,"b43541",CORAL,"f44e48","be374b",CORAL,"e63744",WINE,WINE],48,
         scale=(1,1,.628),warp=cloth)
    knot=(-11.75,19.85,1.84)
    orb(k,knot,(1.98,1.91,1.72),CORAL,13,7)
    for j in range(2):
        t,u=np.meshgrid(np.linspace(0,1,13),np.array([-1,0,1]),indexing="ij")
        x=-t*(6.4 if j==0 else 4.34)
        y=(.83+.56*t)*u + (1.32*np.sin(t*4.1) if j==0 else -4.01*t)
        z=.74*np.sin(t*6)+.26*(1-u*u)
        v=np.stack([x,y,z],-1)+knot
        sheet(k,v,mix(CORAL,WINE,.23*u*u),np.stack([t*.93,t*0],-1),reverse=True,back=True)
    drum(k,(8.54,22.13,5.71),1.44,.66,GOLD,16,FRONT,bevel=.17)
    drum(k,(8.54,22.13,6.05),1.13,.14,WINE,16,FRONT)
    star(k,(8.54,22.13,6.16),.94,IVORY)


def build(bay):
    k,foam=Kit(),Kit()
    for side in (-1,1):
        bank=Shore((side*12.47,-.64),(7.96,7.72),1.91,564+side,60,REEF,.63)
        bank.sand(k)
        bank.breakers(foam,2.31)
        scree(k,bank,281+side,9,BASALT,size=(1.2,2.17))
        for i,(x,z,h,w) in enumerate([(10.67,-.58,8.31,4.16),(13.91,-2.61,10.34,4.22),
                                       (15.33,1.39,6.45,4.37),(18.89,-.04,4.14,2.57)]):
            rock(k,(x*side,0,z),(w,h,w*1.18),131+i+side,LIME,n=9,green=.87)
        palm(k,(15.58*side,5.94,1.31),8.47,(3.51*side,.8),341+side,1)
        palm(k,(13.94*side,9.53,-2.32),7.51,(2.86*side,-.91),416+side,2)
        for i,(x,y,z) in enumerate([(16.04,6.12,2.06),(18.94,3.76,-.24),
                                     (9.35,1.02,4.33),(14.65,1.09,4.67)]):
            thicket(k,(side*x,y,z),1.33,116+i+side,5,i==0)
    carved(k)
    bandanna(k)
    bay.add("horizon",68,84,k)
    bay.add("surf",68,84,foam)
