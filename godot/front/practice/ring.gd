extends Node3D
## A real fighting floor that lives only inside How to play. Its fighters use
## the usual driver, ragdoll, timing and grip. No Match, prizes or score.

const RADIUS := 4.85
const LEFT := 0
const RIGHT := 1

var camera := Camera3D.new()
var cast: Array[Fighter] = []
var gong: Node3D
var bags: Array[Node3D] = []
var _tick := .0
var _swing := .0
var _eye := Vector3(.0, 1., .0)
var _range := 7.64
var _tilt := .27


func _ready() -> void:
	var shop := Trinkets.new()
	shop.load_models("res://front/practice/ring.glb")
	for part: StringName in [&"mat",&"rope",&"club",&"decor",&"ridge"]:
		var prop := shop.prop(self,part,Vector3.ZERO,.0,1.,false)
		if part == &"mat":
			var cloth := ShaderMaterial.new()
			cloth.shader = load("res://front/practice/canvas.gdshader")
			cloth.set_shader_parameter(&"weave",load("res://animals/fur/strands.png"))
			prop.material_override = cloth
		if part == &"ridge":
			prop.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for side: float in [-1.,1.]:
		var bag := shop.prop(self,&"bag",Vector3(side*4.615,5.952,-5.46),-.283*side,1.,false)
		bags.append(bag)
		shop.prop(self,&"weights",Vector3(side*2.585,-.984,-7.01),-.228*side,1.,false)
		shop.prop(self,&"mitts",Vector3(side*7.849,2.277,-7.996),-.341*side,1.194,false)
	gong = shop.prop(self,&"gong",Vector3(.0,2.282,-7.969),.0,1.15,false)
	# The rope and posts sit outside the playable edge of the cushion.
	var ground := StaticBody3D.new()
	ground.collision_layer = Layers.WORLD
	var floor_shape := CylinderShape3D.new()
	floor_shape.radius = RADIUS
	floor_shape.height = .95
	var collider := CollisionShape3D.new()
	collider.shape = floor_shape
	collider.position.y = -.475
	ground.add_child(collider)
	add_child(ground)
	add_child(camera)
	_light()
	camera.make_current()
	for seat in 2:
		var visitor := Fighter.new()
		visitor.seat = seat
		visitor.animal = seat
		visitor.is_bot = seat == RIGHT
		visitor.kill_height = -2.74
		visitor.position = Vector3(-1. if seat == LEFT else 1.,.0,.0)
		add_child(visitor)
		Cast.dress(visitor.skin,visitor.animal)
		cast.append(visitor)
	reset(2.1)


func reset(gap: float) -> void:
	for i in 2:
		var side := -1. if i==LEFT else 1.
		Players.clear(cast[i].intent)
		cast[i].spawn(Vector3(side*gap*.5,.0,.0),-side*1.19)
	for animal in cast:
		animal.grip.fresh_start()
	_eye = Vector3(.0,1.,.0)
	_range = 7.48
	_tilt = .299
	_frame(.0, true)


func chime() -> void:
	_swing = 1.


func _process(delta: float) -> void:
	_tick += delta
	_swing = maxf(.0,_swing-delta*.924)
	gong.rotation.z = .147 * sin(36.*_swing) * _swing
	for i in 2:
		bags[i].rotation.z = .047*sin(_tick*1.73+float(i)*2.164)
		bags[i].rotation.x = .023*sin(_tick*1.467-float(i)*1.272)
	_frame(delta,false)


func _frame(dt: float, snap: bool) -> void:
	var a := cast[LEFT].center()
	var b := cast[RIGHT].center()
	var middle := (a+b)*.5
	var extent := a-b
	var back := absf(extent.z)
	# Lift the view when they line up front to back. Keep the axes fixed
	# so the same stick direction always sends a player across the mat.
	var lane := (1.-smoothstep(.17,1.29,absf(extent.x)))*smoothstep(.18,1.31,back)
	var high := clampf(maxf(a.y,b.y)-1.18,0.,3.)
	var rise := .299 + .44*lane + smoothstep(2.,6.,back)*.179
	var view := get_viewport().get_visible_rect().size
	var aspect := view.x / maxf(view.y,1.)
	var span := maxf(.0,absf(extent.x)-1.96)
	var wide := 7.48 + high*1.32 + span*.686 + back*.92
	var fit := (absf(extent.x)+2.81)/(.49*aspect)+back*.43
	var distance := minf(21.,maxf(wide,fit))
	middle.y = 1.065 + high*.401
	middle.x = clampf(middle.x,-3.92,3.92)
	middle.z = clampf(middle.z,-3.91,3.91)
	_eye = middle if snap else _eye.lerp(middle,1.-exp(-11.*dt))
	_range = distance if snap else lerpf(_range,distance,1.-exp(-(10. if distance>_range else 3.6)*dt))
	_tilt = rise if snap else lerpf(_tilt,rise,1.-exp(-4.36*dt))
	camera.fov = 34.
	camera.rotation = Vector3(-_tilt,.0,.0)
	camera.position = _eye + camera.basis.z * _range


func _light() -> void:
	var key := DirectionalLight3D.new()
	key.rotation = Vector3(-.838,-.711,.0)
	key.light_color = Color("fff2cf")
	key.light_energy = 1.49
	key.shadow_enabled = Settings.values.quality > 0
	key.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	key.directional_shadow_max_distance = 26.
	key.light_angular_distance = 1.6
	key.shadow_blur = 1.46
	add_child(key)
	var edge := DirectionalLight3D.new()
	edge.rotation = Vector3(-.512,2.393,.0)
	edge.light_energy = .85
	edge.light_color = Color("ffdab5")
	edge.light_specular = .422
	add_child(edge)
	var env := Environment.new()
	var sky := Sky.new()
	var colors := ProceduralSkyMaterial.new()
	colors.sky_top_color = Color("4ca0e5")
	colors.sky_horizon_color = Color("c4f8fb")
	colors.ground_horizon_color = Color("ffe2ce")
	colors.ground_bottom_color = Color("a7bdee")
	colors.sky_curve = .218
	colors.sun_angle_max = 0.
	sky.sky_material = colors
	env.sky = sky
	env.background_mode = Environment.BG_SKY
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = .358
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = .821
	env.tonemap_white = 4.
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.107
	env.ssao_enabled = Settings.values.quality > 0
	env.ssao_radius = .671
	env.ssao_intensity = 2.1
	env.fog_enabled = true
	env.fog_light_color = Color("caebfe")
	env.fog_density = .0025
	env.fog_sky_affect = .0
	camera.environment = env
	var focus := CameraAttributesPractical.new()
	focus.dof_blur_far_enabled = Settings.values.quality > 0
	focus.dof_blur_far_distance = 11.763
	focus.dof_blur_far_transition = 7.123
	focus.dof_blur_amount = .071
	camera.attributes = focus
