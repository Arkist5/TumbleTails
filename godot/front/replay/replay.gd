class_name Replay
extends Node3D
## Shows the blow that ended a round once more: close, low and slow. The bodies stay parked where
## they are while the skins and the arena's own art act out what is on the tape.

enum State { OFF, ENTERING, PLAYING, LEAVING, TAIL, REEL }

## How long "X wins!" stands before the replay starts.
const WAIT := 1.5
const SLOWEST := 0.15
## Stepping off by yourself has no blow to savour.
const SLIP := 0.42
const FLIGHT_SPEED := 0.68
## Thumbs still hammering from the fight do not skip it.
const DEAF := 0.45
const LONGEST := 4.4

## Turned off by films and by anybody who has seen enough.
static var enabled := true

var game: Match
var view: FightCamera
var effects: Effects
var tempo: Tempo
var hud: Control
var sound: Sound
var markers: Node3D

var tape := ReplayTape.new()
var reel := ReplayReel.new()
var state := State.OFF
var moment: ReplayMoment
var shot: ReplayShot
## Rounds of this match that were shown again.
var shown := 0
var cut: ReplayCut
var frozen := false
var ended := false
var _original: Array = []
var _present: Arena

var _wanted := false
var _bombs := ReplayBombs.new()
var _goal := ReplayGoal.new()
var _toys := ReplayToys.new()
var _camera := Camera3D.new()
var _lens := CameraAttributesPractical.new()
var _sign := ReplaySign.new()
var _layer := CanvasLayer.new()
var _begin := 0.0
var _end := 0.0
var _at := 0.0
var _age := 0.0
var _state_age := 0.0
var _last_shown_round := -9
var _next_spark := 0
var _next_event := 0
var cues := ReplayCues.new()
## What has to be put back: [node, transform, visible, interpolation mode].
var _parked: Array[Array] = []
var _bodies: Array[Array] = []
var _skins: Array[Array] = []
var _colours: Array[Array] = []
## The art hanging on each body: [track, [[node, its own track or null, resting place]...]].
var _acts: Array[Array] = []
var _loose: Array[ReplayTape.Track] = []


func _init() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	process_priority = 48
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF


func _ready() -> void:
	add_child(tape)
	add_child(reel)
	add_child(_bombs)
	add_child(_toys)
	add_child(_camera)
	_camera.near = 0.1
	_camera.far = 400.0
	_camera.attributes = _lens
	_lens.dof_blur_far_enabled = true
	_lens.dof_blur_amount = 0.045
	_layer.layer = 6
	add_child(_layer)
	_layer.add_child(_sign)
	Bus.hit.connect(func(target: Fighter, by: Fighter, move: StringName, power: float, point: Vector3, way: Vector3) -> void:
		_note_blow(target, by, move, power, point, way))
	Bus.thrown.connect(func(by: Fighter, target: Node3D, power: float) -> void:
		if target is Fighter:
			_note_blow(target, by, &"throw", power, (target as Fighter).center(), by.forward()))
	Bus.fell_out.connect(func(fighter: Fighter, _by: Fighter) -> void:
		var seat := _seat(fighter)
		tape.note(&"out", [seat])
		reel.gone(seat))
	Bus.swung.connect(func(fighter: Fighter, move: StringName) -> void: tape.note(&"swing", [_seat(fighter), move]))
	Bus.knocked_out.connect(func(fighter: Fighter, _by: Fighter, _seconds: float) -> void: tape.note(&"nap", [_seat(fighter)]))
	Bus.woke.connect(func(fighter: Fighter) -> void: tape.note(&"woke", [_seat(fighter)]))
	Bus.arena_moment.connect(func(id: StringName, point: Vector3, power: float) -> void: tape.note(&"arena", [id, point, power]))

	Bus.mode_moment.connect(func(id: StringName, point: Vector3, power: float) -> void:
		if game and game.mode is Expedition and (id in ReplayCues.BACKING or id in ReplayCues.HAZARDS):
			tape.note(&"foley", [id, point, power])
		if id == &"goal" and game.mode is BallMode:
			var last: Dictionary = game.mode.goals_made[-1]
			tape.note(&"goal", [_seat(last.by), point, last.team, game.mode.ball.linear_velocity.length(), last.own])
			reel.goal(last.team, last.own))


