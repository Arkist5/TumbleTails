class_name ToyFx
extends Node3D
## Puffs, cream, soap, swooshes and flying bits for toys. One of these stands in the scene while toys are
## on; without one (in tests) every call quietly does nothing.

enum Goes { TUMBLE, BALLOON, LEAF }

const CREAM: Array = [Color("fffaf0"), Color("fff1d6"), Color("ffffff")]
const SOAP: Array = [Color("ffffff"), Color("bfeaff"), Color("ffc8ee"), Color("d9ffe9")]
const FART: Array = [Color("c9d98a"), Color("e3e9b4"), Color("b5c878")]
const DUST: Array = [Color("e9dcc4"), Color("fbf3e2"), Color("d8c7a8")]
const FROST: Array = [Color("ffffff"), Color("cdf3ff"), Color("8fdcff")]
const FIRE: Array = [Color("fff2a8"), Color("ffb52e"), Color("ff6a2e")]
const SMOKE: Array = [Color("f4efe6"), Color("d9d2c6"), Color("fffaf0")]
const GOLD: Array = [Color("ffd21f"), Color("fff2a8"), Color("ff9a2e")]

class Bit:
	var node: Node3D
	var speed: Vector3
	var spin: Vector3
	var age := 0.0
	var life := 1.0
	var goes := Goes.TUMBLE
	var floor_ := -999.0
	var size := Vector3.ONE


static var here: ToyFx

var bursts := Bursts.new()
var _bits: Array[Bit] = []
var _trails: Array[ToyTrail] = []
var _words := CanvasLayer.new()


func _enter_tree() -> void:
	here = self


func _exit_tree() -> void:
	if here == self:
		here = null


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(bursts)
	add_child(_words)
	for i in 4:
		var line := ToyTrail.new()
		_trails.append(line)
		add_child(line)


func clear() -> void:
	for bit in _bits:
		bit.node.queue_free()
	_bits.clear()


# ---- Bits -------------------------------------------------------------------------------

## A part of a toy goes its own way and is gone. Takes the node over from wherever it was.
static func scrap(node: Node3D, speed: Vector3, life := 1.1, goes := Goes.TUMBLE) -> void:
	if node == null:
		return
	if here == null:
		return
	var at := node.global_transform
	node.reparent(here, false)
	node.top_level = true
	node.visible = true
	node.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	node.global_transform = at
	if node is MeshInstance3D:
		(node as MeshInstance3D).set_instance_shader_parameter(&"flash", 0.0)
	var bit := Bit.new()
	bit.node = node
	bit.speed = speed
	bit.life = life
	bit.goes = goes
	bit.size = at.basis.get_scale()
	bit.spin = Vector3(randf_range(-7, 7), randf_range(-7, 7), randf_range(-7, 7))
	var ray := PhysicsRayQueryParameters3D.create(at.origin + Vector3.UP * 0.4, at.origin + Vector3.DOWN * 4.0, Layers.WORLD)
	var hit := here.get_world_3d().direct_space_state.intersect_ray(ray)
	if hit:
		bit.floor_ = hit.position.y + 0.14
	here._bits.append(bit)


func _process(delta: float) -> void:
	for i in range(_bits.size() - 1, -1, -1):
		var bit := _bits[i]
		bit.age += delta
		if bit.age >= bit.life or not is_instance_valid(bit.node):
			if is_instance_valid(bit.node):
				bursts.spray(Bursts.Kind.PUFF, DUST, 3, bit.node.global_position, Vector3.ZERO, 0.9, 0.5, 0.35, {size = 0.13, drag = 3.0, growth = 1.7})
				bit.node.queue_free()
			_bits.remove_at(i)
			continue
		_move(bit, delta)


