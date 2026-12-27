"""The little joinery shop shared by the five stops on the adventure map.

Dimensions and rotations are in Godot space, Y up, Z toward the visitor.
The palette lives on the vertices. All the toys share just three materials.
"""
import math
import sys
from pathlib import Path

import numpy as np

sys.dont_write_bytecode = True
HERE = Path(__file__).resolve().parent
GODOT = HERE.parents[2]
sys.path.insert(0, str(GODOT / "art/arena"))
from kit import Kit, TAU, ambient, lathe, tree_of, triangle_normals, tube, turn, vertex_normals

I = np.eye(3)
X = turn(roll=-math.pi / 2)
Z = turn(pitch=math.pi / 2)
SATIN, ENAMEL, GILT = range(3)


def rgb(value):
    q = np.array(list(bytes.fromhex(value))) / 255.0
    return np.where(q < 0.04045, q / 12.92, ((q + 0.055) / 1.055)**2.4)


INK, NIGHT, COCOA, OAK, TOAST = map(rgb, ("251c3e", "182e60", "613130", "a54a2b", "db7941"))
HONEY, GOLD, BUTTER, MILK, WHITE = map(rgb, ("cd7323", "ffbd38", "ffe17d", "fff0cb", "fffcf5"))
ROSE, RUBY, RED, VERMILION = map(rgb, ("ff8da2", "ae1742", "f02e4b", "f84527"))
MOSS, JADE, AQUA, MINT = map(rgb, ("166556", "19aa79", "3bd8c3", "95f5d0"))
PLUM, VIOLET, LILAC = map(rgb, ("452370", "7844bf", "bd93fa"))
BLUE, ICE = map(rgb, ("315cbb", "b8edff"))


def axis(direction):
    """A frame for a beam or spindle whose length follows local Y."""
    y = np.asarray(direction) / np.linalg.norm(direction)
    x = np.cross(y, (0, 0, 1) if abs(y[2]) < 0.98 else (1, 0, 0))
    x /= np.linalg.norm(x)
    return np.stack((x, y, np.cross(x, y)), axis=1)


def circle(angle, radius, height=0):
    return np.array([radius * math.sin(angle), height, radius * math.cos(angle)])


def soft_path(points, subdivisions=3):
    """Cardinal spline through control points. Preserve both end positions."""
    p = np.array(points, float)
    d = np.gradient(p, axis=0)
    rows = []
    for i in range(len(p) - 1):
        for j in range(subdivisions):
            t = j / subdivisions
            rows.append(p[i] * (1 - 3*t*t + 2*t**3) + p[i+1] * (3*t*t - 2*t**3)
                        + d[i] * t * (1-t)**2 - d[i+1] * t*t * (1-t))
    return np.array(rows + [p[-1]])


def joins(count, rings):
    """Counterclockwise section extruded along its normal."""
    start = np.arange(count)
    nxt = np.roll(start, -1)
    faces = []
    for row in range(rings - 1):
        a, b = start + row * count, nxt + row * count
        faces.extend([np.stack((a, b, b + count), 1), np.stack((a, b + count, a + count), 1)])
    return np.vstack(faces)