func follow(match_node: Match) -> void:
	game = match_node
	game.replay = self
	game.phase_changed.connect(_on_phase)
	effects.bursts.tape = tape


func _exit_tree() -> void:
	if state != State.OFF:
		close()
	if effects and effects.bursts.tape == tape:
		effects.bursts.tape = null


func _seat(fighter: Fighter) -> int:
	return game.fighters.find(fighter) if game and fighter else -1


func _note_blow(target: Fighter, by: Fighter, move: StringName, power: float, point: Vector3, way: Vector3) -> void:
	tape.note(&"blow", [_seat(target), _seat(by), move, power, point, way])
	reel.blow(_seat(target), _seat(by), move, power, point, way)


func _on_shot(by: Fighter, move: StringName, speed: float) -> void:
	tape.note(&"shot", [_seat(by), move, speed])


# ---- When -------------------------------------------------------------------------------

func _on_phase(phase: Match.Phase) -> void:
	match phase:
		Match.Phase.FIGHT:
			if tape.fighters.is_empty():
				tape.follow(game.fighters)
			tape.start(game.arena)
			reel.new_round()
			_bombs.forget()
			_toys.forget()
			if ToyFx.here:
				ToyFx.here.bursts.tape = tape
			if game.mode is BallMode and game.mode.ball:
				var ball: PawBall = game.mode.ball
				tape.follow_ball(ball)
				if not ball.kicked.is_connected(_on_shot):
					ball.kicked.connect(_on_shot)
			if game.mode is CrownMode:
				var crown := (game.mode as CrownMode).crown
				tape.follow_art(crown._look)
				tape.follow_art(crown._beam)
			for part in game.mode.get_children():
				if part is Bursts:
					part.tape = tape
			_wanted = false
		Match.Phase.ROUND_OVER:
			moment = null
			_wanted = enabled and _is_worth_it()
			reel.settle(moment)
			if moment and moment.move == &"throne":
				# Bobbin just took his bow. Save the whole ending now, before
				# the podium delay can run the punch off the front of the tape.
				# Leave the encore to Y, once is enough during the curtain call.
				reel.finish()
				tape.stop()
				_wanted = false
		Match.Phase.COUNT, Match.Phase.IDLE, Match.Phase.DONE:
			_wanted = false
			reel.finish()
			tape.stop()
		Match.Phase.INTRO:
			_wanted = false
			tape.stop()
			if game.round_number == 1:
				reel.new_match()
				shown = 0
				_last_shown_round = -9


func _is_worth_it() -> bool:
	moment = reel.decisive()
	if moment:
		return true
	if game.mode is BallMode and game.winner:
		moment = ReplayMoment.find_goal(tape, game.winner.team)
		return moment != null
	# Where animals come back, falling is not what decided it.
	if game.fallen.is_empty() or game.mode.returns:
		return false
	moment = ReplayMoment.find(tape, game.fighters.find(game.fallen[-1]), game.arena.focus().position.y)
	if moment == null:
		return false
	if game.winner:
		return true
	return moment.points >= (ReplayMoment.SPECIAL_AGAIN if _last_shown_round == game.round_number - 1 else ReplayMoment.SPECIAL)


func is_wanted() -> bool:
	return _wanted


## The match's clock stands still while this is true.
func is_on() -> bool:
	return state in [State.ENTERING, State.PLAYING, State.LEAVING, State.REEL]


## Run the camera search before the podium parks all the colliders.
func plan_reel() -> void:
	var space := get_world_3d().direct_space_state
	for clip in reel.clips:
		clip.frame(space)


## While the stage is hidden, lend the saved animation the original set
## and the original actors. No score, controller or mode ticks can run.
func play_cut(clip: ReplayCut) -> void:
	if state != State.OFF:
		close()
	_original = [tape, _toys, _bombs, moment, shot]
	cut = clip
	if cut.stage != game.arena:
		_present = game.arena
		game.remove_child(_present)
		game.arena = cut.stage
		game.add_child(game.arena)
		game.move_child(game.arena, 0)
	game.show()
	tape = cut.tape
	_toys = cut.toys
	_bombs = cut.bombs
	moment = cut.moment
	shot = cut.shot
	_begin = cut.begin
	_end = cut.end
	frozen = false
	ended = false
	_enter(State.REEL)
	_open()
	_play(0.0)


