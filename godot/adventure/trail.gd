class_name Trail
## A missing birthday invitation takes us from the patisserie roof to
## Bobbin's throne, and into the last present. The same chapter data drives the
## chart, countdown, pause sheet, rule book and end of the expedition.

const STOPS := [
	{
		id = &"bakery", title = "The Great Bakery Heist", short = "Bakery", hue = "ff8177",
		scene = "res://adventure/bakery/bakery.tscn", rules = "res://adventure/bakery/heist.gd",
		story = "King Bobbin stole our birthday cake.\nThe baker thinks we did it.",
		job = "Hit both bells, grab the cake and run it back to the van.",
		tip = "Bonk both bells to unlock the cake. Carry it back to the van!",
		hard_tip = "Hit the second bell within eight seconds of the first!",
		twist = "Eight seconds between bells, extra cooks and hot croissants",
		stars = ["Bring home all 3 heart biscuits", "Never drop the cake", "Escape in 45 seconds"],
		reward = "Berry baker", pieces = [&"shortcake", &"roulade"],
		seconds = [110, 72], guards = [1, 2, 2, 3], pace = 45,
	},
	{
		id = &"express", title = "Midnight Express", short = "Express", hue = "91acf8",
		scene = "res://adventure/express/express.tscn", rules = "res://adventure/express/express.gd",
		story = "We got the cake back. Our presents\njust left on the midnight train.",
		teaser = "Six carriages, two swinging signals and a very long way down.",
		job = "Knock the guards off the train and ring the engine bell before the roofs come apart.",
		tip = "Throw the guards off the train. Jump the gaps before your carriage drops!",
		hard_tip = "The roofs go fast. One guard gets back on the train!",
		twist = "Short fuses and a guard with a return ticket",
		stars = ["Punch all 3 golden tickets", "Lose nobody overboard", "Ring the bell in 55 seconds"],
		reward = "Night conductor", pieces = [&"conductor", &"whistle"],
		seconds = [120, 85], guards = [2, 3, 3, 4], pace = 55,
	},
	{
		id = &"bay", title = "Sharkbait Bay", short = "Sharkbait", hue = "52e5c1",
		scene = "res://adventure/bay/bay.tscn", rules = "res://adventure/bay/bay.gd",
		story = "Bobbin sailed for his island.\nWe borrowed a boat. It came with a shark.",
		teaser = "The old Islander has four cannons. Let’s hope they still work.",
		job = "Patch the holes and fend off the pirates through three broadsides.",
		tip = "Hold guard at a leak. Punch a lit cannon to stop an attack!",
		hard_tip = "Punch a lit cannon or parry just as the shot lands!",
		twist = "Fiercer broadsides and faster flooding",
		stars = ["Send 3 pirates overboard", "Keep the crew on deck", "Finish with at least 80% hull"],
		reward = "Reef raider", pieces = [&"reef", &"loot"],
		seconds = [90, 105], guards = [2, 3, 2, 4], hull = true,
	},
	{
		id = &"factory", title = "The Toy Factory", short = "Factory", hue = "ffba53",
		scene = "res://adventure/factory/factory.tscn", rules = "res://adventure/factory/factory.gd",
		story = "He’s building party guests out of our toys.\nDidn’t he get his invitation?",
		teaser = "The night shift is running late. Mind the claws.",
		job = "Light all three lamps on each press. Dodge the claws and giant stamps.",
		tip = "Punch a red switch. Get clear before the ring closes!",
		hard_tip = "Watch the Owl. Wait for the second stamp!",
		twist = "The Boar speeds up every belt. The Owl always strikes twice.",
		stars = ["Break all 3 bonus crates", "Never get stamped", "Stop the line in 70 seconds"],
		reward = "Wind-up wonder", pieces = [&"tinbot", &"winch"],
		seconds = [145, 99], pair_seconds = [145, 76], guards = [1, 2, 2, 3], pace = 70,
	},
	{
		id = &"throne", title = "King of the Plushies", short = "Throne", hue = "d89ffa",
		scene = "res://adventure/throne/throne.tscn", rules = "res://adventure/throne/throne.gd",
		story = "His invitation was stuck in the last press!\nLet’s deliver it in person.",
		teaser = "Bobbin keeps his throne in a giant wind-up music box.",
		job = "Dodge his attacks and strike when his crown opens. The floor won’t last!",
		tip = "Jump the rings. Strike the open heart. Parry a falling star to send it back!",
		hard_tip = "A fall costs a candle. Parry a star to relight one per shower!",
		twist = "Five candles. A fall costs one. Parry falling stars to relight them!",
		stars = ["Dodge or parry every ring", "Lose nobody to the abyss", "Dethrone Bobbin in 90 seconds"],
		reward = "Royal regalia", pieces = [&"majesty", &"mantle"],
		seconds = [180, 120], guards = [0, 0, 0, 0], pace = 90,
	},
	{
		id = &"globe", title = "The Big Shake", short = "Snow globe", hue = "8fdcff",
		scene = "res://adventure/globe/globe.tscn", rules = "res://adventure/globe/globe.gd",
		story = "One present was left after the party.\nSomebody shook it. We’re inside it now.",
		teaser = "There’s one more present on the table. It’s cold, and it growls.",
		job = "Roll snowballs until they’re huge, then punch them at Flurry. Boop his nose while he’s dizzy!",
		tip = "Roll a snowball bigger, then punch it at Flurry. Hold guard when he tips the globe!",
		hard_tip = "Parry his snowballs to send them back. Never stand near the edge!",
		twist = "Steeper tips, faster slides and a much tougher yeti",
		stars = ["Land a giant snowball in every act", "Nobody falls off the ice", "Finish in 90 seconds"],
		reward = "Yeti friend", pieces = [&"yeti", &"snowdome"],
		seconds = [180, 135], guards = [0, 0, 0, 0], pace = 90,
	},
]
## The birthday belongs to Bobbin's throne, however far the trail goes on.
const PARTY := 4

