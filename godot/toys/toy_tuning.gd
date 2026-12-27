class_name ToyTuning
## Every number about toys. Nothing here touches ordinary moving and fighting, which is Tuning's.

## Seconds a toy lasts in a paw, and lies about before it gives up waiting.
const IN_HAND := 12.0
const LYING := 16.0
const WARNS := 2.0

const FIRST_DROP := Vector2(6.5, 9.0)
const BETWEEN := Vector2(10.0, 14.0)
const MOST_LOOSE := 2
const MOST_AT_ALL := 5
const DROP_FROM := 8.5
const DROP_SPEED := 2.7

## How far a paw goes for a toy, flat and up or down.
const REACH := 1.25
const REACH_UP := 1.75

## load: the wind-up everybody can see. start..end: it can hit. recover: free again.
const MALLET := {uses = 3, load = 0.44, start = 0.5, end = 0.64, slam = 0.6, recover = 1.12, power = 13.0, up = 0.62, extra = 3.2, radius = 0.36, wave = 1.25, wave_power = 3.4, flat = 0.75}
const GLOVE := {uses = 5, load = 0.26, far = 4.7, speed = 25.0, back = 0.34, recover = 0.36, power = 8.6, radius = 0.27, kick = 3.0, wall_kick = 7.5}
const WAND := {uses = 3, load = 0.32, recover = 0.7, speed = 6.6}
const BUBBLE := {radius = 0.95, start = 0.34, life = 2.7, slows = 1.05, holds = 3.3, taps = 8, floats = 1.25, batted = 9.5, pop = 2.6}
const UMBRELLA := {uses = 5, open = 0.12, puff = 3.4, puff_reach = 1.5, load = 0.16, start = 0.19, end = 0.31, recover = 0.55, power = 7.4, holds = 26.0, bursts = 9.4, falls = 2.1, sail = 1.5, shelter = 0.12}
const CHICKEN := {uses = 14, start = 0.055, end = 0.165, recover = 0.24, last_load = 0.2, last_recover = 0.62, powers = [2.2, 2.6, 3.1, 3.7, 9.7], forgets = 1.1, step = 1.5}
const PIE := {uses = 3, load = 0.24, recover = 0.52, speed = 12.0, up = 3.0, gravity = 13.0, power = 2.6, blind = 2.5, wipe = 0.2}
const MAGNET := {uses = 3, warm = 0.12, least = 0.35, longest = 1.7, far = 7.0, cone = 0.72, pull = 6.4, haste = 34.0, stuck = 1.15, disarms = 0.3, push = 3.4, power = 10.0, recover = 0.42}
const ROCKET := {load = 0.34, burns = 2.4, speed = 11.5, turns = 2.9, high = 0.42, climbs = 4.6, sinks = 0.5, power = 11.0, radius = 0.42, hops = 6.6, keeps = 0.22, alone = 14.0, flies = 1.3, reach = 2.4, blast = [6.5, 11.5]}
const SKATES := {lasts = 10.0, pace = 1.5, slide = 0.3, bots = 0.6, rams = 6.8, power = [5.4, 10.2], again = 0.7, keeps = 0.55}
const FREEZER := {uses = 3, load = 0.2, recover = 0.6, speed = 15.0, gravity = 2.4, power = 1.5}
const ICE := {holds = 3.2, taps = 9, mass = 5.0, side = 1.02, shove = 5.2, per_power = 0.65, fastest = 14.0, breaks = 7.5, hurts = 5.0, power = 10.5, bump = 6.0}
const SLICK := {radius = 1.5, lasts = 8.0, slide = 0.07}
const BOWL := {uses = 3, load = 0.36, recover = 0.7, speed = 12.5, meets = 4.2, power = 10.6, keeps = 0.95, pace = 0.84, radius = 0.36}
const CUSHION := {uses = 3, load = 0.26, recover = 0.5, arms = 0.4, lasts = 15.0, reach = 0.52, up = 12.4, power = 3.0}

## Toy noises worth shaking the camera for. The others are only noises.
const HEAVY := [&"toy_mallet_hit", &"toy_mallet_slam", &"toy_glove_hit", &"toy_chicken_big", &"toy_cushion", &"toy_magnet_push", &"toy_rocket_bang", &"toy_skate_bump", &"toy_ice_break", &"toy_bowl_hit"]


static func is_quiet(moment: StringName) -> bool:
	return moment.begins_with("cloud_") or moment.begins_with("toy_") and moment not in HEAVY
