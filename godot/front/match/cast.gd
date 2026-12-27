class_name Cast
## Finds the arena. Until its scene exists a plain stand-in from front/fakes/ takes its place,
## so there is always a match to run.

## Tests that need a small, known floor ask for the stand-in.
static var plain_arena := false


static func arena(setup: MatchSetup) -> Arena:
	var path: String = setup.place().scene
	if not plain_arena and ResourceLoader.exists(path):
		return (load(path) as PackedScene).instantiate()
	return (load("res://front/fakes/fake_arena.gd") as GDScript).new()


## Colours the grey test body, until the real animals are here.
static func dress(skin: AnimalSkin, animal: int) -> void:
	if skins_are_plain():
		(load("res://front/fakes/plain_dress.gd") as GDScript).call(&"dress", skin, animal)


## Does AnimalSkin still make the plain test body?
static func skins_are_plain() -> bool:
	return not _defines(load("res://animals/animal_skin.gd"), &"_process") and not _defines(load("res://animals/animal_skin.gd"), &"_ready")


static func _defines(script: Script, method: StringName) -> bool:
	return script.get_script_method_list().any(func(entry: Dictionary) -> bool: return entry.name == method)
