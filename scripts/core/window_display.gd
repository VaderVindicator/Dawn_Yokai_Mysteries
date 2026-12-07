extends Node
## Preferências gráficas independentes da sessão. Mudanças só persistem após confirmação.
const PATH := "user://graphics.cfg"
const SECONDS := 15.0
const DEFAULTS := {"mode": "window", "width": 1280, "height": 720, "quality": 2, "shadows": 2, "aa": 1, "fps": 0, "vsync": true}
const MODES := ["window", "borderless", "fullscreen"]
const SIZES := [Vector2i(960, 540), Vector2i(1280, 720), Vector2i(1600, 900), Vector2i(1920, 1080), Vector2i(2560, 1440), Vector2i(3840, 2160)]
const FPS_VALUES := [0, 30, 60, 120, 144, 165, 240]
var active: Dictionary = DEFAULTS.duplicate()
var confirmed: Dictionary = DEFAULTS.duplicate()
var pending := false
var deadline := 0
var previous: Dictionary = {}
var previous_window: Dictionary = {}
var quick_restore: Dictionary = {}
var message := ""
var toast: Label
var toast_until := 0
var high_directional := 4096
var high_positional := 2048
var directional_16_bits := true

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	high_directional = int(ProjectSettings.get_setting("rendering/lights_and_shadows/directional_shadow/size", 4096))
	high_positional = get_window().positional_shadow_atlas_size
	directional_16_bits = bool(ProjectSettings.get_setting("rendering/lights_and_shadows/directional_shadow/16_bits", true))
	var cfg := ConfigFile.new()
	if cfg.load(PATH) == OK:
		var stored := DEFAULTS.duplicate()
		for key in stored:
			stored[key] = cfg.get_value("graphics", key, stored[key])
		confirmed = sanitize(stored)
	active = confirmed.duplicate()
	_apply_render(active)
	if not embedded():
		_apply_window(active)
	var layer_node := CanvasLayer.new()
	layer_node.layer = 200
	add_child(layer_node)
	toast = Label.new()
	toast.theme = preload("res://assets/ui/dawn_theme.tres")
	toast.add_theme_font_size_override("font_size", 25)
	toast.add_theme_color_override("font_color", Color("f0d5a2"))
	toast.add_theme_color_override("font_shadow_color", Color.BLACK)
	toast.add_theme_constant_override("shadow_offset_x", 2)
	toast.add_theme_constant_override("shadow_offset_y", 2)
	toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	toast.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer_node.add_child(toast)
	toast.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	toast.position.y = 78
	toast.hide()

func embedded() -> bool:
	# A janela do editor pode ser externa (argumento --wid), não só um subwindow.
	if get_window().is_embedded():
		return true
	for arg in OS.get_cmdline_args():
		if arg == "--wid" or arg.begins_with("--wid="):
			return true
	return false

func usable_rect() -> Rect2i:
	return DisplayServer.screen_get_usable_rect(get_window().current_screen)

func compatible_sizes() -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	var available := usable_rect().size - Vector2i(24, 72)
	for candidate in SIZES:
		if candidate.x <= available.x and candidate.y <= available.y:
			result.append(candidate)
	if result.is_empty():
		var width := maxi(320, mini(available.x, int(available.y * 16.0 / 9.0)))
		result.append(Vector2i(width, maxi(180, int(width * 9.0 / 16.0))))
	return result

func sanitize(raw: Dictionary) -> Dictionary:
	var result := DEFAULTS.duplicate()
	if raw.get("mode") in MODES:
		result["mode"] = raw["mode"]
	for key in ["quality", "shadows", "aa", "fps", "width", "height"]:
		if typeof(raw.get(key)) == TYPE_INT:
			result[key] = raw[key]
	result["quality"] = clampi(result["quality"], 0, 2)
	result["shadows"] = clampi(result["shadows"], 0, 2)
	result["aa"] = clampi(result["aa"], 0, 3)
	if not result["fps"] in FPS_VALUES:
		result["fps"] = 0
	if typeof(raw.get("vsync")) == TYPE_BOOL:
		result["vsync"] = raw["vsync"]
	var sizes := compatible_sizes()
	var requested := Vector2i(result["width"], result["height"])
	if not requested in sizes:
		requested = sizes[0]
		for candidate in sizes:
			if candidate.x <= result["width"] and candidate.y <= result["height"]:
				requested = candidate
	result["width"] = requested.x
	result["height"] = requested.y
	return result

func _apply_render(values: Dictionary) -> void:
	var window := get_window()
	window.scaling_3d_scale = [0.65, 0.85, 1.0][int(values["quality"])]
	match int(values["aa"]):
		0: window.msaa_3d = Viewport.MSAA_DISABLED
		1: window.msaa_3d = Viewport.MSAA_2X
		2: window.msaa_3d = Viewport.MSAA_4X
		3: window.msaa_3d = Viewport.MSAA_8X
	var shadow_level := int(values["shadows"])
	window.positional_shadow_atlas_size = [mini(1024, high_positional), mini(2048, high_positional), high_positional][shadow_level]
	RenderingServer.directional_shadow_atlas_set_size([mini(1024, high_directional), mini(2048, high_directional), high_directional][shadow_level], directional_16_bits)
	Engine.max_fps = int(values["fps"])
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if values["vsync"] else DisplayServer.VSYNC_DISABLED)

func _apply_window(values: Dictionary) -> void:
	if embedded():
		return
	var window := get_window()
	match str(values["mode"]):
		"borderless": window.mode = Window.MODE_FULLSCREEN
		"fullscreen": window.mode = Window.MODE_EXCLUSIVE_FULLSCREEN
		_:
			window.mode = Window.MODE_WINDOWED
			window.size = Vector2i(values["width"], values["height"])
			window.move_to_center()

