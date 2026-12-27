class_name ReplayCourt
extends RefCounted
## Bobbin's hands move several metres after a blow. His body, mitts and
## the hero’s partner need to be on the *recorded* side of the lens.
## Each cut is composed once, after the fight is over.

const SAMPLES := 65


class Encore extends ReplayShot:
	var cut := INF
	var turn := .0
	var arrive := -INF
	var stone := PackedVector3Array()

	## The hero can land the winning punch on the way back from a fall.
	## Film the waiting jewel until the first visible frame. No fly-up
	## from below the world and no missing wind-up on a late rescue.
	func lead_in(tape: ReplayTape, play: ReplayMoment, king: KingBobbin, tracks: Dictionary) -> void:
		if tape.is_seen(play.victim,_begin) or not tape.is_seen(play.victim,play.at):
			return
		var out := _begin
		arrive = play.at
		for i in 12:
			var t := (arrive+out)*.5
			if tape.is_seen(play.victim,t):
				arrive = t
			else:
				out = t
		for i in 25:
			var t := lerpf(_begin,arrive,i/24.)
			stone.append(ReplayCourt._at(king.gem,t,tracks).origin)

	func jewel_at(time: float) -> Vector3:
		var along := clampf(inverse_lerp(_begin,arrive,time),.0,1.)*(stone.size()-1)
		var i := mini(int(along),stone.size()-2)
		return stone[i].lerp(stone[i+1],along-i)

	func view_at(time: float, share: float) -> Transform3D:
		if time<arrive:
			var t := smoothstep(_begin,arrive,time)
			var at := jewel_at(time)
			var offset := Vector3(1.09-.574*t,1.57,3.11-.287*t).rotated(Vector3.UP,turn)
			return Transform3D(Basis.IDENTITY,at+offset).looking_at(at)
		if time<cut:
			return super.view_at(time,share)
		return RoyalLens.finish(time-cut+.26,turn)

	func focus_at(time: float) -> float:
		if time<arrive:
			return view_at(time,.0).origin.distance_to(jewel_at(time))
		if time<cut:
			return super.focus_at(time)
		return view_at(time,.0).origin.length()

	func last_sight(_tape: ReplayTape, _play: ReplayMoment, _space: PhysicsDirectSpaceState3D) -> float:
		# On the beat where the hat flies off, cut to the hat and
		# finally the little lion underneath. The players stay below.
		return _end


static func _at(node: Node3D, when: float, tracks: Dictionary) -> Transform3D:
	var pose := Transform3D.IDENTITY
	while node and not node is Arena:
		var track: ReplayTape.Track = tracks.get(node)
		pose = (track.spot_at(when) if track else node.transform) * pose
		if track and track.is_body:
			break
		node = node.get_parent() as Node3D
	return pose


static func _ball(at: Vector3, radius: float) -> Vector4:
	return Vector4(at.x,at.y,at.z,radius)


static func _screen(king: KingBobbin, when: float, tracks: Dictionary, other: Vector3) -> PackedVector4Array:
	var body := _at(king.body,when,tracks)
	var head := _at(king.head,when,tracks)
	var scale := body.basis.y.length()
	var at := PackedVector4Array([
		_ball(body * Vector3(.0,1.07,.0),1.98*scale),
		_ball(head * Vector3(.0,.87,.061),1.98*scale)])
	for hand in king.halves:
		var paw := _at(king.bones[hand.paw],when,tracks)
		at.append(_ball(paw * Vector3(.0,.26,.0),1.09*scale))
	if other.is_finite():
		at.append(_ball(other,.623))
	return at


## A clear view of a face beats a more dramatic angle.
static func _mask(eye: Vector3, actor: Vector3, screen: PackedVector4Array) -> float:
	var worst := .0
	for ball in screen:
		var at := Vector3(ball.x,ball.y,ball.z)
		var left := Geometry3D.get_closest_point_to_segment(at,eye,actor).distance_to(at)
		worst = maxf(worst,1.-smoothstep(ball.w*.53,ball.w+.137,left))
		if at.distance_squared_to(eye)<(ball.w+.36)**2:
			return 2.
	return worst


## If a hat and the thing being struck lie on the same ray,
## the pom-pom or the gem fills the screen at the key instant.
static func _overlap(eye: Vector3, who: Vector3, thing: Vector3, wish: bool) -> float:
	var head := who + Vector3.UP*.384
	var away := (thing-eye).normalized()
	var forward := (head-eye).normalized()
	var across := (head-eye).cross(away).length()
	var bearing := (thing-head).dot(forward)
	var cover := 1.-smoothstep(.16,1.03,across)
	if wish:
		# The star momentarily touches the guard. Keep it in front
		# of a glove, not in front of a face.
		return cover * (1.-smoothstep(-.267,.481,bearing))
	var low := (who-eye).cross(away).length()
	return cover*.61 + (1.-smoothstep(.20,1.06,low))*.39


