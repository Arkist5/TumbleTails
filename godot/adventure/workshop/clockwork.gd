class_name Clockwork
extends Node3D
## An illustrated backdrop that moves on the same clock as the arena.
## All parts authored in world space, so even interlocking wheels can
## share a tooth through a rewind, a pause or a slow-motion close-up.

class Movement:
	var piece: MeshInstance3D
	var pivot: Vector3
	var axis: Vector3
	var rate: float
	var rocking := false
	var arc := 0.0

	func turn(at: float) -> void:
		var a := arc * sin(at * rate) if rocking else at * rate
		var frame := Basis(axis, a)
		piece.transform = Transform3D(frame, pivot - frame * pivot)


var parts: Dictionary[StringName, MeshInstance3D] = {}
var moves: Array[Movement] = []
var sunbeams: MeshInstance3D


func build(source: String, paint: ShaderMaterial, beams: ShaderMaterial = null) -> void:
	var scene := (load(source + ".glb") as PackedScene).instantiate()
	for old: MeshInstance3D in scene.find_children("*", "MeshInstance3D", true, false):
		var shaft := old.name == &"shafts" and beams != null
		var piece := Trinkets.mount(self, old.mesh, Vector3.ZERO, beams if shaft else paint, false)
		piece.name = old.name
		parts[old.name] = piece
		if shaft:
			sunbeams = piece
			sunbeams.extra_cull_margin = .5
	scene.free()
	var plan: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(source + ".json"))
	for kind in ["spin", "swing"]:
		for part: Dictionary in plan.get(kind, []):
			var motion := Movement.new()
			motion.piece = parts[part.name]
			motion.pivot = Vector3(part.pivot[0], part.pivot[1], part.pivot[2])
			motion.axis = Vector3(part.axis[0], part.axis[1], part.axis[2]).normalized()
			motion.rocking = kind == "swing"
			if motion.rocking:
				motion.rate = TAU / part.period
				motion.arc = part.amplitude
			else:
				motion.rate = part.speed
			moves.append(motion)
	pose(0.)


func pose(at: float) -> void:
	for motion in moves:
		motion.turn(at)
	if sunbeams:
		sunbeams.set_instance_shader_parameter(&"grow", at)


static func wash(path: String) -> ShaderMaterial:
	var colour := ShaderMaterial.new()
	colour.shader = load(path)
	return colour
