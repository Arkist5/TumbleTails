class_name ToyPie
extends Toy
## Cream pie. You know what it is for. Another one turns up in the paw until the kitchen runs out.

var _thrown := false
var _fresh := 1.0
var _tin: MeshInstance3D
var _cream: MeshInstance3D


func build() -> void:
	title = "Cream pie!"
	hue = Color("fff0c8")
	uses = ToyTuning.PIE.uses
	_tin = ToyArt.part(&"pie_tin")
	_cream = ToyArt.part(&"pie_cream")
	art.add_child(_tin)
	art.add_child(_cream)
	level = true
	fit = Transform3D(Basis.IDENTITY, Vector3(0, 0.1, 0.02))
	rest = Transform3D(Basis.IDENTITY, Vector3.UP * 0.02)
	_add_can(0.3, 0.42)


func pose() -> StringName:
	return &"toy_tray"


func pace() -> float:
	return 0.6 if busy else 1.0


func agility() -> float:
	return 0.5 if busy else 1.0


func begin() -> void:
	_thrown = false
	user.motion.play(&"toy_toss", SIDE)


func use(_dt: float, _down: bool) -> void:
	var t: Dictionary = ToyTuning.PIE
	if clock >= t.load and not _thrown:
		_thrown = true
		uses -= 1
		_fresh = 0.0
		var way := user.hand.aim(8.0, 0.36)
		user.facing = atan2(way.x, way.z)
		var shot := ToyPieShot.new(user, way * (t.speed + clampf(user.driver.flow.dot(way), 0.0, 4.0) * 0.4) + Vector3.UP * t.up)
		shot.position = user.center() + way * 0.55 + Vector3.UP * 0.5
		user.get_parent().add_child(shot)
		Bus.swung.emit(user, move_id())
	if clock >= t.recover:
		finish()


## The next one pops up out of nowhere, as pies do.
func show_off(delta: float) -> void:
	if busy and _thrown and clock < ToyTuning.PIE.recover - 0.12:
		art.visible = false
		return
	art.visible = uses > 0 or not _thrown
	_fresh = minf(1.0, _fresh + delta * 4.5)
	art.scale = Vector3.ONE
	var size := Look.ease_back(_fresh)
	for part: Node3D in [_tin, _cream]:
		part.scale = Vector3.ONE * maxf(0.05, size)


## The last tin rolls off on its edge.
func come_undone() -> void:
	art.visible = true
	_cream.visible = false
	ToyFx.cream(art.global_position, Vector3.UP * 2.0, 5)
	ToyFx.scrap(_tin, Vector3(randf_range(-2, 2), 4.0, randf_range(-2, 2)), 0.7)
