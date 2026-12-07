extends Node3D
@onready var player: DawnPlayerController = $Characters/Dawn
@onready var camera: DawnFollowCamera = $Camera3D
@onready var spawn: Marker3D = $SpawnPoint
@onready var status: Label = %Status
@onready var report: Label = %Report
@onready var back_button: Button = %BackButton
@onready var wardrobe: Node3D = $Geometry/Wardrobe
const INTRO_SCRIPT = preload("res://scripts/dialogue/wakeup_sequence.gd")
const DOOR_SCRIPT = preload("res://scripts/interaction/animated_door.gd")
const DOOR_WAIT := Vector3(-2.60, 0.03, 2.32)
const DOOR_HANDLE_POINT := Vector3(-3.03, 0.03, 2.32)
const DOOR_ARRIVAL := Vector3(-3.12, 0.03, 2.32)
const PAUSE_SCRIPT = preload("res://scripts/ui/pause_menu.gd")
var pause_menu: CanvasLayer
const HUD_SCRIPT = preload("res://scripts/ui/bedroom_hud.gd")
const TARGETS := ["Bed", "Wardrobe", "Bookshelf", "Computer", "Nightstand", "Door"]
const RANGE := 0.82
var ui: BedroomInteractionHUD
var refresh: float = 0.0
var leaving: bool = false
var target_id: String = ""
var comments: Dictionary = {}
var dialogue_lines: Array = []
var dialogue_index: int = 0
var after_dialogue: String = ""
var wardrobe_parts: Array[Node3D] = []
var wardrobe_positions: Array[Vector3] = []
var wardrobe_tween: Tween
var wardrobe_open: bool = false
var passage: DawnAnimatedDoor
var intro: WakeupSequence
var intro_busy: bool = false

func _ready() -> void:
	var begin := Time.get_ticks_usec()
	pause_menu = PAUSE_SCRIPT.new()
	add_child(pause_menu)
	back_button.pressed.connect(_back)
	AccessSettings.changed.connect(_refresh_control_hint)
	_refresh_control_hint()
	var chapter := Narrative.chapter()
	report.text = "CAPÍTULO 01 — " + str(chapter.get("title", "Férias de verão")).to_upper() + "\nQuarto de Dawn"
	comments = Narrative.read_json("res://data/dialogues/bedroom_interactions.json")
	for name_part in ["LeftDoor", "LeftDoorInset", "LeftHandle"]:
		var part := wardrobe.get_node(name_part) as Node3D
		wardrobe_parts.append(part)
		wardrobe_positions.append(part.position)
	ui = HUD_SCRIPT.new()
	add_child(ui)
	ui.selected.connect(_select)
	passage = DOOR_SCRIPT.new()
	add_child(passage)
	passage.configure_shared($Geometry/Door)
	passage.add_landing(Vector3(-5.0, -0.10, 2.32), Vector3(2.0, 0.20, 1.60), Color("a77b55"))
	_reset()
	_sync_items()
	PerformanceProbe.record_operation("quarto.interface", begin)
	SceneRouter.prepare(SceneRouter.HALLWAY)
	SceneRouter.prepare(SceneRouter.LIVING_KITCHEN)
	if SaveSystem.restore_position(self, player, camera):
		return
	SaveSystem.request_checkpoint(self)
	if GameState.has_flag("returning_bedroom"):
		GameState.set_flag("returning_bedroom", false)
		_enter_room()
	elif not GameState.has_flag("wakeup_seen"):
		_play_wakeup()

func _process(delta: float) -> void:
	if not leaving and not intro_busy and player.global_position.y < -1.0:
		_reset()
	refresh += delta
	if refresh >= 0.20:
		refresh = 0.0
		var actual := player.get_real_velocity()
		var speed := Vector2(actual.x, actual.z).length()
		status.text = "%d FPS  |  %.1f m/s" % [Engine.get_frames_per_second(), speed]
	if ui.mode.is_empty() and not leaving and not intro_busy:
		_update_target()

func _update_target() -> void:
	var best := RANGE
	var caption := ""
	target_id = ""
	for marker_name in TARGETS:
		var marker := $Interactables.get_node(marker_name) as Marker3D
		var d := Vector2(player.global_position.x - marker.global_position.x, player.global_position.z - marker.global_position.z).length()
		if d < best:
			best = d
			target_id = str(marker.get_meta("interaction_id"))
			caption = str(marker.get_meta("display_name"))
	ui.set_prompt("[" + AccessSettings.binding("interact") + "]  " + caption if not target_id.is_empty() else "")

