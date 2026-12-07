class_name BedroomInteractionHUD
extends CanvasLayer
## HUD de objetivos e painel modal reutilizável. Não altera a física.
signal selected(action: String)
var modal: ColorRect
var modal_center: CenterContainer
var choice_panel: PanelContainer
var dialogue_panel: PanelContainer
var dialogue_name: Label
var dialogue_body: Label
var dialogue_continue: Button
var dialogue_portrait: TextureRect
var dialogue_hint: Label
var reveal_progress: float = 0.0
var dialogue_action_text: String = "Continuar"
var hud_root: Control
var collection_help: Label
const PORTRAITS := {
	"Dawn": preload("res://assets/ui/portraits/dawn_pajamas.png"),
	"DawnSchool": preload("res://assets/ui/portraits/dawn_school.png"),
	"DawnCasual": preload("res://assets/ui/portraits/dawn_casual.png"),
	"Makoto": preload("res://assets/ui/portraits/makoto.png"),
	"Steve": preload("res://assets/ui/portraits/steve.png"),
	"Sistema": preload("res://assets/ui/portraits/system.svg")
}
var cinematic: bool = false
var panel_content: VBoxContainer
var prompt: Label
var goal_rows: VBoxContainer
var prompt_panel: PanelContainer
var area_title := "Quarto de Dawn"
var item_detail: Label
const THEME = preload("res://assets/ui/dawn_theme.tres")
const COMPLETE := Color("83b99a")
const TEXT := Color("f5f0fa")
const ICONS := {
	"school_navy": preload("res://assets/ui/icons/uniform_navy.svg"),
	"school_cardigan": preload("res://assets/ui/icons/uniform_cardigan.svg"),
	"casual": preload("res://assets/ui/icons/casual.svg"),
	"pajamas": preload("res://assets/ui/icons/pajamas.svg"),
	"backpack": preload("res://assets/ui/icons/backpack.svg"),
	"phone": preload("res://assets/ui/icons/phone.svg"),
	"keys": preload("res://assets/ui/icons/keys.svg")
}
const ITEM_DETAILS := {
	"backpack": "Origem: guarda-roupa. Necessária para sair do quarto e de casa.",
	"phone": "Origem: criado-mudo. Opcional para sair do quarto; obrigatório para sair de casa.",
	"keys": "No criado-mudo. Opcionais para sair do quarto; obrigatórias para sair de casa."
}
var goals_panel: PanelContainer
var mode: String = ""
var buttons: Array[Button] = []
const GOLD := Color("f0d5a2")
const MUTED := Color("c9bddb")

