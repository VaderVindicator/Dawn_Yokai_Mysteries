extends Control
## Etapa 10.9 — salvamento e carregamento.
const GRAPHICS = preload("res://scripts/ui/graphics_settings.gd")
const AUDIO_PANEL = preload("res://scripts/ui/audio_settings_panel.gd")
const ACCESS_PANEL = preload("res://scripts/ui/access_settings_panel.gd")
var access_panel
var audio_panel
var graphics_panel
const GOLD := Color("f0d5a2")
const MUTED := Color("c9bddb")
const WARNING := Color("e7bd77")
const FADE_SECONDS := 0.20
@onready var content: VBoxContainer = $Content
var pages: Dictionary = {}
var first_focus: Dictionary = {}
var return_focus: Dictionary = {}
var current_page := ""
var busy := false
var fade: Tween
var status: Label
var heading_font: SystemFont

func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	heading_font = SystemFont.new()
	heading_font.font_names = PackedStringArray(["Georgia", "Noto Serif", "DejaVu Serif"])
	_build_main()
	if SceneRouter.technical_enabled():
		_build_labs()
	_build_saves()
	_build_settings()
	_build_credits()
	_build_confirmations()
	status = _label(content, "", 23, WARNING)
	status.custom_minimum_size.y = 42
	_show_page("main", false)
	await get_tree().process_frame
	SceneRouter.prepare_initial_menu()

func _page(id: String) -> VBoxContainer:
	var page := VBoxContainer.new()
	page.name = id
	page.add_theme_constant_override("separation", 10)
	page.hide()
	content.add_child(page)
	pages[id] = page
	return page

func _label(parent: Control, value: String, font_size: int, tint: Color = Color.WHITE) -> Label:
	var label := Label.new()
	label.text = value
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", tint)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(label)
	return label

func _title(parent: Control, value: String, font_size: int = 54) -> Label:
	var label := _label(parent, value, font_size, GOLD)
	label.add_theme_font_override("font", heading_font)
	return label

func _button(parent: Control, value: String, action: Callable, disabled: bool = false) -> Button:
	var button := Button.new()
	button.text = value
	button.custom_minimum_size = Vector2(0, 56)
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.disabled = disabled
	button.mouse_default_cursor_shape = Control.CURSOR_ARROW if disabled else Control.CURSOR_POINTING_HAND
	if not disabled:
		button.pressed.connect(action)
	parent.add_child(button)
	return button

func _link(parent: Control, value: String, destination: String) -> Button:
	return _button(parent, value, func() -> void: _show_page(destination))

func _register_focus(id: String, initial: Button = null) -> void:
	var buttons: Array[Button] = []
	for child in pages[id].get_children():
		if child is Button and not child.disabled:
			buttons.append(child)
	if buttons.is_empty():
		return
	for i in buttons.size():
		var previous := buttons[posmod(i - 1, buttons.size())]
		var following := buttons[(i + 1) % buttons.size()]
		buttons[i].focus_previous = buttons[i].get_path_to(previous)
		buttons[i].focus_next = buttons[i].get_path_to(following)
		buttons[i].focus_neighbor_top = buttons[i].get_path_to(previous)
		buttons[i].focus_neighbor_bottom = buttons[i].get_path_to(following)
	first_focus[id] = initial if initial != null else buttons[0]

func _build_main() -> void:
	var page := _page("main")
	_label(page, "UMA AVENTURA DE MISTÉRIO", 23, GOLD)
	_title(page, "DAWN", 112)
	var subtitle := _title(page, "YOKAI MYSTERIES", 42)
	subtitle.add_theme_color_override("font_color", MUTED)
	var start := _link(page, "Nova partida   ›", "new")
	start.add_theme_stylebox_override("normal", get_theme_stylebox("pressed", "Button"))
	var latest := SaveSystem.latest_slot()
	_button(page, "Continuar — sem partida salva" if latest.is_empty() else "Continuar   ›", _load_slot.bind(latest), latest.is_empty())
	_link(page, "Carregar partida   ›", "saves")
	_link(page, "Configurações   ›", "settings")
	_link(page, "Créditos   ›", "credits")
	_link(page, "Sair   ›", "exit")
	if SceneRouter.technical_enabled():
		page.add_child(HSeparator.new())
		_link(page, "Laboratórios técnicos   ›", "labs")
	var edition := "Teste interno" if SceneRouter.technical_enabled() else "Demo"
	_label(page, "Versão %s • %s • F11: tela cheia/janela" % [ProjectSettings.get_setting("application/config/version"), edition], 21, MUTED)
	_register_focus("main", start)

