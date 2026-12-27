class_name SkyTuning
## Every number about the surprises.

const KINDS: Array[StringName] = [&"fish", &"duck", &"pinata"]
## Seconds into a round until the first one, and between them.
const FIRST := Vector2(14.0, 21.0)
const BETWEEN := Vector2(34.0, 44.0)

## warn: seconds between the news and the first fish. gap: between two fish. wide: how far around the middle.
const FISH := {warn = 1.4, lasts = 7.0, gap = 0.2, wide = 7.5, high = 13.0, falls = 1.4, power = 4.6, reach = 0.62, bat = 2.0, flops = 1.5, batted = 13.0, aim = 0.4}
## wave: how far away everybody still hops. up: how high it throws whoever lands on it.
const DUCK := {warn = 2.5, high = 17.0, under = 1.65, power = 10.5, flat = 1.1, wave = 4.0, wave_power = 3.4, up = 10.9, forward = 1.0, lasts = 15.0, mass = 30.0, shove = 3.4, per_power = 0.42, fastest = 9.5, rolls = 3.6, rams = 9.0, room = 1.5}
## strong: how much of a beating it takes. sheds: a sweet falls out with every so much of it.
const PINATA := {warn = 1.2, high = 10.0, sinks = 3.6, hangs = 1.5, lasts = 24.0, strong = 50.0, sheds = 10.0, sweets = 15, toys = 2}
const CANDY := {energy = 16.0, reach = 0.85, lasts = 12.0, waits = 0.45, most = 26}
