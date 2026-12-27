class_name ToyPress
extends Node3D
## A switch lives in each die. One light per paw per stroke. Two friends
## can hit in the same opening. A charged punch starts two lights at once.
## The third light cancels even a strike already on its way down.

signal warning
signal impact
signal lit(who: Fighter, point: Vector3, count: int)
signal caught(who: Fighter)

enum Stroke { OPEN, WARN, DROP, THUMP, RISE, STOP, ECHO }
enum Maker { RAM, BOAR, OWL }
const NAMES := ["ram","boar","owl"]
const LABELS := ["Ram","Boar","Owl"]
const LIFT := 4.55
const FALL := .23
const CLOSE := .37
const REBOUND := .83
const RADIUS := 2.20
const LAST_TAP := .11
const REACH := 2.15
const DIR := "res://adventure/factory/"
const RED := Color(1.,.27,.069,1.55)
const MINT := Color(.22,1.,.74,1.39)
const PLUM := Color(.78,.32,1.,1.65)
const HOT := Color(1.,.48,.037,1.72)

var slot: int
var label: String
var hard := false
var stroke := Stroke.OPEN
var lamps := 0
var height := LIFT
var clock := 0.
var due := 0.
var target := StrikeTarget.new()
var face: MeshInstance3D
var signal_light: MeshInstance3D
var dial: MeshInstance3D
var button := Node3D.new()
var cap: MeshInstance3D
var foot: MeshInstance3D
var lights: Array[MeshInstance3D] = []
var wool: RamWave
var surge := .0
var peck := false
var _jaw: MeshInstance3D
var _left: MeshInstance3D
var _right: MeshInstance3D
var _slide: MeshInstance3D
var _angle := -7.
var _open := 0.
var _time := 0.
var _span := 0.
var _flash := 0.
var _push := 0.
var _power_down := 0.
var _start := LIFT
var _low := .0
var _struck := false
var _hit_by: Array[Fighter] = []
var _shell: Array[MeshInstance3D] = []
var _veil := -1.


func build(art: Trinkets, slot_id: int, at: Vector3, yaw: float) -> void:
	slot = slot_id
	position = at
	rotation.y = yaw
	var kind: String = NAMES[slot]
	label = LABELS[slot]
	name = label
	face = art.prop(self,"press_" + kind)
	_left = art.prop(face,kind + "_L",Vector3(.702,2.27,1.568))
	_right = art.prop(face,kind + "_R",Vector3(-.702,2.27,1.568))
	_jaw = art.prop(face,kind + "_jaw",Vector3(.0,1.24,1.475))
	signal_light = art.prop(face,"press_signal")
	art.prop(face,"press_rod")
	_slide = art.prop(self,"press_slide")
	art.prop(self,"press_mount",Vector3.UP*7.47)
	_sight_lines()
	add_child(button)
	button.name = "Switch"
	foot = art.prop(button,"shutdown",Vector3.ZERO,.0,1.,false)
	cap = art.prop(button,"shutdown_cap",Vector3.UP*.68,.0,1.,false)
	for piece: MeshInstance3D in [cap,foot]:
		var live := Clockwork.wash(DIR + "button.gdshader")
		live.set_shader_parameter(&"halo",piece == foot)
		for i in piece.mesh.get_surface_count():
			var source := piece.mesh.surface_get_material(i) as BaseMaterial3D
			# Only the red lacquer changes. The power symbol and the
			# brass sockets keep their own colours when the line stops.
			if source and source.albedo_color.r > source.albedo_color.b * 2.:
				piece.set_surface_override_material(i,live)
	for i in 3:
		var lamp := art.prop(button,"shutdown_%d"%(i+1))
		lamp.material_override = Trinkets.paint(Color.WHITE,.23,.08,.0,false)
		lights.append(lamp)
	add_child(target)
	target.size_disc(.64,1.12,Vector3.UP*.56)
	target.pressed.connect(_swat)
	dial = make_dial(self,RADIUS,false)
	if slot == Maker.RAM:
		wool = RamWave.new()
		add_child(wool)
		wool.build()
	reset(false)


func _sight_lines() -> void:
	var finishes := {}
	for piece: MeshInstance3D in find_children("*","MeshInstance3D",true,false):
		_shell.append(piece)
		Trinkets.refinish(piece,DIR + "cutaway.gdshader",finishes,{socket=position})


