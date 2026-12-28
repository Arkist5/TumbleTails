class_name Wardrobe
## Everything the animals can wear: what there is, what it is called and how it sits on each of them.
## An outfit is {slot: piece id}; a slot left out, or holding an empty name, is bare.

const SLOTS: Array[StringName] = [&"head", &"face", &"back"]
const SLOT_NAMES := {&"head": "Hat", &"face": "Face and neck", &"back": "Back"}

## Open pieces start in the closet. Adventure sets come from first clears.
## Everything else comes out of regular gift boxes.
## ears: how far they lean out of the way (radians) and how big they stay, for hats that need the room.
## ears_of: the same for one animal, where the usual would poke through.
## tail: how far (radians) a tail is held down to clear a piece on the back.
## clear: see-through, so a cowlick stays as it is. neck: replaces the animal's own collar.
## soft: [stiffness, damping, furthest swing, weight], and tip: where the soft part begins and ends.
const PIECES := {
	&"santa": {name = "Santa hat", slot = &"head", open = true, ears = [0.25, 1.0], ears_of = {1: [0.75, 1.0]}, soft = [120.0, 7.0, 0.20, 0.012], tip = [Vector3(0.04, 0.42, 0), Vector3(0.44, 0.40, 0)]},
	&"wizard": {name = "Wizard hat", slot = &"head", open = true, ears = [0.55, 0.95], soft = [150.0, 7.0, 0.16, 0.01], tip = [Vector3(0, 0.36, 0), Vector3(0.2, 0.85, -0.1)]},
	&"pirate": {name = "Pirate hat", slot = &"head", open = true, ears = [0.45, 0.9], soft = [170.0, 7.0, 0.10, 0.006], tip = [Vector3(0.3, 0.36, -0.1), Vector3(0.62, 0.6, -0.3)]},
	&"chef": {name = "Chef hat", slot = &"head", open = true, ears = [0.45, 0.95], soft = [130.0, 6.0, 0.12, 0.01], tip = [Vector3(0, 0.45, 0), Vector3(0.05, 0.78, 0)]},
	&"party": {name = "Party hat", slot = &"head", open = true},
	&"mushroom": {name = "Mushroom cap", slot = &"head", open = true, ears = [0.6, 0.8], soft = [160.0, 6.0, 0.10, 0.0], tip = [Vector3(0, 0.24, 0), Vector3(0, 0.65, 0)]},
	&"propeller": {name = "Propeller cap", slot = &"head", open = true, spin = [Vector3.UP, 5.0, 2.6]},
	&"crown": {name = "Royal crown", slot = &"head", ears = [0.35, 1.0]},
	&"viking": {name = "Viking helmet", slot = &"head", ears = [0.3, 0.9]},
	&"bubble": {name = "Space helmet", slot = &"head", ears = [0.0, 0.55], even = true, clear = true},
	&"frog": {name = "Frog hood", slot = &"head", ears = [0.0, 0.02]},
	&"pancakes": {name = "Pancake stack", slot = &"head", ears = [0.55, 0.9], soft = [140.0, 5.0, 0.11, 0.0], tip = [Vector3(0, 0.30, 0), Vector3(0, 0.65, 0)]},
	&"stars": {name = "Star shades", slot = &"face", open = true},
	&"bowtie": {name = "Big bow tie", slot = &"face", open = true, neck = true},
	&"scarf": {name = "Woolly scarf", slot = &"face", open = true, neck = true, soft = [42.0, 4.5, 0.26, 0.02], tip = [Vector3(0.12, 0.0, 0.3), Vector3(0.16, -0.42, 0.35)]},
	&"monocle": {name = "Monocle and moustache", slot = &"face"},
	&"disguise": {name = "Clever disguise", slot = &"face"},
	&"rednose": {name = "Shiny red nose", slot = &"face"},
	&"medal": {name = "Gold medal", slot = &"face", neck = true, soft = [90.0, 4.0, 0.30, 0.01], tip = [Vector3(0, 0, 0.3), Vector3(0, -0.6, 0.33)]},
	&"donut": {name = "Donut float", slot = &"face", neck = true},
	&"cape": {name = "Hero cape", slot = &"back", tail = 1.45, open = true, cape = true, neck = true, tip = [Vector3(0, 0, -0.25), Vector3(0, -0.54, -0.43)]},
	&"butterfly": {name = "Butterfly wings", slot = &"back", tail = 1.45, open = true, flap = [5.0, 0.36, -0.14]},
	&"shell": {name = "Turtle shell", slot = &"back", tail = 1.45, open = true},
	&"bee": {name = "Bee suit", slot = &"back", tail = 1.45, flap = [34.0, 0.30, -0.10]},
	&"jetpack": {name = "Jetpack", slot = &"back", tail = 1.45, flame = true},
	&"key": {name = "Wind-up key", slot = &"back", tail = 1.45, spin = [Vector3.BACK, 1.6, 1.8]},
	# These sets only come home from the Adventure map.
	&"shortcake": {name = "Strawberry stack", slot = &"head", adventure = true, ears = [0.62, 0.94], ears_of = {1: [0.85, 1.0]}, soft = [145.0, 7.0, 0.105, 0.006], tip = [Vector3(0, 0.34, 0), Vector3(0.035, 0.79, 0)]},
	&"roulade": {name = "Pastry scarf", slot = &"face", adventure = true, neck = true, soft = [65.0, 5.4, 0.14, 0.012], tip = [Vector3(0.048, -0.05, 0.29), Vector3(0.138, -0.31, 0.36)]},
	&"conductor": {name = "Conductor cap", slot = &"head", adventure = true, ears = [0.75, 0.90], ears_of = {1: [0.95, 1.0]}},
	&"whistle": {name = "Brass whistle", slot = &"face", adventure = true, neck = true, soft = [105.0, 6.0, 0.10, 0.005], tip = [Vector3(0, -0.04, 0.26), Vector3(0, -0.36, 0.37)]},
	&"reef": {name = "Reef shark", slot = &"head", adventure = true, ears = [0.0, 0.02], soft = [105.0, 6.5, 0.095, 0.0], tip = [Vector3(0, 0.56, -0.01), Vector3(0.066, 0.78, -0.13)]},
	&"loot": {name = "Sunken treasure", slot = &"back", adventure = true, tail = 1.45},
	&"tinbot": {name = "Tin toy", slot = &"head", adventure = true, ears = [0.0, 0.02], soft = [122.0, 6.0, 0.085, 0.002], tip = [Vector3(0, 0.60, 0), Vector3(0.054, 0.75, 0)]},
	&"winch": {name = "Claw machine", slot = &"back", adventure = true, tail = 1.45, soft = [87.0, 6.0, 0.11, 0.003], tip = [Vector3(0, 0.12, -0.32), Vector3(0, -0.18, -0.35)]},
	&"majesty": {name = "Bobbin’s crown", slot = &"head", adventure = true, ears = [0.65, 0.94], ears_of = {1: [0.91, 1.0]}},
	&"mantle": {name = "Royal mantle", slot = &"back", adventure = true, neck = true, cape = true, tail = 1.45, tip = [Vector3(0, 0, -0.25), Vector3(0, -0.54, -0.43)]},
	&"yeti": {name = "Yeti hood", slot = &"head", adventure = true, ears = [0.0, 0.02], soft = [96.0, 6.0, 0.10, 0.003], tip = [Vector3(0, 0.52, 0), Vector3(0.04, 0.74, 0)]},
	&"snowdome": {name = "Snow globe backpack", slot = &"back", adventure = true, tail = 1.45},
}

