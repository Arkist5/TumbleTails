class_name Fighter
extends Node3D
## One animal: reads its Intent, moves the driver, asks Motion for a pose and has the body follow.
## Striking, being hit, grabbing and ledges live in their own files and share the state here.

## TUMBLING is limp without being knocked out: thrown, or blown over while immune.
enum State { ACTIVE, HELD, KNOCKED_OUT, RECOVERING, HANGING, OUT, TUMBLING, SNARED }

const JUMP := 1
const PUNCH := 2
const KICK := 4
const HEADBUTT := 8
const GRAB := 16
const GUARD := 32

const TURN := 12.5
## The browser game's head pulled the hips up a touch further than Tuning.JUMP alone.
const TAKEOFF := 0.235
const ROLL_TIME := 0.45
const EMOTES: Array[StringName] = [&"", &"wave", &"dance", &"laugh", &"sleep"]
const EMOTE_TIME: Array[float] = [0.0, 1.5, 2.6, 1.9, 4.0]

## Everyone in the scene, in the order they joined.
static var all: Array[Fighter] = []

var seat := 0
var team := -1
var is_bot := false
var animal := 0
var state := State.ACTIVE
var intent := Intent.new()
var stamina := 100.0
var facing := 0.0

## Below this height the animal is out of the round. The match sets it from the arena.
var kill_height := -12.0
var emote := 0
## Seconds left in which a knockout cannot happen again.
var grace := 0.0
## Seconds left of spawn protection: nothing can hit or grab.
var safe := 0.0
var last_hit_by: Fighter

var skin: AnimalSkin
var motion: Motion
var driver := FighterDriver.new()
var body := Ragdoll.new()
var strikes: Strikes
var hurt: Hurt
var grip: Grip
var ledge: Ledge
## The toy in the paw, and what other people's toys have done to this animal.
var hand: ToyHand

var held := 0
var tapped := 0
var flinch := 0.0
## Seconds left of moving freely after a shove, without the feet correcting it.
var glide := 0.0
var roll := 0.0
var turn := 0.0

var _was := 0
var _view: BodyView
var _feed: MotionFeed
var _pacer: Pacer
var _coyote := 0.0
var _buffer := 0.0
var _lift := 0.0
var _skid := 0.0
var _recharge := 0.0
var _emote_was := 0
var _emote_left := 0.0
var _air_used := false
var _tone_rate := 0.0
var _push := Vector3.ZERO
var _traction := 1.0
var _hit_age := 99.0


func _init() -> void:
	strikes = Strikes.new(self)
	hurt = Hurt.new(self)
	grip = Grip.new(self)
	ledge = Ledge.new(self)
	hand = ToyHand.new(self)


func _enter_tree() -> void:
	all.append(self)


func _exit_tree() -> void:
	state = State.OUT
	grip.let_go()
	if grip.holder:
		grip.holder.grip.let_go()
	all.erase(self)


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	skin = AnimalSkin.make(animal)
	add_child(skin)
	motion = Motion.new()
	add_child(motion)
	motion.setup(self, skin.skeleton)
	motion.stepped.connect(_on_stepped)
	_feed = MotionFeed.new(self)
	add_child(driver)
	add_child(body)
	body.build(skin.skeleton)
	body.set_limp(false)
	_view = BodyView.new(skin, body, seat)
	_pacer = Pacer.new(self, _feed)
	spawn(global_position, facing)


# --- shared surface ---

## Where the chest is right now, limp or not. Cameras, tags and bots aim here.
func center() -> Vector3:
	return body.bodies[Ragdoll.CHEST].global_position if is_node_ready() else global_position + Vector3.UP * 0.8


func velocity() -> Vector3:
	if in_control():
		return driver.flow + driver.ride
	return body.mean_velocity() if is_node_ready() else Vector3.ZERO


func is_grounded() -> bool:
	return driver.grounded and in_control()


func is_limp() -> bool:
	return state == State.KNOCKED_OUT or state == State.TUMBLING


