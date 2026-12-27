class_name ShadowDetail
extends RefCounted
## These filters belong to the renderer, not to a particular arena or camera.
## Even asking again for the current sun filter can rebuild every pipeline.
## Keep the picture settings and standalone level films on the same cache.

const FILTERS := [
	RenderingServer.SHADOW_QUALITY_SOFT_VERY_LOW,
	RenderingServer.SHADOW_QUALITY_SOFT_LOW,
	RenderingServer.SHADOW_QUALITY_SOFT_MEDIUM,
]

static var _sun := -1
static var _local := -1
static var _size := -1
## A detail change during live play may resize the picture and reduce
## effects. Leave global shader changes to the next covered arena load.
static var hold_filters := false


static func sun(level: int, pixels: int) -> void:
	if _size != pixels:
		RenderingServer.directional_shadow_atlas_set_size(pixels, true)
		_size = pixels
	if _sun != level and (not hold_filters or _sun < 0):
		RenderingServer.directional_soft_shadow_filter_set_quality(FILTERS[level])
		_sun = level


static func local_lights(level: int) -> void:
	if _local != level and (not hold_filters or _local < 0):
		RenderingServer.positional_soft_shadow_filter_set_quality(FILTERS[level])
		_local = level
