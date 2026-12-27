class_name Match
extends Node3D
## Runs one match in one arena: countdown, last animal standing, first to N wins.
## It owns the fighters and feeds their intents. Everything else listens to it or to Bus.

## A grand tour wants its next arena: whoever owns the curtain calls move_to().
signal travel
signal phase_changed(phase: Phase)
## One beat of the countdown: 3, 2, 1, then 0 for "Go!".
signal counted(number: int)
signal sudden_death
## A fighter who is out has left the arena.
signal retired(fighter: Fighter)
## The match is decided and the slow motion is over.
signal finished
## Somebody is back after falling, in a mode where they come back.
signal returned(fighter: Fighter)

enum Phase { IDLE, INTRO, COUNT, FIGHT, ROUND_OVER, DONE }

const INTRO := 1.62
## A tour's next stop: seen before the score, so shorter.
const ARRIVAL := 1.5
const BEAT := 0.62
const ROUND_BEAT := 0.72
const ROUND_OVER := 2.5
const MATCH_OVER := 2.7
## Once only bots are left, nobody should have to watch for long.
const BOTS_ONLY := 9.0
## ... unless somebody on a cloud keeps throwing things at them.
const BOTS_PELTED := 40.0
## Knocked out in sudden death: they lie there for a moment, then leave with a puff.
const LAST_REST := 0.9
## Seconds until somebody who fell too soon drops back in.
const SPARED := 1.3

var setup: MatchSetup
var arena: Arena
var fighters: Array[Fighter] = []
var bots: Array[Bot] = []
var players: Players
var camera: Camera3D
## People with a camera of their own, by seat. Everybody else goes by `camera`.
var eyes: Dictionary[int, FollowCamera] = {}
var tempo: Tempo
var tally: Tally
## Shows the last blow again before the match moves on.
var replay: Replay
## Where everybody goes who is out. Nothing in modes where they come back.
var clouds: CloudClub
## Fish rain, the giant duck and the piñata. Only where toys come down.
var surprises: SkySurprises
var entrance := Entrance.new()
## Wins by seat. In team mode everyone on a side counts together.
var wins: Array[int] = []
## The furthest behind each seat has been. Two rounds down and still winning is a comeback.
var worst_gap: Array[int] = []
var phase := Phase.IDLE
var round_number := 0
## Seconds of fighting left before sudden death.
var clock := 100.0
var sudden := false
var winner: Fighter
## The people were beaten by the mode itself. `winner` is then only whoever did best.
var lost := false
## Fighters in the order they went out this round.
var fallen: Array[Fighter] = []
## Who has had their second go this round, for falling in the opening seconds.
var spared: Array[Fighter] = []

var _timer := 0.0
var _beat := 0
var _alone := 0.0
var _turn := 0
## Goes up with every round, also when a match starts over and round_number does not.
var _rounds := 0
var final_blow := FinalBlow.new()
var mode: Mode
## Animals on their way back, and the seconds until then.
var waiting: Dictionary[Fighter, float] = {}


func _init() -> void:
	process_physics_priority = -50


func _ready() -> void:
	tally = Tally.new()
	add_child(tally)
	entrance.game = self
	add_child(entrance)
	Bus.hit.connect(_on_hit)
	Bus.thrown.connect(_on_thrown)
	Bus.fell_out.connect(_on_fell_out)
	Bus.knocked_out.connect(_on_knocked_out)


func begin(with: MatchSetup) -> void:
	setup = with
	arena = Cast.arena(setup)
	add_child(arena)
	mode = Modes.make(setup.mode, setup.arena)
	mode.game = self
	add_child(mode)
	for seat in setup.size():
		var fighter := Fighter.new()
		fighter.seat = seat
		fighter.is_bot = seat >= setup.people.size()
		fighter.team = mode.side_of(seat, setup)
		fighter.animal = setup.animal(seat)
		fighters.append(fighter)
		add_child(fighter)
		Cast.dress(fighter.skin, fighter.animal)
		fighter.skin.wear(setup.outfit(seat))
		if fighter.is_bot:
			bots.append(Bot.new(fighter, self, setup.level))
	# Paw Ball and Boss Bash bring their own things to play with, and the menu offers no toys for them.
	if setup.toys and Modes.has_toys(setup.mode):
		var drops := ToyDrops.new(self)
		add_child(drops)
		surprises = SkySurprises.new(self, drops)
		add_child(surprises)
	mode.begin_match()
	if not mode.returns:
		clouds = CloudClub.new(self)
		add_child(clouds)
	rematch()


func rematch() -> void:
	wins.resize(setup.size())
	wins.fill(0)
	worst_gap.resize(setup.size())
	worst_gap.fill(0)
	round_number = 0
	winner = null
	lost = false
	tally.reset(setup.size())
	_next_round()


