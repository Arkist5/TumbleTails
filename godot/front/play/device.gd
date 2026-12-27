class_name Device
extends RefCounted
## One gamepad or one half of the keyboard. It turns raw events into the game's buttons.

enum Kind { PAD, KEYS }

const STICK_DEAD := 0.19
const TRIGGER := 0.38
const TRIGGER_UP := 0.30
const PAD_BUTTONS := {
	JOY_BUTTON_Y: &"jump", JOY_BUTTON_X: &"punch", JOY_BUTTON_A: &"kick", JOY_BUTTON_B: &"headbutt",
	JOY_BUTTON_RIGHT_SHOULDER: &"guard", JOY_BUTTON_LEFT_STICK: &"run",
	JOY_BUTTON_DPAD_LEFT: &"emote1", JOY_BUTTON_DPAD_RIGHT: &"emote2",
	JOY_BUTTON_DPAD_UP: &"emote3", JOY_BUTTON_DPAD_DOWN: &"emote4",
}
const PAD_MENU := {
	JOY_BUTTON_A: &"ok", JOY_BUTTON_B: &"back", JOY_BUTTON_X: &"alt", JOY_BUTTON_Y: &"more", JOY_BUTTON_START: &"pause",
	JOY_BUTTON_DPAD_LEFT: &"left", JOY_BUTTON_DPAD_RIGHT: &"right", JOY_BUTTON_DPAD_UP: &"up", JOY_BUTTON_DPAD_DOWN: &"down",
	JOY_BUTTON_LEFT_SHOULDER: &"prev", JOY_BUTTON_RIGHT_SHOULDER: &"next",
	JOY_BUTTON_BACK: &"view",
}
const KEYS: Array[Dictionary] = [
	{
		KEY_A: &"left", KEY_D: &"right", KEY_W: &"up", KEY_S: &"down", KEY_SPACE: &"jump", KEY_F: &"punch", KEY_G: &"kick",
		KEY_H: &"headbutt", KEY_E: &"grab", KEY_X: &"guard", KEY_SHIFT: &"run", KEY_1: &"emote1", KEY_2: &"emote2", KEY_3: &"emote3", KEY_4: &"emote4",
		KEY_Q: &"look_left", KEY_R: &"look_right",
	},
	{
		KEY_LEFT: &"left", KEY_RIGHT: &"right", KEY_UP: &"up", KEY_DOWN: &"down", KEY_I: &"jump", KEY_J: &"punch", KEY_K: &"kick",
		KEY_L: &"headbutt", KEY_O: &"grab", KEY_B: &"guard", KEY_SHIFT: &"run", KEY_7: &"emote1", KEY_8: &"emote2", KEY_9: &"emote3", KEY_0: &"emote4",
		KEY_U: &"look_left", KEY_P: &"look_right",
	},
]
const KEYS_MENU := {
	&"jump": &"ok", &"headbutt": &"back", &"grab": &"more", &"punch": &"alt",
	&"look_left": &"prev", &"look_right": &"next",
}

var kind := Kind.PAD
var index := 0
var stick := Vector2.ZERO
## The right stick: turns the camera where a person has one of their own.
var look := Vector2.ZERO
## The right stick was pressed in: look where the animal looks.
var recentre := false
var connected := true

var _state: Dictionary[StringName, bool] = {}
# Presses and releases since the last tick, in order, so a tap shorter than a tick still counts.
var _queue: Dictionary[StringName, Array] = {}
# Buttons that were down when a menu closed: they wait for a release before they count.
var _stale: Dictionary[StringName, bool] = {}
var _raw: Dictionary[StringName, bool] = {}
var _left := Vector2.ZERO
var _triggers := {&"run": false, &"grab": false}


func _init(what: Kind, which: int) -> void:
	kind = what
	index = which


func is_pad() -> bool:
	return kind == Kind.PAD


func label() -> String:
	return "Controller" if is_pad() else ("Keyboard, left side" if index == 0 else "Keyboard, right side")


