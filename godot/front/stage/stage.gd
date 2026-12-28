class_name Stage
extends Node3D
## The world behind the menus: one stitched diorama with three sets in a row. The camera flies
## between them, so every page feels like another corner of the same place.

const Birthday = preload("res://adventure/chart/birthday.gd")
const FELT := {
	cream = "fff3da", seat = "ff8f7d", thread = "fffdf4", gold = "ffc83a", silver = "bcd3e6", bronze = "f19a5b", bark = "9a6844",
	leaf = "6cbf5a", pine = "3f9b7a", cloud = "ffffff", coral = "ff6f7f", orange = "ff9d45", mint = "6fd3a4", sky = "5fb8f0", lilac = "b591ee",
	button = "ff7fa5", ink = "2b2f4f", petal = "ffffff",
}
## Camera spots: [position, looking at, field of view].
const SHOTS := {
	&"home": [Vector3(-2.6, 2.3, 10.6), Vector3(-1.25, 1.75, 0), 32.0],
	&"lineup": [Vector3(34, 2.0, 11.0), Vector3(34, 0.95, 0), 31.0],
	&"podium": [Vector3(-32.3, 2.5, 11.6), Vector3(-32.0, 1.72, 0), 33.0],
	&"podium_crowd": [Vector3(-32.2, 2.7, 11.6), Vector3(-31.9, 1.9, 0), 45.0],
	&"podium_full": [Vector3(-32.5, 2.7, 11.6), Vector3(-32.2, 1.9, 0), 50.0],
	&"party": [Vector3(-32.0, 2.6, 13.2), Vector3(-31.7, 1.55, 0), 41.0],
	&"party_full": [Vector3(-32.5, 2.6, 13.2), Vector3(-32.2, 1.55, 0), 47.0],
	&"birthday": [Vector3(-32.55, 3.24, 11.7), Vector3(-32.48, 1.825, 0), 31.8],
	&"photo": [Vector3(-33.08,3.14,9.57), Vector3(-34.879,1.806,.25), 27.5],
	&"candles": [Vector3(-33.34, 2.82, 6.22), Vector3(-33.476, 2.12, 1.36), 33.0],
	&"podium_close": [Vector3(-36.0, 3.0, 7.0), Vector3(-34.9, 2.2, 0), 31.0],
}
const LINEUP_X := 34.0
const PODIUM_X := -34.9
const FLIGHT := 0.75
## Where whoever came last stands, measured from the middle step.
const LAST := Vector3(3.15, 0, 0.7)
## How far an animal on its stand turns to show what is on its back.
const TURNED := 2.55

var feast: Birthday
var camera := Camera3D.new()
var effects: Effects
var _props: Dictionary[String, Node3D] = {}
var _home := HomeShow.new()
## Beats of the music so far, for whoever dances to it.
var beat: Callable:
	set(value):
		_home.beat = value
var _picks: Array[Mascot] = [null, null]
var _stands: Array[Node3D] = []
var _glum := false
var _podium: Array[Mascot] = []
var _steps: Array[Node3D] = []
var _badges: Array[Node3D] = []
var _gift: Gift
var _guest: SnowDay
## Only at Christmas.
var _snow: Snow
# Is this seat's animal showing its back?
var _turned: Array[bool] = [false, false]
var _clouds: Array[Node3D] = []
var _shot := &"home"
var _from := Transform3D()
var _from_fov := 33.0
var _flight := 1.0
var _clock := 0.0
var _confetti_in := 0.0
var _felts: Dictionary[String, ShaderMaterial] = {}


func _init() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF


func _ready() -> void:
	var glb: Node3D = (load("res://front/stage/set.glb") as PackedScene).instantiate()
	for prop in glb.get_children():
		glb.remove_child(prop)
		prop.owner = null
		_dress(prop)
		_props[String(prop.name)] = prop
	glb.free()
	_light()
	_ground()
	_scenery()
	_home_set()
	_lineup_set()
	_podium_set()
	for prop: Node3D in _props.values():
		prop.queue_free()
	_props.clear()
	add_child(camera)
	if Snow.is_time():
		_snow = Snow.new()
		add_child(_snow)
	cut_to(&"home")


func _exit_tree() -> void:
	_home.stop()


func enter() -> void:
	show()
	process_mode = Node.PROCESS_MODE_ALWAYS
	_dress_home()
	camera.make_current()


func exit() -> void:
	hide()
	process_mode = Node.PROCESS_MODE_DISABLED