## Whose own accessory sits on the head, and whose round the neck. A new piece there replaces it.
const OWN_HAT: Array[int] = [1, 2, 4, 5, 7, 10, 11]
const OWN_COLLAR: Array[int] = [0, 3, 6, 8, 9]

## Small corrections by eye: {piece or slot: {animal: [move, turn in degrees, size]}}.
const NUDGES := {}
## How far each animal's tail holds a cape away from its legs.
const TAIL := [0.10, 0.02, 0.24, 0.31, 0.02, 0.08, 0.23, 0.02, 0.16, 0.25, 0.08, 0.12]
## Limit the extra rotation for a pack. Long tails still need to clear the floor.
const TAIL_TUCK := [1.40, 1.45, 0.76, 0.70, 1.45, 1.45, 1.45, 1.45, 0.80, 0.60, 0.04, 0.23]

# The standard body the pieces were sewn on, see art/wardrobe/pieces.py.
const SKULL := Vector3(0.416, 0.333, 0.372)
const EYE := 0.187
const NECK := Vector2(0.2153, 0.1789)
const BELLY := 0.2856

static var _fits := {}
static var _cloth: ShaderMaterial
static var _glass: ShaderMaterial
static var _tall: Dictionary[StringName, float] = {}
static var _scenes: Dictionary[StringName, PackedScene] = {}


static func has(id: StringName) -> bool:
	return PIECES.has(id)


static func title(id: StringName) -> String:
	return PIECES[id].name if PIECES.has(id) else "Nothing"


## Ids for one slot, in the order they are listed above.
static func of_slot(slot: StringName) -> Array[StringName]:
	var found: Array[StringName] = []
	for id: StringName in PIECES:
		if PIECES[id].slot == slot:
			found.append(id)
	return found


static func open_from_start() -> Array[StringName]:
	var found: Array[StringName] = []
	for id: StringName in PIECES:
		if PIECES[id].get("open", false):
			found.append(id)
	return found


## Only real pieces in the right slots, so an old or damaged settings file cannot do harm.
static func tidy(outfit: Variant) -> Dictionary:
	var clean := {}
	if outfit is Dictionary:
		for slot in SLOTS:
			var id := StringName(str(outfit.get(slot, outfit.get(String(slot), ""))))
			if PIECES.has(id) and PIECES[id].slot == slot:
				clean[slot] = id
	return clean


