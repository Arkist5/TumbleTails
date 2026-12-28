class_name Hud
extends Control
## The little that a fight needs on screen: who is who, the score, the clock when it matters,
## and what the arena is about to do.

const EDGE := 74.0
const POINTER_TOP := 150.0


const TIP_STARTS := 1.5
const TIP_ENDS := 5.6
const SIDES_FROM := 1.7
const SIDES_TO := 6.4

# The scoreboard alone draws up to 104 circles. A pair of soft-edged stamps
# avoids building a fresh antialiased polygon for each one on every frame.
static var _badge := _stamp(96, 0.032)
static var _pip := _stamp(32, 0.14)

var game: Match
var camera: Camera3D
var players: Players
var subtitled := ""

var _count := -1
var _count_age := 9.0
var _title_age := 99.0
var _banner := ""
var _banner_age := 99.0
var _banner_long := 2.2
var _banner_sub := ""
var _banner_colour := Color.WHITE
## Lower down when there is something to see at the top.
var _banner_high := 0.3
var _warnings: Dictionary[StringName, Array] = {}
var _clock := 0.0
var _star_age := 99.0
var _star_seat := -1
var _charge: Dictionary[Fighter, float] = {}
## The part of the screen being drawn: all of it, or one half while the picture is split. It also keeps the
## names in it. In a scrum they step up out of each other's way: the plate each would like, how far up it
## has moved, and has to.
var _pane := Pane.new()
var _whole := _pane
var _docks: Array[Rect2] = []
## Where each person's tag was drawn, for tests.
var drawn: Dictionary[int, Vector2] = {}
var coach := Coach.new(self)


static func _stamp(width: int, feather: float) -> GradientTexture2D:
	var dot := GradientTexture2D.new()
	dot.width = width
	dot.height = width
	dot.fill = GradientTexture2D.FILL_RADIAL
	dot.fill_from = Vector2(0.5, 0.5)
	dot.fill_to = Vector2(1.0, 0.5)
	dot.gradient = Gradient.new()
	dot.gradient.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0)])
	dot.gradient.offsets = PackedFloat32Array([1.0 - feather, 1.0])
	return dot


func _disc(at: Vector2, radius: float, colour: Color) -> void:
	var small := radius < 16.0
	var half := Vector2.ONE * radius * (1.075 if small else 1.016)
	draw_texture_rect(_pip if small else _badge, Rect2(at - half, half * 2.0), false, colour)


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	process_mode = Node.PROCESS_MODE_PAUSABLE
	process_priority = 60


func _ready() -> void:
	add_child(coach)
	Bus.arena_warning.connect(_alert)
	Bus.round_ended.connect(_on_round_ended)
	Bus.fell_out.connect(func(fighter: Fighter, by: Fighter) -> void:
		if game and not fighter.is_bot and game.phase == Match.Phase.FIGHT and game.people_left() > 0 and not game.mode.returns:
			if game.gets_another_go(fighter):
				_say("Too soon!", 1.3, "P%d gets another go" % (fighter.seat + 1), Look.of(fighter))
			else:
				_say("P%d is out!" % (fighter.seat + 1), 1.3, "%s did it" % game.name_of(by) if by else "", Look.of(fighter)))


func follow(match_node: Match, view: Camera3D) -> void:
	game = match_node
	camera = view
	_whole = Pane.new()
	_whole.camera = view
	_pane = _whole
	game.counted.connect(_on_counted)
	game.phase_changed.connect(func(phase: Match.Phase) -> void:
		_whole.seat = 0 if game.setup.people.size() == 1 else -1
		_warnings.clear()
		if phase == Match.Phase.INTRO:
			_title_age = 0.0
			_banner_age = 99.0
		elif phase == Match.Phase.COUNT and game.round_number > 1:
			_say("Final round" if game.is_match_point() else "Round %d" % game.round_number, 0.8))
	game.sudden_death.connect(func() -> void: _say("Sudden death!", 2.0, "One knock-out and you're out", Look.CORAL))


func _say(text: String, seconds := 2.0, under := "", colour := Color.WHITE) -> void:
	_banner = text
	_banner_sub = under
	_banner_long = seconds
	_banner_colour = colour
	_banner_age = 0.0
	_banner_high = 0.3


func _on_counted(number: int) -> void:
	_count = number
	_count_age = 0.0


func _on_round_ended(best: Fighter) -> void:
	if game == null:
		return
	if game.lost:
		_say(game.mode.headline(), 2.6, game.mode.small_print(), Look.SUN)
		_banner_high = game.mode.headline_high
		return
	if best == null:
		_say("Draw!", 2.0, "Nobody gets that one")
		return
	_star_seat = best.seat
	_star_age = 0.0
	if game.winner and game.mode.headline():
		_say(game.mode.headline(), 2.6, game.mode.small_print(), Look.SUN)
		_banner_high = game.mode.headline_high
		return
	var who := "Your team" if best.team == 0 else ("The bots" if best.team == 1 else game.name_of(best))
	_say("%s win%s!" % [who, "" if best.team == 1 else "s"], 2.6, "" if game.winner else "Round %d" % game.round_number, Look.of(best).lerp(Color.WHITE, 0.15))