func cut_to(shot: StringName) -> void:
	_shot = shot
	_flight = 1.0
	_place(1.0)


func fly_to(shot: StringName) -> void:
	# Room for everybody.
	if shot == &"podium" and _podium.size() > 4:
		shot = &"podium_full" if _podium.size() > 5 else &"podium_crowd"
	elif shot == &"party" and _podium.size() > 5:
		shot = &"party_full"
	if shot == _shot:
		return
	if shot == &"home":
		_dress_home()
	_from = camera.global_transform
	_from_fov = camera.fov
	_shot = shot
	_flight = 0.0


## The line-up page says who is on each stand: [[animal or -1, ready, outfit, slot being chosen], ...].
func show_picks(picks: Array) -> void:
	for seat in 2:
		var animal: int = picks[seat][0]
		var ready: bool = picks[seat][1]
		var there := _picks[seat]
		if there and there.animal != animal:
			there.queue_free()
			there = null
			_picks[seat] = null
		if animal >= 0 and there == null:
			there = Mascot.new(animal)
			there.position = _stands[seat].position + Vector3(0, 0.42, 0)
			_turned[seat] = false
			there.rotation.y = _facing(seat)
			add_child(there)
			there.arrive()
			there.look_at_camera(2.6)
			_picks[seat] = there
		if there:
			_turned[seat] = picks[seat][3] == &"back"
			if there.skin.outfit != picks[seat][2]:
				there.skin.wear(picks[seat][2])
				there.bounce()
			if ready and there.mode != &"cheer":
				there.play(&"cheer")
				there.hop()
				if effects:
					effects.bursts.spray(Bursts.Kind.STAR, Effects.GOLD, 9, there.global_position + Vector3.UP, Vector3.ZERO, 3.0, 3.4, 0.6, {size = 0.13, gravity = 7.0, spin = 8.0})
			elif not ready and there.mode == &"cheer":
				there.play(&"idle")
		_stands[seat].visible = true


func _facing(seat: int) -> float:
	return (0.42 + (TURNED if _turned[seat] else 0.0)) * (1.0 if seat == 0 else -1.0)


## First to last. The winner dances on top, the next two clap as gladly as they can, the last one takes it badly at
## the side, and whoever came between them stands around the steps.
## `outfits` is what each of them wore, in the same order.
## After losing to the game itself everybody sulks and there is no confetti. `together`: nobody was beaten, so nobody sulks.
func show_podium(order: Array[int], outfits: Array[Dictionary] = [], lost := false, together := false, pair := false) -> void:
	_clear_podium()
	_glum = lost
	_pair_up(pair)
	var steps := [[Vector3(0, 1.32, 0), 0.0], [Vector3(-1.85, 0.92, 0), 0.22], [Vector3(1.85, 0.62, 0), -0.22]]
	var ground := [[Vector3(-3.25, 0, 0.1), 0.3], [Vector3(-4.35, 0, 0.6), 0.45], [Vector3(4.35, 0, -0.3), -0.3], [Vector3(-5.4, 0, 1.0), 0.55]]
	# In a row on both sides: nobody stands in front of anybody else.
	# With only two or three, the last one sulks instead of standing on a step.
	var last := order.size() - 1 if order.size() > 1 and not together else -1
	if together:
		ground.push_front([LAST, -0.1])
	for index in order.size():
		if pair:
			var side := -1.0 if index == 0 else 1.0
			_stand_on(order[index], [Vector3(0.73 * side, 1.32, 0), -0.16 * side], &"dance")
		elif index == last:
			_stand_on(order[index], [LAST, -0.1], &"sulk")
		elif index < steps.size():
			_stand_on(order[index], steps[index], &"dance" if index == 0 else &"")
		elif index - steps.size() < ground.size():
			_stand_on(order[index], ground[index - steps.size()], &"" if index % 2 or together else &"sulk")
	for index in mini(_podium.size(), outfits.size()):
		_podium[index].skin.wear(outfits[index])
	if lost:
		return
	_podium[0].arrive(1.1)
	for mascot in _podium.slice(1):
		if pair:
			mascot.arrive(1.1)
		else:
			mascot.look_at_mate(_podium[0], 3.0)
	_confetti_in = 0.0


## The chapter's own guest, at the winners' side.
func welcome(guest: SnowDay) -> void:
	_guest = guest
	_guest.position = Vector3(PODIUM_X + 2.75, 0, -1.9)
	_guest.rotation.y = -0.22
	add_child(_guest)


