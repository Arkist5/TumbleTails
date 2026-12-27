extends Node3D
## A toy Midnight Express carries the party favours. Distance along both
## straights and both turns is in metres, so the last carriage follows the
## engine even when the speed changes. Zero is front left on the near rail.

const R := .958
const HALF := 1.46
const LOOP := 4.*HALF+TAU*R
const WHEEL := .094
const TOP := .699

var cars: Array[Node3D] = []
var _wheels: Array[Node3D] = []
var _s := -.276
var _puff := .0


func build(art: Trinkets, gold: bool) -> void:
	for i in 4:
		var car := Node3D.new()
		add_child(car)
		cars.append(car)
		var model := "express" if i==0 else "trolley"
		art.prop(car,StringName(("gold_" if gold else "")+model),Vector3.UP*.023,.0,1.,false)
		if i>0:
			art.prop(car,&"sundae" if i==1 else &"gift",Vector3.UP*.231,.07*i,1.,false)
			if i==3:
				art.prop(car,&"hat",Vector3.UP*.528,.0,.344,false)
		for x: float in ([-.238,-.035,.189] if i==0 else [-.128,.128]):
			for side: float in [-1.,1.]:
				var axle := Node3D.new()
				car.add_child(axle)
				axle.position = Vector3(x,.0,side*.133)
				art.prop(axle,&"wheel",Vector3.DOWN*WHEEL,.0,1.,false)
				_wheels.append(axle)


func run(delta: float, rush: float, effects: Effects) -> void:
	var distance := delta*(1.23+rush*1.381)
	_s = fposmod(_s+distance, LOOP)
	for i in cars.size():
		var s := fposmod(_s - (.0 if i==0 else .757+(i-1)*.595),LOOP)
		var t := clampf((s - 2.*HALF)/R,.0,PI)+clampf((s - 4.*HALF - PI*R)/R,.0,PI)
		var x := -HALF+clampf(s,.0,2.*HALF)-clampf(s-2.*HALF-PI*R,.0,2.*HALF)
		var car := cars[i]
		car.position = Vector3(x+sin(t)*R,TOP+WHEEL,cos(t)*R)
		car.rotation.y = t
		car.rotation.z = .0156*sin(s*13.4)
	for axle in _wheels:
		axle.rotation.z = wrapf(axle.rotation.z-distance/WHEEL,-PI,PI)
	_puff -= delta
	if _puff<=.0 and cars.front().position.z>.412 and effects:
		_puff = .179-rush*.072
		var steam := cars[0].to_global(Vector3(.207,.524,.0))
		effects.bursts.one(Bursts.Kind.PUFF,Color(1.,.992,.942,.666),steam,
				Vector3(.025,.76,.083),.433,{size=.043,growth=3.33,spin=1.26})
