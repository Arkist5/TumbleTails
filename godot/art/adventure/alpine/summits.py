"""A ring of glacial peaks above a darker, wooded hanging valley."""
import numpy as np

from enamel import COLD, TAU, Kit, fbm, grid, mix, noise, rng, smooth, surface, unit

# Bearing clockwise from +Z and height of snow line silhouette. The long
# shoulder of each pass has a short counter-slope on the next mountain.
CREST = [
    (0, 43), (7, 50), (11, 47), (19, 71), (22, 66), (25, 68), (32, 43),
    (42, 55), (48, 44), (53, 46), (58, 61), (60, 58), (64, 72), (71, 54),
    (75, 59), (79, 46), (86, 37), (93, 45), (97, 43), (105, 73), (110, 70),
    (116, 54), (120, 57), (124, 54), (130, 62), (134, 54), (140, 41),
    (147, 48), (151, 44), (155, 58), (158, 53), (163, 67), (166, 58),
    (174, 43), (179, 48), (183, 38), (188, 43), (192, 38), (195, 46),
    (199, 39), (204, 44), (208, 36), (211, 34), (214, 36), (217, 43),
    (220, 65), (223, 56), (230, 40),
    (237, 56), (241, 50), (245, 53), (251, 66), (255, 61), (263, 40),
    (271, 44), (274, 40), (282, 61), (287, 56), (291, 59), (297, 69),
    (303, 54), (305, 56), (310, 47), (316, 42), (320, 48), (327, 41),
    (331, 55), (334, 51), (340, 76), (343, 64), (347, 68), (354, 51),
    (360, 43),
]


def cut(kit, v, paint, field):
    """Cut a clean paint boundary through the mesh along one contour."""
    edges = grid(*v.shape[:2], True)
    s = field.ravel()
    v, paint = v.reshape(-1, 3), paint.reshape(-1, 3)
    masks = s[edges] >= 0
    inside = masks.all(axis=1)
    new_v, new_c, tris, crossing = [], [], [], {}
    for tri in edges[masks.any(axis=1) & ~inside]:
        poly = []
        for i in range(3):
            a, b = tri[i-1], tri[i]
            if (s[a] >= 0) != (s[b] >= 0):
                key = (min(a, b), max(a, b))
                if key not in crossing:
                    crossing[key] = len(v) + len(new_v)
                    t = s[a]/(s[a]-s[b])
                    new_v.append(v[a] + t*(v[b]-v[a]))
                    new_c.append(paint[a] + t*(paint[b]-paint[a]))
                poly.append(crossing[key])
            if s[b] >= 0:
                poly.append(b)
        tris.extend((poly[0], poly[i-1], poly[i]) for i in range(2, len(poly)))
    kit.add(np.vstack((v, new_v)), np.vstack((edges[inside], tris)), np.vstack((paint, new_c)), COLD)