func _ready() -> void:
	layer = 2
	var root := Control.new()
	hud_root = root
	add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	goals_panel = PanelContainer.new()
	root.add_child(goals_panel)
	goals_panel.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	goals_panel.offset_left = -470
	goals_panel.offset_right = -26
	goals_panel.offset_top = 96
	goals_panel.offset_bottom = 96
	goals_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	goals_panel.theme = THEME
	goals_panel.add_theme_stylebox_override("panel", _style(Color(0.16, 0.13, 0.22, 0.93)))
	goal_rows = VBoxContainer.new()
	goals_panel.add_child(goal_rows)
	goal_rows.mouse_filter = Control.MOUSE_FILTER_IGNORE
	goal_rows.add_theme_constant_override("separation", 6)
	prompt_panel = PanelContainer.new()
	root.add_child(prompt_panel)
	prompt_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	prompt_panel.offset_left = -420
	prompt_panel.offset_right = 420
	prompt_panel.offset_top = -132
	prompt_panel.offset_bottom = -67
	prompt_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	prompt_panel.theme = THEME
	prompt_panel.add_theme_stylebox_override("panel", _style(Color(0.09, 0.07, 0.13, 0.92)))
	prompt = _label("", 25, TEXT)
	prompt_panel.add_child(prompt)
	prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	prompt.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	prompt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	prompt_panel.hide()
	modal = ColorRect.new()
	root.add_child(modal)
	modal.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	(modal as ColorRect).color = Color(0.04, 0.03, 0.08, 0.66)
	modal.mouse_filter = Control.MOUSE_FILTER_STOP
	modal_center = CenterContainer.new()
	modal.add_child(modal_center)
	modal_center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	choice_panel = PanelContainer.new()
	modal_center.add_child(choice_panel)
	choice_panel.custom_minimum_size = Vector2(800, 0)
	choice_panel.add_theme_stylebox_override("panel", _style(Color("292237")))
	panel_content = VBoxContainer.new()
	choice_panel.add_child(panel_content)
	panel_content.add_theme_constant_override("separation", 16)
	modal.hide()
	# Caixa de fala independente: mantém a ação e os personagens visíveis.
	dialogue_panel = PanelContainer.new()
	root.add_child(dialogue_panel)
	dialogue_panel.theme = THEME
	dialogue_panel.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	dialogue_panel.offset_left = 116
	dialogue_panel.offset_right = -116
	dialogue_panel.offset_top = -375
	dialogue_panel.offset_bottom = -86
	dialogue_panel.add_theme_stylebox_override("panel", _style(Color(0.13, 0.10, 0.18, 0.97)))
	var dialogue_row := HBoxContainer.new()
	dialogue_panel.add_child(dialogue_row)
	dialogue_row.add_theme_constant_override("separation", 24)
	var portrait_frame := PanelContainer.new()
	portrait_frame.add_theme_stylebox_override("panel", _style(Color("292237")))
	portrait_frame.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	dialogue_row.add_child(portrait_frame)
	dialogue_portrait = TextureRect.new()
	dialogue_portrait.custom_minimum_size = Vector2(164, 164)
	dialogue_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	dialogue_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	dialogue_portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	portrait_frame.add_child(dialogue_portrait)
	var dialogue_box := VBoxContainer.new()
	dialogue_row.add_child(dialogue_box)
	dialogue_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dialogue_box.add_theme_constant_override("separation", 7)
	dialogue_box.add_child(_label("CAPÍTULO 01 • " + area_title, 19, MUTED))
	dialogue_name = _label("", 29, GOLD)
	dialogue_box.add_child(dialogue_name)
	dialogue_body = _label("", 30, TEXT)
	dialogue_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dialogue_body.visible_characters_behavior = TextServer.VC_CHARS_AFTER_SHAPING
	dialogue_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dialogue_body.custom_minimum_size = Vector2(0, 78)
	dialogue_box.add_child(dialogue_body)
	var footer := HBoxContainer.new()
	dialogue_box.add_child(footer)
	dialogue_hint = _label("", 19, MUTED)
	dialogue_hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dialogue_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dialogue_hint.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	footer.add_child(dialogue_hint)
	dialogue_continue = Button.new()
	dialogue_continue.custom_minimum_size = Vector2(260, 52)
	_set_reading_size(dialogue_continue, 23)
	dialogue_continue.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	dialogue_continue.pressed.connect(request_dialogue_advance)
	footer.add_child(dialogue_continue)
	dialogue_panel.hide()
	GameState.flag_changed.connect(_on_flag_changed)
	GameState.session_reset.connect(refresh_goals)
	AccessSettings.changed.connect(_preferences_changed)
	_preferences_changed()

func _portrait_for(speaker: String) -> Texture2D:
	if speaker == "Dawn":
		if GameState.outfit in ["school_navy", "school_cardigan"]:
			return PORTRAITS["DawnSchool"]
		if GameState.outfit == "casual":
			return PORTRAITS["DawnCasual"]
	return PORTRAITS.get(speaker, PORTRAITS["Sistema"])

func _process(delta: float) -> void:
	if mode != "dialogue" or dialogue_body.visible_characters < 0:
		return
	reveal_progress += delta * float(AccessSettings.options["dialogue_speed"])
	var length := dialogue_body.text.length()
	if reveal_progress >= float(length):
		_reveal_complete()
	else:
		dialogue_body.visible_characters = int(reveal_progress)