static func make_dial(parent: Node3D, radius: float, picker: bool) -> MeshInstance3D:
	var lens := PlaneMesh.new()
	lens.size = Vector2.ONE * radius * (2./.934)
	var film := Clockwork.wash(DIR + "dial.gdshader")
	film.set_shader_parameter(&"picker",picker)
	var made := Trinkets.mount(parent,lens,Vector3.UP*.043,film,false)
	made.name = "Countdown"
	return made


func reset(difficult: bool) -> void:
	hard = difficult
	lamps = 0
	clock = 0.
	_flash = 0.
	_push = 0.
	_power_down = 0.
	_start = LIFT
	_low = 0.
	_struck = false
	peck = false
	surge = .0
	if wool:
		wool.stop()
	_angle = -7.
	_open = 0.
	_hit_by.clear()
	_change(Stroke.OPEN, [.98,2.89,4.33][slot] * (.84 if hard else 1.))
	pose(0.)


func stopped() -> bool:
	return lamps >= 3


func alert() -> bool:
	return stroke in [Stroke.WARN,Stroke.DROP,Stroke.THUMP,Stroke.ECHO]


func dangerous(ahead := 0.) -> bool:
	return stroke in [Stroke.THUMP,Stroke.DROP,Stroke.ECHO] or stroke == Stroke.WARN and due <= ahead


func double() -> bool:
	return slot == Maker.OWL and (hard or lamps > 0) and not peck and not stopped()


func revs() -> float:
	if slot != Maker.BOAR or stroke == Stroke.STOP:
		return .0
	if stroke == Stroke.WARN:
		return .4 * smoothstep(.0,.72,_time/_span)
	if stroke == Stroke.DROP:
		return lerpf(.4,1.,smoothstep(.0,.152,_time))
	return smoothstep(.0,.53,surge)


func ready_for(who: Fighter) -> bool:
	return target.enabled and not who in _hit_by


func distance(who: Fighter) -> float:
	var local := to_local(who.global_position)
	return Vector2(local.x,local.z).length() if absf(local.y) < 2.3 else INF


func _swat(who: Fighter, move: StringName, power: float, point: Vector3, _way: Vector3) -> void:
	if not ready_for(who):
		return
	_hit_by.append(who)
	var force := 2 if move == &"haymaker" and power >= 8.6 else 1
	var count := mini(force,3-lamps)
	lamps += count
	_flash = 1.
	_push = 1.
	if stopped():
		stop()
	else:
		var soon := .69 if hard else .925
		if stroke != Stroke.WARN or due > soon:
			_change(Stroke.WARN,soon)
			warning.emit()
	pose(.0)
	lit.emit(who,point,count)


func stop() -> void:
	_start = height
	_change(Stroke.STOP,.93)
	surge = .0
	peck = false
	if wool:
		wool.stop()
	target.enabled = false


func _change(next: Stroke, length: float) -> void:
	stroke = next
	_time = 0.
	_span = length
	due = length


func advance(dt: float, actors: Array[Fighter]) -> void:
	clock += dt
	_time += dt
	due = maxf(0.,_span-_time)
	_flash = maxf(.0,_flash-dt*3.3)
	_push = maxf(.0,_push-dt*3.67)
	surge = maxf(.0,surge-dt)
	if wool:
		wool.advance(dt,actors)
	if stroke == Stroke.DROP and not _struck and _time >= .152:
		# A soft toy jams the ram. Spring back sooner and leave space
		# for it to roll clear instead of pinning the ragdoll in steel.
		_struck = true
		_low = .0
		for who in actors:
			if who.state == Fighter.State.OUT or distance(who) > RADIUS+.12:
				continue
			_low = 1.15
			caught.emit(who)
		if wool:
			wool.begin(hard)
		if slot == Maker.BOAR:
			surge = 2.19 if hard else 1.94
		impact.emit()
	if due <= .0:
		match stroke:
			Stroke.OPEN:
				_change(Stroke.WARN, .975 if hard else 1.32)
				warning.emit()
			Stroke.WARN,Stroke.ECHO:
				_struck = false
				_low = .0
				_start = height
				_change(Stroke.DROP,FALL)
			Stroke.DROP:
				_change(Stroke.THUMP,.131 if _low > 0. else CLOSE)
			Stroke.THUMP:
				if double():
					peck = true
					_change(Stroke.ECHO,.67 if hard else .89)
					warning.emit()
				else:
					_hit_by.clear()
					_change(Stroke.RISE, REBOUND * (.81 if hard else 1.))
			Stroke.RISE:
				peck = false
				_change(Stroke.OPEN,[2.76,3.15,2.44][slot] * (.76 if hard else 1.))
	pose(dt)


