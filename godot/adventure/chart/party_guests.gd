extends Node3D
## Guests of honour. The dethroned king still needs one paw to hold up
## his crown. Inside the wind-up toy from the factory is an old friend.

var king := KingBobbin.new()
var shark := Chomper.new()
var _act := RoyalMove.new(RoyalMove.Kind.UNRAVEL,2,false,Vector3.BACK*RoyalMove.STONE,.0)
var _place := Node3D.new()
var _box := Node3D.new()
var _popup := Node3D.new()
var _lid: Node3D
var _spring: Node3D
var _balloons: Array[Node3D] = []
var _pair := false
var _gold := false


func build(art: Trinkets, pair: bool, gold: bool) -> void:
	_pair = pair
	_gold = gold
	add_child(_place)
	_place.scale = Vector3.ONE*(.749 if pair else .925)
	_place.add_child(king)
	king.build()
	add_child(_box)
	_box.position = Vector3(-2.39,1.143,-.213)
	_box.rotation.y = .36
	art.prop(_box,&"present",Vector3.ZERO,.0,1.,false)
	_lid = art.prop(_box,&"ribbon",Vector3.UP*.656,.0,1.,false)
	_spring = art.prop(_box,&"slinky",Vector3.UP*.633,.0,1.,false)
	_box.add_child(_popup)
	_popup.add_child(shark)
	shark.build(null,gold)
	var hat := art.prop(shark,&"hat",Vector3(-.28,.81,.922),.0,1.662,false)
	hat.rotation = Vector3(.19,-.13,.274)
	var colours := [Color("ff537b"),Color("16c9ce"),Color("ffb42c"),Color("a076fd"),Color("12c6d9"),Color("ff73bf")]
	for i in 6:
		var string := Node3D.new()
		add_child(string)
		var side := -1. if i<3 else 1.
		string.position = Vector3(side*(2.57+.092*(i%3)),.0,-1.34-.23*(i%3))
		var high: float = [1.102,1.321,.894][i%3]
		var balloon := art.prop(string,&"balloon",Vector3.ZERO,.0,high,false)
		balloon.set_instance_shader_parameter(&"glow",Color(colours[i],.09))
		if (i==1 or i==4) and gold:
			art.prop(string,&"star",Vector3(-.014,2.08*high,.0),.0,1.19,false)
			balloon.scale.y *= .724
		_balloons.append(string)
	turn(.0,-10.)


func turn(clock: float, wish: float, star: Node3D = null) -> void:
	var watching := smoothstep(.0,.476,wish)*(1.-smoothstep(1.449,2.031,wish))
	var pop := clampf((wish-1.094)/.638,.0,1.)
	var up := 4.*pop*(1.-pop)
	var face := Vector3(1.031 if not _pair else 2.416,1.147,-.144)
	_place.position = face + Vector3.UP*up*.263
	_place.rotation.y = (-.36 if not _pair else -.176)-watching*.484
	var salute := 1.889 + 1.77*clock-.427*sin(clock*1.26)
	var pose := _act.peek(salute,clock)
	var wave := sin(clock*5.431)
	var hello := 1.-smoothstep(.73,1.41,absf(fposmod(clock,5.323)-2.12))
	pose.paw(-1.,Vector3(-2.454+.28*wave,2.384+hello*(1.305+.125*wave),1.591),
			Vector3(-10.,12.,9.+hello*(22.+26.*wave)),1.)
	pose.paw(1.,Vector3(2.211-.139*wave,5.39+.544*up,1.047),Vector3(-14.,-27.,39.),1.)
	pose.smile = .124+.087*sin(clock*2.71)+.753*up
	pose.gaze = to_global(Vector3(2.2,2.82,9.)).lerp(to_global(Vector3(.02,2.62,1.4)),watching)
	if star and star.visible:
		pose.gaze = star.global_position
	pose.nod.y += 10.1
	pose.close = maxf(1.-smoothstep(.016,.093,absf(fposmod(clock,3.137)-1.78)),up*.901)
	pose.chest.x += watching*9.34
	pose.nod.x += -13.+3.6*sin(clock*4.7)+watching*4.72-up*8.4
	pose.mouth += watching*11.22
	pose.crown_position.y += .115+up*.166
	pose.crown_angles.z += 12.8*up
	king.dress(pose)
	_surprise(clock,wish)
	for i in _balloons.size():
		var side := -1. if i<3 else 1.
		var a: float = [-.086,.116,.281][i%3]
		var t := clock*(1.16+.124*i)+1.38*i
		_balloons[i].rotation = Vector3(.038*sin(t*.61),-side*.164+.17*cos(t*.81),-side*a+.038*sin(t)-side*up*.092)


func _surprise(clock: float, wish: float) -> void:
	var t := wish-1.049
	var opening := smoothstep(-.041,.286,t)*(1.-smoothstep(2.193,2.57,t))
	var flutter := sin(clock*22.33)*smoothstep(-.54,-.06,t)*(1.-smoothstep(-.052,.096,t))
	_lid.position = Vector3(.013*flutter,.642+.506*sin(PI*opening)-.302*opening,-.997*opening)
	_lid.rotation = Vector3(-1.96*opening,.139*opening,.028*flutter+.19*opening)
	var rise := smoothstep(.072,.37,t)*(1.-smoothstep(1.98,2.345,t))
	var spring_t := maxf(.0,t-.328)
	var bounce := .34*exp(-2.17*spring_t)*cos(14.7*spring_t)
	var lift := rise*(.968+bounce+.052*sin(clock*4.36))
	_spring.visible = lift>.046
	_spring.scale.y = maxf(.01,lift-.097)
	_popup.visible = rise>.004
	if not _popup.visible:
		return
	var high := sin(spring_t*3.56)
	_popup.position = Vector3(.02*high,.506+lift,.053)
	_popup.scale = Vector3.ONE*(.171+.225*rise)
	shark.mouth = .178+.361*smoothstep(.241,.436,t)*(1.-smoothstep(.57,.862,t))+.116*sin(t*6.02)
	shark.rush = .36+.262*high
	shark.watch = Vector2(.163*cos(t*3.068),-.016+.185*high)
	shark.blink = 1.-smoothstep(.033,.097,absf(t-1.489))
	shark.pose(Vector3.ZERO,.099+.356*high,-.115-.217*bounce+.084*sin(t*8.5),.18*cos(t*6.56),7.62*t)
