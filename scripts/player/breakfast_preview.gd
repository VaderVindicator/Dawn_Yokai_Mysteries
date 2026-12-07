extends Node3D
## Isolated breakfast animation laboratory. No GameState or story changes.
const Pose = preload("res://scripts/player/breakfast_pose.gd")
var actors: Array[Pose] = []
var names: Array[String] = ["Dawn", "Makoto", "Steve"]
var selected: int = 3
var paused: bool = false
var playback: float = 1.0
var yaw: float = -0.65
var zoom: bool = false
var status: Label
var pause_button: Button
var speed_button: Button
@onready var camera: Camera3D = $Camera3D
@onready var geometry: Node3D = $Geometry

func _ready() -> void:
	# Three existing chairs: south (Dawn), west (Makoto), north (Steve).
	# The fourth seat stays empty. Place settings in this laboratory are within reach.
	var seats: Array[Vector3] = [Vector3(0.7, 0, 2.99), Vector3(-0.47, 0, 1.95), Vector3(0.7, 0, 0.91)]
	var angles: Array[float] = [PI, PI / 2.0, 0.0]
	var groups: Array[int] = [277, 267, 272]
	var chairs: Array[int] = [247, 254, 240]
	for i in range(3):
		var basis := Basis(Vector3.UP, angles[i])
		var first := groups[i]
		var table_z := 0.49 if i != 1 else 0.54
		var plate_pos := seats[i] + basis * Vector3(0, 1.05, table_z + 0.07)
		var plate := geometry.get_node("Plate" + str(first)) as MeshInstance3D
		var food := geometry.get_node("Toast" + str(first + 1)) as MeshInstance3D
		var egg := geometry.get_node("EggWhite" + str(first + 2)) as MeshInstance3D
		var yolk := geometry.get_node("Yolk" + str(first + 3)) as MeshInstance3D
		var cup := geometry.get_node("Mug" + str(first + 4)) as MeshInstance3D
		plate.position = plate_pos
		food.position = plate_pos + basis * Vector3(0.13, 0.035, -0.09)
		egg.position = plate_pos + basis * Vector3(-0.06, 0.035, 0)
		yolk.position = egg.position + Vector3.UP * 0.035
		cup.position = seats[i] + basis * Vector3(0.27, 1.11, table_z - 0.05)
		var pose := Pose.new()
		pose.setup(get_node(names[i]) as Node3D, seats[i], angles[i], names[i], food, cup)
		var parts: Array[Node3D] = []
		var chair := chairs[i]
		parts.append(geometry.get_node("Seat" + str(chair)) as Node3D)
		parts.append(geometry.get_node("ChairBack" + str(chair + 1)) as Node3D)
		for leg in range(chair + 2, chair + 6):
			parts.append(geometry.get_node("ChairLeg" + str(leg)) as Node3D)
		pose.set_chair(parts)
		actors.append(pose)
	_build_ui()
	_camera()

