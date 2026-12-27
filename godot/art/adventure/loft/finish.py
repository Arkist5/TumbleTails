"""Bake workshop light once. All emissive masks remain available to the game."""
import numpy as np

from workshop import Kit, mix, noise, rng, sheet, smooth, unit, vertex_normals


def shafts(hall):
    """A few thin, tapering sheets behind the play volume, one transparent draw."""
    model = Kit()
    motes = rng(10386)
    for origin, end, across, width, tint in hall.sun:
        # Narrow interruptions echo the bars in the rose windows. The warm
        # and pale stripes spread slightly as they cross the pillars.
        t, u = np.meshgrid([0,.24,.5,.68,1], np.linspace(0,1,37), indexing="ij")
        lateral = width*(u-.5)*(1+t*.33)
        pts = origin + (end-origin)*t[...,None] + lateral[...,None]*across
        bars = np.abs(np.sin(6*np.pi*u+.184))
        shade = .33+.59*smooth(.14,.651,bars)+.071*np.sin(20.146*u)
        light = mix(tint,"ffe6a6",.431*(1-t))
        sheet(model, pts, light*shade[...,None], np.stack([u,t],-1))
        # Dust drifting near the glass shares the exact same feathered UV
        # profile. Its warmer ivory paint is a vertex flag (linear green > .7).
        forward = np.cross(across,[0,1,0])
        for _ in range(round(width*4.7)):
            t = motes.uniform(.127,.831)
            x = motes.uniform(-.413,.413)*width
            p = origin + (end-origin)*t + x*across + forward*motes.uniform(-1.18,1.36)
            size = motes.uniform(.069,.196)
            u,v = np.meshgrid([0.,1.],[0.,1.])
            a = motes.uniform(0,np.pi)
            right = np.cos(a)*across + np.sin(a)*np.array([0,1,0])
            up = np.cross(forward,right)
            pts = p+size*((u-.5)[...,None]*right+1.27*(v-.5)[...,None]*up)
            fleck = [1,motes.uniform(.733,.941),motes.uniform(.28,.612)]
            sheet(model,pts,fleck,np.stack([u,v],-1),reverse=True)
    if model.n:
        hall.add("shafts",model)


def window_spill(hall, v):
    strength = np.zeros(len(v))
    for start, end, across, width, _ in hall.sun:
        path = end-start
        # Continue a softer patch of light below the end of each visible
        # shaft. This puts the window's colour on the pillars and floor.
        t = (v[:,1]-start[1])/path[1]
        delta = v-start-path*t[:,None]
        x = delta @ across
        z = delta @ np.cross(across,[0,1,0])
        gap = .45+.55*smooth(.06,.53,np.abs(np.sin(x*2.7)))
        side = smooth(.73,.22,np.abs(x)/(width*(1+.22*np.maximum(0,t))))
        hot = gap*side*smooth(8.3,1.2,np.abs(z))*smooth(-.14,.24,t)*smooth(1.73,1.04,t)
        strength = np.maximum(strength,hot)
    return strength


def lanterns(hall, v, n):
    lo, hi = v.min(0), v.max(0)
    intensity = np.zeros_like(v)
    for q, r, tint in hall.lamps:
        if np.any(q+r<lo) or np.any(q-r>hi):
            continue
        offset = q-v
        squared = (offset*offset).sum(1)
        active = squared < r*r
        d = np.sqrt(squared[active])
        lit = (offset[active]*n[active]).sum(1)/np.maximum(.001,d)
        blend = (.34+.66*np.clip(lit,0,1)) * (1-d/r)**1.68
        intensity[active] += blend[:,None]*tint
    return intensity


def burnish(v, n, gloss, lamp, upward):
    """Thin warm glints on brass, a wider cool band across the lacquer."""
    view = unit([0,6,10]-v)
    vdotn = np.clip((view*n).sum(1),0,1)
    reflected = 2*vdotn[:,None]*n-view
    y = reflected[:,1]
    sky = np.maximum(0,reflected @ unit([-.61,.67,.39]))**14
    strip = np.exp(-((y-.36)/.133)**2) * (.27+.73*upward)
    amber = np.maximum(0, reflected @ unit([.66,.51,-.43]))**18
    rim = (.18+.39*upward)*(1-vdotn)**3
    highlight = (sky*.487+strip*.169+rim*.211)[:,None]*[.91,.85,.76]
    highlight += (amber*.306)[:,None]*[1,.61,.274] + .136*lamp
    return highlight*gloss[:,None]**1.79


def lower_shadows(v):
    """The track and workbenches overhang the boards by several metres."""
    x,y,z = np.abs(v).T
    pit = smooth(6.8,2.1,np.abs(np.hypot(x,z)-25.55))
    table = smooth(18,14,x)*smooth(6.4,1.34,abs(z-12.24))
    bobbin = smooth(6.1,2.7,np.hypot(x-18.91,z))
    dark = np.maximum.reduce([pit*.53,table*.41,bobbin*.46])
    return 1-dark*smooth(22.1,25.7,y)


def bake(hall, name, model, tree, rays):
    v, f, pigment, uv = model.arrays()
    if name != "shafts":
        n = vertex_normals(v,f)
        gloss, heat = uv.T.copy()
        up = np.clip(n[:,1]*.5+.5,0,1)
        height = smooth(-25.3, 4.8, v[:,1])
        key = np.clip(n @ unit([-.54,.77,.41]),0,1)
        warm = np.clip(n @ unit([.32,.48,-.83]),0,1)
        beam = window_spill(hall,v)
        lamp = lanterns(hall,v,n)
        # A cooler, quieter lower hall sits behind all the playable machinery.
        sky = mix([.129,.139,.258],[.533,.571,.73],up)
        sky += key[:,None]*[.43,.319,.178] + warm[:,None]*[.356,.209,.123]
        sky *= mix([.389,.413,.572],[1.0,.938,.988],height)
        sky += lamp + (beam*(.54+.55*up))[:,None]*[.745,.398,.123]
        if name=="well":
            sky *= lower_shadows(v)[:,None]
        light = pigment*sky + burnish(v,n,gloss,lamp,up)*(.381+.619*height[:,None])
        if tree is not None and rays:
            from kit import ambient
            occ = ambient(v,n,tree,rays=rays,reach=3.71,seed=542)
            light *= (.323+.677*occ[:,None])
        # Variation in the lacquer survives down to thumbnail size.
        light *= 1 + (.052*noise(v,1.21,879)*(.77+.2*up))[:,None]
        light += lamp*.059 + (beam*.089)[:,None]*[1,.538,.213]
        light = mix(light,pigment,smooth(.015,.89,heat))
        luma = light @ [.251,.632,.117]
        light = mix(light,np.broadcast_to(luma[:,None],light.shape),
                    (.035+.163*(1-height))*(1-heat))
        veil = smooth(31,68,np.linalg.norm(v[:,[0,2]],axis=1))
        fog = .047+.115*veil+.259*(1-height)
        haze = mix("3e3853","653e59",height)
        pigment = mix(light,haze,fog*(1-.77*heat))
        uv[:,0] = np.clip(beam,0,1)
    # Blender flips V on glTF export.
    uv[:,1] = 1-uv[:,1]
    result = Kit()
    result.add(v,f,np.clip(pigment,0,1),uv)
    return result