func _reveal_complete() -> void:
	dialogue_body.visible_characters = -1
	dialogue_continue.text = dialogue_action_text + "  ›"
	dialogue_hint.text = AccessSettings.dialogue_hint(true)

func request_dialogue_advance() -> void:
	if mode != "dialogue" or get_tree().paused:
		return
	if dialogue_body.visible_characters >= 0:
		_reveal_complete()
		return
	selected.emit("next")

func _style(color: Color) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = color
	s.border_color = Color("77658c")
	s.set_border_width_all(2)
	s.set_corner_radius_all(12)
	s.content_margin_left = 24
	s.content_margin_right = 24
	s.content_margin_top = 20
	s.content_margin_bottom = 20
	return s

func _label(text_value: String, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text_value
	_set_reading_size(label, font_size)
	label.add_theme_color_override("font_color", color)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label

func _set_reading_size(control: Control, base: int) -> void:
	control.set_meta("reading_base", base)
	control.add_theme_font_size_override("font_size", AccessSettings.text_size(base))

func _refresh_reading_sizes(node: Node) -> void:
	if node is Control and node.has_meta("reading_base"):
		(node as Control).add_theme_font_size_override("font_size", AccessSettings.text_size(int(node.get_meta("reading_base"))))
	for child in node.get_children():
		_refresh_reading_sizes(child)

func _layout_choice() -> void:
	var side := mode in ["wardrobe", "nightstand"]
	var collection_panel := mode in ["inventory", "journal"]
	var enlarged: bool = AccessSettings.options["text_scale"] > 100
	modal_center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if side:
		modal_center.anchor_left = 0.63 if enlarged else 0.68
		modal_center.offset_left = 0
		modal_center.offset_right = -30
		modal_center.offset_top = 110
		modal_center.offset_bottom = -86
	var width := 800
	if side:
		width = 620 if enlarged else 540
	elif collection_panel:
		width = 1140 if enlarged else 1000
	choice_panel.custom_minimum_size = Vector2(width, 0)

func _preferences_changed() -> void:
	_refresh_reading_sizes(hud_root)
	var width := AccessSettings.text_size(444)
	goals_panel.offset_left = -float(width) - 26.0
	prompt_panel.offset_top = -float(AccessSettings.text_size(65)) - 67.0
	dialogue_panel.offset_top = -445.0 if AccessSettings.options["text_scale"] > 100 else -375.0
	if mode == "dialogue":
		if AccessSettings.options["instant"]:
			_reveal_complete()
		else:
			dialogue_hint.text = AccessSettings.dialogue_hint(dialogue_body.visible_characters < 0)
	elif not mode.is_empty():
		_layout_choice()
		if is_instance_valid(collection_help):
			collection_help.text = AccessSettings.collection_hint()
	refresh_goals()

func _on_flag_changed(_flag: String, _value: bool) -> void:
	refresh_goals()

func _goal_groups() -> Array:
	return [
		["Preparar-se para a escola", [
			[GameState.has_flag("dressed"), "Vestir uniforme escolar"],
			[GameState.owns("backpack"), "Pegar a mochila"],
			[GameState.has_flag("leave_room"), "Sair do quarto"]]],
		["Antes de sair de casa", [
			[GameState.has_flag("stairs"), "Descer as escadas"],
			[GameState.has_flag("breakfast_completed"), "Tomar café da manhã"],
			[GameState.owns("phone"), "Pegar o celular"],
			[GameState.owns("keys"), "Pegar as chaves"],
			[GameState.has_flag("leave_house"), "Sair de casa"]]]]

func _goal_row(parent_box: VBoxContainer, entry: Array, font_size: int) -> void:
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 9)
	parent_box.add_child(row)
	var done := bool(entry[0])
	var mark := _label("✓" if done else "○", font_size, COMPLETE if done else MUTED)
	mark.custom_minimum_size.x = 28
	row.add_child(mark)
	var text_label := _label(str(entry[1]), font_size, COMPLETE if done else TEXT)
	text_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(text_label)

