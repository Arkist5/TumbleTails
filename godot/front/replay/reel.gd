class_name ReplayReel
extends Node
## An edit made during play from the six-second tape. Prefer people,
## unusual mistakes and different kinds of play. One incident gets one
## spot, even if the same blow was a throw, a knockout and a ring-out.

const LIMIT := 4
const SEPARATION := 1.9
const IMPROVEMENT := 0.34

var clips: Array[ReplayCut] = []
var kept := 0
var copy_us := 0
var peak_us := 0
var _pending: ReplayMoment
var _priority := 0.0
var _settled := false
var _last_copy := -10.0
var _delivery: ReplayMoment
var _button := Vector3.INF
var _stages: Array[Arena] = []
@onready var _show := get_parent() as Replay


func _ready() -> void:
	Bus.blocked.connect(_parry)
	Bus.dared.connect(_dare)
	Bus.ledge_caught.connect(_save)
	Bus.mode_moment.connect(_special)


func new_match() -> void:
	for clip in clips:
		clip.queue_free()
	clips.clear()
	_clear_unused()
	_pending = null
	_delivery = null
	kept = 0
	copy_us = 0
	peak_us = 0


func new_round() -> void:
	_pending = null
	_priority = 0.0
	_delivery = null
	_button = Vector3.INF
	_settled = false
	_last_copy = -10.0
	var mode := _show.game.mode
	if _show.game.arena is ClawCabinet:
		var claw := (_show.game.arena as ClawCabinet).claw
		if not claw.let_go.is_connected(_claw):
			claw.let_go.connect(_claw)
	if mode is CastleMode:
		for king in (mode as CastleMode).kings:
			if not king.relay.caught.is_connected(_catch):
				king.relay.caught.connect(_catch)
	elif mode is BossMode:
		var boss := (mode as BossMode).boss
		if not boss.ouch.is_connected(_boss_hit):
			boss.ouch.connect(_boss_hit)
			boss.nosed.connect(_nose)
	elif mode is BallMode:
		var ball := (mode as BallMode).ball
		if ball and not ball.saved.is_connected(_save_ball):
			ball.saved.connect(_save_ball)


func _live() -> bool:
	return Replay.enabled and not _settled and _show.tape.running and _show.game and _show.game.phase == Match.Phase.FIGHT


func _rate(play: ReplayMoment) -> float:
	if play.finale:
		return 100.0
	var value := play.points
	for seat: int in [play.victim, play.by]:
		if seat >= 0 and seat < _show.game.setup.people.size() and not _show.game.fighters[seat].is_bot:
			value += 1.35
			break
	return value


func _offer(play: ReplayMoment) -> void:
	if not play or play.at < _show.tape.starts_at() + 0.23:
		return
	if not _show.tape.is_seen(play.victim, maxf(0.0, play.at - 0.04)):
		return
	var value := _rate(play)
	if _pending and value < _priority:
		return
	if _pending and value == _priority and not play.finale:
		return
	if not play.score_track and _show.game.mode is Expedition:
		play.score_track = (_show.game.mode as Expedition).score_track
	_pending = play
	_priority = value


func _compare(play: ReplayMoment, value: float) -> int:
	var lowest := INF
	var replace := -1
	var same := 0
	var twin := -1
	var lowest_twin := INF
	for index in clips.size():
		var clip := clips[index]
		if clip.round_no == _show.game.round_number and absf(play.at - clip.moment.at) < SEPARATION:
			return index if value > clip.merit + IMPROVEMENT else -1
		if not play.finale and _show.game.mode is Expedition and clip.moment.caption == play.caption:
			return index if value > clip.merit + IMPROVEMENT else -1
		if clip.moment.family == play.family:
			same += 1
			if clip.merit < lowest_twin:
				twin = index
				lowest_twin = clip.merit
		if clip.merit < lowest:
			lowest = clip.merit
			replace = index
	# Keep a place for the blooper even when a mode has dozens of hits.
	if same >= 2 and not play.finale:
		return twin if value > lowest_twin + IMPROVEMENT else -1
	if clips.size() < LIMIT:
		return clips.size()
	if same == 0:
		value += 0.6
	return replace if value > lowest + IMPROVEMENT else -1


func advance() -> void:
	if not _pending:
		return
	var deadline := _pending.window_end() + 0.04
	if _show.tape.now >= deadline:
		_commit()


