extends SceneTree
## On the big map everybody has a camera of their own: it keeps its distance, turns with the right stick,
## never stands in a wall, and "forward" is always away from it. The sliders change it and are kept.

const Foreground = preload("res://front/camera/foreground.gd")

var kit: RefCounted


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	kit = load("res://tests/front_kit.gd").new(self, "follow_camera")
	await kit.open_game()
	var part := "0"
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("part="):
			part = arg.trim_prefix("part=")
	if part in ["0", "1"]:
		await _alone()
	if part == "0":
		kit.main.go(&"home")
		await kit.until(func() -> bool: return kit.main.game == null and not kit.main.wipe.busy, 6.0)
	if part in ["0", "2"]:
		await _two()
	if part == "3":
		await _long_play()
	await kit.finish()


func _alone() -> void:
	await kit.fight([0], [3, 4, 5, 6, 7], {mode = &"castle", wins = 1, arena = 0, level = 0, teams = true}, false)
	var game: Node = kit.main.game
	var view: Camera3D = kit.main.view
	var me: Node = game.fighters[0]
	await kit.seconds(1.5)
	kit.check(view.get(&"whom") == me, "one person: the camera follows only them")
	kit.check(absf(angle_difference(view.yaw, me.facing + PI)) < 0.6, "it starts behind them")
	var gap := view.global_position.distance_to(me.center())
	kit.check(gap < 9.8 and gap > 3.0, "about nine metres away (%.1f)" % gap)
	# Turning by hand.
	var was: float = view.yaw
	kit.axis(JOY_AXIS_RIGHT_X, 1.0)
	await kit.seconds(0.5)
	kit.axis(JOY_AXIS_RIGHT_X, 0.0)
	await kit.frames(2)
	var turned: float = angle_difference(was, view.yaw)
	kit.check(turned < -0.8 and turned > -2.2, "the right stick turns it to the right (%.0f degrees)" % rad_to_deg(turned))
	kit.axis(JOY_AXIS_RIGHT_Y, 1.0)
	await kit.seconds(2.0)
	kit.axis(JOY_AXIS_RIGHT_Y, 0.0)
	kit.check(absf(rad_to_deg(view.tilt) - 62.0) < 1.0, "looking down stops at the top")
	# Forward is away from the camera, whichever way it looks.
	for look: float in [0.0, 1.3, 2.7, -1.9]:
		view.yaw = look
		view._alone = 0.0
		kit.axis(JOY_AXIS_LEFT_Y, -1.0)
		await kit.frames(6)
		var away := -Vector2(sin(view.yaw), cos(view.yaw))
		kit.check(me.intent.move.normalized().dot(away) > 0.98, "forward goes away from the camera at %.1f" % look)
		kit.axis(JOY_AXIS_LEFT_Y, 0.0)
		await kit.frames(3)
	await kit.pad(JOY_BUTTON_RIGHT_STICK)
	await kit.seconds(1.0)
	kit.check(absf(angle_difference(view.yaw, me.facing + PI)) < 0.15, "pressing the stick looks where they look")
	# The sliders.
	var dials: Control = kit.main.dials
	await kit.pad(JOY_BUTTON_BACK)
	kit.check(dials.visible and not paused, "the View button opens the sliders and the fight goes on")
	await kit.pad(JOY_BUTTON_DPAD_RIGHT)
	await kit.pad(JOY_BUTTON_DPAD_RIGHT)
	kit.check(_settings().follow.far == 10.0, "right twice is a metre further (%.1f)" % _settings().follow.far)
	kit.check(me.intent.emote == 0, "and nobody waves")
	await kit.pad(JOY_BUTTON_DPAD_DOWN)
	await kit.pad(JOY_BUTTON_DPAD_LEFT)
	kit.check(_settings().follow.tilt == 21.0, "down and left lowers it")
	dials._press(dials._line(2).position + Vector2(dials._line(2).size.x, 4))
	kit.check(_settings().follow.wide == 80.0, "a mouse can set them too")
	dials._drag = -1
	await kit.pad(JOY_BUTTON_BACK)
	kit.check(not dials.visible, "the same button closes them")
	_settings().follow = {far = 1.0, tilt = 1.0, wide = 1.0, turn = 1.0, swing = 1.0}
	_settings().read()
	kit.check(_settings().follow.far == 10.0 and _settings().follow.wide == 80.0, "what was set is kept")
	dials.start_values()
	kit.check(_settings().follow.far == 9.0 and _settings().follow.wide == 50.0, "and can go back to how it was")
	await kit.pad(JOY_BUTTON_START)
	kit.check(kit.page() == "pause", "the pause menu")
	kit.check(kit.main.pages[&"pause"]._camera.visible, "has the camera in it")
	kit.main.go(&"camera")
	await kit.frames(3)
	kit.check(dials.visible and not paused, "which opens the sliders in the fight")
	dials.close()
	# Thrown off the map: home again, and the camera with them.
	game._on_fell_out(me, null)
	await kit.until(func() -> bool: return not game.fallen.has(me), 12.0)
	await kit.seconds(1.2)
	kit.check(view.global_position.distance_to(me.center()) < 10.0, "after a fall it is back with them")