## Launch from any source. Returns false if the hit was ignored or blocked.
func take_hit(by: Fighter, move: StringName, power: float, point: Vector3, direction: Vector3, ranged := false) -> bool:
	if hand.shields(by, power, point, direction):
		return false
	return hurt.take(by, move, power, point, direction, ranged)


## A steady push from wind, water, bells or floors, in metres per second squared.
func push(acceleration: Vector3) -> void:
	_push += hand.sheltered(acceleration)


## A slippery patch changes the next step's grip, never top speed or attack timing.
func slip(traction: float) -> void:
	_traction = clampf(traction, 0.0, _traction)


func spawn(at: Vector3, yaw: float) -> void:
	global_position = at
	facing = yaw
	if not is_node_ready():
		return
	grip.let_go()
	if grip.holder:
		grip.holder.grip.let_go()
	strikes.cancel()
	hand.reset()
	hurt.reset()
	ledge.drop()
	state = State.ACTIVE
	stamina = 100.0
	grace = 0.0
	flinch = 0.0
	glide = 0.0
	roll = 0.0
	turn = 0.0
	emote = 0
	last_hit_by = null
	_hit_age = 99.0
	_was = -1
	_push = Vector3.ZERO
	_traction = 1.0
	_tone_rate = 0.0
	visible = true
	skin.visible = true
	skin.fresh_face()
	motion.respawn()
	_feed.forget_spot()
	driver.set_solid(true)
	driver.place(at)
	body.set_limp(false)
	body.tone = 1.0
	_pacer.now()
	body.aim(_base(), _pacer.pose)
	body.teleport(Vector3.ZERO)


## The attack in progress, or an empty name, and how far into it we are. Motion and effects read these.
func attack() -> StringName:
	return strikes.move


func attack_time() -> float:
	return strikes.time


## 0 when not winding up a haymaker, 1 when it is full.
func charge() -> float:
	return clampf(strikes.windup / Tuning.HAYMAKER_FULL, 0.0, 1.0)


func is_guarding() -> bool:
	return strikes.guarding


## The Fighter or RigidBody3D in this animal's paws, or null.
func holding() -> Node3D:
	return grip.target()


## Who has hold of this animal, or null.
func held_by() -> Fighter:
	return grip.holder


## Leave the round. The match can also call this.
func fall_out() -> void:
	if state == State.OUT:
		return
	grip.let_go()
	if grip.holder:
		grip.holder.grip.let_go()
	strikes.cancel()
	ledge.drop()
	state = State.OUT
	driver.set_solid(false)
	body.set_limp(true)
	body.ghost()
	skin.visible = false
	for part in body.bodies:
		part.collision_mask = 0
		part.linear_velocity = Vector3.ZERO
		part.angular_velocity = Vector3.ZERO
		part.sleeping = true
	Bus.fell_out.emit(self, last_hit_by if _hit_age < 6.0 and is_instance_valid(last_hit_by) else null)


# --- used by the other fighter files ---

func in_control() -> bool:
	return state == State.ACTIVE or state == State.RECOVERING or (state == State.HANGING and not grip.clinging) or (state == State.HELD and not grip.lifted)


func forward() -> Vector3:
	return Vector3(sin(facing), 0, cos(facing))


## The animal's own left.
func left() -> Vector3:
	return Vector3(cos(facing), 0, -sin(facing))


func stick() -> Vector3:
	return hand.steer(Vector3(intent.move.x, 0, intent.move.y)).limit_length(1.0)


func is_held(button: int) -> bool:
	return held & button != 0


func is_tapped(button: int) -> bool:
	return tapped & button != 0


func spend(amount: float) -> void:
	stamina = maxf(0.0, stamina - amount / Tuning.TANK)
	_recharge = 0.62


func is_ally(other: Fighter) -> bool:
	return team >= 0 and other != null and other != self and other.team == team


func note_hit(by: Fighter) -> void:
	last_hit_by = by
	_hit_age = 0.0


