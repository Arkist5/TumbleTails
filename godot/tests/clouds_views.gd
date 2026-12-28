extends SceneTree
## The two people can look in opposite directions, both out or with one still playing.
## Their own stick steers a private ring. Once a throw leaves their paws everybody sees it.

var kit: RefCounted
var game: Node
var panes: GDScript
var chips: GDScript
var goodies: GDScript


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	kit = load("res://tests/front_kit.gd").new(self, "clouds_views")
	await kit.open_game()
	root.size = Vector2i(1920, 1080)
	panes = load("res://front/camera/pane.gd")
	chips = load("res://clouds/cloud_chips.gd")
	goodies = load("res://clouds/goody.gd")
	goodies.bots_bat = false
	load("res://front/app/settings.gd").lineup.camera = 0
	await _split()
	kit.main.go(&"home")
	await kit.until(func() -> bool: return kit.main.game == null and not kit.main.wipe.busy, 6.0)
	kit.check(panes.now.is_empty() and not root.disable_3d and goodies.all.is_empty(), "back home with no spare cameras or throws")
	await _solo()
	await kit.finish()


func _rider(seat: int) -> Node:
	return game.clouds.riders[game.fighters[seat]]


func _private(rider: Node) -> void:
	var seat: int = rider.pane_seat()
	var own: Camera3D = panes.of_seat(seat).camera
	var other: Camera3D = panes.of_seat(1 - seat).camera
	var parts := rider.find_children("*", "VisualInstance3D", true, false)
	var mine := parts.all(func(part: VisualInstance3D) -> bool: return (part.layers & own.cull_mask) != 0 and (part.layers & other.cull_mask) == 0)
	kit.check(mine and parts.size() > 2, "all %d pieces of rider %d are only in pane %d" % [parts.size(), rider.me.seat, seat])


func _place(seat: int, expected: Vector2) -> void:
	var rider := _rider(seat)
	var part: RefCounted = panes.of_seat(seat) if panes.now else kit.main.hud._whole
	var eye: Camera3D = part.camera
	var screen: Vector2 = kit.main.hud.size
	var area: Rect2 = part.area(screen)
	var at: Vector2 = (part.place(rider.global_position, screen) - area.position) / area.size
	kit.check(rider.is_up() and rider.eye() == eye and at.distance_to(expected) < 0.018, "P%d sits in view at %s" % [seat + 1, at])
	kit.check(rider._ring.visible and eye.is_position_in_frustum(rider.aim), "P%d can see their ring" % (seat + 1))
	var under: Vector2 = part.place(rider.global_position - rider.global_basis.y * 0.62, screen)
	var spots: PackedVector2Array = chips.buttons(area, under, signf(rider.place.x))
	var fit := true
	for pos in spots:
		fit = fit and area.grow(-58).has_point(pos) and area.has_point(pos + Vector2.DOWN * 90.0)
	kit.check(fit and spots.size() == 4 and chips._ready_for.has("%dfish" % seat), "P%d has all four buttons inside their picture" % (seat + 1))
	if panes.now.size() == 2:
		# The trigger keycap and its shadow extend 72 px below the peel. The ready star
		# reaches 72 px above its centre, and a bomb can pop at the same time.
		var clear := spots[3].y - spots[1].y >= 148 and spots[3].x - spots[2].x >= 122
		kit.check(clear and area.grow(-79).has_point(spots[3]), "the big throw leaves room for the trigger and bomb even when ready")
	var gap := INF
	for fighter: Node in game.living():
		var point: Vector2 = part.place(fighter.center(), screen)
		gap = minf(gap, point.x - area.position.x if seat == 0 else area.end.x - point.x)
	kit.check(gap >= 265, "P%d's targets stay clear of the controls (nearest %.0f px from the edge)" % [seat + 1, gap])


func _dock(expected: int) -> void:
	var screen: Vector2 = kit.main.hud.size
	var used: Array[Rect2] = []
	var clear := true
	for rider: Node in game.clouds.riders.values():
		if not rider.is_up() or not rider.me.is_bot:
			continue
		var part: RefCounted = panes.of_seat(rider.pane_seat())
		var area: Rect2 = part.area(screen)
		# Space for the ears above and the label below, clear of the score and the skip button.
		var at: Vector2 = part.place(rider.global_position, screen)
		var cloud := Rect2(at - Vector2(78, 128), Vector2(156, 182))
		clear = clear and area.grow(-8).encloses(cloud) and cloud.position.y > 120 and cloud.end.y < screen.y - 105
		clear = clear and absf(at.x - screen.x * 0.5) < 140
		for other in used:
			clear = clear and not cloud.intersects(other)
		used.append(cloud)
	kit.check(clear and used.size() == expected, "%d bots fit beside the divider, away from both sets of hints and buttons" % used.size())


