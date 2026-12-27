"""Inspect the baked city with two CPU threads and approximate Bakery depth fog.
blender -b --factory-startup -t 2 -P godot/art/adventure/roofs/film_city.py -- out=qa/... shots=panorama,n0,e1
Names start with n, e, s or w. 0 and 1 are low and normal Follow, 2 looks down into the square,
3 is a low view from an edge. d0 through d3 look diagonally over the rooftops.
There are also panorama, overhead, plaza and a custom eye=x,y,z. Use seconds=... to test
the ride and balloons, or spin=degrees for a fixed wheel phase. veil=0 omits the shader tint.
"""
from pathlib import Path
import sys

import bpy
from mathutils import Vector

sys.path.insert(0, str(Path(__file__).resolve().parent))
from brick import *  # noqa: F403
from landmarks import HUB_HEIGHT, RIDE_RADIUS, SITES

OPTIONS = dict(s.split("=", 1) for s in sys.argv[sys.argv.index("--") + 1:] if "=" in s)
ROOT = Path(__file__).resolve().parents[3] / "adventure/bakery/"
FILE = Path(OPTIONS.get("source", ROOT / "city.glb")).resolve()
OUT = Path(OPTIONS["out"]).resolve()


def xyz(vec):
    return Vector((vec[0], -vec[2], vec[1]))


def light(name):
    mat = bpy.data.materials.new(name)
    if not mat.node_tree:
        mat.use_nodes = True
    graph = mat.node_tree
    graph.nodes.clear()
    draw = graph.nodes.new("ShaderNodeEmission")
    graph.links.new(draw.outputs[0], graph.nodes.new("ShaderNodeOutputMaterial").inputs["Surface"])
    return mat, graph, draw.inputs["Color"]


def bake(attribute):
    material, graph, target = light("City")
    color = graph.nodes.new("ShaderNodeVertexColor")
    color.layer_name = attribute
    distance = graph.nodes.new("ShaderNodeCameraData")
    source = color.outputs[0]
    if int(OPTIONS.get("veil", 1)):
        ramp = graph.nodes.new("ShaderNodeMapRange")
        ramp.interpolation_type = "SMOOTHSTEP"
        ramp.inputs[1].default_value = 19.
        ramp.inputs[2].default_value = 43.
        ramp.inputs[3].default_value = .06
        ramp.inputs[4].default_value = .15
        graph.links.new(distance.outputs["View Distance"], ramp.inputs[0])
        veil = graph.nodes.new("ShaderNodeMixRGB")
        graph.links.new(ramp.outputs[0], veil.inputs[0])
        graph.links.new(source, veil.inputs[1])
        veil.inputs[2].default_value = (.87, .68, .55, 1.)
        source = veil.outputs[0]
    fog = graph.nodes.new("ShaderNodeMapRange")
    fog.inputs[1].default_value = 38.
    fog.inputs[2].default_value = 121.
    fog.inputs[4].default_value = float(OPTIONS.get("fog", .68))
    graph.links.new(distance.outputs["View Distance"], fog.inputs[0])
    mix_node = graph.nodes.new("ShaderNodeMixRGB")
    graph.links.new(fog.outputs[0], mix_node.inputs[0])
    graph.links.new(source, mix_node.inputs[1])
    mix_node.inputs[2].default_value = (*rgb("ffdec9"), 1.)
    graph.links.new(mix_node.outputs[0], target)
    return material


def backdrop():
    # Preview only. The final background is the arena's own sky material.
    bpy.ops.mesh.primitive_uv_sphere_add(segments=36, ring_count=24, radius=300.)
    sky = bpy.context.object
    material, graph, target = light("Sky")
    separate = graph.nodes.new("ShaderNodeSeparateXYZ")
    graph.links.new(graph.nodes.new("ShaderNodeNewGeometry").outputs["Position"], separate.inputs[0])
    rise = graph.nodes.new("ShaderNodeMapRange")
    rise.inputs[2].default_value = 300.
    graph.links.new(separate.outputs["Z"], rise.inputs[0])
    ramp = graph.nodes.new("ShaderNodeValToRGB")
    ramp.color_ramp.elements[0].color = (*rgb("ffdec9"), 1.)
    ramp.color_ramp.elements[1].color = (*rgb("398be9"), 1.)
    for value, color in ((.19, "c2d6e7"), (.36, "9dcaf6"), (.58, "67aff4")):
        ramp.color_ramp.elements.new(value).color = (*rgb(color), 1.)
    graph.links.new(rise.outputs[0], ramp.inputs[0])
    graph.links.new(ramp.outputs[0], target)
    sky.data.materials.append(material)


def proxy():
    """Stand-ins only for framing the view over the edge of the tables."""
    material, _, target = light("Boards")
    target.default_value = (*rgb("e9b485"), 1.)
    for x, w, z, d, height in ((0., 12.6, 0., 18.8, .0), (-15.15, 10.5, .0, 18.8, .0),
                               (15.15, 10.5, .0, 18.8, .0), (.0, 19.8, 0., 4.65, -.1),
                               (0., 19.8, -6.84, 3.68, .7), (0., 19.8, 6.84, 3.68, .7)):
        bpy.ops.mesh.primitive_cube_add(size=1., location=xyz((x, height - .296, z)))
        block = bpy.context.object
        block.scale = (w, d, .592)
        block.data.materials.append(material)


