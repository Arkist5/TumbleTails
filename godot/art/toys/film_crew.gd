extends Node
## Presses the buttons and holds the camera for film.gd.

const TILE := Vector2i(480, 360)
const P := Fighter.PUNCH
const G := Fighter.GRAB

## who: places along the line of the fight, metres; toy: whose; press: [from, to, seat, button];
## walk: [from, to, seat, along, across].
const ACTS := {
	pick = {who = [-1.4, 3.5], toy = "", press = [[0.55, 0.62, 0, G]], walk = [[0.0, 0.5, 0, 0.8, 0.0], [1.1, 2.4, 0, 0.8, 0.3]], lay = "mallet"},
	mallet = {who = [-0.8, 0.75], toy = "mallet", press = [[0.2, 0.26, 0, P]]},
	mallet_miss = {who = [-0.8, 3.0], toy = "mallet", press = [[0.2, 0.26, 0, P]]},
	glove = {who = [-1.9, 1.9], toy = "glove", press = [[0.2, 0.26, 0, P]]},
	wand = {who = [-1.5, 1.4], toy = "wand", press = [[0.2, 0.26, 0, P]]},
	umbrella = {who = [-0.7, 0.8], toy = "umbrella", press = [[0.2, 1.2, 0, P], [0.7, 0.75, 1, P]]},
	glide = {who = [-1.5, 3.0], toy = "umbrella", press = [[0.35, 2.4, 0, P], [0.2, 0.5, 0, Fighter.JUMP]], walk = [[0.0, 2.4, 0, 1.0, 0.0]]},
	chicken = {who = [-0.6, 0.6], toy = "chicken", mash = [0.2, 2.6, 0, P]},
	pie = {who = [-1.7, 1.7], toy = "pie", press = [[0.2, 0.26, 0, P]], walk = [[1.4, 3.0, 1, -1.0, 0.0]]},
	cushion = {who = [-0.9, 2.6], toy = "cushion", press = [[0.2, 0.26, 0, P]], walk = [[0.7, 1.4, 0, -1.0, 0.0], [0.7, 1.5, 1, -1.0, 0.0]]},
	magnet = {who = [-2.4, 1.6], toy = "magnet", press = [[0.2, 1.1, 0, P]]},
	magnet_steal = {who = [-2.4, 1.6], toy = "magnet", also = "chicken", press = [[0.2, 1.5, 0, P]]},
	rocket = {who = [-3.2, 1.2], toy = "rocket", press = [[0.2, 0.26, 0, P]]},
	rocket_hop = {who = [-3.2, 2.4], toy = "rocket", press = [[0.2, 0.26, 0, P], [0.8, 0.86, 0, P]]},
	skates = {who = [-3.4, 2.4], toy = "skates", run = true, walk = [[0.0, 1.6, 0, 1.0, 0.0], [1.6, 2.6, 0, -0.6, 0.6]]},
	freezer = {who = [-1.7, 1.2], toy = "freezer", press = [[0.2, 0.26, 0, P], [1.6, 1.66, 0, Fighter.KICK]], walk = [[0.9, 1.6, 0, 1.0, 0.0]]},
	freezer_miss = {who = [-1.5, 3.0], toy = "freezer", press = [[0.2, 0.26, 0, P]], face = 0.8},
	bowl = {who = [-2.2, 1.4], toy = "bowl", press = [[0.2, 0.26, 0, P]]},
	strike = {who = [-2.4, 1.2], toy = "bowl", press = [[0.2, 0.26, 0, P]], third = 2.3},
	puck = {who = [-1.9, 0.6], toy = "freezer", press = [[0.2, 0.26, 0, P], [1.35, 1.41, 0, Fighter.KICK]], walk = [[0.7, 1.25, 0, 1.0, 0.0]], third = 2.6},
	hold = {who = [-1.0, 3.0], toy = "each"},
	drop = {who = [-2.2, 3.4], toy = "", drop = "chicken"},
}

var game: Match
var act: Dictionary = {}
var clock := -1.0
## Which toy a "hold" sheet starts with.
var hold_from := 0

var _middle := Vector3.ZERO
var _along := Vector3.RIGHT
var _camera := Camera3D.new()


func _ready() -> void:
	game.bots.clear()
	game.fighters[2].spawn(game.fighters[2].global_position, 0.0)
	add_child(_camera)
	_camera.fov = 30
	_camera.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	# The flattest open floor near the middle.
	var drops := ToyDrops.new()
	drops.arena = game.arena
	add_child(drops)
	var best := -INF
	var area := game.arena.focus()
	for i in 400:
		var at := drops.land_at(area.position + Vector3(randf() * area.size.x, 0, randf() * area.size.z), area)
		if at == Vector3.INF:
			continue
		var score := -Vector2(at.x - area.get_center().x, at.z - area.get_center().z).length() * 0.2 - absf(at.y)
		for x: float in [-3.4, -2.0, 2.0, 3.4]:
			var other := drops.land_at(at + Vector3.RIGHT * x, area)
			score -= 4.0 if other == Vector3.INF or absf(other.y - at.y) > 0.08 else 0.0
		if score > best:
			best = score
			_middle = at


