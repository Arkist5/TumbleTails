class_name RumbleColumn
extends AnimatableBody3D
## One basalt column. It knows its resting height and adds up what is moving it: a slide to a new
## height, a wave passing under it, a rune sinking under a stomp, and at last the long way down.

enum State { STANDING, SHAKING, FALLING, GONE }

const WORLD := 1
## A wave: how far it dips, how high it shoots, and how long each part takes.
const DIP := 0.45
const SHOOT := 1.2
const COIL := 1.0
const RISE := 0.13
const SETTLE := 1.1
const DROP := 16.0

var index := 0
var cell := Vector2i.ZERO
var id: StringName
var is_rune := false
var state := State.STANDING
## Height it stands at when nothing pushes it.
var rest := 0.0
var height := 0.0
## Glow of a passing wave and of cracks, 0..1, for the look.
var glow := 0.0
var warn := 0.0
## Only a wave that is really under somebody can throw them; the arena asks once at the top.
var wave_force := 0.0
var lean := Vector3.BACK

var _home := Vector3.ZERO
var _from := 0.0
var _slide := 0.0
var _slide_time := 0.0
## Seconds since the wave reached the top of its throw. Before that it is negative.
var _wave := INF
var _press := 0.0
var _fallen := 0.0
var _seed := 0.0
var _parts: Array[MeshInstance3D] = []
var _holder: Node3D
var _shown := Vector2(-1, -1)
var _still := false


func setup(number: int, chunk: Dictionary, shape: Shape3D, art: Node3D) -> void:
	index = number
	id = StringName(chunk.id)
	name = String(id)
	cell = Vector2i(chunk.q, chunk.r)
	is_rune = chunk.rune
	_home = Vector3(chunk.x, 0.0, chunk.z)
	_seed = float(hash(chunk.id) % 100)
	lean = Vector3(chunk.x, 0, chunk.z).normalized() if cell != Vector2i.ZERO else Vector3.BACK
	sync_to_physics = false
	collision_layer = WORLD
	collision_mask = 0
	var grip := PhysicsMaterial.new()
	grip.friction = 0.9
	physics_material_override = grip
	var holder := CollisionShape3D.new()
	holder.shape = shape
	add_child(holder)
	_holder = art
	add_child(art)
	for part: MeshInstance3D in art.find_children("*", "MeshInstance3D", true, false):
		_parts.append(part)


func stand(at: float) -> void:
	state = State.STANDING
	rest = at
	_from = at
	_slide = 0.0
	_wave = INF
	_press = 0.0
	_fallen = 0.0
	wave_force = 0.0
	warn = 0.0
	glow = 0.0
	visible = true
	collision_layer = WORLD
	_holder.position = Vector3.ZERO
	_holder.rotation = Vector3.ZERO
	height = at
	global_transform = Transform3D(Basis.IDENTITY, _home + Vector3.UP * at)
	PhysicsServer3D.body_set_state(get_rid(), PhysicsServer3D.BODY_STATE_TRANSFORM, global_transform)
	reset_physics_interpolation()
	_still = false
	_show()


## Slide to a new resting height, starting after `delay`.
func slide_to(goal: float, delay: float, seconds: float) -> void:
	if state >= State.FALLING:
		return
	_from = rest
	rest = goal
	_slide_time = seconds
	_slide = seconds + delay
	_still = false


func is_sliding() -> bool:
	return _slide > 0.0


## A wave will throw this column upward `after` seconds from now. force 1 is right beside the rune.
func ripple(after: float, force: float) -> void:
	if state >= State.FALLING:
		return
	_wave = -after
	wave_force = force
	_still = false


func press() -> void:
	_press = 1.0
	_still = false


func shake(amount: float) -> void:
	if state >= State.FALLING:
		return
	state = State.SHAKING
	warn = amount
	_still = false


func fall() -> void:
	if state < State.FALLING:
		state = State.FALLING
		_fallen = 0.0
		_still = false


## Moves the column by one tick. True on the very tick a wave throws it.
func advance(dt: float) -> bool:
	if _still:
		return false
	if state == State.FALLING:
		_plunge(dt)
		return false
	var thrown := false
	var at := rest
	if _slide > 0.0:
		_slide = maxf(0.0, _slide - dt)
		var share := 1.0 - minf(_slide / _slide_time, 1.0)
		at = lerpf(_from, rest, share * share * share * (share * (share * 6.0 - 15.0) + 10.0))
	if _wave < INF:
		var was := _wave
		_wave += dt
		thrown = was < -RISE and _wave >= -RISE
		at += _wave_height(_wave) * wave_force
		glow = _wave_glow(_wave) * wave_force * wave_force
		if _wave > SETTLE:
			_wave = INF
			wave_force = 0.0
			glow = 0.0
	if _press > 0.0:
		_press = maxf(0.0, _press - dt * 0.8)
		at -= 0.26 * sin(_press * PI) * _press
	height = at
	var to := _home + Vector3.UP * at
	if to != position:
		position = to
	if state == State.SHAKING:
		var t := Time.get_ticks_msec() * 0.001 + _seed
		var size := 0.01 + 0.035 * warn * warn
		_holder.position = Vector3(sin(t * 47.0), sin(t * 61.0) * 0.5, sin(t * 53.0 + 1.0)) * size
	elif is_sliding():
		var t := Time.get_ticks_msec() * 0.001 + _seed
		_holder.position = Vector3(sin(t * 51.0), 0, sin(t * 57.0 + 1.0)) * 0.014
	else:
		_holder.position = Vector3.ZERO
		_still = _wave == INF and _press == 0.0
	_show()
	return thrown


## Pressed down like a spring, let go, then a couple of soft bounces.
static func _wave_height(t: float) -> float:
	if t < -COIL:
		return 0.0
	if t < -RISE:
		var share := (t + COIL) / (COIL - RISE)
		return -DIP * smoothstep(0.0, 1.0, share) + sin(t * 70.0) * 0.018 * share
	if t < 0.0:
		return lerpf(-DIP, SHOOT, 1.0 - pow(1.0 - (t + RISE) / RISE, 2.0))
	var left := 1.0 - t / SETTLE
	return SHOOT * cos(t * 7.6) * left * left * left


static func _wave_glow(t: float) -> float:
	if t < 0.0:
		return smoothstep(-COIL - 0.2, -RISE, t)
	return 1.0 - smoothstep(0.0, SETTLE * 0.8, t)


## It hangs for a moment, so anyone aboard has one last jump.
func _plunge(dt: float) -> void:
	_fallen += dt
	var gone := maxf(0.0, _fallen - 0.18)
	height = rest - 0.05 * minf(_fallen / 0.18, 1.0) - gone * gone * DROP * 0.5 * smoothstep(0.0, 0.7, gone)
	var tilt := Basis(Vector3.UP.cross(lean).normalized(), smoothstep(0.1, 1.6, _fallen) * 0.3)
	global_transform = Transform3D(tilt, _home + Vector3.UP * height + lean * gone * gone * 0.5)
	warn = maxf(0.0, warn - dt * 0.6)
	_holder.position = Vector3.ZERO
	_show()
	if gone > 1.9:
		state = State.GONE
		visible = false
		collision_layer = 0
		_still = true


func _show() -> void:
	var now := Vector2(glow, warn)
	if now.is_equal_approx(_shown):
		return
	_shown = now
	for part in _parts:
		part.set_instance_shader_parameter(&"glow", glow)
		part.set_instance_shader_parameter(&"warn", warn)
