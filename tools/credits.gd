extends SceneTree
## Emit the engine's own notices from the build used for packaging.
## godot --headless --path godot -s /absolute/path/to/tools/credits.gd -- OUTPUT.txt


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size()!=1:
		printerr("Give an output path after --")
		quit(2)
		return
	var f := FileAccess.open(args[0],FileAccess.WRITE)
	if not f:
		quit(3)
		return
	f.store_line("Tumble Tails uses Godot Engine "+Engine.get_version_info().string)
	f.store_line("https://godotengine.org/license/\n")
	f.store_line(Engine.get_license_text())
	f.store_line("\nComponents and copyright notices\n")
	var credits := Engine.get_copyright_info()
	for item in credits:
		f.store_line(item.name)
		for part: Dictionary in item.parts:
			f.store_line("  License  "+String(part.license))
			for author in part.copyright:
				f.store_line("  "+author)
			for source in part.files:
				f.store_line("    "+source)
		f.store_line("")
	f.store_line("\nLicense texts\n")
	var licenses := Engine.get_license_info()
	for id in licenses:
		f.store_line(id)
		f.store_line(licenses[id]+"\n")
	print(credits.size()," third-party components, ",licenses.size()," license texts, ",f.get_length()," bytes")
	f.close()
	quit(0)
