class_name ReplayShot
extends RefCounted
## Chooses where to film a moment from, and how the camera moves through it.

const FOV := 44.0
const DISTANCES: Array[float] = [3.9, 5.2, 6.8]
const HEIGHTS: Array[float] = [0.45, 1.25, 2.5, 4.1]
const TURNS := 24
## Rays are only spent on this many of the best-looking places.
const TRIED := 92

var from := Vector3.ZERO
## The camera drifts this far during the clip.
var drift := Vector3.ZERO
## Use the angle the dolly was planned with, even at the impact.
var wide := 0.
var score := -99.0
## How often the victim can be seen through the clip, 0..1.
var clear := 0.0

var _begin := 0.0
var _end := 0.0
var _path := PackedVector3Array()
var _eyes := PackedVector3Array()
var _platform: ReplayTape.Track


static func choose(tape: ReplayTape, moment: ReplayMoment, begin: float, end: float, arena: Arena, space: PhysicsDirectSpaceState3D) -> ReplayShot:
	if arena is RoyalCourt:
		return ReplayCourt.compose(tape, moment, begin, end, arena)
	if arena is Anchorage and (moment.family == &"broadside" or moment.move == &"bay"):
		return ReplayDuet.compose(tape, moment, begin, end, space)
	var hit := tape.middle(moment.victim, moment.at)
	var later := tape.middle(moment.victim, minf(moment.at + 0.6, end))
	var way := later - hit
	way.y = 0.0
	if way.length() < 0.5:
		way = Vector3(moment.way.x, 0, moment.way.z)
	way = way.normalized() if way.length() > 0.01 else Vector3.BACK
	if moment.move in [&"launch", &"jelly", &"catch", &"last_train"] or moment.move == &"throw" and arena is NightTrain:
		if moment.move == &"last_train":
			way = Vector3.RIGHT
		var riding := _travel(tape, moment, begin, end, space, way)
		if riding:
			return riding
	var face := Vector3(moment.way.x, 0, moment.way.z).normalized()
	var pose := moment.move in [&"crown", &"crown_win", &"catch", &"guard", &"lift", &"cake", &"burp", &"delivery", &"parry", &"button", &"nose", &"tick",
			&"crate_star", &"switch_hit", &"factory", &"claw_save", &"claw_drop", &"claw_free"]
	if pose and face != Vector3.ZERO:
		way = face
	var parcel := moment.move == &"crate_star" and arena is StampWorks
	var through := moment.move in [&"claw_save", &"claw_drop", &"claw_free"]
	if parcel:
		var nearest := INF
		for box in (arena as StampWorks).parcels:
			var delta := box.global_position - hit
			delta.y = 0.
			if delta.length_squared() < nearest and delta.length_squared() > .001:
				way = delta.normalized()
				nearest = delta.length_squared()
	if through:
		way = _claw_window(tape, moment, way)
	var aim := hit.lerp(tape.middle(moment.victim, minf(moment.at + 0.55, end)), 0.45)
	var low := maxf(hit.y - 0.75, arena.focus().position.y)
	var others: Array[Vector3] = []
	for seat in tape.fighters.size():
		if seat != moment.victim and seat != moment.by and tape.is_seen(seat, moment.at):
			others.append(tape.middle(seat, moment.at))
	var hitter := tape.middle(moment.by, moment.at) if moment.by >= 0 else Vector3.INF
	var times := PackedFloat32Array([moment.at - 0.45, moment.at - 0.2, moment.at, moment.at + 0.2, moment.at + 0.45, moment.at + 0.75, end])
	var spots := PackedVector3Array()
	var deck := ReplayShot.new()
	if arena is Anchorage:
		for track in tape.tracks:
			if track.node is Islander:
				deck._platform = track
				break
	var frames: Array[Transform3D] = []
	for time in times:
		var sample := clampf(time, begin, end)
		spots.append(tape.middle(moment.victim, sample))
		frames.append(deck.to_floor(sample))
	var traffic := _traffic(tape, moment, begin, end, arena)
	var tries: Array[ReplayShot] = []
	for turn in TURNS:
		var angle := turn * TAU / TURNS
		var out := way.rotated(Vector3.UP, angle)
		# Three quarters from the front is best: the animal grows toward the lens and slides across it.
		var facing := cos(angle)
		var lens := 1.0 - absf(facing - 0.45) * 0.7 if facing > -0.2 else 0.45 + facing
		if moment.move in [&"crown", &"crown_win"]:
			lens = 1.0 - 1.25 * absf(facing - 0.81)
		elif parcel:
			# The panel facing us spins round the instant it comes off.
			# Shoot across the hitter's shoulder, clear of that arc.
			lens = 1.0 - 2.65 * absf(facing + 0.46)
		elif through:
			# Looking between two toes of the picker, preferably
			# through the gap nearest the captive's face.
			lens = .73 * cos(3. * angle) + .27 * facing
		elif moment.family == &"boss":
			lens = 1.0 - 1.75 * absf(facing + 0.18)
		elif pose:
			# See both paws in profile and keep backs out of the lens.
			lens = 1.0 - 1.53 * absf(facing - 0.24)
		for distance in DISTANCES:
			for height in HEIGHTS:
				var shot := ReplayShot.new()
				shot.from = Vector3(aim.x, low + height, aim.z) + out * distance
				var worth := lens * 1.4 - absf(height - 1.85) * 0.14 - absf(distance - 5.1) * 0.08
				if parcel:
					worth -= absf(height - 2.5) * .34
				if through:
					worth -= absf(height - 1.25) * .27
				if moment.family == &"boss" or moment.move in [&"tick", &"bomb"]:
					worth += 0.33 if distance == 6.8 else 0.0
				# The arenas are built to be seen from the south.
				worth += 0.4 * out.z
				var nearest := INF
				var furthest := 0.0
				for spot in spots:
					var gap := shot.from.distance_to(spot)
					nearest = minf(nearest, gap)
					furthest = maxf(furthest, gap)
				worth -= maxf(0.0, 3.0 - nearest) * 1.7
				worth -= maxf(0.0, furthest - 9.0) * 0.12
				for other in others:
					var close := Geometry3D.get_closest_point_to_segment(other, shot.from, hit)
					if close.distance_to(other) < 0.75 and shot.from.distance_to(other) < shot.from.distance_to(hit):
						worth -= 0.6
					if shot.from.distance_to(other) < 1.1:
						worth -= 1.0
				if hitter != Vector3.INF:
					# The one who did it should be in the picture and not in front of the one it happened to.
					var a := (hit - shot.from).normalized()
					var b := (hitter - shot.from).normalized()
					var apart := rad_to_deg(a.angle_to(b))
					if shot.from.distance_to(hitter) < shot.from.distance_to(hit) and apart < 11.0:
						worth -= 0.7
					worth -= maxf(0.0, apart - 29.0) * 0.045
					if shot.from.distance_to(hitter) < 1.5:
						worth -= 1.0
				shot.score = worth
				tries.append(shot)
	tries.sort_custom(func(a: ReplayShot, b: ReplayShot) -> bool: return a.score > b.score)
	var best: ReplayShot = null
	var ball := SphereShape3D.new()
	ball.radius = 0.55
	var room := PhysicsShapeQueryParameters3D.new()
	room.shape = ball
	room.collision_mask = Layers.WORLD | Layers.PROP
	for index in mini(tries.size(), TRIED):
		var shot := tries[index]
		if best and best.score >= shot.score:
			break
		var eye := frames[2] * shot.from
		room.transform = Transform3D(Basis.IDENTITY, eye)
		if not space.intersect_shape(room, 1).is_empty():
			continue
		shot.score -= _crowded(traffic, shot.from)
		var seen := 0
		for step in spots.size():
			var target := frames[step] * spots[step]
			if _is_open(space, frames[step] * shot.from, target, Layers.WORLD | Layers.PROP):
				seen += 1
			elif step in [2, 3] or deck._platform:
				shot.score -= 0.8
			else:
				shot.score -= 0.3
		# A chest ray alone can peek over a rail that hides the entire
		# swing. Test the width of each actor and the lower half as well.
		shot.score -= _shoulders(space, eye, frames[2] * hit)
		if hitter != Vector3.INF and hitter.distance_to(hit) < 4.0:
			shot.score -= _shoulders(space, eye, frames[2] * hitter) * 0.72
		shot.clear = float(seen) / spots.size()
		if best == null or shot.score > best.score:
			best = shot
	if best == null:
		# Everywhere low is walled in: look down from the south.
		best = ReplayShot.new()
		best.from = aim + Vector3(0, 4.5, 6.0)
		best.score = -9.0
	best._platform = deck._platform
	best._plan(tape, moment, begin, end, space, low)
	return best


