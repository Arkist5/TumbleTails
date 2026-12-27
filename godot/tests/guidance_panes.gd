extends SceneTree
## Real match cameras. Check the coordinates the mode HUD will use, including
## the eye plane, the split seam, and the case where both bombs are behind us.
## godot --headless --fixed-fps 60 --path godot -s tests/guidance_panes.gd

var kit: RefCounted
var hud: Control
var waypoint: GDScript
var out := ""


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("out="):
			out = arg.trim_prefix("out=")
	if out:
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out))
	kit = load("res://tests/front_kit.gd").new(self, "guidance_panes")
	await kit.open_game()
	hud = kit.main.hud
	waypoint = load("res://modes/waypoint.gd")
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(1920, 1080)
	if await _start(&"tick", [0, 1], [2], 0, [0, 1]):
		_opposite_views()
		await _passing()
		await _shot("fuse")
	if await _start(&"crown", [0], [1], 0, [0]):
		kit.check(await kit.until(func() -> bool: return kit.main.game.mode.crown.where != 0, 4.0), "the crown comes into play")
		await kit.frames(4)
		await _shot("crown")
	if await _start(&"ball", [0, 1], [], 1, [-1]):
		kit.check(await kit.until(func() -> bool: return kit.main.game.mode.stage == 1, 4.0), "the ball comes into play")
		await kit.frames(4)
		await _shot("goal")
	if await _start(&"castle", [0, 1], [], 0, [0, 1]):
		await _two_kings()
	if await _start(&"boss", [0, 1], [], 0, [0, 1]):
		await _boss_words()
		await _shot("boss")
	await kit.finish()


func _shot(label: String) -> void:
	if out:
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(out.path_join(label + ".png"))


func _start(mode: StringName, people: Array, bots: Array, camera: int, seats: Array) -> bool:
	if kit.main.game:
		kit.main._end_match()
		await kit.frames(3)
	Settings.lineup.camera = camera
	var started: bool = await kit.fight(people, bots, {mode = mode, wins = 2, toys = false})
	kit.check(started, "%s fight begins" % mode)
	if not started:
		return false
	kit.main.game.bots.clear()
	await kit.seconds(0.65)
	var panes: Array = hud._panes()
	var seen := panes.map(func(pane: RefCounted) -> int: return pane.seat)
	kit.check(seen == seats, "%s panes belong to %s" % [mode, seats])
	for pane: RefCounted in panes:
		hud._look_through(pane)
		_projection("%s, seat %d" % [mode, pane.seat])
	hud._look_through(hud._whole)
	return seen == seats


func _projection(label: String) -> void:
	var pins: RefCounted = waypoint.new(hud)
	var eye: Camera3D = hud.camera
	var here := eye.global_position
	var front := here - eye.global_basis.z * 8.0
	var back := here + eye.global_basis.z * 8.0
	var centre: Vector2 = pins.pane.get_center()
	kit.check(pins.visible_at(front).distance_to(centre) < 1.0, label + " sees ahead in its own centre")
	kit.check(not pins.visible_at(back).is_finite() and not pins.visible_at(here).is_finite(), label + " never projects behind the eye")
	var lower: Vector2 = pins.edge_at(back)
	var next: Vector2 = pins.edge_at(back)
	kit.check(lower.distance_to(Vector2(centre.x, pins.rail.end.y)) < 1.0, label + " points straight down for straight behind")
	kit.check(lower.distance_to(next) >= 96.0 and is_equal_approx(next.y, lower.y), label + " separates identical bearings")
	var safe := true
	var correct := true
	for side: float in [-1.0, 1.0]:
		for point: Vector3 in [front, back]:
			var off := point + eye.global_basis.x * (100.0 * side)
			var spot: Vector2 = pins.edge_at(off)
			correct = correct and not pins.visible_at(off).is_finite() and (spot.x - centre.x) * side > 0.0
			safe = safe and pins.pane.encloses(Rect2(spot - Vector2(54, 54), Vector2(108, 108)))
			var half := Vector2(232, 50)
			var word: Vector2 = pins.above(spot + Vector2(side * 800, side * 900), 126, half)
			safe = safe and pins.pane.encloses(Rect2(word - half, half * 2.0)) and word.y - half.y >= 150.0
	kit.check(correct and safe, label + " points left and right on either side of the eye plane, within bounds")
	var digit := Vector2(58, 70)
	var first := Rect2(pins.caption(centre, 124.0, digit) - digit, digit * 2.0)
	var second := Rect2(pins.caption(centre, 124.0, digit) - digit, digit * 2.0)
	kit.check(not first.intersects(second) and pins.pane.encloses(first) and pins.pane.encloses(second), label + " separates two countdowns in the same spot")
	var words := Vector2(132, 42)
	var rim: Vector2 = pins.pane.position + Vector2(0, 850)
	var prompt := Rect2(pins.caption(rim + Vector2(230, 0), 110.0, words) - words, words * 2.0)
	var timer := Rect2(pins.caption(rim + Vector2(24, 0), 110.0, digit) - digit, digit * 2.0)
	kit.check(not timer.intersects(prompt) and pins.pane.encloses(timer), label + " keeps a countdown clear of another carrier's words at the edge")
	if not hud.game.mode.own_score:
		var clock: float = hud.game.clock
		hud.game.clock = 12.0
		var late: RefCounted = waypoint.new(hud)
		var shared := Rect2(hud.size.x * 0.5 - 88, 110, 176, 132)
		var near_clock := Vector2(clampf(hud.size.x * 0.5 + 124.0, late.pane.position.x + 30, late.pane.end.x - 30), 260.0)
		var fuse := Rect2(late.caption(near_clock, 124.0, digit) - digit, digit * 2.0)
		kit.check(not fuse.intersects(shared) and late.pane.encloses(fuse), label + " keeps the last seconds clear of the match clock")
		hud.game.clock = clock


