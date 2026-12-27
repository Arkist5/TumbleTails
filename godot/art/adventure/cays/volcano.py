"""Sugarloaf, a cut velvet crater with orange seams and a tufted plume."""
import numpy as np

from trade import TAU, Kit, color, mix, rng, sheet, smooth, spin
from palms import palm, thicket
from shoals import BASALT, RED, SHALE, Shore, rock, scree

# Height, radius, lateral offset, forward offset.
CONE = np.array([
    (-1.4, 29.2, 0, 0), (0.9, 28.7, 0, 0), (3.6, 25.1, -.4, 0),
    (6.8, 22.8, -.8, -.21), (9.2, 18.4, -.8, -.52), (12.3, 15.9, -.85, -.77),
    (15.2, 13.7, -.42, -1.21), (18.1, 11.84, -.21, -1.36),
    (21.4, 10.16, .12, -1.42), (25.6, 8.92, .58, -1.56), (29.7, 7.81, 1.09, -1.49),
    (32.4, 7.66, 1.23, -1.58), (33.4, 8.27, 1.21, -1.67),
    (34.4, 8.18, 1.14, -1.58), (35.1, 7.56, 1.09, -1.59), (35.27, 6.13, 1.09, -1.59),
    (34.57, 5.47, 1.09, -1.59), (32.9, 5.1, 1.09, -1.59), (32.7, 0, 1.09, -1.59),
])


def folds(t,a,offset=0):
    h,r,cx,cz = (np.interp(t,np.arange(len(CONE)),q) for q in CONE.T)
    ribs = .075*np.sin(5*a-.14*t)+.047*np.cos(9*a+.46)+.029*np.sin(17*a+.179*t)
    grooves = .015*np.cos(31*a+.31*t)+.021*np.cos(6*a+.12*t)
    r = r*(1+(ribs+grooves)*(.47+.53*smooth(13,3,t)))+offset
    h = h+smooth(1,6,t)*smooth(18,16,t)*(1.39*np.sin(3*a-.8)+.66*np.sin(7*a+.2*t)
                                          +.39*np.cos(13*a)+.22*np.sin(24*a))
    return np.stack([cx+r*np.cos(a), h, cz+r*np.sin(a)*.835],-1)


def stream(k, bearing, length, width, seed):
    u,s = np.meshgrid(np.linspace(0,1,36), np.array([-1,-.68,-.34,0,.34,.68,1]),indexing="ij")
    t = 14.4-length*(1-u)
    wander = np.sin(u*9+seed)*.079+np.cos(u*24-seed)*.021
    band = width*(.72+.26*np.sin(u*17+seed)+.22*u)*smooth(0,.16,u)**.45
    a = bearing + wander + s*band
    v = folds(t,a,.154+.12*(1-s*s))
    margin = smooth(1,.39,np.abs(s))
    c = mix("c7363e","ff7534",margin)
    c = mix(c,"ffce55",smooth(.48,.02,np.abs(s))*(.8+.16*np.sin(u*28)))
    heat = .23+.55*margin
    sheet(k,v,c,np.stack([heat*0,heat],-1))
    if seed in (1,3,5):
        # Two or three runners leave the central tongue and fade above
        # the orchard. Each one starts on a real point of the parent flow.
        j = 18 if seed!=5 else 15
        b0,t0=a[j,3],t[j,3]
        u,s=np.meshgrid(np.linspace(0,1,18),np.linspace(-1,1,5),indexing="ij")
        split=(-1 if seed==3 else 1)*(.201*(1-u)+.038*np.sin(5.3*u))
        course=b0+split+s*.049*(.16+.84*u**.38)
        t=t0-(3.12+.21*seed)*(1-u)
        v=folds(t,course,.126+.089*(1-s*s))
        hot=(1-s*s)*smooth(0,.44,u)
        c=mix("aa3643","ffa139",hot)
        sheet(k,v,c,np.stack([u*0,.14+.47*hot],-1))


