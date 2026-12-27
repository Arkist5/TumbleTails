"""Bent coconut palms, appliqué leaves and hibiscus colour."""
import math

import numpy as np

from trade import TAU, CORAL, HONEY, LEMON, color, cord, face, mix, orb, rng, sheet, spin, turn

GREEN = ("227960", "2a9c61", "51b651", "9bc93a", "b6dd45")
JADE = ("145d62", "168676", "23a67a", "67be54", "a6d948")
LIME = ("428b4b", "70aa37", "a6cb37", "d2db43", "efe669")


def leaf(k, at, bearing, reach, rise, drop, width, palette, seed, detail=1, wind=1.0):
    """The green blade is folded around a pale spine, with cut-out fingers."""
    rand = rng(seed)
    if detail == 0:
        t = np.array([0, .17, .31, .33, .37, .46, .49, .53, .655, .69, .73, .83, .91, 1.0])
    elif detail == 1:
        t = np.array([0, .24, .44, .48, .54, .69, .82, 1.0])
    else:
        t = np.array([0, .27, .54, .83, 1.0])
    shape = np.sin(np.pi*t)**0.71
    sides = np.tile([-1, 0.0, 1], (len(t), 1))
    if detail == 0:
        sides[3, 0], sides[6, 2], sides[9, 0] = -0.28, 0.24, -0.12
    elif detail == 1:
        sides[3, 0 if seed%2 else 2] *= 0.18
    v = np.zeros((len(t), 3, 3))
    v[:, :, 0] = (reach*t)[:, None] + 0.06*reach*shape[:, None]*np.abs(sides)
    spine = np.sin(t*np.pi)*rise-drop*t*t
    v[:, :, 1] = spine[:, None] - shape[:, None]*np.abs(sides)*0.41*width
    v[:, :, 2] = shape[:, None]*width*sides + rand.uniform(-0.1, 0.1)*reach*t[:, None]**2
    v = v @ turn(-bearing, rand.uniform(-0.39,0.39)).T
    c = mix(palette[1], palette[4], t*0.77 + shape*0.12)[:, None, :]
    c = c*np.array([0.84,1.13,0.73])[None, :, None]
    u = wind*(0.14+0.86*t**1.57)
    uv = np.stack([u, np.zeros_like(u)], -1)[:, None, :]
    sheet(k, v+at, c, uv, reverse=True, back=True)


def palm(k, base, height, lean, seed, detail=1):
    rand = rng(seed)
    n, segments = [(9, 8), (7, 6), (6, 4)][detail]
    # A row below every cuff catches the shadow of the bamboo ring above.
    q = np.arange(segments) / segments
    q = np.r_[np.column_stack([q-0.008, q+0.019]).ravel(), 1.0]
    q[0] = -0.15
    t = np.maximum(0, q)
    cu = 0.04*t + 1.76*t**2 - 0.80*t**4
    r = height*(0.045-0.024*t)
    r[1::2] *= 1.14
    r[0] *= 1.58
    trunk = np.stack([r, q*height, cu*lean[0], cu*lean[1]], -1)
    shades = color(["814232", HONEY]*segments+["724731"])
    uv = np.stack([0.14*t*t, t*0], -1)[:, None, :]
    spin(k, base, trunk, shades, n, uv=uv)
    pos = np.add(base, [lean[0], height, lean[1]])
    phase = rand.uniform(0, TAU)
    count = (12, 9, 7)[detail]
    for i in range(count):
        high = i >= count-3
        length = height*rand.uniform(0.40, 0.55)*(0.84 if high else 1.0)
        a = phase + i*TAU*0.382 + rand.uniform(-0.09, 0.09)
        drop = rand.uniform(-0.36,-0.10) if high else rand.uniform(0.26,0.66)
        palette = GREEN if high or i%3 else JADE
        leaf(k, pos, a, length, length*rand.uniform(0.15,0.39), length*drop,
             length*rand.uniform(0.22,0.31), palette, seed*10+i, detail)
    if detail < 2:
        for i in range(3 if detail == 0 else 2):
            a = phase+i*TAU/3
            at = pos+height*np.array([0.053*np.cos(a), -0.038, 0.053*np.sin(a)])
            orb(k, at, (0.046*height,0.057*height,0.046*height), "8f462a" if i else "ac6b32",
                7, 4, turn(a,0.28), (0.13,0))
    return pos


