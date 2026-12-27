class_name Mode
extends Node
## The rules of a match. The match owns the fighters, the phases and the clock; the mode says who
## comes back, what scores and when a round is won. This one, as it stands, is the plain game:
## last animal standing. Other modes extend it and override only what they change.

var game: Match
## Seconds of fighting before time_up().
var round_time := 100.0
## Do animals that fall come back after `away` seconds, or are they out for the round?
var returns := false
var away := 2.0
## Who falls in the first seconds of a round gets one more go, once: nobody should sit out a whole round
## because of one unlucky shove at the start. 0 turns it off.
var too_soon := 9.0
## Set for modes that draw their own score at the top of the screen instead of portraits and pips.
var own_score := false
## A chapter may finish the action after the winning hit. Keep the
## crowd and tape rolling while player input and the clock are held.
var closing := false
## How far down the screen the headline appears when the match is decided, 0..1.
var headline_high := 0.3
## The same for three, two, one.
var count_high := 0.42
## So big that people may go separate ways. The picture splits when they do, see SplitView.
var roams := false
## Puts the sides' own marks on everybody by itself.
var marks_sides := false
## The floor, for modes that need to know where there is some. Call look_around() every tick to keep it.
var field: Field


## Which side a seat is on: -1 for everybody for themselves.
func side_of(seat: int, setup: MatchSetup) -> int:
	return -1 if not setup.teams else (0 if seat < setup.people.size() else 1)


## Once, when the fighters and the arena are there.
func begin_match() -> void:
	pass


## Every round, after the arena has put itself back and everybody stands at a spawn point.
func begin_round() -> void:
	pass


## Every physics tick while the fight is on.
func tick(_delta: float) -> void:
	pass


## The round is decided. Put away anything loose.
func end_round() -> void:
	pass


## Somebody fell. Called once, before they are counted out or start waiting to come back.
func fell(_fighter: Fighter, _by: Fighter) -> void:
	pass


## Different seats may need different journeys back. The crew get a
## quick return, for instance, while a pirate has to climb a boarding rope.
func return_delay(_fighter: Fighter) -> float:
	return away


## A returning mode can still send individual opponents home for good.
func comes_back(_fighter: Fighter) -> bool:
	return returns


## A long stage can leave the next crowd a few rooftops out of play.
func show_tag(_fighter: Fighter, _seat: int) -> bool:
	return true


func return_look(_fighter: Fighter) -> Vector3:
	return game.arena.focus().get_center()


## A returning animal is about to be put back. Override to choose where.
func return_spot(fighter: Fighter) -> Transform3D:
	var best := game.arena.spawn_points()[0]
	var most := -INF
	for spot in game.arena.spawn_points():
		if not game.arena.is_safe(spot.origin, 2.0):
			continue
		var room := 12.0
		for other in game.living():
			if other != fighter and not game.allies(other, fighter):
				room = minf(room, other.center().distance_to(spot.origin))
		if room + randf() > most:
			most = room + randf()
			best = spot
	return best


func look_around(delta: float) -> void:
	if field == null:
		field = Field.new(game)
	if field.time == 0.0 or field._arena != game.arena:
		field.begin_round()
	field.advance(delta)


func forget_floor() -> void:
	if field:
		field.time = 0.0


## Everybody still in who is not on this one's side.
func foes(fighter: Fighter) -> Array[Fighter]:
	return game.living().filter(func(other: Fighter) -> bool: return other != fighter and not game.allies(other, fighter))


## A good place to run to: far from all of these, and not past them.
func away_from(fighter: Fighter, them: Array) -> Vector3:
	var here := fighter.center()
	return field.best_spot(func(spot: Vector3) -> float:
		var close := 14.0
		var behind := 0.0
		var way := spot - here
		way.y = 0.0
		for other: Fighter in them:
			var gap := other.center() - spot
			gap.y = 0.0
			close = minf(close, gap.length())
			var to := other.center() - here
			to.y = 0.0
			if to.length() < 6.0 and way.length() > 0.5:
				behind += maxf(0.0, to.normalized().dot(way.normalized())) * (6.0 - to.length())
		return close - behind - way.length() * 0.3 + randf() * 0.6)


## Asked after somebody went out. Here: one animal, or one side, left.
func check_round() -> void:
	if returns:
		return
	var left := game.living()
	if left.is_empty():
		game.finish_round(null)
	elif game.fighters.all(func(fighter: Fighter) -> bool: return fighter.team >= 0) and left.all(func(fighter: Fighter) -> bool: return fighter.team == left[0].team):
		game.finish_round(left[0])
	elif left.size() == 1:
		game.finish_round(left[0])


## The clock ran out. Here: sudden death, where one knock-out is enough.
func time_up() -> void:
	game.start_sudden_death()


## What this animal should do now, for bots. Empty: fight whoever is close, as always. Otherwise any of
## spot: Vector3 (go there), run: bool, near: float (how close is close enough),
## press: StringName and toward: Vector3 (at the spot, face this way and press that button),
## rival: Fighter (go after exactly this one).
func wish(_fighter: Fighter) -> Dictionary:
	return {}


## A bot has something of this mode's in its paws. The way to walk with it, or Vector3.INF: do as always.
func haul(_bot: Bot, _intent: Intent) -> Vector3:
	return Vector3.INF


## The one button this person should know about right now.
func prompt(_fighter: Fighter) -> StringName:
	return &""


## A station can already display the same player's key in this pane.
func tag_prompt(fighter: Fighter, _hud: Hud, _seat: int) -> StringName:
	return prompt(fighter)


## Something else this one has to see to know what they are doing, like where a shot will land. Vector3.INF: no.
func looks_at(_fighter: Fighter) -> Vector3:
	return Vector3.INF


## Where somebody who fell will be back, for their camera to wait at.
func home_of(_fighter: Fighter) -> Vector3:
	return Vector3.INF


## Which fighters the camera must keep in view besides the people. And any other points it should hold.
func watch_points() -> PackedVector3Array:
	return PackedVector3Array()


func watch_from(_who: Fighter) -> PackedVector3Array:
	return watch_points()


## How much higher this one's name tag must sit to stay off something on their head.
func tag_below(_fighter: Fighter) -> bool:
	return false


func tag_lift(_fighter: Fighter) -> float:
	return 0.0


## An object carried at chest height can hide behind its owner in Follow.
## Identify it beside their tag while the space has no button to show.
func carried_icon(_hud: Hud, _fighter: Fighter, _at: Vector2) -> void:
	pass


## Draw on top of the fight. Use hud.outlined(), hud.words(), hud.plate() and hud.camera.
func draw(_hud: Hud) -> void:
	pass


## The same for one person's part of the screen, while the picture is split. seat is -1 while it is shared.
func draw_in(_hud: Hud, _seat: int) -> void:
	pass


## A number to show under this seat's portrait in place of the round pips, 0..1 as a bar. Below 0: pips.
func progress(_seat: int) -> float:
	return -1.0


## Words for the results screen. Empty: the usual "Biscuit wins!".
func headline() -> String:
	return ""


## A smaller line under the headline.
func small_print() -> String:
	return ""
