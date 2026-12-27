class_name Snow
extends GPUParticles3D
## Big soft flakes over the menus, only at Christmas.


## The 24th to the 26th of December. "snow" on the command line brings it any day, "nosnow" never.
static func is_time() -> bool:
	var args := OS.get_cmdline_user_args()
	if args.has("nosnow"):
		return false
	var today := Time.get_date_dict_from_system()
	return args.has("snow") or int(today.month) == 12 and int(today.day) >= 24 and int(today.day) <= 26


func _init() -> void:
	name = "Snow"
	amount = 420
	lifetime = 9.0
	preprocess = 9.0
	randomness = 0.6
	# They come along when the camera flies to another set.
	local_coords = true
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	visibility_aabb = AABB(Vector3(-14, -12, -14), Vector3(28, 24, 28))
	var fall := ParticleProcessMaterial.new()
	fall.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	fall.emission_box_extents = Vector3(9.0, 0.4, 6.5)
	fall.direction = Vector3.DOWN
	fall.spread = 14.0
	fall.gravity = Vector3.ZERO
	fall.initial_velocity_min = 0.65
	fall.initial_velocity_max = 1.15
	fall.scale_min = 0.45
	fall.scale_max = 1.25
	fall.turbulence_enabled = true
	fall.turbulence_noise_strength = 0.55
	fall.turbulence_noise_scale = 3.0
	fall.turbulence_influence_min = 0.02
	fall.turbulence_influence_max = 0.07
	process_material = fall
	var soft := Gradient.new()
	soft.offsets = PackedFloat32Array([0.0, 0.55, 1.0])
	soft.colors = PackedColorArray([Color(1, 1, 1, 0.95), Color(1, 1, 1, 0.75), Color(1, 1, 1, 0.0)])
	var dot := GradientTexture2D.new()
	dot.gradient = soft
	dot.width = 64
	dot.height = 64
	dot.fill = GradientTexture2D.FILL_RADIAL
	dot.fill_from = Vector2(0.5, 0.5)
	dot.fill_to = Vector2(1.0, 0.5)
	var look := StandardMaterial3D.new()
	look.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	look.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	look.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	look.albedo_texture = dot
	look.vertex_color_use_as_albedo = true
	var flake := QuadMesh.new()
	flake.size = Vector2(0.125, 0.125)
	flake.material = look
	draw_pass_1 = flake


## Over the animals the camera is looking at.
func over(camera: Camera3D) -> void:
	global_position = camera.global_position - camera.global_basis.z * 8.5 + Vector3.UP * 4.4