static func compose(tape: ReplayTape, play: ReplayMoment, begin: float, end: float, stage: RoyalCourt) -> ReplayShot:
	var goal := play.move==&"throne"
	var gem := goal or play.move in [&"heart_break",&"heart_together"]
	var wish := play.move==&"wish_caught"
	var thump := play.move==&"prop" or play.move==&"king_parry"
	var king := stage.king
	var tracks := {}
	for track in tape.tracks:
		if is_instance_valid(track.node):
			tracks[track.node] = track
	var lead := tape.middle(play.victim,play.at)
	var forward := (play.way if gem else lead).slide(Vector3.UP).normalized()
	if forward.is_zero_approx():
		forward = Vector3.BACK
	var right := Vector3.UP.cross(forward)
	var preferred := signf(lead.dot(right))
	var tap := Encore.new() if goal else ReplayShot.new()
	tap._begin = begin
	tap._end = end
	tap.wide = 50.8 if goal else ReplayDuet.FIELD
	var start := begin
	if tap is Encore:
		tap.cut = play.at+.26
		tap.turn = atan2(forward.x,forward.z)
		tap.lead_in(tape,play,king,tracks)
		start = maxf(begin,tap.arrive)
	var times := PackedFloat32Array()
	var actors := PackedVector3Array()
	var subjects := PackedVector3Array()
	var blocks: Array[PackedVector4Array] = []
	var path := PackedVector3Array()
	var pal := 1-play.victim if tape.fighters.size()==2 else -1
	var trail: ReplayTape.Track = tracks.get(play.tracer) if is_instance_valid(play.tracer) else null
	for i in SAMPLES:
		var when := lerpf(begin,end,i/float(SAMPLES-1))
		var dt := when-play.at
		var who := tape.middle(play.victim,maxf(when,start))
		var other := tape.middle(pal,when) if pal>=0 and tape.is_seen(pal,when) else Vector3.INF
		var aim := who
		if other.is_finite():
			var gap := (1.-smoothstep(1.92,3.15,who.distance_to(other)))
			aim = aim.lerp(other,gap*(.398 if gem or play.by==pal else .15))
		var point := aim
		if gem:
			point = play.point.lerp(aim,smoothstep(.098,.488,dt))
			aim = aim.lerp(point,.432)
		elif wish:
			if trail and trail.seen_at(when):
				point = trail.spot_at(when).origin
			else:
				point = _at(king.gem,when,tracks).origin
			aim = aim.lerp(point,.47)
		elif thump:
			var face := _at(king.head,when,tracks) * Vector3(.0,1.,.591)
			aim = aim.lerp(face,.206*(1.-smoothstep(.0,.711,dt)))
			aim.y += .352
		else:
			aim.y += .14
		times.append(when)
		actors.append(who)
		blocks.append(_screen(king,when,tracks,other))
		subjects.append(point)
		path.append(aim)
	tap._path = ReplayDuet._glide(path,6)
	tap.score = -INF
	var turns := [.39,.993,1.47,1.697] if gem else ([1.524,1.91,1.13] if wish else [.86,1.32,.48])
	for side: float in [1.,-1.]:
		for incline: float in ([.389,.531,.701] if gem else [.087,.331,.64]):
			for turn: float in turns:
				var eyes := PackedVector3Array()
				for i in SAMPLES:
					var u := smoothstep(play.at-.621,play.at+.764,times[i])
					var yaw := side*(turn-.19*u)
					var out := forward.rotated(Vector3.UP,yaw)*cos(incline)+Vector3.UP*sin(incline)
					var view := Basis.looking_at(-out).transposed()
					var aim := tap._path[i]
					var reach := maxf(ReplayDuet._fit(view*(actors[i]-aim),1.153),ReplayDuet._fit(view*(subjects[i]-aim),.93))
					var floor_distance := 5.27-.33*u if gem else 5.47
					if thump:
						floor_distance = 8.934-2.441*smoothstep(.037,.751,times[i]-play.at)
					eyes.append(aim+out*maxf(reach+.263,floor_distance))
				eyes = ReplayDuet._glide(eyes,5)
				var merit := (2.23*side*preferred if gem else .0) - absf(turn-(1.65 if wish or gem else 1.103))*4.9
				merit -= absf(incline-(.373 if gem else .222))*7.57
				var clear := .0
				var n := 0
				for i in range(0,SAMPLES,2):
					var dt := times[i]-play.at
					if goal and dt>.26:
						break
					var weight := 1.57 if absf(dt)<.31 else .66
					var cost := _mask(eyes[i],actors[i],blocks[i])
					merit -= cost*weight*6.
					if cost<.52:
						clear += 1.
					if gem and dt<.2:
						merit -= _mask(eyes[i],subjects[i],blocks[i])*weight*2.33
						if blocks[i].size()==5:
							var pal_at := blocks[i][4]
							var other := Vector3(pal_at.x,pal_at.y,pal_at.z)
							merit -= _overlap(eyes[i],other,subjects[i],false)*weight*2.53
							var room := (other-eyes[i]).cross((actors[i]-eyes[i]).normalized()).length()
							merit -= (1.-smoothstep(.51,1.046,room))*weight*1.212
					if (gem or wish) and dt<.19 and dt>-.445:
						merit -= _overlap(eyes[i],actors[i],subjects[i],wish)*weight*5.18
					n += 1
				if merit>tap.score:
					tap.score = merit
					tap._eyes = eyes
					tap.clear = clear/n
	tap.from = tap._eyes[0]
	return tap
