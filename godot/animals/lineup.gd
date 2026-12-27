extends Node3D
## Every animal at once. Line-up: two rows, breathing and waving, one mood after another.
## Expressions: one animal's face in every mood. Left and right change what is shown, space changes view.

@export var expressions := false
@export var animal := 0
## Eight of them from about 12 m, as in a fight.
@export var far := false

var _skins: Array[AnimalSkin] = []
var _camera := Camera3D.new()
var _time := 0.0


func _ready() -> void:
	add_child(Studio.new())
	add_child(_camera)
	_fill()


func _fill() -> void:
	for child in get_children():
		if child is AnimalSkin or child is Label3D:
			child.queue_free()
	_skins.clear()
	if expressions:
		var moods := Moods.ALL.keys()
		for i in moods.size():
			var at := Vector3((i % 5 - 2.0 + (0.5 if i > 4 else 0.0)) * 1.35, 0.0, 0.0 if i > 4 else -1.2)
			at.y = 0.0 if i > 4 else 1.3
			var skin := _stand(animal, at)
			skin.set_mood(moods[i])
			_label(String(moods[i]), at)
		_camera.fov = 30.0
		_camera.position = Vector3(0, 2.2, 7.9)
		_camera.look_at(Vector3(0, 1.55, 0))
	elif far:
		for i in 8:
			_stand(i, Vector3((i % 4 - 1.5) * 1.9, 0.0, (i / 4 - 0.5) * -2.4))
		_camera.fov = 40.0
		_camera.position = Vector3(0, 5.2, 10.8)
		_camera.look_at(Vector3(0, 0.7, 0))
	else:
		for i in Roster.ANIMALS.size():
			var back := i >= 6
			var at := Vector3((i % 6 - 2.5) * 1.36 + (0.30 if back else -0.30), 1.22 if back else 0.0, -1.35 if back else 0.55)
			_stand(i, at)
			_label(Roster.ANIMALS[i].name, at)
		_camera.fov = 30.0
		_camera.position = Vector3(0, 2.5, 9.9)
		_camera.look_at(Vector3(0, 1.50, 0))


func _stand(which: int, at: Vector3) -> AnimalSkin:
	var skin := AnimalSkin.make(which)
	skin.position = at
	add_child(skin)
	_skins.append(skin)
	if at.y > 0.0:
		var block := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(1.5, at.y, 1.3)
		block.mesh = box
		block.position = Vector3(0, -at.y * 0.5, 0)
		var paint := StandardMaterial3D.new()
		paint.albedo_color = Color("7e95a5")
		paint.roughness = 1.0
		block.material_override = paint
		skin.add_child(block)
	return skin


func _label(text: String, at: Vector3) -> void:
	var label := Label3D.new()
	label.text = text
	label.font_size = 40
	label.pixel_size = 0.0032
	label.outline_size = 10
	label.modulate = Color("fff8ea")
	label.outline_modulate = Color("3a4a5a")
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	# The back row stands on a block, and the front row would hide names at its feet.
	label.position = at + (Vector3(0, 2.12, 0) if at.y > 0.0 else Vector3(0, -0.02, 0.72))
	add_child(label)


func _physics_process(delta: float) -> void:
	_time += delta
	for i in _skins.size():
		var t := _time + i * 1.37
		var breath := sin(t * 2.2)
		var pose: Dictionary = Poses.ALL.idle.duplicate()
		pose.chest = Vector3(breath * 2.0, sin(t * 0.8) * 5.0, 0)
		pose.head = Vector3(-breath * 1.5, sin(t * 0.6) * 9.0, sin(t * 0.9) * 5.0)
		if not expressions and int(t / 2.4) % 5 == 0:
			var lift := sin(fmod(t, 2.4) / 2.4 * PI)
			pose.upper_arm_L = Vector3(0, -12, -34).lerp(Vector3(0, 0, 22), lift)
			pose.forearm_L = Vector3(0, -28, 0).lerp(Vector3(0, 0, 72 + sin(t * 14.0) * 20), lift)
			_skins[i].set_mood(&"happy", 0.3)
		Poses.strike(_skins[i].skeleton, pose)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_accept"):
		expressions = not expressions
		_fill()
	elif event.is_action_pressed("ui_right") or event.is_action_pressed("ui_left"):
		animal = posmod(animal + (1 if event.is_action_pressed("ui_right") else -1), Roster.ANIMALS.size())
		_fill()
