class_name Preview
## Tumble Tails -- preview=globe opens the map with every chapter before that
## one stamped. It has a save of its own, so the family's trip is untouched.

const FILE := "user://preview.cfg"


static func wanted() -> int:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("preview="):
			for index in Trail.STOPS.size():
				if String(Trail.STOPS[index].id) == arg.trim_prefix("preview="):
					return index
	return -1


## The household's own volume, camera and picture settings, in a copy.
static func open_save() -> void:
	if not FileAccess.file_exists(FILE) and FileAccess.file_exists(Settings.file):
		DirAccess.copy_absolute(ProjectSettings.globalize_path(Settings.file), ProjectSettings.globalize_path(FILE))
	Settings.file = FILE


static func pack(passport: Passport) -> void:
	for index in wanted():
		if not passport.cleared(index):
			var stop: Dictionary = Trail.STOPS[index]
			passport.stamp(index, false, 1, 0, 1 if stop.get("hull", false) else Trail.duration(index, false, 1) * 1000)
