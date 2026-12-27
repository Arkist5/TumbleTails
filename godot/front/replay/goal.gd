class_name ReplayGoal
extends RefCounted
## What a replayed Paw Ball goal needs besides the ball: the ribbon behind the shot, the net that
## catches it, and the crowd.

const FAST := 9.5

var park: BallPark
var goal: ParkGoal
var team := 0
var scored_at := 0.0
var speed := 0.0

var _in := false


func open(mode: BallMode, moment: ReplayMoment) -> void:
	park = mode.park
	team = moment.team
	goal = park.goals[1 - team]
	scored_at = moment.out_at
	speed = moment.power
	_in = false
	goal._billow = 0.0


func show_at(at: float, step: float, tape: ReplayTape) -> void:
	# What is still in the air belongs to the celebration, not to the shot.
	for paper: GPUParticles3D in park.look._confetti:
		paper.hide()
	var look := park.ball.look
	look._points.clear()
	look._tint = PawBallLook.TEAMS[team]
	look._clock = at
	look._hot = 0.0
	for index in range(12, -1, -1):
		var then := at - index * PawBallLook.LIFE / 12.0
		var pace := tape.middle(ReplayTape.BALL, then).distance_to(tape.middle(ReplayTape.BALL, then - 0.03)) / 0.03
		if pace > FAST:
			look._points.append([tape.middle(ReplayTape.BALL, then), then, clampf((pace - 8.0) / 10.0, 0.0, 1.0)])
	var ball := tape.middle(ReplayTape.BALL, at)
	look._draw_trail(ball, 0.0)
	if not _in and at >= scored_at:
		_in = true
		goal.swallow(ball, speed)
		park.look.cheer(team, 4.0)
	goal.watch(ball, step)


func close() -> void:
	if park and is_instance_valid(park):
		park.ball.look.settle()
		for paper: GPUParticles3D in park.look._confetti:
			paper.show()
	park = null