const MODE := {
	id = &"adventure", title = "Adventure", line = "One team, six chapters",
	icon = "star", hue = "ffc944", sides = "teams", roams = true, arenas = STOPS,
}


static func setup(chapter: int, hard: bool, animals: Array[int]) -> MatchSetup:
	var plan := MatchSetup.new()
	plan.mode = MODE.id
	plan.arena = chapter
	plan.people = animals.duplicate()
	plan.toys = false
	plan.teams = true
	plan.wins = 1
	plan.level = 2 if hard else 1
	var count: int = STOPS[chapter].guards[(2 if hard else 0) + animals.size() - 1]
	plan.bots = MatchSetup.pick_bots(animals, count)
	for n in count:
		plan.bot_outfits.append(uniform(chapter, n))
	return plan


## Two players can split up to work separate machines. Select the same
## clock for the map and the stage before anyone takes a first step.
static func duration(chapter: int, hard: bool, seats: int) -> int:
	var stop: Dictionary = STOPS[chapter]
	var limits: Array = stop.get("pair_seconds",stop.seconds) if seats==2 else stop.seconds
	return limits[int(hard)]


## A cook should read as a cook even across the other half of the TV.
## Each station has a foreman and variations for the rest of the shift.
static func uniform(chapter: int, guard: int) -> Dictionary:
	match STOPS[chapter].id:
		&"bakery":
			return {&"head": &"chef", &"face": [&"scarf", &"bowtie", &"monocle"][guard % 3]}
		&"express":
			return {&"head": &"conductor", &"face": [&"whistle", &"monocle", &"bowtie", &"disguise"][guard % 4]}
		&"bay":
			return {&"head": &"reef" if guard == 0 else &"pirate", &"face": [&"monocle", &"scarf", &"disguise", &"stars"][guard % 4]}
		&"factory":
			return {&"head": &"tinbot", &"back": [&"key", &"jetpack", &"winch"][guard % 3]}
	return {}


static func time_text(milliseconds: int) -> String:
	# Round up to a hundredth so a recorded 45.001 never reads as 45.00.
	var hundredths := ceili(milliseconds / 10.0)
	return "%d:%02d.%02d" % [hundredths / 6000, hundredths / 100 % 60, hundredths % 100]


static func result_text(chapter: int, value: int) -> String:
	if value <= 0:
		return "—"
	return "%d%% hull" % value if STOPS[chapter].get("hull", false) else time_text(value)


static func stars(bits: int) -> int:
	return (bits & 1) + ((bits >> 1) & 1) + ((bits >> 2) & 1)
