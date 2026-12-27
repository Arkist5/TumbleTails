extends RefCounted
## Watch the camera actually on screen. Check both when a player has
## control and during the last metre of a drop, without counting the
## planned flight to a checkpoint as time away from the character.

var result := {views = 0, offscreen = 0, other_eye = 0, transitioning = 0, obscured = 0, near = 0, seen = 0,
		tumbling = 0, spill_off = 0, fly_out = 0, fly_in = 0, max_step = 0.0,
		moves = {}, falls = {}, walls = {}, smallest = 1.0, small = 0, threat = 0, missed = 0,
		melee = 0, blind = 0, strike = 0, surprise = 0, close_calls = {}, canvas = [],
		blind_spots = {}, warned = 0, charge = 0, missed_charge = 0}
var pane: GDScript = load("res://front/camera/pane.gd")
var last := {}
var worst := 0.0
var detail := "trace_camera" in OS.get_cmdline_user_args()
var tumbling := "tumbles" in OS.get_cmdline_user_args()
var previous: Dictionary = {}
var detail_frame := -100


func _init() -> void:
	for word in OS.get_cmdline_user_args():
		if word.begins_with("inspect="):
			detail_frame = word.trim_prefix("inspect=").to_int()


func tick(main: Node, clock: int) -> String:
	var answer := ""
	if main.game.mode.closing:
		# The story camera has cut away on the winning hit.
		if main.game.mode.stop.id==&"throne":
			_royal_finish(main,clock)
		return answer
	for hero in main.game.mode.team:
		var issue := _look(main, hero, clock)
		if issue:
			answer = issue
	return answer


