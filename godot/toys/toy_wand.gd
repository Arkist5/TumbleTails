class_name ToyWand
extends Toy
## Bubble wand: breathe in, blow, and a bubble wobbles off to swallow somebody whole.

var _film: MeshInstance3D
var _blown := false
var _dip := 0.0


func build() -> void:
	title = "Bubble wand!"
	hue = Color("ff9ccb")
	uses = ToyTuning.WAND.uses
	art.add_child(ToyArt.part(&"wand"))
	_film = ToyArt.soap_film(0.3)
	_film.position = Vector3.UP * 0.83
	art.add_child(_film)
	fit = Transform3D(Basis(Vector3.RIGHT, 0.25), Vector3.ZERO)
	rest = Transform3D(Basis.IDENTITY, Vector3.UP * 0.36)
	_add_can(0.24, 0.9)


func pose() -> StringName:
	return &"toy_box" if not busy else &"toy_box"


func pace() -> float:
	return 0.5 if busy else 1.0


func agility() -> float:
	return 0.6 if busy else 1.0


func begin() -> void:
	_blown = false
	user.motion.play(&"toy_blow", SIDE)
	Bus.arena_moment.emit(&"toy_bubble_breath", user.center(), 0.3)


func use(_dt: float, _down: bool) -> void:
	var t: Dictionary = ToyTuning.WAND
	if clock >= t.load and not _blown:
		_blown = true
		uses -= 1
		_dip = 0.0
		var way := user.hand.aim(6.5, 0.4)
		user.facing = atan2(way.x, way.z)
		var bubble := ToyBubble.new(user, way * t.speed + user.driver.flow * 0.35)
		bubble.position = user.center() + way * 0.75 + Vector3.UP * 0.25
		user.get_parent().add_child(bubble)
		Bus.swung.emit(user, move_id())
		Bus.arena_moment.emit(&"toy_bubble", bubble.position, 0.6)
	if clock >= t.recover:
		finish()


func show_off(delta: float) -> void:
	_dip = minf(1.0, _dip + delta * 3.0)
	var swell := smoothstep(0.1, ToyTuning.WAND.load, clock) if busy and not _blown else 0.0
	_film.visible = _dip > 0.35
	_film.scale = Vector3(1, 1, 1) * lerpf(0.6, 1.0, _dip) * (1.0 + 0.1 * swell)
	_film.position.z = swell * 0.12
