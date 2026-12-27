"""Baked sunset, lacquer highlights, window pools and aerial perspective."""
import numpy as np

from silks import Kit, mix, noise, smooth, unit, vertex_normals

SUN = unit(np.array([-.441,.586,-.823]))
SOFTBOX = unit(np.array([.32,.769,.713]))


def warmth(v):
    d = np.linalg.norm(v[:,[0,2]],axis=1)
    return smooth(-.61,1.01,-v[:,2]/np.maximum(d,.001))**2


def sky_gradient(directions):
    """Suggested back plate for CPU proofs, with the afterglow toward north."""
    y = directions[:,1]
    facing = warmth(directions)
    c = mix("292844","453d71",smooth(-.77,-.24,y))
    rim = mix("87659a","ff9b82",facing)
    c = mix(c,rim,smooth(-.26,-.004,y))
    c = mix(c,"674f9f",smooth(.006,.286,y))
    c = mix(c,"191946",smooth(.259,.79,y))
    return c


def lamps(sky,v,n):
    ends = v.min(0),v.max(0)
    pool = np.zeros_like(v)
    for point,radius,tint in sky.lights:
        if np.any(point+radius<ends[0]) or np.any(point-radius>ends[1]):
            continue
        rel = point-v
        d2 = np.sum(rel*rel,axis=1)
        lit = d2<radius*radius
        d = np.sqrt(d2[lit])
        lambert = np.clip(np.sum(rel[lit]*n[lit],axis=1)/np.maximum(d,.001),0,1)
        pool[lit] += tint*((1-d/radius)**1.87*(.267+.733*lambert))[:,None]
    return pool


def glint(v,n,shine):
    eye = unit([-1.75,4.67,11.3]-v)
    incidence = np.clip(np.sum(eye*n,axis=1),0,1)
    refl = 2*incidence[:,None]*n-eye
    along = np.maximum(0,refl@SUN)**11
    ribbon = np.maximum(0,refl@SOFTBOX)**17
    stripe = np.exp(-((refl[:,1]-.264)/.149)**2)
    rim = (1-incidence)**3*(.25+.75*smooth(-.47,.728,n[:,1]))
    flash = (along*.714+.153*stripe)[:,None]*[1,.691,.337]
    flash += (ribbon*.21)[:,None]*[.562,.637,1]
    flash += (rim*.118)[:,None]*[.994,.856,.987]
    return flash*shine[:,None]**1.853


def air(v, heat):
    d = np.linalg.norm(v[:,[0,2]],axis=1)
    far = smooth(57,244,d)
    depth = smooth(-3,-71,v[:,1])
    near = smooth(35,124,d)
    density = .023+.062*near+.446*far**1.37+.281*depth
    colour = mix("756aa1","c27995",warmth(v)*.493)
    veil = mix(colour,"514777",depth*.907)
    alpha = np.clip(density*(1-.53*heat),0,.89)
    return veil,alpha


def bake(sky, name, k, tree, rays):
    v,f,dye,uv = k.arrays()
    gloss = np.maximum(0,uv[:,0])
    heat = uv[:,1]
    if name.startswith("cloud_") or name=="horizon":
        # Palette already resolved in the sculpting pass.
        c = dye
    else:
        n = vertex_normals(v,f)
        high = smooth(-53,6,v[:,1])
        bounce = np.clip(n[:,1]*.5+.5,0,1)
        sun = np.maximum(0,n@SUN)
        key = np.maximum(0,n@SOFTBOX)
        pulse = lamps(sky,v,n)
        base = mix([.084,.057,.163],[.423,.416,.646],bounce)
        base += sun[:,None]*[.86,.478,.236]+key[:,None]*[.246,.217,.263]
        base *= mix([.47,.503,.671],[1,1,1],high)
        c = dye*(base+pulse) + glint(v,n,gloss)*(.43+.57*high[:,None])
        if rays and tree is not None:
            from kit import ambient
            occ = ambient(v,n,tree,rays=rays,reach=3.81,seed=736)
            c *= (.357+.643*occ[:,None])
        c *= 1+.068*noise(v,.561,427)[:,None]
        c += .083*pulse
        # Keep the small windows warm under the cold rim light.
        c = mix(c,dye,smooth(.04,.694,heat))
        luma = c @ [.244,.671,.085]
        c = mix(c,np.broadcast_to(luma[:,None],c.shape),(.038+.136*(1-high))*(1-heat))
        veil, alpha = air(v,heat)
        c = mix(c,veil,alpha)
        if name.startswith("lanes_"):
            veil = mix("8c73a7","f5988b",warmth(v))
            low = mix("564575","955e80",warmth(v))
            veil = mix(low,veil,smooth(-53,-18,v[:,1]))
            c = mix(c,veil,.294+.174*(1-high))
            heat = heat*.714
    p = Kit()
    # Exporter flips V. Only loose fabric carries a nonzero U.
    p.add(v,f,np.clip(c,0,1),np.stack([np.maximum(0,-uv[:,0]),1-heat],-1))
    return p
