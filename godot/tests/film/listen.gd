extends SceneTree
## Record only the game's final stereo bus, including ducking and the limiter.
## Use wall time so the dummy device runs in sync. Neither a mic nor system audio.
## godot --path godot --audio-driver Dummy --max-fps 60 -s tests/film/listen.gd -- out=<folder> [mode=castle] [bots=6] [seconds=22] [clock=63] [seed=7]

var args := {out = "", mode = "castle", bots = "6", seconds = "22", clock = "", seed = "7"}
var kit: RefCounted
var begin := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	for arg in OS.get_cmdline_user_args():
		args[arg.get_slice("=", 0)] = arg.get_slice("=", 1)
	if not args.out or DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(args.out)) != OK:
		push_error("Select a writable folder with out=")
		quit(1)
		return
	kit = load((get_script() as Script).resource_path.get_base_dir().path_join("../front_kit.gd")).new(self, "listen")
	await kit.open_game()
	seed(int(args.seed))
	var options := {mode = StringName(args.mode), wins = 5, level = 1}
	var take := AudioEffectRecord.new()
	take.format = AudioStreamWAV.FORMAT_16_BITS
	var slot := AudioServer.get_bus_effect_count(0)
	AudioServer.add_bus_effect(0, take)
	kit.check(await kit.fight([0, 1], range(2, 2 + int(args.bots)), options, true), "match is live")
	if not kit.failures:
		var game: Node = kit.main.game
		if args.clock:
			game.clock = float(args.clock)
		root.get_node("Bus").mode_moment.connect(_note)
		begin = Time.get_ticks_msec()
		take.set_recording_active(true)
		while _elapsed() < float(args.seconds) and is_instance_valid(game):
			await process_frame
		take.set_recording_active(false)
		root.get_node("Bus").mode_moment.disconnect(_note)
		var track := take.get_recording()
		kit.check(track and track.get_length() > 0.8 * float(args.seconds), "the final mix reached the recorder")
		if track:
			print("%.2f s at %d Hz" % [track.get_length(), track.mix_rate])
			kit.check(track.save_to_wav(args.out.path_join("game.wav")) == OK, "saved game.wav")
		print("Played ", kit.main.sound.mixer.heard)
	AudioServer.remove_bus_effect(0, slot)
	await kit.finish()


func _elapsed() -> float:
	return (Time.get_ticks_msec() - begin) * 0.001


func _note(id: StringName, _at: Vector3, _force: float) -> void:
	print("  %6.2f   %s" % [_elapsed(), id])