class Toy(Kit):
    def place(self, part, at=(0, 0, 0), spin=I, scale=1.0):
        self.merge(part, spin * np.asarray(scale), at)

    def turned(self, at, profile, paint, finish=ENAMEL, n=24, spin=I, scale=1, shape=None):
        lathe(self, profile, n, paint, (1, finish), shape)
        self.v[-1] = (self.v[-1] * scale) @ spin.T + at

    def drum(self, at, r, h, paint, lip=0.012, finish=ENAMEL, n=20, spin=I, scale=1):
        b = min(lip, h * 0.35, r * 0.42)
        profile = [(0, -h/2), (r-b, -h/2), (r, -h/2+b), (r, h/2-b), (r-b, h/2), (0, h/2)]
        self.turned(at, profile, paint, finish, n, spin, scale)

    def orb(self, at, radii, paint, finish=ENAMEL, n=12, rows=7, spin=I):
        profile = [(math.sin(t), -math.cos(t)) for t in np.linspace(0, math.pi, rows)]
        self.turned(at, profile, paint, finish, n, spin, radii)

    def hoop(self, at, radius, tube_radius, paint, finish=GILT, n=22, spin=I, sides=6):
        profile = [(radius + tube_radius*math.cos(t), tube_radius*math.sin(t))
                   for t in np.linspace(0, TAU, sides + 1)]
        self.turned(at, profile, paint, finish, n, spin)

    def pipe(self, path, r, paint, finish=ENAMEL, n=7, caps=True):
        tube(self, path, r, n, paint, (1, finish), caps=caps)

    def rod(self, a, b, radius, paint, finish=ENAMEL, n=10):
        self.pipe([a, b], radius, paint, finish, n)

    def plaque(self, at, points, depth, paint, lip=0.008, finish=ENAMEL, spin=I):
        """A raised cutout, with bevelled border and a centre fan on each face."""
        xy = np.asarray(points, float)
        if np.sum(xy[:, 0] * np.roll(xy[:, 1], -1) - xy[:, 1] * np.roll(xy[:, 0], -1)) < 0:
            xy = xy[::-1]
        n = len(xy)
        extent = np.ptp(xy, axis=0)
        bevel = min(lip, depth * 0.4, extent.min() * 0.19)
        inside = xy * (1 - 2 * bevel / extent)
        rows = [(inside, -depth/2), (xy, -depth/2+bevel), (xy, depth/2-bevel), (inside, depth/2)]
        if bevel == 0:
            rows = rows[::3]
        v = np.vstack([np.column_stack((p, np.full(n, h))) for p, h in rows])
        faces = [joins(n, len(rows))]
        for end, row, offset in [(0, 0, 0), (1, len(rows)-1, 1)]:
            a = np.arange(n) + row * n
            b = np.roll(a, -1)
            face = np.stack((a, b, np.full(n, len(v) + offset)), 1)
            faces.append(face if end else face[:, ::-1])
        v = np.vstack([v, [0, 0, -depth/2], [0, 0, depth/2]])
        self.add(v @ spin.T + at, np.vstack(faces), paint, (1, finish))

    def box(self, at, size, paint, r=0.024, finish=SATIN, spin=I, steps=2):
        x, y, d = np.array(size) * 0.5
        r = min(r, x * 0.96, y * 0.96)
        xy = []
        for i, (u, v) in enumerate([(1, 1), (-1, 1), (-1, -1), (1, -1)]):
            for t in np.linspace(i * TAU / 4, (i + 1) * TAU / 4, steps + 1):
                xy.append((u*(x-r) + r*math.cos(t), v*(y-r) + r*math.sin(t)))
        self.plaque(at, xy, d * 2, paint, r * 0.60, finish, spin)

    def beam(self, a, b, wide, depth, paint, finish=SATIN, r=0.01):
        delta = np.subtract(b, a)
        self.box(np.add(a, b)/2, (wide, np.linalg.norm(delta), depth),
                 paint, r, finish, axis(delta), 1)

    def cloth(self, surface, columns, rows, paint, thickness=0.023):
        """Sample a curved rectangle with the pattern facing +Z. Return its four edges."""
        v = np.array([[surface(u, t) for u in np.linspace(0, 1, columns)]
                      for t in np.linspace(0, 1, rows)])
        indices = np.arange(rows * columns).reshape(rows, columns)
        a = indices[:-1, :-1].ravel()
        b, c, d = a + 1, a + columns + 1, a + columns
        front = np.vstack((np.stack((a, b, c), 1), np.stack((a, c, d), 1)))
        rim = np.concatenate((indices[0, :-1], indices[:-1, -1], indices[-1, :0:-1], indices[:0:-1, 0]))
        xy = v.reshape(-1, 3)
        side = np.concatenate((rim, rim + len(xy)))
        wall = side[joins(len(rim), 2)[:, ::-1]]
        self.add(np.vstack((xy, xy - (0, 0, thickness))),
                 np.vstack((front, front[:, ::-1] + len(xy), wall)), paint, (1, SATIN))
        return v[0], v[:, -1], v[-1], v[:, 0]

    def star(self, at, radius, paint=GOLD, finish=GILT, spin=I, points=5, inner=0.52):
        t = np.arange(points * 2) * math.pi / points
        r = np.where(np.arange(len(t)) % 2, inner, 1.0) * radius
        self.plaque(at, np.stack((np.sin(t) * r, np.cos(t) * r), 1), radius * 0.30,
                    paint, radius * 0.09, finish, spin)

    def arch(self, at, width, height, depth, paint, finish=ENAMEL, spin=I):
        r = width * 0.5
        points = [(-r, -height/2), (r, -height/2)]
        points += [(r*math.cos(t), height/2-r + r*math.sin(t)) for t in np.linspace(0, math.pi, 13)]
        self.plaque(at, points, depth, paint, min(depth/4, 0.012), finish, spin)


