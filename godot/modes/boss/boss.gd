class_name Boss
extends Node3D
## Grumblegear thinks: whom he is after, what he does next and what hurts him. BossRig is his body
## and every single thing he can do is a BossAct.

## Something worth a few big letters over a spot.
signal shout(text: String, at: Vector3, colour: Color)
## Something he says. The words also float by his head.
signal spoke(words: String)
signal ouch(by: Fighter, amount: float)
signal phase_over(phase: int)
## Somebody bonked his nose at the very end, and the whole show after that is over.
signal nosed(by: Fighter)
signal beaten(by: Fighter)

const HOME := Vector3(0, 0, -4.2)
const PACE: Array[float] = [0.84, 1.0, 1.2]
## No warning is ever shorter than this, whatever the setting.
const LEAST_TELL := 0.9
## Gentle blows topple nobody at once.
const FORCE: Array[float] = [0.82, 1.0, 1.08]
## A friend's blow counts this much of a person's.
const FRIEND := 0.4
## Two people within this many seconds of each other is a team bonk.
const TOGETHER := 1.1
## His round foot. Nobody walks here.
const FOOT := 1.75
const LINES := {
	hello = "Who's been touching MY toys?", laugh = "Hoo hoo hoo!", slow = "Too slow!", oi = "Oi! That tickles!",
	button = "Not my button!", stuck = "Hnnngh! Let go!", mice = "Get them, my little ones!", mad = "Now you've wound me up!",
	spring = "My tusk! That does it!", dizzy = "Ooh... pretty stars...", low = "Must... not... run... down...",
	awake = "Fooled you! Hoo hoo!", nose = "Not... the... NOSE!", again = "Again! Again!", won = "All mine! Hoo hoo hoo!",
}
const GOLD := Color("ffd23a")

var arena: BossArena
var map: BossMap
var look: BossLook
var rig := BossRig.new()
var game: Match
var skill := 1
var pace := 1.0
var phase := 1
var full := 85.0
var hp := 85.0
var act: BossAct
## The fight is on. Otherwise he only finishes what he is doing.
var awake := false
var done := false
var angry_at: Fighter
var openings := 0
var mice_hits := 0
## What each fighter has taken off him.
var dealt: Dictionary[Fighter, float] = {}

var _plan: Array[StringName] = []
var _rest := true
var _speed := Vector3.ZERO
var _last: Fighter
var _again := 0
var _angry := 0.0
var _hands: Dictionary[Fighter, float] = {}
var _teamed := false
var _rings: Array[Dictionary] = []
var _time := 0.0
var _glow_was := {}
var _said := -9.0


func setup(in_arena: BossArena) -> void:
	arena = in_arena
	map = arena.map
	look = arena.look
	name = "Boss"
	add_child(rig)
	for part: BossPart in [rig.body_part, rig.key_part, rig.head_part, rig.glove_parts[0], rig.glove_parts[1]]:
		part.bonked.connect(_on_bonked)
	for mouse in arena.mice:
		add_child(mouse)
		var art: Array = mouse.get_meta(&"art")
		mouse.setup(self, art[0], art[1], art[2])


## How hard he is, for this many people and friends.
func prepare(in_game: Match, how: int, people: int, friends: int) -> void:
	game = in_game
	skill = how
	pace = PACE[skill]
	full = (115.0 + 44.0 * (people - 1) + 12.0 * friends) * [0.9, 1.0, 1.0][skill]
	hp = full


func reset() -> void:
	_said = -9.0
	if act:
		act.stop()
	act = null
	phase = 1
	hp = full
	awake = false
	done = false
	angry_at = null
	openings = 0
	mice_hits = 0
	dealt.clear()
	_hands.clear()
	_plan.clear()
	_rings.clear()
	_rest = false
	_last = null
	_again = 0
	_speed = Vector3.ZERO
	rig.visible = true
	rig.stand(HOME, 0.0)
	_loosen()


## Heard, and felt in the camera when it is big. The dust is drawn where it happens.
func moment(id: StringName, at: Vector3, power: float) -> void:
	Bus.mode_moment.emit(id, at, clampf(0.35 + 0.65 * power, 0.0, 1.0))
	if power >= 0.3 and game and game.camera is FightCamera:
		(game.camera as FightCamera).jolt(power * 0.4)


