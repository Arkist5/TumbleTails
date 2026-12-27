class_name Portraits
## A little drawn face for each animal, in the colours of the roster.

const INK := "#352342"
const MILK := "#fff5de"

static var _made: Dictionary[int, Texture2D] = {}


static func of(animal: int) -> Texture2D:
	if not _made.has(animal):
		_made[animal] = Icons.from_svg(_svg(animal), 3.2)
	return _made[animal]


static func _pair(shape: String) -> String:
	return shape + '<g transform="translate(100 0) scale(-1 1)">%s</g>' % shape


static func _svg(animal: int) -> String:
	var look: Dictionary = Roster.ANIMALS[animal]
	var coat := "#" + String(look.coat)
	var ear := "#" + String(look.ear)
	var ears := ""
	var marks := ""
	var snout := '<ellipse cx="50" cy="64" rx="19" ry="11" fill="%s"/>' % MILK
	var nose := '<ellipse cx="50" cy="60" rx="5.300" ry="3.800" fill="%s"/>' % INK
	var smile := '<path d="M42 65q3 5 8 0 5 5 8 0" fill="none" stroke="%s" stroke-linecap="round" stroke-width="2.700"/>' % INK
	match look.kind:
		"pup":
			ears = '<path fill="%s" d="M32 27C9 9-6 59 8 64Q17 68 25 48Z"/>' % ear
			marks = '<path fill="%s" d="M50 22Q39 36 46 59H54Q61 36 50 22Z"/>' % MILK
		"bun":
			ears = '<ellipse cx="32" cy="25" rx="11" ry="23" transform="rotate(-13 32 25)"/><ellipse cx="32" cy="25" rx="5.500" ry="16" fill="%s" stroke="none" transform="rotate(-13 32 25)"/>' % ear
			snout = ""
		"fox", "cat":
			ears = '<path d="M16 41 13 8Q13 4 41 25Z"/><path fill="%s" stroke="none" d="m20 31-2-16 15 11Z"/>' % ear
			marks = _pair('<path fill="%s" d="M31 26Q40 45 40 23ZM18 50l9 4-11 3Z"/>' % ear) if look.kind == "cat" else _pair('<path fill="%s" d="M19 54Q42 58 50 67V78Q22 78 19 54"/>' % MILK)
		"panda", "coon", "otter":
			ears = '<circle cx="23" cy="26" r="13" fill="%s"/>' % ear
			if look.kind == "panda":
				marks = _pair('<ellipse cx="34" cy="50" rx="12" ry="14" transform="rotate(30 34 50)" fill="%s"/>' % ear)
			elif look.kind == "coon":
				marks = _pair('<path fill="%s" d="M17 47Q21 36 39 43L49 54Q24 70 17 47"/>' % ear)
			else:
				snout += _pair('<path d="M31 63 18 60m14 6-13 3" stroke="%s" stroke-width="2"/>' % INK)
		"duck":
			ears = '<path d="M50 26Q25 6 40 9Q49 11 49 23Z"/>'
			snout = '<path fill="%s" stroke="%s" stroke-width="2.500" d="M31 63Q50 47 69 63 50 81 31 63Z"/>' % [ear, INK]
			nose = ""
			smile = ""
		"axolotl":
			ears = '<path fill="%s" d="M24 51Q-6 9 10 18L22 28Q-6 28 10 45-10 52 19 64Z"/>' % ear
			snout = ""
			nose = ""
		"dragon":
			ears = '<path fill="#ffce4e" d="M35 33Q17 34 18 6L38 24Z"/><path fill="%s" d="M24 36 4 30Q3 52 19 56Z"/>' % ear
			snout = '<ellipse cx="50" cy="64" rx="21" ry="12" fill="%s"/>' % MILK + _pair('<circle cx="44" cy="60" r="2.400" fill="%s"/>' % INK)
			nose = ""
	var eyes := _pair('<ellipse fill="#ff9292" cx="26" cy="60" rx="6" ry="3.500"/><ellipse cx="34" cy="49" rx="5" ry="6.500" fill="%s" stroke="#fff4e9" stroke-width="1.400"/><circle cx="32.500" cy="46" r="1.800" fill="#ffffff"/>' % INK)
	return '<svg xmlns="http://www.w3.org/2000/svg" width="100" height="84" viewBox="0 0 100 84"><g fill="%s" stroke="%s" stroke-linejoin="round" stroke-width="3.600">%s<path d="M15 54Q15 21 50 21T85 54Q85 80 50 80T15 54Z"/></g>%s%s%s%s%s</svg>' % [coat, INK, _pair(ears), marks, eyes, snout, nose, smile]
