class_name PlushPuppet
extends Node3D
## Articulated, hand-sewn characters with their own painted dye, pile length
## and local shade. Keep every authored joint and its parent intact. The
## game can pose the puppet, then the replay can play those same joints back.

const WORKSHOP := "res://adventure/workshop/"
const NAP := "res://animals/fur/strands.png"
var bones: Dictionary[StringName, MeshInstance3D] = {}
var rest: Dictionary[StringName, Transform3D] = {}
var _short: ShaderMaterial
var _roots: ShaderMaterial
var _shells: Array[ShaderMaterial] = []
var _sea := false
var _scarf := Color.WHITE
var _passes := -1


func sew(file: String, soft: Array, seagoing := false, scarf := Color.WHITE) -> void:
	_sea = seagoing
	_scarf = scarf
	_short = _ink("puppet")
	_roots = _ink("puppet")
	for n in (4 if _sea else 6):
		_shells.append(_ink("down"))
	set_quality(2)
	add_to_group(&"quality")
	var figure := (load(file) as PackedScene).instantiate()
	add_child(figure)
	for mesh: MeshInstance3D in figure.find_children("*","MeshInstance3D",true,false):
		bones[mesh.name] = mesh
		rest[mesh.name] = mesh.transform
		mesh.extra_cull_margin = .51
		mesh.material_override = _roots if String(mesh.name) in soft else _short
		mesh.set_instance_shader_parameter(&"heat",0.)
		mesh.set_instance_shader_parameter(&"glow",Color(1.,1.,1.,0.))


func _ink(effect: String) -> ShaderMaterial:
	var finish := ShaderMaterial.new()
	finish.shader = load(WORKSHOP + effect + ".gdshader")
	finish.set_shader_parameter(&"strands",load(NAP))
	finish.set_shader_parameter(&"seagoing",_sea)
	finish.set_shader_parameter(&"scarf",_scarf)
	return finish


func set_quality(level: int) -> void:
	var passes: int = [0,2 if _sea else 3,_shells.size()][clampi(level,0,2)]
	if _passes == passes:
		return
	_passes = passes
	var paint := _roots
	for i in _shells.size():
		var shell := _shells[i]
		shell.set_shader_parameter(&"layer", (i + 1.) / (passes + .29))
		paint.next_pass = shell if i < passes else null
		paint = shell


func tint(colour: Color) -> void:
	for mesh in bones.values():
		mesh.set_instance_shader_parameter(&"glow",colour)


func turn(key: StringName, delta: Basis) -> void:
	bones[key].basis = rest[key].basis * delta
