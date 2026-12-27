"""Small CPU-only art checks. The stage silhouettes never enter the exported file."""
import math
from pathlib import Path

import bpy
from mathutils import Matrix, Vector

from workshop import Kit, block, drum, orb
from kit import to_object

LENSES = {
    # Eye, target, landscape field of view
    "entry": ((0,5.6,22),(0,1.2,4),74),
    "front": ((0,4.8,11),(0,7,-44),83),
    "shared": ((0,27,36),(0,-1,-1),66),
    "back": ((0,4.9,-9),(0,6,44),83),
    "east": ((-7,5,3),(43,5,1),83),
    "west": ((7,5,-3),(-43,6,1),83),
    "reverse": ((-19,6,-14),(18,2,26),77),
    "low": ((16,-3,-10),(-16,1,-40),78),
    "pit": ((0,9,22),(0,-19,0),82),
    "over": ((0,25,.01),(0,-24,0),89),
    "top": ((10,1,17),(-6,46,-10),79),
    "gallery": ((-19,4,5),(25,5,-39),67),
    "side": ((21,4,15),(12,3,-19),70),
    "aisle": ((-23,2.91,2),(-39,.3,-23),79),
    "bench": ((17,-1,-8),(9,-15,-14),68),
    "booth": ((21,3,14),(41,1,0),75),
    "falls": ((-9,-4.1,-11),(6,-4.6,-37),77),
    "floor": ((-6,8,18),(0,1,-5),74),
    "boiler": ((17,3,-17),(39,5,-35),78),
    "spindle": ((9,2.24,17),(0,-1,39),78),
    "high": ((-7,12,22),(0,6,-39),74),
}


def paint(obj, is_beam=False, plain=False):
    mat = bpy.data.materials.new("Atrium proof")
    if mat.node_tree is None:
        mat.use_nodes = True
    nodes, links = mat.node_tree.nodes, mat.node_tree.links
    nodes.clear()

    def node(kind, **settings):
        n = nodes.new("ShaderNode"+kind)
        for key,value in settings.items():
            setattr(n,key,value)
        return n

    def attach(value, target):
        if isinstance(value,(int,float)):
            target.default_value = value
        else:
            links.new(value,target)

    def math_op(op,*values):
        m = node("Math",operation=op)
        for i,v in enumerate(values):
            attach(v,m.inputs[i])
        return m.outputs[0]

    c = node("VertexColor", layer_name=obj.data.color_attributes.active_color.name).outputs[0]
    uv = node("SeparateXYZ")
    links.new(node("TexCoord").outputs["UV"],uv.inputs[0])
    u = uv.outputs[0]
    t = math_op("SUBTRACT",1.,uv.outputs[1])
    if plain:
        shine = .819
    elif is_beam:
        lateral = math_op("SINE",math_op("MULTIPLY",u,math.pi))
        length = math_op("SINE",math_op("MULTIPLY",t,math.pi))
        shine = math_op("MULTIPLY",lateral,math_op("MULTIPLY",length,.198))
    else:
        shine = math_op("MULTIPLY_ADD",t,.65,1.)
    paint = node("Emission")
    links.new(c,paint.inputs[0])
    attach(shine,paint.inputs[1])
    transparent = node("BsdfTransparent")
    if is_beam:
        surface = node("AddShader")
        links.new(transparent.outputs[0],surface.inputs[0])
        links.new(paint.outputs[0],surface.inputs[1])
    else:
        surface = node("MixShader")
        links.new(node("NewGeometry").outputs["Backfacing"],surface.inputs[0])
        links.new(paint.outputs[0],surface.inputs[1])
        links.new(transparent.outputs[0],surface.inputs[2])
    links.new(surface.outputs[0],node("OutputMaterial").inputs[0])
    obj.data.materials.clear()
    obj.data.materials.append(mat)


def from_godot(v):
    return Vector((v[0],-v[2],v[1]))


def pose(objects, motion, t):
    for family, motors in motion.items():
        for m in motors:
            if family=="spin":
                angle = t*m["speed"]
            else:
                angle = m["amplitude"]*math.sin(t*math.tau/m["period"])
            v = from_godot(m["pivot"])
            a = from_godot(m["axis"])
            objects[m["name"]].matrix_world = (
                Matrix.Translation(v) @ Matrix.Rotation(angle,4,a) @ Matrix.Translation(-v))


