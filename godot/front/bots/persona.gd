class_name Persona
## Who a bot is and how good it is. Numbers only; bot.gd decides what to do with them.

## prey: goes for the weak. leader: goes for whoever is winning. grudge: goes for whoever hurt it.
## shy: runs away. gadget: uses the arena. props: throws things. taunt: laughs about it afterwards.
const KINDS := {
	&"Bully": {
		punch = 3.0, kick = 1.5, headbutt = 1.5, grab = 3.8, haymaker = 1.0, dropkick = 0.8,
		guard = 0.4, chase = 1.0, high = 0.3, goof = 0.1, prey = 1.6, leader = 0.0, shy = 0.0,
		grudge = 0.3, gadget = 0.5, props = 0.6, taunt = 0.7,
	},
	&"Goofball": {
		punch = 2.0, kick = 1.2, headbutt = 2.6, grab = 2.0, haymaker = 1.4, dropkick = 2.8,
		guard = 0.5, chase = 0.7, high = 0.6, goof = 1.0, prey = 0.4, leader = 0.0, shy = 0.0,
		grudge = 0.2, gadget = 1.0, props = 1.4, taunt = 0.5,
	},
	&"Menace": {
		punch = 2.6, kick = 3.2, headbutt = 1.0, grab = 1.6, haymaker = 2.4, dropkick = 1.4,
		guard = 1.0, chase = 1.0, high = 0.6, goof = 0.0, prey = 0.6, leader = 2.2, shy = 0.0,
		grudge = 0.4, gadget = 0.8, props = 0.5, taunt = 0.1,
	},
	&"Coward": {
		punch = 2.4, kick = 2.4, headbutt = 0.6, grab = 1.0, haymaker = 0.8, dropkick = 0.8,
		guard = 2.4, chase = 0.5, high = 1.6, goof = 0.3, prey = 2.4, leader = 0.0, shy = 1.0,
		grudge = 0.0, gadget = 1.0, props = 1.3, taunt = 0.2,
	},
	&"Trickster": {
		punch = 2.0, kick = 2.2, headbutt = 0.8, grab = 1.8, haymaker = 0.8, dropkick = 1.6,
		guard = 1.0, chase = 0.7, high = 1.2, goof = 0.4, prey = 0.6, leader = 0.6, shy = 0.0,
		grudge = 0.3, gadget = 2.0, props = 1.8, taunt = 0.6,
	},
	&"Grudge": {
		punch = 3.0, kick = 2.2, headbutt = 1.8, grab = 2.4, haymaker = 2.0, dropkick = 1.2,
		guard = 0.8, chase = 1.0, high = 0.3, goof = 0.0, prey = 0.3, leader = 0.0, shy = 0.0,
		grudge = 1.6, gadget = 0.6, props = 0.8, taunt = 0.3,
	},
}
const ORDER: Array[StringName] = [&"Bully", &"Trickster", &"Goofball", &"Coward", &"Menace", &"Grudge"]

## react: seconds before a bot acts on what it sees. lead: how well it guesses where you will be. aim: radians it can be off by.
## wait: pause between attacks. guard: chance to see a big swing coming. slip: chance to fluff it.
## mash: wriggles per second. combo: time between punches, where quick ones chain. grace: seconds before it bothers a person.
## nous: how quickly it spots what the arena offers, and whether it waits for the right moment.
const LEVELS := [
	{react = 0.40, lead = 0.0, aim = 0.40, wait = Vector2(0.9, 1.9), guard = 0.15, slip = 0.22, mash = 1.2, combo = Vector2(0.4, 0.6), grace = 7.0, crowd = 1, mean = 20.0, run = 0.35, nous = 0.2},
	{react = 0.24, lead = 0.7, aim = 0.20, wait = Vector2(0.18, 0.62), guard = 0.45, slip = 0.09, mash = 3.6, combo = Vector2(0.2, 0.42), grace = 1.8, crowd = 2, mean = 14.0, run = 0.7, nous = 0.6},
	{react = 0.15, lead = 1.0, aim = 0.08, wait = Vector2(0.06, 0.34), guard = 0.75, slip = 0.03, mash = 6.0, combo = Vector2(0.15, 0.24), grace = 0.6, crowd = 3, mean = 5.0, run = 0.95, nous = 1.0},
]
