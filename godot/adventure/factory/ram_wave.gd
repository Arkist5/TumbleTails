class_name RamWave
extends Node3D
## The Ram spits out a roll of wool on impact. The active edge, the
## rendered braid, both jump prompts and the rope on tape share one clock.

signal crossed(who: Fighter, clean: bool, held: bool, at: Vector3, way: Vector3)

const START := 2.20
const EDGE := 5.90
const STEP := .37
const CORD := .19
const DIR := "res://adventure/factory/"

var braid: MeshInstance3D
var radius := 0.
var clock := 0.
var live := false
var _passed: Array[Fighter] = []
var _pause := .225
var _span := .776


func build() -> void:
	var mat := Clockwork.wash(DIR + "wool.gdshader")
	mat.set_shader_parameter(&"first_m",START)
	mat.set_shader_parameter(&"last_m",EDGE)
	braid = Trinkets.ring(self,Vector3.ZERO,1.,CORD,mat,192)
	(braid.mesh as TorusMesh).ring_segments = 12
	braid.extra_cull_margin = 5.4
	stop()


func stop() -> void:
	clock = .0
	radius = .0
	live = false
	_passed.clear()
	braid.hide()
	braid.set_instance_shader_parameter(&"grow",.0)


func begin(hard: bool) -> void:
	stop()
	_pause = .146 if hard else .225
	_span = .625 if hard else .776
	live = true


func eta(who: Fighter) -> float:
	if not live or who in _passed:
		return INF
	var gap := (who.driver.global_position-global_position).slide(Vector3.UP).length()
	if gap > EDGE+.45 or gap < START-CORD:
		return INF
	return _pause + _span * inverse_lerp(START,EDGE,gap) - clock


func advance(dt: float, actors: Array[Fighter]) -> void:
	if not live:
		return
	clock += dt
	if clock < _pause:
		return
	var t := clampf((clock-_pause)/_span,.0,1.)
	var behind := maxf(START,radius) - CORD
	radius = lerpf(START,EDGE,t)
	braid.show()
	braid.set_instance_shader_parameter(&"grow",t)
	for who in actors:
		if who.state != Fighter.State.ACTIVE or who in _passed:
			continue
		var at := who.driver.global_position
		var way := (at - global_position).slide(Vector3.UP)
		var reach := way.length()
		if reach < behind or reach > radius+CORD:
			continue
		var deck := FactoryFloor.height(at)
		if deck == -INF or deck > .61 or at.y < deck-.13:
			continue
		_passed.append(who)
		var clear := at.y-deck >= STEP or who.roll > .06
		var braced := who.is_guarding()
		var contact := Vector3(at.x,deck+.18,at.z)
		crossed.emit(who,clear,braced,contact,way.normalized())
	if t >= 1.:
		stop()
