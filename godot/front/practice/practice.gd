extends Screen
## Practice belongs to the guide. Open the room only from Home, where
## there is no live match or shared team data. No sparring stats are saved.

const Room = preload("res://front/practice/ring.gd")
const Lesson = preload("res://front/practice/lesson.gd")
const Labels = preload("res://front/practice/labels.gd")

enum Page { PICKS, FIGHT, RETRY, PASSED }

var effects: Effects
var cover: Wipe
var room: Room
var drill: Lesson
var stage := Page.PICKS
var choice := 0
var earned := 0
var note := ""
var clock_in := .0
var _wait := .0
var _duo := false
var _salute := false
var _centre_first := false
var _labels := Labels.new()


func open() -> void:
	super()
	room = Room.new()
	add_child(room)
	drill = Lesson.new(room.cast,players)
	room.add_child(drill)
	drill.passed.connect(_won)
	drill.try_again.connect(_again)
	drill.out_of_bounds.connect(_away)
	sound.announcer.hush()
	choices()


func close() -> void:
	drill.stop()
	room.hide()
	room.process_mode = Node.PROCESS_MODE_DISABLED
	room.queue_free()
	room = null
	drill = null
	effects.clear()
	effects.bursts.wipe()
	sound.announcer.hush()
	players.settle()
	players.stand_all()
	super()


func choices(message := "") -> void:
	if stage != Page.PICKS:
		_centre_first = players.steering()
	players.stand_all()
	players.settle()
	_duo = false
	stage = Page.PICKS
	clock_in = .0
	note = message
	_wait = .0
	_positions()
	for i in 2:
		room.cast[i].facing = .71 if i==0 else -.71


func _positions() -> void:
	drill.prepare(choice)
	room.cast[1].is_bot = not _duo
	room.reset(Lesson.LIST[choice].gap)
	effects.clear()
	effects.bursts.wipe()


func begin(device: Device) -> void:
	players.stand_all()
	players.sit(0,device)
	_duo = false
	repeat()


func repeat() -> void:
	players.settle()
	_positions()
	clock_in = .0
	note = ""
	stage = Page.FIGHT
	_wait = .0
	drill.playing = true
	sound.ui("ok",.49,1.09)


func _won() -> void:
	if stage != Page.FIGHT:
		return
	earned |= 1 << choice
	clock_in = .0
	stage = Page.PASSED
	_centre_first = players.steering()
	_salute = false
	_wait = .79
	room.chime()
	effects.confetti(room.cast[0].center()+Vector3.UP*1.27,65,2.24)
	sound.ui("sticker",.64,1.11)
	players.buzz(0,.36,.07,.097)


## Give the collision room to play out. If the player stays to enjoy
## the result, bring both friends back for a little victory dance.
func _celebrate() -> void:
	_salute = true
	effects.clear()
	room.reset(2.216)
	for i in 2:
		var actor := room.cast[i]
		actor.facing = .246 if i==0 else -.246
		actor.intent.emote = 2 if i==0 or earned==63 else 1
		effects.poof(actor.center()-Vector3.UP*.49)
	if earned==63:
		effects.cannons(Vector3.UP*.8,99)


func _again(message: String) -> void:
	if stage != Page.FIGHT:
		return
	stage = Page.RETRY
	clock_in = .0
	drill.stop()
	note = message
	_wait = 1.43


func _away() -> void:
	_again("Back to your corners!")


func pair() -> bool:
	return _duo


func step(amount: int) -> void:
	choice = posmod(choice+amount,Lesson.LIST.size())
	choices()
	sound.ui("move",.51,1.036 if amount>0 else .93)


func press(action: StringName, device: Device) -> void:
	if not visible or cover.busy:
		return
	if _centre_first and action in [&"left",&"right",&"up",&"down"]:
		return
	if stage == Page.PICKS:
		match action:
			&"prev", &"left", &"up": step(-1)
			&"next", &"right", &"down": step(1)
			&"ok": begin(device)
			&"pause", &"back": back(device)
		return
	# B, Y, A and X all belong to the fighter while a drill is running.
	# Only Menu/Esc stops it. An idle second device can opt into free play.
	if action == &"pause":
		choices()
		return
	if players.seat_of(device)<0:
		if stage == Page.FIGHT and choice == Lesson.Kind.FREE and not _duo and action == &"ok":
			_duo = true
			players.sit(1,device)
			repeat()
		return
	if stage == Page.PASSED:
		if _wait>.0:
			return
		match action:
			&"ok":
				choice = mini(choice+1,Lesson.Kind.FREE)
				begin(device)
			&"alt": repeat()
			&"back": choices()
			&"left", &"prev": step(-1)
			&"right", &"next": step(1)
	elif action == &"prev":
		repeat()


func back(_device: Device) -> void:
	sound.ui("back",.47)
	leave.emit(&"leave_practice")


func _input(event: InputEvent) -> void:
	if not visible or cover.busy or not event is InputEventMouseButton or not event.pressed:
		return
	var click := event as InputEventMouseButton
	if click.button_index != MOUSE_BUTTON_LEFT:
		return
	var point: Vector2 = make_input_local(click).position
	var action := _labels.pick(self,point)
	if action == &"":
		return
	get_viewport().set_input_as_handled()
	press(action,players.seats[0] if players.seats[0] else players.halves[0])


func _process(delta: float) -> void:
	super(delta)
	if not drill:
		return
	var dt := Tempo.real(delta)
	clock_in += dt
	if _centre_first and not players.steering():
		_centre_first = false
	if stage != Page.PICKS:
		for device in players.seats:
			if device and not device.connected:
				choices("Controller disconnected. Choose a device to try again.")
				break
	_wait = maxf(.0,_wait-dt)
	if stage == Page.RETRY and _wait == .0:
		repeat()
	elif stage == Page.PASSED and clock_in>1.142 and not _salute:
		_celebrate()
	queue_redraw()


func _draw() -> void:
	if drill:
		_labels.draw(self)