func _build_ui() -> void:
	var panel := PanelContainer.new()
	panel.position = Vector2(24, 20)
	$CanvasLayer.add_child(panel)
	var margin := MarginContainer.new()
	for edge in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + str(edge), 12)
	panel.add_child(margin)
	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 8)
	margin.add_child(content)
	status = Label.new()
	status.add_theme_font_size_override("font_size", 28)
	content.add_child(status)
	var row := HBoxContainer.new()
	content.add_child(row)
	_button(row, "Dawn (1)", func(): _select(0))
	_button(row, "Makoto (2)", func(): _select(1))
	_button(row, "Steve (3)", func(): _select(2))
	_button(row, "Todos (4)", func(): _select(3))
	var actions := HBoxContainer.new()
	content.add_child(actions)
	_button(actions, "Sentar", func(): _command("sit"))
	_button(actions, "Comer", func(): _command("eat"))
	_button(actions, "Beber", func(): _command("drink"))
	_button(actions, "Conversar", func(): _command("talk"))
	_button(actions, "Levantar", func(): _command("stand"))
	var tools := HBoxContainer.new()
	content.add_child(tools)
	speed_button = _button(tools, "100%", _speed)
	pause_button = _button(tools, "Pausar", _pause)
	_button(tools, "+1 quadro", _step)
	_button(tools, "Reiniciar", _reset)
	_button(tools, "Aproximar", _zoom)
	_button(tools, "Menu", _menu)
	var outfits := HBoxContainer.new()
	content.add_child(outfits)
	var outfit_label := Label.new()
	outfit_label.text = "Dawn:"
	outfits.add_child(outfit_label)
	var picker := OptionButton.new()
	picker.add_theme_font_size_override("font_size", 22)
	for label in ["Uniforme", "Cardigan", "Casual", "Pijama"]:
		picker.add_item(label)
	picker.focus_mode = Control.FOCUS_NONE
	outfits.add_child(picker)
	picker.item_selected.connect(func(index: int): $Dawn.call("apply_outfit", ["school_navy", "school_cardigan", "casual", "pajamas"][index]))
	var parents_row := HBoxContainer.new()
	content.add_child(parents_row)
	var makoto_work := CheckButton.new()
	makoto_work.text = "Makoto: avental"
	makoto_work.add_theme_font_size_override("font_size", 22)
	makoto_work.focus_mode = Control.FOCUS_NONE
	parents_row.add_child(makoto_work)
	makoto_work.toggled.connect(func(value: bool): $Makoto.call("set_work_outfit", value))
	var steve_work := CheckButton.new()
	steve_work.text = "Steve: trabalho"
	steve_work.add_theme_font_size_override("font_size", 22)
	steve_work.focus_mode = Control.FOCUS_NONE
	parents_row.add_child(steve_work)
	steve_work.toggled.connect(func(value: bool): $Steve.call("set_work_outfit", value))
	var help := Label.new()
	help.text = "A/D: girar câmera  |  Z: aproximar  |  R: reiniciar  |  Esc: menu"
	help.add_theme_font_size_override("font_size", 21)
	content.add_child(help)
	_refresh()

func _button(row: HBoxContainer, title: String, fn: Callable) -> Button:
	var button := Button.new()
	button.text = title
	button.custom_minimum_size = Vector2(125, 42)
	button.add_theme_font_size_override("font_size", 22)
	button.focus_mode = Control.FOCUS_NONE
	row.add_child(button)
	button.pressed.connect(fn)
	return button

func _select(i: int) -> void:
	selected = i
	_refresh()
	_camera()

func _command(value: String) -> void:
	for i in range(actors.size()):
		if selected == 3 or selected == i:
			actors[i].command(value)
	paused = false
	pause_button.text = "Pausar"

func _speed() -> void:
	playback = 0.5 if playback == 1.0 else (0.25 if playback == 0.5 else 1.0)
	speed_button.text = str(int(playback * 100.0)) + "%"

func _pause() -> void:
	paused = not paused
	pause_button.text = "Retomar" if paused else "Pausar"

func _step() -> void:
	paused = true
	pause_button.text = "Retomar"
	_advance(1.0 / 60.0)

func _reset() -> void:
	for actor in actors:
		actor.reset()
	paused = false
	playback = 1.0
	zoom = false
	yaw = -0.65
	pause_button.text = "Pausar"
	speed_button.text = "100%"
	_refresh()
	_camera()

func _zoom() -> void:
	zoom = not zoom
	_camera()

func _menu() -> void:
	SceneRouter.open(SceneRouter.MAIN_MENU)

func _refresh() -> void:
	var label := "Família" if selected == 3 else names[selected]
	status.text = "Laboratório do café • " + label + " • Etapa 8.8 | 1.0.0"

func _advance(delta: float) -> void:
	for actor in actors:
		actor.advance(delta)

func _process(delta: float) -> void:
	if not paused:
		_advance(minf(delta, 0.05) * playback)
	var axis := float(Input.is_physical_key_pressed(KEY_D)) - float(Input.is_physical_key_pressed(KEY_A))
	if axis != 0.0:
		yaw += axis * delta * 1.5
		_camera()

func _camera() -> void:
	var center := Vector3(0.7, 0.83, 1.95)
	if zoom and selected != 3:
		center = actors[selected].seat + Vector3.UP * 0.85
	camera.size = 2.5 if zoom and selected != 3 else (3.6 if zoom else 5.4)
	camera.position = center + Vector3(sin(yaw) * 7.0, 3.7 if not zoom else 2.0, cos(yaw) * 7.0)
	camera.look_at(center, Vector3.UP)

func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_1: _select(0)
			KEY_2: _select(1)
			KEY_3: _select(2)
			KEY_4: _select(3)
			KEY_Z: _zoom()
			KEY_R: _reset()
			KEY_ESCAPE: _menu()
