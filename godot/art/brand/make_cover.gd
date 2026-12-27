extends SceneTree
## Opening illustration, photographed from the real character rigs.
## Run from godot/ with --resolution 3648x2052 --borderless --fixed-fps 60
## -s art/brand/make_cover.gd -- out=ABSOLUTE_PNG. No game profile.

const DESIGN := Vector2(1920, 1080)
const CENTRE := DESIGN / 2.
const WORLD := 3.18
const PX := 1080. / WORLD
const PALETTE := ["fffac8", "ff715b", "49ffe0", "ffcf4b", "fe87b4", "f8fdff"]
var scene := SubViewport.new()
var eye := Camera3D.new()
var actors: Array[Node3D] = []
var args := {}


func _initialize() -> void:
	for option in OS.get_cmdline_user_args():
		args[option.get_slice("=", 0)] = option.get_slice("=", 1)
	_print.call_deferred()


func _print() -> void:
	if root.size.x < 1920 or root.size.x * 9 != root.size.y * 16:
		printerr("Use a 16:9 window, at least 1920x1080. Got ", root.size)
		quit(1)
		return
	if not args.has("out"):
		printerr("Supply out=FILE.png")
		quit(1)
		return
	seed(83421)
	Settings.values.quality = 2
	Settings.values.auto = false
	root.content_scale_size = DESIGN
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	root.msaa_2d = Viewport.MSAA_4X
	var felt := ColorRect.new()
	felt.size = DESIGN
	felt.material = ShaderMaterial.new()
	felt.material.shader = load("res://art/brand/felt.gdshader")
	root.add_child(felt)
	var back := Control.new()
	back.size = DESIGN
	root.add_child(back)
	back.draw.connect(_sprinkle.bind(back))
	scene.size = root.size
	scene.own_world_3d = true
	scene.transparent_bg = true
	scene.msaa_3d = Viewport.MSAA_4X
	scene.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(scene)
	scene.add_child(eye)
	eye.projection = Camera3D.PROJECTION_ORTHOGONAL
	eye.size = WORLD
	eye.position = Vector3(0, 0, 19)
	eye.current = true
	_light()
	_cast()
	var picture := TextureRect.new()
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.size = DESIGN
	picture.texture = scene.get_texture()
	picture.material = ShaderMaterial.new()
	picture.material.shader = load("res://art/brand/cutout.gdshader")
	root.add_child(picture)
	var brand := load("res://front/ui/brand.gd").new() as Control
	root.add_child(brand)
	brand.clock = 2.31
	brand.set_process(false)
	brand.position = CENTRE - brand.pivot_offset + Vector2(0., -8.)
	brand.scale = Vector2.ONE * .977
	var top := Control.new()
	top.size = DESIGN
	root.add_child(top)
	top.draw.connect(_tag.bind(top))
	for frame in 47:
		await process_frame
		if frame == 30:
			for actor in actors:
				actor.skin.look_at_point(eye.position, 3.)
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	image.convert(Image.FORMAT_RGB8)
	if image.get_width() > 1920:
		image.resize(1920, 1080, Image.INTERPOLATE_LANCZOS)
	var result := image.save_png(args.out)
	print("Cover ", root.size, " to ", image.get_size(), " ", error_string(result))
	quit(int(result != OK))


func _light() -> void:
	var world := Environment.new()
	var sky := Sky.new()
	var dome := ProceduralSkyMaterial.new()
	dome.sky_top_color = Color("7ac7f8")
	dome.sky_horizon_color = Color("f5f1fa")
	dome.ground_horizon_color = Color("fce5ed")
	dome.ground_bottom_color = Color("b8cff4")
	dome.sun_angle_max = 0.
	sky.sky_material = dome
	world.sky = sky
	world.background_mode = Environment.BG_CLEAR_COLOR
	world.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	world.ambient_light_energy = .395
	world.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	world.tonemap_mode = Environment.TONE_MAPPER_ACES
	world.tonemap_exposure = .74
	world.tonemap_white = 4.
	world.ssao_enabled = true
	world.ssao_radius = .47
	world.ssao_intensity = 2.44
	world.adjustment_enabled = true
	world.adjustment_saturation = 1.12
	eye.environment = world
	for setup in [[-42., -32., "ffebd1", 1.22], [-24., 138., "fff6d6", 1.74], [-11., 48., "d4f5ff", .21]]:
		var sun := DirectionalLight3D.new()
		sun.rotation_degrees = Vector3(setup[0], setup[1], 0)
		sun.light_color = Color(setup[2])
		sun.light_energy = setup[3]
		sun.light_angular_distance = 1.84
		sun.shadow_enabled = setup[3] > 1.
		sun.shadow_blur = 1.47
		sun.shadow_bias = .015
		sun.shadow_normal_bias = .715
		sun.directional_shadow_max_distance = 26.
		sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
		scene.add_child(sun)


func _where(x: float, y: float) -> Vector3:
	return Vector3(x - CENTRE.x, CENTRE.y - y, 0) / PX


func _cast() -> void:
	_actor(0, .287, 22., -16., _where(320, 546))
	_actor(1, .223, -17., 16., _where(1638, 574))
	# Defer loading the rigs until the game's autoloads are ready.
	var king: RigidBody3D = load("res://modes/castle/castle_king.gd").new()
	king.setup(1)
	king.freeze = true
	king.set_physics_process(false)
	king.bites = 1
	king.look.posed = king.look.Mood.PROUD
	scene.add_child(king)
	king.position = _where(965, 330)
	king.look.scale = Vector3.ONE * .58
	king.rotation = Vector3(.482, 0., .14)
	# Freeze him mid-wink, paws on the title.
	king.look.set_process(false)
	for frame in 48:
		king.look._process(1. / 60.)
	king.look._pose[3] = -.81
	king.look._pose[4] = .91
	king.look._act.base = 0.
	king.look._act.wave = 1.
	king.look._act.wink = 1.
	king.look._show_face(king.look.Mood.PROUD, 1./60.)