## Throw the current round away and start the match over.
func restart() -> void:
	mode.end_round()
	arena.end_round()
	rematch()


## A person left: a bot carries on in their body, and the seat stays theirs on the scoreboard.
func hand_to_bot(seat: int) -> void:
	fighters[seat].is_bot = true
	drive_seat(seat, setup.level)


## Attach a driver mid-round. Films and benchmarks keep the seat's human camera.
## Register first, since the first driver initializes the shared map in begin_round.
func drive_seat(seat: int, level: int) -> void:
	var driver := Bot.new(fighters[seat], self, level)
	bots.append(driver)
	driver.begin_round()


func name_of(fighter: Fighter) -> String:
	return Roster.ANIMALS[fighter.animal].name


## Demos and performance runs can let a bot play in a numbered seat.
## Keep the badge and camera, but only one driver should write its input.
func bot_drives(fighter: Fighter) -> bool:
	if fighter.is_bot:
		return true
	for bot in bots:
		if bot.me == fighter:
			return true
	return false


func living() -> Array[Fighter]:
	if fallen.is_empty():
		return fighters.duplicate()
	var left: Array[Fighter] = []
	for fighter in fighters:
		if not fallen.has(fighter):
			left.append(fighter)
	return left


func people_left() -> int:
	var count := 0
	for fighter in fighters:
		if not fighter.is_bot and not fallen.has(fighter):
			count += 1
	return count


## Only bots are left, and no person is on the way back either.
func bots_alone() -> bool:
	if setup.people.is_empty() or people_left() > 0:
		return false
	for fighter: Fighter in waiting:
		if not fighter.is_bot:
			return false
	return true


func allies(a: Fighter, b: Fighter) -> bool:
	return a.team >= 0 and a.team == b.team


func is_over() -> bool:
	return phase == Phase.ROUND_OVER or phase == Phase.DONE


func top_wins() -> int:
	return wins.max() if not wins.is_empty() else 0


## Somebody takes the match with one more round.
func is_match_point() -> bool:
	return setup.wins > 1 and top_wins() >= setup.wins - 1


## Seats from first place to last. A fighter who lasted longer in the last round breaks ties.
func standings() -> Array[Fighter]:
	var order := fighters.duplicate()
	order.sort_custom(func(a: Fighter, b: Fighter) -> bool:
		if a == winner or b == winner:
			return a == winner
		if wins[a.seat] != wins[b.seat]:
			return wins[a.seat] > wins[b.seat]
		var out_a := fallen.find(a) if fallen.has(a) else 99
		var out_b := fallen.find(b) if fallen.has(b) else 99
		return out_a > out_b if out_a != out_b else a.seat < b.seat)
	return order


## Skip the rest of a round-over pause, or of a round only bots are still playing.
func hurry() -> void:
	if replay and (replay.is_wanted() or replay.is_on()):
		return
	if phase == Phase.ROUND_OVER and _timer < ROUND_OVER - 0.7:
		_timer = 0.0
	elif phase == Phase.INTRO:
		_timer = minf(_timer, 0.15)
		entrance.finish()
	elif can_skip_bots():
		_settle_bots()


func can_skip_bots() -> bool:
	return phase == Phase.FIGHT and not mode.returns and bots_alone() and _alone > 1.0


func _physics_process(delta: float) -> void:
	if replay and replay.is_on():
		return
	if arena:
		_tell_depth()
	match phase:
		Phase.INTRO:
			_hold_everyone()
			entrance.advance(delta)
			_timer -= delta
			if _timer <= 0.0:
				_count_from(3 if round_number == 1 else 1)
		Phase.COUNT:
			_hold_everyone()
			entrance.advance(delta)
			_timer -= delta
			if _timer <= 0.0:
				_beat -= 1
				if _beat > 0:
					_timer = BEAT
					counted.emit(_beat)
				else:
					_go()
		Phase.FIGHT:
			if mode.closing:
				_hold_everyone()
				mode.tick(delta)
				return
			tally.advance(delta, fighters, fallen)
			_drive(delta)
			_bring_back(delta)
			final_blow.watch(self, delta)
			mode.tick(delta)
			if not mode.closing:
				_run_clock(delta)
		Phase.ROUND_OVER, Phase.DONE:
			_drive(delta)
			if phase == Phase.ROUND_OVER:
				_timer -= delta
				if _timer <= 0.0 and not (replay and replay.begin()):
					if winner:
						_enter(Phase.DONE)
						finished.emit()
					elif setup.tour:
						_enter(Phase.IDLE)
						travel.emit()
					else:
						_next_round()