func _look(main: Node, hero: Node3D, clock: int) -> String:
	var trip: Node = main.game.mode
	var seat: int = hero.seat
	if not trip.active(hero):
		last.erase(seat)
		return ""
	var panel: RefCounted = pane.of_seat(seat)
	var eye: Camera3D = panel.camera if panel else main.view
	if result.canvas.is_empty():
		var size := eye.get_viewport().get_visible_rect().size
		result.canvas = [roundi(size.x),roundi(size.y)]
	if trip.stop.id==&"throne":
		_royal_seat(trip,hero,eye,clock)
	var rig: Camera3D = main.game.eyes.get(seat, eye)
	var point: Vector3 = hero.center() + Vector3.UP * .3
	var pos := eye.unproject_position(point) / eye.get_viewport().get_visible_rect().size
	var outside := eye.is_position_behind(point) or not Rect2(.025,.025,.95,.95).has_point(pos)
	var dropped: bool = hero.center().y < main.game.arena.focus().position.y - 1.1
	var close := eye.global_position.distance_to(point)
	var height := absf(eye.unproject_position(point + Vector3.UP * .5).y -
			eye.unproject_position(point - Vector3.UP * 1.1).y) / eye.get_viewport().get_visible_rect().size.y
	var page := ""
	var label := "P%d_%d" % [seat + 1,clock]
	if abs(clock - detail_frame) <= 7 and "_pivot" in rig:
		print("TRACK ",label," at ",point.snapped(Vector3.ONE*.01)," eye ",eye.global_position.snapped(Vector3.ONE*.01),
				" yaw ",snappedf(eye.rotation.y,.01)," pitch ",snappedf(eye.rotation.x,.01)," lens ",snappedf(eye.fov,.1),
				" xy ",pos.snapped(Vector2.ONE*.01)," centre ",rig._pivot.snapped(Vector3.ONE*.01)," state ",hero.state,
				" glide ",snappedf(rig._glide,.01)," welcome ",snappedf(rig._welcome,.01)," speed ",hero.velocity().snapped(Vector3.ONE*.1),
				" ground ",hero.global_position.snapped(Vector3.ONE*.01)," fov ",snappedf(rig.fov,.1))
	if dropped:
		result.tumbling += 1
		if tumbling and result.tumbling%5==0:
			page = "tumble%d"%seat
			print("DROP ",label," pos=",point.snapped(Vector3.ONE*.01)," xy=",pos.snapped(Vector2.ONE*.01)," hero=",hero.state)
		if outside:
			result.spill_off += 1
			if detail and result.spill_off < 8:
				print("DROPPED ",label," at ",point.snapped(Vector3.ONE*.1)," eye ",eye.global_position.snapped(Vector3.ONE*.1),
						" xy ",pos.snapped(Vector2.ONE*.01)," fov ",snappedf(eye.fov,.01)," tilt ",snappedf(eye.rotation.x,.01))
				page = "below%d" % seat
	elif "_glide" in rig and rig._glide < 1.0:
		result.fly_in += 1
		if outside:
			result.fly_out += 1
	else:
		result.views += 1
		result.smallest = minf(result.smallest, snappedf(height,.001))
		if outside:
			var foreign := false
			if panel:
				var other: Camera3D = pane.of_seat(1 - seat).camera
				foreign = other.is_position_in_frustum(point)
				result.other_eye += int(foreign)
				result.transitioning += int(main.split.amount < 1.0)
			if detail and previous.get(seat,-1) != clock - 1:
				var average: Vector3 = main.view.global_position
				var amount: float = main.split.amount if main.split else 0.
				print("MISSED ",label," at ",point.snapped(Vector3.ONE*.1)," shared ",average.snapped(Vector3.ONE*.1)," eye ",eye.global_position.snapped(Vector3.ONE*.1)," xy ",pos.snapped(Vector2.ONE*.01)," split ",snappedf(amount,.01)," yaw ",eye.rotation.y," visible across ",foreign)
			previous[seat] = clock
			result.offscreen += 1
			if result.falls.size() < 6:
				result.falls[label] = [str(point.snapped(Vector3.ONE*.1)), str(pos.snapped(Vector2.ONE*.01))]
				page = "out%d" % (seat + 1)
		var space := hero.get_world_3d().direct_space_state
		var through := space.intersect_ray(PhysicsRayQueryParameters3D.create(eye.global_position,point,1))
		if through:
			result.obscured += 1
			var name: String = through.collider.name
			if not result.walls.has(name) and result.walls.size() < 7:
				result.walls[name] = label
				page = "wall%d" % (seat + 1)
		if close < 4.85 and result.falls.size() < 6:
			result.falls[label] = "close " + str(snappedf(close,.01))
			page = "nose"
		for guard in trip.guards:
			if trip.active(guard) and point.distance_squared_to(guard.center()) < 26.0:
				result.near += 1
				var clear := eye.is_position_in_frustum(guard.center())
				if clear:
					result.seen += 1
				if guard.state != guard.State.ACTIVE or hero.state != hero.State.ACTIVE:
					continue
				var vector: Vector3 = hero.center() - guard.center()
				var gap := vector.length()
				if (detail and not clear and guard.strikes.is_quick()) or clock==detail_frame:
					var their := eye.unproject_position(guard.center())/eye.get_viewport().get_visible_rect().size
					print("CONTACT ",label," to ",guard.seat," gap ",snappedf(gap,.01),
							" view ",eye.get_viewport().get_visible_rect().size," me ",pos.snapped(Vector2.ONE*.01),
							" them ",their.snapped(Vector2.ONE*.01)," move ",guard.strikes.move," match ",eye==rig,
							" depth ",snappedf(close,.1)," clear ",clear)
					if not clear and guard.strikes.is_quick():
						page = "blind%d"%seat
				if gap < 3.:
					result.melee += 1
					result.blind += int(not clear)
					if not clear and result.blind_spots.size() < 6:
						var corner := eye.unproject_position(guard.center())/eye.get_viewport().get_visible_rect().size
						result.blind_spots[label] = [str(pos.snapped(Vector2.ONE*.01)),str(corner.snapped(Vector2.ONE*.01)),
								snappedf(gap,.01),str(guard.velocity().snapped(Vector3.ONE*.1)),guard.strikes.move,
								str(guard.center().snapped(Vector3.ONE*.1)),str(point.snapped(Vector3.ONE*.1))]
						if detail:
							page = "near%d"%seat
				if gap < 4.68 and guard.forward().dot(vector.normalized())>.58:
					result.threat += 1
					result.missed += int(not clear)
					if guard.strikes.is_quick() or guard.strikes.windup>.0:
						result.strike += 1
						var rushing: bool = guard.strikes.windup>.0 or guard.strikes.move in [&"dash",&"dropkick",&"haymaker"]
						if rushing:
							result.charge += 1
							if not clear:
								result.missed_charge += 1
								if "duel" in rig and rig.duel.warning>0.:
									result.warned += 1
						if not clear:
							result.surprise += 1
							if result.close_calls.size()<4:
								result.close_calls[label] = [snappedf(gap,.01),guard.strikes.move]
		result.small += int(height<.123)
		if last.has(seat):
			var shift := eye.global_position.distance_to(last[seat])
			if shift > worst:
				worst = shift
				result.max_step = snappedf(worst,.001)
				result.moves = {stamp = label, speed = snappedf(hero.velocity().length(),.1)}
	if dropped:
		last.erase(seat)
	else:
		last[seat] = eye.global_position
	return page