func _move(seats: Array) -> void:
	var before: Dictionary[int, Vector3] = {}
	for seat: int in seats:
		var rider := _rider(seat)
		rider.aim = game.arena.focus().get_center()
		before[seat] = rider.aim
		kit.axis(JOY_AXIS_LEFT_X, 1.0, seat)
	await kit.frames(12)
	for seat: int in seats:
		kit.axis(JOY_AXIS_LEFT_X, 0.0, seat)
	await kit.frames(2)
	for seat: int in seats:
		var rider := _rider(seat)
		var view: Camera3D = rider.eye()
		var start := before[seat]
		var distance: float = (rider.aim - start).dot(view.global_basis.x)
		kit.check(distance > 1.7 and view.unproject_position(rider.aim).x > view.unproject_position(start).x, "P%d moved right in their own picture (%.2f m)" % [seat + 1, distance])


func _split() -> void:
	var dials: Dictionary = load("res://front/app/settings.gd").follow
	dials.far = 4.0
	dials.tilt = 55.0
	dials.wide = 80.0
	await kit.fight([0, 1], [2, 3, 4, 5, 6, 7], {toys = false})
	game = kit.main.game
	game.bots.clear()
	await kit.seconds(0.8)
	kit.check(panes.now.size() == 2 and kit.main.split.amount == 1.0, "two views on Mossbell Ruins")
	game.eyes[0].yaw = -PI * 0.5
	game.eyes[1].yaw = PI * 0.5
	for seat in [3, 4, 5]:
		game.fighters[seat].fall_out()
	await kit.seconds(1.4)
	for seat in [3, 4, 5]:
		_rider(seat)._ready_in = 20.0
	await kit.seconds(0.4)
	var low := _rider(3)
	kit.check(low.eye().is_position_in_frustum(low.paw()) and low.paw().y > game.arena.focus().position.y, "the low corner is above the floor at 4 m and 80 degrees (%.2f m)" % low.paw().y)
	_private(low)
	game.fighters[0].fall_out()
	await kit.seconds(1.1)
	kit.check(game.clouds._room > 0.02 and game.clouds._room < 0.06, "room made once per frame (%.3f after .2 s)" % game.clouds._room)
	await kit.seconds(0.8)
	kit.check(game.eyes[0]._watching and not game.eyes[1]._watching, "only P1 watches everybody else")
	_place(0, Vector2(0.14, 0.43))
	_private(_rider(0))
	var start: float = chips._ready_for["0fish"]
	await kit.frames(6)
	kit.check(absf(chips._ready_for["0fish"] - start - 0.1) < 0.01, "the throw button animates once per frame")
	await _move([0])
	var first := _rider(0)
	first.aim = game.fighters[2].global_position
	await kit.pad(JOY_BUTTON_X, 0)
	await kit.seconds(0.2)
	var thrown: Array = goodies.all.filter(func(item: Node) -> bool: return item.rider == first)
	var fish: Node = thrown.front() if thrown else null
	var shared: int = panes.now[0].camera.cull_mask & panes.now[1].camera.cull_mask
	kit.check(thrown.size() == 1 and fish.kind == &"fish" and (fish._mark.layers & shared) != 0, "P1's fish has one landing mark visible to both cameras")
	kit.check(fish != null and fish.to.distance_to(first.aim) < 0.3, "the landing mark is at P1's ring")
	game.fighters[1].fall_out()
	await kit.seconds(1.9)
	_place(1, Vector2(0.86, 0.43))
	_private(_rider(1))
	_private(_rider(3))
	_dock(3)
	kit.check(_rider(0).eye().global_basis.x.dot(_rider(1).eye().global_basis.x) < -0.9, "the two cameras face opposite ways")
	await _move([0, 1])
	var second := _rider(1)
	var tall := _height(second)
	root.size = Vector2i(1280, 960)
	await kit.seconds(0.6)
	kit.check(absf(tall - _height(second)) < 2.0, "on a 4:3 screen the puppet still fits the buttons (%.1f then %.1f)" % [tall, _height(second)])
	_place(1, Vector2(0.86, 0.43))
	_dock(3)
	second.big = &"party"
	second.charge = second.needs()
	await kit.frames(3)
	kit.check(chips._ready_for.get("1big") == second.charge, "P2 sees a big throw ready")
	await kit.pad(JOY_BUTTON_Y, 1)
	await kit.seconds(0.22)
	kit.check(second.charge == 0 and first.thrown == 1 and goodies.all.any(func(item: Node) -> bool: return item.rider == second and item.free_of_charge), "only P2 threw a bomb party")
	first.splat(&"fish", first.paw())
	await kit.seconds(0.25)
	_private(first)
	kit.main.players.sit(0, null)
	first.charge = first.needs()
	first.big = &"duck"
	await kit.frames(3)
	kit.check(chips._ready_for.get("0big") != first.charge, "an empty seat gets no button prompt")
	game.hand_to_bot(0)
	await kit.frames(3)
	kit.check(first.slot >= 0 and first.slot != _rider(3).slot and not first._ring.visible, "a bot taking over a cloud gets a free corner and no ring")
	kit.check(panes.now.size() == 1 and panes.now[0].seat == 1 and not kit.main.split.is_split(), "the remaining player owns the picture")
	_single_dock(4)
	_place(1, Vector2(0.915, 0.45))
	game.finish_round(game.fighters[2])
	await kit.seconds(1.0)
	kit.check(panes.now.is_empty() and not root.disable_3d and not second.visible, "the split and clouds go away for the result")
	await kit.until(func() -> bool: return game.phase == 3, 20.0)
	kit.check(panes.now.size() == 1 and panes.of_seat(1) and game.clouds._room == 0.0 and not second.is_up() and goodies.all.is_empty(), "the personal view returns without the clouds or throws")
	await _last_two()


