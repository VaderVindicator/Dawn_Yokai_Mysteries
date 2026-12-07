extends Node
## Diagnóstico local e opcional (build debug). Não altera a sessão nem preferências.
const MAX_FRAMES := 120000
const MAX_SECONDS := 900.0
const LONG_SEGMENT_SECONDS := 300.0
const LONG_SESSION_SECONDS := 3600.0
const FRAME_LIMIT_60 := 16.67
const FRAME_LIMIT_30 := 33.33
const SAMPLE_US := 500000
const ROOT := "user://diagnostics"
var recording := false
var started: int = 0
var last_frame: int = 0
var next_sample: int = 0
var marker := 0
var previous_scene := ""
var times := PackedFloat64Array()
var intervals := PackedFloat64Array()
var scenes := PackedStringArray()
var pauses := PackedInt32Array()
var markers := PackedInt32Array()
var switches := PackedInt32Array()
var monitors: Array[PackedStringArray] = []
var metadata: Dictionary = {}
var operations: Array[Dictionary] = []
var operations_dropped := 0
const MAX_OPERATIONS := 2048
var label: Label
var notice_until := 0
var collect_button: Button
var marker_button: Button
var folder_button: Button
var export_pending := false
var export_reason := ""
var export_folder := ""
var last_folder := ""
var mode_button: Button
var long_mode := false
var series_started := 0
var series_folder := ""
var series_part := 0
var segment_end := 0
var resume_after_export := false

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	# Não registrar atalhos de teclado: F8/F9 pertencem ao editor.
	if not SceneRouter.technical_enabled():
		set_process(false)
		return
	var layer := CanvasLayer.new()
	layer.layer = 210
	add_child(layer)
	var center := CenterContainer.new()
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center.theme = preload("res://assets/ui/dawn_theme.tres")
	layer.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	center.offset_top = 8
	center.offset_bottom = 54
	var bar := HBoxContainer.new()
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.add_theme_constant_override("separation", 8)
	center.add_child(bar)
	collect_button = _button(bar, "Iniciar diagnóstico", _toggle_collection)
	marker_button = _button(bar, "Marcar trecho", _mark)
	folder_button = _button(bar, "Abrir relatórios", _open_folder)
	mode_button = _button(bar, "Sessão longa: não", _toggle_long_mode)
	mode_button.tooltip_text = "Até 60 min, em partes de até 5 min. Exportações automáticas entre partes."
	folder_button.tooltip_text = ProjectSettings.globalize_path(ROOT)
	label = Label.new()
	label.theme = center.theme
	label.add_theme_font_size_override("font_size", 20)
	label.add_theme_color_override("font_color", Color("f0d5a2"))
	label.add_theme_color_override("font_shadow_color", Color.BLACK)
	label.add_theme_constant_override("shadow_offset_x", 2)
	label.add_theme_constant_override("shadow_offset_y", 2)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(label)
	label.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	label.offset_top = 56
	label.offset_bottom = 84
	label.hide()
	_update_buttons()

func _button(parent: Control, caption: String, callback: Callable) -> Button:
	var button := Button.new()
	button.text = caption
	button.add_theme_font_size_override("font_size", 20)
	button.custom_minimum_size = Vector2(210, 44)
	# Os controles técnicos não roubam o foco da interface de jogabilidade.
	button.focus_mode = Control.FOCUS_NONE
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	parent.add_child(button)
	button.pressed.connect(callback)
	return button

func _toggle_long_mode() -> void:
	if recording or export_pending:
		return
	long_mode = not long_mode
	mode_button.text = "Sessão longa: sim" if long_mode else "Sessão longa: não"
	_notice("Sessão longa: até 60 min, salvamento em partes." if long_mode else "Diagnóstico normal: até 15 min.")

func _update_buttons() -> void:
	collect_button.text = "Tentar salvar novamente" if export_pending else ("Encerrar e salvar" if recording else "Iniciar diagnóstico")
	marker_button.disabled = not recording
	# Abrir o Explorer durante a captura poderia introduzir picos artificiais.
	folder_button.disabled = recording
	mode_button.disabled = recording or export_pending

func _toggle_collection() -> void:
	if export_pending:
		_export()
	elif recording:
		_finish("manual")
	else:
		_start()

func _mark() -> void:
	if not recording:
		return
	marker += 1
	print("[Perfil] marcador ", marker, " • ", _scene())
	label.text = "REC • Marcador %d" % marker

