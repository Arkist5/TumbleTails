"""Turned finials, velvet roofs, windows, braid, banners and sewn terraces."""
import math

import numpy as np

from silks import (BRASS, BRICK, BRONZE, CRIMSON, GILT, GLOW, GOLD, HONEY, HOT, ICE, IDENTITY,
                   INDIGO, INK, Kit, LIGHT, METAL, MINT, NAVY, PEARL, PLUM, ROSE, RUBY, SATIN,
                   TAU, TEAL, VIOLET, WARM, WOOD, ZERO, arch, arch_outline, archivolt, block,
                   breeze, color, cord, drum, face, mix, orb, pane, polar, sheet, smooth, spin,
                   sunstar, tones, turn)


def star(k, p, r, ink=LIGHT, n=4, uv=HOT):
    sunstar(k,p,r,ink,n,.377 if n==4 else .509,uv)


def gem(k, p, w, h, ink=TEAL, uv=WARM):
    """A rose cut, with contrasting facets around a flat table."""
    t = np.arange(6)*TAU/6
    outline = np.stack([.49*w*np.sin(t),.5*h*np.cos(t),t*0],-1)
    body = np.stack([outline*1.123,outline,outline*.546+[0,0,.217*w]])
    body[1,:,2] = .043*w
    c = np.stack([color([BRONZE,BRASS,GOLD,BRASS,BRONZE,GOLD]),
                  mix(ink,NAVY,[.13,.19,.73,.57,.33,.03]),
                  mix(ink,LIGHT,[.61,.22,.07,.17,.38,.39])])
    sheet(k,body+p,c,uv,wrap=True)
    face(k,body[2,::-1]+p,mix(ink,LIGHT,[.41,.51,.29,.14,.04,.09]),uv)


def heart(k, p, radius):
    """Cut turquoise crystal. Two lobes meet at a small V above a raised table."""
    path = np.array([[0,-1.11],[.977,-.167],[1.109,.218],[1.018,.586],[.793,.819],
                     [.496,.91],[.223,.854],[0,.637],[-.223,.854],[-.496,.91],[-.793,.819],
                     [-1.018,.586],[-1.109,.218],[-.977,-.167]])
    v = np.column_stack([path,np.zeros(len(path))])
    local = Kit()
    for sign in (-1,1):
        for j in range(len(v)):
            a,b = v[j],v[(j+1)%len(v)]
            ridge = np.array([0,-.061,.446*sign])
            q = np.array([a,b,b*.71+[0,0,.361*sign],a*.71+[0,0,.361*sign]])
            tint = (TEAL,"24bdaa","19929c","239fba",MINT,ICE,TEAL)[j%7]
            face(local,q[::sign],mix(tint,MINT,[0,.19,.483,.13])[::sign],(0,.384))
            face(local,np.array([q[3],q[2],ridge])[::sign],
                 mix(TEAL,MINT,[.113,.621,(j%3)*.188])[::sign],(0,.616))
    cord(local,np.vstack([v,v[:1]]),.077,GILT,5,False,(.731,.206))
    star(local,(-.386,.469,.431),.282,LIGHT)
    k.merge(local,IDENTITY*radius,p)


def window(k, p, w, h, *, glow=GLOW, energy=.56, rich=False):
    """A recessed arch. The glass fades into amber in the lower panes."""
    x,y,z = p
    arch(k,(x,y-.05*w,z),.629*w,h-.385*w,INK,WOOD,7 if rich else 5)
    shape = arch_outline(.47*w,h-.507*w,8 if rich else 5)
    points = np.column_stack([shape,np.full(len(shape),.057*w)])
    c = mix(mix(glow,BRICK,.551),mix(glow,PEARL,.419),
            smooth(-.073,h*.93,shape[:,1]))
    face(k,points+p,c,(0,energy))
    if rich:
        archivolt(k,p,.678*w,h-.42*w,.073*w,.127*w,BRASS,8,METAL)
        pane(k,x,y+.484*h,z+.081*w,.091*w,.94*h,BRONZE)
        pane(k,x,y+.649*h,z+.091*w,.967*w,.083*w,BRONZE)
        block(k,(x,y-.073*w,z+.038*w),(w*1.587,w*.193,w*.49),GOLD,uv=METAL)


def ports(k, pos, radius, angles, width, height, *, rich=False, glow=GLOW, energy=.557):
    for j,a in enumerate(angles):
        item = Kit()
        window(item,ZERO,width,height,rich=rich,glow=glow,
               energy=energy*(.84+.158*math.cos(j*4.631)))
        k.merge(item,turn(a),polar(a,radius)+pos)


def swallow(k, p, length, height, side=1, tint=RUBY):
    """Forked silk in the high wind. The stitched edge is part of the cloth."""
    u,t = np.meshgrid(np.linspace(0,1,11),[0,.087,.38,.5,.62,.913,1])
    cut = np.maximum(0,1-2*np.abs(t-.5))
    x = side*length*u*(1-.246*cut*u**4)
    y = height*(-t-.183*u+.206*np.sin(u*TAU*1.23))
    z = height*(.263*np.sin(u*TAU*.963)+.151*u*t+.05*np.sin(TAU*t))
    c = tones(GOLD,tint,mix(tint,ROSE,.17),tint,tint,tint,HONEY)
    cloth = c[:,None]*(.883+.177*np.cos(u*TAU+.31*t))[...,None]
    sheet(k,np.stack([x,y,z],-1)+p,cloth,breeze(u*.81),reverse=side<0,back=True)