## One of his LINES. He does not talk over himself unless it is important.
func say(line: String, important := false) -> void:
	if _time - _said < 3.2 and not important:
		return
	_said = _time
	Bus.mode_moment.emit(StringName("boss_v_" + line), rig.head_middle(), 0.9)
	spoke.emit(LINES[line])


func enter() -> void:
	begin(BossEnter.new())


func begin(next: BossAct) -> void:
	if act:
		act.stop()
	_loosen()
	act = next
	act.boss = self
	act.rig = rig
	act.look = look
	act.begin()


## Hands empty and harmless, head on his shoulders.
func _loosen() -> void:
	for i in 2:
		rig.rest_hand(i)
		rig.glove_parts[i].set_solid(false)
	rig.head_part.set_solid(false)
	rig.body_part.set_solid(true)
	rig.key_part.set_solid(true)
	rig.head_hold = false
	rig.head_out.goal = Vector3.ZERO
	rig.lean.goal = Vector3.ZERO
	rig.squash.goal = 0.0
	rig.twirl = wrapf(rig.twirl, -PI, PI)
	rig.whirl = 2.5
	rig.key_speed = 1.2 + phase * 0.5
	rig.mood = [&"calm", &"cross", &"furious"][phase - 1]


func advance(delta: float) -> void:
	_time += delta
	_angry -= delta
	if act:
		var old := act
		if old.run(delta) and act == old:
			act = null
			old.stop()
			_loosen()
	elif awake and not done:
		_next()
	_run_rings(delta)
	_light_up()
	rig.advance(delta)


func _next() -> void:
	_rest = not _rest
	if _rest:
		begin(BossRoam.new())
		return
	if _plan.is_empty():
		match phase:
			1: _plan.assign([&"slam", &"sweep", &"slam", &"slam", &"sweep"] if openings == 0 else [&"slam", &"sweep"])
			2: _plan.assign([&"charge", &"mice", &"charge", &"slam"])
			3: _plan.assign([&"lunge", &"mice", &"slam", &"lunge", &"charge", &"lunge", &"sweep"])
	begin(make(_plan.pop_front()))


func make(which: StringName) -> BossAct:
	match which:
		&"sweep": return BossSweep.new()
		&"charge": return BossCharge.new()
		&"mice": return BossMice.new()
		&"lunge": return BossLunge.new()
	return BossSlam.new()


## Seconds of warning for something that takes this long on Normal.
func tell(normal: float) -> float:
	return maxf(LEAST_TELL, normal * [1.3, 1.0, 0.88][skill])


## The last bit of a warning, in which he has made up his mind and the mark stands still.
func lock() -> float:
	return [0.66, 0.52, 0.44][skill]


# ---- Whom he is after -------------------------------------------------------------------

func crowd() -> Array[Fighter]:
	return game.living() if game else Fighter.all


func can_be_hit(fighter: Fighter) -> bool:
	return fighter.state != Fighter.State.OUT and fighter.state != Fighter.State.KNOCKED_OUT and fighter.state != Fighter.State.RECOVERING and fighter.safe <= 0.0 and fighter.global_position.y > -1.0


func pick_target() -> Fighter:
	var list: Array[Fighter] = crowd().filter(can_be_hit)
	if list.size() > 1 and _again >= 2:
		list.erase(_last)
	if list.is_empty():
		return null
	var weights: Array[float] = []
	var sum := 0.0
	for fighter in list:
		var weight := 1.0 if fighter.is_bot else 3.0
		if fighter == angry_at and _angry > 0.0:
			weight += 3.0
		weights.append(weight)
		sum += weight
	var draw := randf() * sum
	var out := list[-1]
	for i in list.size():
		draw -= weights[i]
		if draw <= 0.0:
			out = list[i]
			break
	_again = _again + 1 if out == _last else 1
	_last = out
	return out


func nearest_target(to: Vector3) -> Fighter:
	var best: Fighter
	var least := INF
	for fighter in crowd():
		if can_be_hit(fighter):
			# Mice like people better too.
			var far := fighter.global_position.distance_to(to) + (4.0 if fighter.is_bot else 0.0)
			if far < least:
				least = far
				best = fighter
	return best


func floor_at(at: Vector3) -> float:
	var high := map.floor_height(at + Vector3.UP * 0.3)
	return high if high > -10.0 else 0.0


# ---- Hitting people ---------------------------------------------------------------------

