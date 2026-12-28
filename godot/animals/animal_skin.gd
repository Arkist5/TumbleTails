class_name AnimalSkin
extends Node3D
## One plush animal: skeleton, body, fur, face and accessory. Whatever writes the skeleton's bone
## poses moves the body; the face, blinks, ears, tail and cloth look after themselves.

enum Quality { LOW, MEDIUM, HIGH }

## For the settings menu; takes effect at once on every animal.
static var quality := Quality.HIGH
## Shows the bare cloth, for measuring what fur costs.
static var bald := false

## Most shells of fur, by quality, and the most drawn at once: shells times squared height in pixels, over all animals.
const SHELLS: Array[float] = [5.0, 9.0, 14.0]
const SHELL_PIXELS: Array[float] = [5.0e6, 7.5e6, 10.0e6]
const FEWEST := 3.0
## Shells an animal may gain or lose in a second.
const FADE := 5.0

static var _sizes := {}

var skeleton: Skeleton3D
var animal := 0
var mood := &"calm"
## The face underneath: worn whenever no mood is set. Motion keeps this up to date.
var feeling := &"calm"
## Extra tail and ears on top of what the face asks for.
var wag := 0.0
var perk := 0.0
## Turn off when effects of your own show dizziness and sleep.
var show_halo := true

var _parts := {}
var _springs: Springs
var _halo: Halo
var _head := -1
var _chest := -1
var _shapes := {}
var _face := {open = 0.0, teeth = 0.0, wince = 0.0, daze = 0.0, pupil = 1.0, lids = Moods.OPEN, right_lids = Moods.OPEN, gaze = Vector2.ZERO}
var _mood_left := 0.0
var _blink := 0.0
var _next_blink := 2.0
var _glance := Vector2.ZERO
var _next_glance := 1.0
var _look_at := Vector3.ZERO
var _look_left := 0.0
var _wet := 0.0
var _dipped := 0.0
var _snowy := 0.0
var _time := 0.0
var _swing := Vector3.ZERO
var _swing_speed := Vector3.ZERO
var _chest_was := Vector3.INF
var _shells := 0.0
var _shells_wanted := 0.0
var _passes := -1
var _next_fur := 0.0
var _defer_frame := -1
var _deferred := 0.0
## During a replay FaceStrip paints the recorded face. Cloth and fur still move.
var _on_tape := false
## What it has on: {slot: piece id}. Change it with wear().
var outfit := {}
var _worn: Array[Worn] = []
var _hat_off := false
var _neck_off := false


static func make(which: int) -> AnimalSkin:
	var skin := AnimalSkin.new()
	skin._build(which)
	return skin


func _build(which: int) -> void:
	animal = which
	var model: Node3D = (load(Looks.path(animal)) as PackedScene).instantiate()
	add_child(model)
	skeleton = model.find_children("*", "Skeleton3D", true, false)[0]
	_head = skeleton.find_bone("head")
	_chest = skeleton.find_bone("chest")
	var paint := Coats.skin(animal)
	for mesh: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		var part := String(mesh.name)
		_parts[part] = mesh
		if part == "pile":
			mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		else:
			mesh.set_surface_override_material(0, paint[part])
		if part in ["eyes", "mouth", "bits"]:
			mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for i in mesh.get_blend_shape_count():
			var shape := String((mesh.mesh as ArrayMesh).get_blend_shape_name(i))
			if not _shapes.has(shape):
				_shapes[shape] = {value = 0.0, on = []}
			_shapes[shape].on.append([mesh, i])
	_springs = Springs.new()
	skeleton.add_child(_springs)
	# Once per drawn frame: nobody sees the ticks between.
	skeleton.modifier_callback_mode_process = Skeleton3D.MODIFIER_CALLBACK_MODE_PROCESS_IDLE
	var look := Looks.of(animal)
	_springs.grow(skeleton, [&"ear_L1", &"ear_L2"], look.ear, 1.0)
	_springs.grow(skeleton, [&"ear_R1", &"ear_R2"], look.ear, -1.0)
	_springs.grow(skeleton, [&"tail1", &"tail2", &"tail3"], look.tail, 0.0)
	_halo = Halo.new()
	add_child(_halo)
	_time = randf() * 10.0
	_next_blink = randf_range(0.6, 3.5)
	(_parts.pile as MeshInstance3D).lod_bias = 1000.0
	_wear_fur(SHELLS[quality])
	_animate(0.0)