def ribbon(k,p,width,length,ink=CRIMSON,tip=.349,wind=.61):
    """A drooping heraldic banner. A sharp point and a pair of narrow gold borders."""
    u,t = np.meshgrid(np.array([-1,-.91,-.854,-.44,0,.44,.854,.91,1]),np.linspace(0,1,8))
    x = width*(.5*u*(1+.073*t)+.081*t*np.sin(TAU*t))
    y = -length*t+tip*t**4*width*np.abs(u)
    z = width*(.079*np.cos(1.63*TAU*u+t)+.026+.248*t*t)
    fade = .316*np.maximum(0,np.cos(u*TAU*1.68+t))
    c = mix(ink,ROSE,fade)
    c[:,[1,-2]] = color(GOLD)
    c[-1] = color(HONEY)
    sheet(k,np.stack([x,y,z],-1)+p,c,breeze(t*wind),back=True)


def dome(k,p,r,h,tint=VIOLET,trim=GOLD,*,silhouette="onion",flutes=8,detail=1):
    """A sewn roof, a cylindrical ogee or a bell. Raised seams meet under the pin."""
    profiles = {
        "onion":[(1.024,.015),(1.11,.172),(1.12,.304),(.984,.482),(.683,.652),
                 (.368,.752),(.161,.871),(.087,1)],
        "bell":[(1.146,.006),(1.096,.053),(.879,.094),(.635,.179),(.471,.377),
                (.336,.612),(.141,.879),(.068,1)],
        "round":[(1.033,0),(.981,.211),(.889,.549),(.738,.748),(.56,.862),
                 (.377,.944),(.239,.979),(.091,1)],
        "spire":[(1.06,.015),(1.042,.06),(.871,.188),(.614,.345),(.493,.505),
                 (.367,.748),(.159,.869),(.067,1)]}
    profile = np.array(profiles[silhouette])
    if not detail:
        profile = profile[[0,1,3,5,6,7]]
    n = flutes*(4 if detail else 2)
    a = np.arange(n)*TAU/n
    seam = (.5+.5*np.cos(flutes*a))**2
    rho = profile[:,0,None]*r*(1-.061*seam)
    y = h*profile[:,1,None]+a*0
    v = polar(a,rho,y)
    t = profile[:,1,None]
    dye = mix(tint,INDIGO,.362*t+.304*seam)
    dye = mix(dye,mix(PEARL,tint,.47),.114*smooth(.31,1,t))
    sheet(k,v+p,dye,SATIN,wrap=True,reverse=True)
    if detail:
        for j in range(flutes):
            cord(k,v[:,j*4]+p,.036*r,trim,4,False,METAL)
    drum(k,p,profile[0,0]*r*1.042,.179*r,trim,max(10,flutes*2),uv=METAL)
    drum(k,np.add(p,[0,h,0]),.165*r,.281*r,BRASS,8,uv=METAL)
    orb(k,np.add(p,[0,h+.197*r,0]),(.194*r,)*3,trim,8 if detail else 6,
        4 if detail else 3,uv=(.71,.17))


def festoon(k, p, radius, drops, depth, ink, *, segments=5, height=.317):
    """A puffed valance with a bright sewn hem around a circular gallery."""
    a = np.arange(drops*segments)*TAU/(drops*segments)
    fullness = np.abs(np.sin(a*drops*.5))
    t = np.array([0,.128,.259,.673,1])[:,None]
    length = depth*(height+(1-height)*fullness)
    r = radius+(.126*depth)*((1-t)*fullness+np.sin(math.pi*t))
    v = polar(a,r,-length*(1-t))
    dye = tones(BRONZE,GOLD,ink,mix(ink,ROSE,.174),ink)
    sheet(k,v+p,dye[:,None]*(.69+.31*fullness)[None,:,None],SATIN,
          wrap=True,reverse=True,back=True)


def pendant(k, p, radius, ink=GLOW, energy=.56, ornate=False):
    """A pierced tassel lantern hung from its upper cap."""
    r = radius
    n = 8 if ornate else 6
    spin(k,p,[(0,-3.41),(.33,-3.19),(.573,-2.83),(.936,-1.92),(.99,-1.13),
              (.67,-.649),(.736,-.514),(.246,-.213),(.209,.064)],
         [HONEY,BRONZE,BRASS,ink,LIGHT,ink,GOLD,BRASS,BRONZE],n,(r,r,r),
         uv=np.array([METAL]*3+[(0,energy)]*3+[METAL]*3)[:,None])
    if ornate:
        for j in range(4):
            a = j*TAU/4
            line = polar(a,np.array([.547,.958,1,.723]),[-2.888,-1.94,-1.12,-.536])
            cord(k,line*r+p,.076*r,BRONZE,4,False,METAL)


def cushion(k,p,width,depth,height,tint=PLUM,rim=GOLD,folds=16):
    """A floating tufted plinth with a corded turning at the upper edge."""
    a = np.arange(folds*4)*TAU/(folds*4)
    profile = np.array([[.013,-1],[.379,-.94],[.65,-.78],[.864,-.62],[.951,-.47],
                        [1,-.276],[.99,-.104],[.917,-.016],[.82,0],[0,0]])
    t = profile[:,1,None]
    r = profile[:,0,None]
    wave = .5+.5*np.cos(folds*a)
    modifier = (.061*wave**2)*smooth(.13,.43,-t)
    radius = r*(1-modifier)
    pts = polar(a,radius,(t+.046*wave*smooth(0,.34,-t))*height)
    pts *= (width,1,depth)
    dye = mix(tint,INK,.19+.457*(-t)+.34*wave*wave)
    sheet(k,pts+p,dye,SATIN,wrap=True,reverse=True)
    for j,paint in ((5,BRASS),(7,rim)):
        cord(k,np.vstack([pts[j],pts[j,:1]])+p,.038*height,paint,5,False,METAL)