func _actor(index: int, at: float, turn: float, roll: float, where: Vector3) -> void:
	var body: Node3D = load("res://motion/stand_in.gd").new()
	body.animal = index
	body.quiet = true
	body.facing = deg_to_rad(turn)
	scene.add_child(body)
	for frame in 60:
		body.tick(1. / 120.)
	body.jump()
	for frame in roundi(at * 120.):
		body.tick(1. / 120.)
	body.show_pose()
	body.skin.set_mood(&"happy", 3.)
	body.skin._next_blink = 9.
	var tilt := Basis(Vector3.RIGHT, .045 if index == 0 else .02)
	var shrink := Vector3.ONE * (.935 if index == 0 else .958)
	var to := Transform3D(Basis(Vector3.BACK, deg_to_rad(roll)) * tilt.scaled(shrink), where)
	body.skin.global_transform = to * Transform3D(Basis.IDENTITY, Vector3.DOWN - body.position) * body.skin.global_transform
	body.skin.settle()
	body.skin.look_at_point(eye.position, 3.)
	actors.append(body)


func _sprinkle(on: Control) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 515
	for pack in [[161., 158., 158., .32], [638., 159., 103., -.37], [1750., 818., 197., .2],
			[189., 912., 136., -.4], [1328., 937., 111., .32], [1756., 163., 139., -.24], [574., 794., 108., .51]]:
		var extent := Vector2.ONE * float(pack[2])
		on.draw_set_transform(Vector2(pack[0], pack[1]), pack[3])
		on.draw_texture_rect(Icons.get_icon("paw", Color("075fa1"), 256), Rect2(-extent*.5, extent), false, Color(1., 1., 1., .16))
	for i in 90:
		var at := Vector2(rng.randf_range(86., 1834.), rng.randf_range(74., 1006.))
		if absf(at.x - 960.) < 418. and at.y > 305. and (at.y < 731. or (at.y > 829. and at.y < 976.)):
			continue
		var hue := Color(PALETTE[rng.randi_range(0, PALETTE.size()-1)])
		var f := rng.randf_range(.45, 1.22)
		on.draw_set_transform(at, rng.randf_range(-PI, PI), Vector2.ONE*f)
		if (at.x > 1480. and at.y > 805.) or at.distance_to(Vector2(744, 207)) < 48.:
			continue
		if i % 3 == 0:
			on.draw_circle(Vector2.ZERO, 7., hue, true, -1., true)
		else:
			on.draw_line(Vector2(-9, 0), Vector2(9, 0), hue, 8., true)
	for fleck in [[643., 246., 42.], [708., 177., 17.], [1240., 201., 36.], [1278., 236., 15.],
			[449., 859., 31.], [1396., 804., 36.], [1741., 918., 23.]]:
		var r := float(fleck[2])
		on.draw_set_transform(Vector2(fleck[0], fleck[1]), 0., Vector2.ONE * r)
		var pin := PackedVector2Array([Vector2.UP, Vector2(.2, -.26), Vector2(.77, 0),
				Vector2(.2, .26), Vector2.DOWN, Vector2(-.2, .26), Vector2(-.77, 0), Vector2(-.2, -.26)])
		on.draw_colored_polygon(pin, Color("fff9cc"))
	on.draw_set_transform(Vector2.ZERO)


func _tag(on: Control) -> void:
	var centre := Vector2(960, 906)
	var words := "Getting the party ready"
	var letters := 38
	var wide := Look.strong.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, letters).x
	var tag := Rect2(centre-Vector2(wide*.5+88., 55.), Vector2(wide+176., 110.))
	var navy := Look.INK
	on.draw_style_box(Look.box(Color("04204e77"), 26., 0), Rect2(tag.position+Vector2(0, 11), tag.size))
	on.draw_style_box(Look.box(Color("101e49"), 26., 0), Rect2(tag.position+Vector2(0, 5), tag.size))
	on.draw_style_box(Look.box(navy, 26., 0), tag)
	var seam := tag.grow(-10)
	var points := PackedVector2Array()
	for corner in 4:
		var v := Vector2.RIGHT.rotated(.5*PI*corner)
		var c := centre + (seam.size*.5-Vector2.ONE*16.) * (v+v.orthogonal())
		for i in 11:
			points.append(c + 16.*v.rotated(-.5*PI*(1.-i/10.)))
	points.append(points[0])
	var curve := Curve2D.new()
	for point in points:
		curve.add_point(point)
	var length := curve.get_baked_length()
	var stitches := roundi(length/17.)
	for stitch in stitches:
		var first := curve.sample_baked(length*(stitch+.23)/stitches)
		var last := curve.sample_baked(length*(stitch+.77)/stitches)
		on.draw_line(first, last, Color("829bc0"), 2.35, true)
	on.draw_texture_rect(Icons.get_icon("paw", Look.SUN), Rect2(tag.position+Vector2(37, 28), Vector2(53, 53)), false)
	on.draw_string(Look.strong, centre+Vector2(-wide*.5+25., 13.), words, HORIZONTAL_ALIGNMENT_LEFT, -1, letters, Look.CREAM)