func fraction() -> float:
	return clampf((_at - _begin) / maxf(_end - _begin, 0.0001), 0.0, 1.0)


func _return_set() -> void:
	if _present:
		game.remove_child(game.arena)
		game.arena = _present
		game.add_child(_present)
		game.move_child(_present, 0)
		_present = null
	game.hide()
	cut = null
	tape = _original[0]
	_toys = _original[1]
	_bombs = _original[2]
	moment = _original[3]
	shot = _original[4]
	_original.clear()
	frozen = false
	ended = false
	tempo.clear()


## The match has nothing left to do in this round. True if there is something to show first.
func begin() -> bool:
	if not _wanted or state != State.OFF:
		return false
	_wanted = false
	reel.finish()
	tape.stop()
	var window := moment.window(tape)
	_begin = window.x
	_end = window.y
	if moment.team >= 0:
		shot = ReplayShot.at_goal(tape, moment, _begin, _end, (game.mode as BallMode).park.goals[1 - moment.team].global_position)
	else:
		shot = ReplayShot.choose(tape, moment, _begin, _end, game.arena, get_world_3d().direct_space_state)
		_end = shot.last_sight(tape, moment, get_world_3d().direct_space_state)
	_last_shown_round = game.round_number
	shown += 1
	_enter(State.ENTERING)
	_sign.sweep()
	Bus.mode_moment.emit(&"replay", moment.point, 0.8)
	return true


func skip() -> void:
	if state == State.PLAYING and _state_age > DEAF:
		_finish()


## Any button at all.
func _input(event: InputEvent) -> void:
	if state != State.PLAYING or get_tree().paused:
		return
	if (event is InputEventJoypadButton or event is InputEventKey or event is InputEventMouseButton) and event.is_pressed() and not event.is_echo():
		skip()


func _enter(next: State) -> void:
	state = next
	_state_age = 0.0


# ---- Playing ----------------------------------------------------------------------------

func _process(delta: float) -> void:
	if tape.running:
		_bombs.watch(game.mode, tape.now)
		_toys.watch(tape.now)
		reel.advance()
	if state == State.OFF:
		return
	var step := minf(Tempo.real(delta), 0.05)
	_state_age += step
	match state:
		State.ENTERING:
			if _sign.is_covered():
				_open()
				_enter(State.PLAYING)
				_play(0.0)
		State.PLAYING:
			_play(step)
			if _at >= _end or _age > LONGEST:
				_finish()
		State.REEL:
			if frozen or ended:
				# Keep menu input and the wipe moving on the wall clock.
				tempo.held = 0.001
			else:
				_play(step)
				ended = _at >= _end
		State.TAIL:
			_play(step)
		State.LEAVING:
			if _sign.is_covered():
				close()
			else:
				_play(step)


## A won match, or a tour moving on, closes its curtain over the last moments of the picture.
func _finish() -> void:
	if game.winner or game.setup.tour:
		_enter(State.TAIL)
	else:
		_enter(State.LEAVING)
		_sign.sweep()


func _speed(at: float) -> float:
	var from := moment.at
	var slowest := SLOWEST
	if moment.move == &"fall":
		slowest = SLIP
	elif moment.family == &"hit" and moment.power < Tuning.KO_POWER:
		slowest = 0.46
	elif moment.move in [&"crown", &"crown_win", &"cake", &"delivery", &"lift", &"ledge", &"catch", &"guard", &"last_train"]:
		slowest = 0.33
	if moment.move == &"throne":
		var t := at - from
		var entry := lerpf(1., .275, smoothstep(-.174, -.041, t))
		var exit := lerpf(.275, 1.045, smoothstep(.075, .414, t))
		return minf(1.045-.357*(1.-smoothstep(.028,.213,absf(t-2.186))), maxf(entry,exit))
	if at < from:
		return lerpf(1.0, slowest, smoothstep(from - 0.16, from - 0.03, at))
	if moment.team >= 0:
		# At full speed again until it crosses the line.
		var fast := lerpf(SLOWEST, 0.9, smoothstep(from + 0.05, from + 0.3, at))
		return minf(fast, lerpf(0.32, 0.9, smoothstep(0.08, 0.22, absf(at - moment.out_at))))
	# A long way to the edge goes by quicker.
	var flight := clampf((_end - from - 0.4) / 1.4, 0.91 if slowest > 0.31 else FLIGHT_SPEED, 1.5)
	return lerpf(slowest, flight, smoothstep(from + 0.05, from + 0.42, at))