func _process(delta: float) -> void:
	var step := Tempo.real(delta)
	_clock += step
	_count_age += step
	_title_age += step
	_banner_age += step
	_star_age += step
	for id: StringName in _warnings.keys():
		_warnings[id][1] += step
		if _warnings[id][1] > 2.4:
			_warnings.erase(id)
	for pane in _panes():
		for fighter: Fighter in game.fighters if is_instance_valid(game) else []:
			pane.raised[fighter] = lerpf(pane.raised.get(fighter, 0.0), pane.raise.get(fighter, 0.0), 1.0 - exp(-11.0 * step))
	if visible:
		queue_redraw()


func _draw() -> void:
	if game == null or camera == null or game.fighters.is_empty():
		return
	drawn.clear()
	if game.mode.closing:
		_look_through(_whole)
		if game.is_over():
			_draw_banner()
		return
	for pane in _panes():
		_look_through(pane)
		if game.clouds:
			_docks = CloudChips.docks(self, game.clouds, pane.seat)
		else:
			_docks.clear()
		if game.mode is Expedition:
			_docks.append(Rect2(size.x * .5 - 518, 12, 1036, 102))
			_docks.append(Rect2(size.x * .5 - 333, 112, 666, 75))
		if game.phase != Match.Phase.IDLE:
			_leave_faces_clear()
			_draw_tags(true)
	if not game.mode.own_score:
		_draw_scores()
	# People over the row of faces: on a high tower their tag is up there with it.
	for pane in _panes():
		_look_through(pane)
		if game.phase != Match.Phase.IDLE:
			_draw_tags(false)
		game.mode.draw_in(self, pane.seat)
		_draw_threat(pane.seat)
		if game.clouds:
			CloudChips.draw(self, game.clouds, get_process_delta_time(), pane.seat)
	_look_through(_whole)
	game.mode.draw(self)
	if not game.mode.own_score:
		_draw_clock()
	_draw_warnings()
	_draw_banner()
	_draw_count()
	_draw_title()
	_draw_tip()
	_draw_returns()
	_draw_sides()
	if game.can_skip_bots():
		_draw_skip()


func _panes() -> Array[Pane]:
	return Pane.now if not Pane.now.is_empty() else [_whole] as Array[Pane]


func _look_through(pane: Pane) -> void:
	_pane = pane
	camera = pane.camera


# ---- Tags -------------------------------------------------------------------------------

## A player can duck or get tossed behind someone nearer the camera.
## Let a bot's name give way before it covers the player's expression.
func _leave_faces_clear() -> void:
	for fighter: Fighter in game.fighters:
		if fighter.is_bot or game.fallen.has(fighter) or not fighter.visible or not fighter.skin.visible:
			continue
		var head := Anatomy.head(fighter)
		if camera.is_position_behind(head):
			continue
		var middle := project(head)
		var radius := clampf(middle.distance_to(project(head + camera.global_basis.x * 0.45)), 16.0, 156.0)
		var half := Vector2(radius, radius * 0.88)
		var face := Rect2(middle - half, half * 2.0)
		if face.intersects(area()):
			_docks.append(face)


func _draw_tags(bots: bool) -> void:
	for index in range(game.fighters.size() - 1, -1, -1):
		if game.fighters[index].is_bot == bots:
			_draw_tag(game.fighters[index])


func _draw_tag(fighter: Fighter) -> void:
	if game.fallen.has(fighter) or not fighter.visible or not fighter.skin.visible or not game.mode.show_tag(fighter, _pane.seat):
		_pane.tags.erase(fighter)
		_pane.plates.erase(fighter)
		return
	var over := 0.62 if fighter.is_limp() else 0.34 + fighter.skin.hat_height()
	var head := Anatomy.head(fighter) + Vector3.UP * (over + game.mode.tag_lift(fighter))
	var behind := camera.is_position_behind(head)
	var part := area()
	var at := part.get_center() + bearing(head) * part.size.length() if behind else project(head)
	var clear := Rect2(part.position + Vector2(EDGE, POINTER_TOP), part.size - Vector2(EDGE * 2, POINTER_TOP + EDGE))
	var below := false
	if not behind and not fighter.is_bot and game.mode.tag_below(fighter):
		var foot := fighter.driver.global_position
		var toe := project(foot) + Vector2(0, 44)
		if not camera.is_position_behind(foot) and clear.has_point(toe + Vector2(0, 69)):
			at = toe
			below = true
	# Steady the tag against the body's own wobble, but never let it lag behind a fast animal.
	var old: Vector2 = _pane.tags.get(fighter, at)
	at = old.lerp(at, clampf(0.45 + old.distance_to(at) / 60.0, 0.0, 1.0))
	_pane.tags[fighter] = at
	_pane.plates.erase(fighter)
	if fighter.is_bot:
		if clear.grow(40).has_point(at) and not behind:
			_bot_tag(fighter, at)
		elif not game.entrance.is_sweeping() and (game.people_left() == 0 or game.living().size() <= 3):
			_pointer(fighter, at, clear, 0.7)
		return
	if clear.grow(30).has_point(at) and not behind:
		_person_tag(fighter, _beside(fighter, at), below)
	elif game.phase == Match.Phase.FIGHT and not game.entrance.is_sweeping():
		_pointer(fighter, at, clear, 1.0 if _is_own(fighter) else 0.75)


