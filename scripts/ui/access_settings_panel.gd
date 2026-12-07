extends VBoxContainer
## Formulário compartilhado; captura modal de tecla sem aplicar até salvar.
signal back_requested
const GOLD := Color("f0d5a2")
const MUTED := Color("c9bddb")
var draft_keys: Dictionary
var draft_options: Dictionary
var key_buttons: Dictionary = {}
var option_widgets: Dictionary = {}
var capture := ""
var opened := false
var scroll: ScrollContainer
var controls: VBoxContainer
var access: VBoxContainer
var status: Label
var sample: Label
var controls_tab: Button
var access_tab: Button
var speed: OptionButton
var save_button: Button

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_theme_constant_override("separation", 8)
	var heading := _label(self, "Controles e acessibilidade", 34, GOLD)
	var font := SystemFont.new()
	font.font_names = PackedStringArray(["Georgia", "Noto Serif", "DejaVu Serif"])
	heading.add_theme_font_override("font", font)
	var tabs := HBoxContainer.new()
	add_child(tabs)
	controls_tab = _button(tabs, "Controles", func() -> void: _show_tab("controls"))
	access_tab = _button(tabs, "Acessibilidade", func() -> void: _show_tab("access"))
	scroll = ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(0, 470)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	add_child(scroll)
	var pages := VBoxContainer.new()
	pages.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(pages)
	controls = VBoxContainer.new()
	controls.add_theme_constant_override("separation", 5)
	pages.add_child(controls)
	_label(controls, "Selecione um comando e pressione a nova tecla. Esc cancela a captura. Setas, Esc e F11 permanecem fixos.", 21, MUTED)
	for action in AccessSettings.DEFAULT_KEYS:
		var row := HBoxContainer.new()
		controls.add_child(row)
		var caption := _label(row, AccessSettings.ACTION_NAMES[action], 23, GOLD)
		caption.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var button := _button(row, "", _capture.bind(action))
		button.custom_minimum_size.x = 170
		button.size_flags_horizontal = Control.SIZE_FILL
		key_buttons[action] = button
	access = VBoxContainer.new()
	access.add_theme_constant_override("separation", 10)
	pages.add_child(access)
	_label(access, "Leitura na residência e transições dos menus.", 22, MUTED)
	_select("text_scale", "Tamanho do texto", ["Padrão · 100%", "Ampliado · 115%", "Grande · 130%"], [100, 115, 130])
	speed = _select("dialogue_speed", "Velocidade do diálogo", ["Lenta · 24/s", "Normal · 48/s", "Rápida · 80/s"], [24, 48, 80])
	_check("instant", "Exibir falas instantaneamente")
	_check("reduced_effects", "Reduzir transições dos menus")
	_label(access, "Prévia de leitura", 23, GOLD)
	sample = _label(access, "Makoto: Dawn, Dawn, DAWN YOKISHARA! Levanta logo, senão você vai se atrasar para a escola!", 26, MUTED)
	status = _label(self, "", 20, Color("e7bd77"))
	status.custom_minimum_size.y = 58
	save_button = _button(self, "Aplicar e salvar", _save)
	var actions := HBoxContainer.new()
	add_child(actions)
	_button(actions, "Restaurar padrões", _defaults)
	_button(actions, "Cancelar / Voltar", _back)
	access.hide()

func _label(parent: Control, value: String, size: int, tint: Color) -> Label:
	var label := Label.new()
	label.text = value
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", tint)
	parent.add_child(label)
	return label