func _royal_point(eye: Camera3D, point: Vector3, key: String, tick: int, seat: int, top := .112) -> void:
	if not result.has("royal"):
		result.royal = {}
	if not result.royal.has(key):
		result.royal[key] = {seen=0,off=0,trim=0,low=1.,high=.0,first="",worst=.0}
	var note: Dictionary = result.royal[key]
	note.seen += 1
	var uv := eye.unproject_position(point)/eye.get_viewport().get_visible_rect().size
	var blind := eye.is_position_behind(point) or not Rect2(.023,.016,.954,.964).has_point(uv)
	var trim := uv.y<top
	note.low = minf(note.low,snappedf(uv.y,.001))
	note.high = maxf(note.high,snappedf(uv.y,.001))
	note.worst = maxf(note.worst,snappedf(absf(uv.x-.5),.001))
	note.off += int(blind)
	note.trim += int(trim)
	if (blind or trim) and not note.first:
		note.first = "%d_%d %s"%[tick,seat,uv.snapped(Vector2.ONE*.01)]


func _royal_seat(trip: Node, hero: Node3D, eye: Camera3D, tick: int) -> void:
	var king: Node3D = trip.stage.king
	var s: int = hero.seat
	var visible := hero.center() as Vector3
	if visible.y<.2:
		return
	var jewel: Vector3 = king.heart()
	if trip.plan.exposed():
		_royal_point(eye,jewel,"open",tick,s)
		if jewel.distance_to(visible)<3.81:
			_royal_point(eye,jewel,"hit",tick,s)
	elif trip.stage.crouch<.27:
		var face: Vector3 = king.head.to_global(Vector3(.0,1.22,1.12))
		_royal_point(eye,face,"face",tick,s)
		_royal_point(eye,jewel,"gem",tick,s)
		_royal_point(eye,jewel+Vector3.UP*.61,"rim",tick,s)
		var move: RefCounted = trip.plan.cue
		if move.kind in [move.Kind.SLAM,move.Kind.SWEEP] and trip.plan.clock<move.due:
			if move.goal.distance_to(visible)<5.:
				_royal_point(eye,king.palm(move.side),"high_paw",tick,s)


func _royal_finish(main: Node, tick: int) -> void:
	var stage: Node3D = main.game.mode.stage
	var king: Node3D = stage.king
	if stage.finale<.05:
		return
	var eye: Camera3D = main.view
	_royal_point(eye,king.crown.global_position,"final_crown",tick,-1,.045)
	_royal_point(eye,king.head.global_position,"final_head",tick,-1,.045)
	_royal_point(eye,king.bones[&"foot_L"].global_position,"feet",tick,-1,.045)