func _ensure_root() -> Error:
	var absolute := ProjectSettings.globalize_path(ROOT)
	if DirAccess.dir_exists_absolute(absolute):
		return OK
	return DirAccess.make_dir_recursive_absolute(absolute)

func _open_folder() -> void:
	if recording:
		return
	var result := _ensure_root()
	if result != OK:
		_notice("Falha ao criar pasta: " + error_string(result))
		return
	var path := last_folder if not export_pending and not last_folder.is_empty() and DirAccess.dir_exists_absolute(last_folder) else ProjectSettings.globalize_path(ROOT)
	print("[Perfil] pasta: ", path)
	result = OS.shell_open(path)
	if result != OK:
		_notice("Não foi possível abrir a pasta. Veja o caminho na Saída da Godot.")
	else:
		_notice("Pasta de relatórios aberta • caminho na Saída da Godot")

func _scene() -> String:
	var host := get_tree().current_scene
	return host.scene_file_path.get_file().get_basename() if host != null else "sem_cena"

func _start(resume: bool = false) -> void:
	var result := _ensure_root()
	if result != OK:
		_notice("Falha ao preparar pasta: " + error_string(result))
		return
	export_folder = ""
	var now := Time.get_ticks_usec()
	if not resume:
		series_started = now
		series_part = 1
		segment_end = 0
		series_folder = ROOT + "/serie_" + Time.get_datetime_string_from_system().replace(":", "-") + "_" + str(now) if long_mode else ""
		while long_mode and DirAccess.dir_exists_absolute(ProjectSettings.globalize_path(series_folder)):
			series_folder += "_novo"
	else:
		series_part += 1
	times.clear()
	intervals.clear()
	scenes.clear()
	pauses.clear()
	markers.clear()
	switches.clear()
	monitors.clear()
	operations.clear()
	operations_dropped = 0
	if not resume:
		marker = 0
	started = Time.get_ticks_usec()
	last_frame = 0
	next_sample = started
	previous_scene = _scene()
	metadata = {"version": str(ProjectSettings.get_setting("application/config/version")), "started_local": Time.get_datetime_string_from_system(), "engine": Engine.get_version_info().get("string", ""), "graphics_at_start": WindowDisplay.active.duplicate(), "window_at_start": str(get_window().size), "embedded": WindowDisplay.embedded(), "debug": OS.is_debug_build()}
	metadata["long_mode"] = long_mode
	metadata["series_id"] = series_folder.get_file() if long_mode else ""
	metadata["series_part"] = series_part
	metadata["series_offset_ms"] = float(started - series_started) / 1000.0
	metadata["previous_export_gap_ms"] = float(started - segment_end) / 1000.0 if resume else 0.0
	metadata["frame_thresholds_ms"] = [FRAME_LIMIT_60, FRAME_LIMIT_30, 100.0]
	metadata["cache_counts_at_start"] = MemoryLifecycle.counts()
	resume_after_export = false
	recording = true
	notice_until = 0
	_update_buttons()
	label.text = ("REC • Parte %d" % series_part) if long_mode else "REC • Coleta iniciada"
	label.show()
	print("[Perfil] coleta iniciada. Use Marcar trecho e Encerrar e salvar.")
	print("[Perfil] destino dos relatórios: ", ProjectSettings.globalize_path(ROOT))

# Tempos de parede de operações CPU/espera. Podem se sobrepor; não somar.
func record_operation(operation: String, begin_us: int, detail: String = "") -> void:
	if not recording or begin_us < started:
		return
	if operations.size() >= MAX_OPERATIONS:
		operations_dropped += 1
		return
	var end_us := Time.get_ticks_usec()
	operations.append({"operation": operation, "detail": detail, "scene": _scene(), "marker": marker, "start_ms": float(begin_us - started) / 1000.0, "end_ms": float(end_us - started) / 1000.0, "duration_ms": float(end_us - begin_us) / 1000.0})

func _process(_delta: float) -> void:
	var now := Time.get_ticks_usec()
	if not recording:
		if not export_pending and notice_until > 0 and now >= notice_until:
			label.hide()
			notice_until = 0
		return
	var scene := _scene()
	if last_frame != 0:
		times.append(float(now - started) / 1000.0)
		intervals.append(float(now - last_frame) / 1000.0)
		scenes.append(scene)
		pauses.append(int(get_tree().paused))
		markers.append(marker)
		switches.append(int(scene != previous_scene))
	last_frame = now
	previous_scene = scene
	if now >= next_sample:
		next_sample = now + SAMPLE_US
		_sample(now, scene)
		var elapsed := int((now - series_started) / 1000000.0)
		label.text = "REC %ds • %d FPS • marcador %d" % [elapsed, Engine.get_frames_per_second(), marker]
		if long_mode:
			label.text += " • parte %d" % series_part
	if long_mode and float(now - series_started) / 1000000.0 >= LONG_SESSION_SECONDS:
		_finish("limite_serie")
	elif intervals.size() >= MAX_FRAMES or float(now - started) / 1000000.0 >= (LONG_SEGMENT_SECONDS if long_mode else MAX_SECONDS):
		_finish("parte_automatica" if long_mode else "limite")