## A short double chevron near the player's feet points toward a strike
## from behind. No permanent compass, cross-screen arrow or text to read.
func _draw_threat(seat: int) -> void:
	if seat < 0 or game.phase != Match.Phase.FIGHT:
		return
	var eye := game.eyes.get(seat, camera) as FollowCamera
	if eye == null or eye.duel.warning <= 0.0:
		return
	var me := eye.whom
	var center := me.center()
	if is_behind(center) or game.fallen.has(me):
		return
	var strength := eye.duel.warning
	var way := eye.duel.direction
	var toward := Vector2(way.x, way.y * 0.64).normalized()
	var safe := area().grow(-84.0)
	var floor_at := project(center - Vector3.UP * 0.72)
	var distance := clampf(floor_at.distance_to(project(center)) * 1.58, 92.0, 162.0)
	var at := (floor_at + toward * distance).clamp(safe.position, safe.end)
	var size_now := lerpf(0.72, 1.0, strength)
	if eye.duel.hard:
		size_now *= 1.12 + 0.08 * sin(_clock * 18.0)
	draw_set_transform(at, toward.angle(), Vector2.ONE * size_now)
	for mark in (2 if eye.duel.hard else 1):
		var x := 20.0 - mark * 21.0
		var points := PackedVector2Array([Vector2(x - 16, -26), Vector2(x, 0), Vector2(x - 16, 26)])
		draw_polyline(points, Color(Look.INK, strength * 0.9), 19.0, true)
		draw_polyline(points, Color(Look.SUN if mark == 1 else Look.CORAL, strength), 10.0, true)
	draw_set_transform(Vector2.ZERO)


## Is this the part of the screen where this person looks for themselves?
func _is_own(fighter: Fighter) -> bool:
	return _pane.seat < 0 or _pane.seat == fighter.seat


## Two people nose to nose: slide the tags apart so both can be read.
func _beside(fighter: Fighter, at: Vector2) -> Vector2:
	for other: Fighter in _pane.tags:
		if other == fighter or other.is_bot:
			continue
		var gap := at - _pane.tags[other]
		if absf(gap.y) < 64.0 and absf(gap.x) < 88.0:
			var side := signf(gap.x) if absf(gap.x) > 12.0 else (-1.0 if fighter.seat == 0 else 1.0)
			at.x += side * (88.0 - absf(gap.x)) * 0.5
	return at


func _person_tag(fighter: Fighter, at: Vector2, below := false) -> void:
	if _is_own(fighter):
		drawn[fighter.seat] = at
	var early := game.phase == Match.Phase.COUNT or game.phase == Match.Phase.INTRO
	var big := (1.0 if _is_own(fighter) else 0.84) * (1.0 + (0.3 + 0.1 * sin(_clock * 9.0) if early else 0.0))
	var colour := Look.of(fighter)
	var half := Vector2(39, 25) * big
	var side := -1. if below else 1.
	var middle := at - Vector2(0, side * (half.y + 15 * big))
	var tip := PackedVector2Array([at + Vector2(0, side), at + Vector2(-17, -19 * side) * big, at + Vector2(17, -19 * side) * big])
	draw_colored_polygon(tip, Look.INK)
	draw_style_box(Look.box(colour, 17 * big, 5), Rect2(middle - half, half * 2))
	draw_colored_polygon(PackedVector2Array([at + Vector2(0, -8 * side) * big, at + Vector2(-9, -20 * side) * big, at + Vector2(9, -20 * side) * big]), colour)
	# Scaled, here and below: a pulse that changes the letter size draws new letters every frame.
	draw_set_transform(middle, 0.0, Vector2.ONE * big)
	_words(Look.title, Vector2.ZERO, "P%d" % (fighter.seat + 1), 34, Color.WHITE)
	draw_set_transform(Vector2.ZERO)
	_pane.plates[fighter] = Rect2(middle - half - Vector2(0, 0 if below else 18), half * 2.0 + Vector2(0, 18))
	if _is_own(fighter) and fighter.stamina < 96.0 and not fighter.is_limp():
		_stamina(middle + Vector2(0, -side * (half.y + 11)), fighter.stamina)
	if _is_own(fighter):
		var badge := _badge_position(fighter, middle, half)
		if _need(fighter, badge):
			_pane.plates[fighter] = _pane.plates[fighter].merge(Rect2(badge - Vector2(29,29),Vector2(58,58)))


