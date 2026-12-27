class_name Looks
## How each roster animal is dressed: colours beyond the roster's own, and how its fur, ears and tail behave.

const DIR := "res://animals/models/%s.glb"
const CREAM := "fffaec"

## crest: how wide and how far back a cowlick grows, for hats to flatten.
## pile: fur length in metres. ear and tail: stiffness, damping, droop, widest swing in radians,
## and for ears how far a mood moves them.
const EACH := [
	{light = CREAM, third = "f7a08c", blush = "f0603f", iris = "8a4a1c", crest = Vector2(0.17, -0.10), pile = 0.034, ear = [55.0, 6.0, 0.5, 1.0, 0.3], tail = [90.0, 7.0, 0.1, 0.7]},
	{light = "fff3f4", third = "f99daa", blush = "ff6f9a", iris = "a33a86", crest = Vector2(0.115, 0.045), pile = 0.038, ear = [70.0, 5.0, 0.15, 0.8, 1.5], tail = [120.0, 9.0, 0.1, 0.4]},
	{light = "f2ffe9", third = "ffb59a", blush = "ff9a6a", iris = "c07a16", lid = "155969", spot = "9fe3f5", trim = "7a4a16", head = Vector3(0.51, 0.36, 0.43), pile = 0.036, ear = [130.0, 9.0, 0.05, 0.5, 0.8], tail = [70.0, 5.5, 0.15, 0.8]},
	{light = CREAM, third = "ffb7a0", blush = "ff5a4a", iris = "c98a12", head = Vector3(0.51, 0.36, 0.43), crest = Vector2(0.088, 0.0), pile = 0.036, ear = [130.0, 8.0, 0.05, 0.5, 0.9], tail = [60.0, 5.0, 0.15, 0.9]},
	{light = "fffaf0", third = "804f60", blush = "ff7f95", iris = "6a4526", lid = "463954", pile = 0.034, ear = [140.0, 9.0, 0.05, 0.4, 0.7], tail = [120.0, 9.0, 0.1, 0.4]},
	{light = "fff8d8", third = "fff8d8", blush = "ff8a3a", iris = "3a5fae", spot = "ffcf3a", trim = "5a35c4", pile = 0.028, ear = [90.0, 5.0, 0.2, 0.9, 1.0], tail = [120.0, 8.0, 0.05, 0.5]},
	{light = "f6fbff", third = "e8a9b0", blush = "f5a0b0", iris = "2f8fd0", lid = "f0f6fb", spot = "ffd34a", trim = "ffe2c0", crest = Vector2(0.115, -0.10), pile = 0.036, ear = [95.0, 6.0, 0.2, 0.8, 0.9], tail = [80.0, 6.0, 0.1, 0.7]},
	{light = "fff2e6", third = "ffcdbf", blush = "ff5f6a", iris = "1f8f7e", spot = "ffd34a", pile = 0.040, ear = [44.0, 4.8, 0.5, 0.85, 0.25], tail = [120.0, 9.0, 0.1, 0.4]},
	{light = CREAM, third = "ff9f95", blush = "ff6a4a", iris = "4f9a2e", pile = 0.029, ear = [130.0, 8.0, 0.05, 0.5, 0.9], tail = [55.0, 5.0, 0.15, 1.0]},
	{light = "ffeef2", third = "ff85a4", blush = "ff4f86", iris = "7a3fb0", trim = "c9bfff", crest = Vector2(0.06, -0.24), pile = 0.017, sheen = 0.7, ear = [60.0, 4.5, 0.2, 0.9, 1.0], tail = [60.0, 5.0, 0.1, 0.9]},
	{light = "ffeccb", third = "e59a86", blush = "e8604a", iris = "5a3418", trim = "fff1d0", pile = 0.027, sheen = 0.65, ear = [150.0, 9.0, 0.05, 0.4, 0.5], tail = [60.0, 5.0, 0.2, 0.8]},
	{light = "fff6d0", third = "ffc23d", blush = "ff8a5a", iris = "d08a10", spot = "ffd34a", trim = "ffb29a", crest = Vector2(0.05, -0.16), pile = 0.019, sheen = 0.65, ear = [80.0, 5.5, 0.15, 0.8, 1.0], tail = [70.0, 6.0, 0.15, 0.7]},
]


static func of(animal: int) -> Dictionary:
	return EACH[animal]


## Half the head's width, height and depth without ears. Cheek ruffs are only fluff.
static func head(animal: int) -> Vector3:
	return EACH[animal % EACH.size()].get("head", Vector3(0.49, 0.36, 0.43))


static func path(animal: int) -> String:
	return DIR % String(Roster.ANIMALS[animal].name).to_lower()


static func rgb(hex: String) -> Color:
	return Color.html(hex)
