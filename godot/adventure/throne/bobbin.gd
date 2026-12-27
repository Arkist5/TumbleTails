class_name KingBobbin
extends PlushPuppet
## Seven metres of velvet, temper and stuffing. The king plants his feet,
## leads a turn with his eyes and overbalances onto his hinged crown.

const FILE := "res://adventure/throne/bobbin.glb"
const PILE := ["body","foot_L","foot_R","arm_L","arm_R","paw_L","paw_R","head","ear_L","ear_R",
	"brow_L","brow_R","cheek_L","cheek_R","jaw","mane","curl_L","curl_R","quiff","beard",
	"hem","ermine","tail","tuft"]
const GOLD := Color(1.,.839,.582,.0)
const GREEN := Color(.081,1.,.818,.0)

class Half:
	var side: float
	var sleeve := RoyalSleeve.new()
	var foot: StringName
	var paw: StringName
	var ear: StringName
	var eye: StringName
	var lid: StringName
	var low: StringName
	var brow: StringName
	var cheek: StringName
	var curl: StringName

	func _init(direction: float) -> void:
		side = direction
		var suffix := "_L" if side > .0 else "_R"
		foot = StringName("foot" + suffix)
		paw = StringName("paw" + suffix)
		ear = StringName("ear" + suffix)
		eye = StringName("eye" + suffix)
		lid = StringName("lid" + suffix)
		low = StringName("lower" + suffix)
		brow = StringName("brow" + suffix)
		cheek = StringName("cheek" + suffix)
		curl = StringName("curl" + suffix)


var halves: Array[Half] = []
var petals: Array[StringName] = []
var body: MeshInstance3D
var head: MeshInstance3D
var crown: MeshInstance3D
var gem: MeshInstance3D
var _shone := GOLD
var _light := Color.WHITE
var _dazzle := GOLD


func build() -> void:
	name = "KingBobbin"
	sew(FILE,PILE)
	body = bones[&"body"]
	head = bones[&"head"]
	crown = bones[&"crown"]
	gem = bones[&"gem"]
	for i in 6:
		petals.append(StringName("petal_%d"%i))
	var coil := RoyalSleeve.wind()
	for side: float in [1.,-1.]:
		var half := Half.new(side)
		half.sleeve.build(bones[&"arm_L" if side > .0 else &"arm_R"],side,coil)
		halves.append(half)
	dress(RoyalPose.new())
	reset_physics_interpolation()


func heart() -> Vector3:
	return gem.global_position


func palm(side: float) -> Vector3:
	return bones[halves[0 if side>.0 else 1].paw].global_position


func dress(p: RoyalPose) -> void:
	transform = Transform3D(Basis(Vector3.UP,p.yaw).scaled(Vector3.ONE*p.tall),p.tumble)
	var alive := 1.-p.bow
	var huff := 1.+p.pant
	var breath := sin(p.time*3.31) + p.pant*.7*sin(p.time*7.8)
	var rise := p.bounce + p.hit*.089
	var haul := (p.turn*3.43 + sin(p.time*1.81)*1.67) * alive
	var look := p.view(p.gaze)
	var toward := atan2(look.x,look.z)
	var roll := p.flinch*6.6 + p.turn*-3.5
	var torso := rest[&"body"].origin + (Vector3(.029*haul,.059*breath+p.lift,.037*breath) + p.weight)*alive
	torso = torso.lerp(Vector3(.0,1.72,.0),p.bow) + Vector3.UP*rise
	var rock := Vector3(.74*breath,haul*.8,-p.turn*4.1+haul*.35)
	var pose := (rock+p.chest).lerp(Vector3(68.,.0,.0),p.bow)
	pose.z += p.dazed*1.36*sin(p.time*11.33)
	body.transform = Transform3D(RoyalPose.tip(pose),torso)
	var search := clampf(toward*39.,-23.,23.) * (1.-p.smile)*(1.-p.flinch)
	var aim := clampf(17.-look.length()*.81,3.,15.)
	var head_pose := Vector3(aim-1.2*breath-18.*p.smile-p.astonished*10.,
			search+1.73*sin(p.time*2.18),3.4*p.tease+roll)
	head_pose += p.nod
	head_pose = head_pose.lerp(Vector3(53.,.0,.0),p.bow)
	head_pose.x -= p.hit*2.25
	var neck := rest[&"head"].origin + Vector3.UP*alive*(.035*breath+.061*p.astonished)
	head.transform = Transform3D(RoyalPose.tip(head_pose),neck)
	_feet(p,alive)
	_hands(p,alive,breath)
	_face(p,alive,breath,huff)
	_trim(p,alive,huff)
	_jewel(p)
	_flash(p)