func _opposite_views() -> void:
	var panes: Array = hud._panes()
	var target := Vector3(0, 1, 0)
	for seat in 2:
		var eye: Camera3D = panes[seat].camera
		var old := eye.global_transform
		eye.global_transform = Transform3D(Basis(Vector3.UP, PI * seat), target + Vector3.BACK * 6.0)
		hud._look_through(panes[seat])
		var pins: RefCounted = waypoint.new(hud)
		kit.check(pins.visible_at(target).is_finite() == (seat == 0), "same target is ahead of P1 and behind P2, seat %d" % seat)
		eye.global_transform = old
	hud._look_through(hud._whole)


func _passing() -> void:
	var game: Node = kit.main.game
	var mode: Node = game.mode
	var tied: bool = await kit.until(func() -> bool: return mode.bombs.size() == 1 and mode.bombs[0].landing <= 0.0, 4.0)
	kit.check(tied, "the bomb lands")
	if not tied:
		return
	hud._look_through(hud._panes()[0])
	var pins: RefCounted = waypoint.new(hud)
	var eye: Camera3D = hud.camera
	var old := eye.global_transform
	eye.global_transform = Transform3D(Basis.IDENTITY, Vector3(0, 1, -90))
	var me: Node = game.fighters[0]
	var near: Node = game.fighters[1]
	var far: Node = game.fighters[2]
	if far.center().distance_to(me.center()) < near.center().distance_to(me.center()):
		near = game.fighters[2]
		far = game.fighters[1]
	var bomb: Node = mode.bombs[0]
	bomb.pass_to(me)
	bomb.last = near
	kit.check(mode._receiver(me, bomb, pins) == far, "never points back at the previous holder during immunity")
	bomb.since = 2.0
	kit.check(mode._receiver(me, bomb, pins) == near, "otherwise finds the closest rival")
	eye.global_position = near.center() + Vector3.BACK * 8.0
	kit.check(mode._receiver(me, bomb, pins) == null, "no extra pointer when an eligible rival is on screen")
	eye.global_transform = old
	hud._look_through(hud._whole)
	bomb.left = 2.5
	await kit.frames(5)


func _two_kings() -> void:
	var game: Node = kit.main.game
	var board: RefCounted = game.mode._board
	for seat in 2:
		var king: Node = game.mode.kings[1 - seat]
		var side := CastleMap.way(king.side)
		game.fighters[seat].spawn(king.home + Vector3(-side * 1.25, 0.1, 0), side * PI * 0.5)
	await kit.seconds(0.4)
	for seat in 2:
		kit.axis(JOY_AXIS_TRIGGER_RIGHT, 1.0, seat)
	var taken: bool = await kit.until(func() -> bool: return game.fighters[0].holding() == game.mode.kings[1] and game.fighters[1].holding() == game.mode.kings[0], 1.5)
	kit.check(taken, "both controllers steal a king at the same time")
	await kit.frames(4)
	kit.check(hud._warnings.size() == 1 and hud._warnings.get(&"king", [""])[0] == "Both kings stolen!", "one alert tells us about both kings")
	kit.check(hud._title_age > hud.SIDES_TO, "the alert replaces the team cards and arena tip")
	await _shot("thieves")
	if out:
		for seat in 2:
			kit.main.game.eyes[seat].cut()
		await kit.frames(7)
		await _shot("turn")
	for seat in 2:
		var me: Node = game.fighters[seat]
		var king: Node = game.mode.kings[1 - seat]
		kit.check(board._carrying(me, king) and not board._carrying(game.fighters[1 - seat], king), "only P%d gets this destination" % (seat + 1))
		kit.check(board._carrying(null, king), "a single shared picture includes the destination for P%d" % (seat + 1))
		kit.axis(JOY_AXIS_TRIGGER_RIGHT, 0.0, seat)


func _boss_words() -> void:
	var show: RefCounted = kit.main.game.mode.show
	var before: float = show._time
	show.shout("Perfect block!", kit.main.game.fighters[0].center() + Vector3.UP * 1.6, Color.WHITE)
	var word: Dictionary = show._words.back()
	await kit.frames(5)
	kit.check(show._time > before and is_equal_approx(float(word.age), show._time - before), "a shout ages once across two views")
