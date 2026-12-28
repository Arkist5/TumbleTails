extends SceneTree
## Photographs the animals for the sticker book, with nothing behind them. art/stickers/build_stickers.sh
## turns the pictures into stickers. godot --path godot --resolution 900x900 -s art/stickers/shoot_stickers.gd -- [ids]
## Pictures land in shots/stickers/.

const CROWN := ["res://modes/crown/crown.glb", "crown"]
## Animals: [animal, move, seconds into it, mood, turn, where]. Things: [glb, part, where, size, turn, colour, metal].
const SHOTS := {
	top_dog = {cast = [[0, "victory_pup", 0.7, "happy", 12, Vector3.ZERO]]},
	delivery = {cast = [[3, "hang", 0.4, "smug", 14, Vector3.ZERO], [9, "air", 0.3, "scared", 0, Vector3(1.05, 1.95, 0), 90.0]]},
	goodnight = {cast = [[4, "haymaker", 0.2, "focused", 40, Vector3.ZERO]]},
	flying_kick = {cast = [[11, "dropkick", 0.2, "focused", 70, Vector3(0, 0.3, 0)]]},
	no_thanks = {cast = [[7, "guard", 0.4, "smug", 22, Vector3.ZERO]]},
	not_today = {cast = [[2, "hang", 0.4, "scared", 8, Vector3.ZERO]]},
	two_for_one = {cast = [[1, "guard_hit", 0.1, "dizzy", 25, Vector3(-0.5, 0, 0), 12.0], [5, "guard_hit", 0.1, "dizzy", -25, Vector3(0.5, 0, 0), -12.0]]},
	clean_sweep = {cast = [[8, "victory_cat", 0.6, "smug", 15, Vector3.ZERO]]},
	not_a_scratch = {cast = [[10, "fidget_otter", 0.9, "calm", 15, Vector3.ZERO]]},
	never_give_up = {cast = [[6, "charge", 0.5, "hurt", 30, Vector3.ZERO]]},
	too_rowdy = {cast = [[0, "charge", 0.5, "focused", -25, Vector3(-0.7, 0, 0)], [11, "victory_dragon", 0.5, "focused", 20, Vector3(0.7, 0, 0)]]},
	world_tour = {cast = [[10, "wave", 0.6, "happy", 15, Vector3(-0.35, 0, 0)]], things = [["res://levels/gravity/star.glb", "globe", Vector3(0.8, 0.55, 0.3), 1.0, 0.2, "4fb7f0"]]},
	at_ruins = {cast = [[0, "dance", 0.4, "happy", 14, Vector3(-0.35, 0, 0)]], things = [["res://arena/meshes/ruins.glb", "bell", Vector3(0.75, 1.75, -0.4), 0.55, 0.25, "f2b632", 0.55]]},
	at_earth = {cast = [[6, "victory_pup", 0.7, "happy", 14, Vector3(0, 0.35, 0.6)]], things = [["res://levels/earth/meshes/earth.glb", "giant", Vector3(0, 0.1, -1.6), 0.17, 0.0, "86b04a"]]},
	at_wind = {cast = [[5, "air", 0.3, "happy", 20, Vector3(0, 0.75, 0)]], things = [["res://levels/wind/gale.glb", "cloud0", Vector3(0, 0.35, 0.1), 0.8, 0.0, "f4fbff"]]},
	at_fire = {cast = [[11, "victory_dragon", 0.8, "happy", 14, Vector3(-0.45, 0, 0)]], things = [["res://levels/fire/meshes/ember.glb", "hammer", Vector3(0.75, 0.35, 0.3), 0.3, 0.25, "c98a4b"]]},
	at_water = {cast = [[9, "victory_axolotl", 0.6, "happy", 14, Vector3(-0.35, 0, 0)]], things = [["res://levels/water/meshes/water.glb", "frog", Vector3(0.8, 0, 0.6), 0.62, 0.0, "6fbf4a"]]},
	at_gravity = {cast = [[1, "air", 0.3, "happy", 14, Vector3(-0.2, 0.3, 0)]], things = [["res://levels/gravity/star.glb", "star", Vector3(0.75, 1.6, 0), 0.7, 0.15, "ffd23f"]]},
	crowned = {cast = [[3, "victory_fox", 0.6, "smug", 14, Vector3.ZERO]], crown = true},
	crown_thief = {cast = [[8, "hold", 0.3, "smug", 30, Vector3.ZERO]], things = [["res://modes/crown/crown.glb", "crown", Vector3(0.62, 0.55, 0.7), 1.25, 0.25]]},
	tick_tock = {cast = [[7, "laugh", 0.5, "happy", 14, Vector3(-0.35, 0, 0)]], things = [["res://modes/tick/bomb.glb", "", Vector3(0.7, 1.55, 0.2), 1.0, -0.1]]},
	last_second = {cast = [[2, "punch", 0.12, "scared", 55, Vector3(-0.3, 0, 0)]], things = [["res://modes/tick/bomb.glb", "", Vector3(0.75, 1.3, 0.4), 1.15, 0.12]]},
	paw_ball = {cast = [[4, "kick", 0.19, "focused", 35, Vector3(-0.3, 0, 0)]], ball = Vector3(0.85, 0.8, 0.3)},
	boss_down = {cast = [[1, "victory_bun", 0.6, "happy", 14, Vector3(-0.85, 0, -0.6)], [0, "victory_pup", 0.7, "happy", -10, Vector3(0.85, 0, -0.6)]], boss = Vector3(0, -2.1, -13.0)},
	pancake = {cast = [[0, "toy_mallet", 0.3, "focused", 45, Vector3(-0.45, 0, 0)]], toys = [["mallet_head", Vector3(0.62, 2.15, 0.45), 1.25, Vector3(0.25, 0.4, 2.45)], ["mallet_grip", Vector3(0.62, 2.15, 0.45), 1.25, Vector3(0.25, 0.4, 2.45)]]},
	long_reach = {cast = [[5, "toy_shot", 0.12, "focused", 60, Vector3(-0.75, 0, 0)]], toys = [["glove_box", Vector3(0.0, 1.0, 0.35), 1.1, Vector3(0, 1.2, 0)], ["glove_fist", Vector3(1.15, 1.15, 0.5), 1.7, Vector3(0, 1.2, 0)]]},
	bubble_wrap = {cast = [[7, "air", 0.3, "scared", 12, Vector3(0, 0.35, 0)]], soap = [Vector3(0, 1.45, 0), 1.5]},
	rainy_day = {cast = [[2, "wave", 0.6, "calm", 14, Vector3(-0.2, 0, 0)]], toys = [["umbrella_top", Vector3(0.3, 2.2, 0.1), 1.3, Vector3(-0.2, 0, -0.25)], ["umbrella_pole", Vector3(0.3, 2.2, 0.1), 1.3, Vector3(2.94, 0, 0.25)]]},
	fowl_play = {cast = [[8, "laugh", 0.5, "smug", 14, Vector3(-0.4, 0, 0)]], toys = [["chicken", Vector3(0.7, 0.35, 0.6), 1.8, Vector3(0.1, 0.5, -0.2)]]},
	pie_face = {cast = [[4, "guard_hit", 0.1, "dizzy", 0, Vector3.ZERO, 6.0]], toys = [["splat", Vector3(0.12, 2.12, 0.55), 0.62, Vector3(1.2, 0, 0.3)], ["pie_tin", Vector3(0.95, 0.9, 0.6), 1.7, Vector3(1.1, 0, -0.5)], ["pie_cream", Vector3(0.95, 0.9, 0.6), 1.7, Vector3(1.1, 0, -0.5)]]},
	excuse_me = {cast = [[1, "startle", 0.25, "scared", 10, Vector3(0, 0.75, 0)]], toys = [["cushion", Vector3(0, 0.25, 0.4), 1.9, Vector3(0.5, 0, 0)]]},
	toy_box = {cast = [[10, "cheer", 0.5, "happy", 0, Vector3(0, 0.25, -0.4)]], toys = [["chicken", Vector3(-1.0, 0.7, 0.4), 1.5, Vector3(0.1, 0.4, 0.4)], ["cushion", Vector3(0, 0.2, 0.9), 1.4, Vector3(0.5, 0, 0)], ["glove_fist", Vector3(1.0, 0.75, 0.4), 1.5, Vector3(0, 0.4, 0)]]},
	party_win = {cast = [[9, "dance", 0.4, "happy", -16, Vector3(-0.75, 0, -0.3)], [3, "cheer", 0.5, "happy", 16, Vector3(0.75, 0, -0.3)], [0, "victory_pup", 0.7, "happy", 0, Vector3(0, 0.1, 0.5)]]},
	party_five = {cast = [[6, "victory_lop", 0.6, "smug", 14, Vector3(-0.2, 0, 0)]], things = [["res://levels/gravity/star.glb", "star", Vector3(0.8, 1.75, 0), 0.75, 0.15, "ffd23f"], ["res://levels/gravity/star.glb", "star", Vector3(-1.0, 1.0, 0.4), 0.55, -0.25, "ffd23f"]]},
	dream_team = {cast = [[0, "cheer", 0.5, "happy", 22, Vector3(-0.6, 0, 0)], [3, "cheer", 0.62, "happy", -22, Vector3(0.6, 0, 0)]]},
	hat_trick = {cast = [[5, "victory_duck", 0.6, "smug", 12, Vector3(-0.1, 0.75, -0.5)]], balls = [Vector3(-0.85, 0.55, 0.4), Vector3(0.0, 0.4, 0.8), Vector3(0.85, 0.55, 0.4)]},
	big_heart = {cast = [[2, "clap", 0.4, "happy", 12, Vector3.ZERO]], heart = Vector3(0.75, 1.75, 0.5)},
	grumble_more = {cast = [[11, "victory_dragon", 0.7, "smug", 10, Vector3(0, 0.1, 1.2)]], boss = Vector3(0, -2.2, -11.0)},
	long_reign = {cast = [[8, "proud", 0.6, "smug", 14, Vector3.ZERO]], crown = true},
	photo_finish = {cast = [[7, "victory_panda", 0.6, "happy", 14, Vector3(0.8, 0, 0)], [4, "air", 0.3, "scared", -30, Vector3(0.1, 0.25, -0.3), 40.0]]},
	ding_dong = {cast = [[6, "guard_hit", 0.1, "dizzy", 25, Vector3(-0.65, 0, 0), 14.0]], things = [["res://arena/meshes/ruins.glb", "bell", Vector3(0.7, 1.6, 0.2), 0.7, 0.35, "f2b632", 0.55]]},
	bullseye = {cast = [[4, "throw_forward", 0.16, "focused", 55, Vector3(-0.45, 0, 0)]], things = [["res://arena/meshes/ruins.glb", "pot", Vector3(0.95, 1.35, 0.3), 1.4, 0.5, "d9764a"]]},
	sandman = {cast = [[9, "sleeping", 1.0, "asleep", 0, Vector3(-0.1, 0.25, 0.3)], [10, "sleeping", 1.2, "asleep", 20, Vector3(0.2, 0.95, -0.2)]]},
	flawless = {cast = [[1, "proud", 0.6, "smug", 14, Vector3.ZERO]], things = [["res://levels/gravity/star.glb", "star", Vector3(0.85, 1.7, 0.2), 0.7, 0.15, "ffd23f"]]},
	full_house = {cast = [[2, "charge", 0.5, "focused", 25, Vector3(-1.05, 0, -0.5)], [7, "charge", 0.4, "focused", 0, Vector3(0, 0.25, -0.9)], [9, "charge", 0.3, "focused", -25, Vector3(1.05, 0, -0.5)], [3, "victory_fox", 0.6, "smug", 0, Vector3(0, -0.1, 0.9)]]},
	regular = {cast = [[10, "cheer", 0.5, "happy", 14, Vector3(-0.2, 0, 0)]], things = [["res://levels/gravity/star.glb", "star", Vector3(0.85, 1.0, 0.4), 0.55, 0.15, "ffd23f"]]},
	legend = {cast = [[11, "proud", 0.6, "smug", 14, Vector3.ZERO]], crown = true, things = [["res://levels/gravity/star.glb", "star", Vector3(0.95, 1.2, 0.2), 0.7, 0.15, "ffd23f"]]},
	menagerie = {cast = [[8, "wave", 0.5, "happy", 20, Vector3(-1.1, 0.55, -1.0)], [5, "wave", 0.6, "happy", -20, Vector3(1.1, 0.55, -1.0)], [1, "cheer", 0.5, "happy", 12, Vector3(-0.65, 0, 0.2)], [0, "cheer", 0.6, "happy", -12, Vector3(0.65, 0, 0.2)]]},
	castle_win = {cast = [[0, "victory_pup", 0.7, "happy", 14, Vector3(-0.85, 0, 0.3)]], kings = [[Vector3(0.7, 0.85, -0.2), 0, 1, 1]]},
	castle_deliver = {cast = [[8, "hold", 0.3, "smug", 60, Vector3(-0.75, 0, 0.2)]], kings = [[Vector3(0.45, 1.05, 0.1), 1, 0, 3]]},
	castle_three = {cast = [], kings = [[Vector3(-1.15, 0.85, -0.5), 0, 0, 0], [Vector3(1.15, 0.85, -0.5), 1, 0, 4], [Vector3(0, 0.75, 0.9), 0, 1, 3]]},
	castle_heavy = {cast = [[6, "hold", 0.3, "hurt", 62, Vector3(-1.0, 0, 0.5)]], kings = [[Vector3(0.5, 1.2, 0.1), 1, 4, 2]]},
	castle_air = {cast = [[5, "air", 0.3, "happy", 40, Vector3(-0.75, 0.75, 0.3), 14.0]], kings = [[Vector3(0.6, 1.75, 0.2), 1, 0, 3]], things = [["res://modes/castle/meshes/beyond.glb", "cloud_a", Vector3(0, 0.1, -0.6), 0.3, 0.0, "ffe3ec"]]},
	castle_shot = {cast = [[2, "air", 0.3, "scared", 40, Vector3(-0.35, 1.15, 0.3), -35.0]], sweets = [["Frame", Vector3(0.1, 0, -0.4), 0.55, 0.45], ["Arm_0", Vector3(0.1, 0, -0.4), 0.55, 0.45], ["Wheel0", Vector3(0.1, 0, -0.4), 0.55, 0.45]]},
	castle_cake = {cast = [], kings = [[Vector3(-0.15, 1.1, -0.2), 0, 3, 5]], sweets = [["Cake", Vector3(0.85, 0.1, 1.2), 1.2, 0.5], ["Cake", Vector3(-1.05, 0.1, 1.0), 1.0, -0.4]]},
	castle_bomb = {cast = [[3, "laugh", 0.5, "smug", 14, Vector3(-0.6, 0, 0)]], sweets = [["Pumpkin", Vector3(0.75, 0.55, 0.6), 1.5, -0.2], ["Stem", Vector3(0.75, 0.55, 0.6), 1.5, -0.2]]},
	castle_jelly = {cast = [[10, "air", 0.3, "happy", 14, Vector3(0, 0.95, 0)]], things = [["res://modes/castle/meshes/field.glb", "jelly", Vector3(0, 0.0, 0.3), 1.1, 0.0, "ff4f7d"]]},
	castle_choc = {cast = [[1, "startle", 0.25, "scared", 10, Vector3.ZERO]], dip = 1.0},
	castle_guard = {cast = [[7, "guard", 0.4, "focused", 24, Vector3(-0.75, 0, 0.7)]], kings = [[Vector3(0.6, 1.05, -0.3), 0, 0, 0]]},
	sky_duck = {cast = [[2, "air", 0.3, "happy", 20, Vector3(0, 0.95, -0.1)]], sky = [["duck", Vector3(0, -0.15, 0.2), 0.52, 0.35]]},
	sky_bowl = {cast = [[6, "kick", 0.19, "smug", 50, Vector3(-1.15, 0, 0.5)]], sky = [["duck", Vector3(0.55, 0, 0), 0.68, 0.5]]},
	sky_pinata = {cast = [[7, "punch", 0.12, "happy", 60, Vector3(-0.85, 0, 0.3)]], sky = [["pinata", Vector3(0.6, 1.3, 0), 1.15, -0.7]]},
	sky_bat = {cast = [[4, "punch", 0.12, "focused", 55, Vector3(-0.5, 0, 0)]], fish = Vector3(0.75, 1.35, 0.4)},
	snow_rolled = {cast = [[2, "startle", 0.25, "scared", 8, Vector3(0, 0.95, 0)]], snow = [[Vector3(0, 0.72, 0.1), 1.08]]},
	snow_return = {cast = [[7, "guard", 0.4, "smug", 40, Vector3(-0.7, 0, 0)]], snow = [[Vector3(0.75, 1.35, 0.5), 0.62]]},
	snow_mail = {cast = [[0, "cheer", 0.5, "happy", 16, Vector3(-0.95, 0, 0.7)], [3, "startle", 0.25, "happy", -8, Vector3(0.55, 1.15, -0.3)]], snow = [[Vector3(0.55, 0.85, -0.2), 1.15]]},
	at_claw = {cast = [[8, "victory_cat", 0.6, "happy", 14, Vector3(-0.55, 0, 0.4)]], claw = [Vector3(0.75, 2.75, -0.5), 0.62, 1.0, 0.5], prize = ["bear", Vector3(0.85, 0.1, 0.4), 1.0, -0.35, "ffb21f"]},
	claw_loose = {cast = [[9, "air", 0.3, "happy", 16, Vector3(-0.55, 0.0, 0.8)]], claw = [Vector3(0.5, 2.7, -0.5), 0.7, 1.0, 0.5]},
	claw_friend = {cast = [[4, "cheer", 0.5, "happy", 18, Vector3(-0.95, 0, 0.8)], [1, "air", 0.3, "scared", -8, Vector3(0.6, 0.62, 0)]], claw = [Vector3(0.6, 2.68, 0), 0.8, 0.35, 0.5]},
	claw_winner = {cast = [[7, "air", 0.3, "scared", 6, Vector3(0, 0, 0)]], claw = [Vector3(0, 2.45, 0), 1.0, 0.3, 0.52]},
	snow_boop = {cast = [[8, "punch", 0.12, "smug", 68, Vector3(-0.98, 0.35, 0.9)]], yeti = [Vector3(0.55, -0.35, -0.6), 0.42, -0.35]},
	castle_heave = {cast = [[4, "hold", 0.3, "happy", 70, Vector3(-1.35, 0, 0)], [9, "hold", 0.3, "happy", -70, Vector3(1.35, 0, 0)]], kings = [[Vector3(0, 1.45, 0.1), 1, 2, 3]]},
}


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://shots/stickers"))
	print("moves ", load("res://motion/moves.gd").names())
	var studio := Studio.new()
	root.add_child(studio)
	for part in studio.get_children():
		if part is MeshInstance3D:
			part.hide()
		elif part is WorldEnvironment:
			part.environment.background_mode = Environment.BG_CLEAR_COLOR
	root.transparent_bg = true
	RenderingServer.set_default_clear_color(Color(0, 0, 0, 0))
	var camera := Camera3D.new()
	camera.fov = 24.0
	root.add_child(camera)
	await process_frame
	var only := OS.get_cmdline_user_args()
	for id: String in SHOTS:
		if only and not only[0].split(",").has(id):
			continue
		var shot: Dictionary = SHOTS[id]
		var made: Array[Node3D] = []
		for spot: Array in shot.cast:
			made.append(_act(spot))
		for thing: Array in shot.get("things", []):
			made.append(_thing(thing))
		if shot.has("ball"):
			made.append(_ball(shot.ball))
		for at: Vector3 in shot.get("balls", []):
			made.append(_ball(at))
			made[-1].scale = Vector3.ONE * 0.75
		for toy: Array in shot.get("toys", []):
			var part: MeshInstance3D = load("res://toys/toy_art.gd").part(StringName(toy[0]), toy[1])
			root.add_child(part)
			part.scale = Vector3.ONE * toy[2]
			part.rotation = toy[3]
			made.append(part)
		if shot.has("soap"):
			var soap: MeshInstance3D = load("res://toys/toy_art.gd").soap_ball(shot.soap[1])
			root.add_child(soap)
			soap.position = shot.soap[0]
			made.append(soap)
		for king: Array in shot.get("kings", []):
			made.append(_hamster(king))
		for sweet: Array in shot.get("sweets", []):
			made.append(_sweet(sweet))
		for big: Array in shot.get("sky", []):
			var part: MeshInstance3D = load("res://surprises/sky_art.gd").part(StringName(big[0]))
			root.add_child(part)
			part.position = big[1]
			part.scale = Vector3.ONE * big[2]
			part.rotation.y = big[3]
			made.append(part)
		if shot.has("fish"):
			var fish: MeshInstance3D = load("res://toys/toy_art.gd").part(&"fish", shot.fish)
			root.add_child(fish)
			fish.scale = Vector3.ONE * 1.6
			fish.rotation = Vector3(-0.5, 1.1, 0.3)
			made.append(fish)
		for ball: Array in shot.get("snow", []):
			made.append(_snowball(ball))
		if shot.has("yeti"):
			made.append(_yeti(shot.yeti))
		if shot.has("claw"):
			made.append(_claw(shot.claw))
		if shot.has("prize"):
			made.append(_prize(shot.prize))
		if shot.has("dip"):
			made[0].skin.set_dipped(shot.dip)
		if shot.has("heart"):
			made.append(_heart(shot.heart))
		if shot.has("boss"):
			made.append(_boss(shot.boss))
		if shot.has("crown"):
			var crown := _thing([CROWN[0], CROWN[1], Vector3.ZERO, 1.0, 0.0])
			crown.global_transform = load("res://modes/crown/crown.gd")._seat_on(made[0])
			made.append(crown)
		camera.position = Vector3(0, 1.9, 9.0)
		camera.look_at(Vector3(0, 1.25, 0))
		for wait in 6 if shot.has("kings") else 2:
			await create_timer(0.2).timeout
			for one in made:
				if one.has_method("show_pose"):
					one.skin.look_at_point(camera.position)
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://shots/stickers/%s.png" % id)
		for one in made:
			one.queue_free()
		await process_frame
	quit()