## Ride alongside a high arc. For a relay, open on the two players,
## then travel with the incoming king and close on the catch. The
## thrower can be over twelve metres away when it happens.
static func _travel(tape: ReplayTape, moment: ReplayMoment, begin: float, end: float, space: PhysicsDirectSpaceState3D, way: Vector3) -> ReplayShot:
	var relay := moment.move == &"catch" and moment.by >= 0
	var crossing := moment.move == &"last_train"
	var tossed := moment.move == &"throw"
	var count := 60
	var take := ReplayShot.new()
	take._begin = begin
	take._end = end
	var spot := tape.middle(moment.victim, moment.at)
	if relay:
		var cross := tape.middle(moment.by, moment.at - 0.65) - spot
		cross.y = 0.0
		if cross.length() < 3.0:
			return null
		way = cross.normalized()
	var origin := tape.middle(moment.victim, begin)
	var left := PackedVector3Array()
	var radius := PackedFloat32Array()
	var pitch := PackedFloat32Array()
	var raw := PackedVector3Array()
	var phase := PackedFloat32Array()
	for i in count:
		var t := lerpf(begin, end, i / float(count - 1))
		var here := tape.middle(moment.victim, t)
		left.append(here)
		if relay:
			var pass_from := tape.middle(moment.by, minf(t, moment.at - 0.65))
			var wide := 1.0 - smoothstep(moment.at - 0.89, moment.at + 0.04, t)
			var reach := minf(here.distance_to(pass_from), 13.0)
			# The approach starts wide enough for both faces. As the
			# ball drops, the receiver lands on the near third.
			var lead := (0.44 * wide * reach + 0.48) * (1.0 - smoothstep(moment.at, end, t))
			raw.append(here + way * lead + Vector3.UP * (0.27 + 0.62 * wide))
			radius.append(5.35 + maxf(0.0, reach - 4.0) * wide * 0.78)
			pitch.append(1.38 + wide * 1.6)
			phase.append(1.0 - wide)
		elif crossing:
			# Track the leap from beside the moving roof. The rider
			# reaches the near third as the rear bogie drops away.
			var slip := smoothstep(moment.at - .46, maxf(moment.at, moment.out_at) + .48, t)
			var behind := clampf(here.x - spot.x, 0., 6.)
			raw.append(here + Vector3(-.16 - (2.1 + behind * .25) * slip, .08 - .52 * slip, 0))
			radius.append(6.32 + 4.47 * slip)
			pitch.append(1.65 + 1.8 * slip)
			phase.append(slip)
		elif tossed:
			var flight := smoothstep(moment.at - .17, end, t)
			var plunge := maxf(0., origin.y - here.y)
			raw.append(here - way * (.37 + flight * .55))
			radius.append(5.25 + .85 * flight)
			pitch.append(1.41 + .47 * plunge)
			phase.append(flight)
		else:
			var flight := smoothstep(moment.at - 0.32, end, t)
			var air := smoothstep(0.0, 7.0, here.y - origin.y)
			raw.append(here + way * (0.15 + 0.32 * air) + Vector3.UP * 0.14)
			radius.append(5.3 + air * 0.74)
			pitch.append(1.15 + air * 2.65)
			phase.append(flight)
	for i in count:
		var smoothed := Vector3.ZERO
		var whole := 0.0
		for j in range(maxi(0, i - 4), mini(count, i + 5)):
			var weight := exp(-pow((i - j) / 2.8, 2.0))
			smoothed += raw[j] * weight
			whole += weight
		take._path.append(smoothed / whole)
	# Search both sides of the arc. An attractive opening angle can
	# still take the lens through a tower or a chocolate pillar.
	var ball := SphereShape3D.new()
	ball.radius = 0.44
	var room := PhysicsShapeQueryParameters3D.new()
	room.shape = ball
	room.collision_mask = Layers.WORLD | Layers.PROP
	for lift: float in [0.0, 1.65, 3.2]:
		for side: float in [-1.0, 1.0]:
			for tweak: float in [0.0, 0.27, -0.29]:
				var eyes := PackedVector3Array()
				var score := 2.0 - lift * 0.23 - absf(tweak) * 0.78
				var clear := 0
				var valid := true
				for i in count:
					var sweep := lerpf(1.42, 1.17, phase[i]) if relay else lerpf(0.95, 1.56, phase[i])
					if crossing:
						sweep = lerpf(1.37, .925, phase[i])
					var out := way.rotated(Vector3.UP, (sweep + tweak) * side)
					var eye := take._path[i] + out * radius[i] + Vector3.UP * (pitch[i] + lift)
					eyes.append(eye)
					if i % 4 != 0 and i != count - 1:
						continue
					room.transform = Transform3D(Basis.IDENTITY, eye)
					if not space.intersect_shape(room, 1).is_empty() or (i >= 4 and not _is_open(space, eyes[i - 4], eye, Layers.WORLD | Layers.PROP)):
						valid = false
						break
					score += 0.031 * out.z
					if _is_open(space, eye, left[i] + Vector3.UP * 0.27):
						clear += 1
					else:
						score -= 1.0
				if valid and score > take.score:
					take.score = score
					take.clear = clear / 16.0
					take._eyes = eyes
					take.from = eyes[0]
		if take.clear == 1.0:
			break
	return take if take.clear > 0.8 else null


