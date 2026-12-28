extends SceneTree
## The claw machine: the light warns, the claw takes whoever stays, jumping or a friend gets you out,
## and whoever is out takes turns to steer it.
## godot --headless --fixed-fps 60 --path godot -s tests/claw_rules.gd

const HUNT := 1
const LOCK := 2
const CARRY := 6
const SNARED := 7

var kit: RefCounted
var arena: Node
var claw: Node
var game: Node


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	kit = load("res://tests/front_kit.gd").new(self, "claw_rules")
	await kit.open_game()
	var at: int = load("res://front/match/match_setup.gd").level_named(&"claw")
	kit.check(await kit.fight([0, 1], [3, 4], {wins = 9, arena = at, teams = true, toys = false}), "a match starts in the claw machine")
	game = kit.main.game
	arena = game.arena
	claw = arena.claw
	for bot in game.bots.duplicate():
		game.bots.erase(bot)
	# The person has a real pad. The others do what they are told.
	var person: Node = game.fighters[0]
	var rival := person
	var pair: Array[Node] = []
	for other: Node in game.fighters.slice(1):
		if person.is_ally(other):
			rival = other
		else:
			pair.append(other)
	var me: Node = pair[0]
	var friend: Node = pair[1]
	_apart()

	# The warning comes first, and it is long enough to get away.
	var lit := [0.0]
	var step := func() -> bool:
		if claw.move == LOCK or claw.move == 3:
			lit[0] += 1.0 / 60.0
		return claw.prize != null
	_send(me)
	kit.check(await kit.until(step, 6.0), "it takes whoever stays in the light")
	kit.check(claw.prize == me and me.state == SNARED, "and that is the one who was marked")
	kit.check(lit[0] >= 1.15, "after at least 1.2 s of warning: %.2f" % lit[0])
	await kit.until(func() -> bool: return claw.move == CARRY, 3.0)
	kit.check(me.global_position.y > 0.9, "carried clear of the floor: %.2f" % me.global_position.y)

	# Mashing jump opens it.
	var taps := 0
	while claw.prize == me and taps < 40:
		me.intent.jump = true
		await kit.frames(3)
		me.intent.jump = false
		await kit.frames(4)
		taps += 1
	kit.check(claw.prize == null and claw.escapes == 1 and me.state != SNARED, "%d quick jumps and it lets go" % taps)
	kit.check(taps >= 7 and taps <= 16, "neither at once nor never")
	await kit.until(func() -> bool: return me.is_grounded(), 3.0)
	kit.check(not game.fallen.has(me), "and lands on the prizes")

	# Loose at the last moment, right over the hole.
	_apart()
	_send(me)
	await kit.until(func() -> bool: return claw.prize == me and claw.move == 6 and not arena.map.is_floor(me.driver.global_position), 9.0)
	claw._free(null, true)
	await kit.seconds(1.5)
	kit.check(not game.fallen.has(me) and me.global_position.y > -0.5, "loose over the hole, they still make it to the edge")

	# A friend pulls them down.
	_apart()
	_send(me)
	await kit.until(func() -> bool: return claw.prize == me and claw.move >= 5, 6.0)
	friend.spawn(Vector3(me.global_position.x + 0.4, me.global_position.y - 0.5, me.global_position.z), 0.0)
	await kit.frames(1)
	kit.check(arena.tag_prompt(friend) == &"grab" and arena.tag_prompt(rival) == &"" and arena.wriggle(me) >= 0.0 and arena.wriggle(friend) < 0.0, "the friend is told to grab, nobody else")
	friend.intent.grab = true
	await kit.frames(4)
	friend.intent.grab = false
	kit.check(claw.prize == null and claw.rescues == 1, "a friend's grab gets them out")
	await kit.seconds(0.6)

	# One good hit from a friend, two from a rival.
	_send(me)
	await kit.until(func() -> bool: return claw.prize == me, 6.0)
	claw._latch.struck(rival, &"jab", 3.0, me.global_position, Vector3.BACK)
	kit.check(claw.prize == me, "one knock from a rival is not enough")
	claw._latch.struck(rival, &"jab", 3.0, me.global_position, Vector3.BACK)
	kit.check(claw.prize == null, "two are")
	await kit.seconds(0.6)

	# Somebody dodges, and it goes home with a toy or nothing.
	_apart()
	_send(me)
	await kit.until(func() -> bool: return claw.move == LOCK, 5.0)
	me.spawn(Vector3(-7.0, 1.05, 1.2), 0.0)
	await kit.until(func() -> bool: return claw.move >= 5, 3.0)
	kit.check(claw.prize == null, "out of the light is out of reach")

	# Out first, so this one gets to steer. The button drops it.
	await kit.until(func() -> bool: return claw.move == 0, 8.0)
	_apart()
	person.fall_out()
	kit.check(await kit.until(func() -> bool: return claw.driver != null, 9.0), "somebody on a cloud gets a turn")
	var rider: Node = claw.driver
	kit.check(rider.me == person and rider.claw, "the one who is out")
	me.spawn(Vector3(-6.0, 1.05, 1.2), 0.0)
	rider.aim = me.global_position
	await kit.seconds(0.6)
	kit.check(claw.move == HUNT and Vector2(claw.aim.x - me.global_position.x, claw.aim.z - me.global_position.z).length() < 0.8, "the light goes where they aim")
	await kit.pad(JOY_BUTTON_RIGHT_SHOULDER, 0, 6)
	kit.check(claw.move == LOCK or claw.move == 3, "and their button drops it")
	kit.check(await kit.until(func() -> bool: return claw.prize == me, 3.0), "onto a rival")
	kit.check(await kit.until(func() -> bool: return game.fallen.has(me) or game.phase != 3, 9.0), "who goes down the hole")
	kit.check(me.last_hit_by == person, "with the driver to thank")
	kit.check(kit.main.book.earned.has(&"claw_winner") and not kit.main.book.earned.has(&"claw_loose"), "a sticker for the driver, none for a bot's escape")

	# A new round puts it all back.
	kit.check(await kit.until(func() -> bool: return game.phase == 3 and arena.map.clock < 1.0, 30.0) or game.phase != 3, "the next round starts")
	kit.check(claw.prize == null and claw.loot == null and claw.driver == null and claw.grabs == 0, "with an empty claw")
	await kit.finish()


## Everybody standing well away from one another.
func _apart() -> void:
	var spots := [Vector3(2.6, 0, 1.2), Vector3(-6.0, 1.05, -2.2), Vector3(-7.0, 2.1, -5.0), Vector3(6.4, 0, 6.4)]
	for i in game.fighters.size():
		if not game.fallen.has(game.fighters[i]):
			game.fighters[i].spawn(spots[i % 4], 0.0)


## Next grab, and this one is the mark.
func _send(who: Node) -> void:
	claw.reset()
	claw.aim = arena.map.claw_spot(who.global_position)
	claw._mark = who
	claw._change(HUNT, 0.4)