func _single_dock(expected: int) -> void:
	var full: RefCounted = panes.of_seat(1)
	if full == null:
		kit.check(false, "P2 has a camera")
		return
	var eye: Camera3D = full.camera
	var size: Vector2 = kit.main.hud.size
	kit.check(full.area(size) == Rect2(Vector2.ZERO, size) and eye.get_viewport().size == root.size, "the remaining view fills the screen at the current resolution")
	var used: Array[Rect2] = []
	var clear := true
	for rider: Node in game.clouds.riders.values():
		if not rider.is_up() or not rider.me.is_bot:
			continue
		var parts := rider.find_children("*", "VisualInstance3D", true, false)
		clear = clear and rider.eye() == eye and parts.size() > 2 and parts.all(func(node: VisualInstance3D) -> bool: return (node.layers & eye.cull_mask) != 0)
		var center: Vector2 = full.place(rider.global_position, size)
		var cloud := Rect2(center - Vector2(78, 128), Vector2(156, 182))
		clear = clear and full.area(size).grow(-8).encloses(cloud)
		for other in used:
			clear = clear and not cloud.intersects(other)
		used.append(cloud)
	kit.check(clear and used.size() == expected, "all %d bot riders fit on the remaining camera" % expected)


func _last_two() -> void:
	# P1 has handed over. P2 has the only controller, in the second seat.
	root.size = Vector2i(1920, 1080)
	game.bots.clear()
	for seat in [1, 3, 4, 5, 6, 7]:
		game.fighters[seat].fall_out()
	await kit.seconds(1.9)
	_single_dock(5)
	_place(1, Vector2(0.915, 0.45))
	var show: Node = kit.main._replay_show
	game.fighters[2].fall_out()
	await kit.until(func() -> bool: return game.phase == 4, 2.0)
	show._wanted = show.moment != null
	var playing: bool = await kit.until(func() -> bool: return show.state == 2, 5.0)
	kit.check(playing and not root.disable_3d and panes.now.is_empty() and not kit.main.hud.visible and not _rider(1).visible, "the replay has a clean camera and no throw controls")
	await kit.until(func() -> bool: return game.phase == 3, 12.0)
	kit.check(kit.main.hud.visible and panes.now.size() == 1 and panes.of_seat(1) and not _rider(1)._ring.visible, "P2 returns with no stray ring")


func _height(rider: Node) -> float:
	var part: RefCounted = panes.of_seat(rider.me.seat)
	var screen: Vector2 = kit.main.hud.size
	var at: Vector2 = part.place(rider.global_position, screen)
	return at.y - part.place(rider.global_position + rider.global_basis.y, screen).y


func _solo() -> void:
	root.size = Vector2i(1920, 1080)
	load("res://front/app/settings.gd").follow.wide = 30.0
	chips._ready_for.clear()
	await kit.fight([0], [1, 2, 3, 4], {toys = false, too_soon = 9.0})
	game = kit.main.game
	game.bots.clear()
	var me: Node = game.fighters[0]
	await kit.seconds(0.6)
	me.fall_out()
	await kit.seconds(1.1)
	kit.check(game.waiting.has(me) and not _rider(0).is_up(), "no cloud for a second chance")
	await kit.seconds(1.0)
	kit.check(not game.camera._watching and not game.fallen.has(me), "the camera returns with its player")
	game.mode.too_soon = 0.0
	game.camera.yaw = 0.9
	await kit.frames(4)
	me.fall_out()
	game.fighters[1].fall_out()
	await kit.seconds(1.9)
	kit.check(game.camera._watching and panes.now.is_empty() and _rider(1).eye() == game.camera, "solo spectator and a bot on the same camera")
	_place(0, Vector2(0.085, 0.45))
	await _move([0])
	# Switch to keyboard. Even on a diagonal heading the same direction stays screen-right.
	kit.main.players.sit(0, kit.main.players.halves[0])
	var rider := _rider(0)
	rider.aim = game.arena.focus().get_center()
	var before: Vector3 = rider.aim
	await kit.key(KEY_D, 12)
	kit.check((rider.aim - before).dot(game.camera.global_basis.x) > 1.7, "keyboard aiming follows the same camera")
	await kit.key(KEY_F)
	kit.check(rider.thrown == 1, "the keyboard punch key throws the fish")
	kit.main.game.restart()
	await kit.frames(4)
	kit.check(game.clouds._room == 0.0 and not rider.visible and not rider._ring.visible, "restarting from a solo cloud clears the ring and margin immediately")
