class_name Rumble
extends Node
## Turns fight events into controller rumble: the harder the moment, the deeper the buzz.

var players: Players


func _init(who: Players) -> void:
	players = who


func _ready() -> void:
	Bus.hit.connect(_on_hit)
	Bus.blocked.connect(_on_blocked)
	Bus.knocked_out.connect(func(target: Fighter, _by: Fighter, _seconds: float) -> void: _feel(target, 0.5, 0.8, 0.26))
	Bus.charging.connect(func(fighter: Fighter, full: bool) -> void: _feel(fighter, 0.55 if full else 0.16, 0.0, 0.08))
	Bus.grabbed.connect(_on_grabbed)
	Bus.thrown.connect(func(fighter: Fighter, _target: Node3D, power: float) -> void: _feel(fighter, 0.3, clampf(power / 18.0, 0.2, 0.6), 0.12))
	Bus.landed.connect(func(fighter: Fighter, speed: float) -> void:
		if speed > 6.0:
			_feel(fighter, 0.2, clampf((speed - 4.0) / 20.0, 0.0, 0.4), 0.05))
	Bus.ledge_caught.connect(func(fighter: Fighter) -> void: _feel(fighter, 0.5, 0.25, 0.09))
	Bus.fell_out.connect(func(fighter: Fighter, _by: Fighter) -> void: _feel(fighter, 0.55, 0.9, 0.34))
	Bus.match_ended.connect(func(winner: Fighter) -> void: _feel(winner, 0.8, 0.35, 0.42))


func _on_hit(target: Fighter, by: Fighter, _move: StringName, power: float, _point: Vector3, _direction: Vector3) -> void:
	var s := clampf(power / 15.0, 0.18, 1.0)
	_feel(target, 0.3 + 0.55 * s, 0.1 + 0.8 * s * s, 0.045 + 0.15 * s)
	# The one who landed it feels it too, lighter.
	_feel(by, 0.2 + 0.35 * s, 0.4 * s * s, 0.04 + 0.05 * s)


func _on_blocked(target: Fighter, by: Fighter, _power: float, _point: Vector3, perfect: bool) -> void:
	_feel(target, 0.75 if perfect else 0.5, 0.18, 0.07 if perfect else 0.045)
	_feel(by, 0.3, 0.4 if perfect else 0.15, 0.06)


func _on_grabbed(fighter: Fighter, target: Node3D) -> void:
	_feel(fighter, 0.4, 0.0, 0.035)
	if target is Fighter:
		_feel(target, 0.5, 0.2, 0.06)


func _feel(fighter: Fighter, weak: float, strong: float, seconds: float) -> void:
	if fighter and not fighter.is_bot:
		players.buzz(fighter.seat, weak, strong, seconds)
