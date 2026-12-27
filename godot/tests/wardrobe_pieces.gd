extends SceneTree
## Every piece goes on every animal and comes off again, sits where it should while the animal is thrown
## about, costs little, and never brings a collision shape. Damaged outfits are cleaned up.

## Eight fighters with three pieces each have to fit in a frame.
const MOST_TRIANGLES := 12000

var _failed := 0


func _initialize() -> void:
	_run()


func _run() -> void:
	_check(Wardrobe.PIECES.size() >= 24, "%d pieces" % Wardrobe.PIECES.size())
	for slot in Wardrobe.SLOTS:
		_check(Wardrobe.of_slot(slot).size() >= 6, "%s has only %d pieces" % [slot, Wardrobe.of_slot(slot).size()])
	var start := Wardrobe.open_from_start().size()
	var party := Wardrobe.PIECES.values().filter(func(piece: Dictionary) -> bool: return not piece.get("adventure", false)).size()
	_check(party >= 24 and absi(start * 2 - party) <= 2, "about half of the party pieces are open at the start")
	_check(Wardrobe.PIECES.size() - party == 10, "five pairs new to Adventure")
	var dice := RandomNumberGenerator.new()
	dice.seed = 1051
	for n in 180:
		for id: StringName in Wardrobe.surprise(dice).values():
			_check(not Wardrobe.PIECES[id].get("adventure", false), "no Adventure costumes on ordinary bots")
	_light()
	_tidy()
	for animal in Roster.ANIMALS.size():
		await _dress(animal)
	print("wardrobe_pieces: ", "ok" if _failed == 0 else "%d failed" % _failed)
	quit(1 if _failed else 0)


func _light() -> void:
	for id: StringName in Wardrobe.PIECES:
		var model := Wardrobe.model(id)
		var triangles := 0
		for part: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
			for surface in part.mesh.get_surface_count():
				triangles += part.mesh.surface_get_array_index_len(surface) / 3
			_check(part.material_override in [Wardrobe.cloth(), Wardrobe.glass()], "%s shares the one cloth" % id)
		_check(triangles > 0 and triangles <= MOST_TRIANGLES, "%s has %d triangles" % [id, triangles])
		_check(model.find_children("*", "CollisionObject3D", true, false).is_empty(), "%s must not collide" % id)
		model.free()


func _tidy() -> void:
	_check(Wardrobe.tidy(null) == {}, "nothing is a bare outfit")
	_check(Wardrobe.tidy({"head": "wizard", &"face": &"cape", &"back": 7, &"feet": &"key"}) == {&"head": &"wizard"}, "only real pieces in their own slot")
	var saved := Closet.tidy({worn = [{&"head": &"crown"}, {&"back": &"cape"}, 5], won = ["frog", "frog", "santa", "sock"], fresh = [&"key", &"frog"]})
	_check(saved.worn == [{}, {&"back": &"cape"}], "nobody wears what is still in its box")
	_check(saved.won == [&"frog"] and saved.fresh == [&"frog"], "won once, and only what can be won")
	_check(Closet.tidy({worn = "x", won = 3}) == {worn = [{}, {}], won = [], fresh = []}, "rubbish becomes an empty closet")


func _dress(animal: int) -> void:
	var who: String = Roster.ANIMALS[animal].name
	var skin := AnimalSkin.make(animal)
	root.add_child(skin)
	await process_frame
	var bare := skin.find_children("*", "", true, false).size()
	var skeleton := skin.skeleton
	var runs := 12
	for slot in Wardrobe.SLOTS:
		runs = maxi(runs, Wardrobe.of_slot(slot).size())
	for number in runs:
		var outfit := {}
		for slot in Wardrobe.SLOTS:
			var choice := Wardrobe.of_slot(slot)
			outfit[slot] = choice[number % choice.size()]
		skin.wear(outfit)
		_check(skin.outfit == outfit and skin._worn.size() == 3, "%s wears all of %s" % [who, outfit])
		# Shaken harder than any fight does.
		for frame in 12:
			skeleton.set_bone_pose_rotation(skeleton.find_bone(&"head"), Quaternion.from_euler(Vector3(sin(frame * 1.7), cos(frame), 0.4) * 0.8))
			skin.position = Vector3(sin(frame * 2.0), cos(frame * 3.0), 0) * 0.4
			skin._animate(1.0 / 60.0)
		await process_frame
		for piece in skin._worn:
			var bone := &"head" if Wardrobe.PIECES[piece.id].slot == &"head" else &"chest"
			var home := skin.global_transform * skeleton.get_bone_global_pose(skeleton.find_bone(bone)).origin
			for mesh in piece.meshes:
				var middle := mesh.global_transform * mesh.get_aabb().get_center()
				_check(middle.is_finite() and middle.distance_to(home) < 1.6, "%s: %s is %.1f m away" % [who, piece.id, middle.distance_to(home)])
				_check(absf(mesh.global_transform.basis.determinant()) > 0.05, "%s: %s has no size" % [who, piece.id])
	skin.wear({})
	await process_frame
	await process_frame
	_check(skin.outfit.is_empty() and skin.find_children("*", "", true, false).size() == bare, "%s takes everything off again" % who)
	skin.free()


func _check(good: bool, what: String) -> void:
	if not good:
		_failed += 1
		printerr("FAIL ", what)
