extends SceneTree
## Plays the game like two people on controllers, in real time: home, animal select, a match against
## six bots, the podium, a rematch and home. Says how smooth it was and what happened. Not a pass/fail test.
## godot --path godot --resolution 1920x1080 -s tests/play_through.gd -- [wins=2] [limit=150] [level=tour] [out=C:/some/folder]
## Against the packed game: add --main-pack "builds/windows/Tumble Tails.exe" and give this script by full path.

const PUNCH := JOY_BUTTON_X
const KICK := JOY_BUTTON_A
const JUMP := JOY_BUTTON_Y
const BUTT := JOY_BUTTON_B

var kit: RefCounted
var main: Node
var args := {wins = "2", limit = "150", out = "", level = "surprise"}
var frames: Array[float] = []
var slow: Array[String] = []
var tally := {}
var naps: Array[float] = []
var shots := 0
var playing := false
var last := 0
var sticks := [Vector2.ZERO, Vector2.ZERO]
var busy := [0.0, 0.0]


func _initialize() -> void:
	_run.call_deferred()


func wait(length: float) -> void:
	await create_timer(length, true, false, true).timeout


func press(button: JoyButton, who: int, held := 0.07) -> void:
	kit.pad_state(button, true, who)
	await wait(held)
	kit.pad_state(button, false, who)
	await wait(0.05)


func snap(name: String) -> void:
	if args.out == "":
		return
	await RenderingServer.frame_post_draw
	var picture := root.get_texture().get_image()
	picture.resize(1280, 720, Image.INTERPOLATE_BILINEAR)
	picture.save_jpg("%s/%03d_%s.jpg" % [args.out, shots, name], 0.85)
	shots += 1
	last = Time.get_ticks_usec()


func _run() -> void:
	for arg in OS.get_cmdline_user_args():
		args[arg.get_slice("=", 0)] = arg.get_slice("=", 1)
	kit = load((get_script() as Script).resource_path.get_base_dir().path_join("front_kit.gd")).new(self, "play")
	await kit.open_game()
	main = kit.main
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(1920, 1080)
	var settings: GDScript = load("res://front/app/settings.gd")
	settings.lineup.bots = 6
	settings.lineup.wins = args.wins.to_int()
	settings.lineup.arena = args.level
	settings.lineup.mode = args.get("mode", "stand")
	var bus := root.get_node("Bus")
	for name: StringName in [&"hit", &"thrown", &"fell_out", &"ledge_caught", &"round_started", &"arena_moment", &"grabbed"]:
		bus.connect(name, func(..._x: Array) -> void: tally[name] = tally.get(name, 0) + 1)
	bus.connect(&"knocked_out", func(_t: Node, _b: Node, length: float) -> void: naps.append(length))
	process_frame.connect(_watch)
	await wait(1.5)
	await snap("home")
	await press(JOY_BUTTON_A, 0)
	await wait(1.6)
	await press(JOY_BUTTON_DPAD_RIGHT, 0)
	await press(JOY_BUTTON_A, 1)
	await wait(0.4)
	await snap("lineup")
	await press(JOY_BUTTON_A, 0)
	await press(JOY_BUTTON_A, 1)
	await wait(0.8)
	await snap("ready")
	await press(JOY_BUTTON_A, 0)
	await wait(1.6)
	await snap("place")
	for go in 4:
		if main.game == null:
			await press(JOY_BUTTON_A, 0)
			await wait(1.0)
	if main.game == null:
		print("STUCK: the match never started, page ", kit.page())
		await kit.close_game()
		quit(1)
		return
	print("people ", main.game.setup.people if "setup" in main.game else "?", " fighters ", main.game.fighters.size())
	playing = true
	_person(0)
	_person(1)
	var began := Time.get_ticks_msec()
	while main.game and main.game.phase != 5 and Time.get_ticks_msec() - began < args.limit.to_int() * 1000:
		await wait(2.5)
		if main.game.phase == 3 or main.game.phase == 4:
			await snap("round" if main.game.phase == 4 else "fight")
	var over: bool = main.game.phase == 5
	playing = false
	print("match over: ", over, " after ", (Time.get_ticks_msec() - began) / 1000.0, " s")
	report()
	if over:
		await wait(5.0)
		await snap("podium")
		print("page ", kit.page())
		await press(JOY_BUTTON_A, 0)
		await wait(4.5)
		await snap("rematch")
		print("rematch phase ", main.game.phase if main.game else -1)
	await kit.close_game()
	quit()


