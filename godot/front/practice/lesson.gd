extends Node
## A lesson is a small arrangement of two real fighters. The events that
## count here are also heard in matches. Merely pressing a button never
## earns a patch. In free play the second station can take a human partner.

signal passed
signal try_again(note: String)
signal out_of_bounds

enum Kind { COMBO, CHARGE, DROP, THROW, BREAK, PARRY, FREE }

const LIST := [
	{title="One-two", gap=1.06, buttons=[&"punch",&"punch"],
		line="Tap punch twice. Land the second hit.", done="Both paws!"},
	{title="Haymaker", gap=1.986, buttons=[&"punch"],
		line="Hold punch. Let go when your paw sparkles.", done="Fully charged!"},
	{title="Dropkick", gap=3.482, buttons=[&"run",&"kick"],
		line="Run towards Mochi and kick at a sprint.", done="Flying kick!"},
	{title="Overhead throw", gap=1.13, buttons=[&"grab",&"punch"],
		line="Hold grab. Punch when Mochi is overhead.", done="Off you go!"},
	{title="Break free", gap=1.162, buttons=[&"guard"],
		line="Let Mochi grab you. Tap block as you lift off.", done="Great escape!"},
	{title="Perfect block", gap=2.327, buttons=[&"guard"],
		line="Stand still. Tap block just before the hit.", done="Perfect parry!"},
	{title="Free sparring", gap=2.54, buttons=[],
		line="Try any move. A second player can join in.", done=""},
]

var you: Fighter
var pal: Fighter
var controls: Players
var kind := Kind.COMBO
var playing := false
var elapsed := .0
var _charge := .0
var _charged := false
var _first_hit := false
var _raised := false
var _latched := false
var _out := false
var _attempted := .0
var _lift_started := false
var _early := false
var _reset_at := .0
var _gave_notice := false


func _init(pair: Array[Fighter], players: Players) -> void:
	you = pair[0]
	pal = pair[1]
	controls = players
	process_physics_priority = -50


func _ready() -> void:
	Bus.hit.connect(_hit)
	Bus.thrown.connect(_throw)
	Bus.blocked.connect(_block)
	Bus.charging.connect(_spark)
	Bus.swung.connect(_swing)
	you.grip.countered.connect(_counter)


func stop() -> void:
	playing = false
	Players.clear(you.intent)
	Players.clear(pal.intent)


func prepare(number: int) -> void:
	stop()
	kind = number as Kind
	elapsed = .0
	_charge = .0
	_charged = false
	_raised = false
	_latched = false
	_lift_started = false
	_early = false
	_first_hit = false
	_out = false
	_attempted = .0
	_reset_at = .0
	_gave_notice = false


func _physics_process(dt: float) -> void:
	if not playing:
		return
	elapsed += dt
	if you.state == Fighter.State.OUT or pal.state == Fighter.State.OUT:
		if not _out:
			_out = true
			out_of_bounds.emit()
		return
	controls.fill(you.intent,0,.0)
	if kind == Kind.FREE and not pal.is_bot:
		controls.fill(pal.intent,1,.0)
		return
	Players.clear(pal.intent)
	match kind:
		Kind.BREAK:
			pal.intent.grab = elapsed >= .834 and elapsed < 2.432
			if you.held_by() == pal:
				_lift_started = true
				if pal.grip.age < Grip.BREAK_FROM and you.intent.guard:
					_early = true
				if pal.grip.age > Grip.BREAK_UNTIL + .218:
					_retry("Wait for the lift, then tap block." if _early else "Tap block a little earlier.")
			elif elapsed > 1.792:
				_retry("Stay close and let Mochi grab you.")
		Kind.PARRY:
			# The actual windup and charge signal set the instant of release.
			if elapsed >= .47:
				if _charge > .0:
					_charge += dt
				pal.intent.punch = _charge < .113 and elapsed < 2.4
			if elapsed > 2.86:
				_retry("Stay in front of the punch.")
		Kind.THROW:
			if you.holding()==pal:
				_latched = true
				_raised = you.grip.is_overhead()
			elif _latched:
				# An actual throw emits Bus.thrown during the previous tick.
				# Dropping the grab at the same time as punching does not.
				_retry("Keep holding grab as you punch.")
			if you.intent.punch and not _raised and _attempted == .0:
				_attempted = elapsed+.38
		Kind.CHARGE:
			if _attempted > .0 and you.intent.punch:
				_attempted = elapsed+.57
	# A miss with this much separation can be tried again without a
	# long chase. A clean block also comes with a specific timing note.
	if kind != Kind.FREE:
		if elapsed>1. and (you.is_limp() or pal.is_limp()) and elapsed >= _reset_at and _reset_at > .0:
			_retry("Back to your corners!")
		elif _attempted > .0 and elapsed >= _attempted and elapsed >= _reset_at:
			if kind == Kind.COMBO:
				_retry("Tap twice quickly, before the first paw comes back.")
			elif kind == Kind.CHARGE:
				_retry("Hold through the first jab.")
			elif kind == Kind.THROW:
				_retry("Grab first. Wait for both paws to lift.")
			elif kind == Kind.DROP:
				_retry("Run first. Keep moving as you kick." if _early else "Kick before you run into Mochi.")
		elif you.center().distance_to(pal.center()) > 5.8 and not you.holding():
			_retry("Back to your corners!")


