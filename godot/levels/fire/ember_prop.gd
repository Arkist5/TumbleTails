class_name EmberProp
extends RuinsProp
## Forge things to throw. Same rules as the ruins' props, own kinds.


static func add_kinds() -> void:
	KINDS.barrel = {mass = 14.0, hurt = 1.1, breaks = INF, sound = &"wood"}
	KINDS.coal = {mass = 9.0, hurt = 1.05, breaks = INF, sound = &"coal"}