func _input(event: InputEvent) -> void:
	if not is_instance_valid(ui) or event.is_echo():
		return
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		if not leaving and not intro_busy and ui.mode in ["inventory", "journal", "wardrobe", "nightstand"]:
			_close_panel()
		else:
			_back()
		return
	if leaving or intro_busy:
		return
	if ui.mode == "dialogue" and (event.is_action_pressed("interact") or event.is_action_pressed("dialogue_next")):
		get_viewport().set_input_as_handled()
		ui.request_dialogue_advance()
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
			_journal()
	elif event.is_action_pressed("interact") and ui.mode.is_empty():
		get_viewport().set_input_as_handled()
		_update_target()
		_interact()
	elif event.is_action_pressed("reset_prototype") and ui.mode.is_empty():
		get_viewport().set_input_as_handled()
		_reset()

func _interact() -> void:
	match target_id:
		"bed", "bookshelf", "computer":
			_say(target_id)
		"wardrobe":
			_wardrobe_menu()
		"nightstand":
			_nightstand_menu()
		"door":
			if GameState.can_leave_bedroom():
				_say("door_ready", "leave")
			elif not GameState.has_flag("dressed") and not GameState.owns("backpack"):
				_say("door_both")
			elif not GameState.has_flag("dressed"):
				_say("door_dress")
			else:
				_say("door_backpack")

func _freeze() -> void:
	player.input_enabled = false
	player.velocity.x = 0.0
	player.velocity.z = 0.0

func _show(mode: String, title_text: String, body_text: String, choices: Array) -> void:
	_freeze()
	ui.show_panel(mode, title_text, body_text, choices)

func _set_wardrobe_open(opened: bool) -> void:
	if wardrobe_open == opened:
		return
	wardrobe_open = opened
	if wardrobe_tween != null and wardrobe_tween.is_valid():
		wardrobe_tween.kill()
	wardrobe_tween = create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	# Desliza na frente da porta direita, e não para trás dela.
	for i in range(wardrobe_parts.size()):
		var destination := wardrobe_positions[i] + (Vector3(0.93, 0, 0.13) if opened else Vector3.ZERO)
		wardrobe_tween.tween_property(wardrobe_parts[i], "position", destination, 0.42)

func _wardrobe_menu() -> void:
	_set_wardrobe_open(true)
	_show("wardrobe", "Guarda-roupa", "Escolha a roupa. Use um uniforme para ir à escola.", [
		["school_navy", "Uniforme azul-marinho" + (" — atual" if GameState.outfit == "school_navy" else "")],
		["school_cardigan", "Uniforme com cardigan" + (" — atual" if GameState.outfit == "school_cardigan" else "")],
		["casual", "Roupa casual" + (" — atual" if GameState.outfit == "casual" else "")],
		["pajamas", "Pijama" + (" — atual" if GameState.outfit == "pajamas" else "")],
		["backpack", "Pegar mochila" if not GameState.owns("backpack") else "Mochila já coletada", GameState.owns("backpack")],
		["close", "Fechar guarda-roupa"]])

func _nightstand_menu() -> void:
	_show("nightstand", "Criado-mudo", "Celular e chaves serão necessários para sair de casa. Você pode pegá-los agora ou voltar depois.", [
		["phone", "Pegar celular" if not GameState.owns("phone") else "Celular já coletado", GameState.owns("phone")],
		["keys", "Pegar chaves" if not GameState.owns("keys") else "Chaves já coletadas", GameState.owns("keys")],
		["close", "Voltar"]])

func _inventory() -> void:
	_show("inventory", "Inventário de Dawn", "", [["close", "Voltar"]])

func _journal() -> void:
	_show("journal", "Diário de objetivos", "", [["close", "Voltar"]])

func _sync_items() -> void:
	$Geometry/Wardrobe/BackpackItem.visible = not GameState.owns("backpack")
	$Geometry/Nightstand/PhoneItem.visible = not GameState.owns("phone")
	for part in $Geometry/Nightstand/KeysItem.get_children():
		if part.name != &"KeyTray" and part is Node3D:
			(part as Node3D).visible = not GameState.owns("keys")
	player.model.apply_outfit(GameState.outfit)
	ui.refresh_goals()

func _select(action: String) -> void:
	if leaving or intro_busy:
		return
	if action == "close":
		_close_panel()
	elif action == "next" and ui.mode == "dialogue":
		_next_dialogue()
	elif ui.mode == "wardrobe" and action in ["school_navy", "school_cardigan", "casual", "pajamas"]:
		GameState.choose_outfit(action)
		_sync_items()
		_say("dress" if GameState.has_flag("dressed") else "dress_not_school", "wardrobe")
	elif ui.mode == "wardrobe" and action == "backpack":
		if GameState.collect(action):
			_sync_items()
			_say(action, "wardrobe")
	elif ui.mode == "nightstand" and action in ["phone", "keys"]:
		if GameState.collect(action):
			_sync_items()
			_say(action, "nightstand")

func _say(id: String, next_action: String = "") -> void:
	_start_dialogue([{"speaker": "Dawn", "text": str(comments.get(id, ""))}], next_action)

