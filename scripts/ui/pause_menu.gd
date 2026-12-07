extends CanvasLayer
## Pausa residente na cena: não reconstrói atores, não modifica GameState.
const GRAPHICS = preload("res://scripts/ui/graphics_settings.gd")
const AUDIO_PANEL = preload("res://scripts/ui/audio_settings_panel.gd")
const ACCESS_PANEL = preload("res://scripts/ui/access_settings_panel.gd")
const THEME = preload("res://assets/ui/dawn_theme.tres")
const GOLD := Color("f0d5a2")
const MUTED := Color("c9bddb")
const WARNING := Color("e7bd77")
var overlay: ColorRect
var content: VBoxContainer
var buttons: Array[Button] = []
var page := "main"
var location_label := ""
var owns_pause := false
var previous_focus: Control
var previous_mouse := Input.MOUSE_MODE_VISIBLE
var settings_index := 0
var main_index := 0
var leaving := false
var heading_font: SystemFont
var selected_slot := ""
var save_message := ""

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 110 # Sobre a transição de porta (100).
	heading_font = SystemFont.new()
	heading_font.font_names = PackedStringArray(["Georgia", "Noto Serif", "DejaVu Serif"])
	overlay = ColorRect.new()
	overlay.color = Color(0.055, 0.035, 0.08, 0.72)
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	overlay.theme = THEME
	add_child(overlay)
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center := CenterContainer.new()
	overlay.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var panel := PanelContainer.new()
	center.add_child(panel)
	panel.custom_minimum_size = Vector2(680, 0)
	var margins := MarginContainer.new()
	panel.add_child(margins)
	for side in ["left", "right", "top", "bottom"]:
		margins.add_theme_constant_override("margin_" + side, 22)
	content = VBoxContainer.new()
	margins.add_child(content)
	content.add_theme_constant_override("separation", 14)
	overlay.hide()

func open_pause(area_title: String) -> void:
	if owns_pause or leaving or get_tree().paused:
		return
	location_label = area_title
	previous_focus = get_viewport().gui_get_focus_owner()
	if is_instance_valid(previous_focus):
		previous_focus.release_focus()
	previous_mouse = Input.mouse_mode
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	owns_pause = true
	get_tree().paused = true
	main_index = 0
	settings_index = 0
	save_message = ""
	overlay.show()
	_show_page("main")

func _label(value: String, font_size: int, tint: Color, heading: bool = false) -> Label:
	var label := Label.new()
	label.text = value
	label.custom_minimum_size.x = 590
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", tint)
	if heading:
		label.add_theme_font_override("font", heading_font)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.add_child(label)
	return label

func _button(value: String, action: Callable, disabled: bool = false) -> void:
	var button := Button.new()
	button.text = value
	button.custom_minimum_size.y = 60
	button.disabled = disabled
	button.mouse_default_cursor_shape = Control.CURSOR_ARROW if disabled else Control.CURSOR_POINTING_HAND
	content.add_child(button)
	if not disabled:
		button.pressed.connect(action)
		buttons.append(button)

func _focus(index: int) -> void:
	for i in buttons.size():
		var previous := buttons[posmod(i - 1, buttons.size())]
		var following := buttons[(i + 1) % buttons.size()]
		buttons[i].focus_previous = buttons[i].get_path_to(previous)
		buttons[i].focus_next = buttons[i].get_path_to(following)
		buttons[i].focus_neighbor_top = buttons[i].get_path_to(previous)
		buttons[i].focus_neighbor_bottom = buttons[i].get_path_to(following)
	buttons[clampi(index, 0, buttons.size() - 1)].grab_focus()

