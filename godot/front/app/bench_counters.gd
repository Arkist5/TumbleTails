extends Node
## Only constructed by "bench counters". Measure the game while it is playing.
## Time from physics_frame to this last node is the script phase of a tick.
## Between ticks in the same frame we can also measure the full tick with
## physics and engine work, excluding the wait for a new frame on the display.

var _tick_start := 0
var _last_frame := -1
var _frame_start := 0
var _frame_spans := PackedFloat32Array()
var _samples := 0
var _tick := PackedFloat32Array()
var _scripts := PackedFloat32Array()
var _picture := PackedFloat32Array()
var _render := PackedFloat32Array()
var _gpu := PackedFloat32Array()
var _draws := PackedFloat32Array()
var _triangles := PackedFloat32Array()


func _ready() -> void:
	process_priority = 1000000
	process_physics_priority = 1000000
	# With a fixed detail setting, Steady would normally leave timing off.
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
	for pane in Pane.now:
		RenderingServer.viewport_set_measure_render_time(pane.camera.get_viewport().get_viewport_rid(), true)
	get_tree().physics_frame.connect(_early_tick)
	get_tree().process_frame.connect(_early_picture)


func _early_tick() -> void:
	var now := Time.get_ticks_usec()
	var frame := Engine.get_process_frames()
	if _last_frame == frame:
		_tick.append((now - _tick_start) * 0.001)
	_tick_start = now
	_last_frame = frame


func _physics_process(_delta: float) -> void:
	if _tick_start:
		_scripts.append((Time.get_ticks_usec() - _tick_start) * 0.001)


func _early_picture() -> void:
	var now := Time.get_ticks_usec()
	if _frame_start:
		# Main-loop delta may be smoothed at vsync or capped on a very
		# long hitch. Also measure the actual spacing of the frame starts.
		_frame_spans.append((now - _frame_start) * 0.001)
	_frame_start = now


func _process(_delta: float) -> void:
	if _frame_start:
		_picture.append((Time.get_ticks_usec() - _frame_start) * 0.001)
	_samples += 1
	if _samples % 3 != 0:
		return
	var view := get_viewport().get_viewport_rid()
	var cpu := RenderingServer.viewport_get_measured_render_time_cpu(view)
	var gpu := RenderingServer.viewport_get_measured_render_time_gpu(view)
	for pane in Pane.now:
		var half := pane.camera.get_viewport().get_viewport_rid()
		cpu += RenderingServer.viewport_get_measured_render_time_cpu(half)
		gpu += RenderingServer.viewport_get_measured_render_time_gpu(half)
	_render.append(cpu)
	_gpu.append(gpu)
	_draws.append(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
	_triangles.append(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME) * 0.001)


static func _range(row: PackedFloat32Array, times := true) -> String:
	if row.is_empty():
		return "-"
	row.sort()
	var format := "%.2f/%.2f" if times else "%.0f/%.0f"
	return format % [row[row.size() / 2], row[int(row.size() * 0.95)]]


func frame_spacing() -> String:
	var count := _frame_spans.size()
	if count == 0:
		return "No complete frame intervals"
	var total := 0.0
	var dropped := 0
	for span in _frame_spans:
		total += span
		if span > 33.4:
			dropped += 1
	_frame_spans.sort()
	return "Wall clock %d intervals in %.2f s, %.2f fps. Median/p95/p99/max %.2f/%.2f/%.2f/%.2f ms, %d over 33.4 ms" % [
		count, total * 0.001, count * 1000.0 / maxf(total, 0.001), _frame_spans[count / 2],
		_frame_spans[int(count * 0.95)], _frame_spans[int(count * 0.99)], _frame_spans[-1], dropped]


func report() -> String:
	return "median/p95 ms, whole tick %s, tick scripts %s, frame scripts %s, CPU draw %s, GPU %s. Draws %s, primitives (k) %s" % [
		_range(_tick), _range(_scripts), _range(_picture), _range(_render), _range(_gpu),
		_range(_draws, false), _range(_triangles, false)]
