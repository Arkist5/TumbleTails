class_name ReplayCut
extends Node
## One passage. It owns just the saved animation, never a second
## simulation. The real cast returns for the encore.

var tape: ReplayTape
var toys: ReplayToys
var bombs: ReplayBombs
var moment: ReplayMoment
var shot: ReplayShot
var round_no := 0
var stage: Arena
var begin := 0.0
var end := 0.0
var merit := 0.0
var movie_path := ""
var star := ""
var badge := ""
var mouth := Vector3.ZERO


func save(show: Replay, play: ReplayMoment, value: float) -> bool:
	var window := play.window(show.tape)
	if window.y - window.x < 0.55 or window.x > play.at - 0.1:
		return false
	var first := window.x
	if play.team >= 0:
		# Give the ball trail and its speed calculation a run-up.
		first -= PawBallLook.LIFE + 0.05
		mouth = (show.game.mode as BallMode).park.goals[1 - play.team].global_position
	tape = show.tape.cut(first, window.y)
	if not tape:
		return false
	toys = show._toys.cut(first, window.y)
	bombs = show._bombs.cut(first, window.y)
	add_child(tape)
	add_child(toys)
	add_child(bombs)
	stage = show.game.arena
	round_no = show.game.round_number
	moment = play
	merit = value
	begin = window.x
	end = window.y
	var seat := play.credit
	if seat >= 0 and seat < show.game.fighters.size():
		var fighter := show.game.fighters[seat]
		star = show.game.name_of(fighter)
		badge = "Bot" if fighter.is_bot else "P%d" % (seat + 1)
	return true


## Plan once, when the reel opens or a tour is about to change maps.
## Never run the camera search in the middle of a live fight.
func frame(space: PhysicsDirectSpaceState3D) -> void:
	if shot:
		return
	if moment.team >= 0:
		shot = ReplayShot.at_goal(tape, moment, begin, end, mouth)
	else:
		shot = ReplayShot.choose(tape, moment, begin, end, stage, space)
		end = shot.last_sight(tape, moment, space)
