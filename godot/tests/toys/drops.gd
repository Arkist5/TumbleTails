extends ToyRig
## When and where toys come down, and that nothing stays behind.

var drops: ToyDrops


func run() -> void:
	limit = 400.0
	await scene()
	drops = ToyDrops.new()
	world.add_child(drops)
	fighter(Vector3(-3, 0, 0))
	await step(0.2)
	await _timing()
	await _marks()
	await _snatched()
	await _clean()
	done()


func _timing() -> void:
	Bus.round_started.emit(1)
	var times: Array[float] = []
	var most := [0]
	var seen := {}
	await step(75.0, func(t: float) -> void:
		var free := 0
		for toy in Toy.all:
			if not seen.has(toy.get_instance_id()):
				seen[toy.get_instance_id()] = toy.kind
				times.append(t)
			free += int(toy.is_free())
		most[0] = maxi(most[0], free))
	var gaps: Array[float] = []
	for i in range(1, times.size()):
		gaps.append(snappedf(times[i] - times[i - 1], 0.1))
	check(times[0] >= 6.0 and times[0] <= 9.5, "nothing in the first %.1f s" % times[0])
	check(gaps.min() >= 9.5, "then one every %s s" % [gaps])
	check(most[0] <= ToyTuning.MOST_LOOSE, "at most %d loose at once" % most[0])
	check(seen.values().slice(0, 7).size() == _unique(seen.values().slice(0, 7)), "all different: %s" % [seen.values()])


func _unique(list: Array) -> int:
	var got := {}
	for item in list:
		got[item] = true
	return got.size()


func _marks() -> void:
	Bus.round_ended.emit(null)
	await step(1.0)
	Bus.round_started.emit(2)
	var toy := drops.send(&"pie", Vector3(2, 0, 2))
	await step(1.0)
	check(toy.where == Toy.Where.FALLING and toy.global_position.y > 3.0, "it takes its time")
	await step(3.0)
	check(toy.where == Toy.Where.LOOSE and toy.global_position.distance_to(Vector3(2, 0, 2)) < 0.8, "and lands on its mark")


func _snatched() -> void:
	var f := Fighter.all[0]
	var toy := drops.send(&"glove", f.global_position + f.forward() * 0.4)
	await step(4.0, func(t: float) -> void: f.intent.grab = f.hand.toy == null and fmod(t, 0.2) < 0.1)
	check(f.hand.toy == toy, "caught out of the air")


func _clean() -> void:
	drops.send(&"mallet", Vector3(2, 0, -2))
	await step(1.0)
	Bus.round_ended.emit(null)
	await step(1.5)
	check(Toy.all.is_empty() and get_tree().get_nodes_in_group(&"toy_bits").is_empty() and Fighter.all[0].hand.toy == null, "all gone when the round is decided")
	check(drops.get_children().filter(func(node: Node) -> bool: return node is ToyChute).is_empty(), "hankies too")
	await step(20.0)
	check(Toy.all.is_empty(), "and none come between rounds")
