class_name BaySchedule
extends RefCounted
## Three waves with a brief calm at the start of each. A single crew
## member has enough time to run from either end. In pairs, the last
## wave asks the crew to cover opposite sides at the same time.

var orders: Array[Vector3] = []
var wave := 0
var launched := 0
var _next := .0
var _period := 30.
var _hard := false
var _last := [-1,-1]
var _dice := RandomNumberGenerator.new()


func begin(seconds: float, tough: bool, duo: bool) -> void:
	orders.clear()
	_hard = tough
	_period = seconds/3.
	_dice.seed = randi()
	_last = [-1,-1]
	_next = 0.
	wave = 0
	launched = 0
	var crews: Array = [6,8,10] if tough and duo else [5,6,7] if tough else [4,5,6] if duo else [3,4,5]
	var side := 0
	for i in 3:
		var first := 5.89 if i==0 else 1.21
		var last := _period - (5.93 if i == 0 else 4.88)
		var count: int = crews[i]
		var jaws := true
		for beat in count:
			var time := lerpf(first,last,float(beat)/(count-1.))
			if beat > 0 and beat < count-1:
				time += _dice.randf_range(-.51,.51)
				if duo and i == 2 and beat%2 == 1:
					time -= 1.2
			if beat > 0 and (beat == 1 or _dice.randf() < .72):
				jaws = not jaws
			orders.append(Vector3(time+_period*i,side,1. if jaws else 0.))
			side = 1-side


func next(elapsed: float, fleet: Anchorage) -> BayAttack:
	wave = mini(2,int(elapsed/_period))
	if launched >= orders.size() or elapsed < _next:
		return null
	var order := orders[launched]
	if elapsed < order.x:
		return null
	var side := int(order.y)
	var attack := fleet.attacks[2*side+int(order.z)]
	if not attack.available():
		attack = fleet.attacks[2*side+1-int(order.z)]
	if not attack.available():
		_next = elapsed+.21
		return null
	var slot := _choose(fleet,side)
	if slot < 0:
		_next = elapsed+.25
		return null
	var lead := (4.22 if _hard else 5.21) - .47*wave
	if launched == 0:
		lead += .53
	attack.order(slot,lead)
	fleet.pumps[slot].danger = attack
	_last[side] = slot
	launched += 1
	return attack


func _choose(fleet: Anchorage, side: int) -> int:
	var best := -1
	var highest := -INF
	for step in 3:
		var id := step+3*side
		var pump := fleet.pumps[id]
		if pump.danger and pump.danger.incoming():
			continue
		var rating := _dice.randf()
		if not pump.broken:
			rating += 3.
		if id != _last[side]:
			rating += 1.1
		if pump.rescue > .0:
			rating -= 1.
		if rating > highest:
			best = id
			highest = rating
	return best