## Two integration steps per saved frame match a 60 Hz viewing.
func frame_times(fps: int) -> PackedFloat64Array:
	var times := PackedFloat64Array([_begin])
	var head := _begin
	while head < _end and times.size() < fps * 12:
		for half in 2:
			head = minf(head + _speed(head) / (2.0 * fps), _end)
		times.append(head)
	return times


## Only the movie writer advances a frozen reel.
func print_frame(stamp: float) -> void:
	if cut and frozen:
		_play(0.0, stamp)


## Continue from the selected pose after a save or a cancellation.
func return_to(clip: ReplayCut, stamp: float, paused: bool, done: bool) -> void:
	cues.record = func(_note: ReplayCues.Note) -> void: pass
	play_cut(clip)
	frozen = true
	var to := clampf(stamp, _begin, _end)
	# Rebuild the last half-second of smoke and paw ribbons. Events
	# before that can still affect which stars ought to be circling.
	var start := maxf(_begin, to - 0.56)
	while _next_spark < tape.sparks.size() and tape.sparks[_next_spark][0] < start:
		_next_spark += 1
	while _next_event < tape.events.size() and tape.events[_next_event][0] < start:
		var event := tape.events[_next_event]
		_next_event += 1
		if event[1] in [&"nap", &"woke"]:
			_replay_event(event[1], event[2])
	print_frame(start)
	while _at < to:
		print_frame(minf(to, _at + 0.04))
	cues.record = Callable()
	frozen = paused
	ended = done


func _play(step: float, stamp := -1.0) -> void:
	# Coming back from the pause screen wakes the physics up.
	PhysicsServer3D.set_active(false)
	var speed := _speed(_at) if _at < _end else 0.05
	tempo.held = speed
	var before := _at
	_at = clampf(stamp, _begin, _end) if stamp >= 0.0 else minf(_at + step * speed, _end)
	var elapsed := maxf(_at - before, 0.0)
	_age += step
	for seat in game.fighters.size():
		tape.show_animal(seat, _at)
	_act()
	_toys.show_at(_at)
	if moment.team >= 0:
		_goal.show_at(_at, elapsed, tape)
	if cut:
		effects.on_tape(elapsed)
	_strike_up()
	var share := fraction()
	if state == State.PLAYING:
		_sign.progress = share
	_camera.global_transform = shot.view_at(_at, share)
	_bombs.show_at(_at, _camera.global_position)
	# Lean in for the blow, open up again for the flight.
	var near := smoothstep(moment.at - 0.5, moment.at, _at) * (1.0 - smoothstep(moment.at + 0.1, moment.at + 0.7, _at))
	var field := (52.0 if moment.team >= 0 else ReplayShot.FOV) - 7.0 * near
	if moment.move == &"last_train":
		field = 46.0 + 3.5 * smoothstep(moment.at - .17, moment.at + .85, _at)
	if shot.wide:
		field = shot.wide
	if moment.move == &"tick":
		# Room for both feet and the clock jumping to a new owner.
		field = 54.0 + 3.0 * near
	# A pass opens with two players on opposite sides of the bridge.
	# Preserve the horizontal angle on narrow windows and tablet screens.
	var aspect := get_viewport().get_visible_rect().size.aspect()
	if aspect < 1.5 and (shot.wide > 0. or moment.move in [&"catch", &"last_train"] or moment.team >= 0):
		field = rad_to_deg(atan(tan(deg_to_rad(field) * 0.5) * minf(1.7, 1.5 / maxf(0.1, aspect)))) * 2.0
	_camera.fov = field
	var focus := shot.focus_at(_at)
	if moment.family == &"broadside":
		# The far end of a volley is just as important as the gunner.
		focus = maxf(focus, _camera.global_position.distance_to(moment.point)+1.75)
	_lens.dof_blur_far_distance = focus + 3.0
	_lens.dof_blur_far_transition = 9.0


