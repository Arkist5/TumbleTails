class_name CastleWalls
extends Node3D
## A whole cake across the side entrance and six low walls on the deck.
## Bake the closed castle into the bot map, then open one two-way link.
## A collapse never needs a navigation bake in the middle of a fight.

signal broken(team: int, index: int, cause: StringName, who: Fighter)

const CAKE := 18.0
const WAFER := 10.5

var side := 0
var look := BattlementLook.new()
var sections: Array[Section] = []
var entrance := NavigationLink3D.new()


class Section extends StaticBody3D:
	var wall: CastleWalls
	var index: int
	var maximum: float
	var left: float
	var box: AABB

	func struck(by: Fighter, move: StringName, power: float, point: Vector3, _way: Vector3) -> void:
		var damage := power
		match move:
			&"punch":
				damage = maxf(6.0, power)
			&"kick", &"headbutt":
				damage = maxf(9.0, power * 1.25)
			&"dash", &"dropkick":
				damage = maxf(13.0, power * 1.7)
			&"haymaker":
				damage = maxf(7.0, power * 1.65)
		wall.hit(index, damage, point, move, by)


func build(team: int) -> void:
	side = team
	name = "Wall%d" % side
	for index in CastleMap.PARAPETS.size():
		var entry: Array = CastleMap.PARAPETS[index]
		var size: Vector3 = entry[1]
		var centre := CastleMap.at(side, entry[0]) + Vector3.UP * size.y * 0.5
		var section := Section.new()
		section.name = "Slice" if index == 0 else "Wafer%d" % index
		section.index = index
		section.wall = self
		section.maximum = CAKE if index == 0 else WAFER
		section.left = section.maximum
		section.position = centre
		section.box = AABB(centre - size * 0.5, size)
		section.collision_layer = Layers.WORLD
		section.collision_mask = 0
		var holder := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = size
		holder.shape = shape
		section.add_child(holder)
		add_child(section)
		sections.append(section)
	Bus.arena_moment.connect(_arena_moment)


func finish(art: Dictionary, navigation: RID) -> void:
	look.name = "Battlements"
	add_child(look)
	look.setup(art, side)
	var z := sections[0].position.z
	entrance.name = "Shortcut"
	entrance.bidirectional = true
	entrance.enabled = false
	entrance.start_position = CastleMap.at(side, Vector3(CastleMap.BREACH[0] - 0.95, 0.0, z))
	entrance.end_position = CastleMap.at(side, Vector3(CastleMap.WALL + 1.3, CastleMap.HIGH, z))
	entrance.travel_cost = 0.92
	add_child(entrance)
	entrance.set_navigation_map(navigation)


func reset() -> void:
	entrance.enabled = false
	for section in sections:
		section.left = section.maximum
		section.collision_layer = Layers.WORLD
	look.reset()


func is_open() -> bool:
	return sections[0].left <= 0.0


func ramp_step(from: Vector3, to: Vector3) -> Vector3:
	var way := CastleMap.way(side)
	var start := entrance.start_position
	var end := entrance.end_position
	if absf(from.z - start.z) > 1.24 or from.x * way < absf(start.x) - 0.2 or from.x * way > absf(end.x) + 0.2:
		return Vector3.INF
	if to.x * way > CastleMap.WALL and to.y > 1.5 and from.x * way < absf(end.x) - 0.42:
		return end
	if to.x * way < CastleMap.BREACH[0] and from.x * way > absf(start.x) + 0.42:
		return start
	if absf(to.z - start.z) < 1.55 and to.x * way >= CastleMap.BREACH[0] and to.x * way <= CastleMap.WALL:
		return to
	return Vector3.INF


func warn(index: int, amount: float) -> void:
	look.warn(index, amount)


func hit(index: int, damage: float, point: Vector3, cause: StringName, who: Fighter = null) -> void:
	var section := sections[index]
	if section.left <= 0.0 or damage <= 0.0:
		return
	section.left = maxf(0.0, section.left - damage)
	if section.left > 0.0:
		look.hurt(index, section.left / section.maximum, point)
		Bus.mode_moment.emit(&"wafer_crack", point, 0.76)
		return
	section.collision_layer = 0
	if index == 0:
		entrance.enabled = true
	look.break_off(index, point)
	Bus.arena_moment.emit(&"crumble", point, 0.78 if index == 0 else 0.42)
	Bus.mode_moment.emit(&"wafer_break", point, 1.0 if index == 0 else 0.73)
	broken.emit(side, index, cause, who)


func _arena_moment(id: StringName, at: Vector3, _power: float) -> void:
	if id != &"castle_bang":
		return
	for section in sections:
		if section.left <= 0.0:
			continue
		var point := at.clamp(section.box.position, section.box.end)
		var far := point.distance_to(at)
		if far < CastlePumpkin.WIDE:
			hit(section.index, 23.0 - 17.0 * smoothstep(1.05, CastlePumpkin.WIDE, far), point, &"pumpkin")