func _move(bit: Bit, delta: float) -> void:
	var at := bit.node.global_position
	var fade := bit.age / bit.life
	var size := smoothstep(1.0, 0.72, fade)
	match bit.goes:
		Goes.TUMBLE:
			bit.speed.y -= 15.0 * delta
			if at.y < bit.floor_ and bit.speed.y < 0.0:
				at.y = bit.floor_
				bit.speed = Vector3(bit.speed.x * 0.6, -bit.speed.y * 0.5, bit.speed.z * 0.6)
				bit.spin *= 0.6
		Goes.BALLOON:
			# Zigzags about as the air rushes out, shrinking all the way.
			var t := bit.age * 9.0
			bit.speed = bit.speed.lerp(Vector3(sin(t * 1.3) * 5.5, 2.4 + 3.6 * sin(t * 0.9 + 1.0), cos(t * 1.1) * 5.5), 1.0 - exp(-9.0 * delta))
			bit.spin = Vector3(9, 13, 7) * (1.0 + sin(t))
			size = lerpf(1.0, 0.2, fade)
			if randf() < delta * 40.0:
				bursts.one(Bursts.Kind.PUFF, FART[randi() % 3], at, -bit.speed * 0.3, 0.4, {size = 0.09, drag = 3.0, growth = 2.0})
		Goes.LEAF:
			bit.speed = bit.speed.lerp(Vector3(sin(bit.age * 5.0) * 2.6, 1.6, cos(bit.age * 4.0) * 1.4), 1.0 - exp(-2.4 * delta))
			bit.spin = Vector3(sin(bit.age * 6.0), 2.0, cos(bit.age * 5.0)) * 2.0
	at += bit.speed * delta
	var turn := bit.node.global_basis.orthonormalized()
	var axis := bit.spin.normalized()
	if axis != Vector3.ZERO:
		turn = Basis(axis, bit.spin.length() * delta) * turn
	bit.node.global_transform = Transform3D(turn * Basis.from_scale(bit.size * maxf(size, 0.02)), at)


# ---- Swooshes and words -----------------------------------------------------------------

## A ribbon behind whatever `point` returns, until the time is up or it returns INF.
static func trail(point: Callable, seconds: float, colour: Color, wide: float) -> ToyTrail:
	if here:
		for line in here._trails:
			if line.is_free():
				line.chase(point, seconds, colour, wide)
				return line
	return null


static func shout(text: String, at: Vector3, colour: Color) -> void:
	if here:
		here._words.add_child(CallOut.new(text, colour, 0.42, at))


# ---- Bursts -----------------------------------------------------------------------------

static func poof(at: Vector3) -> void:
	if here:
		here.bursts.spray(Bursts.Kind.PUFF, DUST, 7, at, Vector3.ZERO, 1.8, 0.8, 0.45, {size = 0.24, drag = 3.4, growth = 1.7})
		here.bursts.spray(Bursts.Kind.STAR, GOLD, 4, at, Vector3.ZERO, 2.4, 2.4, 0.45, {size = 0.12, gravity = 7.0, spin = 7.0})


static func ring(at: Vector3, wide: float) -> void:
	if here:
		here.bursts.one(Bursts.Kind.RING, Color("fff3c4"), at + Vector3.UP * 0.2, Vector3.ZERO, 0.32, {size = wide * 0.35, growth = 3.2})
		for i in 12:
			var turn := i * TAU / 12.0
			here.bursts.one(Bursts.Kind.PUFF, DUST[i % 3], at, Vector3(sin(turn), 0.15, cos(turn)) * 4.2, 0.45, {size = 0.2, drag = 4.5, growth = 1.8})


static func cream(at: Vector3, way: Vector3, count: int) -> void:
	if here:
		here.bursts.spray(Bursts.Kind.PUFF, CREAM, count, at, way.normalized(), way.length(), 2.2, 0.6, {size = 0.13, drag = 1.2, gravity = 9.0, growth = 1.3})
		here.bursts.one(Bursts.Kind.FLASH, Color("fffaf0"), at, Vector3.ZERO, 0.14, {size = 0.6})


static func soap(at: Vector3, radius: float) -> void:
	if here == null:
		return
	here.bursts.one(Bursts.Kind.RING, Color("d8f4ff"), at, Vector3.ZERO, 0.26, {size = radius * 0.8, growth = 1.7})
	for i in 14:
		var turn := Vector3(randfn(0, 1), randfn(0, 1), randfn(0, 1)).normalized()
		here.bursts.one(Bursts.Kind.PUFF, SOAP[i % 4], at + turn * radius * 0.8, turn * 2.6, randf_range(0.25, 0.5), {size = 0.07, gravity = 5.0, drag = 2.0, growth = 0.6})


static func wind(at: Vector3) -> void:
	if here:
		here.bursts.spray(Bursts.Kind.PUFF, FART, 12, at, Vector3.ZERO, 3.2, 0.8, 0.7, {size = 0.26, drag = 3.6, growth = 2.1})
		here.bursts.one(Bursts.Kind.RING, Color("e8f0a8"), at, Vector3.ZERO, 0.3, {size = 0.4, growth = 3.6})


static func gust(at: Vector3, way: Vector3) -> void:
	if here:
		here.bursts.one(Bursts.Kind.RING, Color.WHITE, at, way * 2.0, 0.22, {size = 0.45, growth = 2.6})
		here.bursts.spray(Bursts.Kind.STREAK, [Color.WHITE], 7, at, way, 7.0, 0.8, 0.22, {size = 0.05, drag = 3.0, stretch = 6.0})