func _sample(now: int, scene: String) -> void:
	var window := get_window()
	var cache := MemoryLifecycle.counts()
	monitors.append(PackedStringArray([
		str(float(now - started) / 1000.0), scene, str(int(get_tree().paused)), str(marker),
		str(Engine.get_frames_per_second()),
		str(Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0),
		str(Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0),
		str(int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))),
		str(int(Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT))),
		str(Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0),
		str(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED) / 1048576.0),
		str(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)),
		str(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)),
		str(window.size.x), str(window.size.y), str(window.scaling_3d_scale),
		str(window.msaa_3d), str(Engine.max_fps), str(DisplayServer.window_get_vsync_mode()), str(window.mode),
		str(int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))),
		str(int(Performance.get_monitor(Performance.OBJECT_COUNT))),
		str(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED) / 1048576.0),
		str(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_BUFFER_MEM_USED) / 1048576.0),
		str(cache["dawn"]), str(cache["family"]), str(cache["jun"]), str(cache["face"]), str(cache["route"]),
		str(SceneRouter.prepared.size()), str(SceneRouter.preparing.size()), str(cache["released"]),
		str(float(now - series_started) / 1000.0)
	]))

func _stats(values: PackedFloat64Array) -> Dictionary:
	if values.is_empty():
		return {}
	values.sort()
	var count := values.size()
	var sum := 0.0
	var over_16 := 0
	var over_33 := 0
	var over_100 := 0
	for value in values:
		sum += value
		if value > FRAME_LIMIT_60:
			over_16 += 1
		if value > FRAME_LIMIT_30:
			over_33 += 1
		if value > 100.0:
			over_100 += 1
	return {"frames": count, "mean_fps": 1000.0 * count / maxf(sum, 0.001), "p50_ms": values[ceili(count * 0.50) - 1], "p95_ms": values[ceili(count * 0.95) - 1], "p99_ms": values[ceili(count * 0.99) - 1], "max_ms": values[count - 1], "over_16_67_ms": over_16, "over_33_33_ms": over_33, "over_100_ms": over_100}

func _finish(reason: String) -> void:
	recording = false
	export_pending = true
	export_reason = reason
	segment_end = Time.get_ticks_usec()
	resume_after_export = long_mode and reason == "parte_automatica"
	export_folder = series_folder + ("/parte_%03d" % series_part) if long_mode else ROOT + "/perfil_" + Time.get_datetime_string_from_system().replace(":", "-") + "_" + str(segment_end)
	# Não sobrescrever uma sessão anterior mesmo em caso de colisão de nome.
	while DirAccess.dir_exists_absolute(ProjectSettings.globalize_path(export_folder)):
		export_folder += "_novo"
	_update_buttons()
	_export()