func _build_labs() -> void:
	var page := _page("labs")
	_label(page, "ÁREA TÉCNICA", 23, GOLD)
	_title(page, "Laboratórios")
	_button(page, "Cena técnica original", func() -> void: _open(SceneRouter.TECHNICAL_ROOM))
	_button(page, "Modelo de Dawn · F2", func() -> void: _open(SceneRouter.MODEL_PREVIEW))
	_button(page, "Makoto e Steve · F3", func() -> void: _open(SceneRouter.FAMILY_PREVIEW))
	_button(page, "Café da manhã · F4", func() -> void: _open(SceneRouter.BREAKFAST_PREVIEW))
	_button(page, "Cinemática completa", _summer_preview)
	_button(page, "Jun Song · F6", func() -> void: _open(SceneRouter.JUN_PREVIEW))
	_button(page, "Criatura desconhecida · F7", func() -> void: _open(SceneRouter.CREATURE_PREVIEW))
	_link(page, "‹ Voltar ao menu", "main")
	_label(page, "F2, F3, F4, F6 e F7 também funcionam no menu principal.", 23, MUTED)
	_register_focus("labs")

func _build_saves() -> void:
	var page := _page("saves")
	_title(page, "Carregar partida")
	_label(page, "Selecione um espaço. Capítulo 01 — Férias de verão.", 24, MUTED)
	for slot in SaveSystem.SLOTS:
		var id: String = slot
		var button := _button(page, SaveSystem.slot_name(id) + "\n" + SaveSystem.description(id), _load_slot.bind(id), SaveSystem.read_slot(id).is_empty())
		button.add_theme_font_size_override("font_size", 24)
		button.custom_minimum_size.y = 108
	_link(page, "‹ Voltar ao menu", "main")
	_register_focus("saves")

func _load_slot(slot: String) -> void:
	if busy:
		return
	busy = true
	var result := SaveSystem.load_slot(slot)
	if result != OK:
		busy = false
		status.text = "Não foi possível carregar: " + error_string(result)

func _build_settings() -> void:
	var page := _page("settings")
	_title(page, "Configurações")
	_label(page, "Gráficos, áudio, controles e acessibilidade disponíveis.", 26, WARNING)
	_link(page, "Gráficos   ›", "graphics")
	_link(page, "Áudio   ›", "audio")
	_link(page, "Controles e acessibilidade   ›", "accessibility")
	_link(page, "‹ Voltar ao menu", "main")
	_register_focus("settings")
	var graphics_page := _page("graphics")
	graphics_panel = GRAPHICS.new()
	graphics_page.add_child(graphics_panel)
	graphics_panel.back_requested.connect(func() -> void: _show_page("settings"))
	var audio_page := _page("audio")
	audio_panel = AUDIO_PANEL.new()
	audio_page.add_child(audio_panel)
	audio_panel.back_requested.connect(func() -> void: _show_page("settings"))
	var access_page := _page("accessibility")
	access_panel = ACCESS_PANEL.new()
	access_page.add_child(access_panel)
	access_panel.back_requested.connect(func() -> void: _show_page("settings"))

func _info_page(id: String, title_text: String, body_text: String, back: String) -> void:
	var page := _page(id)
	_title(page, title_text)
	_label(page, body_text, 30, MUTED)
	_label(page, "Implementação prevista. Nenhuma configuração é aplicada aqui.", 25, WARNING)
	_link(page, "‹ Voltar", back)
	_register_focus(id)

func _build_credits() -> void:
	var page := _page("credits")
	_title(page, "Créditos")
	_label(page, "Dawn: Yokai Mysteries", 34, GOLD)
	_label(page, "Projeto independente em desenvolvimento.\nMotor: Godot Engine.\nArte do menu: composição vetorial do conceito aprovado na Etapa 10.1.", 28, MUTED)
	_label(page, "Motor sob licença MIT: godotengine.org/license.\nCréditos e avisos de terceiros: arquivos da distribuição. Demo 1.0.0; consulte os avisos da distribuição.", 25, MUTED)
	_link(page, "‹ Voltar ao menu", "main")
	_register_focus("credits")

