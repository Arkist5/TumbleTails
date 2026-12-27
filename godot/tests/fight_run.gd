extends SceneTree
## Starts tests/fight/<name>.gd for tests/fight_<name>.gd. The test itself is loaded late, because
## a script given with -s is compiled before the Bus autoload exists.


func _initialize() -> void:
	var script: String = get_script().resource_path
	if not OS.get_cmdline_user_args().has("fast"):
		# Real-time stepping would make every test as long as the fight it watches.
		var args := ["--headless", "--fixed-fps", "60" if script.ends_with("speed.gd") else "120", "--path", ProjectSettings.globalize_path("res://"), "-s", script, "--", "fast"]
		args.append_array(OS.get_cmdline_user_args())
		var out := []
		var code := OS.execute(OS.get_executable_path(), args, out, true)
		print("".join(out).strip_edges())
		quit(code)
		return
	_start.call_deferred(script.replace("tests/fight_", "tests/fight/"))


func _start(path: String) -> void:
	var test: Script = load(path)
	if test == null or not test.can_instantiate():
		printerr("cannot load ", path)
		quit(2)
		return
	root.add_child(test.new())
