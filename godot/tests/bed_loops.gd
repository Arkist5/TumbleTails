extends SceneTree
## Every place has a tune of its own, and the music hands over to itself without a gap or a jump.


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var kit: RefCounted = load("res://tests/front_kit.gd").new(self, "loops")
	await kit.open_game()
	var bank: GDScript = load("res://front/sound/bank.gd")
	var places: Array = load("res://front/match/match_setup.gd").LEVELS.duplicate()
	for mode: Dictionary in load("res://modes/modes.gd").ALL:
		places.append_array(mode.arenas)
	places.append_array(load("res://adventure/trail.gd").STOPS)
	var owners := {
		"music_menu": "the menu", "music_chart": "chapter map", "music_wish": "birthday",
		"music_starfall": "Bobbin, Act II", "music_last_stand": "Bobbin, Act III",
	}
	for place: Dictionary in places:
		var arena: Node = (load(place.scene) as PackedScene).instantiate()
		root.add_child(arena)
		var id := String(arena.music)
		arena.free()
		var alone: bool = not owners.has(id)
		kit.check(alone, "%s plays %s%s" % [place.title, id, "" if alone else ", but so does " + owners[id]])
		owners[id] = place.title
	kit.check(places.size() >= 13, "%d places looked at" % places.size())
	for id: String in owners:
		var there: bool = bank.has(id)
		var long: float = bank.length(id) if there else 0.0
		kit.check(there and long > 40.0 and bank.start(id) + long <= bank.stream(id).get_length() + 0.05, "%s is there: %.0f s" % [id, long])

	var bed: Node = load("res://front/sound/bed.gd").new(&"Music")
	# Close the test decks with the game, before the final audio buffers
	# drain. A sibling of Main would still be playing when the tree quits.
	kit.main.add_child(bed)
	bed.play("music_ruins")
	await kit.seconds(1.5)
	var before: float = bed._players[bed._on].volume_linear
	bed.play("music_ruins")
	kit.check(is_equal_approx(before, bed._players[bed._on].volume_linear), "asking again changes nothing")
	bed._players[bed._on].seek(bank.start("music_ruins") + bank.length("music_ruins") - bed.FADE + .03)
	OS.delay_msec(120)
	await kit.frames(20)
	kit.check(bed._players[0].playing and bed._players[1].playing, "at the end it overlaps with its own start")
	await kit.seconds(1.5)
	kit.check(int(bed._players[0].playing) + int(bed._players[1].playing) == 1, "then one player carries on")
	# The game's clock and the recording's drift apart. The new pass starts where the old one really is.
	bed.play("music_menu")
	await kit.seconds(1.5)
	var loop: float = bank.length("music_menu") - bed.FADE
	var last: AudioStreamPlayer = bed._players[bed._on]
	last.seek(bank.start("music_menu") + loop + 0.2)
	OS.delay_msec(120)
	await process_frame
	await process_frame
	OS.delay_msec(120)
	AudioServer.lock()
	var apart: float = last.get_playback_position() - bed._players[bed._on].get_playback_position()
	AudioServer.unlock()
	kit.check(last != bed._players[bed._on] and absf(apart - loop) < 0.03, "on the beat after the hand-over: %.0f ms off" % (1000.0 * (apart - loop)))
	await kit.seconds(1.5)
	bed.play("music_ruins")
	await kit.seconds(1.5)
	# The two may be recorded at very different loudness: the outgoing one keeps its own.
	var old: int = bed._on
	var loud: float = bed._players[old].volume_linear
	bed.play("music_boss")
	await kit.frames(2)
	kit.check(absf(bed._players[old].volume_linear - loud) < 0.05 * loud, "no jump when the tune changes")
	bed.play("")
	await kit.seconds(1.5)
	kit.check(not bed._players.any(func(p: AudioStreamPlayer) -> bool: return p.playing), "and then it is quiet")
	bed.play("music_chart")
	await kit.seconds(1.5)
	var chart: AudioStreamPlayer = bed._players[bed._on]
	var start: float = bank.start("music_chart")
	var length: float = bank.length("music_chart") - bed.FADE
	chart.seek(start+length+.04)
	OS.delay_msec(130)
	await kit.frames(2)
	kit.check(chart != bed._players[bed._on], "even if the rendering thread fell behind, the recording loops on time")
	await kit.seconds(1.5)
	chart = bed._players[bed._on]
	var high := chart.volume_linear
	bed.play("music_wish")
	await kit.frames(4)
	bed.play("music_chart")
	await kit.frames(2)
	kit.check(bed._players[bed._on] == chart and chart.volume_linear > .92*high, "backing out in a crossfade keeps the first track running")
	bed.play("music_wish")
	await kit.frames(3)
	bed.play("music_bobbin")
	await kit.frames(2)
	kit.check(chart.playing and chart.volume_linear > .85*high,"a third tune cannot abruptly cut the loudest player")
	await kit.seconds(1.5)
	kit.check(bed._players[bed._on].stream==bank.stream("music_bobbin") and not chart.playing,"the last request always wins")
	await kit.finish()