## happy, focused, hurt, dizzy, asleep, scared, smug, sad, or calm. With seconds it falls back to calm.
func set_mood(new_mood: StringName, seconds := 0.0) -> void:
	if not Moods.ALL.has(new_mood):
		push_warning("AnimalSkin has no mood called %s" % new_mood)
		return
	mood = new_mood
	_mood_left = seconds


func look_at_point(point: Vector3, seconds := 1.0) -> void:
	_look_at = point
	_look_left = seconds


## BodyView can spare the expensive blend shapes for a frame. Keep the clocks
## running. A replay or knockout can suspend the driver on this very frame.
func defer_details() -> void:
	_defer_frame = Engine.get_process_frames()


func fresh_face() -> void:
	set_mood(&"calm")
	feeling = &"calm"
	_look_left = 0.0
	_blink = 0.0
	_glance = Vector2.ZERO
	_deferred = 0.0
	_defer_frame = -1
	_face.gaze = Vector2.ZERO
	perk = 0.0
	wag = 0.0
	_springs.perk = 0.0
	_springs.wag = 0.0
	_animate(0.0)
	settle()


func set_wet(amount: float) -> void:
	_wet = clampf(amount, 0.0, 1.0)
	_soak(&"wet", _wet)


## Out of a chocolate river: it runs off from the ears down.
func set_dipped(amount: float) -> void:
	_dipped = clampf(amount, 0.0, 1.0)
	_soak(&"dipped", _dipped)
	set_wet(minf(1.0, amount * 1.6))


## Snow caught in the fur.
func set_snowy(amount: float) -> void:
	_snowy = clampf(amount, 0.0, 1.0)
	_soak(&"snowy", _snowy)


func _soak(what: StringName, amount: float) -> void:
	for part in ["coat", "pile"]:
		(_parts[part] as MeshInstance3D).set_instance_shader_parameter(what, amount)
	if _parts.has("wear"):
		(_parts.wear as MeshInstance3D).set_instance_shader_parameter(what, amount)
	for piece in _worn:
		for mesh in piece.meshes:
			mesh.set_instance_shader_parameter(what, amount)


## Puts on {slot: piece id} from the Wardrobe and takes off whatever is left out. Only looks change.
func wear(what: Dictionary) -> void:
	var wanted := Wardrobe.tidy(what)
	if wanted == outfit:
		return
	outfit = wanted
	_fit()


## Takes the hat off for a while, for something else that sits on the head. `outfit` stays what it was.
func lift_hat(off: bool) -> void:
	if off != _hat_off:
		_hat_off = off
		_fit()


## The same for whatever hangs round the neck, for a team's scarf.
func bare_neck(off: bool) -> void:
	if off != _neck_off:
		_neck_off = off
		_fit()


## How far the hat stands above the head right now, in metres.
func hat_height() -> float:
	return 0.0 if _hat_off else Wardrobe.tall(outfit)


func _fit() -> void:
	for piece in _worn.duplicate():
		if not outfit.values().has(piece.id):
			piece.remove()
			_worn.erase(piece)
	var lean := 0.0
	var size := 1.0
	var low := 0.0
	var flat := false
	var collar := false
	for slot: StringName in outfit:
		var id: StringName = outfit[slot]
		var kit: Dictionary = Wardrobe.PIECES[id]
		var on: bool = not (_hat_off and slot == &"head" or _neck_off and slot == &"face" and kit.get("neck", false))
		if on and kit.has("ears"):
			var room: Array = kit.get("ears_of", {}).get(animal, kit.ears)
			lean = room[0]
			size = room[1]
		low = maxf(low, kit.get("tail", 0.0))
		flat = flat or slot == &"head" and on and not kit.get("clear", false)
		collar = collar or on and kit.get("neck", false)
		if not _worn.any(func(piece: Worn) -> bool: return piece.id == id):
			_worn.append(Worn.new(self, id))
		for piece in _worn:
			if piece.id == id:
				piece.show(on)
	_springs.tuck(lean, size, minf(low, Wardrobe.TAIL_TUCK[animal]))
	for part in ["coat", "pile"]:
		(_parts[part] as MeshInstance3D).set_instance_shader_parameter("hatted", 1.0 if flat else 0.0)
	if _parts.has("wear"):
		var hatless: bool = not outfit.has(&"head") or not Wardrobe.OWN_HAT.has(animal)
		(_parts.wear as MeshInstance3D).visible = hatless and not (collar and Wardrobe.OWN_COLLAR.has(animal))


