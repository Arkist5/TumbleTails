class_name RoyalMove
## A single, committed attack. The director chooses a target once. Its
## shadow, collision, pose and time to contact all use that same choice.
## Lanes point along +Z, the king's left hand is +X.

enum Kind { SALUTE, SLAM, SWEEP, ROAR, SHOWER, BOW, RISE, TEAR, UNRAVEL }

const PAW := 1.68
const MITT := 1.47
const STAR := 1.64
const STONE := 4.93
const TIP := 5.55
const SWING := 1.335
const WAVE_FROM := 1.67
const WAVE_TO := 16.92
const WAVE_DEPTH := .277
const STEP := .424

var kind: Kind
var act: int
var hard: bool
var from: float
var facing: float
var side: float
var goal: Vector3
var radius := 0.
var due := 0.
var hold := .0
var tail := .0
var length := .0
var count := 1
var gap := .0
var speed := .0
var fall := .0
var track := .0
var first := false


func _init(which: Kind, stage: int, expert: bool, aim: Vector3, start: float, hand := 1., debut := false) -> void:
	kind = which
	act = stage
	hard = expert
	side = hand
	from = start
	first = debut
	goal = aim.slide(Vector3.UP)
	radius = goal.length()
	facing = atan2(goal.x,goal.z) if radius>.2 else start
	var pace := (1. if not hard else .825) * (1.-act*.065)
	match kind:
		Kind.SALUTE:
			due = .68
			tail = .64
		Kind.SLAM:
			# Aim a little inside the leading shoulder.
			facing -= side*clampf(1.23/maxf(1.,radius),.095,.41)
			due = (1.54 if first else 1.19)*pace
			hold = .214
			tail = .581*pace
		Kind.SWEEP:
			radius = clampf(radius,4.21,8.16)
			due = 1.36*pace
			hold = lerpf(.92,1.34,inverse_lerp(4.21,8.16,radius))*pace
			tail = .712*pace
		Kind.ROAR:
			count = 1+act
			due = (1.42 if first else 1.21)*pace
			gap = (1.28 if not hard else 1.105)-.038*act
			speed = (9.06 if not hard else 10.93)+.66*act
			hold = gap*(count-1)
			tail = (WAVE_TO-WAVE_FROM)/speed+.248
		Kind.SHOWER:
			count = (3 if act<2 else 4)+int(hard)
			due = .68*pace
			gap = .747*pace
			fall = (1.53 if not hard else 1.24)-.078*act
			hold = gap*(count-1)
			tail = fall+.935
		Kind.BOW:
			due = (1.73 if first else 1.4)*pace
			hold = .178
			tail = (3.38 if not hard else 2.73)-.121*act
			goal = RosetteDeck.polar(facing,STONE)
		Kind.RISE:
			due = .269
			tail = .94*pace
		Kind.TEAR:
			due = 2.71 if not hard else 2.29
			hold = .219
			tail = 1.07
		Kind.UNRAVEL:
			due = .26
			hold = 1.49
			tail = 1.68
	if kind in [Kind.SLAM,Kind.SWEEP,Kind.ROAR,Kind.BOW,Kind.SHOWER]:
		# A player on the far side of the box gets to see him turn.
		var radians := absf(angle_difference(from,facing))
		track = minf(.81, .152 + radians*.217)
		var lead := .567 if kind != Kind.SHOWER else .284
		due = maxf(due,track+lead*pace)
	length = due+hold+tail


func window(t: float) -> bool:
	return kind==Kind.BOW and t >= due+hold and t < length


func sweep_at(t: float) -> Vector3:
	var s := clampf((t-due)/hold,.0,1.)
	return RosetteDeck.polar(facing + side*SWING*(1.-2.*s),radius)


func ring_at(t: float, n: int) -> float:
	return WAVE_FROM + (t-due-gap*n)*speed


func picture(t: float, clock: float) -> RoyalPose:
	var bearing := facing
	var spin := .0
	var angle := angle_difference(from,facing)
	if track>.0:
		var progress := clampf(t/track,.0,1.)
		bearing = from+angle*smoothstep(.0,1.,progress)
		spin = clampf(angle/1.17,-1.,1.)*sin(PI*progress)
	var gaze_yaw := facing + angle_difference(facing,atan2(goal.x,goal.z))
	var notice := smoothstep(.0,.19,t)*(1.-smoothstep(length-.198,length,t))
	# Interpolate around the chest. Passing the gaze through the neck
	# during a half-turn made the eyes and ears flip in one frame.
	var gaze := RosetteDeck.polar(bearing+(angle*(1.-smoothstep(.0,maxf(.001,track),t))
			+ gaze_yaw-facing)*notice,lerpf(9.65,goal.length(),notice))
	gaze.y = 1.06
	var p := RoyalPose.new(clock,bearing,gaze)
	p.turn = spin
	p.pace = absf(spin)
	p.step = absf(angle_difference(from,bearing))*4.6
	p.glower = .674 + act*.151
	match kind:
		Kind.SALUTE:
			_salute(p,t)
		Kind.SLAM:
			_slam(p,t)
		Kind.SWEEP:
			_sweep(p,t)
		Kind.ROAR:
			_roar(p,t)
		Kind.SHOWER:
			_shower(p,t)
		Kind.BOW:
			_bow(p,t)
		Kind.RISE:
			_rise(p,t)
		Kind.TEAR:
			_tear(p,t)
		Kind.UNRAVEL:
			_unravel(p,t)
	return p