## A claw can lift P1 directly over P2. Keep the escape control on the
## outside of the pair. At an edge, there may only be room above them.
func _badge_position(fighter: Fighter, middle: Vector2, half: Vector2) -> Vector2:
	var part := area()
	var offset := half.x + 32.
	var side := -1. if middle.x + offset + 30. > part.end.x else 1.
	for other: Fighter in _pane.tags:
		if other == fighter or other.is_bot:
			continue
		var gap := middle + Vector2(0,half.y+15.) - _pane.tags[other]
		if absf(gap.y) < 72. and absf(gap.x)<158.:
			side = signf(gap.x) if absf(gap.x)>1. else (-1. if fighter.seat==0 else 1.)
	var x := middle.x + side * offset
	if x < part.position.x + 30. or x > part.end.x - 30.:
		return middle - Vector2(0.,half.y + 49.)
	return Vector2(x,middle.y)


func _stamina(middle: Vector2, amount: float) -> void:
	var bar := Rect2(middle - Vector2(39, 7), Vector2(78, 13))
	draw_style_box(Look.box(Look.INK, 7, 0), bar)
	var inside := bar.grow(-3)
	inside.size.x = maxf(6.0, inside.size.x * amount / 100.0)
	draw_style_box(Look.box(Color("ff6a5a") if amount < 25.0 else Color("8df05a"), 4, 0), inside)


## The one button that matters right now: wriggle out, or climb up.
func _need(fighter: Fighter, at: Vector2) -> bool:
	var device := players.seats[fighter.seat] if players and fighter.seat < players.seats.size() else null
	if device == null:
		return false
	if fighter.grip.can_break(true):
		var when := fighter.grip.holder.grip.age
		var ready := fighter.grip.can_break()
		var swell := smoothstep(.0,Grip.BREAK_FROM,when)
		var size := 34.0 + swell * 5.0
		var wide := Glyphs.width(device.cap(&"guard"),size)
		var plate := Rect2(at - Vector2(wide,size)*.5,Vector2(wide,size))
		draw_style_box(Look.box(Look.INK, 15, 0),plate.grow(6.))
		draw_style_box(Look.box(Look.SUN if ready else Color("9cb4df"),14,0),plate.grow(4.))
		Glyphs.draw_for(self,at,device,&"guard",size)
		return true
	if fighter.state in [Fighter.State.KNOCKED_OUT, Fighter.State.HELD, Fighter.State.HANGING, Fighter.State.SNARED]:
		var loose := game.arena.wriggle(fighter)
		if loose >= 0.0:
			# Fills up with every tug.
			draw_circle(at, 38.0, Look.INK, true, -1, true)
			draw_arc(at, 31.0, -PI * 0.5, PI * 1.5, 40, Color("46557a"), 10.0, true)
			if loose > 0.01:
				draw_arc(at, 31.0, -PI * 0.5, -PI * 0.5 + TAU * loose, 40, Color("5cf07a"), 10.0, true)
		var beat := 1.0 + 0.16 * maxf(0.0, sin(_clock * (18.0 if fighter.state != Fighter.State.HANGING else 7.0)))
		draw_set_transform(at, 0.0, Vector2.ONE * beat)
		Glyphs.draw_for(self, Vector2.ZERO, device, &"jump", 44.0)
		draw_set_transform(Vector2.ZERO)
		return true
	var key := game.arena.tag_prompt(fighter)
	if not key:
		key = fighter.hand.prompt()
	if not key:
		key = game.mode.tag_prompt(fighter,self,_pane.seat)
	if key:
		draw_set_transform(at, 0.0, Vector2.ONE * (1.0 + 0.1 * maxf(0.0, sin(_clock * 7.0))))
		Glyphs.draw_for(self, Vector2.ZERO, device, key, 44.0)
		draw_set_transform(Vector2.ZERO)
		return true
	elif fighter.holding():
		game.mode.carried_icon(self, fighter, at)
		return true
	return false


func _bot_tag(fighter: Fighter, at: Vector2) -> void:
	var colour := Look.of(fighter).darkened(0.25 if fighter.team < 0 else 0.06)
	var name := game.name_of(fighter)
	var wide := Look.title.get_string_size(name, HORIZONTAL_ALIGNMENT_LEFT, -1, 21).x + 24.0
	var plate := Rect2(at - Vector2(wide * 0.5, 34), Vector2(wide, 30))
	_pane.raise[fighter] = _room_above(fighter, plate)
	_pane.plates[fighter] = plate
	plate.position.y -= _pane.raised.get(fighter, 0.0)
	# Hide promptly, return over a few frames so a tussle at the
	# boundary doesn't flash a name on and off.
	var before: float = _pane.name_alpha.get(fighter, 1.0)
	var seen := minf(_name_room(plate), before + 7.5 * Tempo.real(get_process_delta_time()))
	_pane.name_alpha[fighter] = seen
	if seen <= 0.0:
		return
	draw_style_box(Look.box(Color(colour, (0.82 if fighter.team < 0 else 0.94) * seen), 11, 2.0, Color(Look.INK, 0.85 * seen)), plate)
	_words(Look.title, plate.get_center(), name, 21, Color(1, 1, 1, 0.95 * seen))


