extends RefCounted
## Vectors to the players in the two actual eyes, including the slide as
## the screens part. Reserve visual layers 15 and 16 to distinguish the eyes.
## The shared adventure view reserves neither, to see both players.
## All other cameras see both layers, so the cutaway is off.

const FIRST := 1 << 14
const SECOND := 1 << 15
const BOTH := FIRST | SECOND
const SLOT := [&"first_plush", &"second_plush"]


static func mark(eye: Camera3D, seat: int) -> void:
	var mask := (eye.cull_mask & ~BOTH) | (FIRST if seat == 0 else SECOND)
	if eye.cull_mask != mask:
		eye.cull_mask = mask


static func shared(eye: Camera3D, enabled: bool) -> void:
	var mask := eye.cull_mask
	if enabled:
		mask &= ~BOTH
	elif (mask & BOTH) == 0:
		mask |= BOTH
	if mask != eye.cull_mask:
		eye.cull_mask = mask


static func show(eye: Camera3D, seat: int, center: Vector3, above := 1.0) -> void:
	var local := eye.global_transform.affine_inverse() * center
	RenderingServer.global_shader_parameter_set(SLOT[seat], Vector4(local.x, local.y, local.z, above if local.z < -0.3 else 0.0))


static func hide(seat: int) -> void:
	RenderingServer.global_shader_parameter_set(SLOT[seat], Vector4.ZERO)