func _feet(p: RoyalPose, alive: float) -> void:
	for half in halves:
		var step := maxf(.0,half.side*sin(p.step)) * p.pace * alive
		var kick := half.side * step * p.turn
		var at := rest[half.foot].origin + Vector3(.084*half.side*step,.25*step,.291*kick)
		bones[half.foot].transform = Transform3D(RoyalPose.tip(Vector3(-17.*step,14.*kick,5.4*step*half.side)),at)


func _hands(p: RoyalPose, alive: float, breath: float) -> void:
	var inverse := body.transform.affine_inverse()
	for i in 2:
		var half := halves[i]
		var side := half.side
		var wave := cos(p.time*3.36+side*.61)
		var at := rest[half.paw].origin
		at += Vector3(side*(.071*wave+.26*p.salute),.154*breath-.191*p.turn*side+p.salute*2.2,
				wave*.149+p.glower*.273-p.salute*.3)
		var pose := Vector3(3.36*breath+17.*p.salute,side*(-7.+2.*wave),side*(5.1*wave-14.*p.salute))
		at = at.lerp(p.paws[i],p.plant[i])
		pose = pose.lerp(p.roll[i],p.plant[i])
		at = at.lerp(Vector3(side*2.968,.805,3.616),p.bow)
		pose = pose.lerp(Vector3(90.,.0,-7.*side),p.bow)
		var squash := p.squash[i]*alive + p.bow * maxf(.0,-p.bounce*3.4)
		# Local Z is the soft pad. The wrist dips with it on impact.
		at.y -= .198*squash
		var pads := Vector3(1.+.124*squash,1.+.103*squash,1.-.237*squash)
		bones[half.paw].transform = Transform3D(RoyalPose.tip(pose).scaled_local(pads),at)
		var flex := .73+.34*p.glower+.36*p.salute+.23*wave
		half.sleeve.stretch(inverse*at,inverse.basis.y,flex * (alive+.32*p.bow))


func _face(p: RoyalPose, alive: float, breath: float, huff: float) -> void:
	var at := head.to_local(p.gaze) - Vector3(0.,1.31,1.125)
	var watch := clampf(atan2(at.x,at.z),-.247,.247)
	var dip := clampf(atan2(-at.y,Vector2(at.x,at.z).length()),-.201,.203)
	var blink := 1.-smoothstep(.011,.098,absf(fposmod(p.time+1.93,3.74)-3.55))
	blink *= 1.-p.glower
	var shut := clampf(maxf(blink,maxf(p.close,maxf(p.bow,p.flinch*.97))),.0,1.)
	var grin := p.smile*alive
	var glare := p.glower*alive
	var laugh := sin(p.time*17.57)
	var open := p.mouth + grin*7.6*laugh + .88*breath*huff
	var jaw := lerpf(clampf(open+3.78,.0,42.),24.,p.bow)
	turn(&"jaw",Basis(Vector3.RIGHT,deg_to_rad(jaw)))
	var snort := glare*.024+grin*(.05+.028*laugh)+breath*.008
	bones[&"nose"].position = rest[&"nose"].origin + Vector3.UP*snort
	for half in halves:
		var side := half.side
		var perch := clampf(p.tease*side,.0,1.)*alive
		var lift := lerpf(.0,1.,perch) + p.astonished*.74
		var squeeze := clampf(shut + .97*grin,0.,1.)
		var tight := (14.*glare + (9.-7.*perch)*absf(p.tease) - p.astonished*.93)*(1.-squeeze)
		var top := Vector3(45.*squeeze+tight,.0,8.*side*glare*(1.-squeeze))
		turn(half.eye,Basis(Vector3.UP,watch) * Basis(Vector3.RIGHT,dip))
		turn(half.lid,RoyalPose.tip(top))
		turn(half.low,Basis(Vector3.RIGHT,deg_to_rad(-64.*squeeze)))
		var tilt := (18.*glare-29.*lift-19.*grin+2.5*cos(p.time*2.45+side*.7))*side
		var brow := rest[half.brow].origin + Vector3(-side*.027,-.058,.034)*glare
		brow += Vector3(.0,.117*lift+.089*grin,-.075*(lift+grin))
		bones[half.brow].transform = Transform3D(Basis(Vector3.BACK,deg_to_rad(tilt)),brow)
		var cheek := rest[half.cheek].origin+Vector3.UP*snort*.47
		bones[half.cheek].transform = Transform3D(Basis(Vector3.BACK,deg_to_rad(side*9.*grin)),cheek)
		var twitch := 1.-smoothstep(.02,.17,absf(fposmod(p.time+side*.29,4.82)-3.07))
		var flick := side*(10.*grin+5.*perch+.86*breath-13.*p.flinch+12.*twitch-8.7*glare)
		turn(half.ear,RoyalPose.tip(Vector3(-13.*p.flinch-3.*glare,2.36*side*breath,flick)))