func _name_room(plate: Rect2) -> float:
	var seen := _clear_of_faces(plate)
	for dock in _docks:
		var apart := (dock.get_center() - plate.get_center()).abs() - (dock.size + plate.size) * 0.5
		seen = minf(seen, smoothstep(-3.0, 12.0, maxf(apart.x, apart.y)))
	return seen


## A bot's name goes away before it slides under the row of faces.
func _clear_of_faces(plate: Rect2) -> float:
	var half := game.fighters.size() * minf(128.0, (size.x - 200.0) / game.fighters.size()) * 0.5
	if game.mode.own_score or absf(plate.get_center().x - size.x * 0.5) > half + plate.size.x * 0.5:
		return 1.0
	return smoothstep(104.0, 124.0, plate.position.y)


## Where the names are now, on this screen's own scale: a comic word looks for room beside them.
func names() -> Array[Rect2]:
	var all: Array[Rect2] = []
	for pane in _panes():
		for fighter in pane.plates:
			if is_instance_valid(fighter) and pane.name_alpha.get(fighter, 1.0) > 0.1:
				var plate := pane.plates[fighter]
				all.append(Rect2(plate.position - Vector2(0, pane.raised.get(fighter, 0.0) if fighter.is_bot else 0.0), plate.size))
	return all


## How far up this name has to go to be read. Whoever stands nearer keeps their place, and so do people.
func _room_above(fighter: Fighter, plate: Rect2) -> float:
	var up := 0.0
	for other: Fighter in _pane.plates:
		if other == fighter:
			continue
		var theirs := _pane.plates[other]
		if absf(theirs.get_center().x - plate.get_center().x) > (theirs.size.x + plate.size.x) * 0.5 - 3.0:
			continue
		var gap := theirs.end.y - plate.end.y
		if other.is_bot and (gap < 0.0 or gap == 0.0 and other.seat < fighter.seat):
			continue
		var top: float = theirs.position.y - (_pane.raised.get(other, 0.0) if other.is_bot else 0.0)
		if plate.end.y > top and plate.position.y - up < theirs.end.y:
			up = maxf(up, plate.end.y - top + 2.0)
	return minf(up, 78.0)


func _pointer(fighter: Fighter, at: Vector2, clear: Rect2, big: float) -> void:
	var from := clear.get_center()
	var way := (at - from).normalized()
	var reach := minf(clear.size.x * 0.5 / maxf(absf(way.x), 0.001), clear.size.y * 0.5 / maxf(absf(way.y), 0.001))
	var spot := from + way * reach
	var colour := Look.of(fighter)
	var beat := 1.0 + 0.06 * sin(_clock * 8.0)
	var size_now := 47.0 * big * beat
	if not fighter.is_bot and _is_own(fighter):
		drawn[fighter.seat] = spot
	var side := way.orthogonal()
	draw_colored_polygon(PackedVector2Array([spot + way * size_now * 1.62, spot + way * size_now * 0.7 + side * size_now * 0.66, spot + way * size_now * 0.7 - side * size_now * 0.66]), Look.INK)
	_disc(spot, size_now * 1.08, Look.INK)
	_disc(spot, size_now * 0.96, colour)
	draw_colored_polygon(PackedVector2Array([spot + way * size_now * 1.44, spot + way * size_now * 0.8 + side * size_now * 0.46, spot + way * size_now * 0.8 - side * size_now * 0.46]), colour)
	var face := Vector2(1.5, 1.26) * size_now
	draw_texture_rect(Portraits.of(fighter.animal), Rect2(spot - face * 0.5, face), false)
	if not fighter.is_bot:
		_outlined(Look.title, spot + Vector2(0, size_now * 0.95), "P%d" % (fighter.seat + 1), int(32 * big), Color.WHITE, 12)


# ---- Score, clock and words -------------------------------------------------------------

func _draw_scores() -> void:
	var count := game.fighters.size()
	var wide := minf(128.0, (size.x - 200.0) / count)
	var x := size.x * 0.5 - (count - 1) * wide * 0.5
	for fighter in game.fighters:
		var middle := Vector2(x, 58)
		var out := game.fallen.has(fighter)
		var colour := Look.of(fighter)
		if fighter.seat == _star_seat and _star_age < 0.6:
			middle.y -= 16.0 * sin(_star_age / 0.6 * PI)
		_disc(middle + Vector2(0, 4), 38, Look.INK)
		_disc(middle, 35, colour if not out else Color("6b7690"))
		_disc(middle, 30, colour.lerp(Color.WHITE, 0.72) if not out else Color("8f99ad"))
		draw_texture_rect(Portraits.of(fighter.animal), Rect2(middle - Vector2(30, 27), Vector2(60, 50.4)), false, Color.WHITE if not out else Color(0.55, 0.58, 0.68, 0.75))
		if out:
			draw_texture_rect(Icons.get_icon("close", Look.CORAL), Rect2(middle - Vector2(20, 20), Vector2(40, 40)), false)
		if not fighter.is_bot:
			var tag := Rect2(middle + Vector2(-52, -44), Vector2(46, 32))
			draw_style_box(Look.box(colour if not out else Color("6b7690"), 12, 4), tag)
			_words(Look.title, tag.get_center(), "P%d" % (fighter.seat + 1), 23, Color.WHITE)
		var amount := game.mode.progress(fighter.seat)
		if amount >= 0.0:
			_draw_progress(middle + Vector2(0, 50), amount)
		_draw_pips(middle + Vector2(0, 48 if amount < 0.0 else 72), game.wins[fighter.seat], fighter.seat)
		x += wide


