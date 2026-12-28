class_name Arena
extends Node3D
## Every level is a scene whose root extends this. Levels own their gimmick; the match only calls these.

@export var title := ""
## Below this height a fighter is out.
@export var kill_height := -12.0
@export var music: StringName = &"music_ruins"
@export var ambience: StringName = &""


func spawn_points() -> Array[Transform3D]:
	return []


## Centre and rough half-size of the playable space right now, for the camera.
func focus() -> AABB:
	return AABB(Vector3(-8, 0, -8), Vector3(16, 4, 16))


func begin_round() -> void:
	pass


func end_round() -> void:
	pass


## Is this spot safe to stand on for the next `ahead` seconds? Bots ask before they walk.
func is_safe(_at: Vector3, _ahead := 1.0) -> bool:
	return true


## Next point to walk to on the way from one place to another, tiers and ledges included.
func path_step(_from: Vector3, to: Vector3) -> Vector3:
	return to


## What this place offers a clever animal right now: things to set off, places to be, traps to
## throw somebody into. Only list what would work this moment.
func chances() -> Array[Chance]:
	return []


## Held by the place itself: how close this one is to getting loose, 0 to 1. Below 0 when they are not.
func wriggle(_who: Fighter) -> float:
	return -1.0


## The button that would do somebody good here and now, for the badge beside their tag.
func tag_prompt(_who: Fighter) -> StringName:
	return &""