static func _claw_window(tape: ReplayTape, moment: ReplayMoment, fallback: Vector3) -> Vector3:
	var time := moment.at - .14
	var hit := tape.middle(moment.victim, time)
	var nearest := INF
	var window := fallback
	for track in tape.tracks:
		if not is_instance_valid(track.node):
			continue
		var picker := track.node.get_parent() as PrizeClaw
		if picker and picker.bell == track.node:
			var pose := picker.global_transform * track.spot_at(time)
			var gap := pose.origin.distance_squared_to(hit)
			if gap < nearest:
				nearest = gap
				window = pose.basis.z.rotated(Vector3.UP, -PI/3.).normalized()
	return window


## Physics can only tell us where things ended up. The heavy bell in
## particular can be halfway through the lens *during* the blow. Build a
## handful of sight lines on the tape's clock, once for all candidates.
static func _traffic(tape: ReplayTape, moment: ReplayMoment, begin: float, end: float, arena: Arena) -> Array:
	var samples := []
	var props: Array[ReplayTape.Track] = []
	var bell: RigidBody3D = (arena as Ruins).bell.body if arena is Ruins else null
	for track in tape.tracks:
		if not is_instance_valid(track.node):
			continue
		if track.is_body and (track.node == bell or track.node is RuinsProp or track.node is CastleKing):
			props.append(track)
		elif arena is StampWorks:
			var rack := track.node.get_parent()
			if rack is PrizeParcel and (track.is_body or rack.sealed == track.node):
				props.append(track)
			elif rack is ToyPress and track.node == rack.face:
				props.append(track)
			elif rack is PrizeClaw and track.node == rack.bell:
				props.append(track)
	var delays := [-0.54, -0.22, 0.0, 0.12, 0.3, 0.55]
	if moment.move == &"crate_star":
		delays = [-.48, -.18, .0, .07, .15, .21, .28, .35, .47, .62]
	for after: float in delays:
		var time := clampf(moment.at + after, begin, end)
		var pieces := PackedVector4Array()
		for seat in tape.fighters.size():
			if seat == moment.victim or not tape.is_seen(seat, time):
				continue
			var body := tape.middle(seat, time)
			pieces.append(Vector4(body.x, body.y, body.z, 0.74))
		for track in props:
			if not track.seen_at(time):
				continue
			var pose := track.spot_at(time)
			if not track.is_body:
				# These keyframes are relative to the fixed column, track
				# or plinth. A broken crate and its six flying sides need
				# separate tests to keep wood out of the lens.
				var mount := track.node.get_parent() as Node3D
				var p := mount.to_global(pose.origin)
				if mount is ToyPress:
					pieces.append(Vector4(p.x,p.y+1.35,p.z,2.12))
				elif mount is PrizeClaw:
					pieces.append(Vector4(p.x,p.y,p.z,.99))
				else:
					pieces.append(Vector4(p.x,p.y,p.z,.96))
			elif track.node == bell:
				for y: float in [0.35, 1.08]:
					var part := pose * Vector3(0.0, y, 0.0)
					pieces.append(Vector4(part.x, part.y, part.z, 1.12 if y < 1.0 else 0.86))
			else:
				var radius := (track.node as CastleKing).radius() if track.node is CastleKing else (.86 if arena is StampWorks else .72)
				pieces.append(Vector4(pose.origin.x, pose.origin.y, pose.origin.z, radius))
		samples.append([tape.middle(moment.victim, time), pieces])
	return samples


