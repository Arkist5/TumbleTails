class_name BigThrow
extends Node3D
## Three hits from a cloud earn a big one: a rubber duck as big as a car, a storm of fish that follows the ring,
## or a whole armful of bombs. This looks after them from the moment they are thrown.

const WORDS := {duck = "%s sends a giant duck!", storm = "%s sends a fish storm!", party = "%s throws a bomb party!"}

var club: CloudClub

## What is still to come: {rider, kind, left, wait, at}.
var _going: Array[Dictionary] = []


func _init(of_club: CloudClub) -> void:
	club = of_club


func clear() -> void:
	_going.clear()


func throw(kind: StringName, rider: CloudRider, at: Vector3) -> void:
	Bus.arena_warning.emit(&"sky", WORDS[kind] % (club.game.name_of(rider.me) if rider.me.is_bot else "P%d" % (rider.me.seat + 1)))
	match kind:
		&"duck":
			Bus.mode_moment.emit(&"sky_duck", at + Vector3.UP * 3.0, 0.9)
			var duck := SkyDuck.new(club.game.surprises, _room_for_a_duck(at))
			duck.warn = CloudTuning.BIG.duck_warn
			duck.sender = rider
			club.game.surprises.add_child(duck)
		&"storm":
			Bus.mode_moment.emit(&"sky_fish", at + Vector3.UP * 3.0, 0.9)
			_going.append({rider = rider, kind = kind, left = float(CloudTuning.BIG.storm), wait = 0.0, at = at})
		&"party":
			Bus.arena_moment.emit(&"cloud_party", at, 0.9)
			_going.append({rider = rider, kind = kind, left = float(CloudTuning.BIG.bombs), wait = 0.0, at = at})


func _physics_process(dt: float) -> void:
	if club.game.phase != Match.Phase.FIGHT:
		_going.clear()
		return
	for one: Dictionary in _going.duplicate():
		var rider: CloudRider = one.rider
		one.wait -= dt
		if one.kind == &"storm":
			one.left -= dt
		if one.left <= 0.0 or not rider.is_up():
			_going.erase(one)
		elif one.wait <= 0.0:
			if one.kind == &"storm":
				one.wait = CloudTuning.BIG.storm_gap * randf_range(0.7, 1.3)
				_one_fish(rider)
			else:
				# The first where it was meant, the others round it.
				var turn: float = one.left * TAU / (CloudTuning.BIG.bombs - 1.0)
				var off := Vector3.ZERO if one.left == CloudTuning.BIG.bombs else Vector3(sin(turn), 0, cos(turn)) * CloudTuning.BIG.bombs_wide
				one.left -= 1.0
				one.wait = 0.13
				club.launch(&"bomb", rider, one.at + off).free_of_charge = true


## Where the ring is now, not where it was: it can be steered.
func _one_fish(rider: CloudRider) -> void:
	var turn := randf() * TAU
	var at := rider.aim + Vector3(sin(turn), 0, cos(turn)) * float(CloudTuning.BIG.storm_wide) * pow(randf(), 0.75)
	var hit := _floor(at)
	if hit and hit.normal.y > 0.6:
		var fish := SkyFish.new(club.game.surprises, hit.position, hit.normal)
		fish.hurry(CloudTuning.BIG.storm_falls)
		fish.sender = rider
		club.game.surprises.add_child(fish)


func _floor(at: Vector3) -> Dictionary:
	return get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(at + Vector3.UP * 3.0, at + Vector3.DOWN * 6.0, Layers.WORLD))


## As near to the ring as something that big fits.
func _room_for_a_duck(at: Vector3) -> Vector3:
	var best := at
	var most := -1.0
	for ring in 4:
		for i in 1 if ring == 0 else 8:
			var hit := _floor(at + Vector3(sin(i * TAU / 8.0), 0, cos(i * TAU / 8.0)) * ring * 0.6)
			if hit.is_empty() or hit.normal.y < 0.7:
				continue
			var room := club.game.surprises._room_at(hit.position, SkyTuning.DUCK.room)
			if room > 0.95:
				return hit.position
			if room > most:
				most = room
				best = hit.position
	return best