func _commit() -> void:
	var play := _pending
	_pending = null
	if not play or not _show.tape.running:
		return
	if not play.finale and _show.tape.now - _last_copy < 0.75:
		return
	var index := _compare(play, _priority)
	if index < 0:
		return
	var then := Time.get_ticks_usec()
	var cut := ReplayCut.new()
	if not cut.save(_show, play, _priority):
		cut.free()
		return
	add_child(cut)
	if index < clips.size():
		clips[index].queue_free()
		clips.remove_at(index)
	clips.append(cut)
	_last_copy = _show.tape.now
	kept += 1
	copy_us = Time.get_ticks_usec() - then
	peak_us = maxi(peak_us, copy_us)
	_clear_unused()


## The last act always makes the reel. Non-final rounds compete fairly
## with the rest. No made-up event for a game with nothing on the tape.
func settle(moment: ReplayMoment) -> void:
	_settled = true
	if not moment or not Replay.enabled:
		return
	if moment.team < 0 and not moment.action:
		_describe_out(moment)
	moment.finale = _show.game.winner != null
	_offer(moment)


func finish() -> void:
	_commit()
	_settled = true


func decisive() -> ReplayMoment:
	var game := _show.game
	var tape := _show.tape
	if _delivery and tape.now - _delivery.at < maxf(2.8, _delivery.after + .241) and _delivery.at > tape.starts_at() + 0.4:
		return _delivery
	if game.mode is CrownMode and game.winner and (game.mode as CrownMode).crown.wearer == game.winner and tape.now > tape.starts_at() + 1.1:
		var crown := ReplayMoment.beat(game.winner.seat, tape.now - 0.15, &"crown_win", "Long live the champ", &"crown", 4.0)
		crown.lead = 1.1
		crown.after = 0.9
		crown.point = game.winner.center()
		crown.way = game.winner.forward()
		return crown
	return null


# ---- Contenders -------------------------------------------------------------------------

func blow(target: int, by: int, move: StringName, power: float, point: Vector3, way: Vector3) -> void:
	if not _live() or target < 0 or power < 4.2 and move != &"throw":
		return
	var name_of := "That's going to leave a mark" if power >= Tuning.KO_POWER else "A little nudge"
	var family := &"hit"
	var worth := clampf((power - 5.5) / 4.9, 0.1, 2.6)
	match move:
		&"throw":
			name_of = "Special delivery"
			family = &"throw"
			worth += 0.9
		&"bell":
			name_of = "School's out"
			family = &"bell"
			worth += 1.6
		&"dropkick": name_of = "Both feet first"
		&"headbutt": name_of = "Using your head"
		&"haymaker": name_of = "Wind it up"
		&"prop": name_of = "A royal knock" if _show.game.arena is RoyalCourt else "Incoming!"
		_:
			if String(move).begins_with("toy_"):
				name_of = _toy(move)
				family = &"toy"
				worth += 1.0
	var play := ReplayMoment.beat(target, _show.tape.now, move, name_of, family, worth)
	play.by = by
	play.credit = by if by >= 0 else target
	play.power = power
	play.point = point
	play.way = way
	play.after = 1.48 if move == &"throw" else 1.16
	_offer(play)


static func _toy(move: StringName) -> String:
	return {&"toy_glove": "A very long arm", &"toy_chicken": "Fowl play", &"toy_bowl": "Strike!", &"toy_mallet": "Whack!", &"toy_rocket": "Lift-off", &"toy_ice": "Cold shoulder", &"toy_skates": "No brakes", &"toy_cushion": "Pillow fight"}.get(move, "Some assembly required")


func gone(seat: int) -> void:
	if not _live() or seat < 0:
		return
	var play := ReplayMoment.find(_show.tape, seat, _show.game.arena.focus().position.y)
	if play:
		_describe_out(play)
		# Keep the fall on the tape. Describing a throw *after* a guard
		# crossed the kill plane used to replay only the rider walking away.
		if _show.game.mode is Express and _show.game.fighters[seat].team == 1 and play.by >= 0:
			if play.move == &"throw":
				play.caption = "Ticket to fly"
				play.family = &"throw"
			play.points += 1.49
		_offer(play)


func _describe_out(play: ReplayMoment) -> void:
	if play.caption:
		return
	play.points += 1.75
	play.credit = play.by if play.by >= 0 else play.victim
	match play.move:
		&"fall":
			play.caption = "I meant to do that"
			play.family = &"oops"
			play.points += 0.5
		&"bomb": play.caption = "Time's up!"
		&"throw": play.caption = "One-way ticket"
		&"bell": play.caption = "Saved by the bell?"
		&"dropkick": play.caption = "Flying lessons"
		&"headbutt": play.caption = "Head first"
		&"prop": play.caption = "Royal send-off" if _show.game.arena is RoyalCourt else "Watch the furniture"
		_:
			play.caption = _toy(play.move) if String(play.move).begins_with("toy_") else "See you next fall"


