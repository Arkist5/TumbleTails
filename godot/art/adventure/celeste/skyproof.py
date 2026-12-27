"""CPU-only backdrop checks. All stage props and celestial effects stay out of the GLB."""
import math
from pathlib import Path
import sys

import bpy
import numpy as np
from mathutils import Matrix

from silks import GODOT, HERE, TAU, Kit, clean, face, mix, rng, sheet, turn
from twilight import sky_gradient
from kit import to_object

sys.path.append(str(HERE.parent/"loft"))
from proof import from_godot, paint, pose

VIEWS = {
    # Camera, aim, horizontal field. The standard chase view uses 50 vertical.
    "palace": ((0,5,15),(0,0,-128),67),
    "elevation": ((0,3,2),(0,-10,-136),51),
    "entry": ((0,6.31,22),(0,1.7,-.18),78),
    "follow": ((0,4.62,20.04),(0,1.25,11.7),79.31),
    # One pane is 1.12 times as far from the animal as a full-screen chase.
    "split": ((0,5.026,21.046),(0,1.25,11.7),45.03),
    "split_court": ((0,5.026,21.046),(0,3.11,11.7),45.03),
    "hero": ((3,1.83,18),(0,4.39,-9),69),
    "rise": ((0,9.83,34),(0,1.6,-14),72),
    "shared": ((0,25,36),(0,-.1,0),67),
    "above": ((0,41,20),(0,-2,0),76),
    "sink": ((-12,-3.87,-8),(0,-24,-46),78),
    "edge": ((-19,5,7),(-18,-2,-58),74),
    "reverse": ((1.7,5,-16),(0,1.4,9),75),
    "well": ((0,27,2),(0,-25,0),117),
    "tower": ((-12,6,17),(0,1,-6),71),
}


def skyplate(args):
    k = Kit()
    elev = math.radians(float(args.get("moon",6.6)))
    radius = math.radians(float(args.get("size",6.2)))
    yaw = turn(-math.radians(float(args.get("azimuth",13.7))))
    normal = yaw @ [0,math.sin(elev),-math.cos(elev)]
    right = yaw[:,0]
    up = np.cross(right,normal)

    a = np.linspace(-math.pi,math.pi,121)
    e = np.deg2rad(np.r_[-90,-76,-62,-52,-44,-36,-30,-24,-18,-15,-12,-9,
                         -6,-4,-2,0,2,4,6,8,10,12,14,16,19,22,28,35,41,48,57,73,90])
    t,u = np.meshgrid(a,e)
    p = np.stack([np.cos(u)*np.sin(t),np.sin(u),-np.cos(u)*np.cos(t)],-1)
    c = sky_gradient(p.reshape(-1,3)).reshape(p.shape)
    glow = np.maximum(0,p @ normal)**57
    c = mix(c,"ffda9c",glow*.626)
    sheet(k,p*950,c,(0,1),reverse=True)
    # The disc indicates the sky shader's proposed moon size and bearing.
    if radius>0:
        a,r = np.meshgrid(np.arange(72)*TAU/72,[0,.34,.79,.94,.99,1.0])
        h,v = r*np.cos(a),r*np.sin(a)
        q = (h[...,None]*right+v[...,None]*up)*math.tan(radius)
        c = mix("ffdf9a","fff9cf",.4+.384*v)
        sheet(k,(normal+q)*813,c,(0,.86),wrap=True)
    gen = rng(5437)
    for _ in range(720):
        e = gen.uniform(.019,1.42)
        a = gen.uniform(-math.pi,math.pi)
        d = np.array([math.cos(e)*math.sin(a),math.sin(e),math.cos(e)*math.cos(a)])
        if d @ normal>math.cos(radius+.01):
            continue
        x = np.array([math.cos(a),0,-math.sin(a)])*gen.uniform(.49,1.84)
        y = np.cross(x,d)
        p = d*892
        face(k,[p-x,p-y,p+x,p+y],mix("fad7cb","ffffff",gen.uniform()),(0,.74))
    obj = to_object("Sky study",clean(k),sharp=180,weighted=False)
    paint(obj)
    return obj


def lighting(scene,objects):
    for obj in objects:
        obj.visible_shadow = False
        obj.visible_diffuse = False
        obj.visible_glossy = False
        obj.data.materials[0].cycles.emission_sampling = "NONE"


def load_arena(scene,args):
    # Use the same offline studio as the box's sculptor. No imported scenes
    # or poses are changed or re-saved by the backdrop generator.
    sys.path.insert(0,str(HERE.parent/"rosette"))
    from tableau import arrange, backdrop, paints
    from packed import Scene
    backdrop(scene)
    options = dict(args)
    if "king" not in options:
        options["king"] = "idle"
    elif options["king"]=="none":
        del options["king"]
    arrange(scene,list(paints()),Scene(GODOT/"adventure/throne/rosette.glb").model(),options)


def proof(objects,args,motion):
    scene = bpy.context.scene
    scene.render.engine = "CYCLES"
    scene.cycles.device = "CPU"
    scene.render.threads_mode = "FIXED"
    scene.render.threads = 2
    scene.cycles.samples = int(args.get("samples",5))
    scene.cycles.max_bounces = 0
    scene.cycles.transparent_max_bounces = 48
    scene.cycles.use_adaptive_sampling = False
    scene.cycles.use_denoising = False
    scene.view_settings.view_transform = args.get("tone","Standard")
    scene.render.resolution_x = int(args.get("px",1088))
    scene.render.resolution_y = int(args.get("py",612))
    scene.render.resolution_percentage = 100
    scene.render.image_settings.file_format = "PNG"
    scene.world = bpy.data.worlds.new("Periwinkle")
    scene.world.color = (.016,.019,.054)
    for name,obj in objects.items():
        if name in args.get("hide","").split(","):
            obj.hide_render = True
        paint(obj)
    pose(objects,motion,float(args.get("time",0)))
    plate = skyplate(args)
    if "bearing" in args:
        shift = Matrix.Rotation(-math.radians(float(args["bearing"])),4,"Z")
        for obj in [*objects.values(),plate]:
            obj.matrix_world = shift @ obj.matrix_world
    lighting(scene,[*objects.values(),plate])
    if args.get("stage")=="1":
        load_arena(scene,args)
        scene.cycles.use_denoising = True
        scene.cycles.denoiser = "OPENIMAGEDENOISE"
        scene.cycles.denoising_use_gpu = False
        scene.cycles.max_bounces = 1
    camera = bpy.data.objects.new("Viewfinder",bpy.data.cameras.new("Viewfinder"))
    scene.collection.objects.link(camera)
    scene.camera = camera
    camera.data.clip_end = 1450
    camera.data.sensor_fit = "HORIZONTAL"
    path = Path(args["proof"]).resolve()
    views = args.get("views","palace").split(",")
    for label in views:
        if label in VIEWS:
            eye,aim,fov = VIEWS[label]
        else:
            a = math.radians(float(label))
            eye = (0,5,0)
            aim = (math.sin(a)*92,-4,-math.cos(a)*92)
            fov = 73
        eye = tuple(float(args.get(q,v)) for q,v in zip("xyz",eye))
        aim = tuple(float(args.get("to"+q,v)) for q,v in zip("xyz",aim))
        plate.location = camera.location = from_godot(eye)
        camera.rotation_euler = (from_godot(aim)-camera.location).to_track_quat("-Z","Y").to_euler()
        camera.data.angle = math.radians(float(args.get("fov",fov)))
        scene.render.filepath = str(path.with_name(f"{path.stem}_{label}.png") if len(views)>1 else path)
        bpy.ops.render.render(write_still=True)
