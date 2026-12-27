extends SceneTree
## Two near-simultaneous knockouts shouldn't chop a phrase in half.
## Matching the fighters to the countdown and result still takes priority.


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var kit: RefCounted = load("res://tests/front_kit.gd").new(self, "announcer_overlap")
	await kit.open_game()
	var talk: Node = kit.main.sound.announcer
	talk.hush()
	kit.check(talk.say("ko", 1), "the announcer starts the knockout call")
	var first: int = talk.said.size()
	var end: float = talk._until
	await kit.frames(4)
	kit.check(not talk.say("ringout", 2, 2.5) and talk.is_waiting("ringout"), "a ring-out can wait for the rest of the word")
	kit.check(await kit.until(func() -> bool: return talk.said.size() > first, 3.0), "a fresh call still plays")
	kit.check(talk.cut == 0 and talk._now >= end + 0.06, "he takes a breath between lines")
	talk.hush()
	talk.say("throw", 1)
	talk.say("ringout", 2, 0.025)
	await kit.seconds(2.1)
	kit.check(talk.said.size() == first + 2 and not talk.is_waiting("ringout"), "expired calls are silent")
	talk.hush()
	talk.say("throw", 1)
	talk.say("ringout", 2, 1.8)
	kit.check(talk.say("go", 3) and talk.cut == 1 and not talk.is_waiting("ringout"), "go is punctual and clears old chatter")
	talk.hush()
	talk.say("ko", 1)
	kit.check(talk.say("winner", 5) and talk.cut == 2, "the winner always gets the microphone")
	talk.hush()
	talk.say("3", 3)
	talk.say("trip_heart", 2, 0.0)
	await kit.seconds(1.5)
	kit.check(talk.say("trip_heart", 2) and talk.said.back() == "trip_heart", "an expired request leaves the first hint intact")
	talk.hush()
	kit.check(talk.say("trip_heart", 2) and talk.said.back() == "trip_heart2", "another visit gets the alternate line")
	talk.hush()
	seed(9123)
	var roll := randi()
	seed(9123)
	kit.main.sound.ui("ok")
	kit.main.sound.hello(1)
	talk.say("ko")
	kit.check(roll == randi(), "take and pitch choices leave the gameplay dice alone")
	await kit.finish()
