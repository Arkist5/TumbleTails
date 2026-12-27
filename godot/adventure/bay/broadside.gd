class_name Broadside
extends BayAttack
## Dreadfin has to load before firing. A player can hit the port while
## it loads, intercept the glowing round, or meet it at the deck.

signal fired(at: Vector3, way: Vector3)
signal parried(at: Vector3)

const RISE := 6.36

var raider: Dreadfin
var ball := PowderBall.new()
var launched := false
var travel := 0.
var _origin := Vector3.ZERO
var _flare: MeshInstance3D
var _tube := 2
var _fall := -1.
var _from := Vector3.ZERO
var _to := Vector3.ZERO


func build(parent: Node3D, water: BayWater, boat: Islander, art: Trinkets, enemy: Dreadfin) -> void:
	ship = boat
	sea = water
	side = enemy.side
	raider = enemy
	parent.add_child(ball)
	ball.build(art,false)
	var wick := Trinkets.paint(Color("ff641b"),.22,.0,2.37,false)
	_flare = Trinkets.bead(parent,Vector3.ZERO,Vector3.ONE,wick,16)
	_flare.name = "Loading"
	_flare.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	reset()


func reset() -> void:
	super.reset()
	launched = false
	_fall = -1.
	_tube = 2
	_flare.visible = false
	ball.visible = false


func available() -> bool:
	return not incoming() and _fall < 0.


func order(station: int, seconds: float) -> void:
	super.order(station,seconds)
	travel = minf(seconds*.687,2.086)
	launched = false
	_tube = raider.tube(at_risk().x)
	_flare.visible = true
	_ready_port()
	_flare.reset_physics_interpolation()


func _ready_port() -> void:
	var origin := raider.gun(_tube)
	_flare.position = origin + Vector3(0.,.0,-.122*side)
	var stage := smoothstep(.0,1.,(span-due)/(span-travel))
	_flare.scale = Vector3.ONE*(.214+.396*stage+.112*sin(clock*12.62))


func predict(seconds: float) -> Vector3:
	var left := maxf(0.,due-seconds)
	var point := _origin if launched else raider.gun(_tube)
	return PowderBall.point(point,spray_point(),clampf(1.-left/travel,0.,1.),RISE)


func repel() -> void:
	super.repel()
	_flare.visible = false
	if not launched:
		raider.struck()
		return
	_from = ball.global_position
	_to = Vector3(_from.x + 2.1,BayWater.SEA,_from.z+2.91*side)
	_fall = .0


func advance(dt: float) -> void:
	clock += dt
	if _fall >= 0.:
		_fall += dt
		if _fall >= .883:
			ball.visible = false
			_fall = -1.
			sea.splash(_to,.76)
			parried.emit(_to)
		else:
			var u := _fall/.883
			ball.fly(PowderBall.point(_from,_to,u,2.68), PowderBall.direction(_from,_to,u,2.68),_fall)
		return
	if not incoming():
		return
	due -= dt
	if not launched:
		_ready_port()
		if due > travel:
			return
		launched = true
		_flare.visible = false
		_origin = raider.gun(_tube)
		raider.kick()
		fired.emit(_origin,PowderBall.direction(_origin,spray_point(),0.,RISE).normalized())
	var u := clampf(1.-due/travel,.0,1.)
	ball.fly(predict(.0),PowderBall.direction(_origin,spray_point(),u,RISE),travel-due)
	if due <= .0:
		_strike()
		if _fall < 0.:
			ball.visible = false
