extends VBoxContainer
## Mesmo formulário no menu principal e no jogo pausado.
signal back_requested
const GOLD := Color("f0d5a2")
const MUTED := Color("c9bddb")
const MUSIC_SAMPLE = preload("res://assets/audio/cinematics/preview_music_097.wav")
const SFX_SAMPLE = preload("res://assets/audio/cinematics/preview_sfx_097.wav")
var sliders: Dictionary = {}
var percentages: Dictionary = {}
var draft: Dictionary = {}
var preview: AudioStreamPlayer
var status: Label
var opened := false

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_theme_constant_override("separation", 12)
	var heading := _label(self, "Áudio", 44, GOLD)
	var font := SystemFont.new()
	font.font_names = PackedStringArray(["Georgia", "Noto Serif", "DejaVu Serif"])
	heading.add_theme_font_override("font", font)
	_label(self, "Ajuste os volumes. As mudanças podem ser ouvidas antes de salvar.", 24, MUTED)
	_row("master", "Volume geral")
	_row("music", "Música")
	_row("sfx", "Efeitos sonoros")
	_label(self, "0% silencia o canal. Os testes usam trechos da abertura.", 22, MUTED)
	var tests := HBoxContainer.new()
	tests.add_theme_constant_override("separation", 8)
	add_child(tests)
	_button(tests, "Testar música", func() -> void: _play_sample(true))
	_button(tests, "Testar efeitos", func() -> void: _play_sample(false))
	_button(self, "Parar teste", _stop_sample)
	_button(self, "Aplicar e salvar", _save)
	_button(self, "Restaurar padrões", _defaults)
	_button(self, "‹ Cancelar alterações / Voltar", _back)
	status = _label(self, "", 22, Color("e7bd77"))
	preview = AudioStreamPlayer.new()
	preview.process_mode = Node.PROCESS_MODE_ALWAYS
	preview.volume_db = -3.0
	add_child(preview)

func _label(parent: Control, value: String, font_size: int, tint: Color, wrap: bool = true) -> Label:
	var node := Label.new()
	node.text = value
	node.add_theme_font_size_override("font_size", font_size)
	node.add_theme_color_override("font_color", tint)
	node.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if wrap else TextServer.AUTOWRAP_OFF
	parent.add_child(node)
	return node

func _button(parent: Control, value: String, callback: Callable) -> void:
	var button := Button.new()
	button.text = value
	button.custom_minimum_size.y = 48
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.pressed.connect(callback)
	parent.add_child(button)

func _row(key: String, title_text: String) -> void:
	var block := VBoxContainer.new()
	block.add_theme_constant_override("separation", 8)
	add_child(block)

	var line := HBoxContainer.new()
	line.alignment = BoxContainer.ALIGNMENT_BEGIN
	block.add_child(line)

	var label := _label(line, title_text, 26, GOLD, false)
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL

	var percent := _label(line, "100%", 26, MUTED, false)
	percent.custom_minimum_size = Vector2(72, 0)
	percent.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	percent.clip_text = false
	percentages[key] = percent

	var slider := HSlider.new()
	slider.min_value = 0
	slider.max_value = 100
	slider.step = 1
	slider.custom_minimum_size = Vector2(0, 36)
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.focus_mode = Control.FOCUS_ALL
	# Trilho lavanda e foco dourado, mantendo o grabber nativo.
	var rail := StyleBoxFlat.new()
	rail.bg_color = Color("493858")
	rail.set_corner_radius_all(5)
	rail.content_margin_top = 5
	rail.content_margin_bottom = 5
	var fill_rail := rail.duplicate() as StyleBoxFlat
	fill_rail.bg_color = Color("a888cc")
	slider.add_theme_stylebox_override("slider", rail)
	slider.add_theme_stylebox_override("grabber_area", fill_rail)
	slider.add_theme_stylebox_override("grabber_area_highlight", fill_rail)
	block.add_child(slider)

	sliders[key] = slider
	slider.value_changed.connect(func(value: float) -> void:
		draft[key] = roundi(value)
		percentages[key].text = "%d%%" % roundi(value)
		AudioSettings.apply(draft)
		status.text = "Alterações ainda não gravadas.")

func enter() -> void:
	opened = true
	draft = AudioSettings.confirmed.duplicate()
	_sync()
	status.text = ""
	sliders["master"].grab_focus()

func _sync() -> void:
	for key in sliders:
		sliders[key].set_value_no_signal(draft[key])
		percentages[key].text = "%d%%" % draft[key]
	AudioSettings.apply(draft)

func _play_sample(music: bool) -> void:
	preview.stop()
	preview.bus = "Music" if music else "SFX"
	preview.stream = MUSIC_SAMPLE if music else SFX_SAMPLE
	preview.play()
	status.text = "Teste de música" if music else "Teste de efeitos"

func _stop_sample() -> void:
	preview.stop()
	status.text = "Teste encerrado."

func _defaults() -> void:
	draft = AudioSettings.DEFAULTS.duplicate()
	_sync()
	status.text = "Padrões preparados. Aplique para gravar."

func _save() -> void:
	var result := AudioSettings.save()
	status.text = "Preferências gravadas." if result == OK else "Não foi possível gravar: " + error_string(result)

func _back() -> void:
	preview.stop()
	AudioSettings.restore()
	opened = false
	back_requested.emit()

func _input(event: InputEvent) -> void:
	if opened and is_visible_in_tree() and event.is_action_pressed("ui_cancel") and not event.is_echo():
		get_viewport().set_input_as_handled()
		_back()

func _exit_tree() -> void:
	if opened and is_instance_valid(AudioSettings):
		AudioSettings.restore()
