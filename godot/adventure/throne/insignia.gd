class_name RoyalInsignia
extends Node3D
## Signs drawn on the box lid. Each attack shows the exact ground it
## will hit. The quarter-second after the sign fills belongs to contact.

const DIR := "res://adventure/throne/"
enum Shape { MITT, WISH, BOW, SWEEP, CRY }

var hammer: MeshInstance3D
var bow: MeshInstance3D
var swipe: MeshInstance3D
var cry: MeshInstance3D
var waves: Array[MeshInstance3D] = []


func build() -> void:
	name = "Insignia"
	hammer = seal(self,Shape.MITT,Vector2.ONE*3.86)
	bow = seal(self,Shape.BOW,Vector2(9.32,6.62),2.995)
	swipe = seal(self,Shape.SWEEP,Vector2(20.2,13.2),4.43)
	cry = seal(self,Shape.CRY,Vector2.ONE*7.48)
	var sound := Clockwork.wash(DIR+"song.gdshader")
	for i in 3:
		var hoop := Trinkets.ring(self,Vector3.ZERO,1.,.2,sound,256)
		(hoop.mesh as TorusMesh).ring_segments = 14
		hoop.custom_aabb = AABB(Vector3(-17.4,-.25,-17.4),Vector3(34.8,1.1,34.8))
		hoop.set_instance_shader_parameter(&"warn",float(i))
		hoop.set_instance_shader_parameter(&"heat",.0)
		hoop.set_instance_shader_parameter(&"grow",RoyalMove.WAVE_FROM)
		waves.append(hoop)
	clear()


static func seal(parent: Node3D, kind: Shape, area: Vector2, ahead := .0) -> MeshInstance3D:
	var decal := PlaneMesh.new()
	decal.size = area
	decal.center_offset = Vector3.BACK*ahead
	var ink := Clockwork.wash(DIR+"seal.gdshader")
	ink.set_shader_parameter(&"design",kind)
	var art := Trinkets.mount(parent,decal,Vector3.UP*.057,ink,false)
	art.name = Shape.keys()[kind].capitalize()
	stamp(art,Vector4(RoyalMove.PAW,0.,0.,0.),0,.0,.0)
	return art


static func stamp(dial: MeshInstance3D, data: Vector4, holes: int, time: float, dim: float) -> void:
	dial.visible = time>.0 and dim<1.
	dial.set_instance_shader_parameter(&"ring",data)
	dial.set_instance_shader_parameter(&"warn",float(holes))
	dial.set_instance_shader_parameter(&"heat",clampf(time,.0,1.))
	dial.set_instance_shader_parameter(&"grow",clampf(dim,.0,1.))


func clear() -> void:
	hammer.hide()
	bow.hide()
	swipe.hide()
	cry.hide()
	for ring in waves:
		ring.hide()


func show_move(move: RoyalMove, t: float, holes: int) -> void:
	var fraction := t/move.due
	var after := smoothstep(.0,.248,t-move.due)
	match move.kind:
		RoyalMove.Kind.SLAM:
			hammer.position = move.goal + Vector3.UP*.057
			hammer.rotation.y = move.facing
			stamp(hammer,Vector4(move.PAW,.0,.0,.0),holes,fraction,after)
		RoyalMove.Kind.BOW:
			bow.rotation.y = move.facing
			stamp(bow,Vector4.ZERO,holes,fraction,after)
		RoyalMove.Kind.SWEEP:
			swipe.rotation.y = move.facing
			var band := Vector4(move.radius,move.MITT,move.SWING,move.side)
			stamp(swipe,band,holes,fraction,(t-move.due)/move.hold)
		RoyalMove.Kind.ROAR:
			var index := clampi(ceili((t-move.due)/move.gap),0,move.count-1)
			var start := .0 if index==0 else move.due+(index-1)*move.gap
			var due := move.due+index*move.gap
			stamp(cry,Vector4.ZERO,holes,(t-start)/(due-start),smoothstep(.0,.178,t-due))
			for i in move.count:
				var wave := waves[i]
				var reach := move.ring_at(t,i)
				wave.visible = reach>=move.WAVE_FROM and reach<move.WAVE_TO
				if wave.visible:
					var opening := smoothstep(move.WAVE_FROM,move.WAVE_FROM+.5,reach)
					var fade := 1.-smoothstep(15.83,move.WAVE_TO,reach)
					wave.set_instance_shader_parameter(&"grow",reach)
					wave.set_instance_shader_parameter(&"heat",opening*fade)
