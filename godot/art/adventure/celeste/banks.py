"""Sculpted cotton banks, with shared gradients and soft shadows at the joins."""
import math

import numpy as np

from silks import TAU, Kit, compass, mix, noise, rng, sheet, smooth, unit
from twilight import warmth

DUSK = unit(np.array([.257,.46,-.92]))


def colour(points, normal, shade):
    shape = points.shape
    v,n = points.reshape(-1,3),normal.reshape(-1,3)
    radius = np.linalg.norm(v[:,[0,2]],axis=1)
    high = smooth(-77,-5,v[:,1])
    sunset = warmth(v)
    up = smooth(-.54,.76,n[:,1])
    edge = 1-np.clip(np.abs(np.sum(unit(v)*n,axis=1)),0,1)
    facing = np.maximum(0,n@DUSK)
    # A lilac wash across the tops and a thin warmer edge against the sunset.
    underside = mix("2e2852","594077",high)
    silk = mix("41457a","ac90cb",high)
    body = mix(underside,silk,up*.587)
    soft = mix("b8abea","ffd292",sunset)
    glow = (.39*facing+.791*edge**2*up)*(.163+.815*high**1.13)
    body = mix(body,soft,glow)
    body = mix(body,"f3a0a1",sunset*up**2*.413*high)
    shade = shade.reshape(-1)
    drift = noise(v,.19,384)
    body *= (shade*(.964+.096*drift))[:,None]
    # Close rolls retain a thin line of last light along their upper seams.
    rim = smooth(.521,.959,edge+.11*drift)*np.maximum(0,n[:,1])**.41
    dye = mix("dfbbff","ffe2a8",sunset)
    body = mix(body,dye,(.094+sunset*.189)*rim*high**.918)
    mist = mix("756098","f68d95",sunset*high**1.463)
    fog = smooth(60,266,radius)
    body = mix(body,mist,fog*.527)
    return body.reshape(shape)


def puffs(gen, span, height, depth, count):
    """A soft belly, a row of uneven lobes and the smaller tufts in front."""
    out = [((0,-.212*height,0),(.543*span,.392*height,.886*depth))]
    across = span/count
    side = gen.choice((-1,1))
    peak = gen.integers(1,count-1)
    for j,x in enumerate(np.linspace(-.394,.378,count)):
        t = 1-4.1*x*x
        p = ((x+gen.uniform(-.032,.032))*span,gen.uniform(-.09,.139)*height,
             gen.uniform(-.25,.133)*depth)
        w = gen.uniform(.74,1.16)*across
        h = (.341+t*gen.uniform(.243,.763))*height
        if j==peak:
            h *= gen.uniform(1.1,1.51)
            w *= .815
        out.append((p,(w,h,gen.uniform(.624,.99)*depth)))
    for j,x in enumerate(np.linspace(-.438,.44,count+1)):
        t = .4+.56*(1-3.21*x*x)
        p = (span*(x+gen.uniform(-.028,.028)),height*gen.uniform(-.347,-.123),
             depth*gen.uniform(.614,.837)*t)
        out.append((p,(across*gen.uniform(.461,.861),height*gen.uniform(.231,.439),
                       depth*gen.uniform(.426,.669))))
    for j in range(gen.integers(1,4)):
        x = gen.uniform(-.52,.46)*span
        sz = gen.uniform(.14,.274)*height
        p = (x,height*gen.uniform(-.66,.109),depth*gen.uniform(.918,1.12))
        out.append((p,(sz*gen.uniform(1.011,1.741),sz,sz*1.08)))
    out.append(((side*span*.391,gen.uniform(-.58,-.396)*height,.309*depth),
                (span*.254,.131*height,.441*depth)))
    return np.array(out)


def shape(lobes,index,gen,detail):
    center,size = lobes[index]
    steps = (10,13,14,17)[detail]
    levels = (7,8,9,10)[detail]
    a,t = np.meshgrid(np.arange(steps)*TAU/steps+gen.random(),np.linspace(-math.pi/2,math.pi/2,levels))
    q = np.stack([np.cos(a)*np.cos(t),np.sin(t),np.sin(a)*np.cos(t)],-1)
    q *= (1+.051*noise(q,1.136,index+78))[...,None]
    q[...,0] += .093*q[...,1]
    q[...,1] += .053*noise(q,1.749,index+81)
    v = center+q*size
    # Treat adjacent lobes as one puff for light, keeping the drawn silhouette.
    n = unit((v-center)/size**2)
    field = n.copy()
    valley = np.ones(t.shape)
    for j,(origin,dims) in enumerate(lobes):
        if j==index or np.any(np.abs(origin-center)>(size+dims)*1.17):
            continue
        vec = (v-origin)/dims
        d = np.linalg.norm(vec,axis=-1)
        nearby = smooth(1.426,.907,d)
        field += .683*nearby[...,None]*unit(vec/dims)
        valley = np.minimum(valley,1-.203*nearby)
    return v,unit(field),valley


