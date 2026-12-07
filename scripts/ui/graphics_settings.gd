extends VBoxContainer
## Formulário comum ao menu principal e ao menu de pausa.
signal back_requested
const GOLD := Color("f0d5a2")
const MUTED := Color("c9bddb")
var draft: Dictionary
var form_box: VBoxContainer
var confirmation: VBoxContainer
var diagnostic_label: Label
var status_label: Label
var timer_label: Label
var selectors: Dictionary = {}
var values: Dictionary = {}
var sync_box: CheckButton
var revert_button: Button
var was_pending := false
var refresh_at := 0
var opened := false

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_theme_constant_override("separation", 7)
	var title_label := _label(self, "Gráficos", 44, GOLD)
	var heading := SystemFont.new()
	heading.font_names = PackedStringArray(["Georgia", "Noto Serif", "DejaVu Serif"])
	title_label.add_theme_font_override("font", heading)
	diagnostic_label = _label(self, "", 21, MUTED)
	form_box = VBoxContainer.new()
	form_box.add_theme_constant_override("separation", 7)
	add_child(form_box)
	_select("mode", "Modo de exibição", ["Janela", "Tela cheia sem bordas", "Tela cheia exclusiva"], ["window", "borderless", "fullscreen"])
	_select("resolution", "Resolução da janela", [], [])
	_select("quality", "Qualidade 3D", ["Baixa · 65%", "Média · 85%", "Alta · 100%"], [0, 1, 2])
	_select("shadows", "Qualidade das sombras", ["Baixa", "Média", "Alta (original)"], [0, 1, 2])
	_select("aa", "Antisserrilhamento", ["Desativado", "MSAA 2x", "MSAA 4x", "MSAA 8x"], [0, 1, 2, 3])
	_select("fps", "Limite de FPS", ["Ilimitado", "30", "60", "120", "144", "165", "240"], WindowDisplay.FPS_VALUES)
	sync_box = CheckButton.new()
	sync_box.text = "Sincronização vertical (VSync)"
	sync_box.custom_minimum_size.y = 42
	form_box.add_child(sync_box)
	sync_box.toggled.connect(func(enabled: bool) -> void: draft["vsync"] = enabled)
	_label(form_box, "Tela cheia usa a resolução nativa do desktop. F11 alterna temporariamente. VSync pode limitar os FPS. A seleção mostra a preferência, não o modo temporário.", 21, MUTED)
	_button(form_box, "Aplicar configurações", _apply)
	_button(form_box, "Restaurar padrões", _defaults)
	_button(form_box, "‹ Cancelar alterações / Voltar", _back)
	confirmation = VBoxContainer.new()
	confirmation.add_theme_constant_override("separation", 12)
	add_child(confirmation)
	_label(confirmation, "Manter estas configurações?", 32, GOLD)
	timer_label = _label(confirmation, "", 27, Color("e7bd77"))
	_button(confirmation, "Manter e salvar", _keep)
	revert_button = _button(confirmation, "Reverter agora", _revert)
	confirmation.hide()
	status_label = _label(self, "", 21, Color("e7bd77"))

func _label(parent: Control, value: String, font_size: int, tint: Color) -> Label:
	var node := Label.new()
	node.text = value
	node.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	node.add_theme_font_size_override("font_size", font_size)
	node.add_theme_color_override("font_color", tint)
	parent.add_child(node)
	return node

func _button(parent: Control, value: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = value
	button.custom_minimum_size.y = 48
	button.pressed.connect(action)
	parent.add_child(button)
	return button

func _select(key: String, caption_text: String, labels: Array, options: Array) -> void:
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 12)
	form_box.add_child(line)
	var label := _label(line, caption_text, 22, MUTED)
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var selector := OptionButton.new()
	selector.custom_minimum_size = Vector2(310, 43)
	selector.add_theme_font_size_override("font_size", 22)
	line.add_child(selector)
	selectors[key] = selector
	values[key] = options
	for title_text in labels:
		selector.add_item(title_text)
	selector.item_selected.connect(func(index: int) -> void: _selected(key, index))

func _selected(key: String, index: int) -> void:
	if key == "resolution":
		var chosen: Vector2i = values[key][index]
		draft["width"] = chosen.x
		draft["height"] = chosen.y
	else:
		draft[key] = values[key][index]
	_update_disabled()

func _update_disabled() -> void:
	var unavailable := WindowDisplay.embedded()
	selectors["mode"].disabled = unavailable
	selectors["resolution"].disabled = unavailable or draft["mode"] != "window"

func enter() -> void:
	opened = true
	status_label.text = ""
	_set_draft(WindowDisplay.active)
	diagnostic_label.text = WindowDisplay.diagnostic()
	was_pending = false
	confirmation.hide()
	form_box.show()
	_focus_first()

func _focus_first() -> void:
	var selector: OptionButton = selectors["quality"] if selectors["mode"].disabled else selectors["mode"]
	selector.grab_focus()

func _set_draft(raw: Dictionary) -> void:
	draft = WindowDisplay.sanitize(raw)
	var sizes := WindowDisplay.compatible_sizes()
	values["resolution"] = sizes
	var resolution: OptionButton = selectors["resolution"]
	resolution.clear()
	for candidate in sizes:
		resolution.add_item("%d × %d" % [candidate.x, candidate.y])
	for key in selectors:
		var selector: OptionButton = selectors[key]
		var chosen: Variant = Vector2i(draft["width"], draft["height"]) if key == "resolution" else draft[key]
		selector.select(maxi(0, values[key].find(chosen)))
	sync_box.set_pressed_no_signal(draft["vsync"])
	_update_disabled()

func _defaults() -> void:
	_set_draft(WindowDisplay.DEFAULTS)
	status_label.text = "Padrões preparados. Selecione Aplicar para testar."

func _apply() -> void:
	WindowDisplay.begin_preview(draft)
	if WindowDisplay.pending:
		was_pending = true
		form_box.hide()
		confirmation.show()
		timer_label.text = "Reversão automática em %d s." % WindowDisplay.remaining()
		status_label.text = WindowDisplay.message
		revert_button.grab_focus()

func _keep() -> void:
	WindowDisplay.keep_preview()
	_finish()

func _revert() -> void:
	WindowDisplay.revert_preview()
	_finish()

func _finish() -> void:
	was_pending = false
	_set_draft(WindowDisplay.active)
	status_label.text = WindowDisplay.message
	confirmation.hide()
	form_box.show()
	_focus_first()

func _back() -> void:
	if WindowDisplay.pending:
		_revert()
		return
	opened = false
	back_requested.emit()

func _process(_delta: float) -> void:
	if not opened or not is_visible_in_tree():
		return
	if was_pending:
		if WindowDisplay.pending:
			timer_label.text = "Reversão automática em %d s." % WindowDisplay.remaining()
		else:
			_finish()
	if Time.get_ticks_msec() >= refresh_at:
		refresh_at = Time.get_ticks_msec() + 350
		diagnostic_label.text = WindowDisplay.diagnostic()

func _unhandled_key_input(event: InputEvent) -> void:
	if opened and is_visible_in_tree() and event.is_action_pressed("ui_cancel") and not event.is_echo():
		get_viewport().set_input_as_handled()
		_back()

func _exit_tree() -> void:
	if was_pending and WindowDisplay.pending:
		WindowDisplay.revert_preview()