## On to another arena for the next round, scores and all. Called with the curtain down.
func move_to(place: int) -> void:
	setup.arena = place
	for fighter in fighters:
		# Nobody takes a pot, a ledge or the floor along.
		fighter.spawn(Vector3.UP * 60.0, 0.0)
	var kept := replay and replay.reel.preserve(arena)
	remove_child(arena)
	if not kept:
		arena.queue_free()
	arena = Cast.arena(setup)
	add_child(arena)
	move_child(arena, 0)
	_next_round(true)


func _next_round(fresh := false) -> void:
	round_number += 1
	_rounds += 1
	clock = mode.round_time
	sudden = false
	_alone = 0.0
	fallen.clear()
	waiting.clear()
	spared.clear()
	final_blow.reset()
	if tempo:
		tempo.clear()
	var spots := arena.spawn_points()
	for index in fighters.size():
		var fighter := fighters[index]
		var spot := spots[(index + round_number - 1) % spots.size()]
		fighter.spawn(spot.origin, atan2(spot.basis.z.x, spot.basis.z.z))
		Players.clear(fighter.intent)
	for bot in bots:
		bot.begin_round()
	arena.begin_round()
	mode.begin_round()
	# Last round's mist had risen above some of these places.
	_tell_depth()
	if players:
		players.settle()
	if round_number == 1 or fresh:
		_timer = INTRO if round_number == 1 else ARRIVAL
		entrance.start(_timer)
		_enter(Phase.INTRO)
	else:
		entrance.hop()
		_count_from(1)


## Mist, tides and lava rise, so how deep is out changes during a round.
func _tell_depth() -> void:
	for fighter in fighters:
		fighter.kill_height = arena.kill_height


func _count_from(number: int) -> void:
	_beat = number
	_timer = BEAT if number > 1 else ROUND_BEAT
	_enter(Phase.COUNT)
	counted.emit(number)


func _go() -> void:
	entrance.cancel()
	if players:
		players.settle()
	_enter(Phase.FIGHT)
	counted.emit(0)
	Bus.round_started.emit(round_number)
	# Somebody can be out before it began, and that was not counted yet.
	if not fallen.is_empty():
		_check_round.call_deferred()


func _enter(next: Phase) -> void:
	phase = next
	phase_changed.emit(next)


func _hold_everyone() -> void:
	for fighter in fighters:
		var emote := fighter.intent.emote
		Players.clear(fighter.intent)
		if not fighter.is_bot and players:
			# You can wave during the countdown, but not get a head start.
			players.fill(fighter.intent, fighter.seat, 0.0)
			emote = fighter.intent.emote
			Players.clear(fighter.intent)
			fighter.intent.emote = emote


## Which way "up" on the stick is for this one.
func yaw_of(fighter: Fighter) -> float:
	if eyes.has(fighter.seat):
		return eyes[fighter.seat].yaw
	return camera.global_rotation.y if camera else 0.0


func _drive(delta: float) -> void:
	for fighter in fighters:
		if fallen.has(fighter):
			Players.clear(fighter.intent)
		elif players and not bot_drives(fighter):
			players.fill(fighter.intent, fighter.seat, yaw_of(fighter))
	# Half the bots each tick: sixty looks a second is plenty, and their buttons stay down between.
	_turn = 1 - _turn
	for index in bots.size():
		if index % 2 == _turn and not fallen.has(bots[index].me):
			bots[index].think(delta * 2.0)
	if is_over():
		for fighter in living():
			_take_a_bow(fighter, yaw_of(fighter))


## Winners turn to the camera and dance, unless their player has other ideas.
func _take_a_bow(fighter: Fighter, yaw: float) -> void:
	var intent := fighter.intent
	if fighter.is_limp() or not fighter.is_bot and (intent.move or intent.jump or intent.punch or intent.kick or intent.headbutt or intent.grab or intent.guard or intent.emote):
		return
	Players.clear(intent)
	var way := Vector2(sin(yaw), cos(yaw))
	if absf(angle_difference(fighter.facing, yaw)) > 0.5 and arena.is_safe(fighter.global_position + Vector3(way.x, 0, way.y) * 0.8):
		intent.move = way * 0.35
	else:
		intent.emote = 2


func _on_hit(target: Fighter, _by: Fighter, _move: StringName, power: float, _point: Vector3, _direction: Vector3) -> void:
	final_blow.on_blow(target, power)


func _on_thrown(_fighter: Fighter, target: Node3D, power: float) -> void:
	if target is Fighter:
		final_blow.on_blow(target as Fighter, power)


func _on_knocked_out(target: Fighter, _by: Fighter, _seconds: float) -> void:
	if sudden:
		put_out(target)