## Washes the coat with a colour: hit flashes, outlines of a team, freezing.
func set_glow(color: Color, amount: float) -> void:
	color.a = clampf(amount, 0.0, 1.0)
	for part in ["coat", "pile"]:
		(_parts[part] as MeshInstance3D).set_instance_shader_parameter("glow", color)
	for piece in _worn:
		for mesh in piece.meshes:
			mesh.set_instance_shader_parameter(&"glow", color)


## Call after a teleport so ears, tail and cloth do not whip.
func settle() -> void:
	_springs.settle()
	_chest_was = Vector3.INF
	for piece in _worn:
		piece.settle()


func _process(delta: float) -> void:
	_animate(delta)


func _animate(delta: float) -> void:
	if not _on_tape:
		_time += delta
		_look_left = maxf(0.0, _look_left - delta)
		if _mood_left > 0.0:
			_mood_left = maxf(0.0, _mood_left - delta)
			if _mood_left <= 0.0:
				mood = &"calm"
		if _defer_frame == Engine.get_process_frames() and delta > 0.0:
			_deferred += delta
			return
		delta += _deferred
		_deferred = 0.0
	var shown := mood if mood != &"calm" else feeling
	if not _on_tape:
		_move_face(Moods.ALL[shown], delta)
	_move_cloth(delta)
	for piece in _worn:
		piece.move(delta)
	if is_inside_tree():
		var head := skeleton.global_transform * skeleton.get_bone_global_pose(_head)
		_halo.follow(head, _face.daze if show_halo else 0.0, 1.0 if show_halo and shown == &"asleep" else 0.0, delta)
		_next_fur -= delta
		if _next_fur <= 0.0:
			_next_fur = 0.1
			_choose_fur(head.origin)
		if bald != (_passes == 0) or not is_equal_approx(_shells, _shells_wanted):
			_wear_fur(move_toward(_shells, _shells_wanted, FADE * delta))


func _move_face(want: Dictionary, delta: float) -> void:
	var ease := 1.0 - exp(-delta * 16.0) if delta > 0.0 else 1.0
	_move_shapes(want.shapes, ease)
	for key in ["open", "teeth", "wince", "daze"]:
		_face[key] = lerpf(_face[key], want.get(key, 0.0), ease)
	_face.pupil = lerpf(_face.pupil, want.get("pupil", 1.0), ease)
	_face.lids = (_face.lids as Vector4).lerp(want.lids, ease)
	_face.right_lids = (_face.right_lids as Vector4).lerp(want.get("right_lids", want.lids), ease)
	_springs.perk = lerpf(_springs.perk, clampf(want.get("perk", 0.0) + perk, -1.0, 1.0), ease * 0.6)
	_springs.wag = lerpf(_springs.wag, minf(want.get("wag", 0.0) + wag, 1.0), ease * 0.6)
	_move_eyes(want, delta)
	_paint_face()


func _move_shapes(want: Dictionary, ease: float) -> void:
	for shape in _shapes:
		var goal: float = want.get(shape, 0.0)
		if shape == "m_sleep" and goal > 0.0:
			goal = 0.65 + 0.35 * sin(_time * 1.9)
		var now: float = _shapes[shape].value
		if is_equal_approx(now, goal):
			continue
		now = lerpf(now, goal, ease)
		if absf(now - goal) < 0.002:
			now = goal
		_set_shape(_shapes[shape], now)


func _set_shape(shape: Dictionary, amount: float) -> void:
	shape.value = amount
	for use in shape.on:
		(use[0] as MeshInstance3D).set_blend_shape_value(use[1], amount)


func _move_eyes(want: Dictionary, delta: float) -> void:
	_next_blink -= delta
	if _next_blink <= 0.0:
		_next_blink = randf_range(1.8, 4.6) if randf() > 0.18 else 0.24
		_blink = 1.0
	_blink = maxf(0.0, _blink - delta / 0.16)
	_next_glance -= delta
	if _next_glance <= 0.0:
		_next_glance = randf_range(0.7, 2.6)
		_glance = Vector2(randf_range(-0.8, 0.8), randf_range(-0.25, 0.3)) if randf() > 0.4 else Vector2.ZERO
	var aim: Vector2 = want.get("gaze", _glance)
	if _look_left > 0.0 and is_inside_tree():
		var to := (skeleton.global_transform * skeleton.get_bone_global_pose(_head)).affine_inverse() * _look_at
		to = (to - Vector3(0.0, 0.28, 0.0)).normalized()
		aim = Vector2(clampf(to.x * 1.5, -1.0, 1.0), clampf(to.y * 1.5, -0.8, 0.8)) if to.z > -0.2 else _glance
	if want.has("shake"):
		aim += Vector2(sin(_time * 41.0), cos(_time * 37.0)) * 0.10
	_face.gaze = (_face.gaze as Vector2).lerp(aim, 1.0 - exp(-delta * 22.0))


