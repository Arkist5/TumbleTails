extends "res://tests/fight_run.gd"
## Starts tests/toys/<name>.gd for tests/toys_<name>.gd.


func _start(path: String) -> void:
	super(path.replace("tests/toys_", "tests/toys/"))
