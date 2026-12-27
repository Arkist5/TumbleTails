extends SceneTree
## Slow down the king's fastest combinations and watch for popping
## poses. The attack that a player has to avoid must match the glove.

const RATE := 120.
var kit: RefCounted
var king: Node3D
var score: Script
var delta := {}
var peaks := {}
var peak_gap := .0
var peak_floor := .0
var peak_heart := .0
var name_of := ""
var tick := 0
var sampled := 0
var last := {}


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	kit = load("res://tests/front_kit.gd").new(self,"royal_dance")
	score = load("res://adventure/throne/royal_move.gd")
	king = load("res://adventure/throne/bobbin.gd").new()
	root.add_child(king)
	king.build()
	for n in 6:
		_cycle(int(n/2),n%2==1,1. if (n*3)%5<3 else -1.)
	for key in peaks:
		print("   ",key," worst ", "%.4f"%peaks[key]," on ",delta[key])
	kit.check(peak_gap<.012,"largest swept gap under a glove %.4f m"%peak_gap)
	kit.check(peak_floor<.24,"lowest reach below the deck %.4f m"%peak_floor)
	kit.check(peak_heart<.114,"the dazed king keeps his heart in the lane, %.4f m at worst"%peak_heart)
	kit.check(peaks.paw<.94 and peaks.ear<.64 and peaks.head<.26,"no jumping limbs or head in %d poses"%sampled)
	kit.check(peaks.brow<.087 and peaks.tail<.26,"eyebrows and tail stay sewn")
	king.queue_free()
	await kit.frames(3)
	await kit.finish()


func _cycle(act: int, hard: bool, side: float) -> void:
	var time := 2.76
	var yaw := .0
	last.clear()
	for i in [0,1,1,1,3,2,2,4,5,6,5,7,5,8]:
		var target := yaw
		var range_: float = [14.47,8.46,2.841][act]
		if i in [1,2,3,4,5]:
			target += PI*.953*side
		if i==1 and side < .0:
			range_ = 15.18
		var reach := Vector3.BACK.rotated(Vector3.UP,target)*range_
		var cmd: RefCounted = score.new(i,act,hard,reach,yaw,side)
		name_of = "%d%s %s %d"%[act,"h" if hard else "n",score.Kind.keys()[i],int(side)]
		var count: int = ceili(cmd.length*RATE)
		for f in count+1:
			var at: float = minf(f/RATE,cmd.length)
			tick = f
			var drawing: RefCounted = cmd.picture(at,time+at)
			king.dress(drawing)
			sampled += 1
			_limb("paw", "paw_L")
			_limb("paw", "paw_R")
			_limb("ear","ear_L")
			_limb("ear","ear_R")
			_limb("head","head")
			_limb("gem","gem")
			_limb("tail","tuft",false)
			_limb("brow","brow_L",false)
			_limb("brow","brow_R",false)
			var glove: Vector3 = king.palm(side)
			if i==2 and at >= cmd.due and at<=cmd.due+cmd.hold:
				var ground := glove.slide(Vector3.UP)
				peak_gap = maxf(peak_gap,ground.distance_to(cmd.sweep_at(at)))
			if i==1 and at >= cmd.due and at<=cmd.due+cmd.hold:
				peak_gap = maxf(peak_gap,glove.slide(Vector3.UP).distance_to(reach))
			if cmd.window(at):
				var heart: Vector3 = king.heart()
				peak_heart = maxf(peak_heart,heart.distance_to(cmd.goal+Vector3.UP*.98))
			if i!=8:
				peak_floor = maxf(peak_floor,.805-minf(king.palm(1.).y,king.palm(-1.).y))
		time += cmd.length
		yaw = cmd.facing
		side *= -1.


func _limb(label: String, key: String, global: bool = true) -> void:
	var part: Node3D = king.bones[key]
	var pos := part.global_position if global else part.position
	if last.has(key):
		var jump := pos.distance_to(last[key])
		if jump>peaks.get(label,-1.):
			peaks[label] = jump
			delta[label] = name_of+" tick "+str(tick)
	last[key] = pos