## Out of the round where they are: they lie there for a moment, then leave with a puff.
func put_out(target: Fighter) -> void:
	if phase != Phase.FIGHT or fallen.has(target) or not fighters.has(target):
		return
	_count_out(target)
	var in_round := _rounds
	get_tree().create_timer(LAST_REST, false).timeout.connect(func() -> void:
		if in_round == _rounds and is_instance_valid(target):
			target.fall_out())


func _on_fell_out(fighter: Fighter, _by: Fighter) -> void:
	if not fighters.has(fighter):
		return
	if phase == Phase.FIGHT:
		mode.fell(fighter, _by)
	if phase == Phase.FIGHT and mode.comes_back(fighter):
		waiting[fighter] = mode.return_delay(fighter)
	elif gets_another_go(fighter):
		spared.append(fighter)
		waiting[fighter] = SPARED
	if not fallen.has(fighter):
		_count_out(fighter)
	retired.emit(fighter)


## Fell, rather than knocked out by the rules, and too early in the round for that to be fair?
func gets_another_go(fighter: Fighter) -> bool:
	return not mode.returns and phase == Phase.FIGHT and not sudden and not fallen.has(fighter) and not spared.has(fighter) and mode.round_time - clock < mode.too_soon


## On the way back into this round after falling too soon.
func is_let_off(fighter: Fighter) -> bool:
	return gets_another_go(fighter) or spared.has(fighter) and waiting.has(fighter)


func _count_out(fighter: Fighter) -> void:
	fallen.append(fighter)
	Players.clear(fighter.intent)
	if phase == Phase.FIGHT:
		_check_round.call_deferred()


func _check_round() -> void:
	# Not while somebody is on the way back.
	if phase == Phase.FIGHT and (mode.returns or waiting.is_empty()):
		mode.check_round()


## Animals that come back in this mode, dropped in from a little way up.
func _bring_back(delta: float) -> void:
	for fighter: Fighter in waiting.keys():
		waiting[fighter] -= delta
		if waiting[fighter] > 0.0:
			continue
		waiting.erase(fighter)
		fallen.erase(fighter)
		var spot := mode.return_spot(fighter)
		fighter.spawn(spot.origin + Vector3.UP * 1.6, atan2(spot.basis.z.x, spot.basis.z.z))
		fighter.kill_height = arena.kill_height
		fighter.safe = 1.2
		Players.clear(fighter.intent)
		for bot in bots:
			if bot.me == fighter:
				bot.back()
		returned.emit(fighter)
		if not mode.returns:
			_check_round.call_deferred()


## Best is null for a draw. On a side, anybody from that side will do.
func finish_round(best: Fighter) -> void:
	if phase != Phase.FIGHT:
		return
	waiting.clear()
	mode.end_round()
	if best:
		for fighter in fighters:
			if fighter == best or allies(fighter, best):
				wins[fighter.seat] += 1
		if wins[best.seat] >= setup.wins:
			winner = best
		for seat in wins.size():
			worst_gap[seat] = maxi(worst_gap[seat], top_wins() - wins[seat])
	arena.end_round()
	_timer = MATCH_OVER if winner else ROUND_OVER
	_enter(Phase.ROUND_OVER)
	if replay and replay.is_wanted():
		_timer = Replay.WAIT
	Bus.round_ended.emit(best)
	if winner:
		Bus.match_ended.emit(winner)


## Everybody played against the mode, and the mode won.
func lose_to_mode(best: Fighter) -> void:
	if phase != Phase.FIGHT:
		return
	waiting.clear()
	mode.end_round()
	lost = true
	winner = best
	arena.end_round()
	_timer = MATCH_OVER
	_enter(Phase.ROUND_OVER)
	# The score leader is a consolation mention. A draw also emits a null
	# winner, so ask for the team's reactions here while we know they lost.
	for fighter in living():
		fighter.motion.take_bow(false)
	Bus.round_ended.emit(null)


func _run_clock(delta: float) -> void:
	clock -= delta
	if clock <= 0.0 and not sudden:
		mode.time_up()
	if mode.returns or phase != Phase.FIGHT:
		return
	if bots_alone():
		_alone += delta
		if _alone > (BOTS_PELTED if clouds and clouds.is_busy() else BOTS_ONLY):
			_settle_bots()
	# Two bots that will not finish each other off.
	elif clock < -20.0:
		_settle_bots()


## Time is up: from now on a knock-out counts as a fall.
func start_sudden_death() -> void:
	sudden = true
	sudden_death.emit()


## Give the round to the bot who has done best so far.
func _settle_bots() -> void:
	if phase != Phase.FIGHT:
		return
	var left := living()
	left.sort_custom(func(a: Fighter, b: Fighter) -> bool:
		return a.stamina - (60.0 if a.is_limp() else 0.0) > b.stamina - (60.0 if b.is_limp() else 0.0))
	finish_round(left[0] if left else null)