func _two() -> void:
	await kit.fight([0, 1], [3, 4, 5, 6], {mode = &"castle", wins = 1, arena = 0, level = 0, teams = false}, false)
	var main: Node = kit.main
	await kit.seconds(1.5)
	kit.check(main.split and main.split.is_split() and main.split.amount == 1.0, "two people: always two pictures")
	var a: Node = main.game.eyes[0]
	var b: Node = main.game.eyes[1]
	kit.check(a.whom == main.game.fighters[0] and b.whom == main.game.fighters[1], "each follows its own")
	var was := Vector2(a.yaw, b.yaw)
	kit.axis(JOY_AXIS_RIGHT_X, -1.0, 1)
	kit.axis(JOY_AXIS_LEFT_Y, -1.0, 0)
	kit.axis(JOY_AXIS_LEFT_Y, -1.0, 1)
	await kit.seconds(0.4)
	kit.check(angle_difference(was.y, b.yaw) > 0.5 and absf(angle_difference(was.x, a.yaw)) < 0.25, "one can turn without the other")
	for eye: Node in [a, b]:
		kit.check(eye.whom.intent.move.normalized().dot(-Vector2(sin(eye.yaw), cos(eye.yaw))) > 0.95, "forward is right for P%d" % (eye.whom.seat + 1))
		kit.check(load("res://front/camera/pane.gd").of_seat(eye.whom.seat).can_see(eye.whom.center()), "P%d is in their own picture" % (eye.whom.seat + 1))
		kit.check(_opens(eye), "scenery opens for P%d" % (eye.whom.seat + 1))
	for which in [0, 1]:
		kit.axis(JOY_AXIS_LEFT_Y, 0.0, which)
	kit.axis(JOY_AXIS_RIGHT_X, 0.0, 1)
	await _past_the_lens(main)
	await _cake_wall(main)
	await _narrow_return(main)