func _start_dialogue(lines: Array, next_action: String = "") -> void:
	dialogue_lines = lines
	dialogue_index = 0
	after_dialogue = next_action
	if lines.is_empty():
		_close_panel()
		return
	_show_line()

func _show_line() -> void:
	var line: Dictionary = dialogue_lines[dialogue_index]
	_show("dialogue", str(line.get("speaker", "")), str(line.get("text", "")), [["next", "Continuar  (%d/%d)" % [dialogue_index + 1, dialogue_lines.size()]]])

func _next_dialogue() -> void:
	dialogue_index += 1
	if dialogue_index < dialogue_lines.size():
		_show_line()
		return
	var next_action := after_dialogue
	after_dialogue = ""
	match next_action:
		"wakeup":
			_finish_wakeup()
		"wardrobe":
			_wardrobe_menu()
		"nightstand":
			_nightstand_menu()
		"leave":
			_leave_room()
		_:
			_close_panel()

func _close_panel() -> void:
	_set_wardrobe_open(false)
	ui.close_panel()
	player.input_enabled = true
	_update_target()

func _reset() -> void:
	player.reset_at(spawn.global_position)
	camera.snap_to_target()

func _begin_passage() -> void:
	leaving = true
	_freeze()
	player.set_physics_process(false)
	ui.close_panel()
	ui.set_cinematic(true)
	ui.set_prompt("")

func _end_passage() -> void:
	player.velocity = Vector3.ZERO
	player.set_physics_process(true)
	leaving = false
	back_button.disabled = false
	ui.set_cinematic(false)
	_close_panel()

func _enter_room() -> void:
	_begin_passage()
	passage.set_black_instant()
	passage.set_open_instant()
	# O corte coberto conecta dois cenários isolados. A chegada visível ocorre
	# inteiramente dentro do quarto, sem mostrar a plataforma externa.
	player.reset_at(DOOR_ARRIVAL)
	player.visual.rotation.y = PI / 2.0
	camera.snap_to_target()
	await passage.fade_to_black(false)
	await passage.walk(player, player.model, player.visual, DOOR_WAIT)
	await passage.animate_open(false)
	_end_passage()

func _leave_room() -> void:
	if leaving or not GameState.can_leave_bedroom():
		return
	_begin_passage()
	await passage.walk(player, player.model, player.visual, DOOR_WAIT)
	await passage.walk(player, player.model, player.visual, DOOR_HANDLE_POINT)
	passage.face(player, player.visual, Vector3(-3.74, 0.03, 1.71))
	await passage.reach(player.model)
	await passage.animate_open(true)
	await passage.release(player.model)
	passage.face(player, player.visual, Vector3(-4.0, 0.03, 2.32))
	passage.fade_to_black(true)
	await passage.walk(player, player.model, player.visual, Vector3(-3.78, 0.03, 2.32), 1.45)
	while SceneRouter.is_preparing(SceneRouter.HALLWAY):
		await get_tree().process_frame
		while get_tree().paused:
			await get_tree().process_frame
	GameState.set_flag("entering_hallway")
	var result := SceneRouter.open(SceneRouter.HALLWAY)
	if result == OK:
		GameState.set_flag("leave_room")
	else:
		GameState.set_flag("entering_hallway", false)
		player.reset_at(DOOR_WAIT)
		await passage.animate_open(false)
		await passage.fade_to_black(false)
		_end_passage()
		status.text = error_string(result)

func _back() -> void:
	pause_menu.call("open_pause", "Quarto de Dawn")

func _play_wakeup() -> void:
	intro_busy = true
	_freeze()
	ui.set_cinematic(true)
	intro = INTRO_SCRIPT.new()
	add_child(intro)
	var after_opening := GameState.has_flag("opening_resolved")
	if after_opening:
		passage.set_black_instant()
	await intro.enter(player, passage, spawn.global_position, after_opening)
	intro_busy = false
	var data := Narrative.read_json("res://data/dialogues/chapter_01.json")
	_start_dialogue(data.get("wakeup", []), "wakeup")

func _finish_wakeup() -> void:
	intro_busy = true
	ui.close_panel()
	await intro.finish()
	intro.queue_free()
	intro = null
	GameState.set_flag("wakeup_seen")
	intro_busy = false
	ui.set_cinematic(false)
	back_button.disabled = false
	camera.snap_to_target()
	_close_panel()

func _refresh_control_hint() -> void:
	$HUD/Bottom/Controls.text = AccessSettings.footer_hint()

func save_ready() -> bool:
	return not leaving and not intro_busy and not is_instance_valid(intro) and ui.mode.is_empty() and not wardrobe_open and (wardrobe_tween == null or not wardrobe_tween.is_running()) and player.input_enabled and player.is_physics_processing() and player.is_on_floor()