def frame(scene, camera, shot):
    width = int(OPTIONS.get("px", 850))
    height = round(width * 9 / 16)
    cam = camera.data
    cam.type = "PERSP"
    cam.sensor_fit = "VERTICAL"
    cam.clip_end = 500.
    fov, pitch, yaw = 50., 0., 0.
    if shot == "panorama":
        cam.type = "PANO"
        cam.panorama_type = "EQUIRECTANGULAR"
        cam.latitude_min = math.radians(-44.)
        cam.latitude_max = math.radians(28.)
        width, height = width * 4, round(width * .8)
        pos = (0., 3.2, .0)
    elif shot in ("overhead", "plaza"):
        pitch = -89.
        pos = (0., 134. if shot == "overhead" else 41., 1.16)
        fov = 70.
    elif shot == "custom":
        pos = list(map(float, OPTIONS["eye"].split(",")))
        yaw = float(OPTIONS.get("yaw", 0.))
        pitch = float(OPTIONS.get("pitch", -14.))
        fov = float(OPTIONS.get("fov", 50.))
    elif shot.startswith("d"):
        pos = (0., 3.2, .0)
        yaw = 45. + 90. * int(shot[1])
        pitch = -8.
        fov = 52.
    else:
        quadrant = "nesw".index(shot[0])
        mode = int(shot[1])
        yaw = quadrant * 90.
        pitch, level, advance = [(-5., 2.31, -7.4), (-22., 4.71, -8.46),
                                 (-42., 7.39, -1.07), (-7., 2.48, -1.557)][mode]
        advance += (18.94 if quadrant % 2 else 8.43) if mode != 0 else 0.
        pos = -radial(-math.radians(yaw)) * advance + Y * level
    cam.lens = cam.sensor_height / (2. * math.tan(math.radians(fov * .5)))
    direction = turn(-math.radians(yaw), math.radians(pitch)) @ -Z
    camera.location = xyz(pos)
    camera.rotation_euler = xyz(direction).to_track_quat("-Z", "Y").to_euler()
    scene.render.resolution_x, scene.render.resolution_y = width, height
    scene.render.filepath = str(OUT / (shot + ".png"))
    bpy.ops.render.render(write_still=True)


def spin(mesh, angle):
    """Exercise the actual GLB pivots at arbitrary phases in the inspection scene."""
    x, y, z, _, _ = SITES[2]
    hub = np.asarray(xyz((x, y + HUB_HEIGHT, z)))
    plane = np.array([xyz(toward(x, z) @ X), xyz(Y)])
    positions = np.zeros((len(mesh.vertices), 3), np.float32)
    mesh.vertices.foreach_get("co", positions.ravel())
    if mesh.name == "wheel":
        points = (positions - hub) @ plane.T
    else:
        ids = np.zeros(len(mesh.loops), np.int32)
        mesh.loops.foreach_get("vertex_index", ids)
        coords = np.zeros((len(mesh.loops), 2), np.float32)
        mesh.uv_layers[0].data.foreach_get("uv", coords.ravel())
        coords[:, 1] = 1. - coords[:, 1]
        points = np.zeros((len(positions), 2))
        points[ids] = RIDE_RADIUS * (2. * coords - 1.)
    delta = points @ turn(roll=angle)[:2, :2].T - points
    positions += delta @ plane
    mesh.vertices.foreach_set("co", positions.ravel())
    mesh.update()


def film():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=str(FILE))
    scene = bpy.context.scene
    seconds = float(OPTIONS.get("seconds", .0))
    for mesh in list(scene.objects):
        assert mesh.type == "MESH" and mesh.data.name == mesh.name and mesh.parent is None
        assert mesh.location.length < 1.e-6
        if mesh.name in ("wheel", "carriages"):
            spin(mesh.data, math.radians(float(OPTIONS.get("spin", seconds * 3.))))
        elif "seconds" in OPTIONS and mesh.name.startswith("balloon_"):
            seed = 3 + int(mesh.name[-1])
            drift = sin(seconds * tau / 72. + seed * 3.7)
            bob = sin(seconds * tau / 24. + seed * 4.23)
            mesh.location = xyz((1.8 * drift, 1.12 * bob, 1.5 * drift))
        attr = mesh.data.color_attributes[0].name
        mesh.data.materials.clear()
        mesh.data.materials.append(bake(attr))
    backdrop()
    if int(OPTIONS.get("tables", 0)):
        proxy()
    scene.render.engine = "CYCLES"
    scene.cycles.device = "CPU"
    scene.cycles.samples = int(OPTIONS.get("samples", 3))
    scene.cycles.use_adaptive_sampling = False
    scene.cycles.max_bounces = 0
    scene.cycles.use_denoising = False
    scene.render.threads_mode = "FIXED"
    scene.render.threads = 2
    scene.view_settings.view_transform = "AgX"
    scene.view_settings.look = "AgX - Medium High Contrast"
    scene.render.image_settings.file_format = "PNG"
    view = bpy.data.cameras.new("Inspection")
    camera = bpy.data.objects.new("Inspection", view)
    scene.collection.objects.link(camera)
    scene.camera = camera
    OUT.mkdir(exist_ok=True, parents=True)
    for shot in OPTIONS.get("shots", "panorama,n0,e0,s0,w0").split(","):
        frame(scene, camera, shot)


if __name__ == "__main__":
    film()