## How far along in this round, for modes that count something.
func _draw_progress(middle: Vector2, amount: float) -> void:
	var bar := Rect2(middle - Vector2(40, 9), Vector2(80, 18))
	draw_style_box(Look.box(Look.INK, 9, 0), bar)
	var inside := bar.grow(-4)
	inside.size.x = maxf(inside.size.y, inside.size.x * clampf(amount, 0.0, 1.0))
	if amount > 0.0:
		draw_style_box(Look.box(Look.SUN, 5, 0), inside)


func _draw_pips(middle: Vector2, wins: int, seat: int) -> void:
	var goal := game.setup.wins
	var gap := 21.0
	for index in goal:
		var at := middle + Vector2((index - (goal - 1) * 0.5) * gap, 0)
		var won := index < wins
		var pop := 1.0
		if won and index == wins - 1 and seat == _star_seat and _star_age < 0.5:
			pop = 1.0 + 1.6 * (1.0 - _star_age / 0.5)
		_disc(at, 9.0 * pop, Look.INK)
		_disc(at, 6.0 * pop, Look.SUN if won else Color("6b7690"))


func _draw_clock() -> void:
	if game.phase != Match.Phase.FIGHT or game.clock > 15.0 or game.sudden:
		return
	var left := ceili(game.clock)
	var beat := 1.0 + 0.18 * maxf(0.0, 1.0 - fmod(15.0 - game.clock, 1.0) * 4.0)
	draw_set_transform(Vector2(size.x * 0.5, 172), 0.0, Vector2.ONE * beat)
	_outlined(Look.title, Vector2.ZERO, str(maxi(0, left)), 74, Look.SUN if left > 5 else Look.CORAL, 22)
	draw_set_transform(Vector2.ZERO)


## The finish has the screen to itself.
func hush() -> void:
	_warnings.clear()


func _alert(id: StringName, text: String) -> void:
	# Replace old news, keep at most two, and retire the team cards and
	# instructions once something has actually happened.
	_warnings.erase(id)
	_warnings[id] = [text, 0.0]
	if _warnings.size() > 2:
		_warnings.erase(_warnings.keys()[0])
	if game and game.phase == Match.Phase.FIGHT:
		_title_age = maxf(_title_age, SIDES_TO + 0.1)


func subtitle_y() -> float:
	# Keep the speaker separate from the countdown and the team ribbons.
	if _title_age < SIDES_TO and not _warnings:
		return 154. if game.mode.own_score else 232.
	var bottom := size.y - (156. if game.can_skip_bots() else 71.)
	return bottom - _warnings.size() * 82.


func _draw_warnings() -> void:
	var y := size.y - (156.0 if game.can_skip_bots() else 69.0)
	for id: StringName in _warnings:
		var age: float = _warnings[id][1]
		var text: String = _warnings[id][0]
		var pop := Look.ease_back(clampf(age / 0.2, 0.0, 1.0)) * (1.0 - smoothstep(2.15, 2.4, age))
		var wide := Look.title.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 34).x + 105.0
		var scale := minf(1.0, (size.x - 140.0) / wide)
		draw_set_transform(Vector2(size.x * 0.5, y), 0.0, Vector2.ONE * maxf(0.01, scale * pop))
		var box := Rect2(-wide * 0.5, -32, wide, 64)
		plate(box, Look.SUN if fmod(age, 0.5) < 0.34 or age > 1.2 else Color.WHITE)
		var symbol := "bell" if "bell" in String(id) else ("crown" if id == &"king" else "bonk")
		draw_texture_rect(Icons.get_icon(symbol), Rect2(box.position + Vector2(20, 12), Vector2(40, 40)), false)
		_words(Look.title, Vector2(24, 0), text, 34, Look.INK)
		draw_set_transform(Vector2.ZERO)
		y -= 82.0


func _draw_banner() -> void:
	if _banner_age > _banner_long:
		return
	var pop := Look.ease_back(clampf(_banner_age / 0.24, 0.0, 1.0)) * (1.0 - smoothstep(_banner_long - 0.18, _banner_long, _banner_age))
	if game.mode.closing:
		pop *= .791
	draw_set_transform(Vector2(size.x * 0.5, size.y * _banner_high), -0.025, Vector2.ONE * maxf(0.01, pop))
	_outlined(Look.title, Vector2(0, 9), _banner, 116, Look.INK, 34)
	_outlined(Look.title, Vector2.ZERO, _banner, 116, _banner_colour, 30)
	if _banner_sub:
		_outlined(Look.title, Vector2(0, 92), _banner_sub, 46, Color.WHITE, 18)
	draw_set_transform(Vector2.ZERO)


