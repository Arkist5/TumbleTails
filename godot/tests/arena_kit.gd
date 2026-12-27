extends SceneTree
## Run with --fixed-fps 60 so simulated time goes as fast as the machine allows.
## Shared start for the arena tests: loads the ruins once autoloads exist, then calls run().

var arena: Node
var failed := 0
## Slow tests split their work: -- part=0 and -- part=1 can run side by side. -1 does it all.
var part := -1


func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("part="):
			part = arg.trim_prefix("part=").to_int()
	_start.call_deferred()


func _start() -> void:
	arena = (load("res://arena/ruins.tscn") as PackedScene).instantiate()
	root.add_child(arena)
	if not arena.get(&"map"):
		printerr("the ruins did not load")
		quit(1)
		return
	await physics_frame
	await physics_frame
	await call(&"run")
	print("FAILED %d" % failed if failed else "ok")
	quit(1 if failed else 0)


func check(good: bool, what: String) -> void:
	if not good:
		failed += 1
		if failed <= 12:
			printerr("not ok: ", what)


func wait(seconds: float) -> void:
	for i in roundi(seconds * Engine.physics_ticks_per_second):
		await physics_frame


func ground(at: Vector3) -> Dictionary:
	var ray := PhysicsRayQueryParameters3D.create(at + Vector3.UP * 0.449, at + Vector3.DOWN * 12.0, 1)
	# A railing is not a floor.
	if arena and arena.railings:
		var rails: Array[RID] = []
		for span: RefCounted in arena.railings.spans:
			rails.append(span.body.get_rid())
		ray.exclude = rails
	return root.world_3d.direct_space_state.intersect_ray(ray)


func surface(id: StringName) -> int:
	for i in arena.map.surfaces.size():
		if arena.map.surfaces[i].id == id:
			return i
	return -1
