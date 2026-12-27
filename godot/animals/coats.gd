class_name Coats
## Builds and shares the materials for each animal. Everything that differs per fighter is an
## instance parameter, so eight Biscuits still use one set.

const SHELLS := 16

static var _made := {}
static var _strands: Texture3D


static func skin(animal: int) -> Dictionary:
	if _made.has(animal):
		return _made[animal]
	if not _strands:
		_strands = load("res://animals/fur/strands.png")
	var look := Looks.of(animal)
	var who: Dictionary = Roster.ANIMALS[animal]
	var tints := {
		base_tint = Looks.rgb(who.coat), dark_tint = Looks.rgb(look.get("dark", who.ear)), light_tint = Looks.rgb(look.light),
		third_tint = Looks.rgb(look.third), blush_tint = Looks.rgb(look.blush), sheen = look.get("sheen", 0.5),
		pile_length = look.pile,
	}
	if look.has("crest"):
		tints.merge(Wardrobe.crest(animal, look.crest))
	var lid := Looks.rgb(look.get("lid", who.coat))
	var made := {
		coat = _paint("coat", tints),
		eyes = _paint("eye", {iris_tint = Looks.rgb(look.iris), lid_tint = lid, line_tint = lid.darkened(0.78)}),
		mouth = _paint("mouth", {}),
		bits = _paint("bits", {}),
		wear = _paint("wear", {gloss = look.get("gloss", 0.0), weave = look.get("weave", 260.0),
			trim_tint = Looks.rgb(look.get("trim", "fff5db")), spot_tint = Looks.rgb(look.get("spot", "ffd23f"))}),
		shells = _stack(tints),
	}
	_made[animal] = made
	return made


## Shell n is followed by n - 1 and so on down to the skin, so starting at any shell gives that many.
static func _stack(tints: Dictionary) -> Array[ShaderMaterial]:
	var stack: Array[ShaderMaterial] = []
	for i in SHELLS:
		var shell := _paint("pile", tints)
		shell.set_shader_parameter("index", i + 1.0)
		# Soft edges make it count as glass. Before all real glass, or water in front of an animal is
		# painted over its eyes and nose but not over its fur.
		shell.render_priority = -1
		shell.next_pass = stack[-1] if stack else null
		stack.append(shell)
	return stack


static func _paint(shader: String, values: Dictionary) -> ShaderMaterial:
	var paint := ShaderMaterial.new()
	paint.shader = load("res://animals/shaders/%s.gdshader" % shader)
	paint.set_shader_parameter("strands", _strands)
	for key in values:
		paint.set_shader_parameter(key, values[key])
	return paint
