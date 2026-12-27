extends SceneTree
## A pin coming out of hit-stop can get a full physics tick's worth of
## contact at the old tiny time step. Verify the size of adjacent steps
## at normal play speed, across the pause menu and after a short hit.

var kit: RefCounted
var main: Node
var previous := 1.0
var peak := 0.0
var trough := 1.0
var count := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	kit = load("res://tests/front_kit.gd").new(self, "impact_pause")
	await kit.open_game()
	main = kit.main
	if not await kit.fight([2,3], [4,5], {mode=&"adventure",arena=1,level=1,teams=true,toys=false,wins=1}):
		kit.check(false,"arrive before the first impact")
		await kit.finish()
		return
	main.game.bots.clear()
	Settings.values.hitstop = false
	var tempo: Node = main.tempo
	tempo.hit_stop(.07)
	await kit.frames(3)
	kit.check(is_equal_approx(Engine.time_scale, 1.0) and tempo._freeze == 0.0, "honour hit pause off")
	Settings.values.hitstop = true
	physics_frame.connect(_sample)
	tempo.hit_stop(.085)
	await kit.frames(2)
	kit.check(Engine.time_scale < .16, "a heavy blow has weight")
	main.pause(main.players.seats[0])
	var remaining: float = tempo._freeze
	await kit.frames(19)
	kit.check(paused and kit.page()=="pause" and Engine.time_scale==1., "menus have a full clock")
	kit.check(tempo._freeze==remaining and remaining>0., "pause preserves the remaining contact")
	main.resume()
	kit.check(not paused and Engine.time_scale<.18,"return at the simulation rate")
	await kit.frames(1)
	kit.check(tempo._rest > .28 and tempo._freeze > 0., "first frame uses the real menu delta")
	await kit.frames(9)
	kit.check(Engine.time_scale==1. and not tempo._releasing,"back to full speed")
	tempo.hit_stop(.08)
	await kit.frames(2)
	kit.check(Engine.time_scale==1., "a second impact within the cooldown does not freeze")
	await kit.frames(18)
	tempo.hit_stop(.04)
	await kit.frames(1)
	kit.check(Engine.time_scale<.24, "short contact is still distinct")
	await kit.frames(6)
	physics_frame.disconnect(_sample)
	print("STEP peak ", peak, " low ",trough," samples ",count)
	kit.check(peak <= tempo.STEP_UP + .002 and trough <= .05 and count > 55, "no explosive return to full speed")
	kit.check(Engine.time_scale==1.0, "clock restored on release")
	await kit.finish()


func _sample() -> void:
	if paused:
		return
	count += 1
	var current := Engine.time_scale
	peak = maxf(peak, current / previous)
	trough = minf(trough, current)
	previous = current