func _cake_wall(main: Node) -> void:
	main.game.bots.clear()
	var a: Camera3D = main.game.eyes[0]
	var b: Camera3D = main.game.eyes[1]
	var swing: float = _settings().follow.swing
	_settings().follow.swing = 0.
	for eye in [a,b]:
		var side := 1. if eye == a else -1.
		eye.whom.spawn(Vector3(11.94*side,.04,-4.64),-side*PI*.5)
		eye.cut()
	await kit.seconds(.87)
	kit.check(absf(angle_difference(a.yaw,PI*.5)) < .02, "a fixed view at the foot of a cake wall stays fixed")
	_settings().follow.swing = 4.
	await kit.seconds(.94)
	kit.check(absf(angle_difference(a.yaw,PI*.5)) > .25 and a._sweep>.2, "a sustained obstruction can turn the idle view")
	kit.axis(JOY_AXIS_RIGHT_X, -.62, 0)
	await kit.frames(6)
	kit.axis(JOY_AXIS_RIGHT_X, .0, 0)
	await kit.frames(3)
	var given: float = a.yaw
	await kit.seconds(.65)
	kit.check(absf(angle_difference(given,a.yaw))<.01 and a._sweep==.0, "manual look cancels the turn on this screen")
	await kit.seconds(1.43)
	var ray := PhysicsRayQueryParameters3D.create(b.global_position, b.whom.center(), 1)
	kit.check(b.get_world_3d().direct_space_state.intersect_ray(ray).is_empty(), "the other player can see round the cake")
	_settings().follow.swing = swing


func _narrow_return(main: Node) -> void:
	var map: GDScript = load("res://modes/castle/castle_map.gd")
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(1080, 1080)
	main.game.bots.clear()
	for seat in 2:
		main.game.fighters[seat].fall_out()
	await kit.seconds(2.6)
	for seat in 2:
		var me: Node = main.game.fighters[seat]
		var pane: RefCounted = load("res://front/camera/pane.gd").of_seat(seat)
		var all := true
		for home: Vector3 in map.HOMES:
			var point: Vector3 = map.at(me.team, home) + Vector3.UP * 2.6
			all = all and pane.can_see(point) and pane.can_see(point + Vector3.RIGHT * 0.7)
			all = all and pane.can_see(point + Vector3.BACK * 0.7) and pane.can_see(point + Vector3.FORWARD * 0.7)
		kit.check(main.game.fallen.has(me) and all, "P%d can see all four safe pads on a narrow screen" % (seat + 1))
	await kit.seconds(2.2)
	for seat in 2:
		var eye: Camera3D = main.game.eyes[seat]
		kit.check(not main.game.fallen.has(eye.whom) and eye.is_position_in_frustum(eye.whom.center()) and absf(eye.fov - _settings().follow.wide) < 0.01, "P%d returns to the chosen view" % (seat + 1))