## A big round push of air.
static func pulse(at: Vector3, way: Vector3) -> void:
	if here:
		for i in 3:
			here.bursts.one(Bursts.Kind.RING, [Color("ffd21f"), Color.WHITE, Color("ff8a5c")][i], at + way * 0.5 * i, way * (3.0 + 2.0 * i), 0.3, {size = 0.4 + 0.15 * i, growth = 3.0, delay = 0.03 * i})
		here.bursts.spray(Bursts.Kind.STREAK, GOLD, 12, at, way, 10.0, 0.8, 0.25, {size = 0.06, drag = 3.0, stretch = 6.0})


static func bang(at: Vector3) -> void:
	if here == null:
		return
	here.bursts.one(Bursts.Kind.FLASH, Color("fff6d0"), at, Vector3.ZERO, 0.2, {size = 2.4})
	here.bursts.one(Bursts.Kind.RING, Color.WHITE, at, Vector3.ZERO, 0.4, {size = 0.7, growth = 5.0})
	here.bursts.spray(Bursts.Kind.STAR, FIRE, 24, at, Vector3.ZERO, 7.0, 4.6, 0.7, {size = 0.21, gravity = 9.0, drag = 1.2, spin = 9.0})
	here.bursts.spray(Bursts.Kind.PUFF, SMOKE, 18, at, Vector3.ZERO, 4.4, 2.0, 0.8, {size = 0.5, drag = 3.0, growth = 2.0})
	here.bursts.spray(Bursts.Kind.STREAK, FIRE, 12, at, Vector3.ZERO, 12.0, 3.6, 0.28, {size = 0.09, drag = 2.5, stretch = 7.0})


## What a rocket leaves behind it.
static func exhaust(at: Vector3, way: Vector3) -> void:
	if here:
		here.bursts.one(Bursts.Kind.PUFF, SMOKE[randi() % 3], at, way * 2.0 + Vector3(randfn(0, 0.4), randfn(0.4, 0.3), randfn(0, 0.4)), 0.55, {size = 0.2, drag = 3.0, growth = 2.2})
		here.bursts.one(Bursts.Kind.STAR, FIRE[randi() % 3], at, way * 5.0 + Vector3(randfn(0, 1), randfn(0, 1), randfn(0, 1)), 0.3, {size = 0.1, drag = 2.0, spin = 8.0})


static func sparks(at: Vector3, way: Vector3) -> void:
	if here:
		here.bursts.spray(Bursts.Kind.STREAK, FIRE, 2, at, way.normalized(), 4.0, 1.6, 0.22, {size = 0.03, gravity = 9.0, drag = 1.0, stretch = 5.0})


static func frost(at: Vector3, big: float) -> void:
	if here:
		here.bursts.one(Bursts.Kind.FLASH, Color("dff8ff"), at, Vector3.ZERO, 0.16, {size = 1.3 * big})
		here.bursts.one(Bursts.Kind.RING, Color("bff0ff"), at, Vector3.ZERO, 0.32, {size = 0.5 * big, growth = 3.4})
		here.bursts.spray(Bursts.Kind.STAR, FROST, int(14 * big), at, Vector3.ZERO, 4.6 * big, 2.6, 0.6, {size = 0.13, gravity = 7.0, drag = 1.4, spin = 7.0})
		here.bursts.spray(Bursts.Kind.PUFF, FROST, int(8 * big), at, Vector3.ZERO, 2.2 * big, 0.8, 0.6, {size = 0.28 * big, drag = 3.0, growth = 1.9})


static func frost_trail(at: Vector3) -> void:
	if here:
		here.bursts.one(Bursts.Kind.PUFF, FROST[randi() % 3], at, Vector3(randfn(0, 0.3), randfn(0, 0.3), randfn(0, 0.3)), 0.35, {size = 0.13, drag = 2.0, growth = 1.8})
		if randf() < 0.4:
			here.bursts.one(Bursts.Kind.STAR, Color.WHITE, at, Vector3(randfn(0, 0.8), randfn(0, 0.8), randfn(0, 0.8)), 0.4, {size = 0.09, gravity = 3.0, spin = 6.0})


static func glint(at: Vector3, colour: Color) -> void:
	if here:
		here.bursts.one(Bursts.Kind.STAR, colour, at, Vector3.UP * 0.5, 0.7, {size = 0.09, spin = 3.0})