static func _crowded(traffic: Array, eye: Vector3) -> float:
	var cost := 0.0
	for sample: Array in traffic:
		var hit: Vector3 = sample[0]
		var far := hit.distance_squared_to(eye)
		for disk: Vector4 in sample[1]:
			var body := Vector3(disk.x, disk.y, disk.z)
			if body.distance_squared_to(eye) > far:
				continue
			var gap := Geometry3D.get_closest_point_to_segment(body, eye, hit).distance_to(body)
			if gap < disk.w:
				cost += 0.35 + 0.55 * (1.0 - gap / disk.w)
			if body.distance_to(eye) < disk.w + 0.82:
				cost += 0.6
	return cost


## A goal is filmed from behind the shot, with the whole mouth in the picture.
static func at_goal(tape: ReplayTape, moment: ReplayMoment, begin: float, end: float, mouth: Vector3) -> ReplayShot:
	var ball := tape.middle(moment.victim, moment.at)
	var bumpers := ParkMap.spots("bumpers")
	var way := mouth - ball
	way.y = 0.0
	# From close by the way in says little: then the pitch does.
	way = (way * 0.12 + Vector3(signf(mouth.x), 0, 0)).normalized()
	var best: ReplayShot = null
	for distance: float in [4.6, 5.8, 7.0]:
		for turn: float in [-70.0, -55.0, -40.0, -26.0, 26.0, 40.0, 55.0, 70.0]:
			for height: float in [1.6, 2.6, 3.6]:
				var shot := ReplayShot.new()
				shot.from = Vector3(ball.x, height, ball.z) - way.rotated(Vector3.UP, deg_to_rad(turn)) * distance
				if ParkMap.room(shot.from) < 0.4 or absf(shot.from.x) > ParkMap.line - 3.6:
					continue
				shot.score = -absf(height - 2.6) * 0.15 - absf(distance - 5.8) * 0.15
				# It follows the ball in, to a few metres from the net.
				var left := Vector3(mouth.x, height, mouth.z) - shot.from
				shot.drift = left.normalized() * maxf(0.0, left.length() - 6.5)
				for time: float in [moment.at - 0.3, moment.at, lerpf(moment.at, moment.out_at, 0.25), lerpf(moment.at, moment.out_at, 0.5), lerpf(moment.at, moment.out_at, 0.75), moment.out_at, end]:
					var eye := shot.from + shot.drift * clampf(inverse_lerp(begin, end, time), 0.0, 1.0)
					var seen := tape.middle(moment.victim, time)
					var kicker := Vector3.INF
					if time <= moment.at and moment.by >= 0 and tape.is_seen(moment.by, time):
						kicker = tape.middle(moment.by, time)
						if kicker.distance_to(seen) > 4.0:
							kicker = Vector3.INF
					for fixed in bumpers:
						var bumper := fixed + Vector3.UP * 0.7
						var closest := Geometry3D.get_closest_point_to_segment(bumper, eye, seen)
						shot.score -= maxf(0.0, 1.7 - closest.distance_to(bumper)) * 1.6
						if kicker != Vector3.INF:
							var blocking := Geometry3D.get_closest_point_to_segment(bumper, eye, kicker)
							shot.score -= maxf(0.0, 1.5 - blocking.distance_to(bumper)) * 1.4
					for seat in tape.fighters.size():
						if not tape.is_seen(seat, time):
							continue
						var body := tape.middle(seat, time)
						if body.distance_to(eye) < 2.4:
							shot.score -= 1.2
						if body.distance_to(eye) < seen.distance_to(eye):
							var gap := Geometry3D.get_closest_point_to_segment(body, eye, seen).distance_to(body)
							shot.score -= maxf(0, 1.12 - gap) * (0.65 if seat == moment.by else 1.4)
						if kicker != Vector3.INF and seat != moment.by and body.distance_to(eye) < kicker.distance_to(eye):
							var across := Geometry3D.get_closest_point_to_segment(body, eye, kicker)
							shot.score -= maxf(0.0, 1.27 - across.distance_to(body)) * 2.1
						if seat == moment.by and time <= moment.at and body.distance_to(seen) < 3.2:
							var separation := rad_to_deg((body - eye).angle_to(seen - eye))
							shot.score -= 0.06 * absf(15.0 - separation)
				if best == null or shot.score > best.score:
					best = shot
	if best == null:
		best = ReplayShot.new()
		best.from = Vector3(ball.x * 0.55, 3.0, ball.z * 0.7)
	best.clear = 1.0
	best._begin = begin
	best._end = end
	var count := 48
	for index in count:
		var sum := Vector3.ZERO
		for near in range(-3, 4):
			var time := clampf(lerpf(begin, end, (index + near * 1.6) / (count - 1.0)), begin, end)
			sum += tape.middle(moment.victim, time)
		sum /= 7.0
		# First make room for the kick, then lead the flight into the net.
		var at := lerpf(begin, end, float(index) / (count - 1))
		var follow := smoothstep(moment.at - 0.01, maxf(moment.at + 0.28, moment.out_at), at)
		var start := sum
		if moment.by >= 0 and tape.is_seen(moment.by, at):
			var foot := tape.middle(moment.by, at)
			start = sum.lerp(foot, 0.37 * (1.0 - smoothstep(2.0, 4.0, foot.distance_to(sum))))
		var aim := sum.lerp(mouth + Vector3.UP * 1.3, clampf(2.4 / maxf(sum.distance_to(mouth), 0.1), 0.08, 0.42))
		best._path.append(start.lerp(aim, 0.08 + 0.92 * follow))
	best.from += best.drift * 0.35
	return best