func _export() -> void:
	if not export_pending:
		return
	var folder := export_folder
	var absolute := ProjectSettings.globalize_path(folder)
	var result := _ensure_root()
	if result == OK and not DirAccess.dir_exists_absolute(absolute):
		result = DirAccess.make_dir_recursive_absolute(absolute)
	if result != OK:
		_export_failed("Falha ao criar pasta: " + error_string(result))
		return
	var frames := FileAccess.open(folder + "/frames.csv", FileAccess.WRITE)
	var samples := FileAccess.open(folder + "/monitors.csv", FileAccess.WRITE)
	var report := FileAccess.open(folder + "/summary.json", FileAccess.WRITE)
	if frames == null or samples == null or report == null:
		if frames != null:
			frames.close()
		if samples != null:
			samples.close()
		if report != null:
			report.close()
		_export_failed("Falha ao abrir arquivos. Verifique as permissões da pasta.")
		return
	frames.store_csv_line(PackedStringArray(["elapsed_ms", "frame_ms", "scene", "paused", "marker", "scene_switch"]))
	var groups: Dictionary = {}
	var transitions: Array[Dictionary] = []
	for i in intervals.size():
		frames.store_csv_line(PackedStringArray([str(times[i]), str(intervals[i]), scenes[i], str(pauses[i]), str(markers[i]), str(switches[i])]))
		var key := scenes[i] + ("|paused" if pauses[i] else "|active")
		if not groups.has(key):
			groups[key] = []
		var bucket: Array = groups[key]
		bucket.append(intervals[i])
		if switches[i] != 0:
			transitions.append({"from": scenes[i - 1] if i > 0 else "inicio", "to": scenes[i], "elapsed_ms": times[i], "interval_ms": intervals[i], "marker": markers[i]})
	samples.store_csv_line(PackedStringArray(["elapsed_ms", "scene", "paused", "marker", "engine_fps", "process_ms", "physics_ms", "nodes", "resources", "static_mib", "video_mib", "draw_calls", "primitives", "window_width", "window_height", "scale_3d", "msaa", "max_fps", "vsync_mode", "window_mode", "orphan_nodes", "objects", "texture_mib", "buffer_mib", "cache_dawn", "cache_family", "cache_jun", "cache_face", "cache_route", "prepared_scenes", "loading_scenes", "released_entries", "series_elapsed_ms"]))
	for sample in monitors:
		samples.store_csv_line(sample)
	var summaries: Dictionary = {}
	for key in groups:
		summaries[key] = _stats(PackedFloat64Array(groups[key]))
	metadata["reason"] = export_reason
	metadata["overall"] = _stats(intervals.duplicate())
	metadata["by_scene_and_pause"] = summaries
	metadata["scene_switches"] = transitions
	metadata["monitor_samples"] = monitors.size()
	metadata["operations"] = operations
	metadata["operations_dropped"] = operations_dropped
	metadata["cache_counts_at_end"] = MemoryLifecycle.counts()
	metadata["series_end_offset_ms"] = float(segment_end - series_started) / 1000.0
	metadata["memory_samples"] = _memory_summary()
	metadata["series_note"] = "Partes independentes, marcador contínuo; pausa de exportação excluída dos intervalos e registrada na próxima parte. Memória inclui o custo do coletor."
	metadata["operations_note"] = "Tempos de parede; intervalos aninhados podem se sobrepor. Não são tempos exclusivos de GPU."
	report.store_string(JSON.stringify(metadata, "\t"))
	frames.flush()
	samples.flush()
	report.flush()
	var write_error := frames.get_error() != OK or samples.get_error() != OK or report.get_error() != OK
	frames.close()
	samples.close()
	report.close()
	if write_error:
		_export_failed("Erro de gravação: arquivos podem estar incompletos.")
		return
	export_pending = false
	last_folder = ProjectSettings.globalize_path(series_folder) if long_mode else absolute
	print("[Perfil] ", intervals.size(), " quadros; arquivos em: ", absolute)
	# Dados só são descartados depois de todos os arquivos confirmarem gravação.
	times.clear()
	intervals.clear()
	scenes.clear()
	pauses.clear()
	markers.clear()
	switches.clear()
	monitors.clear()
	operations.clear()
	metadata.clear()
	var resume := resume_after_export and float(Time.get_ticks_usec() - series_started) / 1000000.0 < LONG_SESSION_SECONDS
	resume_after_export = false
	if resume:
		_start(true)
	else:
		_update_buttons()
		_notice("Perfil salvo • clique em Abrir relatórios")

func _memory_summary() -> Dictionary:
	var result: Dictionary = {}
	if monitors.is_empty():
		return result
	var columns := {"nodes": 7, "resources": 8, "static_mib": 9, "video_mib": 10, "orphan_nodes": 20, "objects": 21, "texture_mib": 22, "buffer_mib": 23}
	for key in columns:
		var column: int = columns[key]
		var initial := float(monitors[0][column])
		var final := float(monitors[monitors.size() - 1][column])
		var low := initial
		var high := initial
		for sample in monitors:
			var value := float(sample[column])
			low = minf(low, value)
			high = maxf(high, value)
		result[key] = {"first": initial, "last": final, "min": low, "max": high}
	return result

func _export_failed(message: String) -> void:
	# A amostra permanece na memória e pode ser exportada novamente.
	_update_buttons()
	print("[Perfil] destino: ", ProjectSettings.globalize_path(export_folder))
	_notice(message + " Use Tentar salvar novamente.")

func _notice(message: String) -> void:
	label.text = message
	label.show()
	notice_until = Time.get_ticks_usec() + 5000000
	print("[Perfil] ", message)