## A carnival claw holds the whole body by the driver. Leave the skeleton
## under muscle control so the hands and feet can still struggle. The
## catcher guides the feet and calls regain() when its fingers open.
func snare() -> void:
	grip.let_go()
	strikes.cancel()
	driver.leave_ground()
	driver.set_solid(false)
	driver.flow = Vector3.ZERO
	driver.nudge = Vector3.ZERO
	driver.rise = 0.
	driver.landing = 0.
	_coyote = 0.
	_buffer = 0.
	glide = 0.
	roll = 0.
	emote = 0
	state = State.SNARED
	body.tone = .87
	safe = .2
	skin.set_mood(&"scared",.9)


## Hand the body back to the driver, muscle returning over some seconds.
func regain(seconds: float, flow: Vector3) -> void:
	state = State.ACTIVE
	_take_back(flow)
	body.tone = 0.35
	_tone_rate = 0.65 / maxf(seconds, 0.01)


func go_loose() -> void:
	driver.set_solid(false)
	driver.grounded = false
	driver.ground = null
	driver.flow = Vector3.ZERO
	driver.ride = Vector3.ZERO
	roll = 0.0
	emote = 0
	body.set_limp(true)


func _take_back(flow: Vector3) -> void:
	var hips := body.bodies[Ragdoll.HIPS].global_position
	var floor_hit := driver.look(hips + Vector3.UP * 0.15, hips + Vector3.DOWN * 0.75)
	driver.global_position = floor_hit.position if floor_hit else hips + Vector3.DOWN * 0.5
	driver.set_solid(true)
	driver.rise = 0.0
	driver.flow = flow
	driver.reset_physics_interpolation()
	body.set_limp(false)


## The get-up: the pose starts where the body lies and the muscle comes back into it.
func start_rising(face_down: bool, yaw: float) -> float:
	facing = yaw
	state = State.RECOVERING
	_take_back(Vector3.ZERO)
	_feed.show_lying()
	var seconds := maxf(0.2, motion.get_up(face_down))
	# The get-up starts from the pose the body already has, so it can be followed almost at once.
	body.tone = 0.3
	_tone_rate = 2.0
	return seconds


# --- the tick ---

func _physics_process(dt: float) -> void:
	if all[0] == self:
		Crowd.tick(dt)
	if state == State.OUT:
		return
	_read_buttons()
	_run_clocks(dt)
	hand.tick(dt)
	match state:
		State.ACTIVE:
			_control(dt)
		State.HELD:
			grip.struggle(dt)
		State.KNOCKED_OUT, State.TUMBLING:
			hurt.lie(dt)
		State.RECOVERING:
			hurt.rise(dt)
		State.HANGING:
			if grip.clinging:
				grip.dangle(dt)
			else:
				ledge.hang(dt)
	_apply_push(dt)
	_traction = 1.0
	if in_control() and state != State.HANGING:
		driver.advance(dt)
		facing += driver.spin
		_after_move()
	var at := driver.global_position
	if at != global_position:
		global_position = at
	_pacer.tick()
	_drive_body(dt)
	strikes.sweep(dt)
	if body.bodies[Ragdoll.HIPS].global_position.y < kill_height:
		fall_out()


func _process(_delta: float) -> void:
	if state != State.OUT:
		_view.draw(facing, motion.pose, body.tone if not body.limp else 0.0)
		hand.draw()


func _read_buttons() -> void:
	held = 0
	if intent.jump:
		held |= JUMP
	if intent.punch:
		held |= PUNCH
	if intent.kick:
		held |= KICK
	if intent.headbutt:
		held |= HEADBUTT
	if intent.grab:
		held |= GRAB
	if intent.guard:
		held |= GUARD
	tapped = held & ~_was
	_was = held