## Everybody plays by themselves for a while: what the picture is like. part=3
func _long_play() -> void:
	for option in OS.get_cmdline_user_args():
		if option.begins_with("seed="):
			seed(int(option.trim_prefix("seed=")))
	var trace := "trace" in OS.get_cmdline_user_args()
	var places := {}
	var blocked := {}
	var longest := 0
	await kit.fight([0, 1], [3, 4, 5, 6], {mode = &"castle", wins = 9, arena = 0, level = 2, teams = false}, true)
	var game: Node = kit.main.game
	var asked := 0
	var blocked_views := 0
	var hidden := 0
	var inside := 0
	var tucked := 0
	var out := 0
	var turns := []
	var distances := []
	var last := {}
	var ball := PhysicsShapeQueryParameters3D.new()
	var shape := SphereShape3D.new()
	shape.radius = 0.15
	ball.shape = shape
	ball.collision_mask = 1
	for tick in 60 * 60:
		await process_frame
		if game.phase != 3:
			continue
		for eye: Node in game.eyes.values():
			if game.fallen.has(eye.whom) or eye._glide < 1.0 or eye._aiming > 0.0:
				last.erase(eye)
				blocked.erase(eye)
				continue
			var space := (eye.whom as Node3D).get_world_3d().direct_space_state
			asked += 1
			var at: Vector3 = eye.whom.center() + Vector3.UP * 0.3
			var obstruction := space.intersect_ray(PhysicsRayQueryParameters3D.create(eye.global_position, at, 1))
			if not obstruction.is_empty():
				blocked_views += 1
				# The cutaway opens anything further than an arm in front of them.
				hidden += int(not _opens(eye) or at.distance_to(obstruction.position) < 0.5)
				var piece: String = "%s#%d" % [obstruction.collider.name,obstruction.shape]
				places[piece] = places.get(piece,0)+1
				blocked[eye] = blocked.get(eye,0)+1
				longest = maxi(longest,blocked[eye])
				if trace and blocked[eye]%12 == 1:
					print("%d P%d %s %d at %s eye %s obstacle %s tilt %.1f up %.1f room %.2f" % [tick,eye.whom.seat+1,piece,blocked[eye],at,eye.global_position,obstruction.position,rad_to_deg(eye.tilt),rad_to_deg(eye._rise),eye.squeezed])
					for bot in game.bots:
						if bot.me == eye.whom:
							var plan: Callable = bot._wish.get("steer",Callable())
							print("  ",bot.goal," ",plan.get_method()," moving ",bot.me.intent.move," speed ", snappedf(bot.me.velocity().length(),.1)," toward ",bot._spot," swing ",snappedf(eye._sweep,.01))
			else:
				blocked.erase(eye)
			ball.transform.origin = eye.global_position
			inside += int(not space.intersect_shape(ball, 1).is_empty())
			tucked += int(eye.boom < 7.0)
			out += int(not eye.is_position_in_frustum(at))
			distances.append(eye.boom)
			if last.has(eye):
				turns.append(absf(angle_difference(last[eye], eye.yaw)) * 60.0)
			last[eye] = eye.yaw
	distances.sort()
	turns.sort()
	print("  raw collision rays: ", places, " longest crossing ",longest," frames")
	var share := func(count: int) -> float: return 100.0 * count / maxf(asked, 1)
	print("  looks %d  behind scenery %.1f%%  not opened %.1f%%  in a wall %.1f%%  closer than 7 m %.1f%%  out of picture %.1f%%  distance 5%% %.1f middle %.1f  turning middle %.0f, 99%% %.0f degrees a second" % [asked, share.call(blocked_views), share.call(hidden), share.call(inside), share.call(tucked), share.call(out), distances[distances.size() / 20], distances[distances.size() / 2], rad_to_deg(turns[turns.size() / 2]), rad_to_deg(turns[turns.size() * 99 / 100])])
	# How often depends on where the computer players happen to stand: 0 to 12 percent.
	kit.check(share.call(blocked_views) < 20.0, "scenery is seldom in the way")
	kit.check(share.call(hidden) < 1.0, "and hardly ever hides them")
	kit.check(share.call(inside) < 1.0, "and the camera stays out of the walls")
	kit.check(share.call(out) < 0.5, "they are always in their own picture")


## Somebody thrown right past one camera is not in that picture, and is in the other.
func _past_the_lens(main: Node) -> void:
	var bot: Node = main.game.fighters[2]
	var was: Vector3 = bot.global_position
	var skin: VisualInstance3D = bot.skin.find_children("*", "VisualInstance3D", true, false)[0]
	var first: Camera3D = load("res://front/camera/pane.gd").of_seat(0).camera
	var second: Camera3D = load("res://front/camera/pane.gd").of_seat(1).camera
	kit.check(skin.layers & first.cull_mask and skin.layers & second.cull_mask, "both see an animal over there")
	for i in 4:
		bot.spawn(second.global_position - second.global_basis.z * 1.5 - Vector3.UP * 0.5, 0.0)
		await kit.frames(1)
	kit.check(skin.layers & first.cull_mask and not skin.layers & second.cull_mask, "one right at P2's lens is only in P1's picture")
	bot.spawn(was, 0.0)
	await kit.frames(3)
	kit.check(skin.layers & first.cull_mask and skin.layers & second.cull_mask, "and then in both again")


## The cutaway only works in a picture that has its player's own layer.
func _opens(eye: Node) -> bool:
	var own: int = Foreground.FIRST if eye.whom.seat == 0 else Foreground.SECOND
	return load("res://front/camera/pane.gd").of_seat(eye.whom.seat).camera.cull_mask & Foreground.BOTH == own


func _settings() -> GDScript:
	return load("res://front/app/settings.gd")
