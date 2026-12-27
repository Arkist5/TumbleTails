class_name Coach
extends Control
## One suggestion per seat in a quiet moment, until both people know the controls.
## The full move list is always available on pause.

const MOVES: Array = [
	[&"run", "Run"], [&"jump", "Jump"], [&"punch", "Punch"], [&"haymaker", "Hold for power"],
	[&"kick", "Kick"], [&"headbutt", "Headbutt"], [&"grab", "Grab"], [&"guard", "Block"],
]
const LOOK := [&"look", "Look around"]
const GLYPH := 44.0
const DONE := 0.48
const LONGEST := 38.0
const READ := 3.25
const GAP := 2.8
const ROOM := 4.6

var hud: Hud
## Seconds since a move was tried. Only a fully charged punch counts as a haymaker.
var used: Array[Dictionary] = [{}, {}]
var over: Array[bool] = [false, false]
var hint: Array[StringName] = [&"", &""]

var _fought: Array[float] = [0.0, 0.0]
var _come: Array[float] = [0.0, 0.0]
var _age: Array[float] = [0.0, 0.0]
var _rest: Array[float] = [0.0, 0.0]
var _taught: Array[Dictionary] = [{}, {}]
var _inset: Array[float] = [128.0, 128.0]


func _init(on: Hud) -> void:
	hud = on
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	show_behind_parent = true
	process_physics_priority = 100


func _ready() -> void:
	Bus.charging.connect(func(fighter: Fighter, full: bool) -> void:
		if full and not fighter.is_bot and _in_play() and hud.game.phase == Match.Phase.FIGHT and not used[fighter.seat].has(&"haymaker"):
			used[fighter.seat][&"haymaker"] = 0.0)


func _physics_process(_delta: float) -> void:
	if not _in_play() or hud.game.phase != Match.Phase.FIGHT:
		return
	for seat in 2:
		var device := _device(seat)
		if device == null or over[seat] or hud.game.fallen.has(hud.game.fighters[seat]):
			continue
		if MovesCard.camera and not used[seat].has(&"look") and device.look.length() > 0.4:
			used[seat][&"look"] = 0.0
		for move: Array in MOVES:
			if not used[seat].has(move[0]) and device.held(move[0]) and (move[0] != &"run" or device.stick.length() > 0.3):
				used[seat][move[0]] = 0.0


func _process(delta: float) -> void:
	if not _in_play():
		return
	var step := Tempo.real(delta)
	var draw := false
	for seat in 2:
		var before := _come[seat]
		var device := _device(seat)
		var shown: bool = Settings.values.tips and hud.game.phase in [Match.Phase.COUNT, Match.Phase.FIGHT]
		if not shown or over[seat] or device == null or hud.game.fallen.has(hud.game.fighters[seat]):
			_come[seat] = 0.0
			hint[seat] = &""
		else:
			_tick(seat, hud.game.fighters[seat], step)
		draw = draw or before > 0.0 or _come[seat] > 0.0
	if draw:
		queue_redraw()


func _tick(seat: int, fighter: Fighter, step: float) -> void:
	if hud.game.phase == Match.Phase.FIGHT:
		_fought[seat] += step
		for move: StringName in used[seat]:
			used[seat][move] += step
		if _fought[seat] > LONGEST or _done(seat):
			over[seat] = true
	var clear := _peaceful(fighter)
	if not clear:
		_rest[seat] = maxf(_rest[seat], 1.7)
	else:
		_rest[seat] = maxf(0.0, _rest[seat] - step)
	if hint[seat] == &"" and _rest[seat] <= 0.0 and not over[seat]:
		hint[seat] = _suggest(seat, fighter)
		_age[seat] = 0.0
		# Keep the same lane for the whole hint, even as the team banner leaves.
		_inset[seat] = 128.0
		if hud._title_age < Hud.TIP_ENDS:
			_inset[seat] = 222.0
		if fighter.team >= 0 and hud._title_age < Hud.SIDES_TO:
			_inset[seat] = 314.0
	if hint[seat] == &"":
		return
	_age[seat] += step
	var tried: float = used[seat].get(hint[seat], -1.0)
	var finished := tried >= DONE or _age[seat] >= READ or over[seat]
	var keep := not finished and clear
	_come[seat] = move_toward(_come[seat], 1.0 if keep else 0.0, step * (6.0 if keep else 10.0))
	if _come[seat] == 0.0:
		if _age[seat] >= 1.15 or tried >= 0.0:
			_taught[seat][hint[seat]] = true
		hint[seat] = &""
		if finished:
			_rest[seat] = GAP