func _act(spot: Array) -> Node3D:
	var actor: Node3D = load("res://motion/stand_in.gd").new()
	actor.animal = spot[0]
	actor.facing = deg_to_rad(spot[4])
	root.add_child(actor)
	actor.position = spot[5]
	if spot[5].y > 0.0:
		actor.height = func(_x: float, _z: float) -> float: return spot[5].y
	for tick in 60:
		actor.tick(1.0 / 120.0)
	if load("res://motion/moves.gd").has(StringName(spot[1])):
		actor.motion.play(StringName(spot[1]), 1)
	else:
		print("no move ", spot[1])
	for tick in roundi(spot[2] * 120.0):
		actor.tick(1.0 / 120.0)
	actor.show_pose()
	actor.skin.set_mood(StringName(spot[3]))
	if spot.size() > 6:
		var turn := Transform3D(Basis(Vector3.BACK, deg_to_rad(spot[6])), Vector3.ZERO)
		var at := Transform3D(Basis(), spot[5])
		actor.skin.global_transform = at * turn * at.affine_inverse() * actor.skin.global_transform
	return actor


## The real one from Paw Ball.
func _ball(at: Vector3) -> Node3D:
	var ball := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 0.78
	sphere.height = 1.56
	ball.mesh = sphere
	ball.material_override = load("res://modes/ball/park_look.gd").shared("ball")
	root.add_child(ball)
	ball.position = at
	ball.rotation = Vector3(0.5, 0.4, 0.2)
	return ball