func _salute(p: RoyalPose, t: float) -> void:
	var u := t/length
	var ready := smoothstep(.21,.72,u)*(1.-smoothstep(.74,1.,u))
	p.glower = lerpf(1.,p.glower,u)
	p.chest.x = -6.*sin(PI*u)
	p.nod.z = side*.37*sin(2.*PI*u)
	p.paw(side,Vector3(side*3.61,4.11,1.36),Vector3(-6.,-26.*side,-23.*side),ready)
	p.tease = ready*side
	p.mouth = 16.*ready
	p.lift = .16*ready
	p.bounce = -.073*sin(2.*PI*u)


func _slam(p: RoyalPose, t: float) -> void:
	var u := t/due
	var ready := smoothstep(.0,.38,u)*(1.-smoothstep(due+hold+.148,length,t))
	var high := smoothstep(.26,.848,u)
	var strike := smoothstep(.791,1.,u)
	var back := smoothstep(due+hold,length,t)
	var retract := 1.-back
	var slam := strike*retract
	var out := high*(1.-smoothstep(due+hold+.04,length-.037,t))
	var contact := (1.-smoothstep(.0,.214,t-due)) * smoothstep(due-.065,due,t)
	var tuck := Vector3(side*3.74,4.125,1.565)
	var land := p.view(goal)
	var here := tuck.lerp(Vector3(land.x,4.41,land.z),out)
	here.y += 1.31*sin(PI*out)-3.605*slam
	here.y += .097*sin(t*18.16)*ready*(1.-strike)
	var tilt := Vector3(36.+54.*high,side*13.*(1.-out),-12.*side*(1.-out))
	p.paw(side,here,tilt,ready,contact)
	p.glower = lerpf(p.glower,1.,ready)
	p.mouth = 24.*out + 6.*ready
	p.lift = .22*ready-.489*slam
	p.chest = Vector3(-4.1*ready+14.*slam,-7.7*side*out,side*(6.*ready-11.4*slam))
	p.nod = Vector3(2.*ready-5.*slam,9.*side*out,-side*4.*ready)
	p.flinch = .28*contact
	p.bounce = -.152*contact


func _sweep(p: RoyalPose, t: float) -> void:
	var prep := smoothstep(.0,due*.72,t)
	var ready := prep*(1.-smoothstep(due+hold,length,t))
	var u := clampf((t-due)/hold,.0,1.)
	var over := (1.-smoothstep(due+hold,length,t))
	var round := side*(.23-1.93*u)*ready
	p.yaw += round
	p.turn -= side*.62*sin(PI*u)
	p.pace = maxf(p.pace,.83*sin(PI*u))
	p.step += absf(round)*4.46
	var at := p.view(sweep_at(t))
	var extend := smoothstep(.18,.746,t/due)*over
	var post := smoothstep(.62,1.,t/due)*over
	var level := Vector3(side*3.965,3.84,1.265).lerp(at+Vector3.UP*.774,post)
	level += Vector3(0.,.217*sin(PI*post)+.134*sin(u*PI),.0)
	level += Vector3(side*.46,.0,.371)*sin(PI*extend)
	p.paw(side,level,Vector3(61.+29.*post,side*(47.-115.*u),-14.*side*(1.-post)),ready,.16*post)
	p.paw(-side,Vector3(-side*2.77,3.364,.861),Vector3(-9.,side*29.,side*16.),ready)
	p.lift = -.27*post+.177*ready
	p.weight = Vector3(.32*side*post,.0,.121*post)
	p.chest = Vector3(9.*post,-side*14.*post,-side*8.14*post)
	p.nod = Vector3(-4.*post,side*6.*ready,side*7.06*post)
	p.glower = lerpf(p.glower,1.,ready)
	p.mouth = (11.+22.*sin(u*PI))*post