func _clear_podium() -> void:
	if _guest:
		_guest.queue_free()
		_guest = null
	if feast:
		feast.queue_free()
		feast = null
		for part in _steps+_badges:
			part.show()
	for mascot in _podium:
		mascot.queue_free()
	_podium.clear()
	if _gift:
		_gift.queue_free()
		_gift = null


func show_birthday(order: Array[int], outfits: Array[Dictionary], gold: bool, sound: Sound, photos := false) -> void:
	_clear_podium()
	_glum = false
	for part in _steps+_badges:
		part.hide()
	for i in order.size():
		var side := -1. if i==0 else 1.
		var x := 1.115 if photos else 1.016
		_stand_on(order[i], [Vector3(side*x,1.147,-.079),.222 if i==0 else -.134], &"dance")
		_podium[i].skin.wear(outfits[i])
		if not photos:
			_podium[i].arrive(.487)
	feast = Birthday.new()
	feast.position = Vector3.RIGHT*PODIUM_X
	add_child(feast)
	feast.build(_podium,gold,effects,sound)
	if photos:
		feast.line_up()
	_confetti_in = .48


func clear_birthday() -> void:
	if feast or _guest:
		_clear_podium()


func change_on_step(seat: int, outfit: Dictionary) -> void:
	if seat >= 0 and seat < _podium.size():
		_podium[seat].skin.wear(outfit)
		_podium[seat].hop()


## A present in front of the podium, with this piece inside. Sticker cards have the corner to its left.
func show_gift(piece: StringName) -> void:
	_gift = Gift.new(piece)
	_gift.effects = effects
	_gift.position = Vector3(PODIUM_X + 1.15, 0, 2.6)
	_gift.rotation.y = -0.2
	add_child(_gift)


## Where the foot of the present is on the screen, 0..1 each way.
func gift_foot() -> Vector2:
	return camera.unproject_position(_gift.global_position + Vector3(0, 0, 0.5)) / get_viewport().get_visible_rect().size if _gift else Vector2(0.4, 0.86)


## No part means clapping, the way this animal claps.
func _stand_on(animal: int, spot: Array, part: StringName) -> void:
	var mascot := Mascot.new(animal)
	mascot.position = spot[0] + Vector3(PODIUM_X, 0, 0)
	mascot.rotation.y = spot[1]
	add_child(mascot)
	if _glum:
		part = &"sulk"
	mascot.play(part if part != &"" else mascot.applause())
	_podium.append(mascot)


func _process(delta: float) -> void:
	var step := Tempo.real(delta)
	_clock += step
	_flight = minf(1.0, _flight + step / FLIGHT)
	_place(_flight)
	if feast:
		feast.step(step)
	if _guest:
		_guest.step(step)
	for seat in 2:
		if _picks[seat]:
			_picks[seat].face(_facing(seat))
	if _snow:
		_snow.over(camera)
	if _shot == &"home":
		_home.step(step)
	for index in _clouds.size():
		_clouds[index].position.x += step * (0.10 + 0.03 * (index % 3))
		_clouds[index].position.y += sin(_clock * 0.6 + index) * step * 0.05
		if _clouds[index].position.x > 58.0:
			_clouds[index].position.x -= 116.0
	if _shot in [&"podium", &"party", &"podium_crowd", &"podium_full", &"party_full", &"podium_close"] and effects and not _glum:
		_confetti_in -= step
		if _confetti_in <= 0.0:
			_confetti_in = 1.5
			effects.confetti(Vector3(PODIUM_X, 5.6, 0.5), 70, 5.0)


