extends Node3D
const Transformation = preload("res://scripts/player/creature_transformation.gd")
## Inspection only; never modifies gameplay state.
@onready var creature: Node3D = $Creature
@onready var jun: Node3D = $Jun
@onready var camera: Camera3D = $Camera3D
var yaw := 0.0
var comparison := false
var closeup := false
var pose := 0
var amount := 0.0
var energy := 1.0
var status: Label
var selector: OptionButton
var pose_slider: HSlider
var energy_slider: HSlider
var panel: VBoxContainer
var transition: Node3D
var motion_selector: OptionButton
var time_slider: HSlider
var time_label: Label
var play_button: Button
var speed_button: Button
var mode := 0 # 0 manual; 1..4 clips; 5 transformation
var elapsed := 0.0
var playing := false
var looping := true
var speed := 1.0
var aura_enabled := true
var repeat_check: CheckBox
var aura_check: CheckBox
var speed_index := 0
var world_env: Environment
var original_background: Color
var original_ambient: float

func _ready() -> void:
	world_env = $WorldEnvironment.environment.duplicate() as Environment
	$WorldEnvironment.environment = world_env
	original_background = world_env.background_color
	original_ambient = world_env.ambient_light_energy
	transition = Transformation.new()
	add_child(transition)
	transition.call("setup", jun, creature)
	panel = VBoxContainer.new()
	panel.position = Vector2(24, 18)
	panel.add_theme_constant_override("separation", 6)
	$CanvasLayer.add_child(panel)
	status = Label.new()
	status.add_theme_font_size_override("font_size", 30)
	panel.add_child(status)
	var help := Label.new()
	help.text = "A/D: girar | C: comparar | Z: rosto | Espaço: pausa | H: interface | R: restaurar | Esc: menu"
	help.add_theme_font_size_override("font_size", 23)
	panel.add_child(help)
	var controls := HBoxContainer.new()
	panel.add_child(controls)
	_button(controls, "Frente", func(): _angle(0.0))
	_button(controls, "3/4", func(): _angle(PI / 4.0))
	_button(controls, "Lateral", func(): _angle(PI / 2.0))
	_button(controls, "Costas", func(): _angle(PI))
	_button(controls, "Comparar", _compare)
	_button(controls, "Rosto", _zoom)
	_button(controls, "Restaurar", _reset)
	_button(controls, "Menu", _menu)
	var tests := HBoxContainer.new()
	panel.add_child(tests)
	selector = OptionButton.new()
	selector.add_theme_font_size_override("font_size", 23)
	selector.focus_mode = Control.FOCUS_NONE
	for item in ["Neutra", "Braços e punhos", "Flexão dos joelhos", "Coluna e cabeça"]:
		selector.add_item(item)
	tests.add_child(selector)
	selector.item_selected.connect(_select_pose)
	pose_slider = _slider(tests, "Pose", 0.0, _change_amount)
	energy_slider = _slider(tests, "Emissão violeta", 1.0, _change_energy)
	var motion_row := HBoxContainer.new()
	panel.add_child(motion_row)
	motion_selector = OptionButton.new()
	motion_selector.add_theme_font_size_override("font_size", 23)
	motion_selector.focus_mode = Control.FOCUS_NONE
	for item in ["Poses manuais", "Respiração ameaçadora", "Inclinação da cabeça", "Abertura dos braços", "Emergência", "Transformação de Jun (12 s)"]:
		motion_selector.add_item(item)
	motion_row.add_child(motion_selector)
	motion_selector.item_selected.connect(_set_mode)
	play_button = _button(motion_row, "Reproduzir", _toggle_play)
	_button(motion_row, "Rever", _restart)
	_button(motion_row, "+1 quadro", _step)
	speed_button = _button(motion_row, "100%", _speed)
	repeat_check = CheckBox.new()
	repeat_check.text = "Repetir"
	repeat_check.button_pressed = true
	repeat_check.focus_mode = Control.FOCUS_NONE
	motion_row.add_child(repeat_check)
	repeat_check.toggled.connect(func(value: bool): looping = value)
	aura_check = CheckBox.new()
	aura_check.text = "Aura"
	aura_check.button_pressed = true
	aura_check.focus_mode = Control.FOCUS_NONE
	motion_row.add_child(aura_check)
	aura_check.toggled.connect(_set_aura)
	var timeline := HBoxContainer.new()
	panel.add_child(timeline)
	time_label = Label.new()
	time_label.add_theme_font_size_override("font_size", 23)
	timeline.add_child(time_label)
	time_slider = HSlider.new()
	time_slider.min_value = 0.0
	time_slider.max_value = 12.0
	time_slider.step = 0.0
	time_slider.custom_minimum_size = Vector2(900, 40)
	time_slider.focus_mode = Control.FOCUS_NONE
	timeline.add_child(time_slider)
	time_slider.value_changed.connect(_seek)
	_refresh()