func _group(parent_box: VBoxContainer, group_title: String, entries: Array, font_size: int) -> void:
	var count := 0
	for entry in entries:
		if entry[0]:
			count += 1
	parent_box.add_child(_label("%s   %d/%d" % [group_title, count, entries.size()], font_size, GOLD))
	for entry in entries:
		_goal_row(parent_box, entry, font_size)

func refresh_goals() -> void:
	if not is_instance_valid(goal_rows):
		return
	for child in goal_rows.get_children():
		goal_rows.remove_child(child)
		child.queue_free()
	var groups := _goal_groups()
	if area_title == "Quarto de Dawn":
		_group(goal_rows, "Preparar-se para a escola", groups[0][1], 21)
		_group(goal_rows, "Opcionais no quarto", [groups[1][1][2], groups[1][1][3]], 21)
	else:
		# Requisitos do quarto voltam ao HUD caso o uniforme seja retirado.
		if not GameState.can_leave_bedroom():
			_group(goal_rows, "Preparação", groups[0][1].slice(0, 2), 21)
		_group(goal_rows, "Antes de sair de casa", groups[1][1], 21)
	goals_panel.set_deferred("size", Vector2(AccessSettings.text_size(444), 0))

func set_prompt(text_value: String) -> void:
	prompt.text = text_value
	prompt_panel.visible = not cinematic and mode.is_empty() and not text_value.is_empty()

func _select_item(item_id: String, display_name: String) -> void:
	item_detail.text = "%s — %s\n%s" % [display_name, "Coletado" if GameState.owns(item_id) else "Pendente", ITEM_DETAILS[item_id]]

func _build_inventory() -> void:
	var data := Narrative.read_json("res://data/items/items.json")
	var items: Array = data.get("items", [])
	var owned := 0
	for item in items:
		if GameState.owns(str(item.get("id", ""))):
			owned += 1
	panel_content.add_child(_label("Inventário de Dawn   —   %d/%d itens" % [owned, items.size()], 36, GOLD))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	panel_content.add_child(row)
	var selection := ButtonGroup.new()
	for item in items:
		var item_id := str(item.get("id", ""))
		var display_name := str(item.get("name", ""))
		var collected := GameState.owns(item_id)
		var card := PanelContainer.new()
		card.custom_minimum_size.x = 278
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var card_style := _style(Color("211a2e"))
		card_style.border_color = COMPLETE if collected else Color("77658c")
		card.add_theme_stylebox_override("panel", card_style)
		row.add_child(card)
		var card_box := VBoxContainer.new()
		card.add_child(card_box)
		var picture := TextureRect.new()
		picture.texture = ICONS[item_id]
		picture.custom_minimum_size = Vector2(100, 100)
		picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		picture.modulate = GOLD if collected else MUTED
		picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card_box.add_child(picture)
		var b := Button.new()
		b.text = display_name
		_set_reading_size(b, 23)
		b.custom_minimum_size.y = 56
		b.toggle_mode = true
		b.button_group = selection
		b.pressed.connect(_select_item.bind(item_id, display_name))
		card_box.add_child(b)
		buttons.append(b)
		var state_label := _label("✓ Coletado" if collected else "○ Pendente", 22, COMPLETE if collected else MUTED)
		state_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		card_box.add_child(state_label)
	item_detail = _label("", 26, TEXT)
	item_detail.custom_minimum_size = Vector2(890, 110)
	item_detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	panel_content.add_child(item_detail)
	if not items.is_empty():
		buttons[0].set_pressed_no_signal(true)
		_select_item(str(items[0]["id"]), str(items[0]["name"]))

func _build_journal() -> void:
	panel_content.add_child(_label("Diário de Dawn", 36, GOLD))
	panel_content.add_child(_label("CAPÍTULO 01 — FÉRIAS DE VERÃO", 23, MUTED))
	for group in _goal_groups():
		_group(panel_content, str(group[0]), group[1], 25)
	var note := _label("Celular e chaves são opcionais no quarto, mas obrigatórios para sair de casa. Você pode voltar para buscá-los.", 23, MUTED)
	note.custom_minimum_size.x = 850
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	panel_content.add_child(note)

