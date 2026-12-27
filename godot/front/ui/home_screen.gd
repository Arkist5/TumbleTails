class_name HomeScreen
extends Screen
## Two ways into the line-up, with collections and settings underneath.

const LEFT := 150.0

var book: StickerBook
var honours: Honours

var _brand := Brand.new()
var _buttons: Array[Chunky] = []


func _ready() -> void:
	add_child(_brand)
	for entry: Array in [
		["Play", Chunky.Style.GOLD, "play", &"lineup", Vector2(218, 128), 51],
		["Stickers", Chunky.Style.TEAL, "book", &"stickers", Vector2(248, 96), 37],
		["Settings", Chunky.Style.CREAM, "gear", &"settings", Vector2(248, 84), 34],
		["How to play", Chunky.Style.CREAM, "help", &"guide", Vector2(292, 84), 34],
		["Quit", Chunky.Style.CREAM, "power", &"quit", Vector2(560, 84), 34],
		["Trophies", Chunky.Style.TEAL, "trophy", &"honours", Vector2(292, 96), 37],
		["Adventure", Chunky.Style.CORAL, "compass", &"adventure", Vector2(316, 128), 43],
	]:
		var button := Chunky.new(entry[0], entry[1], entry[4], entry[2], entry[5])
		button.pressed.connect(func() -> void:
			sound.ui("ok", 0.7)
			leave.emit(entry[3]))
		_buttons.append(button)
		add_stop(button)


func open() -> void:
	at = 0
	super()
	_brand.clock = 0.0
	_brand.beat = sound.music.beat
	if book:
		_buttons[1].badge = book.fresh.size()
	if honours:
		_buttons[5].badge = honours.fresh.size()


func back(_device: Device) -> void:
	if at != 4:
		focus(4)


func _process(delta: float) -> void:
	super(delta)
	var offset_stage := (size - Vector2(1920, 1080)) * 0.5
	_brand.position = offset_stage + Vector2(LEFT - 90, 59.4)
	var y := offset_stage.y + 507.6
	for index: int in [0, 6, 1, 5, 2, 3, 4]:
		# Keep the two small buttons in each row in step.
		var row: int = [0, 1, 2, 2, 3, 1, 0][index]
		var offset := 244.0 if index == 6 else (268.0 if index in [3, 5] else 0.0)
		enter(_buttons[index], Vector2(offset_stage.x + LEFT + offset, y), Vector2(-780, 0), row + 3)
		if index not in [0, 1, 2]:
			y += _buttons[index].size.y + 24.0
	queue_redraw()


func _draw() -> void:
	var label := "Choose"
	if at == 6:
		label = "Adventure   •   Solo or co-op"
	elif at == 0:
		label = "Party games"
	hint_bar([[&"ok", label]])
	_devices()


## Who is ready to play, so a sleeping controller is noticed here and not in the fight.
func _devices() -> void:
	var count := players.pads.values().filter(func(pad: Device) -> bool: return pad.connected).size()
	var words := "2 controllers ready" if count >= 2 else ("1 controller ready" if count == 1 else "Keyboard ready")
	var wide := Look.strong.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, 28).x
	var x := size.x - wide - 70.0
	draw_texture_rect(Icons.get_icon("pad" if count else "keys", Color.WHITE), Rect2(x - 58, size.y - 78, 44, 44), false)
	_shadowed(Look.strong, Vector2(x, size.y - 46), words, 28)