func _capture_window() -> Dictionary:
	var window := get_window()
	return {"mode": window.mode, "size": window.size, "position": window.position}

func _restore_window(snapshot: Dictionary) -> void:
	if embedded() or snapshot.is_empty():
		return
	var window := get_window()
	window.mode = Window.MODE_WINDOWED
	if snapshot["mode"] == Window.MODE_WINDOWED:
		window.size = snapshot["size"]
		window.position = snapshot["position"]
	else:
		match int(snapshot["mode"]):
			Window.MODE_MAXIMIZED: window.mode = Window.MODE_MAXIMIZED
			Window.MODE_FULLSCREEN: window.mode = Window.MODE_FULLSCREEN
			Window.MODE_EXCLUSIVE_FULLSCREEN: window.mode = Window.MODE_EXCLUSIVE_FULLSCREEN

func begin_preview(raw: Dictionary) -> void:
	if pending:
		return
	previous = active.duplicate()
	previous_window = _capture_window()
	var candidate := sanitize(raw)
	if embedded():
		for key in ["mode", "width", "height"]:
			candidate[key] = active[key]
	var change_window: bool = candidate["mode"] != active["mode"] or candidate["width"] != active["width"] or candidate["height"] != active["height"]
	# Reaplicar a escolha de janela também corrige uma janela redimensionada manualmente.
	if not embedded():
		match str(candidate["mode"]):
			"window": change_window = change_window or get_window().mode != Window.MODE_WINDOWED or get_window().size != Vector2i(candidate["width"], candidate["height"])
			"borderless": change_window = change_window or get_window().mode != Window.MODE_FULLSCREEN
			"fullscreen": change_window = change_window or get_window().mode != Window.MODE_EXCLUSIVE_FULLSCREEN
	active = candidate
	pending = true
	deadline = Time.get_ticks_msec() + int(SECONDS * 1000.0)
	message = "Confirme para gravar as preferências."
	_apply_render(active)
	if change_window:
		_apply_window(active)

func remaining() -> int:
	return maxi(0, ceili(float(deadline - Time.get_ticks_msec()) / 1000.0))

func keep_preview() -> void:
	if not pending:
		return
	if remaining() == 0:
		revert_preview("Tempo esgotado. Preferências anteriores restauradas.")
		return
	if not embedded():
		var expected := Window.MODE_WINDOWED
		if active["mode"] == "borderless":
			expected = Window.MODE_FULLSCREEN
		elif active["mode"] == "fullscreen":
			expected = Window.MODE_EXCLUSIVE_FULLSCREEN
		if get_window().mode != expected or (expected == Window.MODE_WINDOWED and get_window().size != Vector2i(active["width"], active["height"])):
			revert_preview("O sistema não aplicou o modo/tamanho solicitado. Alterações revertidas.")
			return
	var cfg := ConfigFile.new()
	for key in active:
		cfg.set_value("graphics", key, active[key])
	var result := cfg.save(PATH)
	if result != OK:
		revert_preview("Não foi possível salvar: " + error_string(result))
		return
	confirmed = active.duplicate()
	pending = false
	quick_restore.clear()
	message = "Preferências gravadas."

func revert_preview(reason: String = "Alterações revertidas.") -> void:
	if not pending:
		return
	active = previous.duplicate()
	pending = false
	_apply_render(active)
	_restore_window(previous_window)
	message = reason

func diagnostic() -> String:
	var actual := DisplayServer.window_get_size()
	var screen_size := DisplayServer.screen_get_size(get_window().current_screen)
	var usable := usable_rect().size
	return "Janela real: %d × %d | Monitor: %d × %d\nÁrea útil: %d × %d | FPS: %d\n%s" % [actual.x, actual.y, screen_size.x, screen_size.y, usable.x, usable.y, Engine.get_frames_per_second(), "Execução incorporada: desative Embed Game on Next Play." if embedded() else "Modo real: " + _mode_label()]

func _mode_label() -> String:
	match get_window().mode:
		Window.MODE_FULLSCREEN: return "Tela cheia sem bordas"
		Window.MODE_EXCLUSIVE_FULLSCREEN: return "Tela cheia exclusiva"
		Window.MODE_MAXIMIZED: return "Janela maximizada"
		_: return "Janela"

func _notify(value: String) -> void:
	if is_instance_valid(toast):
		toast.text = value
		toast.show()
		toast_until = Time.get_ticks_msec() + 3500

func _process(_delta: float) -> void:
	if pending and remaining() == 0:
		revert_preview("Tempo esgotado. Preferências anteriores restauradas.")
	if is_instance_valid(toast) and Time.get_ticks_msec() >= toast_until:
		toast.hide()

func _input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	if event.keycode != KEY_F11 and event.physical_keycode != KEY_F11:
		return
	get_viewport().set_input_as_handled()
	if pending:
		_notify("Confirme ou reverta as configurações antes de usar F11.")
		return
	if embedded():
		_notify("F11: desative a execução incorporada no editor e reinicie o jogo.")
		return
	var window := get_window()
	if window.mode in [Window.MODE_FULLSCREEN, Window.MODE_EXCLUSIVE_FULLSCREEN]:
		if quick_restore.is_empty():
			var temporary := active.duplicate()
			temporary["mode"] = "window"
			_apply_window(temporary)
		else:
			_restore_window(quick_restore)
			quick_restore.clear()
	else:
		quick_restore = _capture_window()
		window.mode = Window.MODE_FULLSCREEN
	# Atalho temporário: não modifica o arquivo nem a preferência confirmada.
	await get_tree().process_frame
	await get_tree().process_frame
	var actual := DisplayServer.window_get_size()
	_notify("F11 · %s · %d × %d" % [_mode_label(), actual.x, actual.y])