def base(rim, surface, n=44, scale=(1.042, 1, 0.911)):
    """Turned foot. Every landmark gets its own terrain on the upper face."""
    g = Toy()
    g.turned((0, 0, 0), [(0, 0), (0.803, 0), (0.87, 0.015), (0.935, 0.055),
                         (0.964, 0.11), (0.95, 0.137), (0, 0.137)], rim, ENAMEL, n, scale=scale)
    g.turned((0, 0, 0), [(0.88, 0.024), (0.913, 0.029), (0.929, 0.046), (0.909, 0.050)],
             GOLD, GILT, n, scale=scale)
    g.turned((0, 0, 0), [(0.953, 0.103), (0.989, 0.11), (0.996, 0.128), (0.986, 0.14),
                         (0.952, 0.146)], GOLD, GILT, n, scale=scale)
    g.turned((0, 0, 0), [(0.91, 0.122), (0.984, 0.137), (0.98, 0.155), (0.955, 0.18),
                         (0.875, 0.19), (0.5, 0.19), (0, 0.19)], surface, SATIN, n, scale=scale)
    return g


def clean(model):
    """Weld the poles of turned shapes, preserving seams between paints and finishes."""
    v, f, c, uv = model.arrays()
    assert all(np.isfinite(a).all() for a in (v, c, uv))
    _, i, index = np.unique(np.hstack((v, c, uv)).round(8), axis=0, return_index=True, return_inverse=True)
    v, c, uv = v[i], c[i], uv[i]
    f = index.ravel()[f]
    f = f[np.linalg.norm(triangle_normals(v, f), axis=1) > 1e-9]
    used, rev = np.unique(f.ravel(), return_inverse=True)
    out = Kit()
    out.add(v[used], rev.reshape(-1, 3), c[used], uv[used])
    return out


def stock():
    import bpy

    made = []
    for title, rough, metal in [("Satin wood", 0.50, 0), ("Glazed enamel", 0.31, 0.045),
                                ("Gilt edges", 0.28, 0.39)]:
        mat = bpy.data.materials.new("Atlas " + title)
        if mat.node_tree is None:
            mat.use_nodes = True
        mat.use_backface_culling = True
        graph = mat.node_tree
        shader = graph.nodes["Principled BSDF"]
        shader.inputs["Base Color"].default_value = (1, 1, 1, 1)
        shader.inputs["Roughness"].default_value = rough
        shader.inputs["Metallic"].default_value = metal
        paint = graph.nodes.new("ShaderNodeVertexColor")
        paint.layer_name = "Paint"
        graph.links.new(paint.outputs["Color"], shader.inputs["Base Color"])
        made.append(mat)
    return made


def make_object(title, model, finishes, rays):
    import bpy

    v, f, c, uv = model.arrays()
    if rays:
        # Warm contact shading goes with the model into the map, even without shadows.
        open_ = ambient(v, vertex_normals(v, f), tree_of([model]), rays=rays, reach=0.32)
        c *= 1 - np.array([0.48, 0.57, 0.52]) * (1 - open_[:, None])
    mesh = bpy.data.meshes.new(title)
    xyz = np.stack((v[:, 0], -v[:, 2], v[:, 1]), 1)
    mesh.from_pydata(xyz.tolist(), [], f.tolist())
    for material in finishes:
        mesh.materials.append(material)
    mesh.polygons.foreach_set("material_index", uv[f[:, 0], 1].astype(np.int32))
    mesh.polygons.foreach_set("use_smooth", np.ones(len(f), bool))
    mesh.set_sharp_from_angle(angle=math.radians(48))
    paint = mesh.color_attributes.new("Paint", "FLOAT_COLOR", "POINT")
    rgba = np.column_stack((np.clip(c, 0, 1), np.ones(len(c))))
    paint.data.foreach_set("color", rgba.astype(np.float32).ravel())
    mesh.color_attributes.active_color = paint
    mesh.update()
    assert not mesh.validate(verbose=True), title
    obj = bpy.data.objects.new(title, mesh)
    bpy.context.collection.objects.link(obj)
    return obj


