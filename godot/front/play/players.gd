class_name Players
extends Node
## Who is holding what. Finds devices, seats up to two people on them, reports menu presses,
## and fills each person's Intent every physics tick.

## action: up down left right ok back alt more prev next pause guard view
signal menu(action: StringName, device: Device)
signal lost(seat: int)
signal found(seat: int)
## The mouse moved or clicked, so focus rings can step back.
signal pointed

const REPEAT_FIRST := 0.36
const REPEAT_NEXT := 0.13
const NAV := 0.6

var pads: Dictionary[int, Device] = {}
var halves: Array[Device] = [Device.new(Device.Kind.KEYS, 0), Device.new(Device.Kind.KEYS, 1)]
var seats: Array[Device] = [null, null]
## A mouse can come back after a controller press. Keep the controller
## assigned to its person while the pointer is in use.
var pointer_active := false
## The device used last, for showing the right button pictures.
var latest: Device = halves[0]:
	set(device):
		latest = device
		pointer_active = false

# Direction each device is holding in a menu, and when it repeats.
var _holding: Dictionary[Device, Array] = {}
var _names: Dictionary[Array, Array] = {}
# Whose menu direction each key is holding down. Somebody may join or leave before it comes up again.
var _steers: Dictionary[Key, Device] = {}
var _quiet := 0.0


func _init() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	process_physics_priority = -100


func _ready() -> void:
	Input.joy_connection_changed.connect(_on_connection)
	for id in Input.get_connected_joypads():
		_pad(id)


func count() -> int:
	return seats.filter(func(device: Device) -> bool: return device != null).size()


func seat_of(device: Device) -> int:
	return seats.find(device)


func sit(seat: int, device: Device) -> void:
	seats[seat] = device


func stand_all() -> void:
	seats = [null, null]


## A held run towards a rival must not also scroll the next menu.
func steering() -> bool:
	return not _holding.is_empty()


## Ignore confirm presses for a moment after a screen appears by itself.
func quiet(seconds: float) -> void:
	_quiet = seconds


## The buttons that closed a menu must not also kick in the fight.
func settle(resuming := false) -> void:
	for device in _all():
		device.settle(resuming)


func fill(intent: Intent, seat: int, yaw: float) -> void:
	var device := seats[seat]
	if device == null or not device.connected:
		clear(intent)
		return
	device.tick()
	var stick := device.stick.limit_length()
	intent.move = Vector2(stick.x * cos(yaw) + stick.y * sin(yaw), stick.y * cos(yaw) - stick.x * sin(yaw))
	intent.run = device.held(&"run")
	intent.jump = device.held(&"jump")
	intent.punch = device.held(&"punch")
	intent.kick = device.held(&"kick")
	intent.headbutt = device.held(&"headbutt")
	intent.grab = device.held(&"grab")
	intent.guard = device.held(&"guard")
	intent.emote = 0
	for emote in range(1, 5):
		if device.held(StringName("emote%d" % emote)):
			intent.emote = emote
			break


static func clear(intent: Intent) -> void:
	intent.move = Vector2.ZERO
	for button in [&"run", &"jump", &"punch", &"kick", &"headbutt", &"grab", &"guard"]:
		intent.set(button, false)
	intent.emote = 0


func buzz(seat: int, weak: float, strong: float, seconds: float) -> void:
	var level: int = Settings.values.rumble
	if level == 0 or seat < 0 or seat >= seats.size() or seats[seat] == null or not seats[seat].is_pad():
		return
	var scale := 0.5 if level == 1 else 1.0
	Input.start_joy_vibration(seats[seat].index, clampf(weak * scale, 0.0, 1.0), clampf(strong * scale, 0.0, 1.0), seconds)


func _process(delta: float) -> void:
	var step := Tempo.real(delta)
	_quiet = maxf(0.0, _quiet - step)
	for device: Device in _holding.keys():
		var hold: Array = _holding[device]
		hold[1] -= step
		if hold[1] <= 0.0:
			hold[1] = REPEAT_NEXT
			menu.emit(hold[0], device)