func _physics_process(dt: float) -> void:
	game.clock = 90.0
	if act.is_empty():
		return
	clock += dt
	for fighter in game.fighters:
		Players.clear(fighter.intent)
	for one: Array in act.get("press", []):
		if clock >= one[0] and clock < one[1]:
			_press(one[2], one[3])
	if act.has("mash") and clock >= act.mash[0] and clock < act.mash[1] and fmod(clock, 0.16) < 0.08:
		_press(act.mash[2], act.mash[3])
	for one: Array in act.get("walk", []):
		if clock >= one[0] and clock < one[1]:
			game.fighters[one[2]].intent.move = Vector2(one[3], one[4])
			game.fighters[one[2]].intent.run = act.has("run")


func _press(seat: int, button: int) -> void:
	var intent := game.fighters[seat].intent
	match button:
		Fighter.PUNCH: intent.punch = true
		Fighter.GRAB: intent.grab = true
		Fighter.JUMP: intent.jump = true
		Fighter.KICK: intent.kick = true


func _process(_delta: float) -> void:
	if act.is_empty():
		return
	var a := game.fighters[0].center()
	var b := game.fighters[1].center()
	var look := (a + b) * 0.5 if a.distance_to(b) < 5.0 else a
	look.y = maxf(_middle.y + 0.85, look.y)
	var wide := maxf(4.6, a.distance_to(b) * 1.5 + 2.6)
	_camera.position = look + Vector3(0.25, 0.42, 1.0).normalized() * wide * 1.25
	_camera.look_at(look)


func shoot(called: String, far: bool, every: int, from: float) -> void:
	var name := called.get_slice(":", 0)
	var what := called.get_slice(":", 1) if ":" in called else ""
	var tile := TILE if not far else Vector2i(640, 360)
	var across := 4 if not far else 3
	var sheet := Image.create(tile.x * across, tile.y * (12 / across), false, Image.FORMAT_RGB8)
	var plan: Dictionary = ACTS[name].duplicate()
	for seat in 2:
		game.fighters[seat].spawn(_middle + _along * float(plan.who[seat]) + Vector3.UP * 0.02, PI / 2 if seat == 0 else -PI / 2)
	game.fighters[2].spawn(_middle + _along * float(plan.third) + Vector3.UP * 0.02 if plan.has("third") else _away(), -PI / 2)
	act = {}
	if not far:
		_camera.make_current()
	for i in 24:
		await get_tree().process_frame
	var toy := what if what else String(plan.toy)
	if plan.has("lay"):
		_lay(what if what else String(plan.lay), 0.0)
	elif plan.has("drop"):
		var drops: ToyDrops = get_children().filter(func(node: Node) -> bool: return node is ToyDrops)[0]
		drops._begin()
		drops._next = 99.0
		drops.send(StringName(what if what else String(plan.drop)), _middle)
	elif toy and toy != "each":
		game.fighters[0].hand.take(_lay(toy, plan.who[0] + 0.5))
	if plan.has("also"):
		game.fighters[1].hand.take(_lay(String(plan.also), plan.who[1] - 0.5))
	game.fighters[0].facing += float(plan.get("face", 0.0))
	for i in 40:
		await get_tree().process_frame
	clock = 0.0
	act = plan
	while clock < from:
		await get_tree().process_frame
	for shot in 12:
		if toy == "each":
			var kind := Toy.KINDS[(shot / 2 + hold_from) % Toy.KINDS.size()]
			if shot % 2 == 0:
				if game.fighters[0].hand.toy:
					game.fighters[0].hand.toy.queue_free()
					game.fighters[0].hand.toy = null
				game.fighters[0].hand.take(_lay(kind, plan.who[0] + 0.5))
				plan.walk = []
			else:
				plan.walk = [[0.0, 99.0, 0, 1.0 if shot % 4 == 1 else -1.0, 0.0]]
			for i in 36:
				await get_tree().process_frame
		await RenderingServer.frame_post_draw
		var picture := get_viewport().get_texture().get_image()
		picture.convert(Image.FORMAT_RGB8)
		if not far:
			picture = picture.get_region(Rect2i(160, 0, 960, 720))
		picture.resize(tile.x, tile.y, Image.INTERPOLATE_LANCZOS)
		sheet.blit_rect(picture, Rect2i(Vector2i.ZERO, picture.get_size()), Vector2i(shot % across * tile.x, shot / across * tile.y))
		for i in every:
			await get_tree().process_frame
	sheet.save_jpg("res://shots/toys/%s%s.jpg" % [called.replace(":", "_"), "_far" if far else ""], 0.9)
	print("filmed ", called)
	act = {}
	for toy_ in Toy.all.duplicate():
		toy_.queue_free()
	for bit in get_tree().get_nodes_in_group(&"toy_bits"):
		bit.queue_free()
	for i in 10:
		await get_tree().process_frame


func _lay(kind: String, along: float) -> Toy:
	var toy := Toy.make(StringName(kind))
	toy.position = _middle + _along * along + Vector3.UP * 0.1
	game.add_child(toy)
	return toy


## Somewhere out of the picture for the third.
func _away() -> Vector3:
	var best := _middle
	for spot in game.arena.spawn_points():
		if spot.origin.distance_to(_middle) > best.distance_to(_middle):
			best = spot.origin
	return best