func _act() -> void:
	for act in _acts:
		var track: ReplayTape.Track = act[0]
		var body := track.node
		var on := track.seen_at(_at)
		if body.visible != on:
			body.visible = on
		if not on:
			continue
		var place := body.global_transform.affine_inverse() * track.spot_at(_at)
		for part: Array in act[1]:
			var own: ReplayTape.Track = part[1]
			(part[0] as Node3D).transform = place * (own.spot_at(_at) if own else part[2] as Transform3D)
			if own:
				part[0].visible = own.seen_at(_at)
	for track in _loose:
		track.node.transform = track.spot_at(_at)
		track.node.visible = track.seen_at(_at)
	for paint in tape.paints:
		if is_instance_valid(paint.mesh):
			paint.mesh.set_instance_shader_parameter(paint.name, paint.value_at(_at))


## Sparks, dust, trails and dizzy stars, each at its moment.
func _strike_up() -> void:
	while _next_spark < tape.sparks.size() and tape.sparks[_next_spark][0] <= _at:
		var spark: Array = tape.sparks[_next_spark][1]
		_next_spark += 1
		_project_spark(spark)
	while _next_event < tape.events.size() and tape.events[_next_event][0] <= _at:
		var event := tape.events[_next_event]
		_next_event += 1
		_replay_event(event[1], event[2])
	cues.advance(_at, sound)


## The lens is much closer than either player's camera. A normal trail of
## dust can hide a whole animal for half the replay. Let the pose read
## through the wake and keep the impact flashes sharp but short.
func _project_spark(spark: Array) -> void:
	var shade: Color = spark[1]
	var seconds: float = spark[4]
	var shape: Dictionary = spark[5]
	match spark[0]:
		Bursts.Kind.PUFF:
			shade.a *= 0.26
			shape = shape.duplicate()
			shape.size = shape.get("size", 0.3) * 0.70
		Bursts.Kind.FLASH:
			shade.a *= 0.69
			seconds *= 0.78
		Bursts.Kind.RING:
			shade.a *= 0.72
	effects.bursts.one(spark[0], shade, spark[2], spark[3], seconds, shape, spark[6])


func _replay_event(name: StringName, about: Array) -> void:
	if name not in [&"swing", &"nap", &"woke", &"out"] or about[0] < 0:
		return
	var fighter := game.fighters[about[0]]
	match name:
		&"swing":
			effects._on_swung(fighter, about[1])
		&"nap":
			effects._on_knocked_out(fighter, null, 1.0)
		&"woke", &"out":
			effects._forget(fighter)


# ---- Parking the live match --------------------------------------------------------------

func _open() -> void:
	_at = _begin
	_age = 0.0
	cues.plan(moment, tape, _begin)
	PhysicsServer3D.set_active(false)
	# Taken out of the tree's clock but left in the physics world, so nothing in it changes.
	for part in game.get_children():
		for body: CollisionObject3D in part.find_children("*", "CollisionObject3D", true, false):
			_bodies.append([body, body.disable_mode])
			body.disable_mode = CollisionObject3D.DISABLE_MODE_KEEP_ACTIVE
	for part in [game.arena, game.mode] + game.fighters:
		_bodies.append([part, part.process_mode])
		part.process_mode = Node.PROCESS_MODE_DISABLED
	for shower: GPUParticles3D in game.arena.find_children("*", "GPUParticles3D", true, false):
		_bodies.append([shower, shower.process_mode])
		shower.process_mode = Node.PROCESS_MODE_PAUSABLE
	# The live split peeks through the boss to keep both players visible.
	# Those chest positions belong to the end of the fight.
	if game.arena is BossArena:
		(game.arena as BossArena).boss.rig.see_through([])
	if moment.team >= 0:
		_goal.open(game.mode, moment)
		_bodies.append([_goal.park.look, _goal.park.look.process_mode])
		_goal.park.look.process_mode = Node.PROCESS_MODE_PAUSABLE
	tape.park_faces()
	for fighter in game.fighters:
		var skin := fighter.skin
		_skins.append([skin, skin.global_transform, skin.visible, skin.process_mode])
		skin.process_mode = Node.PROCESS_MODE_PAUSABLE
	_cast_parts()
	if cut:
		_bodies.append([effects, effects.process_mode])
		effects.process_mode = Node.PROCESS_MODE_DISABLED
	effects.clear()
	effects.bursts.wipe()
	effects.bursts.tape = null
	_next_spark = tape.sparks.size()
	for index in tape.sparks.size():
		if tape.sparks[index][0] >= _begin:
			_next_spark = index
			break
	_next_event = 0
	# Whoever was already asleep has stars from the start.
	var asleep := {}
	while _next_event < tape.events.size() and tape.events[_next_event][0] < _begin:
		var event := tape.events[_next_event]
		_next_event += 1
		if event[1] == &"nap":
			asleep[event[2][0]] = true
		elif event[1] in [&"woke", &"out"]:
			asleep.erase(event[2][0])
	if hud:
		hud.hide()
	if markers:
		markers.hide()
	_sign.show_badge(cut == null)
	_camera.make_current()
	for seat in game.fighters.size():
		tape.show_animal(seat, _at)
		game.fighters[seat].skin.settle()
	for seat: int in asleep:
		_replay_event(&"nap", [seat])


