class_name TicketPunch
extends StrikeTarget
## Strike a press, punch a ticket. An uppercut of gold pops out of the slot,
## then the metal lever stays depressed until the next trip.

signal punched(who: Fighter)
signal remind(who: Fighter)

var car: Carriage
var counted := false
var missed := false
var _press: MeshInstance3D
var _prize: MeshInstance3D
var _beam: MeshInstance3D
var _stamp := 0.0


func build(parent: Carriage, shop: Trinkets, local: Vector3) -> void:
	car = parent
	car.add_child(self)
	position = local
	name = "TicketPunch"
	size_disc(.62, 1.24, Vector3.UP * .62)
	_press = shop.prop(self, &"punch", Vector3.ZERO, PI * .5 if local.z > 0 else 0.0, 1, false)
	_prize = shop.prop(self, &"ticket", Vector3.UP * 1.81, 0, 1.06, false)
	_beam = Trinkets.ring(self, Vector3.UP * .037, .85, .037, Trinkets.paint(Color.WHITE, .56, 0, .14, false))
	pressed.connect(_press_ticket)
	reset()


func reset() -> void:
	counted = false
	missed = false
	_stamp = 0.0
	enabled = true
	collision_layer = Layers.PROP
	_press.scale.y = 1.0
	_prize.show()
	tick(0.0, 0.0)


func _press_ticket(who: Fighter, move: StringName, _power: float, _where: Vector3, _way: Vector3) -> void:
	if not move in [&"punch", &"haymaker", &"dash"]:
		remind.emit(who)
		return
	counted = true
	enabled = false
	_stamp = .59
	punched.emit(who)


func tick(dt: float, time: float) -> void:
	if car.dropping:
		collision_layer = 0
		if enabled:
			missed = true
			enabled = false
	if not enabled and _stamp <= 0.0:
		return
	var beat := time * 3.3 + float(car.index)
	if enabled:
		_beam.set_instance_shader_parameter(&"glow", Color(.99,.61,.056,.43 + .28 * sin(beat)))
		_prize.position.y = 1.55 + .14 * sin(beat)
		_prize.rotation = Vector3(0, time * 2.0 - PI*.42, .13 * sin(beat * .79))
		_prize.scale = Vector3.ONE * 1.06
		return
	_stamp = maxf(0.0, _stamp - dt)
	var f := 1.0 - _stamp / .59
	_beam.set_instance_shader_parameter(&"glow", Color(.04,.76,.57,.44))
	_press.scale.y = 1.0 - .13 * sin(PI * minf(1.0,f*1.74)) - .05 * f
	_prize.position.y = 1.49 + f * 2.7
	_prize.rotation.y += dt * 14.0
	_prize.scale = Vector3.ONE * (1.0 + .45 * sin(PI * f) - .98 * smoothstep(.64,1.0,f))
	_prize.visible = _stamp > 0.0
