class_name Pane
extends RefCounted
## One part of the screen with a camera of its own. While everybody shares one picture there are none.

## The parts there are right now, see SplitView. Empty: the viewport's own camera shows everything.
static var now: Array[Pane] = []

var camera: Camera3D
## Which part, as shares of the screen.
var share := Rect2(0, 0, 1, 1)
## Whose part this is, or -1 for everybody's.
var seat := -1
# What Hud remembers from frame to frame about the names in here, by fighter. Not typed as one: the animals
# are loaded by themselves too, before there is a Bus.
var tags: Dictionary[Node3D, Vector2] = {}
var plates: Dictionary[Node3D, Rect2] = {}
## A name that would cover a face in one view can stay in the other.
var name_alpha: Dictionary[Node3D, float] = {}
var raised: Dictionary[Node3D, float] = {}
var raise: Dictionary[Node3D, float] = {}


func area(screen: Vector2) -> Rect2:
	return Rect2(share.position * screen, share.size * screen)


## Where a point in the arena is, on a screen of this size.
func place(point: Vector3, screen: Vector2) -> Vector2:
	var own := camera.get_viewport().get_visible_rect().size
	return camera.unproject_position(point) / own.max(Vector2.ONE) * share.size * screen + share.position * screen


func can_see(point: Vector3) -> bool:
	return camera.is_position_in_frustum(point)


## The camera a point is seen best from.
static func eye(from: Node, point: Vector3) -> Camera3D:
	var best: Camera3D
	var least := INF
	for pane in now:
		if is_instance_valid(pane.camera):
			var far := pane.camera.global_position.distance_squared_to(point) * (1.0 if pane.can_see(point) else 9.0)
			if far < least:
				least = far
				best = pane.camera
	return best if best else from.get_viewport().get_camera_3d()


static func of_seat(which: int) -> Pane:
	for pane in now:
		if pane.seat == which:
			return pane
	return null


static func is_seen(from: Node, point: Vector3) -> bool:
	if now.is_empty():
		return from.get_viewport().get_camera_3d().is_position_in_frustum(point)
	return now.any(func(pane: Pane) -> bool: return is_instance_valid(pane.camera) and pane.can_see(point))
