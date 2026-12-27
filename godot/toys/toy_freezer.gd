class_name ToyFreezer
extends Toy
## Freeze ray: one zap and somebody is an ice cube, to be kicked about like a puck. A zap that hits the
## floor instead leaves it slippery.

var _shot := false
var _kick := 0.0


func build() -> void:
	title = "Freeze ray!"
	hue = Color("8fe6ff")
	uses = ToyTuning.FREEZER.uses
	art.add_child(ToyArt.part(&"freezer"))
	art.add_child(ToyArt.part(&"freezer_glow"))
	level = true
	fit = Transform3D(Basis.IDENTITY, Vector3(0, 0, 0.02))
	rest = Transform3D(Basis(Vector3.RIGHT, -PI / 2), Vector3.UP * 0.36)
	_add_can(0.26, 1.0)


func pose() -> StringName:
	return &"toy_aim"


func pace() -> float:
	return 0.55 if busy else 1.0


func agility() -> float:
	return 0.4 if busy else 1.0


func begin() -> void:
	_shot = false
	user.motion.play(&"toy_zap", SIDE)


func use(_dt: float, _down: bool) -> void:
	var t: Dictionary = ToyTuning.FREEZER
	if clock >= t.load and not _shot:
		_shot = true
		uses -= 1
		_kick = 1.0
		var way := user.hand.aim(8.5, 0.3)
		user.facing = atan2(way.x, way.z)
		var frost := ToyFrost.new(user, way * float(t.speed) + Vector3.UP * 0.4)
		frost.position = user.center() + way * 0.6 + Vector3.UP * 0.12
		user.get_parent().add_child(frost)
		user.driver.flow -= way * 1.2
		Bus.swung.emit(user, move_id())
		Bus.arena_moment.emit(&"toy_freeze_zap", frost.position, 0.7)
	if clock >= t.recover:
		finish()


func show_off(delta: float) -> void:
	_kick = move_toward(_kick, 0.0, delta * 4.0)
	var squeeze := 0.0
	if busy and not _shot:
		squeeze = smoothstep(0.0, ToyTuning.FREEZER.load, clock)
	for part: Node3D in art.get_children():
		part.position.z = -0.14 * _kick * _kick
		part.rotation.x = -0.5 * _kick * _kick
		part.scale = Vector3(1.0 + 0.1 * squeeze, 1.0 + 0.1 * squeeze, 1.0 - 0.12 * squeeze + 0.12 * sin(_kick * PI))
	(art.get_child(1) as MeshInstance3D).set_instance_shader_parameter(&"flash", 0.25 + 0.75 * maxf(squeeze, _kick))
