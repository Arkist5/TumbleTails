class_name FlurryMove
## One committed move of the yeti. The spot, the shadow, the contact and the
## pose all come from the same choice, so a dodge is never chased.
## A pose is plain numbers; Flurry turns them into fur.

enum Kind { GREET, LEAP, THROW, TIP, SLIDE, DAZED, RISE, SHAKE, SURRENDER }

const STAND := 7.6
const EDGE := 11.7
const FLAT := 2.35
const BELLY := 1.95
const RING_FROM := 2.0
const RING_TO := 27.0
const RING_DEPTH := .28
const SPLAT := 1.55
## Nothing heavy ever lands sooner than this.
const TELL := 1.2

var kind: Kind
var act: int
var hard: bool
var start: Vector3
var goal: Vector3
var from_yaw: float
var yaw: float
var due := .0
var hold := .0
var tail := .0
var length := .0
var speed := 9.4
var count := 1
var gap := .0
var flight := .0
var side := 1.
## A short daze after hitting the snowbank, a long one from a giant ball.
var brief := false


func _init(which: Kind, stage: int, expert: bool, here: Vector3, target: Vector3, facing: float, hand := 1.) -> void:
	kind = which
	act = stage
	hard = expert
	start = here.slide(Vector3.UP)
	goal = target.slide(Vector3.UP)
	from_yaw = facing
	side = hand
	var pace := (.84 if hard else 1.)*(1.-.06*act)
	var way := goal-start
	yaw = atan2(way.x,way.z) if way.length_squared()>.2 else facing
	match kind:
		Kind.GREET:
			due = .9
			tail = 1.0
		Kind.LEAP:
			goal = goal.limit_length(STAND)
			due = maxf(TELL,1.55*pace)
			hold = .2
			speed = (9.2 if not hard else 10.8)+.6*act
			tail = 1.25*pace
		Kind.THROW:
			count = 3+int(act>0)+int(hard)
			due = .85*pace
			gap = .62*pace
			flight = (1.35 if not hard else 1.15)-.05*act
			hold = gap*(count-1)
			tail = flight+.25
		Kind.TIP:
			# Leap to the lip of the ice, then drop his weight on it.
			goal = goal.normalized()*EDGE if goal.length_squared()>.2 else Vector3.BACK*EDGE
			yaw = atan2(goal.x-start.x,goal.z-start.z)
			due = maxf(TELL,1.5*pace)
			hold = 3.1+.35*act
			tail = .8
		Kind.SLIDE:
			due = maxf(TELL,1.45*pace)
			# Aim through the crew and finish at the snowbank behind them.
			var line := goal-start
			line = line.normalized() if line.length_squared()>.2 else Vector3.BACK
			var b := start.dot(line)
			goal = start+line*(-b+sqrt(maxf(.1,b*b-start.length_squared()+EDGE*EDGE)))
			yaw = atan2(line.x,line.z)
			hold = maxf(.45,start.distance_to(goal)/(15.5 if not hard else 18.5))
			tail = .3
		Kind.DAZED:
			due = .34
			tail = 3.5 if not hard else 2.8
		Kind.RISE:
			due = .3
			tail = .55*pace
		Kind.SHAKE:
			due = 1.7
			hold = .5
			tail = 1.35
		Kind.SURRENDER:
			due = .55
			hold = 1.5
			tail = 1.7
	length = due+hold+tail


func shorten() -> FlurryMove:
	brief = true
	tail = 1.9 if not hard else 1.55
	length = due+tail
	return self


func window(t: float) -> bool:
	return kind==Kind.DAZED and t>=due and t<length-.12


## Up in the air, nothing reaches him.
func aloft(t: float) -> bool:
	return kind in [Kind.LEAP,Kind.TIP] and t>due*.36 and t<due


func ring_at(t: float) -> float:
	return RING_FROM+(t-due)*speed


## Low side of the globe, zero to one. A later act rocks it back again.
func tilt(t: float) -> Vector3:
	if kind!=Kind.TIP or t<due:
		return Vector3.ZERO
	var s := (t-due)/hold
	var way := goal.normalized()
	var amount := smoothstep(.0,.16,s)*(1.-smoothstep(.86,1.,s))
	if act>0:
		amount = sin(clampf(s,.0,1.)*TAU*.75)*(1.-smoothstep(.93,1.,s))
	return way*amount


func spot(t: float) -> Vector3:
	match kind:
		Kind.LEAP, Kind.TIP:
			var u := clampf((t/due-.36)/.64,.0,1.)
			return start.lerp(goal,u)+Vector3.UP*4.*u*(1.-u)*5.4
		Kind.SLIDE:
			var u := clampf((t-due)/hold,.0,1.)
			return start.lerp(goal,u)
	return start


