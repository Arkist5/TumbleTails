extends Node3D
## Every move on the plain body. Left and right change the move, up and down the animal (for its own dance),
## space replays, S slows time, 1-3 pick the front, side and game camera, drag to look around.

const SPOTS := [[0.0, 6.0, 5.2, 30.0], [90.0, 6.0, 5.2, 30.0], [31.0, 42.0, 9.0, 26.0]]

var _stage := MotionStage.new()
var _eye := Camera3D.new()
var _label := Label.new()
var _names := MotionScenes.names()
var _pick := 0
var _animal := 0
var _spot := SPOTS[2].duplicate()
var _slow := false
var _owed := 0.0


func _ready() -> void:
	add_child(_stage)
	add_child(_eye)
	add_child(_label)
	_label.position = Vector2(24, 18)
	_label.add_theme_font_size_override("font_size", 28)
	for arg in OS.get_cmdline_user_args():
		if _names.has(arg):
			_pick = _names.find(arg)
	_play()


func _play() -> void:
	_stage.begin(_names[_pick], _animal)
	_label.text = "%s   %s%s" % [_names[_pick].replace("_", " "), Roster.ANIMALS[_animal].name, "   slow" if _slow else ""]


func _process(delta: float) -> void:
	_owed += delta * (0.2 if _slow else 1.0)
	while _owed > MotionStage.TICK:
		_owed -= MotionStage.TICK
		_stage.step()
	if _stage.ticks > 600:
		_play()
	_stage.actor.show_pose()
	var middle := _stage.actor.global_position + Vector3.UP * 0.8
	var turn := Basis(Vector3.UP, deg_to_rad(_spot[0])) * Basis(Vector3.RIGHT, -deg_to_rad(_spot[1]))
	_eye.position = middle + turn * Vector3(0, 0, _spot[2])
	_eye.fov = _spot[3]
	_eye.look_at(middle)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_LEFT:
		_spot[0] -= event.relative.x * 0.4
		_spot[1] = clampf(_spot[1] + event.relative.y * 0.3, -5.0, 85.0)
	if not (event is InputEventKey and event.pressed):
		return
	match event.keycode:
		KEY_RIGHT: _pick = (_pick + 1) % _names.size()
		KEY_LEFT: _pick = posmod(_pick - 1, _names.size())
		KEY_UP: _animal = (_animal + 1) % Roster.ANIMALS.size()
		KEY_DOWN: _animal = posmod(_animal - 1, Roster.ANIMALS.size())
		KEY_S: _slow = not _slow
		KEY_1, KEY_2, KEY_3:
			_spot = SPOTS[event.keycode - KEY_1].duplicate()
			return
		KEY_SPACE: pass
		_: return
	_play()