func show_panel(new_mode: String, title_text: String, body_text: String, choices: Array) -> void:
	mode = new_mode
	goals_panel.hide()
	prompt_panel.hide()
	if mode == "dialogue":
		modal.hide()
		dialogue_name.text = title_text
		dialogue_portrait.texture = _portrait_for(title_text)
		dialogue_body.text = body_text
		dialogue_action_text = str(choices[0][1]) if not choices.is_empty() else "Continuar"
		reveal_progress = 0.0
		dialogue_body.visible_characters = 0
		dialogue_continue.text = "Mostrar texto"
		dialogue_hint.text = AccessSettings.dialogue_hint(false)
		if body_text.is_empty() or AccessSettings.options["instant"]:
			_reveal_complete()
		dialogue_panel.show()
		dialogue_continue.grab_focus()
		return
	dialogue_panel.hide()
	var side := mode in ["wardrobe", "nightstand"]
	modal.color = Color(0, 0, 0, 0) if side else Color(0.04, 0.03, 0.08, 0.66)
	# A largura aumenta nos modos de leitura ampliada; a posição lateral é preservada.
	_layout_choice()
	var collection_panel := mode in ["inventory", "journal"]
	choice_panel.theme = THEME
	collection_help = null
	panel_content.add_theme_constant_override("separation", 10 if collection_panel else 16)
	for child in panel_content.get_children():
		panel_content.remove_child(child)
		child.queue_free()
	buttons.clear()
	if mode == "inventory":
		_build_inventory()
	elif mode == "journal":
		_build_journal()
	else:
		panel_content.add_child(_label("INTERAÇÃO • " + area_title, 19, MUTED))
		panel_content.add_child(_label(title_text, 36, GOLD))
		var separator := HSeparator.new()
		panel_content.add_child(separator)
		var body := _label(body_text, 26 if side else 29, TEXT)
		body.custom_minimum_size = Vector2(492 if side else 740, 0)
		body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		panel_content.add_child(body)
	for choice in choices:
		var b := Button.new()
		b.text = str(choice[1])
		b.custom_minimum_size = Vector2(0, 58)
		_set_reading_size(b, 24 if side else 27)
		b.disabled = bool(choice[2]) if choice.size() > 2 else false
		var action := str(choice[0])
		if side and ICONS.has(action):
			b.icon = ICONS[action]
			b.add_theme_constant_override("icon_max_width", 32)
		b.mouse_default_cursor_shape = Control.CURSOR_ARROW if b.disabled else Control.CURSOR_POINTING_HAND
		b.pressed.connect(func() -> void: selected.emit(action))
		panel_content.add_child(b)
		buttons.append(b)
	var hint := _label(AccessSettings.collection_hint() if collection_panel else "Setas / Enter ou mouse • Esc: fechar", 20, MUTED)
	panel_content.add_child(hint)
	if collection_panel:
		collection_help = hint
	modal.show()
	prompt_panel.hide()
	if side:
		# Circular navigation among enabled choices, excluding collected items.
		var active_buttons: Array[Button] = []
		for b in buttons:
			if not b.disabled:
				active_buttons.append(b)
		for i in active_buttons.size():
			var current := active_buttons[i]
			var previous := active_buttons[posmod(i - 1, active_buttons.size())]
			var following := active_buttons[(i + 1) % active_buttons.size()]
			current.focus_previous = current.get_path_to(previous)
			current.focus_next = current.get_path_to(following)
			current.focus_neighbor_top = current.get_path_to(previous)
			current.focus_neighbor_bottom = current.get_path_to(following)
	for b in buttons:
		if not b.disabled:
			b.grab_focus()
			break

func close_panel() -> void:
	mode = ""
	modal.hide()
	dialogue_panel.hide()
	dialogue_continue.release_focus()
	goals_panel.visible = not cinematic
	for b in buttons:
		if b.has_focus():
			b.release_focus()
	refresh_goals()

func set_cinematic(active: bool) -> void:
	cinematic = active
	goals_panel.visible = not active and mode.is_empty()
	if active:
		prompt_panel.hide()