func _button(parent: Control, value: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = value
	button.custom_minimum_size.y = 44
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.add_theme_font_size_override("font_size", 23)
	button.pressed.connect(action)
	parent.add_child(button)
	return button

func _select(key: String, caption: String, labels: Array, values: Array) -> OptionButton:
	var row := HBoxContainer.new()
	access.add_child(row)
	var label := _label(row, caption, 22, GOLD)
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var selector := OptionButton.new()
	selector.custom_minimum_size = Vector2(245, 44)
	selector.add_theme_font_size_override("font_size", 22)
	row.add_child(selector)
	for title_text in labels:
		selector.add_item(title_text)
	selector.item_selected.connect(func(index: int) -> void:
		draft_options[key] = values[index]
		_update_sample()
		status.text = "Alterações ainda não gravadas.")
	option_widgets[key] = selector
	return selector

func _check(key: String, caption: String) -> void:
	var box := CheckButton.new()
	box.text = caption
	box.add_theme_font_size_override("font_size", 22)
	box.custom_minimum_size.y = 44
	access.add_child(box)
	option_widgets[key] = box
	box.toggled.connect(func(value: bool) -> void:
		draft_options[key] = value
		_update_sample()
		status.text = "Alterações ainda não gravadas.")

func enter() -> void:
	opened = true
	draft_keys = AccessSettings.keys.duplicate()
	draft_options = AccessSettings.options.duplicate()
	capture = ""
	_sync()
	status.text = ""
	_show_tab("controls")

func _show_tab(id: String) -> void:
	_cancel_capture()
	controls.visible = id == "controls"
	access.visible = id == "access"
	controls_tab.disabled = id == "controls"
	access_tab.disabled = id == "access"
	scroll.scroll_vertical = 0
	if id == "controls":
		key_buttons["move_forward"].grab_focus()
	else:
		option_widgets["text_scale"].grab_focus()

func _sync() -> void:
	for action in key_buttons:
		key_buttons[action].text = AccessSettings.key_name(int(draft_keys[action]))
	option_widgets["text_scale"].select([100, 115, 130].find(draft_options["text_scale"]))
	option_widgets["dialogue_speed"].select([24, 48, 80].find(draft_options["dialogue_speed"]))
	option_widgets["instant"].set_pressed_no_signal(draft_options["instant"])
	option_widgets["reduced_effects"].set_pressed_no_signal(draft_options["reduced_effects"])
	_update_sample()

func _update_sample() -> void:
	sample.add_theme_font_size_override("font_size", roundi(26 * float(draft_options["text_scale"]) / 100.0))
	speed.disabled = bool(draft_options["instant"])

func _capture(action: String) -> void:
	_cancel_capture()
	capture = action
	key_buttons[action].text = "Pressione…"
	status.text = "Nova tecla para " + str(AccessSettings.ACTION_NAMES[action]) + " (Esc cancela)."

func _cancel_capture() -> void:
	if not capture.is_empty():
		key_buttons[capture].text = AccessSettings.key_name(int(draft_keys[capture]))
		capture = ""

func _input(event: InputEvent) -> void:
	if not opened or not is_visible_in_tree() or not event is InputEventKey or not event.pressed or event.echo:
		return
	var code: int = event.physical_keycode if event.physical_keycode != KEY_NONE else event.keycode
	if not capture.is_empty():
		get_viewport().set_input_as_handled()
		if code == KEY_ESCAPE:
			_cancel_capture()
			status.text = "Captura cancelada."
			return
		if not AccessSettings.valid_key(capture, code) or event.ctrl_pressed or event.alt_pressed or event.meta_pressed or (event.shift_pressed and code != KEY_SHIFT):
			status.text = "Tecla reservada ou combinação inválida. Use letras ou números; Esc cancela."
			return
		for action in draft_keys:
			if action != capture and draft_keys[action] == code:
				status.text = "Conflito: " + AccessSettings.key_name(code) + " já está em " + str(AccessSettings.ACTION_NAMES[action]) + ". Escolha outra tecla."
				return
		draft_keys[capture] = code
		_cancel_capture()
		status.text = "Tecla preparada. Aplique para gravar."
		return
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_back()

func _defaults() -> void:
	_cancel_capture()
	draft_keys = AccessSettings.DEFAULT_KEYS.duplicate()
	draft_options = AccessSettings.DEFAULT_OPTIONS.duplicate()
	_sync()
	status.text = "Padrões preparados. Aplique para gravar."

func _save() -> void:
	_cancel_capture()
	var result := AccessSettings.save(draft_keys, draft_options)
	status.text = "Preferências gravadas." if result == OK else "Não foi possível gravar: " + error_string(result)

func _back() -> void:
	_cancel_capture()
	opened = false
	back_requested.emit()