func _run_clocks(dt: float) -> void:
	if grace > 0.0:
		grace = maxf(0.0, grace - dt)
	if safe > 0.0:
		safe = maxf(0.0, safe - dt)
	if flinch > 0.0:
		flinch = maxf(0.0, flinch - dt)
	if glide > 0.0:
		glide = maxf(0.0, glide - dt)
	if roll > 0.0:
		roll = maxf(0.0, roll - dt)
	if _coyote > 0.0:
		_coyote = maxf(0.0, _coyote - dt)
	if _buffer > 0.0:
		_buffer = maxf(0.0, _buffer - dt)
	if _skid > 0.0:
		_skid = maxf(0.0, _skid - dt)
	_hit_age += dt
	if _recharge > 0.0:
		_recharge = maxf(0.0, _recharge - dt)
	elif stamina < 100.0:
		stamina = minf(100.0, stamina + 24.0 * dt)
	if body.tone < 1.0 and in_control():
		body.tone = minf(1.0, body.tone + _tone_rate * dt)
	strikes.run_clocks(dt)
	hurt.run_clocks(dt)
	grip.run_clocks(dt)
	if ledge.cooldown > 0.0:
		ledge.cooldown = maxf(0.0, ledge.cooldown - dt)


func _apply_push(dt: float) -> void:
	if _push == Vector3.ZERO:
		return
	if in_control():
		driver.flow += _push * dt
		if _push.y > Tuning.GRAVITY:
			driver.leave_ground()
	else:
		body.push(_push, dt)
	_push = Vector3.ZERO


func _control(dt: float) -> void:
	var move := stick()
	var amount := move.length()
	if is_tapped(JUMP):
		_buffer = Tuning.JUMP_BUFFER
	if driver.grounded:
		_coyote = Tuning.COYOTE
		_air_used = false
	elif ledge.seek(move):
		return
	_emotes(dt, amount)
	if is_tapped(GUARD) and _can_dodge(amount):
		_dodge(move)
	if amount > 0.05 and strikes.move == &"" and roll <= 0.0:
		turn_toward(atan2(move.x, move.z), dt * hand.agility())
	else:
		turn *= exp(-15.0 * dt)
	var running := intent.run and amount > 0.18 and stamina > 2.0 and not grip.is_busy()
	_jump(move, amount, running, dt)
	strikes.tick(dt, move, running)
	if state != State.ACTIVE:
		return
	if driver.grounded and running and strikes.move == &"" and not strikes.guarding:
		spend(11.0 * dt)
	_walk(move, amount, running, dt)


func turn_toward(yaw: float, dt: float) -> void:
	var rate := clampf(angle_difference(facing, yaw) * 12.0, -TURN, TURN)
	turn += (rate - turn) * (1.0 - exp(-19.0 * dt))
	facing = wrapf(facing + rate * dt, -PI, PI)


func _jump(move: Vector3, amount: float, running: bool, dt: float) -> void:
	if _buffer > 0.0 and _coyote > 0.0 and roll <= 0.0 and flinch <= 0.0:
		driver.leave_ground()
		driver.flow.y = Tuning.JUMP + TAKEOFF
		_lift = Tuning.JUMP_HOLD_TIME
		if amount > 0.05 and strikes.move == &"" and glide <= 0.0:
			var kick := (6.55 if running else 4.35) - move.dot(driver.flow) / amount
			driver.flow += move * clampf(kick, 0.0, 2.35)
		_coyote = 0.0
		_buffer = 0.0
		spend(6.0)
		Bus.jumped.emit(self)
	if _lift > 0.0:
		if is_held(JUMP) and driver.flow.y > 0.0 and not driver.grounded:
			driver.flow.y += Tuning.JUMP_HOLD * dt
			_lift -= dt
		else:
			_lift = 0.0


func _can_dodge(amount: float) -> bool:
	return not driver.grounded and not _air_used and amount > 0.35 and stamina >= 22.0 and strikes.move == &"" and roll <= 0.0 and flinch <= 0.0 and not grip.is_busy()


func _dodge(move: Vector3) -> void:
	_air_used = true
	facing = atan2(move.x, move.z)
	start_roll(7.8, minf(2.0, driver.flow.y + 0.75), 22.0)