func _roar(p: RoyalPose, t: float) -> void:
	var wind := smoothstep(.0,due*.631,t)*(1.-smoothstep(due+hold+.33,length,t))
	var blow := .0
	for n in count:
		var at := t-due-n*gap
		blow = maxf(blow,smoothstep(-.21,.0,at)*(1.-smoothstep(.175,.625,at)))
	p.both(2.94+.811*blow,3.34+.22*blow,1.83-.74*blow,
			Vector3(4.-5.*blow,-63.+76.*blow,-27.+17.*blow),wind)
	p.chest = Vector3(-9.41*wind+19.2*blow,.0,1.81*side*wind)
	p.mouth = 4.*wind+39.*blow
	p.nod = Vector3(-14.*wind+6.81*blow,.0,2.16*side*blow)
	p.glower = lerpf(p.glower,1.,wind)
	p.close = .84*blow
	p.lift = .239*wind - .376*blow
	p.weight.z = .197*blow
	p.pant = .83*wind


func _shower(p: RoyalPose, t: float) -> void:
	var summon := smoothstep(.0,.91*due,t)*(1.-smoothstep(due+hold+.173,length-.234,t))
	var wish := .0
	for n in count:
		var at := t-due-n*gap
		wish = maxf(wish,smoothstep(-.137,.0,at)*(1.-smoothstep(.04,.314,at)))
	p.salute = 1.33*summon
	p.nod = Vector3(-19.*summon-4.97*wish,.0,-side*7.5*summon)
	p.chest.x = -3.*summon
	p.lift = .146*summon+.156*wish
	p.smile = .74*summon
	p.close = .126*wish
	p.mouth = 26.*summon+14.*wish
	p.glower *= 1.-summon
	p.dazzle = .378*wish


func _bow(p: RoyalPose, t: float) -> void:
	var wind := smoothstep(.0,due*.433,t)
	var tip := smoothstep(.626,1.,t/due)
	var back := wind*(1.-tip)
	var star := smoothstep(due,due+hold,t)
	var land := maxf(.0,t-due)
	p.bow = tip
	p.open = star
	p.dazed = star
	p.both(3.76,4.47,.98,Vector3(17.,36.,-23.),wind)
	p.glower *= 1.-wind
	p.lift = .416*back
	p.tease = .46*side*back
	p.mouth = 37.*back
	p.nod.x = -16.5*back
	p.chest.x = -15.3*back
	p.astonished = back
	p.bounce = -.218*sin(land*24.)*exp(-land*8.3)
	p.close = tip
	p.flash = .14*exp(-land*9.)*tip


func _rise(p: RoyalPose, t: float) -> void:
	var u := clampf((t-due)/tail,.0,1.)
	p.bow = 1.-smoothstep(.0,.68,u)
	p.open = 1.-smoothstep(.0,due,t)
	p.dazed = 1.-smoothstep(.0,due,t)
	p.lift = .238*sin(PI*u)
	p.flinch = .6*sin(PI*u)
	p.chest.x = -14.*sin(PI*u)
	p.nod.x = -9.75*sin(PI*u)
	p.both(3.54,3.89,1.76,Vector3(12.,.0,-26.),1.-smoothstep(.57,1.,u))
	p.mouth = 21.*sin(PI*u)


func _tear(p: RoyalPose, t: float) -> void:
	var u := t/due
	var lean := smoothstep(.0,.382,u)
	var lift := smoothstep(.071,.55,u)
	var bang := smoothstep(.854,1.,u)
	var leave := 1.-smoothstep(due+hold,length,t)
	var impact := (1.-smoothstep(.0,.242,t-due)) * smoothstep(due-.065,due,t)
	var raise := lift*(1.-bang)
	p.bow = 1.-lean
	p.open = 1.-smoothstep(.0,.12,u)
	p.dazed = p.open
	p.glower = lerpf(p.glower,1.,leave)
	p.nod = Vector3(-14.*raise,3.74*sin(PI*lean),3.*sin(PI*lean))
	p.both(3.226+.73*raise,lerpf(5.486,.805,bang),lerpf(.67,2.072,bang),
			Vector3(13.+77.*bang,.0,-22.*(1.-bang)),leave,impact)
	p.lift = (.26-.43*bang)*leave
	p.bounce = -.16*impact
	p.chest.x = -9.*raise+11.*bang*leave
	p.mouth = 33.*leave
	p.close = .86*impact
	p.pant = raise
	p.flash = .192*impact


