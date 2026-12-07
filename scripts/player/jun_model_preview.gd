extends Node3D
## Independent inspection; never writes GameState.
@onready var jun: Node3D = $Jun
@onready var dawn: DawnPrototypeModel = $Dawn
@onready var camera: Camera3D = $Camera3D
var school: bool = false
var nightmare: bool = false
var compare: bool = false
var closeup: bool = false
var yaw: float = 0.0
var status: Label
var expression_index: int = 0
var test_pose: int = 0
var pose_amount: float = 0.0
var blink_clock: float = 0.0
var auto_blink: bool = false
var blink_slider: HSlider
var pose_slider: HSlider
var pose_select: OptionButton
var blink_button: CheckButton
var interface_visible: bool = true
var motion_mode: int = -1
var motion_time: float = 0.0
var motion_paused: bool = false
var motion_rate: float = 1.0
var motion_loop: bool = true
var motion_select: OptionButton
var speed_select: OptionButton
var motion_slider: HSlider
var motion_status: Label
var play_button: Button
var loop_button: CheckButton
const MOTIONS = ["Repouso", "Caminhada", "Corrida", "Conversa", "Aceno", "Oferecer a mão", "Aproximação"]
const EXPRESSIONS = ["Calmo", "Sorrindo", "Surpreso", "Pesadelo"]

func _ready() -> void:
	dawn.reset_pose()
	var panel := VBoxContainer.new()
	panel.position = Vector2(30, 22)
	panel.add_theme_constant_override("separation", 8)
	$CanvasLayer.add_child(panel)
	status = Label.new()
	status.add_theme_font_size_override("font_size", 32)
	panel.add_child(status)
	var help := Label.new()
	help.text = "1/2: roupa | 3–6: expressões | N: olhos | B: piscar | C: comparar | A/D: girar | Z: rosto | Espaço: pausa | H: interface | R: reiniciar | Esc: menu"
	help.add_theme_font_size_override("font_size", 23)
	panel.add_child(help)
	var actions := HBoxContainer.new()
	panel.add_child(actions)
	_button(actions, "1 — Casual", func(): _outfit(false))
	_button(actions, "2 — Uniforme", func(): _outfit(true))
	_button(actions, "N — Olhos", _toggle_eyes)
	_button(actions, "C — Comparar Dawn", _toggle_compare)
	_button(actions, "Z — Rosto", _toggle_zoom)
	var angles := HBoxContainer.new()
	panel.add_child(angles)
	_button(angles, "Frente", func(): _angle(0.0))
	_button(angles, "Lateral", func(): _angle(PI / 2.0))
	_button(angles, "Costas", func(): _angle(PI))
	_button(angles, "3/4", func(): _angle(PI / 4.0))
	_button(angles, "Reiniciar", _reset)
	_button(angles, "Menu", _menu)
	var faces := HBoxContainer.new()
	panel.add_child(faces)
	for i in range(EXPRESSIONS.size()):
		_button(faces, str(i + 3) + " — " + EXPRESSIONS[i], _select_expression.bind(i))
	blink_button = CheckButton.new()
	blink_button.text = "B — Piscadas automáticas"
	blink_button.focus_mode = Control.FOCUS_NONE
	faces.add_child(blink_button)
	blink_button.toggled.connect(_set_auto_blink)
	var tests := HBoxContainer.new()
	panel.add_child(tests)
	pose_select = OptionButton.new()
	pose_select.add_theme_font_size_override("font_size", 22)
	pose_select.focus_mode = Control.FOCUS_NONE
	for label in ["Pose neutra", "Braços e punhos", "Flexão dos joelhos", "Tronco e cabeça"]:
		pose_select.add_item(label)
	tests.add_child(pose_select)
	pose_select.item_selected.connect(_select_pose)
	pose_slider = _slider(tests, "Intensidade da pose", _pose_changed)
	blink_slider = _slider(tests, "Fechar os olhos", _blink_changed)
	_build_motion_panel()
	_refresh()

func _button(parent: HBoxContainer, caption: String, action: Callable) -> void:
	var button := Button.new()
	button.text = caption
	button.custom_minimum_size = Vector2(140, 44)
	button.add_theme_font_size_override("font_size", 24)
	button.focus_mode = Control.FOCUS_NONE
	parent.add_child(button)
	button.pressed.connect(action)

func _slider(parent: HBoxContainer, caption: String, action: Callable) -> HSlider:
	var label := Label.new()
	label.text = caption
	label.add_theme_font_size_override("font_size", 20)
	parent.add_child(label)
	var slider := HSlider.new()
	slider.min_value = 0.0
	slider.max_value = 1.0
	slider.step = 0.01
	slider.custom_minimum_size = Vector2(160, 32)
	slider.focus_mode = Control.FOCUS_NONE
	parent.add_child(slider)
	slider.value_changed.connect(action)
	return slider