func start_roll(speed: float, up: float, cost: float) -> void:
	roll = ROLL_TIME
	driver.leave_ground()
	driver.flow = forward() * speed + Vector3.UP * up
	_coyote = 0.0
	_buffer = 0.0
	spend(cost)
	motion.play(&"roll", 1)
	Bus.swung.emit(self, &"roll")


func _walk(move: Vector3, amount: float, running: bool, dt: float) -> void:
	var flow := driver.flow
	var speed := Tuning.RUN if running else Tuning.WALK
	if strikes.guarding or strikes.windup > 0.0:
		speed = Tuning.GUARD_WALK
	elif grip.is_busy():
		speed = (Tuning.CARRY_WALK + grip.swing * 1.45) * grip.burden()
	speed *= hand.pace()
	var rate := 0.0
	if roll > 0.0 or flinch > 0.0 or glide > 0.0:
		rate = 0.0
	elif strikes.move != &"":
		rate = strikes.steering()
		if strikes.is_spent():
			speed *= 0.35
	elif driver.grounded:
		var pace := Vector2(flow.x, flow.z).length()
		if pace > 5.6 and (amount < 0.2 or move.dot(flow) < -1.5) and _skid < 0.04:
			_skid = 0.26
		if _skid > 0.0:
			rate = Tuning.RATE_SKID
		elif running:
			rate = Tuning.RATE_RUN
		else:
			rate = Tuning.RATE_STOP if amount < 0.08 else Tuning.RATE_WALK
		rate *= minf(_traction, hand.floor_grip())
	elif amount < 0.08:
		rate = Tuning.RATE_AIR_IDLE
	else:
		rate = Tuning.RATE_AIR_TURN if move.dot(flow) < 0.0 else Tuning.RATE_AIR
	var close := 1.0 - exp(-rate * dt)
	driver.flow.x += (move.x * speed - flow.x) * close
	driver.flow.z += (move.z * speed - flow.z) * close


func _after_move() -> void:
	if driver.landing > 0.0:
		ledge.rest()
		if driver.landing > 1.5:
			Bus.landed.emit(self, driver.landing)
		if driver.landing > 9.0:
			body.slack[Ragdoll.HEAD] = maxf(body.slack[Ragdoll.HEAD], minf(0.7, driver.landing * 0.045))


func _emotes(dt: float, amount: float) -> void:
	var busy := strikes.move != &"" or grip.is_busy() or roll > 0.0 or flinch > 0.0 or not driver.grounded
	if emote:
		_emote_left -= dt
		if busy or _emote_left <= 0.0 or amount > 0.3 or held or intent.run:
			emote = 0
	var want := clampi(intent.emote, 0, 4)
	if want and want != _emote_was and not busy:
		emote = want
		_emote_left = EMOTE_TIME[want]
		motion.play(EMOTES[want], 1)
		Bus.emoted.emit(self, want)
	_emote_was = want


# --- body ---

func _base() -> Transform3D:
	var at := driver.global_position + Vector3.DOWN * driver.rise
	if roll <= 0.0:
		return Transform3D(Basis(Vector3.UP, facing), at)
	var hub := Vector3.UP * 0.55
	var over := Basis(Vector3.UP, facing) * Basis(Vector3.RIGHT, TAU * smoothstep(0.0, 1.0, 1.0 - roll / ROLL_TIME))
	return Transform3D(over, at + hub - over * hub)


func _drive_body(dt: float) -> void:
	if is_limp():
		body.loosen()
		return
	if not in_control() and state != State.SNARED:
		body.aim(body.own_base(_pacer.pose), _pacer.pose)
		body.drive(dt)
		return
	body.aim(_base(), _pacer.pose)
	strikes.bend()
	grip.bend()
	hand.bend()
	ledge.bend()
	body.drive(dt)


func _on_stepped(_foot: int, point: Vector3, running: bool) -> void:
	if is_grounded():
		Bus.stepped.emit(self, point, running)