## [p] holds: at, yaw, lean, roll, nod, look, jaw, brow, lids, squash, bounce,
## left and right paw offsets from rest, paw pitch, belly (lying down), daze, open.
func picture(t: float, clock: float) -> Dictionary:
	var breath := sin(clock*2.9)
	var p := {
		at = spot(t), yaw = lerp_angle(from_yaw,yaw,smoothstep(.0,.32,t)), lean = 2.*breath, roll = 1.2*sin(clock*1.7),
		nod = 1.5*breath, look = .0, jaw = 6.+2.*breath, brow = .55, lids = .0, squash = .02*breath, bounce = .0,
		left = Vector3(.0,.10*breath,.0), right = Vector3(.0,.10*sin(clock*2.9+.7),.0), pitch = .0,
		belly = .0, daze = .0, open = .0, step = .0,
	}
	match kind:
		Kind.GREET:
			var up := smoothstep(.1,.55,t)*(1.-smoothstep(1.25,1.9,t))
			p.left += Vector3(.5,3.3,.1)*up
			p.right += Vector3(-.5,3.3,.1)*up
			p.jaw += 26.*up
			p.nod -= 14.*up
			p.roll += 5.*sin(t*17.)*up
			p.brow = 1.
		Kind.LEAP, Kind.TIP:
			var crouch := smoothstep(.0,.26,t/due)*(1.-smoothstep(.33,.42,t/due))
			var air := smoothstep(.34,.46,t/due)*(1.-smoothstep(.9,1.,t/due))
			var land := smoothstep(due-.03,due+.03,t)*(1.-smoothstep(due+.12,due+.55,t))
			p.squash += .20*crouch-.12*air+.26*land
			p.lean += 13.*crouch-8.*air+15.*land
			var high := Vector3(.35,3.2,.3)*air+Vector3(.3,-.5,.5)*(crouch+land)
			p.left += high
			p.right += high*Vector3(-1.,1.,1.)
			p.jaw += 22.*air+8.*land
			p.brow = 1.
			p.step = air
			if kind==Kind.TIP and t>due:
				# He bounces on the lip, leaning out, thoroughly pleased.
				var rock := (1.-smoothstep(due+hold,length,t))
				var beat := absf(sin((t-due)*4.6))
				p.at += Vector3.UP*.5*beat*rock
				p.squash += .10*(1.-beat)*rock
				p.yaw = lerp_angle(yaw,yaw+PI,smoothstep(due,due+.4,t))
				p.left += Vector3(.5,2.4+.5*beat,.0)*rock
				p.right += Vector3(-.5,2.4+.5*beat,.0)*rock
				p.jaw = 24.*rock
				p.lids = .45*rock
				p.brow = .1
		Kind.THROW:
			var n := clampi(floori((t-due)/gap+.62),0,count-1)
			var at := t-due-gap*n
			var hand := side if n%2==0 else -side
			var wind := smoothstep(-.36,-.12,at)*(1.-smoothstep(-.05,.05,at))
			var out := smoothstep(-.06,.03,at)*(1.-smoothstep(.10,.30,at))
			var reach := Vector3(.4*hand,3.9,-1.2)*wind+Vector3(-.5*hand,2.3,2.1)*out
			if hand>.0:
				p.left += reach
			else:
				p.right += reach
			p.lean += -10.*wind+15.*out
			p.roll += hand*(-7.*wind+6.*out)
			p.jaw += 18.*out
			p.brow = .9
		Kind.SLIDE:
			var wind := smoothstep(.0,.35,t/due)*(1.-smoothstep(.82,.98,t/due))
			var down := smoothstep(.84,1.02,t/due)
			p.lean = lerpf(-14.*wind,84.,down)
			p.belly = down
			p.squash += .10*wind
			p.at += Vector3.BACK.rotated(Vector3.UP,yaw)*(-.55*wind)+Vector3.UP*1.1*sin(PI*smoothstep(.80,1.04,t/due))
			p.left += Vector3(.6,1.6,-.4)*wind+Vector3(.1,1.4,2.6)*down
			p.right += Vector3(-.6,1.6,-.4)*wind+Vector3(-.1,1.4,2.6)*down
			p.nod = -58.*down
			p.jaw = 14.+20.*down
			p.brow = 1.-.7*down
			p.step = wind
		Kind.DAZED:
			var sit := smoothstep(.0,due,t)*(1.-smoothstep(length-.28,length,t))
			var bump := exp(-7.*maxf(.0,t-due))*sin(maxf(.0,t-due)*24.)
			p.daze = sit
			p.open = smoothstep(due-.12,due+.06,t)*(1.-smoothstep(length-.2,length,t))
			# Sitting on his bottom, nose down where a plush can reach it.
			p.lean += 27.*sit
			p.nod += 23.*sit
			p.squash += .15*sit+.07*bump
			p.roll += (7.*sin(clock*4.1))*sit
			p.look = 14.*sin(clock*4.1+.6)*sit
			p.left += Vector3(.35,-.75,.5)*sit
			p.right += Vector3(-.35,-.75,.5)*sit
			p.jaw = 17.+5.*sin(clock*6.)
			p.lids = .38*sit
			p.brow = -.6*sit
		Kind.RISE:
			var shrug := sin(PI*clampf(t/length,.0,1.))
			p.roll += 6.*sin(t*34.)*shrug
			p.squash -= .08*shrug
			p.brow = 1.
		Kind.SHAKE:
			var gather := smoothstep(.0,.35,t/due)*(1.-smoothstep(due-.12,due,t))
			var jolt := smoothstep(due-.08,due+.02,t)*(1.-smoothstep(due+hold,length,t))
			p.left += Vector3(.55,3.5,.2)*gather+Vector3(.4,-.9,1.)*jolt
			p.right += Vector3(-.55,3.5,.2)*gather+Vector3(-.4,-.9,1.)*jolt
			p.roll += 8.*sin(t*29.)*gather
			p.squash += -.09*gather+.24*jolt
			p.nod -= 18.*gather
			p.jaw += 30.*gather
			p.brow = 1.
		Kind.SURRENDER:
			var sit := smoothstep(.0,due,t)
			var glad := smoothstep(due+.45,due+1.1,t)
			p.squash += .13*sit+.05*sin(t*15.)*glad
			p.lean += 8.*sit*(1.-glad)
			p.nod += 20.*sit*(1.-glad)-12.*glad
			p.left += Vector3(.4,3.2+.4*sin(t*11.),.0)*glad
			p.right += Vector3(-.4,3.2+.4*sin(t*11.+1.6),.0)*glad
			p.jaw = 10.+22.*glad
			p.lids = lerpf(.3,.95,glad)
			p.brow = -1.*sit
			p.roll += 6.*sin(t*8.)*glad
	return p
