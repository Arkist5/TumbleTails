class_name SplitView
extends Node
## Two people on a big map. Close together they share one picture. When they part it slides open down the
## middle and each gets a camera that follows only them, and it slides shut again when they meet.

## The shared camera would have to stand this far back: time to split. And this near: together again.
const PARTS := 25.0
const MEETS := 19.5
const SLIDE := 0.55
const WAITS := 0.5
## How close a camera for one person stands, and how far back bots may push it.
const NEAREST := 16.0
const FURTHEST := 19.5
## Half a screen shows less to the sides, so a camera that follows stands this much further back.
const ROOMIER := 1.12

var game: Match
var view: FightCamera
var replay: Replay
## Each has a FollowCamera. They never share, only while the fight is introduced and decided.
var always := false
## 0 shared camera, 1 personal camera(s).
var amount := 0.0

var _panes: Array[Pane] = []
var _ports: Array[SubViewport] = []
var _brains: Array[FightCamera] = []
var _pictures: Array[TextureRect] = []
var _layer := CanvasLayer.new()
var _line := Control.new()
var _apart := false
var _since := 9.0
var _diverge := 0.0
var _solo := -1


static func is_wanted(in_game: Match) -> bool:
	return in_game.setup.people.size() == 2 and (in_game.mode.roams or FollowCamera.is_wanted(in_game.setup))


func _init(match_node: Match, shared: FightCamera) -> void:
	game = match_node
	view = shared
	always = FollowCamera.is_wanted(game.setup)
	process_priority = 55
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_to_group(&"quality")


func _ready() -> void:
	_layer.layer = 1
	add_child(_layer)
	for index in 2:
		var port := SubViewport.new()
		port.render_target_update_mode = SubViewport.UPDATE_DISABLED
		port.handle_input_locally = false
		port.audio_listener_enable_3d = false
		add_child(port)
		var brain := FollowCamera.new() if always else FightCamera.new()
		brain.game = game
		brain.tempo = view.tempo
		brain.nearest = NEAREST
		brain.furthest = FURTHEST
		if brain is FollowCamera:
			brain.whom = game.fighters[index]
			brain.roomier = ROOMIER
			game.eyes[index] = brain
		port.add_child(brain)
		var eye := Camera3D.new()
		eye.fov = FightCamera.FOV
		eye.near = 0.2
		eye.far = 400.0
		eye.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		port.add_child(eye)
		eye.make_current()
		var picture := TextureRect.new()
		picture.texture = port.get_texture()
		picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		picture.stretch_mode = TextureRect.STRETCH_SCALE
		picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_layer.add_child(picture)
		var pane := Pane.new()
		pane.camera = eye
		pane.share = Rect2(0.5 * index, 0, 0.5, 1)
		_ports.append(port)
		_brains.append(brain)
		_pictures.append(picture)
		_panes.append(pane)
	_line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_line.set_anchors_preset(Control.PRESET_FULL_RECT)
	_line.draw.connect(func() -> void:
		var wide := 14.0 * smoothstep(0.0, 1.0, amount)
		_line.draw_rect(Rect2(_line.size.x * 0.5 - wide * 0.5, 0, wide, _line.size.y), Look.INK))
	_layer.add_child(_line)
	_layer.hide()
	get_window().size_changed.connect(_measure)
	_measure()
	_seat(0, 1)


func _exit_tree() -> void:
	Pane.now = []
	get_tree().root.disable_3d = false


func _measure() -> void:
	var big := get_window().size
	for index in 2:
		_ports[index].size = big if index == _solo else Vector2i(ceili(big.x * 0.5), big.y)
	set_quality(0)


## As sharp and as smooth as the picture they take the place of.
func set_quality(_level: int) -> void:
	var root := get_tree().root
	for port in _ports:
		port.msaa_3d = root.msaa_3d
		port.screen_space_aa = root.screen_space_aa
		port.scaling_3d_mode = root.scaling_3d_mode
		port.scaling_3d_scale = root.scaling_3d_scale
		port.fsr_sharpness = root.fsr_sharpness
		port.positional_shadow_atlas_size = root.positional_shadow_atlas_size
		RenderingServer.viewport_set_measure_render_time(port.get_viewport_rid(), Settings.values.auto)


## Who is on the left, who on the right.
func _seat(left: int, right: int) -> void:
	for index in 2:
		var seat: int = [left, right][index]
		_panes[index].seat = seat
		_brains[index].whom = game.fighters[seat]
		_brains[index].cut()


func is_split() -> bool:
	return amount > 0.0 and _solo < 0


