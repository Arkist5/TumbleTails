class_name SiegeLook
extends Node3D
## The pastry shop's rolling pin and piping gun. All motion comes from pose(),
## so a paused round or a replay can show the same wind-up and recoil.

const GLB := "res://modes/castle/meshes/siege.glb"
const ROLLER := 0.55
const AXLE := 0.65
const TYRE := 0.20
const TRACK := 0.331
const GUN := 1.15
const NECK := -0.505
const COIL := 0.28

static var _meshes: Dictionary[StringName, Mesh] = {}

var _kind: StringName
var _colour: Color
var _barrel: Node3D
var _wheels: Array[MeshInstance3D] = []
var _button: MeshInstance3D
var _spring: MeshInstance3D
var _lamps: Array[MeshInstance3D] = []
var _heat := -1.0
var _last := Vector4.INF
var _pitch := 0.0


static func _open() -> void:
	if _meshes or not ResourceLoader.exists(GLB):
		return
	var scene := (load(GLB) as PackedScene).instantiate()
	for piece: MeshInstance3D in scene.find_children("*", "MeshInstance3D", true, false):
		_meshes[piece.name] = piece.mesh
	scene.free()


func _piece(called: StringName, on: Node3D, glazed := false, shadow := true) -> MeshInstance3D:
	var paint := CastleLook.shared("siege_glaze" if glazed else "sweet")
	var piece := CastleLook.show_mesh(_meshes[called], paint, shadow)
	piece.name = called
	on.add_child(piece)
	if glazed:
		piece.set_instance_shader_parameter(&"ribbon", _colour)
		_lamps.append(piece)
	return piece


## Build a single toy. Both face +Z. A puff trails its peak, a splat lies on XZ.
func setup(kind: StringName, side: int) -> void:
	_open()
	if _meshes.is_empty():
		return
	_kind = kind
	_colour = Look.SIDES[clampi(side, 0, 1)]
	if kind == &"puff":
		_piece(&"Puff", self)
		return
	if kind == &"splat":
		_piece(&"Splat", self, false, false)
		return
	_barrel = Node3D.new()
	_barrel.name = "Barrel"
	add_child(_barrel)
	if kind == &"pin":
		_piece(&"Yoke", self)
		_piece(&"Roller", _barrel)
		_piece(&"Sash", _barrel, true)
		for z: float in [-TRACK, TRACK]:
			var wheel := _piece(&"Axle", self)
			wheel.position = Vector3(0, TYRE, z)
			_wheels.append(wheel)
	elif kind == &"cannon":
		_piece(&"Carriage", self)
		_piece(&"Bag", _barrel)
		_piece(&"Bow", _barrel, true)
		_spring = _piece(&"Spring", _barrel)
		_spring.position.z = NECK
		_button = _piece(&"Button", _barrel, true)
	pose(1.0, 0.0, 0.0, 0.0)


## Distance is travel down the ramp in metres. Other inputs run from zero to one.
func pose(ready: float, charge: float, distance: float, kick: float, pitch := 0.0) -> void:
	var state := Vector4(ready, charge, distance, kick)
	if not _barrel or (state == _last and _pitch == pitch):
		return
	_last = state
	_pitch = pitch
	var rolling := _kind == &"pin" and distance > 0.0
	var heat := 1.0 if rolling or ready >= 1.0 or charge > 0.0 else 0.76 * ready
	heat = maxf(heat + 0.65 * charge, 1.65 * kick)
	if _heat != heat:
		_heat = heat
		for lamp in _lamps:
			lamp.set_instance_shader_parameter(&"heat", heat)
	if _kind == &"pin":
		# Maple and little wheels turn independently. The suspension gives
		# under the pull, then the barrel squashes against the wall.
		var spin := distance / ROLLER - 0.39 * charge
		var squash := Vector3(1.0, 1.0 - 0.046 * charge + 0.038 * kick, 1.0 - 0.12 * kick)
		var hub := Vector3(0, AXLE - 0.026 * charge, -0.038 * kick)
		_barrel.transform = Transform3D(Basis(Vector3.RIGHT, spin).scaled(squash), hub)
		for wheel in _wheels:
			wheel.rotation.x = distance / TYRE
	elif _kind == &"cannon":
		# The collar stays at the firing point while the spring draws back.
		# Kick compresses the spring and tips the star nozzle up.
		var gap := 0.15 + (0.13 * ready + 0.054 * charge) * (1.0 - kick)
		_button.position.z = NECK - gap
		_spring.scale.z = gap / COIL
		var bulge := 1.0 + 0.055 * charge - 0.035 * kick
		var aim := Basis(Vector3.RIGHT, -pitch - 0.085 * kick).scaled_local(Vector3(bulge, bulge, 1.0))
		_barrel.transform = Transform3D(aim, Vector3(0, GUN, -0.166 * kick))