func _build_confirmations() -> void:
	var new_page := _page("new")
	_title(new_page, "Nova partida")
	_label(new_page, "Iniciar desde a abertura de 66 segundos? Os espaços manuais serão mantidos. O automático será atualizado no próximo ponto seguro.", 30, MUTED)
	_button(new_page, "Iniciar nova partida", _start)
	var cancel_new := _link(new_page, "Cancelar", "main")
	_register_focus("new", cancel_new)
	var exit_page := _page("exit")
	_title(exit_page, "Sair do jogo?")
	_label(exit_page, "Confirme para encerrar Dawn: Yokai Mysteries.", 30, MUTED)
	_button(exit_page, "Confirmar saída", func() -> void: get_tree().quit())
	var cancel_exit := _link(exit_page, "Cancelar", "main")
	_register_focus("exit", cancel_exit)

func _show_page(id: String, animate: bool = true) -> void:
	if busy or not pages.has(id):
		return
	if fade != null and fade.is_valid():
		fade.kill()
	var old_page := current_page
	var old_focus := get_viewport().gui_get_focus_owner()
	if old_focus != null and old_page != "" and pages[old_page].is_ancestor_of(old_focus):
		return_focus[old_page] = old_focus
	for key in pages:
		pages[key].visible = key == id
		pages[key].modulate.a = 1.0
	current_page = id
	status.text = ""
	var page: VBoxContainer = pages[id]
	if id == "graphics":
		graphics_panel.enter()
		return
	if id == "audio":
		audio_panel.enter()
		return
	if id == "accessibility":
		access_panel.enter()
		return
	var focus: Button = first_focus[id]
	# Restaura a opção que abriu a página quando regressa ao nível anterior.
	if id == "main" or id == "settings":
		if return_focus.has(id):
			focus = return_focus[id]
	focus.grab_focus()
	if animate and not AccessSettings.options["reduced_effects"]:
		page.modulate.a = 0.0
		fade = create_tween()
		fade.tween_property(page, "modulate:a", 1.0, FADE_SECONDS)

func _start() -> void:
	if busy:
		return
	busy = true
	status.text = "Preparando a abertura…"
	SceneRouter.prepare(SceneRouter.OPENING)
	await SceneRouter.wait_prepared(SceneRouter.OPENING)
	var result := SceneRouter.start_new_game()
	if result != OK:
		busy = false
		status.text = "Não foi possível iniciar: " + error_string(result)

func _open(path: String) -> void:
	if busy:
		return
	busy = true
	var result := SceneRouter.open(path)
	if result != OK:
		busy = false
		status.text = "Não foi possível abrir: " + error_string(result)

func _summer_preview() -> void:
	if busy:
		return
	busy = true
	var result := SceneRouter.open(SceneRouter.SUMMER_PREVIEW)
	if result != OK:
		busy = false
		status.text = "Não foi possível abrir: " + error_string(result)

func _input(event: InputEvent) -> void:
	if busy or not event is InputEventKey or not event.pressed or event.echo:
		return
	var key: int = event.keycode if event.keycode != KEY_NONE else event.physical_keycode
	if current_page in ["graphics", "audio", "accessibility"]:
		return # O formulário e os popups controlam Esc.
	if key == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		if current_page == "main":
			_show_page("exit")
		elif current_page in ["graphics", "audio", "accessibility"]:
			_show_page("settings")
		else:
			_show_page("main")
		return
	if not SceneRouter.technical_enabled() or current_page not in ["main", "labs"]:
		return
	var routes := {KEY_F2: SceneRouter.MODEL_PREVIEW, KEY_F3: SceneRouter.FAMILY_PREVIEW, KEY_F4: SceneRouter.BREAKFAST_PREVIEW, KEY_F6: SceneRouter.JUN_PREVIEW, KEY_F7: SceneRouter.CREATURE_PREVIEW}
	if routes.has(key):
		get_viewport().set_input_as_handled()
		_open(routes[key])