## What to call a button on screen, for prompts.
func cap(button: StringName) -> String:
	if button == &"prev":
		return "LB" if is_pad() else ("Q" if index == 0 else "U")
	if button == &"next":
		return "RB" if is_pad() else ("R" if index == 0 else "P")
	if button == &"view":
		return "View" if is_pad() else "C"
	if button == &"alt":
		button = &"punch"
	if is_pad():
		return {&"jump": "Y", &"punch": "X", &"kick": "A", &"headbutt": "B", &"grab": "RT", &"guard": "RB", &"run": "LT", &"look": "R stick", &"ok": "A", &"back": "B", &"more": "Y", &"pause": "Menu"}.get(button, "?")
	var caps: Array = [
		{&"jump": "Space", &"punch": "F", &"kick": "G", &"headbutt": "H", &"grab": "E", &"guard": "X", &"look": "Q  R", &"run": "Shift", &"ok": "Space", &"back": "Esc", &"more": "E", &"pause": "Esc"},
		{&"jump": "I", &"punch": "J", &"kick": "K", &"headbutt": "L", &"grab": "O", &"guard": "B", &"look": "U  P", &"run": "Shift", &"ok": "I", &"back": "L", &"more": "O", &"pause": "Esc"},
	]
	return caps[index].get(button, "?")


func button(event: InputEventJoypadButton) -> void:
	if event.button_index == JOY_BUTTON_RIGHT_STICK and event.pressed:
		recentre = true
	if PAD_BUTTONS.has(event.button_index):
		var name: StringName = PAD_BUTTONS[event.button_index]
		if name == &"run":
			_triggers[&"stick"] = event.pressed
			set_button(&"run", event.pressed or _triggers[&"run"])
		else:
			set_button(name, event.pressed)


func motion(event: InputEventJoypadMotion) -> void:
	match event.axis:
		JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y:
			# One circular dead zone for travel. Two independent dead zones
			# turn shallow diagonals into cardinal directions and slow a run.
			_left[event.axis - JOY_AXIS_LEFT_X] = event.axis_value
			stick = _left.normalized() * _dead(minf(1.0, _left.length()))
		JOY_AXIS_RIGHT_X:
			look.x = _dead(event.axis_value)
		JOY_AXIS_RIGHT_Y:
			look.y = _dead(event.axis_value)
		JOY_AXIS_TRIGGER_LEFT:
			_triggers[&"run"] = event.axis_value > (TRIGGER_UP if _triggers[&"run"] else TRIGGER)
			set_button(&"run", _triggers[&"run"] or _triggers.get(&"stick", false))
		JOY_AXIS_TRIGGER_RIGHT:
			# Analog chatter around the press point should never drop a carry.
			_triggers[&"grab"] = event.axis_value > (TRIGGER_UP if _triggers[&"grab"] else TRIGGER)
			set_button(&"grab", _triggers[&"grab"])


func key(name: StringName, pressed: bool) -> void:
	set_button(name, pressed)
	stick = Vector2(
		float(_raw.get(&"right", false)) - float(_raw.get(&"left", false)),
		float(_raw.get(&"down", false)) - float(_raw.get(&"up", false)))
	look = Vector2(float(_raw.get(&"look_right", false)) - float(_raw.get(&"look_left", false)), 0)


func set_button(name: StringName, pressed: bool) -> void:
	if _raw.get(name, false) == pressed:
		return
	_raw[name] = pressed
	if not pressed and _stale.has(name):
		_stale.erase(name)
		return
	if _stale.has(name):
		return
	var line: Array = _queue.get_or_add(name, [])
	# A burst can cross a long frame. Keep the first taps and the actual
	# final state even when there is no room for another complete tap.
	if line.size() >= 6:
		line.pop_back()
		if line.back() == pressed:
			return
	line.append(pressed)


## Moves on by one physics tick. Each button makes at most one change per tick.
func tick() -> void:
	for name: StringName in _queue:
		var line: Array = _queue[name]
		if not line.is_empty():
			_state[name] = line.pop_front()


func held(name: StringName) -> bool:
	return _state.get(name, false)


func dpad_down() -> bool:
	return _raw.get(&"emote1", false) or _raw.get(&"emote2", false) or _raw.get(&"emote3", false) or _raw.get(&"emote4", false)


## Menu presses must not fire in the game. When returning to the very
## same fight, keep a grab that never let go through the pause.
func settle(resuming := false) -> void:
	var carried: bool = resuming and held(&"grab") and _raw.get(&"grab", false) and not _queue.get(&"grab", []).has(false)
	_queue.clear()
	_state.clear()
	recentre = false
	for name: StringName in _raw:
		if carried and name == &"grab":
			_state[name] = true
		elif _raw[name]:
			_stale[name] = true


func release_all() -> void:
	_raw.clear()
	_queue.clear()
	_state.clear()
	_stale.clear()
	_triggers = {&"run": false, &"grab": false}
	_left = Vector2.ZERO
	stick = Vector2.ZERO
	look = Vector2.ZERO
	recentre = false


static func _dead(value: float) -> float:
	return signf(value) * maxf(0.0, (absf(value) - STICK_DEAD) / (1.0 - STICK_DEAD))
