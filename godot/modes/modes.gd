class_name Modes
## Every way to play. A mode shows up in the menu as soon as its script exists.

## sides: "any" lets people choose, "teams" always has two sides, "together" is everybody against the mode.
## arenas: places of its own in the shape of MatchSetup.LEVELS. Empty: it is played in the ordinary ones.
## toys: things fall from the sky there too, although it has a place of its own. least: animals it needs.
## roams: a big map, so two people may pick how the camera follows them.
## icon: a name in Icons. rule: the hint in the first countdown, instead of the one about the arena.
const ALL := [
	{id = &"stand", title = "Last One Standing", line = "Bonk everybody off", script = "res://modes/mode.gd", icon = "ring", hue = "ffcf36", sides = "any", arenas = []},
	{id = &"crown", title = "Crown Rush", line = "Grab the crown and keep it", rule = "Wear the crown for 20 seconds to win the round", script = "res://modes/crown/crown_mode.gd", icon = "crown", hue = "ff9f2e", sides = "any", arenas = []},
	{id = &"tick", title = "Tick-Tock Tail", line = "Pass the bomb before it pops", rule = "Got the bomb? Hit or grab somebody to pass it on", script = "res://modes/tick/tick_mode.gd", icon = "bomb", hue = "fb4560", sides = "any", arenas = []},
	{id = &"ball", title = "Paw Ball", line = "Two teams, one huge ball", script = "res://modes/ball/ball_mode.gd", icon = "ball", hue = "5dc94f", sides = "teams", arenas = [
		{id = &"stadium", title = "Paw Ball Park", scene = "res://modes/ball/ball.tscn", hue = "5dc94f", tip = "Kick it, bonk it, or carry somebody out of the way"},
	]},
	{id = &"castle", title = "Royal Rumpus", line = "Steal their king, guard yours", script = "res://modes/castle/castle_mode.gd", icon = "crown", hue = "ff8fc0", sides = "teams", toys = true, least = 6, roams = true, arenas = [
		{id = &"castle", title = "Crumblecake Castles", scene = "res://modes/castle/castle.tscn", hue = "ff8fc0", tip = "Carry him to your cushion, and feed yours cake to make him heavy"},
	]},
	{id = &"boss", title = "Boss Bash", line = "Everybody against one big bully", script = "res://modes/boss/boss_mode.gd", icon = "boss", hue = "a966eb", sides = "together", arenas = [
		{id = &"boss", title = "Grumblegear's Toybox", scene = "res://modes/boss/boss.tscn", hue = "a966eb", tip = "Dodge the big swings, then bonk the glowing button"},
	]},
]


## Five games in a row, see Party. Not a mode a match can have, only something to pick.
const PARTY := {id = &"party", title = "Party Mix", line = "Five games, and the most stars wins", icon = "star", hue = "27c4c9", sides = "party", arenas = [
	{id = &"party", title = "Party Mix", scene = "", hue = "27c4c9", tip = "Crown, bomb, ball, boss, and a big finale"},
]}


static func ready_modes() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for entry: Dictionary in ALL:
		var places: Array = entry.arenas
		if ResourceLoader.exists(entry.script) and places.all(func(place: Dictionary) -> bool: return ResourceLoader.exists(place.scene)):
			out.append(entry)
	return out


## Do toys float down in this one?
static func has_toys(id: StringName) -> bool:
	return (named(id).arenas as Array).is_empty() or named(id).get("toys", false)


static func named(id: StringName) -> Dictionary:
	if id == Trail.MODE.id:
		return Trail.MODE
	if id == PARTY.id:
		return PARTY
	for entry: Dictionary in ALL:
		if entry.id == id:
			return entry
	return ALL[0]


static func make(id: StringName, arena := 0) -> Mode:
	if id == Trail.MODE.id:
		return (load(Trail.STOPS[arena].rules) as GDScript).new()
	return (load(named(id).script) as GDScript).new()