static func _is_open(space: PhysicsDirectSpaceState3D, from: Vector3, to: Vector3, mask := Layers.WORLD) -> bool:
	return space.intersect_ray(PhysicsRayQueryParameters3D.create(from, to + (from - to).normalized() * 0.3, mask)).is_empty()


static func _shoulders(space: PhysicsDirectSpaceState3D, eye: Vector3, target: Vector3) -> float:
	var side := (target - eye).cross(Vector3.UP).normalized() * 0.38
	var cost := 0.0
	for offset: Vector3 in [Vector3.UP * 0.34, side, -side, Vector3.DOWN * 0.39]:
		if not _is_open(space, eye, target + offset, Layers.WORLD | Layers.PROP):
			cost += 0.31
	return cost


## What the camera looks at through the clip, smoothed both ways because the future is known.
func _plan(tape: ReplayTape, moment: ReplayMoment, begin: float, end: float, space: PhysicsDirectSpaceState3D, low: float) -> void:
	_begin = begin
	_end = end
	var raw := PackedVector3Array()
	var count := 48
	for index in count:
		var time := lerpf(begin, end, index / float(count - 1))
		var spot := tape.middle(moment.victim, time)
		if moment.family == &"boss":
			spot += moment.way * 0.54 + Vector3.UP * 0.3
		elif moment.move in [&"claw_save", &"claw_free", &"claw_drop"]:
			spot.y += .45
		elif moment.move == &"crate_star":
			spot.y += .22
		elif moment.move == &"tick":
			# The balloon leaps at the hand-off before it settles again.
			var rise := smoothstep(moment.at - 0.14, moment.at + 0.16, time)
			spot.y += 0.94 + 0.34 * rise * (1.0 - smoothstep(moment.at + 0.19, moment.at + 0.51, time))
		elif moment.move == &"bomb":
			spot.y += 0.81 * (1.0 - smoothstep(moment.at - 0.06, moment.at + 0.26, time))
		elif moment.family == &"crown":
			spot.y += 0.28
		if moment.by >= 0 and tape.is_seen(moment.by, time):
			var other := tape.middle(moment.by, time)
			var share := 0.45 * (1.0 - smoothstep(moment.at + 0.05, moment.at + 0.5, time))
			# Keep the camera on the victim when a long-range shooter
			# threw something from the other side of the arena.
			spot = spot.lerp(other, share * (1.0 - smoothstep(2.2, 5.0, spot.distance_to(other))))
		# Watch them drop out of the picture instead of diving after them.
		spot.y = maxf(spot.y, low - 2.4)
		raw.append(spot)
	for index in count:
		var sum := Vector3.ZERO
		var whole := 0.0
		for other in range(maxi(0, index - 7), mini(count, index + 8)):
			var weight := exp(-pow((other - index) / 3.6, 2.0))
			sum += raw[other] * weight
			whole += weight
		_path.append(sum / whole)
	var side := (_path[count / 2] - from).cross(Vector3.UP).normalized() * 0.55
	var floor_frame := to_floor(moment.at)
	for option: Vector3 in [side, -side]:
		var ray := PhysicsRayQueryParameters3D.create(floor_frame * from, floor_frame * (from + option * 2.0), Layers.WORLD | Layers.PROP)
		if space.intersect_ray(ray).is_empty():
			drift = option
			break