def island(sky,bearing,radius,y,span,height,depth,count,seed,detail=1):
    zone = int((bearing+45)%360//90)
    site = sky.site(("cloud_rose","cloud_dawn","cloud_dusk","cloud_iris")[zone],
                    bearing,radius,y)
    gen = rng(seed)
    lobes = puffs(gen,span,height*.856,depth,max(3,count-3))
    p = Kit()
    for j in range(len(lobes)):
        if j>len(lobes)-4:
            fine = 0
        elif radius<71 and j<=count//2+1:
            fine = 3
        else:
            fine = detail
        v,n,shade = shape(lobes,j,gen,fine)
        v = site.at(v)
        n = n @ site.basis.T
        sheet(p,v,colour(v,n,shade),wrap=True)
    sky.add(site.name,p)


def glints(k):
    """Very distant suspended motes under the ledge, like bits of gold embroidery."""
    gen = rng(43512)
    for i in range(286):
        a = gen.uniform(-180,180)
        p = compass(a,gen.uniform(39,102),gen.uniform(-87,-46))
        x = compass(a+90)
        y = unit(np.cross(-p,x))
        size = gen.uniform(.093,.286)
        if i%7==0:
            size *= 2.19
        x *= size
        y *= size*1.241
        body = mix("8e7abe","edb073",gen.uniform())
        d = np.array([y,x*.226+y*.267,x,x*.231-y*.264,-y,
                      -x*.231-y*.264,-x,-x*.226+y*.267,[0,0,0]])
        face = np.array([(8,(j+1)%8,j) for j in range(8)])
        k.add(d+p,face,mix(body,"ffd996",[0,0,0,0,0,0,0,0,.481]),(0,.117))


def down(sky):
    """Twisting strands of distant down beneath the battle. The centre stays open."""
    k = Kit()
    a,t = np.meshgrid(np.arange(116)*TAU/116,np.linspace(0,1,31))
    r = 36.7+188*t**1.34
    uv = np.stack([np.cos(a),t*2,np.sin(a)],-1)
    swirl = TAU*(t*2.811)+a*2+2.76*noise(uv,1.871,944)
    tuft = noise(uv,3.471,976)
    wave = .5+.5*np.sin(swirl)
    swell = (1-(1-wave)**2)*(.74+.321*tuft)
    r += (11.31*noise(uv,1.417,987)+4*tuft)*np.sin(t*math.pi)
    h = -76.6-156*(1-t)**3+(16.42*swell+6*tuft)*np.sin(t*math.pi)
    v = np.stack([r*np.sin(a),h,-r*np.cos(a)],-1)
    # Quiet purples near the hole and the same apricot drift as the top banks.
    sunset = warmth(v.reshape(-1,3)).reshape(t.shape)
    base = mix("2c2a4e","463f74",smooth(.161,.844,t))
    fresh = mix("7568b5","ce8b9e",sunset*(.178+.543*t))
    c = mix(base,fresh,(.043+.422*swell)*np.sin(t*math.pi)**1.771)
    c = mix(c,"453d71",smooth(.67,.984,t))
    c = mix("292844",c,smooth(0,.17,t))
    sheet(k,v,c,wrap=True,reverse=True)
    glints(k)
    sky.add("cloud_down",k)


def build(sky):
    # Angle, radius, altitude, width, rise, depth, lobes, detail.
    layout = [
        # The main court and four outlying islands.
        (16,139,-43.7,106,13.26,22,9,2),
        (86,116,-38.9,74,12.89,18,7,2),
        (165,99,-39.56,79,13.7,19,7,2),
        (-108,122,-41.66,86,13.27,21,8,2),
        (-54,110,-38.51,53,12.04,14,6,2),
        # Nearer billows are deliberately deeper and darker at the gap.
        (-46,61,-35.7,42,10.3,11,6,1),
        (13,51,-48.39,37,9.14,10,6,1),
        (77,59,-52.21,52,11.55,12,6,1),
        (129,53,-38.91,48,8.37,9,5,1),
        (177,59,-52.7,54,13.2,13,5,1),
        (-136,63,-39.76,55,10.7,14,6,1),
        (-91,58,-52.6,43,8.13,11,5,1),
        # Little gaps for the stars and the peach haze beneath the court.
        (-13,85,-35.48,46,8.6,11,6,1),
        (37,78,-36.58,42,9.41,12,6,1),
        (61,129,-37.62,64,11.35,13,5,1),
        (129,157,-51.6,77,14.81,21,7,1),
        (-160,126,-40.51,72,12.66,14,5,1),
        (-72,97,-32.58,44,11.14,12,5,1),
        # Broken banks at the far edge of the archipelago.
        (-161,232,-37.14,123,17.41,26,8,0),
        (-136,191,-38.73,83,17.61,27,7,0),
        (-86,211,-38.24,144,21.53,23,8,0),
        (-65,178,-31.75,92,23.74,24,8,0),
        (-28,221,-18.51,117,19.59,34,8,0),
        (14,206,-42.15,106,13.73,33,8,0),
        (46,229,-22.69,102,21.13,24,8,0),
        (74,208,-32.42,94,13.21,24,6,0),
        (106,179,-19.96,87,20.81,23,6,0),
        (128,242,-39.22,117,18.36,32,7,0),
        (172,239,-25.38,144,17.26,18,8,0),
    ]
    for index,(*values,detail) in enumerate(layout):
        island(sky,*values,966+index,detail)
    down(sky)