## Hit somebody. A roll goes through it, a block takes it, a perfect block turns it against him.
## Says whether it landed at all.
func smack(fighter: Fighter, power: float, from: Vector3, way: Vector3, heavy := true) -> bool:
	if not can_be_hit(fighter) or fighter.roll > 0.05 or not awake:
		return false
	way = Vector3(way.x, 0, way.z).normalized() if Vector2(way.x, way.z).length() > 0.01 else -fighter.forward()
	if fighter.is_guarding() and fighter.driver.grounded:
		var gap := from - fighter.center()
		gap.y = 0.0
		if gap.length() < 0.9 or gap.dot(fighter.forward()) > 0.25 * gap.length():
			if fighter.strikes.perfect:
				fighter.strikes.perfect = false
				fighter.spend(6.0)
				Bus.blocked.emit(fighter, null, power, from, true)
				if heavy and act:
					act.parried(fighter)
				return true
			fighter.spend(power * 2.2)
			if fighter.stamina > 0.0:
				fighter.driver.flow += way * power * 0.45
				Bus.blocked.emit(fighter, null, power, from, false)
				return true
	return fighter.take_hit(null, &"prop", power * FORCE[skill], from, (way + Vector3.UP * 0.12).normalized())


## A shock running out along the floor. Be in the air when it passes.
func ring(at: Vector3, radius: float, seconds: float, power: float) -> void:
	look.wave(at, radius, seconds)
	_rings.append({at = at, radius = radius, life = seconds, age = 0.0, power = power, met = []})


func rings() -> Array[Dictionary]:
	return _rings


func _run_rings(delta: float) -> void:
	for wave: Dictionary in _rings.duplicate():
		wave.age += delta
		var reach: float = wave.radius * wave.age / wave.life
		if wave.age >= wave.life:
			_rings.erase(wave)
			continue
		for fighter in crowd():
			var gap: Vector3 = fighter.global_position - wave.at
			var high := gap.y
			gap.y = 0.0
			if absf(gap.length() - reach) < 0.4 and not wave.met.has(fighter):
				wave.met.append(fighter)
				if absf(high) < 0.3 and fighter.is_grounded():
					smack(fighter, wave.power, wave.at, gap, false)


## Shove everybody close by out of the way. It hurts nobody.
func shoo(from: Vector3, reach: float, speed: float) -> void:
	for fighter in crowd():
		var gap := fighter.global_position - from
		gap.y = 0.0
		if gap.length() < reach and fighter.global_position.y < from.y + 3.0 and can_be_hit(fighter) and not fighter.is_limp():
			fighter.driver.leave_ground()
			var way := gap.normalized() if gap.length() > 0.05 else Vector3.BACK
			fighter.driver.flow = way * speed + Vector3.UP * 3.0


# ---- Being hit --------------------------------------------------------------------------

func _on_bonked(part: BossPart, by: Fighter, move: StringName, power: float, point: Vector3, way: Vector3) -> void:
	var toy := move == &"throw" or move == &"mouse"
	if not awake or done:
		look.clink(point)
		rig.flinch(way, 0.1)
		return
	if by:
		angry_at = by
		_angry = 6.0
	if act and act.struck(part, by, move, power, point, way):
		return
	var amount := 0.0
	var soft := act != null and act.weak.has(part.id)
	if toy:
		mice_hits += int(move == &"mouse")
		amount = 13.0 if move == &"mouse" else 4.5
	elif soft:
		amount = power
	if amount <= 0.0 or act and act.tough:
		look.clink(point)
		rig.flinch(way, 0.14)
		moment(&"boss_clink", point, 0.12)
		if by and randf() < 0.3:
			rig.look_at_point = by.center()
			rig.pull_face(&"smug", 0.6)
			if randf() < 0.4:
				say("oi")
		return
	hurt(by, amount, point, way, soft and not toy)
	if move == &"mouse" and act and hp > 0.0:
		act.stung()


