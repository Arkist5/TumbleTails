extends Node
## Everything that happens in a fight is announced here once. Sound, effects, camera, HUD and
## bots listen; they never reach into the fighter to find out.

@warning_ignore_start("unused_signal")
## move: a Tuning.ATTACKS key or "throw", "bell", "prop". by is null for the arena.
signal hit(target: Fighter, by: Fighter, move: StringName, power: float, point: Vector3, direction: Vector3)
signal blocked(target: Fighter, by: Fighter, power: float, point: Vector3, perfect: bool)
signal knocked_out(target: Fighter, by: Fighter, seconds: float)
signal woke(fighter: Fighter)
signal swung(fighter: Fighter, move: StringName)
signal charging(fighter: Fighter, full: bool)
signal grabbed(fighter: Fighter, target: Node3D)
signal released(fighter: Fighter, target: Node3D)
signal thrown(fighter: Fighter, target: Node3D, power: float)
signal jumped(fighter: Fighter)
signal landed(fighter: Fighter, speed: float)
signal stepped(fighter: Fighter, foot: Vector3, running: bool)
signal ledge_caught(fighter: Fighter)
signal emoted(fighter: Fighter, emote: int)
signal fell_out(fighter: Fighter, by: Fighter)
## Anything the arena wants the player told: bell coming, floor going.
signal arena_warning(id: StringName, text: String)
signal arena_moment(id: StringName, point: Vector3, power: float)
## Something in the rules of the mode: heard, and drawn by the mode itself. Sound plays audio/<id> and
## the announcer says say_<id>, whichever of them exist.
signal mode_moment(id: StringName, point: Vector3, power: float)
## Somebody did a thing in this mode that there is a sticker for.
signal dared(fighter: Fighter, sticker: StringName)
signal round_started(number: int)
signal round_ended(winner: Fighter)
signal match_ended(winner: Fighter)