## No coaching over a punch, a nearby rival, a catch, a ledge or a warning.
func _peaceful(fighter: Fighter) -> bool:
	if not hud._warnings.is_empty() or hud._banner_age < hud._banner_long:
		return false
	if hud.game.phase == Match.Phase.COUNT:
		return true
	# Every action after Bobbin’s countdown has its own timed prompt.
	if hud.game.arena is RoyalCourt:
		return false
	if fighter.state != Fighter.State.ACTIVE or fighter.grip.is_busy() or fighter.strikes.move or fighter.strikes.windup > 0.0 or fighter.hand.creamed > 0.0:
		return false
	if fighter.hand.prompt() or hud.game.mode.prompt(fighter):
		return false
	for other in hud.game.fighters:
		if other != fighter and not fighter.is_ally(other) and not hud.game.fallen.has(other):
			if other.center().distance_squared_to(fighter.center()) < ROOM * ROOM:
				return false
	return true


func _done(seat: int) -> bool:
	if used[seat].size() < MOVES.size():
		return false
	for move: Array in moves():
		if used[seat].get(move[0], -1.0) < DONE:
			return false
	return true


func _suggest(seat: int, fighter: Fighter) -> StringName:
	if fighter.intent.move.length_squared() > 0.12 and _new(seat, &"run"):
		return &"run"
	if fighter.hand.toy and _new(seat, &"punch"):
		return &"punch"
	for move: Array in moves():
		if _new(seat, move[0]):
			return move[0]
	# Never bring back the whole set on a rematch.
	over[seat] = true
	return &""


func _new(seat: int, move: StringName) -> bool:
	return not used[seat].has(move) and not _taught[seat].has(move)


func moves() -> Array:
	return ([LOOK] if MovesCard.camera else []) + MOVES


func _in_play() -> bool:
	return is_instance_valid(hud.game) and hud.players != null and not hud.game.fighters.is_empty()


func _device(seat: int) -> Device:
	if seat >= hud.players.seats.size() or seat >= hud.game.fighters.size() or hud.game.fighters[seat].is_bot:
		return null
	return hud.players.seats[seat]


func _draw() -> void:
	if not _in_play():
		return
	for seat in 2:
		var device := _device(seat)
		if device and _come[seat] > 0.0 and hint[seat] != &"":
			_chip(seat, device)


func _chip(seat: int, device: Device) -> void:
	var move := hint[seat]
	var button := &"punch" if move == &"haymaker" else move
	var word := ""
	for row: Array in moves():
		if row[0] == move:
			word = row[1]
	if word.is_empty():
		return
	var wide := Glyphs.width(device.cap(button), GLYPH)
	var text := Look.title.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, 30).x
	var box := Vector2(wide + text + 46.0, 66)
	var left := seat == 0
	var t := smoothstep(0, 1, _come[seat])
	var x := 40.0 - (1.0 - t) * (box.x + 50)
	var at := Vector2(x if left else size.x - box.x - x, size.y - _inset[seat])
	draw_style_box(Look.box(Color(Look.INK, 0.87), 25, 0), Rect2(at, box))
	var middle := at + Vector2(14.0 + wide * 0.5, box.y * 0.5 - 2.0)
	var done := used[seat].has(move)
	if done:
		draw_circle(middle, 20, Color("55b64d"), true, -1, true)
		draw_texture_rect(Icons.get_icon("check", Color.WHITE), Rect2(middle - Vector2.ONE * 16, Vector2.ONE * 32), false)
	else:
		Glyphs.draw_for(self, middle, device, button, GLYPH)
	var base := middle + Vector2(wide * 0.5 + 12, 12)
	draw_string(Look.title, base, word, HORIZONTAL_ALIGNMENT_LEFT, -1, 30, Color("b6f2a4") if done else Color.WHITE)