def ridges(kit, near):
    cols, rows = (328, 14) if near else (784, 38)
    # Spend triangles on the snow cap, sparingly on the hidden toe.
    front = np.array([0, 0.19, 0.34, 0.43, 0.51, 0.56])
    a, t = np.meshgrid(np.arange(cols)*(TAU/cols),
                       np.r_[front, np.linspace(0.6, 1.0, rows-len(front))])
    if near:
        ridge = 18 - 5.7*np.cos(6*a+0.4) + 2.7*np.sin(11*a+1.1)
        ridge += 1.4*np.cos(17*a-0.2) + 1.35*np.sin(23*a+2.2)
        toe, reach, width, height = 115.8, 21.7, 1.05, -42
    else:
        angle, level = np.array(CREST).T
        ridge = np.interp(np.degrees(a), angle, level)
        toe, reach, width, height = 141.0, 62.8, 2.35, -20
    # A slow curl in each arête, faster ripples cutting into the glacier.
    uv = np.stack([np.sin(a), np.cos(a), t*0.24], -1)
    big = fbm(uv, 6.0, 3, 97 if near else 5)
    small = fbm(uv, 23.0, 3, 43 if near else 29)
    rib = 1.0 - 2.0*np.abs(noise(uv, 12.0, 79))
    ridge = np.maximum(10 if near else 32, ridge + width*(small*2 + big + rib*0.55))
    r = toe + t*(reach + width*(big*4.5 + rib*1.1 + small*1.25))
    h = height + t*(ridge-height)
    theta = a + 0.034*(1-t)*np.sin(a*7+2*t) + 0.012*np.sin(13*a+4*t)
    v = np.stack([r*np.sin(theta), h, r*np.cos(theta)], -1)
    n = unit(np.cross(np.gradient(v, axis=0), np.roll(v, -1, axis=1)-np.roll(v, 1, axis=1)))
    light = n[..., 0]*np.cos(theta) - n[..., 2]*np.sin(theta)
    up = n[..., 1]
    if near:
        c = mix("434c82", "6f79ac", smooth(-0.15, 0.68, up - light*0.59))
        c = mix(c, "515e9a", 0.65*smooth(0.94, 0.75, t))
        surface(kit, v, c, wrap=True)
    else:
        # A break in the snow reveals violet rock. A different grain cuts
        # across the light in each direction, like a pair of woodblocks.
        s = a + 0.115*t + 0.035*small
        sheet = np.stack([np.sin(s), np.cos(s), t*0.75], -1)
        shale = fbm(sheet, 28.0, 3, 58)
        fault = noise(sheet*[-0.7, 1, 1.42], 14.5, 78)
        rim = np.gradient(ridge, axis=1) / (TAU*205/cols)
        contrast = -light*0.93 + 0.22*rim + 0.28*shale + 0.18*big
        sun = 0.62*smooth(-0.06, 0.13, contrast) + 0.38*smooth(-0.83, 0.92, contrast)
        rock = mix("373d73", "7081b3", sun)
        rock *= (1 + 0.21*fault + 0.14*shale)[..., None]
        snow = mix("636eb0", "a7c5f1", sun)
        snow = mix(snow, "f8c7d4", 0.58*smooth(52, 74, h)*sun)
        snow = mix(snow, "bedcfe", 0.39*smooth(0.66, 0.09, np.abs(a-3.53))*smooth(0.90, 1.0, t))
        snowline = t + 0.10*shale + 0.078*fault + 0.14*(up-0.5) + 0.05*big
        snowline += 0.08*smooth(0.9, 0.99, t)
        fog = 0.74*smooth(61, 16, h)
        cut(kit, v, mix(rock, "8387c4", fog), 0.805-snowline)
        cut(kit, v, mix(snow, "8387c4", fog), snowline-0.805)


def tree_line(kit):
    # Low-contrast scalloped silhouettes in front of the glaciers. Successive
    # hills breathe independently and fade to blue mist at their feet.
    rand = rng(217)
    for level, (radius, height, top, bottom) in enumerate([
            (130, 11.0, "454d82", "676ba9"),
            (124, 5.0, "354875", "5866a0"),
            (122, -1.5, "273a67", "435383")]):
        count = 615 - 65*level
        a = np.arange(count)*(TAU/count)
        h = height + np.cos(5*a+level*2)*4.7 + np.sin(9*a+level)*2.6 + np.cos(13*a-2*level)*1.9
        floor = h - 3.9
        tip = h + rand.uniform(0.8, 5.1, count)
        h += rand.uniform(-0.82, 0.53, count)
        xz = np.stack([np.sin(a), np.cos(a)], -1)
        row = np.stack([xz[:, 0]*radius, h, xz[:, 1]*radius], -1)
        v = np.stack([row.copy(), row.copy(), row.copy()])
        v[0, :, 1], v[1, :, 1] = -60, floor
        c = mix(bottom, top, [0, 0, 1])
        surface(kit, v, np.broadcast_to(c[:, None], v.shape), wrap=True)
        peak = row.copy()
        peak[:, 1] = tip
        tangent = np.stack([np.cos(a), np.zeros(count), -np.sin(a)], -1)
        left = tangent*rand.uniform(0.58, 1.24, count)[:, None]
        row[:, 1] -= 0.5
        crown = np.stack([row - left, peak, row + left], axis=1)
        shade = mix(top, bottom, rand.uniform(0, 0.19, count))
        kit.add(crown.reshape(-1, 3), np.arange(count*3).reshape(-1, 3),
                np.repeat(shade, 3, axis=0), COLD)


def beyond(kit):
    a = np.arange(624)*(TAU/624)
    h = 43 + 11*np.sin(8*a-1) + 6*np.sin(15*a) + 3.2*np.cos(35*a+0.5)
    h += rng(58).uniform(-1.1, 1.1, len(a))
    h -= 10.75*smooth(0.34, 0.14, np.abs(a-3.49))
    v = np.stack([224*np.sin(a), h, 224*np.cos(a)], -1)
    shape = np.stack([v*[1, 0, 1], v])
    c = mix("767fb0", "9f9eca", smooth(14, 55, shape[..., 1]))
    surface(kit, shape, c, wrap=True)


def peaks():
    from foothills import towns

    kit = Kit()
    beyond(kit)
    for near in (False, True):
        ridges(kit, near)
    tree_line(kit)
    towns(kit)
    return kit
