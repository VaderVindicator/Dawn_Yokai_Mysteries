extends Node3D
## Base compartilhada pelos dois novos ambientes, sem alterações no controlador aprovado.
const PAUSE_SCRIPT = preload("res://scripts/ui/pause_menu.gd")
var pause_menu: CanvasLayer
const HUD_SCRIPT = preload("res://scripts/ui/house_hud.gd")
const PASSAGE_SCRIPT = preload("res://scripts/interaction/animated_door.gd")
@onready var player: DawnPlayerController = $Characters/Dawn
@onready var camera: DawnFollowCamera = $Camera3D
var ui: BedroomInteractionHUD
var passage: DawnAnimatedDoor
var busy := false
var waiting_for_area := false
var target_id := ""
var targets: Dictionary = {}
var comments: Dictionary = {}
var control_hint: Label
var status: Label
var menu_button: Button
var status_clock := 0.0
var room_title := "Casa de Dawn"

func setup_area() -> void:
	pause_menu = PAUSE_SCRIPT.new()
	add_child(pause_menu)
	player.model.apply_outfit(GameState.outfit)
	ui = HUD_SCRIPT.new()
	ui.area_title = room_title
	add_child(ui)
	ui.selected.connect(_select)
	passage = PASSAGE_SCRIPT.new()
	add_child(passage)
	comments = Narrative.read_json("res://data/dialogues/house_interactions.json")
	_build_header()

func _build_header() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 1
	add_child(layer)
	var root := Control.new()
	layer.add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bar := ColorRect.new()
	root.add_child(bar)
	bar.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	bar.offset_bottom = 78
	bar.color = Color(0.09, 0.07, 0.13, 0.82)
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var title := Label.new()
	bar.add_child(title)
	title.position = Vector2(28, 8)
	title.add_theme_font_size_override("font_size", 24)
	title.add_theme_color_override("font_color", Color("f0d5a2"))
	title.text = "CAPÍTULO 01 — FÉRIAS DE VERÃO\n" + room_title
	menu_button = Button.new()
	bar.add_child(menu_button)
	menu_button.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	menu_button.offset_left = -280
	menu_button.offset_right = -24
	menu_button.offset_top = 12
	menu_button.offset_bottom = 66
	menu_button.text = "Pausa (Esc)"
	menu_button.theme = preload("res://assets/ui/dawn_theme.tres")
	menu_button.add_theme_font_size_override("font_size", 24)
	menu_button.focus_mode = Control.FOCUS_NONE
	menu_button.pressed.connect(_back)
	var footer := ColorRect.new()
	root.add_child(footer)
	footer.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	footer.offset_top = -52
	footer.color = Color(0.09, 0.07, 0.13, 0.82)
	footer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var hint := Label.new()
	footer.add_child(hint)
	hint.position = Vector2(28, 12)
	hint.add_theme_font_size_override("font_size", 20)
	control_hint = hint
	AccessSettings.changed.connect(_refresh_control_hint)
	_refresh_control_hint()
	status = Label.new()
	footer.add_child(status)
	status.set_anchors_and_offsets_preset(Control.PRESET_RIGHT_WIDE)
	status.offset_left = -270
	status.offset_right = -24
	status.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	status.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	status.add_theme_font_size_override("font_size", 24)

func _process(delta: float) -> void:
	if not is_instance_valid(ui):
		return
	status_clock += delta
	if status_clock > 0.2:
		status_clock = 0.0
		status.text = "Preparando ambiente…" if waiting_for_area else "%d FPS" % Engine.get_frames_per_second()
	if busy or not ui.mode.is_empty():
		return
	if player.global_position.y < -4.5:
		_reset()
	_update_target()

func _update_target() -> void:
	var nearest := 1.05
	target_id = ""
	for key in targets:
		var marker := get_node("Interactables/" + str(key)) as Marker3D
		var difference := player.global_position - marker.global_position
		if absf(difference.y) > 0.72:
			continue
		var d := Vector2(difference.x, difference.z).length()
		if str(key) == "Bedroom" and d > 0.55:
			continue
		if d < nearest:
			nearest = d
			target_id = str(key)
	ui.set_prompt("[" + AccessSettings.binding("interact") + "]  " + str(targets[target_id]) if not target_id.is_empty() else "")