func goal(team: int, own: bool) -> void:
	if not _live():
		return
	var play := ReplayMoment.find_goal(_show.tape, team)
	if play:
		play.points = 5.0 if own else 3.1
		_offer(play)


func _action(who: Fighter, id: StringName, words: String, group: StringName, value: float, lead := 0.8, after := 1.1, other: Fighter = null) -> ReplayMoment:
	if not _live() or not who or _show._seat(who) < 0:
		return null
	var play := ReplayMoment.beat(who.seat, _show.tape.now, id, words, group, value)
	play.lead = lead
	play.after = after
	play.point = who.center()
	play.way = who.forward()
	play.by = _show._seat(other)
	if group == &"adventure" and _show.game.mode is Expedition:
		(_show.game.mode as Expedition).mark_clip(play)
	_offer(play)
	return play


func expedition(who: Fighter, words: String, id: StringName, weight: float, other: Fighter, decisive: bool) -> void:
	var play := _action(who, id, words, &"adventure", weight, 1.08, 1.04, other)
	if not play:
		return
	# A runner can punch the third ticket or plug the last leak
	# a few steps after returning. Start every chapter shot on
	# this life, so the lens never pans up from under the stage.
	var lead := play.lead
	_continuous(play)
	if decisive:
		_delivery = play
		# If there isn't even half a second of run-up the throne camera
		# starts on the king, then cuts to the hero at the actual return.
		if id==&"throne" and play.lead<.45 and not _show.tape.is_seen(play.victim,play.at-lead):
			play.lead = lead


func _continuous(play: ReplayMoment) -> void:
	var tape := _show.tape
	var later := tape.middle(play.victim, play.at)
	var before := 0.
	while before < play.lead:
		var step := minf(before+.025, play.lead)
		var t := play.at-step
		var pos := tape.middle(play.victim,t)
		if not tape.is_seen(play.victim,t) or pos.distance_squared_to(later)>2.25:
			play.lead = before
			return
		later = pos
		before = step


func _claw(who: Fighter, helper: Fighter, escaped: bool) -> void:
	if helper and helper.is_ally(who):
		_action(who, &"claw_save", "Hands off my friend", &"claw", 3.4, 1.1, 1.0, helper)
	elif escaped:
		_action(who, &"claw_free", "The great escape", &"claw", 2.5, 1.1, 1.0)
	else:
		_action(who, &"claw_drop", "Lucky dip", &"claw", 3.0, 1.2, 1.1)


func broadside(who: Fighter, threat: BayAttack, at: Vector3, guard: bool, tracer: Node3D = null) -> void:
	var title := "Go fish!" if threat.jaws else "Out of thin air"
	if guard:
		title = "No biting!" if threat.jaws else "Return to sender"
	elif threat is Broadside and not threat.launched:
		title = "Beat the fuse!"
	var value := 4.4 if guard else (3.87 if threat.jaws else 3.32)
	var play := _action(who,&"sea_parry" if guard else &"gun_save",title,&"broadside",value,
			.91 if guard else 1.34,1.28 if threat.jaws else 1.01)
	if play:
		play.point = at
		play.way = Vector3.BACK*threat.side
		play.tracer = tracer
		if threat is BoardingShark:
			play.subject = threat.actor
		elif threat is Broadside and threat.launched:
			play.subject = threat.ball
		_continuous(play)


## Wait until the rider lands to award it. Run slow motion at the
## crossing and show the uncoupling even when the two are a second apart.
func railway(who: Fighter, since_jump: float, since_break: float) -> void:
	if not _live():
		return
	var at := _show.tape.now - clampf(since_jump, .0, 1.29)
	var play := ReplayMoment.beat(who.seat, at, &"last_train", "By a whisker", &"escape", 4.9)
	play.point = _show.tape.middle(play.victim, play.at)
	play.way = Vector3.RIGHT
	play.out_at = _show.tape.now - since_break
	play.lead = .98
	play.after = maxf(1.57, play.out_at - at + 1.29)
	_offer(play)


func _parry(who: Fighter, by: Fighter, power: float, _point: Vector3, perfect: bool) -> void:
	if perfect and by:
		_action(who, &"parry", "Return to sender", &"block", 1.42 + 0.075 * power, 0.73, 1.02, by)