func _place(t: float) -> void:
	var shot: Array = SHOTS[_shot]
	if feast and _shot in [&"podium_close",&"podium"]:
		shot = SHOTS[&"birthday" if _shot==&"podium" else &"candles"]
	# The controls use a 1920 by 1080 canvas that expands on the
	# longer axis. Keep the stage at that same scale on taller screens.
	var screen := get_viewport().get_visible_rect().size
	var degrees: float = shot[2]
	if screen.x > 0.0 and screen.x * 9.0 < screen.y * 16.0:
		var extra := (16.0 * screen.y) / (9.0 * screen.x)
		degrees = minf(140.0, rad_to_deg(2.0 * atan(tan(deg_to_rad(degrees * .5)) * extra)))
	var at: Vector3 = shot[0]
	# A slow drift keeps the picture alive. Lock the tripod for photos.
	if _shot != &"photo":
		at += Vector3(sin(_clock * 0.31) * 0.16, sin(_clock * 0.43) * 0.07, 0)
	var goal := Transform3D(Basis.looking_at((shot[1] as Vector3) - at), at)
	if t >= 1.0:
		camera.global_transform = goal
		camera.fov = degrees
		return
	var s := t * t * t * (t * (t * 6.0 - 15.0) + 10.0)
	var between := _from.interpolate_with(goal, s)
	var arc := sin(s * PI) * (0.094 if feast else 1.0)
	between.origin.y += arc * 1.4
	between.origin.z += arc * 3.0
	camera.global_transform = between
	camera.fov = lerpf(_from_fov, degrees, s) + arc * 6.0


# ---- Building the place -----------------------------------------------------------------

func _felt(name: String) -> ShaderMaterial:
	if not _felts.has(name):
		var material := ShaderMaterial.new()
		material.shader = load("res://front/stage/felt.gdshader")
		material.set_shader_parameter(&"colour", Color(FELT.get(name, "ffffff")))
		_felts[name] = material
	return _felts[name]


func _dress(prop: Node) -> void:
	var mesh := prop as MeshInstance3D
	for surface in mesh.mesh.get_surface_count():
		var felt := mesh.mesh.surface_get_material(surface).resource_name
		mesh.set_surface_override_material(surface, _felt(felt))


func _put(name: String, at: Vector3, turn := 0.0, size := 1.0) -> Node3D:
	var prop: Node3D = _props[name].duplicate()
	prop.position = at
	prop.rotation.y = turn
	prop.scale = Vector3.ONE * size
	add_child(prop)
	return prop


func _light() -> void:
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.72, -0.62, 0)
	sun.light_color = Color("ffe9c4")
	sun.light_energy = 1.25
	sun.light_angular_distance = 1.2
	sun.shadow_enabled = true
	sun.shadow_blur = 1.4
	sun.directional_shadow_max_distance = 22.0
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	add_child(sun)
	var world := Environment.new()
	var sky := Sky.new()
	var dome := ProceduralSkyMaterial.new()
	dome.sky_top_color = Color("3f9fe6")
	dome.sky_horizon_color = Color("c6ecf7")
	dome.ground_horizon_color = Color("c6ecf7")
	dome.ground_bottom_color = Color("9fd6b0")
	dome.sky_curve = 0.22
	dome.sun_angle_max = 0.0
	sky.sky_material = dome
	world.background_mode = Environment.BG_SKY
	world.sky = sky
	world.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	world.ambient_light_energy = 0.42
	world.tonemap_mode = Environment.TONE_MAPPER_ACES
	world.tonemap_exposure = 0.82
	world.tonemap_white = 4.0
	world.adjustment_enabled = true
	world.adjustment_saturation = 1.12
	world.ssao_enabled = true
	world.ssao_radius = 0.7
	world.ssao_intensity = 2.2
	world.fog_enabled = true
	world.fog_light_color = Color("c6ecf7")
	world.fog_density = 0.004
	world.fog_sky_affect = 0.0
	world.glow_enabled = true
	world.glow_intensity = 0.2
	world.glow_hdr_threshold = 1.6
	camera.environment = world
	var lens := CameraAttributesPractical.new()
	lens.dof_blur_far_enabled = true
	lens.dof_blur_far_distance = 17.0
	lens.dof_blur_far_transition = 14.0
	lens.dof_blur_amount = 0.06
	camera.attributes = lens
	camera.far = 160.0


func _ground() -> void:
	var quilt := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(150, 64)
	plane.subdivide_width = 180
	plane.subdivide_depth = 90
	quilt.mesh = plane
	quilt.position.z = -18.0
	var material := ShaderMaterial.new()
	material.shader = load("res://front/stage/quilt.gdshader")
	quilt.material_override = material
	quilt.extra_cull_margin = 8.0
	add_child(quilt)