func _snowball(what: Array) -> Node3D:
	var village: Node3D = (load("res://adventure/globe/village.glb") as PackedScene).instantiate()
	var ball: MeshInstance3D = village.find_child("ball", true, false).duplicate()
	village.free()
	root.add_child(ball)
	ball.material_override = load("res://adventure/globe/snow_globe.gd")._cloth()
	ball.position = what[0]
	ball.scale = Vector3.ONE * what[1]
	ball.rotation = Vector3(0.4, 0.7, 0.2)
	return ball


## [part, where, size, turn, dye].
func _prize(what: Array) -> Node3D:
	var paint := ShaderMaterial.new()
	paint.shader = load("res://levels/claw/claw_made.gdshader")
	var piece := MeshInstance3D.new()
	piece.mesh = load("res://levels/claw/claw_builder.gd").load_art()[what[0]]
	piece.material_override = paint
	root.add_child(piece)
	piece.position = what[1]
	piece.scale = Vector3.ONE * what[2]
	piece.rotation.y = what[3]
	piece.set_instance_shader_parameter(&"dye", Color(what[4]))
	return piece


## [where the hub is, size, how far open, turn].
func _claw(what: Array) -> Node3D:
	var art: Dictionary = load("res://levels/claw/claw_builder.gd").load_art()
	var paint := ShaderMaterial.new()
	paint.shader = load("res://levels/claw/claw_made.gdshader")
	var hub := Node3D.new()
	root.add_child(hub)
	var parts := [["claw_hub", Transform3D.IDENTITY]]
	for i in 3:
		var bend := Basis(Vector3.RIGHT, -deg_to_rad(lerpf(4.0, 34.0, what[2])))
		parts.append(["claw_finger", Transform3D(Basis(Vector3.UP, TAU * i / 3.0)) * Transform3D(bend, Vector3(0, -0.28, 0.62))])
	for part: Array in parts:
		var piece := MeshInstance3D.new()
		piece.mesh = art[part[0]]
		piece.material_override = paint
		hub.add_child(piece)
		piece.transform = part[1]
	hub.position = what[0]
	hub.scale = Vector3.ONE * what[1]
	hub.rotation.y = what[3]
	return hub


