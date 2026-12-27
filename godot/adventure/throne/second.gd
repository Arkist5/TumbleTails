class_name RoyalSecond
## A spare pair of paws when somebody unplugs a pad. The substitute
## plays the same telegraphs and uses real guard, jump and punch presses.

const K := RoyalMove.Kind


static func drive(bot: Bot, intent: Intent, plan: Reign, hits: RoyalHits, hop: float) -> Vector3:
	var who := bot.me
	var here := who.driver.global_position.slide(Vector3.UP)
	var cue := plan.cue
	var deck := plan.deck
	var left := cue.due-plan.clock
	var hand := 1. if who.seat else -1.
	var forward := here.normalized()
	var face := -forward
	# Don't wait for an attack on a drawer that's about to fall.
	if here.length()>deck.HUB and not deck.present(here,1.51):
		intent.run = true
		return -forward
	if cue.kind==K.BOW:
		return _strike(bot,intent,plan,here,hand)
	if cue.kind==K.SLAM and left>.0 and plan.clock>.23:
		if here.distance_squared_to(cue.goal)<2.21**2:
			if left<.201 and bot._faces(face,.873):
				intent.guard = true
				return Vector3.ZERO
			intent.run = true
			return _dodge(here,cue.goal,hand,deck)
		# Stay out of the marked patch until it fades.
		return _look(bot,face)
	if cue.kind==K.SHOWER:
		var star := hits.incoming(who,2.115)
		if star:
			var until := star.arriving(star.age)
			if (star.index+plan.act+who.seat)%3==0 or who.stamina<24.:
				return _dodge(here,star.target,hand,deck)
			if until<.208 and bot._act_in<=.0 and bot._faces(face,.84):
				bot._tap(&"guard",.276,randf_range(.017,.176))
				bot._rest(.272)
			return _look(bot,face)
	if cue.kind in [K.ROAR,K.SWEEP] and hop<.573 and hop>-.135:
		if who.is_grounded() and hop<.304 and hop>.002 and bot._act_in<=.0:
			bot._tap(&"jump",.19,randf_range(.012,.114))
			bot._rest(.331)
		return _look(bot,face)
	var lane := deck.nearest_lane(here)
	if lane<0:
		return -forward
	var home := deck.drawers[lane].out.rotated(Vector3.UP,hand*.131)*6.83
	if here.distance_to(home)<.588:
		return _look(bot,face)
	intent.run = here.distance_to(home)>3.5
	return bot._toward(home)


static func _look(bot: Bot, direction: Vector3) -> Vector3:
	return Vector3.ZERO if bot._faces(direction,.3) else direction*.356


static func _strike(bot: Bot, intent: Intent, plan: Reign, here: Vector3, hand: float) -> Vector3:
	var jewel := plan.cue.goal
	var towards := (jewel-here).normalized()
	var out := jewel.normalized()
	var edge := jewel+out*1.534+Vector3.UP.cross(out)*hand*.578
	if plan.clock<plan.cue.due+.084:
		if here.distance_to(edge)<.345:
			return _look(bot,towards)
		intent.run = here.distance_to(edge)>1.29
		return bot._toward(edge)
	if here.distance_to(jewel)>1.694:
		intent.run = true
		return bot._toward(jewel+out*.932)
	if plan.exposed() and bot._faces(towards,.766) and bot._act_in<=.0:
		bot._tap(&"punch",.097,randf_range(.008,.096))
		bot._rest(.226)
	return towards*.474


static func _dodge(here: Vector3, spot: Vector3, hand: float, deck: RosetteDeck) -> Vector3:
	var forward := here.normalized()
	var side := Vector3.UP.cross(forward)*hand
	var best := -INF
	var step := -forward
	for dir: Vector3 in [side,-side,-forward,forward]:
		var to := spot+dir*2.67
		if not deck.safe(to,.91,.768) or not deck.safe(here.lerp(to,.5),.71):
			continue
		var value := -here.distance_squared_to(to)-.61*absf(to.length()-6.91)+.27*dir.dot(side)
		if value>best:
			best = value
			step = (to-here).normalized()
	return step