func _select_expression(index: int) -> void:
	expression_index = index
	nightmare = index == 3
	jun.call("set_expression", expression_index)
	_refresh()

func _select_pose(index: int) -> void:
	_stop_motion()
	test_pose = index
	pose_amount = 0.0 if index == 0 else 1.0
	pose_slider.set_value_no_signal(pose_amount)
	jun.call("set_test_pose", test_pose, pose_amount)

func _pose_changed(value: float) -> void:
	_stop_motion()
	pose_amount = value
	jun.call("set_test_pose", test_pose, pose_amount)

func _set_auto_blink(enabled: bool) -> void:
	auto_blink = enabled
	blink_clock = 0.0
	blink_slider.set_value_no_signal(0.0)
	jun.call("set_blink", 0.0)

func _blink_changed(value: float) -> void:
	auto_blink = false
	blink_button.set_pressed_no_signal(false)
	jun.call("set_blink", value)

func _outfit(value: bool) -> void:
	school = value
	_refresh()

func _toggle_eyes() -> void:
	nightmare = not nightmare
	_refresh()

func _toggle_compare() -> void:
	compare = not compare
	closeup = false
	yaw = 0.0
	_refresh()

func _toggle_zoom() -> void:
	closeup = not closeup
	if closeup:
		compare = false
	_refresh()

func _angle(value: float) -> void:
	yaw = value
	_update_camera()

func _reset() -> void:
	interface_visible = true
	$CanvasLayer.visible = true
	school = false
	nightmare = false
	compare = false
	closeup = false
	yaw = 0.0
	expression_index = 0
	jun.call("set_expression", 0, true)
	jun.call("set_nightmare_eyes", false, true)
	motion_rate = 1.0
	speed_select.select(0)
	motion_loop = true
	loop_button.set_pressed_no_signal(true)
	_select_pose(0)
	pose_select.select(0)
	blink_button.set_pressed_no_signal(false)
	_set_auto_blink(false)
	_refresh()

func _menu() -> void:
	SceneRouter.open(SceneRouter.MAIN_MENU)

func _refresh() -> void:
	jun.call("set_outfit", school)
	jun.call("set_nightmare_eyes", nightmare)
	dawn.visible = compare
	dawn.apply_outfit("school_navy" if school else "casual")
	# Place models side-by-side in camera plane for every angle, retaining their scale.
	status.text = "Jun Song • %s • %s • %s • Etapa 9.4.4 | 1.0.0" % ["Uniforme" if school else "Casual", EXPRESSIONS[expression_index], "Olhos roxos" if nightmare else "Olhos castanhos"]
	if compare:
		status.text += " | Comparação com Dawn"
	_update_camera()

func _update_camera() -> void:
	var right := Vector3(cos(yaw), 0, -sin(yaw))
	jun.position = right * 0.61 if compare else Vector3.ZERO
	dawn.position = -right * 0.61
	var target := Vector3(0, 1.48 if closeup else 1.12, 0)
	camera.size = 1.05 if closeup else 2.65
	camera.position = target + Vector3(sin(yaw) * 4.0, 0.08 if closeup else 0.16, cos(yaw) * 4.0)
	camera.look_at(target, Vector3.UP)

func _process(delta: float) -> void:
	if motion_mode >= 0 and not motion_paused:
		var duration: float = jun.call("motion_duration", motion_mode)
		motion_time += delta * motion_rate
		if motion_time >= duration:
			if motion_loop:
				motion_time = fposmod(motion_time, duration)
			else:
				motion_time = duration
				motion_paused = true
		_sample_motion()
	jun.call("advance_face", delta)
	if auto_blink:
		blink_clock = fposmod(blink_clock + delta, 3.4)
		var closure := 0.0
		if blink_clock > 3.12:
			closure = sin(PI * clampf((blink_clock - 3.12) / 0.28, 0.0, 1.0))
		jun.call("set_blink", closure)
		blink_slider.set_value_no_signal(closure)
	var direction := float(Input.is_physical_key_pressed(KEY_D)) - float(Input.is_physical_key_pressed(KEY_A))
	if direction != 0.0:
		yaw += direction * delta * 1.5
		_update_camera()

func _unhandled_key_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	var code := key.physical_keycode if key.physical_keycode != 0 else key.keycode
	match code:
		KEY_1: _outfit(false)
		KEY_2: _outfit(true)
		KEY_3: _select_expression(0)
		KEY_4: _select_expression(1)
		KEY_5: _select_expression(2)
		KEY_6: _select_expression(3)
		KEY_B:
			blink_button.set_pressed_no_signal(not auto_blink)
			_set_auto_blink(not auto_blink)
		KEY_N: _toggle_eyes()
		KEY_C: _toggle_compare()
		KEY_Z: _toggle_zoom()
		KEY_R: _reset()
		KEY_SPACE: _toggle_playback()
		KEY_H:
			interface_visible = not interface_visible
			$CanvasLayer.visible = interface_visible
		KEY_ESCAPE: _menu()
		_: return
	get_viewport().set_input_as_handled()