func _input(event: InputEvent) -> void:
	if not is_instance_valid(ui) or event.is_echo():
		return
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		if not busy and ui.mode in ["inventory", "journal"]:
			_close_panel()
		else:
			_back()
		return
	if busy:
		return
	if ui.mode == "dialogue" and (event.is_action_pressed("interact") or event.is_action_pressed("dialogue_next")):
		get_viewport().set_input_as_handled()
		ui.request_dialogue_advance()
	elif ui.mode.is_empty() and event.is_action_pressed("interact"):
		get_viewport().set_input_as_handled()
		_update_target()
		_interact()
	elif event.is_action_pressed("inventory") and ui.mode in ["", "inventory", "journal"]:
		get_viewport().set_input_as_handled()
		if ui.mode == "inventory":
			_close_panel()
		else:
			_inventory()
	elif event.is_action_pressed("journal") and ui.mode in ["", "inventory", "journal"]:
		get_viewport().set_input_as_handled()
		if ui.mode == "journal":
			_close_panel()
		else:
			_show("journal", "Diário de objetivos", "", [["close", "Voltar"]])
	elif ui.mode.is_empty() and event.is_action_pressed("reset_prototype"):
		get_viewport().set_input_as_handled()
		_reset()

func _interact() -> void:
	pass

func _say(key: String) -> void:
	var text_value := str(comments.get(key, ""))
	if not text_value.is_empty():
		_show("dialogue", "Dawn", text_value, [["next", "Continuar"]])

func _show(mode: String, title: String, text_value: String, choices: Array) -> void:
	player.input_enabled = false
	player.velocity.x = 0.0
	player.velocity.z = 0.0
	ui.show_panel(mode, title, text_value, choices)

func _inventory() -> void:
	_show("inventory", "Inventário de Dawn", "", [["close", "Voltar"]])

func _select(action: String) -> void:
	if not busy and action in ["close", "next"]:
		_close_panel()

func _close_panel() -> void:
	ui.close_panel()
	player.input_enabled = true
	_update_target()

func _reset() -> void:
	var spawn := $Interactables/Spawn as Marker3D
	player.reset_at(spawn.global_position + Vector3(0, 0.03, 0))
	camera.snap_to_target()

func _lock() -> void:
	busy = true
	player.input_enabled = false
	player.velocity = Vector3.ZERO
	player.set_physics_process(false)
	ui.close_panel()
	ui.set_cinematic(true)

func _unlock() -> void:
	player.velocity = Vector3.ZERO
	player.set_physics_process(true)
	player.input_enabled = true
	busy = false
	menu_button.disabled = false
	ui.set_cinematic(false)
	ui.refresh_goals()

func _switch_area(path: String, flag: String) -> void:
	if busy:
		return
	_lock()
	# Manter o cenário atual visível enquanto o PackedScene termina de carregar.
	# Sem o fade duplo das escadas; portas narrativas continuam com seus fades.
	var started := Time.get_ticks_msec()
	SceneRouter.prepare(path)
	waiting_for_area = true
	while SceneRouter.is_preparing(path):
		await get_tree().process_frame
		while get_tree().paused:
			await get_tree().process_frame
	waiting_for_area = false
	SceneRouter.start_stair_trace(path, Time.get_ticks_msec() - started)
	GameState.set_flag(flag)
	var result := SceneRouter.open(path)
	if result != OK:
		SceneRouter.cancel_stair_trace()
		GameState.set_flag(flag, false)
		_unlock()
		_show("dialogue", "Sistema", error_string(result), [["next", "Voltar"]])

func _back() -> void:
	pause_menu.call("open_pause", room_title)

func _refresh_control_hint() -> void:
	control_hint.text = AccessSettings.footer_hint()

func save_ready() -> bool:
	return not busy and ui.mode.is_empty() and player.input_enabled and player.is_physics_processing() and player.is_on_floor()