func _draw_count() -> void:
	var length := 0.49 if _count == 0 else 0.66
	if _count_age > length or game.round_number > 1 and _count > 0:
		return
	var text := str(_count) if _count > 0 else "Go!"
	var t := _count_age / length
	var big := lerpf(1.32, 1.0, Look.ease_back(clampf(t * 3.2, 0.0, 1.0)))
	var fade := 1.0 - smoothstep(0.72, 1.0, t)
	var y := size.y * minf(0.34, game.mode.count_high)
	draw_set_transform(Vector2(size.x * 0.5, y - 34.0 * t), 0.0, Vector2.ONE * big * (1.0 if _count > 0 else 1.0 + t * 0.16))
	_outlined(Look.title, Vector2(0, 10), text, 155, Color(Look.INK, fade), 38, Color(Look.INK, fade))
	_outlined(Look.title, Vector2.ZERO, text, 155, Color(Look.SUN if _count > 0 else Color.WHITE, fade), 33, Color(Look.INK, fade))
	draw_set_transform(Vector2.ZERO)


func _draw_title() -> void:
	if _title_age > 1.7:
		return
	var come := Look.ease_back(clampf(_title_age / 0.35, 0.0, 1.0))
	var go := smoothstep(1.4, 1.7, _title_age)
	var at := Vector2(size.x * 0.5 - (1.0 - come) * 900.0 + go * 1400.0, size.y * 0.76)
	_outlined(Look.title, at + Vector2(0, 9), game.arena.title, 122, Look.INK, 34)
	_outlined(Look.title, at, game.arena.title, 122, Color.WHITE, 30)
	if game.mode is Expedition:
		var trip := game.mode as Expedition
		var label := "Adventure   •   Chapter %d" % (trip.chapter + 1)
		_outlined(Look.title, at - Vector2(0, 106), label, 59, Look.SUN, 19)
		var crew := "Co-op" if trip.team.size() > 1 else "Solo"
		_outlined(Look.title, at + Vector2(0, 97), crew + ("   •   Hard" if trip.hard else "   •   Normal"), 47, Look.SUN, 17)
		return
	if game.setup.mode != &"stand":
		_outlined(Look.title, at - Vector2(0, 104), Modes.named(game.setup.mode).title, 64, Look.SUN, 22)
	_outlined(Look.title, at + Vector2(0, 96), "First to %d" % game.setup.wins if game.setup.wins > 1 else ("All of you against one" if Modes.named(game.setup.mode).sides == "together" else "Winner takes all"), 48, Look.SUN, 18)


## One line about the trick of the place, while the first round counts down.
func _draw_tip() -> void:
	if _title_age < TIP_STARTS or _title_age > TIP_ENDS or _warnings:
		return
	var text: String = Modes.named(game.setup.mode).get("rule", game.setup.place().tip)
	if game.mode is Expedition and (game.mode as Expedition).hard:
		text = game.setup.place().get("hard_tip", text)
	var ends := minf(4.91, TIP_ENDS) if game.mode is Expedition else TIP_ENDS
	if _title_age >= ends:
		return
	var come := Look.ease_back(clampf((_title_age - TIP_STARTS) / 0.3, 0.0, 1.0)) * (1.0 - smoothstep(ends - 0.2, ends, _title_age))
	var wide := Look.title.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 35).x + 110.0
	var scale := minf(1.0, (size.x - 160.0) / wide)
	draw_set_transform(Vector2(size.x * 0.5, size.y - 85.0), 0.0, Vector2.ONE * maxf(0.01, come * scale))
	var plate := Rect2(-wide * 0.5, -34, wide, 68)
	draw_style_box(Look.box(Look.INK, 26, 0), Rect2(plate.position + Vector2(0, 5), plate.size))
	draw_style_box(Look.box(Look.CREAM, 26, 5), plate)
	draw_texture_rect(Icons.get_icon("star", Look.SUN_LIP), Rect2(plate.position + Vector2(22, 14), Vector2(40, 40)), false)
	_words(Look.title, Vector2(25, 0), text, 35, Look.INK)
	draw_set_transform(Vector2.ZERO)


## People waiting to come back see how long it takes.
func _draw_returns() -> void:
	for fighter: Fighter in game.waiting:
		if not fighter.is_bot:
			var own := Pane.of_seat(fighter.seat)
			var x := own.area(size).get_center().x if own else size.x * (0.3 if fighter.seat == 0 else 0.7)
			var middle := Vector2(x, size.y - 206.0)
			plate(Rect2(middle - Vector2(150, 36), Vector2(300, 72)), Look.of(fighter))
			_words(Look.title, middle, "P%d back in %d" % [fighter.seat + 1, ceili(game.waiting[fighter])], 42, Color.WHITE)


