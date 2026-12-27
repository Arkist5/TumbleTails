extends SceneTree
## In Crown Rush the crown needs the head to itself: the hat goes away while it is worn and comes back after.


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var kit: RefCounted = load("res://tests/front_kit.gd").new(self, "wardrobe_crown")
	await kit.open_game()
	load("res://front/app/settings.gd").wardrobe.worn[0] = {&"head": &"wizard", &"back": &"cape"}
	await kit.fight([0, 1], [3], {mode = &"crown", level = 0})
	var game: Node = kit.main.game
	var crown: Node = game.mode.crown
	game.bots.clear()
	var ada: Node = game.fighters[0]
	kit.check(_seen(ada) == [&"back", &"head"] and ada.skin.hat_height() > 0.3, "a wizard with a cape")
	await kit.until(func() -> bool: return crown.where == 2, 5.0)
	await kit.seconds(1.0)
	ada.spawn(crown.global_position + Vector3.UP * 0.2, 0.0)
	kit.check(await kit.until(func() -> bool: return crown.wearer == ada, 2.0), "takes the crown")
	kit.check(_seen(ada) == [&"back"] and ada.skin.hat_height() == 0.0, "and only the cape stays on")
	kit.check(ada.skin.outfit.get(&"head") == &"wizard", "the hat is not forgotten")
	ada.hurt.knock_out(2.0, game.fighters[1])
	await kit.frames(3)
	kit.check(crown.wearer == null and _seen(ada) == [&"back", &"head"], "without the crown the hat is back")
	await kit.finish()


## Slots whose piece can be seen.
func _seen(fighter: Node) -> Array:
	var slots := []
	for piece: RefCounted in fighter.skin._worn:
		if piece.meshes[0].is_visible_in_tree():
			slots.append(load("res://animals/wardrobe.gd").PIECES[piece.id].slot)
	slots.sort_custom(func(a: StringName, b: StringName) -> bool: return String(a) < String(b))
	return slots