def standins():
    k = Kit()
    for x,z,sx,sz in [(-13,3,13.4,19),(13,3,13.4,19),(0,-8,16,11),(0,12,12,6)]:
        block(k,(x,-.86,z),(sx-.226,1.6,sz-.226),"344052")
        block(k,(x,-.247,z),(sx,.5,sz),"178691")
        block(k,(x,-.143,z),(sx-.392,.329,sz-.392),"e4ae47")
        block(k,(x,-.103,z),(sx-.58,.32,sz-.58),"dea16f")
        for side in (-1,1):
            block(k,(x+side*(sx/2-.19),.03,z),(.29,.083,sz),"ffd78e")
        if x:
            for i in range(-9,10):
                block(k,(x*.74,-.031,z+i*.941),(4.47,.24,.873),"547da1")
    for x,z,h in [(-13,3,5.7),(13,3,5.7),(0,-8,7.2)]:
        drum(k,(x,h/2,z),2.7,h,"2c7185",14)
        drum(k,(x,h*.596,z),2.86,2.45,"c53835",14)
        drum(k,(x,h-.16,z),2.82,.43,"ffa958",14)
        for sx in (-1,1):
            orb(k,(x+sx*1.18,h-.61,z),(.94,1.61,1.29),"cb5b2e")
            orb(k,(x+sx*.946,h-1.637,z+2.42),(.397,.649,.422),"1e2430")
    for x,z,c in [(-.9,11.81,"fff2d5"),(.91,11.78,"df714e"),(-9,1,"efc478")]:
        orb(k,(x,.61,z),(.49,.68,.43),c)
        orb(k,(x,1.25,z),(.51,.45,.48),c)
        for j in (-1,1):
            orb(k,(x+j*.32,1.61,z),(.179,.208,.147),c,7,4)
    paint(to_object("Proxies",k,sharp=180,weighted=False),plain=True)


def proof(objects, args, motion):
    scene = bpy.context.scene
    scene.render.engine = "CYCLES"
    scene.cycles.device = "CPU"
    scene.render.threads_mode = "FIXED"
    scene.render.threads = 2
    scene.cycles.samples = int(args.get("samples",4))
    scene.cycles.max_bounces = 0
    scene.cycles.transparent_max_bounces = 32
    scene.cycles.use_adaptive_sampling = False
    scene.cycles.use_denoising = False
    scene.render.resolution_x = int(args.get("px",1088))
    scene.render.resolution_y = int(args.get("py",612))
    scene.render.resolution_percentage = 100
    scene.render.image_settings.file_format = "PNG"
    scene.view_settings.view_transform = "Standard"
    world = bpy.data.worlds.new("Apricot leak check")
    world.color = (.88,.29,.47)
    scene.world = world
    for name, obj in objects.items():
        if args.get("hide") and name in args["hide"].split(","):
            obj.hide_render = True
        else:
            paint(obj,name=="shafts")
    pose(objects,motion,float(args.get("time",0)))
    if args.get("stage","0")=="1":
        standins()
    camera = bpy.data.objects.new("Viewfinder",bpy.data.cameras.new("Viewfinder"))
    scene.collection.objects.link(camera)
    scene.camera = camera
    camera.data.clip_end = 420
    path = Path(args["proof"]).resolve()
    views = args.get("views","entry").split(",")
    for label in views:
        if label in LENSES:
            eye,aim,fov = LENSES[label]
        else:
            a = math.radians(float(label))
            eye = (0,5,0)
            aim = (math.sin(a)*45,3,math.cos(a)*45)
            fov = 73
        eye = tuple(float(args.get(q,v)) for q,v in zip("xyz",eye))
        aim = tuple(float(args.get("to"+q,v)) for q,v in zip("xyz",aim))
        camera.location = from_godot(eye)
        camera.rotation_euler = (from_godot(aim)-camera.location).to_track_quat("-Z","Y").to_euler()
        camera.data.angle = math.radians(float(args.get("fov",fov)))
        scene.render.filepath = str(path.with_name(f"{path.stem}_{label}.png") if len(views)>1 else path)
        bpy.ops.render.render(write_still=True)