## One or two pieces, for bots who feel like dressing up.
static func surprise(dice: RandomNumberGenerator = null) -> Dictionary:
	if dice == null:
		dice = RandomNumberGenerator.new()
	var slots := SLOTS.duplicate()
	var outfit := {}
	for i in dice.randi_range(1, 2):
		# Hats read best from far away, so they come up most.
		var slot: StringName = slots[0] if slots[0] == &"head" and dice.randf() < 0.5 else slots[dice.randi() % slots.size()]
		slots.erase(slot)
		var choice := of_slot(slot).filter(func(id: StringName) -> bool: return not PIECES[id].get("adventure", false))
		outfit[slot] = choice[dice.randi() % choice.size()]
	return outfit


## Kept once loaded: they are small, and flipping through a closet should not stutter.
static func scene(id: StringName) -> PackedScene:
	if not _scenes.has(id):
		_scenes[id] = load("res://animals/wardrobe/%s.glb" % id)
	return _scenes[id]


## How far (m) a hat stands above the head, for whatever hangs over it.
static func tall(outfit: Dictionary) -> float:
	var id: StringName = outfit.get(&"head", &"")
	if not id:
		return 0.0
	if not _tall.has(id):
		var made := scene(id).instantiate()
		var top := 0.0
		for part: MeshInstance3D in made.find_children("*", "MeshInstance3D", true, false):
			top = maxf(top, (part.transform * part.get_aabb()).end.y)
		made.free()
		_tall[id] = clampf(top - SKULL.y, 0.0, 0.5)
	return _tall[id]


## A piece on its own, to show around. It is still sewn to fit the standard head or body.
static func model(id: StringName) -> Node3D:
	var made: Node3D = scene(id).instantiate()
	for part: MeshInstance3D in made.find_children("*", "MeshInstance3D", true, false):
		part.material_override = glass() if id in Worn.GLAZED and String(part.name).begins_with("glass") else cloth()
	return made


static func cloth() -> ShaderMaterial:
	if not _cloth:
		_cloth = ShaderMaterial.new()
		_cloth.shader = load("res://animals/shaders/cloth.gdshader")
		_cloth.set_shader_parameter(&"strands", load("res://animals/fur/strands.png"))
	return _cloth


static func glass() -> ShaderMaterial:
	if not _glass:
		_glass = ShaderMaterial.new()
		_glass.shader = load("res://animals/shaders/glass.gdshader")
		_glass.render_priority = 2
	return _glass


## Where a piece's own space lies on this animal, in the skeleton's rest space.
static func place(animal: int, anchor: String, id: StringName) -> Transform3D:
	var fit := _fit(animal)
	var at := Vector3.ZERO
	var size := Vector3.ONE
	match anchor:
		"skull":
			at = _vector(fit.skull)
			size = _vector(fit.size) / SKULL
			if PIECES[id].get("even", false):
				size = Vector3.ONE * (size.x + size.y + size.z) / 3.0
		"eyes":
			at = Vector3(0, fit.eyes[1], fit.eyes[2])
			size = Vector3(fit.eyes[0] / EYE, 1.0, 1.0)
		"nose":
			at = _vector(fit.nose)
		"neck":
			at = Vector3(0, 0.955, 0)
			size = Vector3(fit.neck[0] / NECK.x, 1.0, maxf(fit.neck[1] / NECK.y, fit.chest[1] / BELLY))
		"back":
			at = Vector3(0, 0.86, 0.03 - fit.back[1])
			if id == &"shell":
				# Keep the lower rim over the base of even the long, raised tails.
				at.y += 0.14
				size *= 0.90
	var spot := Transform3D(Basis.from_scale(size), at)
	for key: StringName in [PIECES[id].slot, id]:
		var nudge: Array = NUDGES.get(key, {}).get(animal, [])
		if nudge:
			spot = Transform3D(Basis.from_euler(nudge[1] * PI / 180.0) * spot.basis * Basis.from_scale(Vector3.ONE * nudge[2]), at + nudge[0])
			at = spot.origin
	return spot


## For the coat: where a hat flattens the cowlick. The fits are measured after the head was grown by 1.11
## about the neck, and the coat remembers the shape before that.
static func crest(animal: int, width: Vector2) -> Dictionary:
	var fit := _fit(animal)
	var neck := Vector3(0, 0.985, 0)
	return {crest = width, skull_at = neck + (_vector(fit.skull) - neck) / 1.11, skull_size = _vector(fit.size) / 1.11}


static func _fit(animal: int) -> Dictionary:
	if _fits.is_empty():
		_fits = JSON.parse_string(FileAccess.get_file_as_string("res://animals/wardrobe/fits.json"))
	return _fits[String(Roster.ANIMALS[animal].name).to_lower()]


static func _vector(three: Array) -> Vector3:
	return Vector3(three[0], three[1], three[2])
