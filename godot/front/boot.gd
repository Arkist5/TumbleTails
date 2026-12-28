extends CanvasLayer
## The engine shows the PNG before the window is mapped. Some compositors
## clear that first frame. Paint the same cover in the live window and keep
## it there through the first frame of the 3D stage. No minimum wait.

const HOME := "res://front/main.tscn"
const COVER := "res://front/splash.png"

var _cloth: ShaderMaterial
var _pending: Node


func _ready() -> void:
	layer = 120
	process_mode = Node.PROCESS_MODE_ALWAYS
	var painted := DisplayServer.get_name() != "headless" and _cover()
	if painted:
		await get_tree().process_frame
		await get_tree().process_frame
	_enter.call_deferred(painted)


func _cover() -> bool:
	# The splash is always packed as a raw PNG by Godot. Reuse that copy.
	if not FileAccess.file_exists(COVER):
		return false
	var image := Image.new()
	if image.load_png_from_buffer(FileAccess.get_file_as_bytes(COVER)) != OK:
		return false
	_cloth = ShaderMaterial.new()
	_cloth.shader = preload("res://front/ui/wipe.gdshader")
	_cloth.set_shader_parameter(&"front", ProjectSettings.get_setting("application/boot_splash/bg_color"))
	_cloth.set_shader_parameter(&"cover", 1.)
	_cloth.set_shader_parameter(&"leaving", 1.)
	_cloth.set_shader_parameter(&"print_aspect", image.get_width() / float(image.get_height()))
	var mat := TextureRect.new()
	mat.material = _cloth
	# A click on the cover must never land on a button underneath it.
	mat.mouse_filter = Control.MOUSE_FILTER_STOP
	mat.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	mat.stretch_mode = TextureRect.STRETCH_SCALE
	mat.texture = ImageTexture.create_from_image(image)
	add_child(mat)
	mat.resized.connect(_fit.bind(mat))
	mat.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_fit(mat)
	return true


func _fit(mat: Control) -> void:
	_cloth.set_shader_parameter(&"aspect", maxf(1., mat.size.x) / maxf(1., mat.size.y))


func _enter(painted: bool) -> void:
	var tree := get_tree()
	var scene := load(HOME) as PackedScene
	_pending = scene.instantiate()
	var mode := tree.root.mode
	var extent := tree.root.size
	_pending.prepare_window(tree.root)
	if painted and tree.root.mode != mode:
		# Switching from a tiled window to the TV can clear the drawable
		# a second time. Let the compositor reply and repaint at that size.
		var limit := Time.get_ticks_msec() + 120
		while tree.root.size == extent and Time.get_ticks_msec() < limit:
			await tree.process_frame
		await tree.process_frame
		await tree.process_frame
	var home := _pending
	_pending = null
	tree.root.add_child(home)
	tree.current_scene = home
	if painted:
		# A first draw can take seconds on a cold GPU. The OS then delivers
		# a burst of presses made while there was no visible choice.
		home.players.set_process_input(false)
		await tree.process_frame
		await tree.process_frame
		var tween := create_tween()
		tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		tween.tween_property(_cloth, "shader_parameter/cover", 0., .285)
		await tween.finished
		if is_instance_valid(home):
			home.players.set_process_input(true)
	queue_free()


func _exit_tree() -> void:
	if _pending:
		_pending.free()
		_pending = null