func _input(event: InputEvent) -> void:
	if event is InputEventJoypadButton:
		var pad := _pad(event.device)
		pad.button(event)
		var action: StringName = Device.PAD_MENU.get(event.button_index, &"")
		if event.pressed and not _is_echo_of_twin(event):
			latest = pad
			if action:
				_press(action, pad)
		elif action and _holding.has(pad) and _holding[pad][0] == action:
			_holding.erase(pad)
	elif event is InputEventJoypadMotion:
		var pad := _pad(event.device)
		pad.motion(event)
		if event.axis <= JOY_AXIS_LEFT_Y:
			_stick_menu(pad)
	elif event is InputEventKey:
		_key(event)
	elif event is InputEventMouseMotion and event.relative.length() > 2.0 or event is InputEventMouseButton:
		pointer_active = true
		pointed.emit()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		for device in _all():
			device.release_all()
		_holding.clear()


func _key(event: InputEventKey) -> void:
	if event.echo:
		return
	var code := event.physical_keycode if event.physical_keycode else event.keycode
	var half := -1
	if code == KEY_SHIFT:
		half = 1 if event.location == KEY_LOCATION_RIGHT else 0
	else:
		for side in 2:
			if Device.KEYS[side].has(code):
				half = side
	if half >= 0:
		var button: StringName = Device.KEYS[half][code]
		halves[half].key(button, event.pressed)
		var action: StringName = Device.KEYS_MENU.get(button, button)
		# Alone on a keyboard, either half steers the menus.
		var who := halves[half]
		if seat_of(who) < 0 and seat_of(halves[1 - half]) >= 0 and action != &"ok":
			who = halves[1 - half]
		if event.pressed:
			latest = who
			_steers[code] = who
			if action in [&"up", &"down", &"left", &"right", &"ok", &"back", &"alt", &"more", &"guard", &"prev", &"next"]:
				_press(action, who)
		else:
			who = _steers.get(code, who)
			if _holding.has(who) and _holding[who][0] == action:
				_holding.erase(who)
	elif event.pressed:
		var who := halves[1] if seat_of(halves[0]) < 0 and seat_of(halves[1]) >= 0 else halves[0]
		if code in [KEY_ENTER, KEY_KP_ENTER]:
			latest = who
			_press(&"ok", who)
		elif code == KEY_C:
			latest = who
			_press(&"view", who)
		elif code == KEY_ESCAPE:
			latest = who
			_press(&"pause", who)


func _press(action: StringName, device: Device) -> void:
	if action in [&"up", &"down", &"left", &"right"]:
		_holding[device] = [action, REPEAT_FIRST]
	elif _quiet > 0.0 and action in [&"ok", &"back"]:
		return
	menu.emit(action, device)


func _stick_menu(pad: Device) -> void:
	var stick := pad.stick
	var action := &""
	if absf(stick.x) > NAV or absf(stick.y) > NAV:
		if absf(stick.x) > absf(stick.y):
			action = &"right" if stick.x > 0.0 else &"left"
		else:
			action = &"down" if stick.y > 0.0 else &"up"
	var old: StringName = _holding[pad][0] if _holding.has(pad) else &""
	if action and action != old:
		latest = pad
		_press(action, pad)
	elif action == &"" and absf(stick.x) < 0.4 and absf(stick.y) < 0.4 and old and not pad.dpad_down():
		_holding.erase(pad)


## Steam Input and some drivers list one controller twice. The copy presses the same button at
## the same moment, so it must not take the second seat.
func _is_echo_of_twin(event: InputEventJoypadButton) -> bool:
	var key := [Input.get_joy_name(event.device), event.button_index]
	var now := Time.get_ticks_msec()
	var before: Array = _names.get(key, [])
	if key[0] and before and before[0] != event.device and now - before[1] < 25 and seat_of(pads[event.device]) < 0:
		return true
	_names[key] = [event.device, now]
	return false


func _pad(id: int) -> Device:
	if not pads.has(id):
		pads[id] = Device.new(Device.Kind.PAD, id)
	return pads[id]


func _on_connection(id: int, connected: bool) -> void:
	var pad := _pad(id)
	pad.connected = connected
	pad.release_all()
	_holding.erase(pad)
	var seat := seat_of(pad)
	if seat >= 0:
		(found if connected else lost).emit(seat)


func _all() -> Array[Device]:
	var all: Array[Device] = []
	all.append_array(pads.values())
	all.append_array(halves)
	return all
