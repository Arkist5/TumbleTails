extends RefCounted
## Gamepad pilot for the filmed playthroughs. No ability to change match
## state, teleport, heal, move the camera or bypass the character controller.
## Choose a world direction, then turn it back into the player's stick axes.

const BUTTONS := {
	jump = JOY_BUTTON_Y, punch = JOY_BUTTON_X, kick = JOY_BUTTON_A, headbutt = JOY_BUTTON_B,
	guard = JOY_BUTTON_RIGHT_SHOULDER,
}
var kit: RefCounted
var game: Node
var trip: Node
var who: Node3D
var seat := 0
var style := ""
var now := 0.0
var aim := Vector3.INF
var path := ""
var prev := Vector2.ZERO
var next := Vector2.ZERO
var held := {}
var wants := {}
var lock := {}
var expires := {}
var stepped := Vector3.INF
var not_moved := 0.0
var jostles := 0


func start(tools: RefCounted, animal: Node3D, option: String) -> void:
	kit = tools
	game = kit.main.game
	trip = game.mode
	who = animal
	seat = animal.seat
	style = option
	step_in()


func step_in() -> void:
	pass


func decide() -> void:
	pass


func tick() -> void:
	next = Vector2.ZERO
	wants.clear()
	now = trip.elapsed
	if trip.active(who):
		if who.global_position.distance_to(stepped) > 0.46:
			not_moved = now
			stepped = who.global_position
		decide()
		if who.is_limp():
			tap("jump", 0.05, 0.21)
	commit()


func commit() -> void:
	var stick := next.limit_length().rotated(game.yaw_of(who))
	if stick.length() > 0:
		stick = stick.normalized() * (0.19 + 0.81 * stick.length())
	if stick.distance_squared_to(prev) > 0.00004 or stick == Vector2.ZERO and prev != Vector2.ZERO:
		kit.axis(JOY_AXIS_LEFT_X, stick.x, seat)
		kit.axis(JOY_AXIS_LEFT_Y, stick.y, seat)
		prev = stick
	for key: String in ["jump", "punch", "kick", "headbutt", "guard", "grab", "run"]:
		var on: bool = wants.has(key) or expires.get(key, 0.0) > now
		if held.get(key, false) != on:
			if key == "run" or key == "grab":
				kit.axis(JOY_AXIS_TRIGGER_LEFT if key == "run" else JOY_AXIS_TRIGGER_RIGHT, float(on), seat)
			else:
				kit.pad_state(BUTTONS[key], on, seat)
			held[key] = on


func stop() -> void:
	next = Vector2.ZERO
	wants.clear()
	expires.clear()
	commit()


func hold(key: String) -> void:
	wants[key] = true


func tap(key: String, duration := 0.084, pause := 0.47) -> bool:
	if lock.get(key, 0.0) > now:
		return false
	expires[key] = now + duration
	lock[key] = now + pause
	return true


func delta_to(spot: Vector3) -> Vector3:
	return (spot - who.global_position) * Vector3(1, 0, 1)


func distance(spot: Vector3) -> float:
	return delta_to(spot).length()


func head(spot: Vector3, slow := 0.0, dash := true, brake := 0.0) -> void:
	aim = spot
	var diff := delta_to(spot)
	var gap := diff.length()
	if gap < 0.03:
		return
	var effort := clampf(maxf(0.0, gap - brake) / maxf(0.001, slow), 0.23, 1.0)
	next = Vector2(diff.x, diff.z).normalized() * effort
	if dash and gap > slow + brake + 0.5 and who.stamina > 17:
		hold("run")


func spring() -> bool:
	return tap("jump", 0.23, 0.77)


func near_enemy(radius: float) -> Node3D:
	var close: Node3D
	for other: Node3D in trip.guards:
		if not trip.active(other) or other.is_limp() or other.safe > 0:
			continue
		var apart: float = who.center().distance_to(other.center())
		if apart < radius:
			close = other
			radius = apart
	return close


func swat(foe: Node3D) -> void:
	if who.forward().dot(delta_to(foe.center()).normalized()) >= 0.27 and distance(foe.center()) < 2.05:
		tap("punch", 0.071, 0.58)


func escape_stuck() -> void:
	if now - not_moved > 1.16 and who.is_grounded() and who.in_control() and next.length() > 0.25:
		if spring():
			jostles += 1
			not_moved = now - 0.38
		if jostles % 3 == 1:
			next = next.rotated(0.55)


func summary() -> Dictionary:
	return {seat = seat, jostles = jostles}


## Optional challenge pilots use the same counters as a player. Press
## guard on the lift, scramble up a lip and air-dodge toward the deck.
## Leave the original impatient pilots available for comparison.
func recover_toward(spot: Vector3) -> bool:
	if who.state == who.State.HELD:
		path = "escape"
		if who.grip.holder and who.grip.holder.grip.age >= .22:
			tap("guard",.11,.49)
		tap("kick",.078,.23)
		return true
	if who.state == who.State.HANGING:
		path = "climb"
		hold("grab")
		head(spot,.35,false)
		tap("jump",.071,.21)
		return true
	if who.is_limp():
		path = "wriggle"
		head(spot,.65,false)
		tap("punch",.082,.229)
		return true
	return false


func turn_in(spot: Vector3) -> void:
	path = "inland"
	head(spot,.53,false)
	if not who.is_grounded() and who.in_control():
		var speed: Vector3 = who.velocity()
		if speed.y <= .8 and delta_to(spot).normalized().dot(speed)<2.5:
			if who.global_position.y > -.24:
				tap("guard",.13,.44)
			else:
				hold("grab")


func counter(foe: Node3D) -> bool:
	if not foe or not who.is_grounded() or not who.in_control() or who.attack():
		return false
	var to := delta_to(foe.global_position)
	if to.length() > 2.52 or who.forward().dot(to.normalized()) < .31:
		return false
	if not foe.attack() and foe.charge() < .15:
		return false
	if foe.forward().dot(to.normalized()) > -.36 or foe.attack_time() > .218:
		return false
	path = "parry"
	head(foe.global_position,3.1,false,2.04)
	hold("guard")
	return true