def proof(objects, args):
    """CPU-only softbox proof, framing each keepsake like its in-game camera."""
    import bpy
    from mathutils import Vector

    scene = bpy.context.scene
    scene.render.engine = "CYCLES"
    scene.cycles.device = "CPU"
    scene.render.threads_mode = "FIXED"
    scene.render.threads = 2
    scene.cycles.samples = int(args.get("samples", 6))
    scene.cycles.max_bounces = 2
    scene.cycles.use_adaptive_sampling = False
    scene.cycles.use_denoising = True
    scene.view_settings.view_transform = "AgX"
    scene.view_settings.look = "AgX - Medium High Contrast"
    scene.world = bpy.data.worlds.new("Map light")
    if scene.world.node_tree is None:
        scene.world.use_nodes = True
    w = scene.world.node_tree
    w.nodes["Background"].inputs[0].default_value = (0.74, 0.80, 1.0, 1)
    w.nodes["Background"].inputs[1].default_value = 0.72
    paper = w.nodes.new("ShaderNodeBackground")
    paper.inputs[0].default_value = tuple(rgb(args.get("paper", "f5d9a0"))) + (1,)
    mix = w.nodes.new("ShaderNodeMixShader")
    w.links.new(w.nodes.new("ShaderNodeLightPath").outputs["Is Camera Ray"], mix.inputs[0])
    w.links.new(w.nodes["Background"].outputs[0], mix.inputs[1])
    w.links.new(paper.outputs[0], mix.inputs[2])
    w.links.new(mix.outputs[0], w.nodes["World Output"].inputs[0])

    def box(at, power, size, colour):
        lamp = bpy.data.lights.new("Softbox", "AREA")
        lamp.energy, lamp.size, lamp.color = power, size, colour
        obj = bpy.data.objects.new("Softbox", lamp)
        scene.collection.objects.link(obj)
        obj.location = at
        obj.rotation_euler = (-obj.location).to_track_quat("-Z", "Y").to_euler()

    box((-7, -11, 10), 2840, 8.0, (1.0, 0.88, 0.71))
    box((10, -6, 4), 1130, 7.5, (0.65, 0.84, 1.0))
    box((4, 8, 9), 3300, 5.4, (1.0, 0.82, 0.55))
    camera = bpy.data.objects.new("Studio", bpy.data.cameras.new("Studio"))
    scene.collection.objects.link(camera)
    scene.camera = camera
    camera.location = Vector((float(args.get("eye", 0.4)), -1, float(args.get("rise", 0.54)))) * 24
    camera.rotation_euler = (-camera.location).to_track_quat("-Z", "Y").to_euler()
    rotation = camera.rotation_euler.to_matrix()
    cols = min(len(objects), int(args.get("cols", 5)))
    rows = math.ceil(len(objects) / cols)
    span = float(args.get("span", 2.92))
    centre = float(args.get("centre", 0.9))
    for i, obj in enumerate(objects):
        x, y = i % cols - (cols - 1)/2, (rows - 1)/2 - i // cols
        obj.rotation_euler.z = float(args.get("spin", 0))
        obj.location = rotation @ Vector((span*x, span*y, 0)) - Vector((0, 0, centre))
    camera.data.type = "ORTHO"
    camera.data.ortho_scale = span * max(rows, cols)
    tile = int(args.get("px", 360))
    scene.render.resolution_x, scene.render.resolution_y = tile * cols, tile * rows
    scene.render.resolution_percentage = 100
    scene.render.image_settings.file_format = "PNG"
    scene.render.filepath = str(Path(args["proof"]).resolve())
    bpy.ops.render.render(write_still=True)
