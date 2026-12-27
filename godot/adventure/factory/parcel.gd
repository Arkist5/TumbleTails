class_name PrizeParcel
extends Node3D
## Each gold star is part of a real wooden panel. The six sides break
## cleanly away, turn independently, bounce and slide on the belts.

signal opened(who: Fighter, point: Vector3)

const LIFE := 3.1
const HALF := .725

var slot: int
var target := StrikeTarget.new()
var sealed: MeshInstance3D
var panels: Array[RigidBody3D] = []
var broken := false
var clock := .0
var _origins: Array[Vector3] = []
var _art: Array[MeshInstance3D] = []


func build(art: Trinkets, diagram: Dictionary, number: int, at: Vector3, yaw: float) -> void:
	slot = number
	name = "Parcel%d"%slot
	position = at + Vector3.UP*HALF
	rotation.y = yaw
	sealed = art.prop(self,"crate")
	add_child(target)
	target.size_box(Vector3(1.4,1.45,1.4))
	target.pressed.connect(_crack)
	var wood := PhysicsMaterial.new()
	wood.bounce = .39
	wood.friction = .71
	for key: String in diagram.crate.pieces:
		var pivot: Array = diagram.origins[key]
		var p := Vector3(pivot[0],pivot[1],pivot[2])
		_origins.append(p)
		var part := RigidBody3D.new()
		part.name = "Panel"
		part.freeze = true
		part.mass = .68
		part.physics_material_override = wood
		part.collision_layer = 0
		part.collision_mask = 0
		part.linear_damp = .23
		part.angular_damp = .84
		part.hide()
		add_child(part)
		var radius := p.normalized().abs()
		Playset.block(part, Vector3.ZERO, Vector3.ONE*1.24-radius*1.101)
		_art.append(art.prop(part,key))
		panels.append(part)
	reset()


func reset() -> void:
	clock = 0.
	broken = false
	target.enabled = true
	target.collision_layer = Layers.PROP
	sealed.show()
	for i in panels.size():
		var part := panels[i]
		part.hide()
		part.freeze = true
		part.collision_mask = 0
		part.transform = Transform3D(Basis.IDENTITY,_origins[i])
		part.linear_velocity = Vector3.ZERO
		part.angular_velocity = Vector3.ZERO
		_art[i].scale = Vector3.ONE


func _crack(who: Fighter, _move: StringName, power: float, point: Vector3, way: Vector3) -> void:
	if broken:
		return
	broken = true
	target.enabled = false
	target.collision_layer = 0
	sealed.hide()
	var dice := RandomNumberGenerator.new()
	dice.seed = 39 + slot * 103
	for i in panels.size():
		var part := panels[i]
		var out := global_basis * _origins[i].normalized()
		var lift := dice.randf_range(3.65,6.48)
		var push := dice.randf_range(2.45,4.73)
		var roll := Vector3(dice.randf_range(-1.,1.),dice.randf_range(-1.,1.),dice.randf_range(-1.,1.))
		part.collision_mask = Layers.WORLD
		part.show()
		part.freeze = false
		part.sleeping = false
		part.linear_velocity = out*push + Vector3.UP*lift + way*minf(power*.41,5.4)
		part.angular_velocity = (roll + out.cross(way)) * 6.35
		part.reset_physics_interpolation()
	opened.emit(who,point)


func advance(dt: float) -> void:
	if not broken or clock >= LIFE:
		return
	clock += dt
	if clock > LIFE-.63:
		for i in panels.size():
			if clock >= LIFE:
				panels[i].hide()
				panels[i].freeze = true
				panels[i].collision_mask = 0
			else:
				_art[i].scale = Vector3.ONE * maxf(.004,1.-smoothstep(LIFE-.63,LIFE,clock))
