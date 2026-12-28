class_name Wipe
extends ColorRect
## Covers the screen, lets something change behind it, and leaves.

const IN := 0.3
const OUT := 0.34

var busy := false
var _print: SubViewport


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	# The outgoing controls still exist under the travel ticket. Consume
	# clicks for exactly the interval in which the menu ignores pad input.
	mouse_filter = Control.MOUSE_FILTER_STOP
	process_mode = Node.PROCESS_MODE_ALWAYS
	z_index = 100
	material = ShaderMaterial.new()
	material.shader = load("res://front/ui/wipe.gdshader")
	hide()


func swap(change: Callable, ticket: Control = null) -> void:
	if busy:
		if ticket:
			ticket.free()
		return
	busy = true
	show()
	if ticket:
		_stamp(ticket)
	material.set_shader_parameter(&"aspect", size.x / maxf(1.0, size.y))
	material.set_shader_parameter(&"leaving", 0.0)
	await _run(0.0, 1.0, IN)
	# Send a completely covered frame before blocking on the arena.
	if _print:
		await get_tree().process_frame
	await change.call()
	# Two frames for the new scene to draw its first picture behind the curtain.
	await get_tree().process_frame
	await get_tree().process_frame
	material.set_shader_parameter(&"leaving", 1.0)
	await _run(1.0, 0.0, OUT)
	hide()
	if _print:
		material.set_shader_parameter(&"stamped", 0.)
		material.set_shader_parameter(&"ticket", null)
		_print.queue_free()
		_print = null
	busy = false


## One draw of a small flat design, clipped by the same scallops as the
## cloth. No extra 3D world and no redraw while a new map is warming up.
func _stamp(ticket: Control) -> void:
	_print = SubViewport.new()
	_print.size = Vector2i(ticket.size)
	_print.disable_3d = true
	_print.gui_disable_input = true
	_print.transparent_bg = true
	_print.render_target_update_mode = SubViewport.UPDATE_ONCE
	_print.add_child(ticket)
	add_child(_print)
	material.set_shader_parameter(&"ticket", _print.get_texture())
	material.set_shader_parameter(&"stamped", 1.)


func _run(from: float, to: float, seconds: float) -> void:
	var t := 0.0
	while t < 1.0:
		material.set_shader_parameter(&"cover", lerpf(from, to, t * t * (3.0 - 2.0 * t)))
		await get_tree().process_frame
		# A long frame while loading must not skip the curtain's exit.
		t += minf(Tempo.real(get_process_delta_time()), 0.034) / seconds
	material.set_shader_parameter(&"cover", to)