## Dizzy, with his nose out.
func _yeti(what: Array) -> Node3D:
	var holder := Node3D.new()
	root.add_child(holder)
	holder.position = what[0]
	holder.scale = Vector3.ONE * what[1]
	holder.rotation.y = what[2]
	var yeti: Node3D = load("res://adventure/globe/flurry.gd").new()
	holder.add_child(yeti)
	yeti.build()
	var moves: GDScript = load("res://adventure/globe/flurry_move.gd")
	yeti.dress(moves.new(moves.Kind.GREET, 0, false, Vector3.ZERO, Vector3.BACK, 0.0).picture(1.99, 1.1).merged({daze = 1.0, open = 0.0, jaw = 24.0, brow = -0.8}, true))
	return holder


func _heart(at: Vector3) -> Node3D:
	var curve := PackedVector2Array()
	for step in 40:
		var t := TAU * step / 40.0
		curve.append(Vector2(16.0 * pow(sin(t), 3.0), 13.0 * cos(t) - 5.0 * cos(2.0 * t) - 2.0 * cos(3.0 * t) - cos(4.0 * t)) * 0.036)
	var shape := CSGPolygon3D.new()
	shape.polygon = curve
	shape.depth = 0.35
	var paint := StandardMaterial3D.new()
	paint.albedo_color = Color("ff3f64")
	paint.roughness = 0.35
	paint.rim_enabled = true
	shape.material = paint
	root.add_child(shape)
	shape.position = at
	shape.rotation = Vector3(0, -0.3, -0.12)
	return shape