func _save(who: Fighter) -> void:
	_action(who, &"ledge", "Just hanging on", &"escape", 1.68, 1.0, 1.37)


func _save_ball(who: Fighter) -> void:
	_action(who, &"save", "Big paws", &"save", 2.8, 1.05, 0.92)


func _boss_hit(who: Fighter, amount: float) -> void:
	if not who or _button.distance_to(who.center()) > 3.8:
		return
	var play := _action(who, &"button", "Push his buttons", &"boss", clampf(amount * 0.4, 2.2, 4.0))
	if play:
		play.point = _button


func _nose(who: Fighter) -> void:
	_action(who, &"nose", "Right on the snoot", &"boss", 5.0)


func _dare(who: Fighter, badge: StringName) -> void:
	match badge:
		&"castle_air": _action(who, &"launch", "Royal air mail", &"launch", 5.2, 0.64, 2.1)
		&"castle_shot": _action(who, &"launch", "First class", &"launch", 3.8, 0.64, 2.1)
		&"castle_jelly": _action(who, &"jelly", "Extra bounce", &"launch", 2.6, 0.65, 1.9)
		&"castle_choc": _action(who, &"swim", "A quick dip", &"oops", 2.05, 0.85, 1.0)
		&"castle_guard": _action(who, &"guard", "Back to bed", &"king", 2.2)
		&"castle_heave": _action(who, &"lift", "Lift with your knees", &"king", 2.45)
		&"castle_cake": _action(who, &"cake", "Room for dessert?", &"king", 2.9)


func _catch(from: Fighter, to: Fighter) -> void:
	var picked := from.team != to.team
	_action(to, &"catch", "Wrong address!" if picked else "Catch of the day", &"catch", 4.3 if picked else 3.1, 1.16, 0.94, from)


func _special(id: StringName, at: Vector3, _power: float) -> void:
	if not _live():
		return
	var mode := _show.game.mode
	match id:
		&"boss_hurt": _button = at
		&"crown_get":
			if mode is CrownMode:
				_action((mode as CrownMode).crown.wearer, &"crown", "Looks good on me", &"crown", 2.1)
		&"king_point":
			if mode is CastleMode:
				var castle := mode as CastleMode
				var held: bool = castle.golden and castle.held.max() >= CastleMode.HOLD
				_delivery = _action(castle._last, &"delivery", "Hold on tight!" if held else "A royal delivery", &"delivery", 4.3, 1.3, 0.62)
		&"bomb_pass":
			if mode is TickMode:
				for bomb in (mode as TickMode).bombs:
					if bomb.carrier and bomb.carrier.center().distance_to(at) < 0.6:
						_action(bomb.carrier, &"tick", "It's yours now", &"pass", 2.34, 0.76, 1.04, bomb.last)
						break
		&"king_burp", &"wafer_break":
			var near: Fighter
			for fighter in _show.game.fighters:
				if fighter.center().distance_to(at) < 3.8 and (not near or fighter.center().distance_to(at) < near.center().distance_to(at)):
					near = fighter
			if id == &"king_burp":
				_action(near, &"burp", "Pardon your Majesty", &"oops", 3.35)
			else:
				_action(near, &"wall", "A shortcut!", &"wall", 2.15)


# ---- Touring ----------------------------------------------------------------------------

## Called behind the wipe while the physics scenery is still in place.
## Only stages with a cut stay around. Disconnect their global listeners
## while they are out of the tree, so another round can't wake them up.
func preserve(stage: Arena) -> bool:
	var keep := false
	for clip in clips:
		if clip.stage == stage:
			clip.frame(stage.get_world_3d().direct_space_state)
			keep = true
	if not keep:
		return false
	for info: Dictionary in Bus.get_signal_list():
		for connection: Dictionary in Bus.get_signal_connection_list(info.name):
			var listener := (connection.callable as Callable).get_object() as Node
			if listener and (listener == stage or stage.is_ancestor_of(listener)):
				Bus.disconnect(info.name, connection.callable)
	stage.process_mode = Node.PROCESS_MODE_DISABLED
	_stages.append(stage)
	return true


func _clear_unused() -> void:
	for i in range(_stages.size() - 1, -1, -1):
		var stage := _stages[i]
		if not clips.any(func(clip: ReplayCut) -> bool: return clip.stage == stage):
			if is_instance_valid(stage) and not stage.is_inside_tree():
				stage.free()
			_stages.remove_at(i)


func _exit_tree() -> void:
	for stage in _stages:
		if is_instance_valid(stage) and not stage.is_inside_tree():
			stage.free()
	_stages.clear()