func _build_motion_panel() -> void:
	var controls := VBoxContainer.new()
	controls.position = Vector2(30, 882)
	controls.add_theme_constant_override("separation", 6)
	$CanvasLayer.add_child(controls)
	motion_status = Label.new()
	motion_status.add_theme_font_size_override("font_size", 24)
	controls.add_child(motion_status)
	var actions := HBoxContainer.new()
	controls.add_child(actions)
	motion_select = OptionButton.new()
	motion_select.add_theme_font_size_override("font_size", 24)
	motion_select.focus_mode = Control.FOCUS_NONE
	motion_select.add_item("Animação — selecionar")
	for label in MOTIONS:
		motion_select.add_item(label)
	actions.add_child(motion_select)
	motion_select.item_selected.connect(_choose_motion)
	play_button = Button.new()
	play_button.text = "Reproduzir"
	play_button.custom_minimum_size = Vector2(150, 44)
	play_button.add_theme_font_size_override("font_size", 24)
	play_button.focus_mode = Control.FOCUS_NONE
	actions.add_child(play_button)
	play_button.pressed.connect(_toggle_playback)
	_button(actions, "Rever", _restart_motion)
	_button(actions, "+1 quadro", _step_motion)
	speed_select = OptionButton.new()
	speed_select.focus_mode = Control.FOCUS_NONE
	speed_select.add_theme_font_size_override("font_size", 24)
	for label in ["100%", "50%", "25%"]:
		speed_select.add_item(label)
	actions.add_child(speed_select)
	speed_select.item_selected.connect(_change_speed)
	loop_button = CheckButton.new()
	loop_button.text = "Repetir"
	loop_button.button_pressed = true
	loop_button.focus_mode = Control.FOCUS_NONE
	loop_button.add_theme_font_size_override("font_size", 22)
	actions.add_child(loop_button)
	loop_button.toggled.connect(_change_loop)
	motion_slider = HSlider.new()
	motion_slider.min_value = 0.0
	motion_slider.max_value = 4.0
	motion_slider.step = 0.0
	motion_slider.custom_minimum_size = Vector2(1250, 38)
	motion_slider.focus_mode = Control.FOCUS_NONE
	controls.add_child(motion_slider)
	motion_slider.value_changed.connect(_seek_motion)
	_stop_motion()

func _choose_motion(index: int) -> void:
	if index == 0:
		_select_pose(0)
		pose_select.select(0)
		return
	motion_mode = index - 1
	motion_time = 0.0
	motion_paused = false
	test_pose = 0
	pose_amount = 0.0
	pose_select.select(0)
	pose_slider.set_value_no_signal(0.0)
	motion_slider.editable = true
	motion_slider.set_value_no_signal(0.0)
	motion_slider.max_value = jun.call("motion_duration", motion_mode)
	_sample_motion()

func _stop_motion() -> void:
	motion_mode = -1
	motion_time = 0.0
	motion_paused = true
	motion_select.select(0)
	motion_slider.set_value_no_signal(0.0)
	motion_slider.editable = false
	play_button.text = "Reproduzir"
	motion_status.text = "Pose manual • selecione uma animação abaixo"

func _sample_motion() -> void:
	if motion_mode < 0:
		return
	jun.call("sample_motion", motion_mode, motion_time)
	motion_slider.set_value_no_signal(motion_time)
	var duration: float = jun.call("motion_duration", motion_mode)
	motion_status.text = "%s — %.2f / %.2f s | %s" % [MOTIONS[motion_mode], motion_time, duration, "Pausado" if motion_paused else "Em reprodução"]
	play_button.text = "Reproduzir" if motion_paused else "Pausar"

func _toggle_playback() -> void:
	if motion_mode < 0:
		motion_select.select(1)
		_choose_motion(1)
		return
	motion_paused = not motion_paused
	if not motion_paused and motion_time >= float(jun.call("motion_duration", motion_mode)):
		motion_time = 0.0
	_sample_motion()

func _restart_motion() -> void:
	if motion_mode < 0:
		return
	motion_time = 0.0
	motion_paused = false
	_sample_motion()

func _step_motion() -> void:
	if motion_mode < 0:
		return
	motion_paused = true
	motion_time = minf(motion_time + 1.0 / 60.0, float(jun.call("motion_duration", motion_mode)))
	_sample_motion()

func _seek_motion(value: float) -> void:
	if motion_mode < 0:
		return
	motion_paused = true
	motion_time = value
	_sample_motion()

func _change_speed(index: int) -> void:
	motion_rate = [1.0, 0.5, 0.25][clampi(index, 0, 2)]

func _change_loop(enabled: bool) -> void:
	motion_loop = enabled