## A king of Crumblecake: [where, side, cakes, mood].
func _hamster(what: Array) -> Node3D:
	var king: RigidBody3D = load("res://modes/castle/castle_king.gd").new()
	king.setup(what[1])
	king.freeze = true
	king.set_physics_process(false)
	king.bites = what[2]
	king.look.posed = what[3]
	root.add_child(king)
	king.global_position = what[0]
	return king


## A part of the castle's catapult, cake or pumpkin: [part, where, size, turn].
func _sweet(what: Array) -> Node3D:
	var holder := Node3D.new()
	root.add_child(holder)
	load("res://modes/castle/castle_king_art.gd").part(what[0], holder, "glow" if what[0] == "Pumpkin" else "sweet")
	holder.position = what[1]
	holder.scale = Vector3.ONE * what[2]
	holder.rotation.y = what[3]
	return holder


## Grumblegear, seeing stars.
func _boss(at: Vector3) -> Node3D:
	var boss: Node3D = load("res://modes/boss/boss_rig.gd").new()
	root.add_child(boss)
	boss.stand(at, 0.0)
	boss.mood = &"dizzy" if boss.MOODS.has(&"dizzy") else &"hurt"
	for tick in 240:
		boss.advance(1.0 / 120.0)
	return boss


func _thing(what: Array) -> Node3D:
	var glb: Node3D = (load(what[0]) as PackedScene).instantiate()
	var holder := Node3D.new()
	root.add_child(holder)
	if what[1]:
		var part := glb.find_child(what[1], true, false) as Node3D
		var copy := part.duplicate() as Node3D
		copy.transform = Transform3D(copy.basis, Vector3.ZERO)
		holder.add_child(copy)
		glb.free()
	else:
		holder.add_child(glb)
	# Arena parts get their paint from arena shaders. Here one colour is enough.
	for mesh: MeshInstance3D in holder.find_children("*", "MeshInstance3D", true, false):
		for surface in mesh.mesh.get_surface_count():
			if what.size() > 5:
				var paint := StandardMaterial3D.new()
				paint.albedo_color = Color(what[5])
				paint.roughness = 0.45
				paint.metallic = what[6] if what.size() > 6 else 0.0
				paint.rim_enabled = true
				paint.rim = 0.4
				mesh.set_surface_override_material(surface, paint)
	holder.position = what[2]
	holder.scale = Vector3.ONE * what[3]
	holder.rotation.z = what[4]
	return holder