## Only after someone explicitly gives up a seat. Keep the remaining
## player's heading, controls and score, even when that is Player 2.
func _give_screen_to(seat: int) -> void:
	_show(false)
	_solo = seat
	_line.hide()
	_pictures[1 - seat].hide()
	_brains[1 - seat].set_process(false)
	if not always:
		# The wide camera can now follow the only human on its own.
		_brains[seat].set_process(false)
		amount = 0.0
		set_process(false)
		return
	game.eyes.erase(1 - seat)
	(_brains[seat] as FollowCamera).roomier = 1.0
	_panes[seat].share = Rect2(0, 0, 1, 1)
	_measure()


func _is_shared_moment() -> bool:
	return game.mode and game.mode.closing or game.phase == Match.Phase.IDLE or game.phase == Match.Phase.INTRO or game.is_over() or game.entrance.is_sweeping() or replay and replay.is_on()


func _process(delta: float) -> void:
	if _solo < 0 and game.fighters[0].is_bot != game.fighters[1].is_bot:
		_give_screen_to(1 if game.fighters[0].is_bot else 0)
		if not always:
			return
	var step := minf(Tempo.real(delta), 0.05) if not get_tree().paused else 0.0
	_since += step
	var was := _apart
	if _is_shared_moment():
		_apart = false
		_since = 9.0
	elif always:
		_apart = true
	elif _since > WAITS:
		if game.mode is Expedition:
			_together(step)
		else:
			_apart = view.apart > (MEETS if _apart else PARTS)
	if _apart != was:
		_since = 0.0
	if _apart and amount == 0.0:
		var first := _x(0) <= _x(1) or always
		_seat(0 if first else 1, 1 if first else 0)
	amount = move_toward(amount, 1.0 if _apart else 0.0, step / SLIDE)
	if not _apart and amount > 0.0:
		var crossed := _x(_panes[0].seat) > _x(_panes[1].seat)
		# A return to a checkpoint can swap sides instantly. Let the two
		# crops follow their own riders as they settle into the wide shot.
		if (_solo < 0 and crossed and not game.mode is Expedition) or (replay and replay.is_on()) or game.mode and game.mode.closing:
			amount = 0.0
	_show(amount > 0.0)
	if amount > 0.0:
		_slide()


## A checkpoint can be on the far side of a roof. Don't let the place
## an animal will come back in two seconds split up the people still
## here. Let the wide camera settle on both before parting the picture.
func _together(step: float) -> void:
	if not game.waiting.is_empty():
		_diverge = 0.0
		return
	if _apart:
		_apart = view.apart > MEETS + 1.8
	elif view.apart > PARTS and absf(_x(0) - _x(1)) > 11.0:
		_diverge += step
		if _diverge >= .16:
			_apart = true
			_diverge = 0.0
	else:
		_diverge = 0.0


func _x(seat: int) -> float:
	return view.held(game.fighters[seat]).x


func _show(yes: bool) -> void:
	if _layer.visible == yes:
		return
	_layer.visible = yes
	get_tree().root.disable_3d = yes
	if yes:
		Pane.now = [_panes[_solo]] as Array[Pane] if _solo >= 0 else _panes
	else:
		Pane.now = []
	for index in 2:
		var active := yes and (_solo < 0 or _solo == index)
		_ports[index].render_target_update_mode = SubViewport.UPDATE_ALWAYS if active else SubViewport.UPDATE_DISABLED


## Half open, each side shows its half of the shared picture. From there each glides over to its own person.
func _slide() -> void:
	var t := smoothstep(0.0, 1.0, amount)
	var big := Vector2(get_window().size)
	for index in 2:
		if _solo >= 0 and _solo != index:
			continue
		var part := _panes[index].area(_line.size)
		_pictures[index].position = part.position
		_pictures[index].size = part.size
		var eye := _panes[index].camera
		eye.global_transform = view.global_transform.interpolate_with(_brains[index].global_transform, t)
		if _solo >= 0:
			eye.set_perspective(lerpf(view.fov, _brains[index].fov, t), 0.2, 400.0)
		elif t == 1.0:
			# Consumers such as the rider's hands and fur use this eye's field of view.
			eye.set_perspective(_brains[index].fov, 0.2, 400.0)
		else:
			var high := 2.0 * 0.2 * tan(deg_to_rad(lerpf(view.fov, _brains[index].fov, t)) * 0.5)
			var quarter := high * big.x / maxf(big.y, 1.0) * 0.25
			var crop := 1.0 - t
			if not always and game.mode is Expedition:
				# A little overlap at the shared edge keeps the middle
				# visible while the two pictures sweep together.
				var gap := _x(_panes[1].seat) - _x(_panes[0].seat)
				crop *= 1.0 - .35 * sin(t * PI) * (1.0 - smoothstep(4.,14.,gap))
			eye.set_frustum(high, Vector2((-quarter if index == 0 else quarter) * crop, 0), 0.2, 400.0)
	_line.queue_redraw()