func _trim(p: RoyalPose, alive: float, huff: float) -> void:
	var flutter := sin(p.time*4.97-.58)
	var gust := cos(p.time*2.37)
	var nod := alive*(p.bounce*27.+ p.turn*3.4)
	var lag := sin(p.time*3.31-.78)*huff
	turn(&"mane",RoyalPose.tip(Vector3(.84*lag+.49*nod,1.13*gust,-.39*nod)))
	turn(&"beard",RoyalPose.tip(Vector3(4.16*lag+p.mouth*.2+nod,.0,.97*gust)))
	turn(&"quiff",RoyalPose.tip(Vector3(3.28*flutter-1.23*nod,.0,2.6*lag)))
	for half in halves:
		turn(half.curl,RoyalPose.tip(Vector3(lag-nod,.0,half.side*2.46*flutter-.96*nod)))
	turn(&"medal",RoyalPose.tip(Vector3(-2.14*absf(flutter)-absf(nod),1.72*lag,
			4.22*lag-11.*p.turn+p.bow*4.6)))
	var drag := (p.turn*.381+.121*flutter)*alive
	var kick := maxf(.0,-p.lift)*.89 + p.bow*.198
	var mid := Vector3(drag*.38,.061*lag,-.103-.072*gust)
	var edge := Vector3(drag,.104+.096*lag+kick,-.142+.169*flutter-.38*absf(p.turn))
	_pin(&"mantle",2.,mid,edge)
	_pin(&"hem",2.,mid,edge)
	var swing := sin(p.time*2.71-.459)
	var wind := sin(p.time*3.89-.171)
	var tail := Vector3(-.26-.236*gust,.39*wind+.078*nod,.189-.36*swing)
	_pin(&"tail",3.,Vector3(-.063,.044+.053*gust,-.169*wind),tail)
	bones[&"tuft"].position = rest[&"tuft"].origin + tail
	turn(&"tuft",RoyalPose.tip(Vector3(9.63*flutter,13.2*swing,16.64*gust+nod)))


func _pin(key: StringName, id: float, mid: Vector3, end: Vector3) -> void:
	var strand := bones[key]
	strand.set_instance_shader_parameter(&"ring",Vector4(mid.x,mid.y,mid.z,id))
	strand.set_instance_shader_parameter(&"heat",end.x)
	strand.set_instance_shader_parameter(&"grow",end.y)
	strand.set_instance_shader_parameter(&"warn",end.z)


func _jewel(p: RoyalPose) -> void:
	var lift := clampf(p.open,.0,1.)
	var placed := rest[&"crown"]
	if p.loosen>.0:
		var offset := p.crown_position - p.tumble.rotated(Vector3.UP,-p.yaw)
		var free := Transform3D(RoyalPose.tip(p.crown_angles).scaled(Vector3.ONE*p.crown_size),offset)
		var frame := body.transform * head.transform
		free = free.scaled(Vector3.ONE / p.tall)
		placed = placed.interpolate_with(frame.affine_inverse()*free,p.loosen)
	crown.transform = placed
	for i in petals.size():
		var tilt := lift*(77.+p.dazed*2.5*sin(i*2.09+p.time*5.8))
		turn(petals[i],Basis(Vector3.RIGHT,deg_to_rad(tilt)))
	var pulse := (1.+sin(p.time*6.91))*.017*p.dazed
	var size := lerpf(.69,1.165,lift) + pulse - p.hit*.148
	var at := rest[&"gem"].origin + Vector3.UP*(lerpf(-.16,.208,lift) + pulse*1.18)
	var pose := Vector3(lerpf(-145.*p.bow,.0,p.loosen),.0,p.hit*8.)
	gem.transform = Transform3D(RoyalPose.tip(pose).scaled(Vector3.ONE*size),at)


func _flash(p: RoyalPose) -> void:
	var colour := GOLD
	colour.a = clampf(p.flash,.0,.75)
	if _shone != colour:
		tint(colour)
		for half in halves:
			half.sleeve.spring.set_instance_shader_parameter(&"glow",colour)
		_shone = colour
		_light = colour
		_dazzle = colour
	colour.a = maxf(colour.a,p.dazzle)
	if _dazzle!=colour:
		for key in petals:
			bones[key].set_instance_shader_parameter(&"glow",colour)
		crown.set_instance_shader_parameter(&"glow",colour)
		_dazzle = colour
	var gleam := GREEN.lerp(Color.WHITE,p.hit)
	gleam.a = maxf(colour.a,.64*p.hit + (.181+.18*sin(p.time*6.6))*p.open)
	if _light != gleam:
		gem.set_instance_shader_parameter(&"glow",gleam)
		_light = gleam
