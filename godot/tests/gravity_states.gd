extends SceneTree
## Jumping, flying, landing and getting up under each gravity, the dial, the star and a clean reset.
## godot --headless --fixed-fps 60 --path godot -s tests/gravity_states.gd


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var checks: Node = load("res://tests/gravity_states_run.gd").new()
	root.add_child(checks)
	checks.run()
