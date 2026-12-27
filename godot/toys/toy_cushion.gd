class_name ToyCushion
extends Toy
## Whoopee cushion: put it down, step back, look innocent. It does not care who sits on it.

var _placed := false
var _look: MeshInstance3D
var _fresh := 1.0


func build() -> void:
	title = "Whoopee cushion!"
	hue = Color("ff7fa8")
	uses = ToyTuning.CUSHION.uses
	_look = ToyArt.part(&"cushion")
	art.add_child(_look)
	fit = Transform3D(Basis(Vector3.UP, -PI / 2) * Basis(Vector3.RIGHT, 0.0), Vector3(0.0, 0.03, 0.1))
	level = true
	rest = Transform3D.IDENTITY
	_add_can(0.4, 0.24)


func pose() -> StringName:
	return &"toy_box"


func pace() -> float:
	return 0.25 if busy else 1.0


func agility() -> float:
	return 0.3 if busy else 1.0


func begin() -> void:
	_placed = false
	user.motion.play(&"toy_set_down", SIDE)


func use(_dt: float, _down: bool) -> void:
	var t: Dictionary = ToyTuning.CUSHION
	if clock >= t.load and not _placed:
		_placed = true
		var ahead := user.global_position + user.forward() * 0.85
		var floor_ := user.driver.look(ahead + Vector3.UP * 0.9, ahead + Vector3.DOWN * 1.2)
		if floor_.is_empty():
			# Nothing there to put it on. Down it goes, wasted.
			ahead = user.global_position + user.forward() * 0.35
			floor_ = user.driver.look(ahead + Vector3.UP * 0.9, ahead + Vector3.DOWN * 1.2)
		if floor_:
			uses -= 1
			_fresh = 0.0
			user.get_parent().add_child(ToyPad.new(user, floor_))
			Bus.arena_moment.emit(&"toy_cushion_down", floor_.position, 0.4)
	if clock >= t.recover:
		finish()


func show_off(delta: float) -> void:
	_fresh = minf(1.0, _fresh + delta * 2.6)
	var size := maxf(0.05, Look.ease_back(maxf(0.0, _fresh * 1.6 - 0.6)))
	_look.scale = Vector3.ONE * size
	_look.visible = uses > 0


func come_undone() -> void:
	if uses > 0:
		Bus.arena_moment.emit(&"toy_cushion_leak", art.global_position, 0.6)
		ToyFx.scrap(_look, Vector3.UP * 4.5, 1.3, ToyFx.Goes.BALLOON)