def chimney(k):
    t,a = np.meshgrid(np.arange(len(CONE)),np.arange(120)*TAU/120,indexing="ij")
    v = folds(t,a)
    base = color(["433454","664457","595056","609048","737653","945256","844659",
                  "84455c","8d4e63","76405e","633559","683957","532e52","903548",
                  "ed4836","ff8c39","f95136","c83b43","ffce58"])[:,None,:]
    ravine = .14*np.cos(9*a+.25*t)+.115*np.cos(17*a+.17*t)+.079*np.sin(a*34)
    c = base*(1+ravine[...,None])
    heat = smooth(12.6,15,t)
    sheet(k,v,c,np.stack([t*0,heat],-1),wrap=True)
    for i,(a,length,w) in enumerate([
            (.04,4.3,.071), (.41,8.26,.094), (.86,5.13,.094),
            (1.24,7.84,.114), (1.65,4.65,.086), (1.98,9.18,.097),
            (2.29,5.91,.073), (2.96,7.56,.073), (3.44,3.9,.13)]):
        stream(k,a,length,w,i)


def smoke():
    cloud = Kit()
    rand = rng(422)
    sizes = [
        (1.0,35.3,-1.58,3.66), (1.36,38.6,-1.36,4.3), (-1.44,40.8,-1.56,5.18),
        (-3.32,44.4,-1.55,4.3), (-7.34,45.8,-.41,5.1), (-11.41,47.9,.45,4.6),
        (-13.7,51.33,.6,4.54), (-18.61,52.16,1.21,3.22), (-21.47,55.84,.4,2.29),
        (-26.7,56.38,-.2,1.08)]
    for i,(x,y,z,r) in enumerate(sizes):
        for j in range(4 if i<8 else 2):
            w = r if j==0 else r*rand.uniform(.27,.71)
            at = np.array([x,y,z],float)
            if j:
                at += rand.uniform([-.8,-.7,.27],[.9,.79,.88])*r
            a = np.linspace(-np.pi/2,np.pi/2,7)
            h=at[1]+w*np.sin(a)
            c = mix("743765","f5d8db",smooth(35,55,h))
            c = mix(c,"ff7953",.8*smooth(41,33,h))
            uv = np.stack([smooth(33,58,h),.31*smooth(40,33,h)],-1)
            def tuft(v,angle):
                waves=.083*np.sin(4*angle+i*8+v[...,1])+.044*np.cos(6*angle+j+v[...,1]*2)
                v[...,0]*=1+waves
                v[...,2]*=1+waves
                v[...,1]+=waves*(1-v[...,1]**2)*.67
                return v
            spin(cloud,at,np.stack([np.cos(a),np.sin(a)],-1),c,13,
                 (w,w*.94,w*.91),uv=uv[:,None,:],warp=tuft)
    return cloud


def build(bay):
    k, foam = Kit(),Kit()
    bank = Shore((0,0),(31.53,26.72),2.56,412,112,SHALE,.74)
    bank.sand(k)
    bank.breakers(foam,4.04)
    chimney(k)
    rand = rng(412)
    for i,(x,z,w,h) in enumerate([(-23,-2,9.13,16.9),(-16,-3,8.63,19.7),(-29,4,5,10.6),
                                   (19,-5,10.1,15.4),(24,-3,6.8,18.2),(28,6,5.61,9.56)]):
        rock(k,(x,.5,z),(w,h,w*.89),43+i,RED,n=11,green=.5)
    for i in range(21):
        a = i*.163-.17
        x,z = np.cos(a),np.sin(a)
        r = rand.uniform(19.2,25.8)
        shape = rand.uniform(3.67,6.1)
        elevation = rand.uniform(4.7,9.24)
        base = np.array([x*r,0,z*r*.83])
        rock(k,base,(shape,elevation,shape*.95),461+i,BASALT,8,.94)
        if i%3 != 1:
            thicket(k,base+[0,elevation-.94,0],1.91,335+i,4)
        if i%4 == 2:
            palm(k,base+[0,elevation-.61,0],rand.uniform(6.39,9.16),(x*2.06,.6),416+i,2)
    scree(k,bank,424,23,BASALT,size=(1.68,3.9))
    for name,model in [("horizon",k),("surf",foam),("plume",smoke())]:
        bay.add(name,14,123,model)
