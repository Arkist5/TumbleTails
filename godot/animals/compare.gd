extends SceneTree
## Judges the fur where it will be seen: in the ruins, with their light, from fight distances.
## Stills:  godot --path godot --resolution 1920x1080 -s animals/compare.gd -- out=shots/fur/new
## Dolly:   ... -- out=shots/fur/dolly dolly=48 from=14 to=4   (moves a little each frame)
## Fight:   ... -- out=shots/fur/fight fight=200   eight real fighters in a scrap under a following camera; prints how
##          fast the fur's depth ever changed
## who=0,1,4,5 picks the animals, middle=x,z where they stand.

const FOV := 38.0
const TILT := 27.0

var _args := {out = "shots/fur/new", who = "0,4,5,3", dolly = "0", fight = "0", from = "14", to = "4", middle = "0,2", quality = "2"}


func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		var pair := arg.split("=")
		_args[pair[0]] = pair[1]
	_run.call_deferred()


func _run() -> void:
	seed(5)
	AnimalSkin.quality = _args.quality.to_int() as AnimalSkin.Quality
	var arena: Node3D = (load("res://arena/ruins.tscn") as PackedScene).instantiate()
	root.add_child(arena)
	var camera := Camera3D.new()
	camera.fov = FOV
	root.add_child(camera)
	camera.make_current()
	for i in 4:
		await physics_frame
	var middle: PackedStringArray = _args.middle.split(",")
	var centre := Vector3(middle[0].to_float(), 0.0, middle[1].to_float())
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://" + _args.out))
	if _args.fight.to_int() > 0:
		await _brawl(arena, camera)
		quit()
		return
	var who: PackedStringArray = _args.who.split(",")
	for i in who.size():
		var skin := AnimalSkin.make(who[i].to_int())
		root.add_child(skin)
		var at := centre + Vector3((i - (who.size() - 1) * 0.5) * 1.25, 0.0, 0.35 if i % 2 else -0.2)
		var ray := PhysicsRayQueryParameters3D.create(at + Vector3.UP * 6.0, at + Vector3.DOWN * 4.0, 1)
		var hit := root.world_3d.direct_space_state.intersect_ray(ray)
		at.y = hit.position.y if hit else 0.0
		centre.y = at.y
		skin.position = at
		skin.rotation_degrees.y = [12.0, -20.0, 25.0, -10.0][i % 4]
		Poses.strike(skin.skeleton, Poses.ALL.idle)
		skin._next_blink = 1e6
	var frames: int = _args.dolly.to_int()
	if frames > 0:
		await _go(camera, centre, _args.from.to_float(), 1.0)
		for i in frames:
			var far := lerpf(_args.from.to_float(), _args.to.to_float(), float(i) / maxi(1, frames - 1))
			await _go(camera, centre, far, 0.0)
			_shot().save_jpg("res://%s/%04d.jpg" % [_args.out, i], 0.97)
	else:
		for far: float in [4.0, 7.0, 10.0, 14.0]:
			await _go(camera, centre, far, 0.7)
			_shot().save_png("res://%s/%02d.png" % [_args.out, int(far)])
	quit()


func _brawl(arena: Node3D, camera: Camera3D) -> void:
	var spots: Array = arena.call(&"spawn_points")
	var crew: Array[Node3D] = []
	for i in 8:
		# Loaded late: Fighter needs the Bus, which is not there yet when this script compiles.
		var fighter: Node3D = load("res://fighter/fighter.gd").new()
		fighter.animal = [0, 1, 2, 3, 4, 7, 8, 10][i]
		fighter.seat = i
		fighter.is_bot = true
		fighter.position = (spots[i % spots.size()] as Transform3D).origin
		root.add_child(fighter)
		crew.append(fighter)
	var look := Vector3.ZERO
	var far := 14.0
	var fastest := 0.0
	var shells := PackedFloat32Array()
	shells.resize(8)
	var frames: int = _args.fight.to_int()
	for frame in frames + 120:
		for i in 8:
			var me := crew[i]
			var foe := crew[(i + 1 + frame / 70) % 8]
			var way: Vector3 = foe.center() - me.center()
			me.intent.move = Vector2(way.x, way.z).limit_length(1.0) if way.length() > 0.9 else Vector2.ZERO
			me.intent.run = way.length() > 3.0
			me.intent.punch = way.length() < 1.4 and (frame + i * 5) % 22 < 5
			me.intent.guard = (frame + i * 31) % 150 > 125
		var box := AABB(crew[0].center(), Vector3.ZERO)
		for one in crew:
			if one.center().y > -1.0:
				box = box.expand(one.center())
		look = look.lerp(box.get_center(), 0.06)
		far = lerpf(far, clampf(box.size.length() * 1.5 + 2.0, 9.0, 14.0), 0.04)
		await _go(camera, look - Vector3.UP * 0.4, far, 0.0)
		if frame < 120:
			continue
		for i in 8:
			var now: float = crew[i].skin._shells
			if frame > 120:
				fastest = maxf(fastest, absf(now - shells[i]))
			shells[i] = now
		_shot().save_jpg("res://%s/%04d.jpg" % [_args.out, frame - 120], 0.95)
	print("fight: camera ended at %.1f m, fur depth changed by at most %.2f shells in a frame, now %s" % [far, fastest, shells])


func _go(camera: Camera3D, centre: Vector3, far: float, wait: float) -> void:
	var tilt := deg_to_rad(TILT)
	var look := centre + Vector3.UP * 0.9
	camera.look_at_from_position(look + Vector3(0, sin(tilt), cos(tilt)) * far, look)
	if wait > 0.0:
		await create_timer(wait).timeout
	await RenderingServer.frame_post_draw


func _shot() -> Image:
	return root.get_texture().get_image()