def rosette(k, at, radius, seed, palette=GREEN):
    rand = rng(seed)
    for i in range(6):
        r = radius*rand.uniform(0.53,1.1)
        leaf(k, at, seed+i*2.399, r, r*0.38, -radius*(i+1)/6, r*0.32,
             palette, seed*10+i, 2, 0.38)


def hibiscus(k, at, size, seed, shade=CORAL):
    # Five folded petals, a golden star of pollen at the centre.
    a = np.arange(10)*(TAU/10)
    radii = np.tile([1,0.47],5)
    tilt = turn(0.28*np.sin(seed), 0.73+0.28*np.cos(seed))
    v = np.stack([radii*np.cos(a), 0.4*radii, radii*np.sin(a)],-1)*size @ tilt.T
    pts = np.vstack((v, [0,0,0]))
    f = np.array([((i+1)%10, i, 10) for i in range(10)])
    c = np.vstack((mix(shade, "ff8d79", radii*0.53), color(shade)))
    k.add(pts+at, f, c)
    k.add(pts+at-tilt @ [0,.009,0], f[:,::-1], c)
    orb(k, at+tilt @ [0,0.33*size,0], (size*0.26,)*3, LEMON, 5, 2)


def vine(k, at, depth, seed, side=1):
    # Split into two trailing curls from the same break in the cliff.
    for branch in (0,1):
        t = np.linspace(0,1,10)
        x = side*(branch-.5)*1.14+.26*np.sin(7*t+seed)
        z = np.sin(t*2.61)*.24+1.06*t**.41
        v = np.stack([x,-depth*(1-.44*branch)*t,z],-1)+at
        cord(k,v,np.linspace(.126,.071,10),"276756",4,False)
        for i in range(1,10):
            s = (-1)**(i+branch)
            point = v[i]
            r = .43-.17*t[i]
            points = point + np.array([[0,.19,.04],[s*r,.12,.16],
                                       [s*r*.93,-.33,.26],[s*.11,-.31,.14]])
            face(k,points[::-s],JADE[(i+seed)%4],back=True)


def thicket(k, at, size, seed, count=4, bloom=False):
    rand = rng(seed)
    for i in range(count):
        a = i*2.399
        p = np.add(at, size*np.array([0.64*math.cos(a), 0.26+0.078*i, 0.51*math.sin(a)]))
        c = rand.choice(["1f795d", "2c985a", "62b54c", "99c442", "248664"])
        w = size*rand.uniform(0.52,0.86)
        # Several small lobes share a soft top edge and a cooler underside.
        def leafy(v,ang):
            wave = .083*np.sin(3*ang+a)+.061*np.cos(5*ang+seed)
            v[...,0] *= 1+wave
            v[...,2] *= 1+wave
            v[...,1] += np.array([0,.21,.71,1,.81,0])[:,None]*wave
            return v
        angle=np.linspace(-math.pi/2,math.pi/2,6)
        shades=mix(c,"103f48",[.51,.24,.08,0,0,0])
        shades=mix(shades,"b4db4c",[0,0,0,.059,.17,.24])
        spin(k,p,np.stack([np.cos(angle),np.sin(angle)],-1),shades,9 if w>1.3 else 7,
             (w,w*1.09,w*.84),turn(a),warp=leafy)
        if bloom and i%2:
            hibiscus(k, p+[0,0.75*w,0.47*w], w*0.48, seed+i)
