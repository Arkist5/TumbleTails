extends SceneTree
## Shared camera. Eight animals fight for real while this watches where both people end up.

const LENGTH := 35.0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var kit: RefCounted = load("res://tests/front_kit.gd").new(self, "camera")
	await kit.open_game()
	load("res://front/app/settings.gd").lineup.camera = 1
	root.size = Vector2i(1920, 1080)
	var main: Node = kit.main
	await kit.fight([0, 1], [2, 3, 4, 5, 6, 7], {wins = 9}, true)
	_check_names(kit, main)
	var frames := 0
	var inside := 0
	var marked := 0
	var marks := 0
	var out := {}
	var tall: Array[float] = []
	var turn := 0.0
	var fastest := 0.0
	var jerk := 0.0
	var was := Vector3.INF
	var speed := Vector3.ZERO
	for tick in int(LENGTH * 60.0):
		await process_frame
		var game: Node = main.game
		if game.phase != 3:
			was = Vector3.INF
			continue
		var view: Camera3D = main.view
		# The spring behind the shot, without the shake on top.
		if was != Vector3.INF:
			var now: Vector3 = (view._at - was) * 60.0
			fastest = maxf(fastest, now.length())
			if speed != Vector3.INF:
				jerk = maxf(jerk, (now - speed).length() * 60.0)
			speed = now
		else:
			speed = Vector3.INF
		was = view._at
		turn = maxf(turn, absf(view.rotation.z))
		for seat in 2:
			var fighter: Node3D = game.fighters[seat]
			if game.fallen.has(fighter) or fighter.center().y < -1.0:
				continue
			if main.hud.drawn.has(seat):
				marked += 1
			marks += 1
			# Somebody already flying far beyond the rim gets a pointer; the shot stays with the fight.
			var from_rim: Vector3 = fighter.center() - game.arena.focus().get_center()
			var half: Vector3 = game.arena.focus().size * 0.5
			if absf(from_rim.x) > half.x + 2.0 or absf(from_rim.z) > half.z + 2.0:
				continue
			frames += 1
			var at := view.unproject_position(fighter.center())
			if Rect2(40, 60, 1840, 980).has_point(at):
				inside += 1
			else:
				var edge := "top" if at.y < 60 else ("bottom" if at.y > 1040 else "side")
				edge += " limp" if fighter.is_limp() else ""
				out[edge] = out.get(edge, 0) + 1
			tall.append(absf(at.y - view.unproject_position(fighter.center() + Vector3.UP * 1.6).y))
	tall.sort()
	print("  person height on screen: smallest %d, middle %d px. camera %.1f m/s, %.0f m/s2, roll %.3f" % [tall[0], tall[tall.size() / 2], fastest, jerk, turn])
	kit.check(frames > 1200, "people were alive for %d frames" % frames)
	kit.check(inside >= frames * 0.985, "people in frame %.1f%%, missed %s" % [100.0 * inside / frames, out])
	kit.check(marked >= marks * 0.999, "tag or pointer %.1f%%" % (100.0 * marked / marks))
	kit.check(tall[tall.size() / 2] > 110.0, "people are big enough to read")
	kit.check(fastest < 26.0 and turn < 0.03, "no lurching")
	await kit.finish()


func _check_names(kit: RefCounted, main: Node) -> void:
	var hud: Node = main.hud
	var anatomy: GDScript = load("res://front/effects/anatomy.gd")
	hud._docks.clear()
	hud._leave_faces_clear()
	kit.check(hud._docks.size() == 2, "protect both players in the shared view")
	for seat in 2:
		var actor: Node = main.game.fighters[seat]
		var at: Vector2 = hud.project(anatomy.head(actor))
		var plate := Rect2(at - Vector2(47, 15), Vector2(94, 30))
		kit.check(hud._name_room(plate) == 0.0, "a name cannot cover P%d's face" % (seat + 1))
	kit.check(hud._name_room(Rect2(84, 930, 94, 30)) == 1.0, "an unobstructed name stays legible")
