class_name ReplayToys
extends Node3D
## Toys for the replay. They are swept up the moment a round is decided, so this remembers every part
## of them that could be seen, and where it was, and puts copies there.

class Part:
	var mesh: Mesh
	var paint: Material
	var numbers := {}
	var path := ReplayTape.Track.new()
	var until := 0.0
	var copy: MeshInstance3D


var _parts: Dictionary[int, Part] = {}


func _init() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF


func forget() -> void:
	clear()
	_parts.clear()


func cut(begin: float, end: float) -> ReplayToys:
	var clip := ReplayToys.new()
	for id: int in _parts:
		var original := _parts[id]
		if original.until < begin or original.path.times[0] > end:
			continue
		var part := Part.new()
		part.mesh = original.mesh
		part.paint = original.paint
		part.numbers = original.numbers
		part.path = original.path.cut(begin, end)
		part.until = original.until
		clip._parts[id] = part
	return clip


## Every frame while the tape runs.
func watch(now: float) -> void:
	for toy in Toy.all:
		_look_at(toy.art, now)
	for bit in get_tree().get_nodes_in_group(&"toy_bits"):
		_look_at(bit, now)
	for id: int in _parts.keys():
		if _parts[id].until < now - ReplayTape.SPAN:
			_parts.erase(id)


func _look_at(node: Node, now: float) -> void:
	if node is MeshInstance3D:
		_note(node, now)
	for child in node.get_children():
		_look_at(child, now)


func _note(node: MeshInstance3D, now: float) -> void:
	var spot := node.get_global_transform_interpolated()
	# Something squeezed to nothing cannot be turned halfway.
	var shown := node.is_visible_in_tree() and absf(spot.basis.determinant()) > 0.000001
	var id := node.get_instance_id()
	if not _parts.has(id):
		if not shown or node.mesh == null:
			return
		var fresh := Part.new()
		fresh.mesh = node.mesh
		fresh.paint = node.material_override
		for entry in node.get_property_list():
			if (entry.name as String).begins_with("instance_shader_parameters/"):
				fresh.numbers[entry.name] = node.get(entry.name)
		_parts[id] = fresh
	var part := _parts[id]
	part.until = now
	if not shown:
		spot = part.path.spots[-1]
	if part.path.spots.is_empty() or spot != part.path.spots[-1] or shown != (part.path.seen[-1] == 1):
		part.path.add(now, spot, shown)


func show_at(at: float) -> void:
	for part: Part in _parts.values():
		var there := at >= part.path.times[0] and at <= part.until and part.path.seen_at(at)
		if there and part.copy == null:
			part.copy = MeshInstance3D.new()
			part.copy.mesh = part.mesh
			part.copy.material_override = part.paint
			for name: String in part.numbers:
				part.copy.set(name, part.numbers[name])
			add_child(part.copy)
		if part.copy:
			part.copy.visible = there
			if there:
				part.copy.global_transform = part.path.spot_at(at)


func clear() -> void:
	for part: Part in _parts.values():
		if part.copy:
			part.copy.queue_free()
			part.copy = null