func view_at(time: float, share: float) -> Transform3D:
	var along := clampf(inverse_lerp(_begin, _end, time), 0.0, 1.0) * (_path.size() - 1)
	var index := mini(int(along), _path.size() - 2)
	var target := _path[index].lerp(_path[index + 1], along - index)
	var eye := from + drift * (share - 0.35)
	if not _eyes.is_empty():
		eye = _eyes[index].lerp(_eyes[index + 1], along - index)
	return Transform3D(Basis.IDENTITY, eye).looking_at(target + Vector3.UP * 0.1)


## For a moving stage, bring both ends of the sightline from the
## recorded instant to the pose of its collision shapes in the world.
func to_floor(time: float) -> Transform3D:
	if _platform and is_instance_valid(_platform.node):
		return _platform.node.global_transform * _platform.spot_at(time).affine_inverse()
	return Transform3D.IDENTITY


## When the victim last is in the picture: an empty one is not worth waiting for.
func last_sight(tape: ReplayTape, moment: ReplayMoment, space: PhysicsDirectSpaceState3D) -> float:
	var time := _end
	while time > moment.at + 0.22:
		var view := view_at(time, clampf(inverse_lerp(_begin, _end, time), 0.0, 1.0))
		var middle := tape.middle(moment.victim, time)
		var spot := view.affine_inverse() * middle
		var half := -spot.z * tan(deg_to_rad(maxf(wide,FOV)) * 0.5)
		var floor_space := to_floor(time)
		if spot.z < -0.5 and absf(spot.y) < half * 0.68 and absf(spot.x) < half * 1.08 and _is_open(space,
				floor_space * view.origin, floor_space * (middle + Vector3.UP * 0.4)):
			break
		time -= 0.025
	return time


## How far the picture is from the thing it follows, for the lens.
func focus_at(time: float) -> float:
	var along := clampf(inverse_lerp(_begin, _end, time), 0.0, 1.0)
	return view_at(time, along).origin.distance_to(_path[int(along * (_path.size() - 1))])
