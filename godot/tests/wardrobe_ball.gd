extends SceneTree
## In Paw Ball everybody wears their team's scarf, so a bow tie or a medal waits until after.


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var kit: RefCounted = load("res://tests/front_kit.gd").new(self, "wardrobe_ball")
	await kit.open_game()
	var settings: GDScript = load("res://front/app/settings.gd")
	settings.wardrobe.worn[0] = {&"head": &"wizard", &"face": &"bowtie", &"back": &"cape"}
	settings.wardrobe.worn[1] = {&"face": &"stars"}
	await kit.fight([0, 1], [3, 4], {mode = &"ball"})
	var fighters: Array = kit.main.game.fighters
	kit.check(_seen(fighters[0]) == [&"cape", &"wizard"], "the bow tie makes room for the scarf")
	kit.check(fighters[0].skin.outfit.get(&"face") == &"bowtie", "and is not forgotten")
	kit.check(_seen(fighters[1]) == [&"stars"], "shades stay on")
	fighters[0].skin.bare_neck(false)
	kit.check(_seen(fighters[0]) == [&"bowtie", &"cape", &"wizard"], "it can come back")
	await kit.finish()


func _seen(fighter: Node) -> Array:
	var ids := []
	for piece: RefCounted in fighter.skin._worn:
		if piece.meshes[0].is_visible_in_tree():
			ids.append(piece.id)
	ids.sort_custom(func(a: StringName, b: StringName) -> bool: return String(a) < String(b))
	return ids