func hurt(by: Fighter, amount: float, point: Vector3, way: Vector3, soft := true) -> void:
	if by and by.is_bot:
		amount *= FRIEND
	if soft:
		amount = minf(amount, maxf(0.4, act.budget))
		act.budget -= amount
		if by and not by.is_bot:
			_note_hands(by, point)
	# Friends never land the blow that ends a phase, as long as there is anybody else to do it.
	if by == null or by.is_bot:
		amount = minf(amount, maxf(0.0, hp - 1.0))
	hp = maxf(0.0, hp - amount)
	if by:
		dealt[by] = dealt.get(by, 0.0) + amount
	var much := clampf(amount / 9.0, 0.35, 1.4)
	rig.flinch(way, much)
	rig.pull_face(&"hurt", 0.35)
	look.bonk(point, way, much)
	moment(&"boss_hurt", point, clampf(0.25 + much * 0.3, 0.0, 0.7))
	if game and game.tempo:
		game.tempo.hit_stop(0.035 + 0.03 * much)
	ouch.emit(by, amount)
	if hp <= 0.0:
		_phase_done()


func _note_hands(by: Fighter, point: Vector3) -> void:
	for other: Fighter in _hands:
		if other != by and _time - _hands[other] < TOGETHER and not _teamed:
			_teamed = true
			act.budget += 7.0
			hp = maxf(1.0, hp - 7.0)
			shout.emit("Team bonk!", point + Vector3.UP * 1.4, GOLD)
			look.burst(point, 1.6)
			moment(&"boss_team", point, 0.6)
	_hands[by] = _time


## An act has just shown a soft spot.
func opened() -> void:
	openings += 1
	_teamed = false
	_hands.clear()


func _phase_done() -> void:
	if phase < 3:
		phase_over.emit(phase)
		begin(BossShift.new())
	else:
		begin(BossSlump.new())


func recover(share: float) -> void:
	hp = full * share
	_rest = true


## A perfect block, or a wind-up mouse in the face: his own fault.
func stagger(seconds: float) -> void:
	var next := BossDizzy.new()
	next.seconds = seconds
	begin(next)


func _light_up() -> void:
	for id: StringName in [&"key", &"nose", &"glove_0", &"glove_1"]:
		var on := act != null and not act.tough and act.weak.has(&"head" if id == &"nose" else id) and (act.budget > 0.0 or id == &"nose")
		var amount := 0.75 + 0.45 * sin(_time * 11.0) if on else 0.0
		if _glow_was.get(id, -1.0) != amount:
			_glow_was[id] = amount
			rig.glow(id, amount)


# ---- Getting about ----------------------------------------------------------------------

## Slide on his spinning foot, with weight: he needs a moment to get going and to stop.
func glide(to: Vector3, speed: float, delta: float) -> void:
	var gap := to - rig.position
	gap.y = 0.0
	var want := gap.limit_length(1.0) * speed if gap.length() > 0.05 else Vector3.ZERO
	_speed = _speed.lerp(want, 1.0 - exp(-4.0 * delta))
	rig.position += _speed * delta
	rig.position.y = 0.0
	rig.whirl = 2.5 + _speed.length() * 2.0


func halt() -> void:
	_speed = Vector3.ZERO


## Where he likes to stand: his back to his toybox, across from whoever he watches.
func post(target: Fighter) -> Vector3:
	var x := clampf(target.global_position.x * 0.45, -2.6, 2.6) if target else 0.0
	return Vector3(x, 0, HOME.z)


# ---- For friends ------------------------------------------------------------------------

func threatens(at: Vector3, ahead := 0.0) -> bool:
	if done or not awake:
		return false
	var gap := Vector2(at.x - rig.position.x, at.z - rig.position.z)
	if gap.length() < FOOT:
		return true
	return act != null and act.threatens(at, ahead)


## Walk around him, not into him.
func round_him(from: Vector3, step: Vector3) -> Vector3:
	var a := Vector2(from.x, from.z)
	var b := Vector2(step.x, step.z)
	var me := Vector2(rig.position.x, rig.position.z)
	var near := Geometry2D.get_closest_point_to_segment(me, a, b)
	if near.distance_to(me) > FOOT + 0.45 or near.is_equal_approx(a) or b.distance_to(me) < FOOT:
		return step
	var side := (near - me).normalized() if near.distance_to(me) > 0.05 else (b - a).orthogonal().normalized()
	# Behind him is the toybox, with no way through.
	if me.y < -3.0 and side.y < 0.0:
		side = Vector2(signf(a.x - me.x) if absf(a.x - me.x) > 0.1 else 1.0, 0.8).normalized()
	var by := me + side * (FOOT + 1.1)
	return Vector3(by.x, step.y, by.y)