func pose(dt: float) -> void:
	var t := 1. - due / _span
	var startle := .0
	var cover := 0.
	var heat := 0.
	var angle := -7.
	var gap := 1.21 + .96*sin(clock*4.3+slot)
	var bob := .052 * (cos(clock*2.68+slot*1.9)-1.)
	height = LIFT+bob
	var glow := Color(1.,.89,.68,.096)
	match stroke:
		Stroke.WARN:
			heat = t
			angle = 13.
			gap = 12. + 7.*t + 2.*sin(t*TAU*3.)
			height = LIFT + bob*(1.-t) - .29*smoothstep(.18,.9,t)
			glow = PLUM if double() else HOT if slot == Maker.BOAR else RED
			glow.a *= .72+.31*sin(t*TAU*4.)
			cover = smoothstep(.79,1.,t)
		Stroke.ECHO:
			# One short peck, with no opening between the strokes.
			height = lerpf(_low,3.16,smoothstep(.0,.53,t)) - .16*smoothstep(.62,1.,t)
			angle = 22. - 12.*sin(PI*t)
			gap = 24.*sin(PI*t)
			cover = 1.
			heat = t
			glow = PLUM
			glow.a *= .84+.32*sin(t*TAU*4.)
		Stroke.DROP:
			angle = 17.
			gap = 16.*(1.-t)
			height = maxf(_low, _start * (1.-t*t))
			cover = 1.
			heat = 1.
			glow = RED
		Stroke.THUMP:
			height = _low + sin(PI*t)*.092
			angle = 22.
			gap = 0.
			cover = 1.
			glow = RED
		Stroke.RISE:
			var spring := clampf(t*1.29,.0,1.)
			height = lerpf(_low,LIFT,smoothstep(.0,1.,spring)) + bob*t
			startle = sin(PI*t)
			angle = -7. - 13.*startle
			gap = 33.*startle
			cover = 1. - smoothstep(.14,.53,t)
		Stroke.STOP:
			height = lerpf(_start,LIFT,smoothstep(.0,.37,t))
			angle = -17.
			gap = 22.*sin(PI*t)+4.*(1.-t)
			_power_down = smoothstep(.0,.19,t)
			glow = MINT if stopped() else Color(1.,1.,1.,0.)
			glow.a *= .39 + .61*(1.-t)
	if dt > .0:
		_angle = lerpf(_angle,angle,1.-exp(-dt*27.))
		_open = lerpf(_open,gap,1.-exp(-dt*32.))
	# Mechanical travel and the two independent expressions.
	if height != _veil:
		_veil = height
		for piece in _shell:
			piece.set_instance_shader_parameter(&"grow",height)
	face.position.y = height
	_slide.position.y = 5.12 + .5*height
	_left.rotation.z = deg_to_rad(_angle)
	_right.rotation.z = -_left.rotation.z
	_jaw.rotation.x = deg_to_rad(_open)
	signal_light.set_instance_shader_parameter(&"glow",glow)
	dial.visible = stroke in [Stroke.WARN,Stroke.DROP,Stroke.ECHO]
	dial.set_instance_shader_parameter(&"heat",heat)
	dial.set_instance_shader_parameter(&"warn",2. if double() else 1. if peck else .0)
	button.position.y = -cover * 1.13
	cap.position.y = .68 - .16*maxf(_push,_power_down if stopped() else .0)
	cap.set_instance_shader_parameter(&"heat",_power_down if stopped() else .0)
	foot.set_instance_shader_parameter(&"heat",_power_down if stopped() else .0)
	for i in 3:
		var colour := Color(.24,.29,.34,.0)
		if i<lamps:
			colour = MINT if stopped() else Color(1.,.78,.19,1.29+.57*_flash)
		lights[i].set_instance_shader_parameter(&"glow",colour)
	target.enabled = stroke == Stroke.OPEN or stroke == Stroke.WARN and due > LAST_TAP