func _swing(who: Fighter, move: StringName) -> void:
	if not playing or who != you:
		return
	if move == &"punch":
		if not who.strikes.combo:
			_first_hit = false
			_charged = false
		if kind == Kind.COMBO or kind == Kind.CHARGE:
			_attempted = elapsed+.743
	if move == &"haymaker" and kind == Kind.CHARGE:
		_attempted = elapsed+.95
	if move in [&"kick",&"dropkick"] and kind == Kind.DROP:
		_early = move == &"kick"
		_attempted = elapsed+.95


func _spark(who: Fighter, full: bool) -> void:
	if not playing:
		return
	if who == you:
		_charged = full
	elif who == pal and full:
		_charge = .0001


func _hit(target: Fighter, by: Fighter, move: StringName, _power: float, _where: Vector3, _way: Vector3) -> void:
	if not playing or kind == Kind.FREE:
		return
	if target == you and by == pal and kind == Kind.PARRY:
		_retry("Tap just before the glove lands.")
	elif target == pal and by == you:
		_reset_at = elapsed + 1.036
		if kind == Kind.COMBO and move == &"punch":
			if by.strikes.combo and _first_hit:
				_pass()
			else:
				_first_hit = true
		elif kind == Kind.CHARGE and move == &"haymaker":
			if _charged:
				_pass()
			else:
				_retry("Wait for the sparkle.")
		elif kind == Kind.DROP and move == &"dropkick":
			_pass()


func _throw(who: Fighter, target: Node3D, _power: float) -> void:
	if not playing or who != you or target != pal or kind != Kind.THROW:
		return
	if _raised:
		_pass()
	else:
		_retry("A little longer. Lift with both paws.")


func _block(target: Fighter, by: Fighter, _power: float, _point: Vector3, perfect: bool) -> void:
	if playing and kind==Kind.PARRY and target==you and by==pal:
		if perfect:
			_pass()
		else:
			_retry("Solid block! Tap a little later to parry.")


func _counter() -> void:
	if playing and kind==Kind.BREAK:
		_pass()


func _pass() -> void:
	stop()
	passed.emit()


func _retry(note: String) -> void:
	if not _gave_notice:
		_gave_notice = true
		stop()
		try_again.emit(note)


func cue() -> String:
	match kind:
		Kind.COMBO:
			if _first_hit and you.attack()==&"punch" and not you.strikes.combo: return "Other paw!"
		Kind.CHARGE:
			if you.charge() >= 1.: return "Release!"
		Kind.DROP:
			if you.intent.run and you.intent.move.x>.3 and not you.attack() and you.center().distance_to(pal.center())<3.35: return "Kick!"
		Kind.THROW:
			if _raised: return "Throw!"
			if you.holding()==pal: return "Lift…"
		Kind.BREAK:
			if you.grip.can_break(): return "Block!"
			if _lift_started: return "Lift…"
		Kind.PARRY:
			if _charge > .0 and _charge < .29: return "Block!"
			if pal.charge()>.0: return "Get ready…"
	return ""