func report() -> void:
	frames.sort()
	var count := frames.size()
	print("frames %d: middle %.1f ms, 95 in 100 %.1f, 99 in 100 %.1f, 999 in 1000 %.1f, worst %.1f" % [count, frames[count / 2], frames[int(count * 0.95)], frames[int(count * 0.99)], frames[int(count * 0.999)], frames[-1]])
	print("over 20 ms: ", slow.size(), "  ", slow.slice(0, 14))
	print(tally)
	naps.sort()
	print("knockouts ", naps.size(), " shortest ", naps[0] if naps else 0.0, " middle ", naps[naps.size() / 2] if naps else 0.0, " longest ", naps[-1] if naps else 0.0)


func _watch() -> void:
	var now := Time.get_ticks_usec()
	if playing and last > 0 and main.game and main.game.phase in [2, 3, 4]:
		var took := (now - last) / 1000.0
		frames.append(took)
		if took > 20.0:
			slow.append("%.0f ms in phase %d" % [took, main.game.phase])
	last = now


func steer(who: int, where: Vector2) -> void:
	if main.game and where != Vector2.ZERO:
		# The driver picks a destination in the world. Each stick lives in
		# the current view and can turn independently of the other.
		where = where.rotated(main.game.yaw_of(main.game.fighters[who]))
	if where != sticks[who]:
		sticks[who] = where
		kit.axis(JOY_AXIS_LEFT_X, where.x, who)
		kit.axis(JOY_AXIS_LEFT_Y, where.y, who)


## A plain sort of player: goes for the nearest animal, mixes blows, picks up the sleepy and throws them off.
func _person(who: int) -> void:
	while playing and main.game:
		await wait(0.08)
		if not playing or main.game == null or main.game.phase != 3:
			steer(who, Vector2.ZERO)
			continue
		var me: Node3D = main.game.fighters[who]
		if main.game.fallen.has(me):
			steer(who, Vector2.ZERO)
			continue
		var here: Vector3 = me.center()
		var foe: Node3D = null
		for other: Node3D in main.game.fighters:
			if other != me and not main.game.fallen.has(other) and (foe == null or here.distance_to(other.center()) < here.distance_to(foe.center())):
				foe = other
		if foe == null:
			steer(who, Vector2.ZERO)
			continue
		var gap: Vector3 = foe.center() - here
		var flat := Vector2(gap.x, gap.z)
		var ahead: Vector3 = here + Vector3(flat.normalized().x, 0, flat.normalized().y) * 1.2
		steer(who, flat.normalized() if main.game.arena.is_safe(ahead) else Vector2(-here.x, -here.z).normalized())
		kit.axis(JOY_AXIS_TRIGGER_LEFT, 1.0 if flat.length() > 4.0 else 0.0, who)
		if gap.y > 0.9 and flat.length() < 3.0:
			await press(JUMP, who)
		if flat.length() > 1.5 or absf(gap.y) > 1.2:
			continue
		if foe.is_limp():
			kit.axis(JOY_AXIS_TRIGGER_RIGHT, 1.0, who)
			await wait(0.45)
			var out := Vector2(here.x, here.z).normalized()
			steer(who, out if out != Vector2.ZERO else Vector2.RIGHT)
			await wait(randf_range(0.7, 1.4))
			kit.axis(JOY_AXIS_TRIGGER_RIGHT, 0.0, who)
			await press(PUNCH, who)
			continue
		match randi() % 6:
			0, 1:
				await press(PUNCH, who)
				await press(PUNCH, who)
				await press(PUNCH, who)
			2: await press(KICK, who)
			3: await press(BUTT, who, 0.35)
			4:
				await press(JUMP, who)
				await press(KICK, who)
			5: await press(JOY_BUTTON_RIGHT_SHOULDER, who, 0.4)