func _paint_face() -> void:
	var shut: float = sin(_blink * PI) * (1.0 - _face.wince) * (1.0 - _face.daze)
	shut = clampf(shut * 1.3, 0.0, 1.0)
	var eyes: MeshInstance3D = _parts.eyes
	eyes.set_instance_shader_parameter("lids_l", (_face.lids as Vector4).lerp(Moods.SHUT, shut))
	eyes.set_instance_shader_parameter("lids_r", (_face.right_lids as Vector4).lerp(Moods.SHUT, shut))
	eyes.set_instance_shader_parameter("gaze", Vector4(_face.gaze.x, _face.gaze.y, _face.pupil, _face.daze))
	eyes.set_instance_shader_parameter("wince", _face.wince)
	if _parts.has("mouth"):
		_parts.mouth.set_instance_shader_parameter("open", _face.open)
		_parts.pile.set_instance_shader_parameter("open", maxf(_face.open, _face.teeth))
		_parts.mouth.set_instance_shader_parameter("teeth", _face.teeth)


## Loose cloth trails the chest and hangs toward the ground when it is tipped over.
func _move_cloth(delta: float) -> void:
	if not _parts.has("wear") or delta <= 0.0 or not is_inside_tree():
		return
	var chest := skeleton.global_transform * skeleton.get_bone_global_pose(_chest)
	if _chest_was == Vector3.INF or _chest_was.distance_to(chest.origin) > 1.5:
		_chest_was = chest.origin
	var travel := (chest.origin - _chest_was) / delta
	_chest_was = chest.origin
	var hang := Vector3.DOWN + chest.basis.y.normalized()
	var goal := (-travel * 0.022 + hang * 0.05).limit_length(0.15)
	_swing_speed += ((goal - _swing) * 130.0 - _swing_speed * 11.0) * minf(delta, 0.03)
	_swing = (_swing + _swing_speed * minf(delta, 0.03)).limit_length(0.2)
	_parts.wear.set_instance_shader_parameter("swing", skeleton.global_transform.basis.orthonormalized().inverse() * _swing)


func _exit_tree() -> void:
	_sizes.erase(get_instance_id())


## Fewer shells when small on screen, and fewer for everyone when several fill it.
func _choose_fur(at: Vector3) -> void:
	var camera := Pane.eye(self, at)
	if not camera:
		return
	var away := maxf(0.5, camera.global_position.distance_to(at))
	# How tall the animal stands on screen, in pixels.
	var tall := 1.8 / (away * 2.0 * tan(deg_to_rad(camera.fov) * 0.5)) * get_viewport().get_visible_rect().size.y * skeleton.global_basis.y.length()
	var want := SHELLS[quality] * lerpf(0.5, 1.0, smoothstep(120.0, 600.0, tall))
	var seen := is_visible_in_tree() and Pane.is_seen(self, at)
	_sizes[get_instance_id()] = want * tall * tall if seen else 0.0
	var total := 0.0
	for size: float in _sizes.values():
		total += size
	var first := _shells_wanted == 0.0
	_shells_wanted = maxf(FEWEST, want * minf(1.0, SHELL_PIXELS[quality] / maxf(total, 1.0)))
	if first:
		_shells = _shells_wanted


func _wear_fur(shells: float) -> void:
	_shells = shells
	var pile: MeshInstance3D = _parts.pile
	pile.set_instance_shader_parameter("shells", shells)
	var passes := 0 if bald else clampi(ceili(shells * 1.08), 1, Coats.SHELLS)
	if passes == _passes:
		return
	_passes = passes
	pile.visible = passes > 0
	if passes > 0:
		pile.set_surface_override_material(0, Coats.skin(animal).shells[passes - 1])
	(_parts.coat as MeshInstance3D).set_instance_shader_parameter("bare", 0.0 if passes > 0 else 1.0)