## The stolen crown makes one last revolution. The king shrinks to his
## real size before it comes down, so it ends up over his eyes.
func _unravel(p: RoyalPose, t: float) -> void:
	var start := t-due
	var air := clampf(start/hold,.0,1.)
	var launch := smoothstep(.0,.36,air)
	var shrink := smoothstep(.06,.68,air)
	var fall_back := smoothstep(.72,1.,air)
	var after := maxf(.0,start-hold)
	var daze := 1.-smoothstep(.0,.38,air)
	var foot := sin(PI*air)
	p.glower = .0
	p.bow = 1.-launch
	p.both(3.67,4.39,1.27,Vector3(-4.,7.,-39.),1.-smoothstep(.68,.96,air))
	p.salute = .146*fall_back
	p.tall = 1.-.691*shrink
	p.tumble.y = 2.06*4.*air*(1.-air) + _hop(after,.389,.318)
	p.chest.x = -16.16*foot
	p.nod.x = -18.*foot-21.5*fall_back*(1.-smoothstep(.185,.44,after))
	p.nod.z = 14.*sin(PI*air*2.)+6.*sin(17.*after)*exp(-after*3.36)
	p.bounce = -.08*sin(air*TAU)
	p.open = 1.-smoothstep(.13,.61,air)
	p.dazed = daze
	p.tease = -fall_back
	p.mouth = 37.*foot+21.*fall_back
	p.astonished = 1.-daze
	p.close = .89*(1.-smoothstep(.0,.178,after))*fall_back
	p.hit = 1.-smoothstep(.0,due,t)
	p.flash = .424*(1.-smoothstep(.0,.419,t))+.516*sin(PI*shrink)
	var flight := clampf(start/(hold+.441),.0,1.)
	var end := maxf(.0,start-hold-.441)
	var swing := smoothstep(.0,1.,flight)
	var drop := Vector3(.0,1.411,.114)
	var peak := 4.*flight*(1.-flight)
	p.loosen = smoothstep(.0,.087,start)
	p.crown_position = Vector3(.0,1.461,4.16).lerp(drop,flight)
	p.crown_position += Vector3(-.373*peak,7.65*peak+_hop(end,.276,.181),.0)
	p.crown_angles = Vector3(121.-481.*swing,66.*peak,-10.*swing+17.*sin(end*21.3)*exp(-end*4.17))
	p.crown_size = 1.-.461*smoothstep(.42,.994,flight)
	p.flinch = smoothstep(.917,1.,flight)*(1.-smoothstep(.04,.36,end))
	p.nod.x += p.flinch*12.71


## Only at the live results. He's lost the match, but he wouldn't
## miss the party. Tip up one side of the crown and wave a paw.
func peek(t: float, clock: float) -> RoyalPose:
	var p := picture(length,clock)
	var reach := smoothstep(.025,.391,t)
	var lift := smoothstep(.322,.773,t)
	var wobble := maxf(.0,t-.606)
	var bob := .073*sin(wobble*17.56)*exp(-wobble*4.38)
	var wave := smoothstep(.921,1.326,t)
	var hello := sin((t-1.326)*11.66)
	var grin := smoothstep(1.183,1.634,t)
	p.close = .81*smoothstep(.241,.366,t)*(1.-smoothstep(.41,.54,t))
	p.crown_position += Vector3(-.052,.234,-.013)*lift+Vector3.UP*bob
	p.crown_angles.z += 21.*lift+35.*bob
	p.nod += Vector3(-5.*lift-3.6*wave*hello,9.66*lift,-10.4*lift)
	p.paw(1.,Vector3(1.908,3.224+1.117*lift+bob/.309,1.936),Vector3(-18.,-11.,28.),reach)
	p.paw(-1.,Vector3(-2.54-.42*hello,4.133+.116*hello,1.59),Vector3(-5.,16.,12.+30.*hello),wave)
	p.mouth += -15.*reach + 21.*grin
	p.smile = grin
	p.tease = -1.+1.34*lift
	p.astonished = 1.-grin
	return p


func _hop(s: float, interval: float, height: float) -> float:
	var u := clampf(s/interval,.0,1.)
	return height*4.*u*(1.-u)


## Signed distance to the cushion under his chin and to the two mitts.
## Same profile as bow() in seal.gdshader. Anything beyond it is safe.
func bow_gap(point: Vector3) -> float:
	var v := point.rotated(Vector3.UP,-facing)
	var q := Vector2(absf(v.x),v.z)
	var head := q.distance_to(Vector2(.0,2.49))-2.184
	var jewel := q.distance_to(Vector2(.0,4.71))-.995
	var paw := q.distance_to(Vector2(2.968,3.616))-1.287
	return minf(head,minf(jewel,paw))


func sweep_gap(point: Vector3) -> float:
	var angle := clampf(angle_difference(facing,atan2(point.x,point.z)),-SWING,SWING)
	var near := RosetteDeck.polar(facing+angle,radius)
	return near.distance_to(point.slide(Vector3.UP))-MITT


func time_of_sweep(point: Vector3) -> float:
	var angle := clampf(angle_difference(facing,atan2(point.x,point.z)),-SWING,SWING)
	return due + hold * (.5-.5*angle*side/SWING)
