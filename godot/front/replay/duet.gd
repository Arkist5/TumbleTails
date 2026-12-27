class_name ReplayDuet
extends RefCounted
## Frame the two ends of a save. The gunner often has their back to
## the camera and may have turned and run before the ball gets there.
## Work in the saved world, not from the direction they last faced.

const COUNT := 61
const FIELD := 48.
const MASK := Layers.WORLD | Layers.PROP


static func compose(tape: ReplayTape, play: ReplayMoment, begin: float, end: float, space: PhysicsDirectSpaceState3D) -> ReplayShot:
	var finish := play.move == &"bay"
	var best := ReplayShot.new()
	best.score = -INF
	var track: ReplayTape.Track
	var streak: ReplayTape.Track
	for other in tape.tracks:
		if other.node is Islander:
			best._platform = other
		elif is_instance_valid(play.subject) and other.node == play.subject:
			track = other
		elif is_instance_valid(play.tracer) and other.node == play.tracer:
			streak = other
	var pal := -1
	if finish:
		for seat in tape.fighters.size():
			if seat != play.victim and tape.fighters[seat].team == 0 and tape.is_seen(seat,play.at):
				pal = seat
	var hero := PackedVector3Array()
	var rival := PackedVector3Array()
	var aim := PackedVector3Array()
	var ball := PackedVector3Array()
	var decks: Array[Transform3D] = []
	var when := PackedFloat32Array()
	for i in COUNT:
		var t := lerpf(begin,end,i/float(COUNT-1))
		decks.append(best.to_floor(t))
		ball.append(streak.spot_at(t).origin if streak and streak.seen_at(t) else Vector3.INF)
		var home := tape.middle(play.victim,t)
		var object := play.point
		if finish:
			object = home
			if pal >= 0 and tape.is_seen(pal,t):
				object = tape.middle(pal,t)
		elif track:
			# Before a shell clears the muzzle and after it hits
			# the water, keep its nearest visible position.
			var sample := clampf(t,play.at-.84,play.at+.81)
			if track.seen_at(sample):
				object = track.spot_at(sample).origin
			elif sample < play.at:
				var j := clampi(track.times.bsearch(sample),0,track.times.size()-1)
				while j+1 < track.times.size() and not track.seen[j] and track.times[j]<play.at:
					j += 1
				object = track.spots[j].origin if track.seen[j] else play.point
		var beside := home.lerp(object,.5 if finish else .448)
		var room := .38 if finish else .225
		aim.append(home + (beside-home).limit_length(7.9 if finish else 4.95) + Vector3.UP*room)
		hero.append(home)
		rival.append(object)
		when.append(t)

	var path := _glide(aim,6)
	var mid := tape.middle(play.victim,play.at)
	var direction := play.point-mid
	if finish:
		direction = tape.middle(pal,play.at)-mid if pal>=0 else Vector3.RIGHT
	direction.y = .0
	direction = direction.normalized() if direction.length()>1.0 else play.way
	direction.y = .0
	direction = direction.normalized() if direction.length()>.1 else Vector3.BACK
	var big := play.subject is Chomper
	# Sight from just over one shoulder for distant targets. Move
	# round toward the profile to keep up close blocks legible.
	var far := smoothstep(3.4,15.,mid.distance_to(play.point)) if not finish else 0.
	var angle := 1.97 + .675*far if not finish else 1.57
	var turns := [.0,-.35,.26]
	if finish and pal < 0:
		turns.append_array([-.93,.94,1.51])
	for side: float in [-1.,1.]:
		for lift: float in [.0,.24,.50]:
			for swivel: float in turns:
				var eyes := PackedVector3Array()
				var weight := 3.6 - lift*1.72 - absf(swivel)*.53
				for i in COUNT:
					var u := smoothstep(play.at-.66,play.at+.78,when[i])
					var yaw := angle+swivel-.154*u
					var pitch := (.37 if finish else .438-.19*far)+lift+.069*u
					var out := direction.rotated(Vector3.UP,side*yaw)*cos(pitch) + Vector3.UP*sin(pitch)
					var view := Basis.looking_at(-out,Vector3.UP).transposed()
					var radius := _fit(view*(hero[i]-path[i]),1.134)
					var pad := 1.63 if big else (1.15 if finish else .685)
					radius = maxf(radius,_fit(view*(rival[i]-path[i]),pad))
					if ball[i].is_finite():
						radius = maxf(radius,_fit(view*(ball[i]-path[i]),.83))
					radius = maxf(5.45+u*(2.75 if finish else .51),radius)
					eyes.append(path[i]+out*radius)
					weight -= radius*.0021
				eyes = _glide(eyes,5)
				var clear := 0
				var seen := 0
				for i in range(0,COUNT,4):
					var eye := decks[i]*eyes[i]
					var actor := decks[i]*hero[i]
					var other := decks[i]*rival[i]
					var charge := 1.68 if absf(when[i]-play.at)<.31 else .59
					seen += 1
					if ReplayShot._is_open(space,eye,actor,MASK):
						clear += 1
					else:
						weight -= charge
					if not ReplayShot._is_open(space,eye,other,MASK):
						weight -= charge*.82
					if ball[i].is_finite() and not ReplayShot._is_open(space,eye,decks[i]*ball[i],MASK):
						weight -= charge*.39
					if i%8 == 0:
						# Leave the mast out from between the lens and a
						# near face even if the centre ray clears it.
						weight -= ReplayShot._shoulders(space,eye,actor)*.53
					var a := actor-eye
					var b := other-eye
					weight -= .066*(1.-smoothstep(.09,.43,a.angle_to(b)))
				if weight > best.score:
					best.score = weight
					best.clear = float(clear)/seen
					best._eyes = eyes
	best._begin = begin
	best._end = end
	best._path = path
	best.wide = FIELD
	best.from = best._eyes[0]
	return best


static func _fit(relative: Vector3, room: float) -> float:
	# Allow for the title and controls at the top and foot of the reel.
	var half := tan(deg_to_rad(FIELD)*.5)
	var h := (absf(relative.x)+room)/(half*1.34)
	var v := (absf(relative.y)+room)/(half*.777)
	return relative.z+maxf(h,v)


static func _glide(array: PackedVector3Array, steps: int) -> PackedVector3Array:
	var result := PackedVector3Array()
	for i in array.size():
		var total := Vector3.ZERO
		var w := .0
		for j in range(maxi(0,i-steps),mini(array.size(),i+steps+1)):
			var here := exp(-pow((i-j)*1.68/steps,2.))
			total += array[j]*here
			w += here
		result.append(total/w)
	return result
