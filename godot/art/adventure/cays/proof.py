"""Two-thread CPU scenery checks with a simple sky and sea stand-in."""
from pathlib import Path

import bpy
import numpy as np
from mathutils import Vector

from trade import TAU, Kit, SEA, mix, sheet, smooth
from kit import to_object


def pigment(obj, heat, storm):
    mat = bpy.data.materials.new("Island proof")
    if mat.node_tree is None:
        mat.use_nodes = True
    nodes, links = mat.node_tree.nodes, mat.node_tree.links
    nodes.clear()

    def node(kind, **settings):
        n = nodes.new("ShaderNode"+kind)
        for key,value in settings.items():
            setattr(n,key,value)
        return n

    c = node("VertexColor", layer_name=obj.data.color_attributes.active_color.name).outputs[0]
    if storm:
        dusk = node("VectorMath", operation="MULTIPLY")
        dusk.inputs[1].default_value = (0.40,0.59,0.81)
        links.new(c,dusk.inputs[0])
        c = dusk.outputs[0]
    wash = node("Emission")
    links.new(c,wash.inputs[0])
    if heat:
        sep = node("SeparateXYZ")
        links.new(node("TexCoord").outputs["UV"],sep.inputs[0])
        scale = node("Math", operation="MULTIPLY_ADD")
        scale.inputs[1].default_value, scale.inputs[2].default_value = -0.58, 1.58
        links.new(sep.outputs[1],scale.inputs[0])
        links.new(scale.outputs[0],wash.inputs[1])
    sides = node("MixShader")
    links.new(node("NewGeometry").outputs["Backfacing"],sides.inputs[0])
    links.new(wash.outputs[0],sides.inputs[1])
    links.new(node("BsdfTransparent").outputs[0],sides.inputs[2])
    links.new(sides.outputs[0],node("OutputMaterial").inputs[0])
    obj.data.materials.clear()
    obj.data.materials.append(mat)


def scenery(storm):
    k = Kit()
    a,h = np.meshgrid(np.arange(84)*TAU/84, np.linspace(-1.57,1.57,52))
    v = np.stack([np.cos(h)*np.sin(a), np.sin(h), np.cos(h)*np.cos(a)],-1)
    c = mix("ffd6a5", "3686c6", smooth(-0.025,0.64,np.maximum(0,v[...,1])**0.76))
    sheet(k,v*544,c,wrap=True)
    a,d = np.meshgrid(np.arange(96)*TAU/96, np.linspace(0,430,64))
    v = np.stack([np.sin(a)*d, np.full_like(d,SEA), np.cos(a)*d],-1)
    c = mix("22c9bc","2479a5",smooth(5,113,d))
    sheet(k,v,c,wrap=True)
    pigment(to_object("Tide proof",k,sharp=180,weighted=False),False,storm)


def proof(objects,args):
    scene = bpy.context.scene
    scene.render.engine = "CYCLES"
    scene.cycles.device = "CPU"
    scene.render.threads_mode = "FIXED"
    scene.render.threads = 2
    scene.cycles.samples = int(args.get("samples",3))
    scene.cycles.max_bounces = 0
    scene.cycles.transparent_max_bounces = 18
    scene.cycles.use_adaptive_sampling = False
    scene.cycles.use_denoising = False
    scene.view_settings.view_transform = "Standard"
    scene.render.resolution_x = int(args.get("px",1024))
    scene.render.resolution_y = int(args.get("py",576))
    scene.render.resolution_percentage = 100
    scene.render.image_settings.file_format = "PNG"
    storm = args.get("storm")=="1"
    scenery(storm)
    for name, obj in objects.items():
        pigment(obj,name!="surf",storm)
    camera = bpy.data.objects.new("Spyglass",bpy.data.cameras.new("Spyglass"))
    scene.collection.objects.link(camera)
    scene.camera = camera
    camera.data.clip_end = 920
    path = Path(args["proof"]).resolve()
    views = args.get("views","0").split(",")
    for view in views:
        if view == "map":
            eye = (0,261,0.01)
            aim = (0,-1,-0.0001)
            camera.data.angle = np.radians(102)
        else:
            eye = tuple(float(args.get(k,d)) for k,d in zip("xyz",(0,5,0)))
            a = np.radians(float(view))
            aim = (np.sin(a),-np.tan(np.radians(float(args.get("pitch",3)))),np.cos(a))
            camera.data.angle = np.radians(float(args.get("fov",72)))
        camera.location = (eye[0], -eye[2], eye[1])
        camera.rotation_euler = Vector((aim[0],-aim[2],aim[1])).to_track_quat("-Z","Y").to_euler()
        scene.render.filepath = str(path.with_name(f"{path.stem}_{view}.png") if len(views)>1 else path)
        bpy.ops.render.render(write_still=True)
