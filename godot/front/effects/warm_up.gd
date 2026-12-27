class_name WarmUp
extends Node3D
## Draws one of everything that first shows up in the middle of a fight while the curtain is still
## closed. The first swing, the first dizzy stars and the first big words would otherwise each cost a
## visible hitch: the graphics card has to compile a shader and the letters have to be drawn.

const SECONDS := 4.0

## The big lettering: words, size, and the width of each outline it is drawn with.
class Letters extends Control:
	var lines: Array[Array] = []

	func _draw() -> void:
		for line in lines:
			# Far outside the picture. Making the letters is what counts.
			var at := Vector2(-9000, -9000)
			for outline: int in line[2]:
				draw_string_outline(Look.title, at, line[0], HORIZONTAL_ALIGNMENT_LEFT, -1, line[1], outline, Look.INK)
			draw_string(Look.title, at, line[0], HORIZONTAL_ALIGNMENT_LEFT, -1, line[1], Color.WHITE)


var _age := 0.0
var _letters := Letters.new()


func _init(star: Mesh, names: String) -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var words := ""
	for all: Array in Effects.WORDS.values():
		words += "".join(all)
	# As the HUD and CallOut draw them.
	_letters.lines = [
		[_each("P1234 is out! wins! win! Round 0123456789 Final round Draw! Sudden death! Your team The bots" + names), 116, [34, 30]],
		[_each("did it One knock-out and you're out Nobody gets that one Round 0123456789" + names), 46, [18]],
		[_each(words), CallOut.LETTERS, [26]],
		["0123456789", 74, [22]],
	]
	var one := MeshInstance3D.new()
	one.mesh = star
	one.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(one)
	var ribbon := MeshInstance3D.new()
	var strip := ImmediateMesh.new()
	strip.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for corner: Vector3 in [Vector3.ZERO, Vector3.UP, Vector3.RIGHT]:
		strip.surface_set_color(Color(1, 1, 1, 0.5))
		strip.surface_add_vertex(corner)
	strip.surface_end()
	ribbon.mesh = strip
	ribbon.material_override = SwingTrail.ribbon()
	ribbon.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ribbon)


func letters() -> Control:
	return _letters


func _process(delta: float) -> void:
	_age += Tempo.real(delta)
	var view := get_viewport().get_camera_3d()
	if view:
		# Straight ahead and smaller than a pixel.
		global_transform = Transform3D(view.global_basis.scaled(Vector3.ONE * 0.0004), view.global_position - view.global_basis.z * 3.0)
	if _age > SECONDS:
		_letters.queue_free()
		queue_free()


static func _each(text: String) -> String:
	var once := ""
	for letter in text:
		if not once.contains(letter):
			once += letter
	return once