func _cast_parts() -> void:
	for paint in tape.paints:
		if is_instance_valid(paint.mesh):
			_colours.append([paint.mesh, paint.name, paint.mesh.get_instance_shader_parameter(paint.name)])
	var own := {}
	for track in tape.tracks:
		if is_instance_valid(track.node):
			own[track.node] = track
	for track in tape.tracks:
		var node := track.node
		if not is_instance_valid(node):
			continue
		if not track.is_body:
			# What hangs on a body moves with it, below.
			if node.top_level or not node.get_parent() is PhysicsBody3D or not own.has(node.get_parent()):
				_park(node)
				_loose.append(track)
			continue
		_parked.append([node, node.transform, node.visible, node.physics_interpolation_mode, true])
		var parts: Array[Array] = []
		for child in node.get_children():
			if child is Node3D and not child.top_level and not child is CollisionObject3D and not child is CollisionShape3D and not child is Joint3D:
				_park(child)
				parts.append([child, own.get(child), child.transform])
		_acts.append([track, parts])


func _park(node: Node3D) -> void:
	_parked.append([node, node.transform, node.visible, node.physics_interpolation_mode, false])
	node.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF


## Everything back exactly as it was, and the fight's own camera.
func close() -> void:
	if state == State.OFF:
		return
	var was_open := not _bodies.is_empty()
	_enter(State.OFF)
	tempo.held = -1.0
	_sign.show_badge(false)
	_bombs.clear()
	_toys.clear()
	_goal.close()
	if not was_open:
		return
	for entry in _parked:
		var node: Node3D = entry[0]
		if not is_instance_valid(node):
			continue
		node.visible = entry[2]
		if not entry[4]:
			node.transform = entry[1]
			node.physics_interpolation_mode = entry[3]
			node.reset_physics_interpolation()
	for paint in _colours:
		if is_instance_valid(paint[0]):
			paint[0].set_instance_shader_parameter(paint[1], paint[2])
	_colours.clear()
	tape.resume_faces()
	for entry in _skins:
		var skin: AnimalSkin = entry[0]
		if is_instance_valid(skin):
			skin.global_transform = entry[1]
			skin.visible = entry[2]
			skin.process_mode = entry[3]
			skin.settle()
	for index in range(_bodies.size() - 1, -1, -1):
		var node: Node = _bodies[index][0]
		if is_instance_valid(node):
			if node is CollisionObject3D:
				(node as CollisionObject3D).disable_mode = _bodies[index][1]
			else:
				node.process_mode = _bodies[index][1]
	_parked.clear()
	_bodies.clear()
	if game.arena is BossArena:
		var boss := (game.arena as BossArena).boss
		boss.rig.see_through(boss.crowd())
	_skins.clear()
	_acts.clear()
	_loose.clear()
	PhysicsServer3D.set_active(not get_tree().paused)
	effects.clear()
	effects.bursts.wipe()
	if cut:
		_return_set()
		effects.bursts.tape = tape
		return
	effects.bursts.tape = tape
	if hud:
		hud.show()
	if markers:
		markers.show()
	if view and is_instance_valid(view) and view.is_inside_tree():
		view.cut()
		view.make_current()
