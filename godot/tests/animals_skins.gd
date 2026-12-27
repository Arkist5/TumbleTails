extends SceneTree
## All twelve load on the shared skeleton, wear every mood, and keep ears and tail sane while
## something else throws the skeleton about.

const EAR_TAIL := ["ear_L1", "ear_L2", "ear_R1", "ear_R2", "tail1", "tail2", "tail3"]


var _failed := 0


func _initialize() -> void:
	_run()


func _run() -> void:
	var dummy: Node = (load("res://animals/dummy.glb") as PackedScene).instantiate()
	var shared: Skeleton3D = dummy.find_children("*", "Skeleton3D", true, false)[0]
	var skins: Array[AnimalSkin] = []
	for i in Roster.ANIMALS.size():
		var who: String = Roster.ANIMALS[i].name
		var skin := AnimalSkin.make(i)
		root.add_child(skin)
		skin.position.x = i * 3.0
		skins.append(skin)
		_same_bones(who, shared, skin.skeleton)
		_has_parts(who, skin)
	await process_frame
	for mood: StringName in Moods.ALL:
		_check(Moods.ALL.has(mood), "no mood %s" % mood)
		for skin in skins:
			skin.set_mood(mood)
			for i in 40:
				skin._animate(1.0 / 60.0)
			_wears(skin, mood)
	skins[0].set_mood(&"happy", 0.2)
	for i in 30:
		skins[0]._animate(1.0 / 60.0)
	_check(skins[0].mood == &"calm", "a timed mood must fall back to calm")
	skins[0].look_at_point(Vector3(5, 1, 5))
	skins[0].set_wet(1.0)
	await _tumble(skins)
	dummy.free()
	for skin in skins:
		skin.free()
	print("animals_skins: ", "ok" if _failed == 0 else "%d failed" % _failed)
	quit(1 if _failed else 0)


func _same_bones(who: String, shared: Skeleton3D, own: Skeleton3D) -> void:
	_check(own.get_bone_count() == shared.get_bone_count(), "%s has %d bones" % [who, own.get_bone_count()])
	for bone in shared.get_bone_count():
		var name := shared.get_bone_name(bone)
		var mine := own.find_bone(name)
		_check(mine == bone, "%s: bone %s is number %d, not %d" % [who, name, mine, bone])
		if mine < 0 or name in EAR_TAIL:
			continue
		_check(own.get_bone_global_rest(mine).is_equal_approx(shared.get_bone_global_rest(bone)), "%s: %s rests elsewhere" % [who, name])
		_check(own.get_bone_name(own.get_bone_parent(mine)) == shared.get_bone_name(shared.get_bone_parent(bone)) if bone > 0 else true, "%s: %s has another parent" % [who, name])


func _has_parts(who: String, skin: AnimalSkin) -> void:
	for part in ["coat", "pile", "eyes", "bits", "wear"]:
		_check(skin._parts.has(part), "%s has no %s" % [who, part])
	for shape in ["jaw", "cheeks", "b_up", "b_angry", "b_sad"]:
		_check(skin._shapes.has(shape), "%s cannot make %s" % [who, shape])
	var box := (skin._parts.coat as MeshInstance3D).mesh.get_aabb()
	_check(box.position.y > -0.02 and box.position.y < 0.05, "%s stands at %.3f" % [who, box.position.y])
	_check(box.end.y > 1.55 and box.end.y < 2.25, "%s is %.2f tall" % [who, box.end.y])


func _wears(skin: AnimalSkin, mood: StringName) -> void:
	var want: Dictionary = Moods.ALL[mood].shapes
	for shape: String in skin._shapes:
		if shape != "m_sleep":
			_check(absf(skin._shapes[shape].value - want.get(shape, 0.0)) < 0.02, "%s: %s is wrong when %s" % [skin.animal, shape, mood])


func _tumble(skins: Array[AnimalSkin]) -> void:
	var seen := {}
	for skin in skins:
		skin.skeleton.skeleton_updated.connect(func() -> void:
			for bone: String in EAR_TAIL:
				var turn := skin.skeleton.get_bone_pose_rotation(skin.skeleton.find_bone(bone))
				_check(turn.is_finite() and turn.is_normalized(), "%s: %s broke in a tumble" % [skin.animal, bone])
			_ears_clear(skin)
			seen[skin.animal] = seen.get(skin.animal, 0) + 1)
	for tick in 240:
		await physics_frame
		for skin in skins:
			Poses.strike(skin.skeleton, Poses.ALL.fold if tick / 15 % 2 == 0 else Poses.ALL.splay, sin(tick * 0.4))
			var hips := skin.skeleton.find_bone("hips")
			skin.skeleton.set_bone_pose_rotation(hips, Quaternion(Vector3(1, 0.6, 0.2).normalized(), tick * 0.35))
			skin.skeleton.set_bone_pose_position(hips, Vector3(sin(tick * 0.2) * 2.0, 1.0 + absf(cos(tick * 0.13)) * 2.0, 0))
	for skin in skins:
		_check(seen.get(skin.animal, 0) > 100, "%s: ears ran only %d times" % [skin.animal, seen.get(skin.animal, 0)])


## No ear may point across the face, however hard the head is thrown.
func _ears_clear(skin: AnimalSkin) -> void:
	var bones := skin.skeleton
	var head := bones.find_bone("head")
	var nose := bones.get_bone_global_pose(head).basis * bones.get_bone_global_rest(head).basis.inverse() * Vector3.BACK
	for called in ["ear_L1", "ear_R1"]:
		var bone := bones.find_bone(called)
		var rest := bones.get_bone_global_rest(bone).basis.y.normalized().z
		var ahead := bones.get_bone_global_pose(bone).basis.y.normalized().dot(nose.normalized())
		_check(ahead < maxf(rest, 0.0) + 0.3, "%s: %s swung over the face (%.2f)" % [skin.animal, called, ahead])


func _check(good: bool, why: String) -> void:
	if not good:
		_failed += 1
		if _failed < 25:
			printerr("FAIL ", why)