## "You are on the blue team", for everybody who plays, until the first fight is under way.
func _draw_sides() -> void:
	if game.mode is Expedition:
		return
	var people := game.fighters.filter(func(fighter: Fighter) -> bool: return not fighter.is_bot and fighter.team >= 0)
	if people.is_empty() or _title_age < SIDES_FROM or _title_age > SIDES_TO or _warnings or game.waiting:
		return
	var come := Look.ease_back(clampf((_title_age - SIDES_FROM) / 0.3, 0.0, 1.0)) * (1.0 - smoothstep(SIDES_TO - 0.25, SIDES_TO, _title_age))
	var together: bool = people.all(func(fighter: Fighter) -> bool: return fighter.team == people[0].team)
	for index in 1 if together else people.size():
		var fighter: Fighter = people[index]
		var own := Pane.of_seat(fighter.seat)
		var x := size.x * 0.5 if together else (own.area(size).get_center().x if own else size.x * (0.27 if index == 0 else 0.73))
		var who := "P1 + P2" if together and people.size() > 1 else "P%d" % (fighter.seat + 1)
		var text := "%s   •   %s team" % [who, Look.SIDE_NAMES[fighter.team]]
		var wide := Look.title.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 36).x + 60.0
		draw_set_transform(Vector2(x, size.y - 173.0), 0.0, Vector2.ONE * maxf(0.01, come))
		plate(Rect2(-wide * 0.5, -34, wide, 68), Look.of(fighter))
		_outlined(Look.title, Vector2.ZERO, text, 36, Color.WHITE, 11)
	draw_set_transform(Vector2.ZERO)


## For modes: the same lettering as everything else here.
func outlined(font: Font, middle: Vector2, text: String, letters: int, colour: Color, outline := 18, edge := Look.INK) -> void:
	_outlined(font, middle, text, letters, colour, outline, edge)


func words(font: Font, middle: Vector2, text: String, letters: int, colour: Color) -> void:
	_words(font, middle, text, letters, colour)


func plate(rect: Rect2, fill := Look.CREAM) -> void:
	draw_style_box(Look.box(Look.INK, 28, 0), Rect2(rect.position + Vector2(0, 6), rect.size))
	draw_style_box(Look.box(fill, 28, 5), rect)


## A big line across the screen, as for "P1 is out!".
func say(text: String, seconds := 2.0, under := "", colour := Color.WHITE) -> void:
	_say(text, seconds, under, colour)


## The part of the screen that is being drawn on.
func area() -> Rect2:
	return _pane.area(size)


func is_behind(point: Vector3) -> bool:
	return camera.is_position_behind(point)


## Where a point in the arena is on this screen.
func project(point: Vector3) -> Vector2:
	return _pane.place(point, size)


## Direction of a marker on this part of the TV. A point past the eye plane
## projects backwards. Use the ground instead, with straight behind at six o'clock.
func bearing(point: Vector3) -> Vector2:
	if not is_behind(point):
		var toward := project(point) - area().get_center()
		return toward.normalized() if toward.length_squared() > 0.0001 else Vector2.UP
	var to := point - camera.global_position
	var back := camera.global_basis.z.slide(Vector3.UP).normalized()
	var ground := Vector2(to.dot(Vector3.UP.cross(back)), maxf(0.0, to.dot(back)))
	return ground.normalized() if ground.length_squared() > 0.0001 else Vector2.DOWN


## Clip a direction to the inset rectangle, also when one side needs more room
## for the scoreboard or controls than the other.
func edge(point: Vector3, safe: Rect2) -> Vector2:
	var way := bearing(point)
	var start := area().get_center().clamp(safe.position, safe.end)
	var x := (safe.end.x if way.x > 0.0 else safe.position.x) - start.x
	var y := (safe.end.y if way.y > 0.0 else safe.position.y) - start.y
	var tx := x / way.x if absf(way.x) > 0.00001 else INF
	var ty := y / way.y if absf(way.y) > 0.00001 else INF
	return start + way * minf(tx, ty)


func _draw_skip() -> void:
	var device := players.latest
	# An unseated keyboard can still be the last input at first start.
	if not device.connected or players.seat_of(device) < 0:
		for other in players.seats:
			if other != null and other.connected:
				device = other
				break
	var middle := Vector2(size.x * 0.5, size.y - 70)
	var words := "Next round"
	var wide := Look.title.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, 38).x
	var cap := Glyphs.width(device.cap(&"ok"), 50)
	Glyphs.draw_for(self, middle - Vector2(wide * 0.5 + 12, 0), device, &"ok", 50.0)
	_outlined(Look.title, middle + Vector2(cap * 0.5 + 6, 0), words, 38, Color.WHITE, 14)


func _words(font: Font, middle: Vector2, text: String, letters: int, colour: Color) -> void:
	var wide := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, letters).x
	draw_string(font, middle + Vector2(-wide * 0.5, letters * 0.35), text, HORIZONTAL_ALIGNMENT_LEFT, -1, letters, colour)


func _outlined(font: Font, middle: Vector2, text: String, letters: int, colour: Color, outline: int, edge := Look.INK) -> void:
	var wide := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, letters).x
	draw_string_outline(font, middle + Vector2(-wide * 0.5, letters * 0.35), text, HORIZONTAL_ALIGNMENT_LEFT, -1, letters, outline, edge)
	_words(font, middle, text, letters, colour)