func _scenery() -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = 11
	for set_x: float in [0.0, LINEUP_X, PODIUM_X]:
		_put("rainbow", Vector3(set_x + (1.8 if set_x == 0.0 else 0.0), -0.6, -9.5), 0.0, 1.35)
		for index in 9:
			var side := -1.0 if index % 2 else 1.0
			var at := Vector3(set_x + side * dice.randf_range(4.8, 13.0), 0, dice.randf_range(-9.0, -2.6))
			_put("tree_round" if dice.randf() < 0.5 else "tree_cone", at, dice.randf() * TAU, dice.randf_range(0.95, 1.6))
		for index in 12:
			var at := Vector3(set_x + dice.randf_range(-7.0, 7.0), 0, dice.randf_range(-3.6, 3.4))
			if absf(at.x - set_x) < 3.4 and at.z > -1.6:
				at.z = dice.randf_range(-3.6, -2.0)
			_put("flower", at, dice.randf() * TAU, dice.randf_range(0.8, 1.3))
		for index in 3:
			_put("mushroom", Vector3(set_x + dice.randf_range(3.0, 6.0) * (-1.0 if index % 2 else 1.0), 0, dice.randf_range(-2.4, 0.4)), dice.randf() * TAU, dice.randf_range(0.7, 1.2))
	for index in 15:
		var cloud := _put("cloud_a" if index % 2 else "cloud_b", Vector3(-58.0 + index * 7.7, dice.randf_range(5.2, 9.0), dice.randf_range(-21.0, -11.0)), 0.0, dice.randf_range(1.0, 2.0))
		_clouds.append(cloud)


func _home_set() -> void:
	# Right of the buttons.
	_home.add_to(self)
	_home.on_blow = func(at: Vector3) -> void:
		if effects:
			effects.bursts.spray(Bursts.Kind.STAR, Effects.GOLD, 8, at, Vector3.ZERO, 2.6, 2.6, 0.55, {size = 0.13, gravity = 7.0, spin = 8.0})


## Animals people played last wear what they were left in. When theirs is not in the show, the pup and the bunny
## model it, and one of the others always has a hat on, so everybody knows that hats exist.
func _dress_home() -> void:
	var worn := {}
	for seat in 2:
		var animal: int = Settings.lineup.animals[seat]
		for model: int in [animal, HomeShow.PUP, HomeShow.BUN]:
			if _home.cast.has(model) and not worn.has(model):
				worn[model] = Closet.outfit(seat)
				break
	for animal: int in _home.cast:
		var skin: AnimalSkin = _home.cast[animal].skin
		if worn.has(animal):
			skin.wear(worn[animal])
		elif not worn.has(&"extra"):
			worn[&"extra"] = true
			if skin.outfit.is_empty():
				# Not the shared dice: those belong to the fights.
				var hats: Array[StringName] = [&"party", &"santa", &"propeller", &"chef"]
				skin.wear({&"head": hats[Time.get_ticks_usec() % hats.size()]})
		else:
			skin.wear({})
		if _snow and not skin.outfit.has(&"head"):
			var festive := skin.outfit.duplicate()
			festive[&"head"] = &"santa"
			skin.wear(festive)


func _lineup_set() -> void:
	for side: float in [-1.0, 1.0]:
		_stands.append(_put("stand", Vector3(LINEUP_X + side * 4.0, 0, 0.2)))
	_put("bunting", Vector3(LINEUP_X - 3.0, 4.35, -2.2), 0.12, 1.0)
	_put("bunting", Vector3(LINEUP_X + 3.0, 4.35, -2.2), -0.12, 1.0)


func _podium_set() -> void:
	_steps.append(_put("step1", Vector3(PODIUM_X, 0, 0)))
	_steps.append(_put("step2", Vector3(PODIUM_X - 1.85, 0, 0)))
	_steps.append(_put("step3", Vector3(PODIUM_X + 1.85, 0, 0)))
	_put("bunting", Vector3(PODIUM_X - 2.8, 4.7, -1.6), 0.1, 0.95)
	_put("bunting", Vector3(PODIUM_X + 2.8, 4.7, -1.6), -0.1, 0.95)
	for index in 3:
		var disc := _put("button", Vector3(PODIUM_X + [0.0, -1.85, 1.85][index], [0.62, 0.42, 0.28][index], 0.78), 0.0, [0.72, 0.58, 0.44][index])
		disc.rotation.x = PI * 0.5
		_badges.append(disc)


## A co-op clear has two champions at the same height.
func _pair_up(pair: bool) -> void:
	_steps[0].scale.x = 1.76 if pair else 1.0
	for index in [1, 2]:
		var side := -1.0 if index == 1 else 1.0
		var x := PODIUM_X + (2.57 if pair else 1.85) * side
		_steps[index].position.x = x
		_badges[index].position.x = x
