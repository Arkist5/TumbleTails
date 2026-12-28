class_name Flurry
extends PlushPuppet
## Six metres of yeti who only ever wanted a snowball fight.

const FILE := "res://adventure/globe/flurry.glb"
const PILE := ["body","foot_L","foot_R","arm_L","arm_R","paw_L","paw_R","head","brow_L","brow_R","jaw","scarf","tail"]
const REACH := Vector3(.92,-1.59,1.10)
const TEAL := Color(.10,1.,.80,.0)

var body: MeshInstance3D
var head: MeshInstance3D
var nose: MeshInstance3D
var _glow := Color(0,0,0,-1)
var _shine := Color(0,0,0,-1)


func build() -> void:
	name = "Flurry"
	sew(FILE,PILE)
	body = bones[&"body"]
	head = bones[&"head"]
	nose = bones[&"nose"]


func snout() -> Vector3:
	return nose.global_position


func palm(side: float) -> Vector3:
	return bones[&"paw_L" if side>.0 else &"paw_R"].global_position


static func angles(x: float, y: float, z: float) -> Basis:
	return Basis.from_euler(Vector3(deg_to_rad(x),deg_to_rad(y),deg_to_rad(z)),EULER_ORDER_ZYX)


func dress(p: Dictionary, hit := .0) -> void:
	transform = Transform3D(Basis(Vector3.UP,p.yaw),p.at)
	var press: float = p.squash+hit*.10
	var wide := Vector3(1.+.45*press,1.-press,1.+.45*press)
	var trunk := rest[&"body"].origin
	var drop: float = -.62*p.daze-.25*p.belly
	body.transform = Transform3D(angles(p.lean,.0,p.roll).scaled_local(wide),trunk+Vector3(.0,drop,.55*p.belly))
	head.transform = Transform3D(angles(p.nod-9.*hit,p.look,-.6*p.roll),rest[&"head"].origin)
	for side: float in [1.,-1.]:
		var k := "L" if side>.0 else "R"
		var kick: float = p.step*.45
		var foot := rest[StringName("foot_"+k)].origin+Vector3(.32*side*p.daze,.0,.95*p.daze-1.6*p.belly)
		bones[StringName("foot_"+k)].transform = Transform3D(
				angles(-46.*p.daze+40.*kick+62.*p.belly,12.*side*p.daze,.0),foot+Vector3.UP*(.25*p.daze+.2*p.belly))
		_arm(side,k,p)
		# The eyes and lids sit in the mask. Lids close towards each other.
		var shut := clampf(p.lids+hit,.0,1.)
		turn(StringName("lid_"+k),angles(45.*shut+9.*maxf(.0,p.brow)*(1.-shut),.0,9.*side*maxf(.0,p.brow)*(1.-shut)))
		turn(StringName("lower_"+k),angles(-50.*shut,.0,.0))
		turn(StringName("eye_"+k),angles(3.,p.look*.5+(10.*side*p.daze),.0))
		var brow := StringName("brow_"+k)
		bones[brow].transform = Transform3D(angles(.0,.0,15.*side*p.brow),
				rest[brow].origin+Vector3(-.03*side*p.brow,-.055*p.brow,.02))
	turn(&"jaw",angles(p.jaw,.0,.0))
	turn(&"scarf",angles(-.3*p.lean*.4,.0,.0))
	turn(&"tail",angles(-.55*p.lean+5.*sin(p.at.x+p.at.z+p.nod*.2),.0,-1.6*p.roll))
	var big: float = 1.+.30*p.open+.05*p.open*sin(p.nod*2.)-.2*hit
	nose.transform = Transform3D(Basis.from_scale(Vector3.ONE*big),rest[&"nose"].origin)
	var flash := Color(1.,.94,.82,clampf(hit*.42,.0,.6))
	if flash!=_glow:
		_glow = flash
		tint(flash)
		_shine.a = -1.
	var gleam := TEAL
	gleam.a = maxf(.55*p.open,flash.a)
	if gleam!=_shine:
		_shine = gleam
		nose.set_instance_shader_parameter(&"glow",gleam)


func _arm(side: float, k: String, p: Dictionary) -> void:
	var paw := bones[StringName("paw_"+k)]
	var arm := bones[StringName("arm_"+k)]
	var home := rest[StringName("paw_"+k)].origin
	var lift: Vector3 = p.left if side>.0 else p.right
	var at := home+lift
	# On his belly the hands reach out along the ice with the body.
	at = at.lerp(Vector3(2.35*side,.85,3.7),p.belly)
	var raised := clampf(lift.y/3.2,.0,1.)
	paw.transform = Transform3D(angles(lerpf(-8.+30.*raised,82.,p.belly),-6.*side,-16.*side*raised),at)
	var d := body.transform.affine_inverse()*at-rest[StringName("arm_"+k)].origin
	var span := REACH*Vector3(side,1.,1.)
	var u := span.normalized()
	var stretch := u*(d.length()/span.length()-1.)
	arm.transform = Transform3D(Basis(Quaternion(u,d.normalized()))*Basis(
			Vector3.RIGHT+stretch*u.x,Vector3.UP+stretch*u.y,Vector3.BACK+stretch*u.z),rest[StringName("arm_"+k)].origin)