func _button(parent: HBoxContainer, caption: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = caption
	button.focus_mode = Control.FOCUS_NONE
	button.add_theme_font_size_override("font_size", 23)
	button.custom_minimum_size = Vector2(125, 42)
	parent.add_child(button)
	button.pressed.connect(action)
	return button

func _slider(parent: HBoxContainer, caption: String, initial: float, action: Callable) -> HSlider:
	var label := Label.new()
	label.text = caption
	label.add_theme_font_size_override("font_size", 23)
	parent.add_child(label)
	var slider := HSlider.new()
	slider.min_value = 0.0
	slider.max_value = 1.0
	slider.step = 0.01
	slider.value = initial
	slider.custom_minimum_size = Vector2(220, 38)
	slider.focus_mode = Control.FOCUS_NONE
	parent.add_child(slider)
	slider.value_changed.connect(action)
	return slider

func _select_pose(value: int) -> void:
	if mode != 0:
		_set_mode(0)
	pose = value
	amount = 0.0 if pose == 0 else 1.0
	pose_slider.set_value_no_signal(amount)
	_refresh()

func _change_amount(value: float) -> void:
	if mode != 0:
		_set_mode(0)
	amount = value
	_refresh()

func _change_energy(value: float) -> void:
	energy = value
	_refresh()

func _angle(value: float) -> void:
	yaw = value
	_refresh()

func _compare() -> void:
	if mode == 5:
		_set_mode(0)
	comparison = not comparison
	yaw = 0.0
	closeup = false
	_refresh()

func _zoom() -> void:
	closeup = not closeup
	comparison = false
	_refresh()

func _set_aura(value: bool) -> void:
	aura_enabled = value
	_refresh()

func _duration() -> float:
	if mode == 5:
		return 12.0
	if mode == 0:
		return 0.0
	return float(creature.call("motion_duration", mode - 1))

func _set_mode(value: int) -> void:
	mode = value
	motion_selector.select(mode)
	elapsed = 0.0
	playing = mode != 0
	if mode == 5:
		comparison = false
	transition.call("reset_actors")
	_refresh()

func _toggle_play() -> void:
	if mode == 0:
		return
	if elapsed >= _duration():
		elapsed = 0.0
	playing = not playing
	_refresh()

func _restart() -> void:
	elapsed = 0.0
	playing = mode != 0
	_refresh()

func _step() -> void:
	playing = false
	elapsed = minf(_duration(), elapsed + 1.0 / 60.0)
	_refresh()

func _seek(value: float) -> void:
	playing = false
	elapsed = clampf(value, 0.0, _duration())
	_refresh()

func _speed() -> void:
	speed_index = (speed_index + 1) % 3
	speed = [1.0, 0.5, 0.25][speed_index]
	speed_button.text = "%d%%" % roundi(speed * 100.0)

func _process(delta: float) -> void:
	if not playing or mode == 0:
		return
	elapsed += delta * speed
	var duration := _duration()
	if elapsed >= duration:
		if looping:
			elapsed = fposmod(elapsed, duration)
		else:
			elapsed = duration
			playing = false
	_refresh()

func _refresh() -> void:
	var right := Vector3(cos(yaw), 0, -sin(yaw))
	if mode == 5:
		transition.call("sample_transform", elapsed, aura_enabled)
		var darkness := smoothstep(3.0, 8.0, elapsed)
		world_env.background_color = original_background.lerp(Color(0.055, 0.035, 0.10), darkness)
		world_env.ambient_light_energy = lerpf(original_ambient, 0.24, darkness)
	else:
		creature.visible = true
		creature.position = right * 0.65 if comparison else Vector3.ZERO
		jun.position = -right * 0.85
		jun.visible = comparison
		if comparison:
			jun.call("set_outfit", false)
			jun.call("reset_pose")
		if mode == 0:
			creature.call("set_test_pose", pose, amount)
			transition.visible = false
		else:
			creature.call("sample_motion", mode - 1, elapsed)
			transition.position = creature.position
			transition.call("sample_aura", elapsed, 0.7 if aura_enabled else 0.0)
		creature.call("set_energy", energy)
		world_env.background_color = original_background
		world_env.ambient_light_energy = original_ambient
	var face_height := 2.60
	if mode == 5:
		face_height = lerpf(1.45, 2.60, smoothstep(7.0, 10.0, elapsed))
	var target := Vector3(0, face_height if closeup else 1.67, 0)
	camera.size = 1.70 if closeup else 4.0
	camera.position = target + Vector3(sin(yaw) * 6.0, 0.12 if closeup else 0.38, cos(yaw) * 6.0)
	camera.look_at(target, Vector3.UP)
	status.text = "Criatura desconhecida • Etapa 9.6.3 | 1.0.0 • Pose %d%% • Emissão %d%%" % [roundi(amount * 100), roundi(energy * 100)]
	var duration := _duration()
	if not is_equal_approx(time_slider.max_value, maxf(duration, 0.001)):
		time_slider.set_value_no_signal(0.0)
		time_slider.max_value = maxf(duration, 0.001)
	time_slider.set_value_no_signal(elapsed)
	time_slider.editable = mode != 0
	play_button.disabled = mode == 0
	play_button.text = "Pausar" if playing else "Reproduzir"
	var stage := ""
	if mode == 5:
		stage = " • Jun" if elapsed < 2.0 else (" • Olhos violetas" if elapsed < 4.0 else (" • Sombras" if elapsed < 7.0 else (" • Transformação" if elapsed < 10.0 else " • Revelação")))
	time_label.text = "%.2f / %.2f s%s" % [elapsed, duration, stage]

func _reset() -> void:
	yaw = 0.0
	comparison = false
	closeup = false
	pose = 0
	amount = 0.0
	energy = 1.0
	selector.select(0)
	_set_mode(0)
	speed_index = 0
	speed = 1.0
	speed_button.text = "100%"
	looping = true
	aura_enabled = true
	repeat_check.set_pressed_no_signal(true)
	aura_check.set_pressed_no_signal(true)
	pose_slider.set_value_no_signal(0.0)
	energy_slider.set_value_no_signal(1.0)
	_refresh()

func _menu() -> void:
	SceneRouter.open(SceneRouter.MAIN_MENU)

func _unhandled_key_input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	match event.keycode:
		KEY_A: _angle(yaw - PI / 12.0)
		KEY_D: _angle(yaw + PI / 12.0)
		KEY_C: _compare()
		KEY_Z: _zoom()
		KEY_SPACE: _toggle_play()
		KEY_H: panel.visible = not panel.visible
		KEY_R: _reset()
		KEY_ESCAPE: _menu()
		_: return
	get_viewport().set_input_as_handled()
