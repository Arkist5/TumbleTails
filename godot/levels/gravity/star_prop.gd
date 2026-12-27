class_name StarProp
extends RuinsProp
## Globes, spyglasses, books and star pots.

const MORE := {
	globe = {mass = 15.0, hurt = 1.15, breaks = INF, sound = &"wood"},
	scope = {mass = 12.0, hurt = 1.05, breaks = INF, sound = &"dial_chime"},
	book = {mass = 7.0, hurt = 0.85, breaks = INF, sound = &"book"},
}


static func teach() -> void:
	RuinsProp.KINDS.merge(MORE)


func reset() -> void:
	super()
	gravity_scale = 1.0
	linear_damp = 0.0
