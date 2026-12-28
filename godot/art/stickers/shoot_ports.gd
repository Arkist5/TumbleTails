extends "res://art/stickers/shoot_stickers.gd"
## Six portraits for the travel tickets. Run at --resolution 1080x1080
## --fixed-fps 60 -s art/stickers/shoot_ports.gd and then from godot/
## sh art/stickers/build_stickers.sh ports. All models are from play.

var trail: GDScript
var desk: RefCounted
var cast: Array[Node3D] = []


func _run() -> void:
	var folder := ProjectSettings.globalize_path("res://shots/stickers")
	for word in OS.get_cmdline_user_args():
		if word.begins_with("out="):
			folder = word.trim_prefix("out=")
	DirAccess.make_dir_recursive_absolute(folder)
	seed(19133)
	trail = load("res://adventure/trail.gd")
	desk = load("res://adventure/workshop/trinkets.gd").new()
	Settings.values.quality = 2
	Settings.values.auto = false
	var studio := Studio.new()
	root.add_child(studio)
	for part in studio.get_children():
		if part is MeshInstance3D:
			part.hide()
		elif part is WorldEnvironment:
			part.environment.background_mode = Environment.BG_CLEAR_COLOR
	root.transparent_bg = true
	root.msaa_3d = Viewport.MSAA_4X
	RenderingServer.set_default_clear_color(Color(0, 0, 0, 0))
	var camera := Camera3D.new()
	root.add_child(camera)
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 4.32
	camera.position = Vector3(0.,2.96,13.)
	camera.look_at(Vector3(0.,1.3,0.))
	for model in ["res://adventure/bakery/props.glb", "res://adventure/chart/supper.glb", "res://adventure/factory/stamps.glb"]:
		desk.load_models(model)
	for chapter in trail.STOPS.size():
		var scene := Node3D.new()
		root.add_child(scene)
		cast.clear()
		match chapter:
			0: _bakery(scene)
			1: _express(scene)
			2: _bay(scene)
			3: _factory(scene)
			4: _palace(scene)
			5: _globe(scene)
		for i in 28:
			await process_frame
			for actor in cast:
				actor.skin.look_at_point(camera.position, 1.)
		await RenderingServer.frame_post_draw
		var still := root.get_texture().get_image()
		var id: String = trail.STOPS[chapter].id
		print(id, " ", still.get_used_rect(), " in ", still.get_size())
		still.save_png(folder.path_join("port_%s.png" % id))
		scene.queue_free()
		for actor in cast:
			actor.queue_free()
		await process_frame
	quit()


func _hero(stop: int, pose: Array) -> void:
	var visitor := _act(pose)
	var clothes := {}
	for piece: StringName in trail.STOPS[stop].pieces:
		clothes[Wardrobe.PIECES[piece].slot] = piece
	visitor.skin.wear(clothes)
	visitor.show_pose()
	cast.append(visitor)


func _bakery(scene: Node3D) -> void:
	_hero(0, [5, "air", .28, "happy", 23, Vector3(-.52,.537,-.08)])
	var cake: MeshInstance3D = desk.prop(scene,&"gateau",Vector3(.493,.84,.54),-.35,.94,false)
	cake.rotation.z = -.12
	var love: MeshInstance3D = desk.prop(scene,&"heart",Vector3(.573,2.16,.0),-.27,.78,false)
	love.rotation.z = -.42


func _express(scene: Node3D) -> void:
	_hero(1, [3, "wave", .61, "happy", -19, Vector3(.268,1.06,-.601)])
	var loco: Node3D = load("res://adventure/chart/cake_train.gd").new()
	scene.add_child(loco)
	loco.build(desk,false)
	for i in range(1,4):
		loco.cars[i].hide()
	loco.scale = Vector3.ONE*2.87
	loco.position = Vector3(-.28,.292,.531)
	loco.rotation = Vector3(.087,-2.33,-.105)


func _bay(scene: Node3D) -> void:
	_hero(2, [10, "air", .3, "scared", 29, Vector3(-.72,.44,.61)])
	var shark: Node3D = load("res://adventure/bay/chomper.gd").new()
	scene.add_child(shark)
	shark.build(null)
	shark.mouth = .691
	shark.rush = .66
	shark.watch = Vector2(-.198,.112)
	shark.pose(Vector3(.734,1.39,-.43),-.249,-.097,-.335,1.41)
	shark.scale = Vector3.ONE*.721


func _factory(scene: Node3D) -> void:
	_hero(3, [2, "charge", .54, "focused", -23, Vector3(.74,.1,.55)])
	var owl: MeshInstance3D = desk.prop(scene,&"press_owl",Vector3(-.52,.431,-.74),.284,.56,false)
	owl.rotation.z = .154
	for side: float in [-1.,1.]:
		var eye: MeshInstance3D = desk.prop(owl,&"owl_L" if side>0. else &"owl_R",Vector3(side*.702,2.27,1.568),.0,1.,false)
		eye.rotation.x = -.11
	desk.prop(owl,&"owl_jaw",Vector3(.0,1.24,1.475),.0,1.,false)


func _palace(scene: Node3D) -> void:
	var king: Node3D = load("res://adventure/throne/bobbin.gd").new()
	scene.add_child(king)
	king.build()
	var intent: RefCounted = load("res://adventure/throne/royal_pose.gd").new(1.21,-.195,Vector3(1.,6.5,14.))
	intent.glower = .29
	intent.mouth = 13.73
	intent.tease = .894
	intent.smile = .054
	intent.nod = Vector3(1.,-.3,6.61)
	intent.paw(1.,Vector3(2.4,3.61,1.17),Vector3(33.,14.,-19.))
	intent.paw(-1.,Vector3(-2.25,2.3,1.1),Vector3(14.,4.,9.))
	king.dress(intent)
	scene.scale = Vector3.ONE*.444
	scene.position.y = -.324


func _globe(scene: Node3D) -> void:
	var yeti: Node3D = load("res://adventure/globe/flurry.gd").new()
	scene.add_child(yeti)
	yeti.build()
	var moves: GDScript = load("res://adventure/globe/flurry_move.gd")
	var intent: Dictionary = moves.new(moves.Kind.GREET,0,false,Vector3.ZERO,Vector3.BACK,.0).picture(.62,.9)
	yeti.dress(intent)
	scene.scale = Vector3.ONE*.46
	scene.position.y = -.2
