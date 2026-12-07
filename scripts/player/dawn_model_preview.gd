extends Node3D
## Cena de inspeção isolada. Não altera a sessão da história.
@onready var model: DawnPrototypeModel = $DawnModel
@onready var camera: Camera3D = $Camera3D
@onready var label: Label = $CanvasLayer/Info
var orbit: float = 0.0
var outfit: String = "pajamas"
var pose: int = 0
var closeup: bool = false
var paused: bool = false
var rate: float = 1.0
var pause_button: Button
var rate_button: Button
var outfit_select: OptionButton
const OUTFITS := ["pajamas", "school_navy", "casual", "school_cardigan"]
@onready var zoom_button: Button = $CanvasLayer/ZoomButton
func _ready() -> void:
	model.reset_pose()
	camera.make_current()
	zoom_button.pressed.connect(_toggle_zoom)
	_build_controls()
	_refresh()
	_apply_camera()

func _process(delta: float) -> void:
	var axis := Input.get_axis("move_left", "move_right")
	orbit += axis * delta * 1.7
	if not paused:
		_advance(delta * rate)
	_apply_camera()

func _apply_camera() -> void:
	var target := model.head.global_position + Vector3(0, 0.035, 0) if closeup else Vector3(0, 0.83, 0)
	var radius := 2.5 if closeup else 4.0
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 0.90 if closeup else 2.25
	camera.global_position = target + Vector3(sin(orbit) * radius, 0.10 if closeup else 0.82, cos(orbit) * radius)
	camera.look_at(target, Vector3.UP)

func _toggle_zoom() -> void:
	closeup = not closeup
	_refresh()
	_apply_camera()

func _input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	if key.physical_keycode == KEY_Z or key.keycode == KEY_Z or event.is_action_pressed("preview_zoom"):
		get_viewport().set_input_as_handled()
		_toggle_zoom()
		return
	var code := key.physical_keycode if key.physical_keycode != 0 else key.keycode
	match code:
		KEY_1:
			outfit = "pajamas"
		KEY_2:
			outfit = "school_navy"
		KEY_3:
			outfit = "casual"
		KEY_4:
			outfit = "school_cardigan"
		KEY_SPACE:
			pose = (pose + 1) % 3
		KEY_ESCAPE:
			get_viewport().set_input_as_handled()
			SceneRouter.open(SceneRouter.MAIN_MENU)
			return
		KEY_R:
			closeup = false
			orbit = 0.0
			pose = 0
			paused = false
			rate = 1.0
			model.reset_pose()
		_:
			return
	get_viewport().set_input_as_handled()
	_refresh()
	_apply_camera()

func _refresh() -> void:
	model.apply_outfit(outfit)
	if is_instance_valid(pause_button):
		pause_button.text = "Retomar" if paused else "Pausar"
		rate_button.text = "Velocidade: %.2fx" % rate
		outfit_select.select(OUTFITS.find(outfit))
	zoom_button.text = "Z — Corpo inteiro" if closeup else "Z — Aproximar rosto"
	var names := {"pajamas": "Pijama", "school_navy": "Uniforme escolar", "casual": "Roupa casual", "school_cardigan": "Cardigan escolar"}
	label.text = "Dawn Yokishara • %s • %s\n1 Pijama   2 Uniforme   3 Casual   4 Cardigan\nA/D ou setas: girar   Espaço: pose   Z: rosto   R: reiniciar   Esc: menu" % [names[outfit], ["Repouso", "Caminhada", "Corrida"][pose]]

func _advance(delta: float) -> void:
	model.update_pose(delta, 2.1 if pose == 1 else (3.7 if pose == 2 else 0.0), pose == 2)

func _build_controls() -> void:
	var panel := PanelContainer.new()
	$CanvasLayer.add_child(panel)
	panel.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	panel.offset_left = -350
	panel.offset_right = -24
	panel.offset_top = 24
	panel.offset_bottom = 460
	var stack := VBoxContainer.new()
	panel.add_child(stack)
	outfit_select = OptionButton.new()
	outfit_select.focus_mode = Control.FOCUS_NONE
	for name_text in ["Pijama", "Uniforme", "Casual", "Cardigan"]:
		outfit_select.add_item(name_text)
	stack.add_child(outfit_select)
	outfit_select.item_selected.connect(_select_outfit)
	for index in range(3):
		var btn := _make_button(stack, ["Repouso", "Caminhada", "Corrida"][index])
		btn.pressed.connect(_select_pose.bind(index))
	pause_button = _make_button(stack, "Pausar")
	pause_button.pressed.connect(_toggle_pause)
	rate_button = _make_button(stack, "Velocidade: 1.00x")
	rate_button.pressed.connect(_cycle_rate)
	_make_button(stack, "Avançar 1 quadro").pressed.connect(_step_frame)
	_make_button(stack, "Vista lateral").pressed.connect(_side_view)
	_make_button(stack, "Voltar ao menu").pressed.connect(_go_menu)

func _make_button(stack: VBoxContainer, caption: String) -> Button:
	var btn := Button.new()
	btn.text = caption
	btn.custom_minimum_size.y = 46
	btn.focus_mode = Control.FOCUS_NONE
	btn.add_theme_font_size_override("font_size", 22)
	stack.add_child(btn)
	return btn

func _select_outfit(index: int) -> void:
	outfit = OUTFITS[index]
	_refresh()

func _select_pose(index: int) -> void:
	pose = index
	paused = false
	_refresh()

func _toggle_pause() -> void:
	paused = not paused
	_refresh()

func _cycle_rate() -> void:
	rate = 0.25 if rate == 1.0 else (0.5 if rate == 0.25 else 1.0)
	_refresh()

func _step_frame() -> void:
	paused = true
	_advance(1.0 / 60.0)
	_refresh()

func _side_view() -> void:
	orbit = PI / 2.0
	_apply_camera()

func _go_menu() -> void:
	SceneRouter.open(SceneRouter.MAIN_MENU)