func _show_page(id: String) -> void:
	if leaving:
		return
	page = id
	for child in content.get_children():
		content.remove_child(child)
		child.queue_free()
	buttons.clear()
	_label("CAPÍTULO 01 • " + location_label, 23, MUTED)
	var focus_index := 0
	match id:
		"main":
			_label("Jogo pausado", 58, GOLD, true)
			_button("Retomar jogo", _resume)
			var safe := SaveSystem.can_save(get_tree().current_scene)
			_button("Salvar partida" if safe else "Salvar — aguarde um ponto seguro", func() -> void:
				save_message = ""
				_show_page("save"), not safe)
			_button("Carregar partida", func() -> void: _show_page("load"))
			_button("Configurações", func() -> void:
				main_index = 3 if safe else 2
				settings_index = 0
				_show_page("settings"))
			_button("Voltar ao menu principal", func() -> void:
				main_index = 4 if safe else 3
				_show_page("exit"))
			if not safe:
				_label("Conclua o diálogo, movimento ou interação para salvar.", 22, WARNING)
			elif SaveSystem.last_auto_error != OK:
				_label("O último automático falhou. Salve manualmente.", 22, WARNING)
			_label("Esc — retomar  •  F11 — tela cheia/janela", 22, MUTED)
			focus_index = main_index
		"settings":
			_label("Configurações", 52, GOLD, true)
			_label("Gráficos, áudio, controles e acessibilidade disponíveis.", 26, WARNING)
			_button("Gráficos", func() -> void: _open_setting("graphics", 0))
			_button("Áudio", func() -> void: _open_setting("audio", 1))
			_button("Controles e acessibilidade", func() -> void: _open_setting("accessibility", 2))
			_button("Voltar", func() -> void: _show_page("main"))
			focus_index = settings_index
		"graphics":
			var graphics_panel = GRAPHICS.new()
			content.add_child(graphics_panel)
			graphics_panel.back_requested.connect(func() -> void: _show_page("settings"))
			graphics_panel.enter()
			return
		"audio":
			var audio_panel = AUDIO_PANEL.new()
			content.add_child(audio_panel)
			audio_panel.back_requested.connect(func() -> void: _show_page("settings"))
			audio_panel.enter()
			return
		"accessibility":
			var access_panel = ACCESS_PANEL.new()
			content.add_child(access_panel)
			access_panel.back_requested.connect(func() -> void: _show_page("settings"))
			access_panel.enter()
			return
		"save", "load":
			_label("Salvar partida" if id == "save" else "Carregar partida", 44, GOLD, true)
			_label("Capítulo 01 — Férias de verão", 22, MUTED)
			for slot in SaveSystem.SLOTS:
				var key: String = slot
				var disabled := (key == "auto" and id == "save") or (id == "load" and SaveSystem.read_slot(key).is_empty())
				_button(SaveSystem.slot_name(key) + "\n" + SaveSystem.description(key), _choose_slot.bind(key, id), disabled)
				var row := content.get_child(content.get_child_count() - 1) as Button
				row.add_theme_font_size_override("font_size", 23)
				row.custom_minimum_size.y = 100
			if not save_message.is_empty() and id == "save":
				_label(save_message, 23, WARNING)
			_button("‹ Voltar", func() -> void: _show_page("main"))
		"overwrite", "confirm_load":
			var overwrite := id == "overwrite"
			_label("Sobrescrever espaço?" if overwrite else "Carregar outra partida?", 42, GOLD, true)
			_label(SaveSystem.slot_name(selected_slot) + "\n" + SaveSystem.description(selected_slot), 24, MUTED)
			_label("O arquivo atual será substituído." if overwrite else "Alterações não salvas da sessão atual serão perdidas.", 25, WARNING)
			_button("Confirmar", _save_selected if overwrite else _load_selected)
			_button("Cancelar", func() -> void: _show_page("save" if overwrite else "load"))
			focus_index = 1
		"exit":
			_label("Voltar ao menu?", 52, GOLD, true)
			_label("O progresso não salvo será perdido. Os espaços gravados serão mantidos.", 28, WARNING)
			_button("Voltar ao menu principal", _leave_story)
			_button("Cancelar", func() -> void: _show_page("main"))
			focus_index = 1
	_focus(focus_index)

func _open_setting(id: String, index: int) -> void:
	settings_index = index
	_show_page(id)

func _input(event: InputEvent) -> void:
	if not owns_pause or leaving or page in ["graphics", "audio", "accessibility"]:
		return
	if event.is_action_pressed("ui_cancel") and not event.is_echo():
		get_viewport().set_input_as_handled()
		match page:
			"main": _resume()
			"overwrite": _show_page("save")
			"confirm_load": _show_page("load")
			"graphics", "audio", "accessibility": _show_page("settings")
			_: _show_page("main")

func _resume() -> void:
	if not owns_pause or leaving:
		return
	overlay.hide()
	owns_pause = false
	Input.mouse_mode = previous_mouse
	if is_instance_valid(previous_focus) and previous_focus.is_visible_in_tree():
		previous_focus.grab_focus()
	previous_focus = null
	get_tree().paused = false

func _leave_story() -> void:
	if not owns_pause or leaving:
		return
	leaving = true
	var tree := get_tree()
	# A troca é síncrona quanto à remoção da cena; não ceder um quadro à partida.
	owns_pause = false
	tree.paused = false
	var result := SceneRouter.open(SceneRouter.MAIN_MENU)
	if result != OK:
		leaving = false
		owns_pause = true
		tree.paused = true
		_show_page("exit")
		_label("Não foi possível abrir o menu: " + error_string(result), 22, WARNING)

func _exit_tree() -> void:
	if owns_pause:
		get_tree().paused = false
		owns_pause = false

func _choose_slot(slot: String, action: String) -> void:
	selected_slot = slot
	if action == "load":
		_show_page("confirm_load")
	elif SaveSystem.occupied(slot):
		_show_page("overwrite")
	else:
		_save_selected()

func _save_selected() -> void:
	var result := SaveSystem.save_manual(selected_slot, get_tree().current_scene)
	save_message = "Partida gravada em " + SaveSystem.slot_name(selected_slot) + "." if result == OK else "Falha ao salvar: " + error_string(result)
	_show_page("save")

func _load_selected() -> void:
	if leaving:
		return
	leaving = true
	var result := SaveSystem.load_slot(selected_slot)
	if result != OK:
		leaving = false
		_show_page("confirm_load")
		_label("Falha ao carregar: " + error_string(result), 22, WARNING)
