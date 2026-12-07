extends Node3D
## Family animation inspection; no changes to the story or Dawn.
@onready var makoto: Node3D = $Makoto
@onready var steve: Node3D = $Steve
@onready var camera: Camera3D = $Camera3D
var selected: int = 0
var work: bool = false
var zoom: bool = false
var yaw: float = 0.0
var status: Label
var motion: int = 0
var playback: float = 1.0
var paused: bool = false
var pause_button: Button
var speed_button: Button

func _ready() -> void:
	var panel := VBoxContainer.new()
	panel.position = Vector2(30, 26)
	panel.add_theme_constant_override("separation", 12)
	$CanvasLayer.add_child(panel)
	status = Label.new()
	status.add_theme_font_size_override("font_size", 32)
	panel.add_child(status)
	var help := Label.new()
	help.text = "1 / 2 / 3: personagem | A/D: girar | Z: zoom | R: reiniciar | Esc: menu"
	help.add_theme_font_size_override("font_size", 23)
	panel.add_child(help)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	panel.add_child(row)
	_add_button(row, "1 — Makoto", func(): _select(0))
	_add_button(row, "2 — Steve", func(): _select(1))
	_add_button(row, "3 — Ambos", func(): _select(2))
	_add_button(row, "Alternar roupa", _toggle_work)
	_add_button(row, "Aproximar", _toggle_zoom)
	var angles := HBoxContainer.new()
	angles.add_theme_constant_override("separation", 10)
	panel.add_child(angles)
	_add_button(angles, "Frente", func(): _angle(0.0))
	_add_button(angles, "Lateral", func(): _angle(PI / 2.0))
	_add_button(angles, "Costas", func(): _angle(PI))
	_add_button(angles, "3/4", func(): _angle(PI / 4.0))
	_add_button(angles, "Menu", _menu)
	var animations := HBoxContainer.new()
	animations.add_theme_constant_override("separation", 10)
	panel.add_child(animations)
	_add_button(animations, "Repouso", func(): _motion(0))
	_add_button(animations, "Caminhada", func(): _motion(1))
	_add_button(animations, "Corrida", func(): _motion(2))
	_add_button(animations, "Conversa", func(): _motion(3))
	speed_button = _add_button(animations, "100%", _speed)
	pause_button = _add_button(animations, "Pausar", _pause)
	_add_button(animations, "+1 quadro", _step)
	_refresh()

func _add_button(parent: HBoxContainer, caption: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = caption
	button.custom_minimum_size = Vector2(140, 48)
	button.add_theme_font_size_override("font_size", 24)
	button.focus_mode = Control.FOCUS_NONE
	parent.add_child(button)
	button.pressed.connect(action)
	return button

func _select(value: int) -> void:
	selected = value
	zoom = false
	_refresh()

func _angle(value: float) -> void:
	yaw = value
	_refresh()

func _toggle_work() -> void:
	work = not work
	_refresh()

func _toggle_zoom() -> void:
	if selected == 2:
		selected = 0
	zoom = not zoom
	_refresh()

func _menu() -> void:
	SceneRouter.open(SceneRouter.MAIN_MENU)

func _motion(value: int) -> void:
	motion = value
	paused = false
	pause_button.text = "Pausar"
	_refresh()

func _speed() -> void:
	playback = 0.5 if playback == 1.0 else (0.25 if playback == 0.5 else 1.0)
	speed_button.text = str(int(playback * 100.0)) + "%"

func _pause() -> void:
	paused = not paused
	pause_button.text = "Retomar" if paused else "Pausar"

func _step() -> void:
	paused = true
	pause_button.text = "Retomar"
	makoto.call("advance_pose", 1.0 / 60.0, motion)
	steve.call("advance_pose", 1.0 / 60.0, motion)

func _process(delta: float) -> void:
	if not paused:
		makoto.call("advance_pose", delta * playback, motion)
		steve.call("advance_pose", delta * playback, motion)
	var direction := float(Input.is_physical_key_pressed(KEY_D)) - float(Input.is_physical_key_pressed(KEY_A))
	if direction != 0.0:
		yaw += direction * delta * 1.5
		_update_camera()

func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_1: _select(0)
			KEY_2: _select(1)
			KEY_3: _select(2)
			KEY_Z: _toggle_zoom()
			KEY_R:
				yaw = 0.0
				zoom = false
				work = false
				motion = 0
				paused = false
				playback = 1.0
				pause_button.text = "Pausar"
				speed_button.text = "100%"
				makoto.call("reset_pose")
				steve.call("reset_pose")
				_refresh()
			KEY_ESCAPE: _menu()

func _refresh() -> void:
	makoto.visible = selected != 1
	steve.visible = selected != 0
	makoto.position.x = -0.65 if selected == 2 else 0.0
	steve.position.x = 0.65 if selected == 2 else 0.0
	for model in [makoto, steve]:
		model.call("set_work_outfit", work)
	status.text = ["Makoto", "Steve", "Makoto e Steve"][selected] + " — " + ("Trabalho" if work else "Casual") + " | " + ["Repouso", "Caminhada", "Corrida", "Conversa"][motion] + " | Etapa 8.8 • 1.0.0"
	_update_camera()

func _update_camera() -> void:
	var center := Vector3(0, 1.56 if zoom else 1.12, 0)
	camera.position = center + Vector3(sin(yaw) * 4.0, 0.10 if zoom else 0.17, cos(yaw) * 4.0)
	camera.size = 0.85 if zoom else (2.85 if selected == 2 else 2.60)
	camera.look_at(center, Vector3.UP)
