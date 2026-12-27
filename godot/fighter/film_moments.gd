extends Gym
## Scripted fights for film_fight.gd.

var moment := ""

var _clock := 0.0


func _ready() -> void:
	super()
	process_physics_priority = -10
	var close := Vector3(0, 0, 3.0)
	player.spawn(close + Vector3(-0.55, 0, 0), PI / 2)
	dummy.spawn(close + Vector3(0.55, 0, 0), -PI / 2)
	camera.position = close + Vector3(0.6, 1.5, 4.6)
	camera.look_at(close + Vector3(0.6, 0.8, 0))
	if moment != "crate":
		_loose[0].position.x = 11.0
		_loose[1].position.x = -11.0
	if (AnimalSkin as Script).source_code.contains("Placeholder"):
		var coat := StandardMaterial3D.new()
		coat.albedo_color = Color("5aa9d6")
		for mesh: MeshInstance3D in dummy.skin.find_children("*", "MeshInstance3D", true, false):
			mesh.material_override = coat
	match moment:
		"walk", "run", "jump":
			player.spawn(close + Vector3(-2.2, 0, 0), PI / 2)
			dummy.spawn(Vector3(-10, 0, -7.5), 0)
		"dash", "dropkick":
			player.spawn(close + Vector3(-2.4, 0, 0), PI / 2)
		"ledge":
			player.spawn(Vector3(0, 0, -3.6), PI)
			dummy.spawn(Vector3(0, 0, 8), 0)
			camera.position = Vector3(6.0, 2.6, -2.0)
			camera.look_at(Vector3(0, 2.1, -5.0))
		"getup_front", "getup_back", "stop":
			player.spawn(Vector3(-10, 0, -7.5) if moment != "stop" else close + Vector3(-3.0, 0, 0), PI / 2)
			dummy.spawn(close if moment != "stop" else Vector3(-10, 0, -7.5), -PI / 2)
			camera.position = close + Vector3(0, 1.0, 4.0)
			camera.look_at(close + Vector3(0, 0.7, 0))
		"chain":
			player.spawn(Vector3(-4.5, 0, 3.4), PI)
			dummy.spawn(Vector3(0, 0, 8), 0)
			camera.position = Vector3(-0.5, 2.0, 3.0)
			camera.look_at(Vector3(-4.5, 1.6, 2.0))
		"crate":
			player.spawn(Vector3(3.2, 0, 4.4), PI)
			camera.position = Vector3(7.5, 1.6, 4.0)
			camera.look_at(Vector3(3.2, 1.0, 3.2))
			dummy.spawn(Vector3(3.2, 0, -1.5), 0)


func _physics_process(dt: float) -> void:
	_clock += dt
	if moment in ["ko", "legs", "hoist", "carry", "drag", "spin", "haymaker", "dropkick", "tug", "dash", "parry", "headbutt"]:
		var middle := (player.center() + dummy.center()) * 0.5
		middle.y = 0.8
		camera.position = middle + Vector3(0, 0.9, maxf(4.4, 2.6 + player.center().distance_to(dummy.center())))
		camera.look_at(middle)
	var t := _clock
	var i := player.intent
	var d := dummy.intent
	i.move = Vector2.ZERO
	i.run = false
	match moment:
		"walk":
			i.move = Vector2(1, 0)
		"run":
			i.move = Vector2(1, 0)
			i.run = true
		"stop":
			i.move = Vector2(1, 0) if t < 0.55 else Vector2.ZERO
			i.run = true
		"getup_front", "getup_back":
			if t > 0.1 and t <= 0.1 + dt:
				dummy.hurt.knock_out(1.0, null)
				var way := dummy.forward() * (1.0 if moment == "getup_front" else -1.0)
				dummy.body.fling(way * 1.5, Vector3(way.z, 0, -way.x) * 5.0)
		"jump":
			i.move = Vector2(1, 0)
			i.jump = t > 0.2 and t < 0.5
		"jab":
			i.punch = t > 0.2 and t < 0.25
		"combo":
			i.punch = (t > 0.2 and t < 0.25) or (t > 0.35 and t < 0.4)
		"kick":
			i.kick = t > 0.2 and t < 0.25
		"headbutt":
			i.headbutt = t > 0.2 and t < 0.25
		"haymaker":
			i.punch = t > 0.1 and t < 1.15
		"dash":
			i.move = Vector2(1, 0)
			i.run = true
			i.punch = t > 0.35 and t < 0.4
		"dropkick":
			i.move = Vector2(1, 0)
			i.run = true
			i.kick = t > 0.3 and t < 0.35
		"parry":
			d.guard = t > 0.24 and t < 0.5
			i.punch = t > 0.2 and t < 0.25
		"ko":
			if t > 0.2 and t < 0.2 + dt * 1.5:
				dummy.take_hit(player, &"haymaker", 12.0, dummy.center() + Vector3(-0.2, 0.45, 0), Vector3(1, 0, 0))
		"legs":
			if t > 0.2 and t < 0.2 + dt * 1.5:
				dummy.take_hit(player, &"kick", 10.5, dummy.global_position + Vector3(-0.1, 0.2, 0.1), Vector3(1, 0, 0))
		"hoist":
			i.grab = t > 0.1
			i.move = Vector2(1, 0) if t > 1.0 and t < 1.6 else Vector2.ZERO
			i.punch = t > 1.8 and t < 1.9
		"carry":
			if t < dt * 1.5:
				dummy.take_hit(null, &"bell", 14.0, dummy.center(), Vector3(-0.1, 0, 0))
			_go_and_grab(t > 0.7)
			if t > 2.2:
				i.move = Vector2(1, 0)
			i.punch = t > 2.9 and t < 3.0
		"drag":
			if t < dt * 1.5:
				dummy.take_hit(null, &"bell", 11.0, dummy.center(), Vector3(-0.1, 0, 0))
			_go_and_grab(t > 0.7)
			i.kick = player.holding() != null and t < 1.7
			if t > 1.7:
				i.move = Vector2(-1, 0.3)
		"spin":
			if t < dt * 1.5:
				dummy.take_hit(null, &"bell", 15.0, dummy.center(), Vector3(-0.1, 0, 0))
			_go_and_grab(t > 0.7)
			i.kick = player.holding() != null and t < 1.7
			i.run = t > 1.9
			i.punch = t > 3.1 and t < 3.2
		"tug":
			i.grab = t > 0.1
			d.grab = t > 0.15
			i.move = Vector2(-1, 0) if t > 0.6 else Vector2.ZERO
			d.move = Vector2(1, 0) if t > 0.6 and t < 1.2 else Vector2.ZERO
		"ledge":
			i.move = Vector2(0, -1) if t < 1.0 else Vector2.ZERO
			i.jump = t > 0.15 and t < 0.5 or t > 1.6 and t < 1.7
			i.grab = t > 0.2
		"chain":
			i.move = Vector2(0, -1) if t < 0.6 or fmod(t, 1.4) < 0.7 else Vector2(0, 1)
			i.jump = t > 0.1 and t < 0.35
			i.grab = t > 0.2 and t < 2.6
		"crate":
			i.grab = t > 0.1
			i.punch = t > 1.2 and t < 1.3


func _go_and_grab(now: bool) -> void:
	var gap := dummy.center() - player.center()
	player.intent.grab = now
	if now and player.holding() == null:
		player.intent.move = Vector2(gap.x, gap.z).normalized()
