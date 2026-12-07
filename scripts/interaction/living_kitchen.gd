extends "res://scripts/interaction/house_area.gd"
const BREAKFAST = preload("res://scripts/dialogue/breakfast_sequence.gd")
var breakfast: BREAKFAST
const EXIT_ROUTE_POINT := Vector3(-2.42, 0.03, 4.08)
const EXIT_WAIT := Vector3(-2.45, 0.03, 4.22)
const EXIT_THRESHOLD := Vector3(-2.45, 0.03, 5.22)
const EXIT_OUTSIDE := Vector3(-2.45, 0.03, 6.12)

func _ready() -> void:
	var begin := Time.get_ticks_usec()
	room_title = "Sala e cozinha"
	targets = {"Upstairs": "Subir as escadas", "Sofa": "Sofá", "TV": "Televisão", "Fridge": "Geladeira", "Stove": "Fogão", "Sink": "Pia", "Table": "Tomar café com meus pais", "Service": "Área de serviço", "Exit": "Porta principal"}
	setup_area()
	passage.opened_angle = -PI / 2.0
	_reset()
	breakfast = BREAKFAST.new()
	add_child(breakfast)
	breakfast.setup(self)
	PerformanceProbe.record_operation("cozinha.preparacao_familia_e_interface", begin)
	GameState.set_flag("stairs")
	_refresh_breakfast_target()
	ui.refresh_goals()
	SceneRouter.prepare(SceneRouter.HALLWAY)
	if SaveSystem.restore_position(self, player, camera):
		return
	SaveSystem.request_checkpoint(self)
	if GameState.has_flag("entering_downstairs"):
		GameState.set_flag("entering_downstairs", false)
		player.visual.rotation.y = 0.0
		camera.snap_to_target()

func _refresh_breakfast_target() -> void:
	if GameState.has_flag("breakfast_completed"):
		targets["Table"] = "Mesa do café"
	targets["Exit"] = "Sair para a escola" if GameState.can_leave_house() else "Porta principal"

func _interact() -> void:
	if target_id == "Upstairs":
		_switch_area(SceneRouter.HALLWAY, "returning_upstairs")
	elif target_id == "Table":
		if GameState.has_flag("breakfast_completed"):
			_show("dialogue", "Dawn", "Já terminei de tomar café.", [["next", "Continuar"]])
		else:
			breakfast.start()
	elif target_id == "Exit":
		if GameState.can_leave_house():
			_depart_for_school()
		else:
			var missing := GameState.missing_house_requirements()
			var thought := "Ainda preciso " + "; ".join(missing) + "."
			if not GameState.owns("phone") or not GameState.owns("keys"):
				thought = str(comments.get("exit_forgotten", "Hmm... Acho que estou esquecendo algo.")) + " " + thought + " " + str(comments.get("exit_return_room", "Vou voltar ao quarto."))
			_show("dialogue", "Dawn", thought, [["next", "Continuar"]])
	elif not target_id.is_empty():
		_say(target_id.to_lower())

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		super._input(event)
		return
	if is_instance_valid(breakfast) and breakfast.active:
		if not event.is_echo() and (event.is_action_pressed("interact") or event.is_action_pressed("dialogue_next")):
			get_viewport().set_input_as_handled()
			ui.request_dialogue_advance()
		return
	super._input(event)

func _select(action: String) -> void:
	if is_instance_valid(breakfast) and breakfast.active:
		if action == "next":
			breakfast.next_line()
		return
	super._select(action)

func _unlock() -> void:
	_refresh_breakfast_target()
	super._unlock()

# Use the same approved player, door pivot and approach helpers as breakfast.
# No exterior gameplay: the landing is a temporary visual transition only.
func _depart_for_school() -> void:
	if busy or not GameState.can_leave_house() or GameState.has_flag("leave_house"):
		return
	var route: Array[Vector3] = breakfast._route(player.global_position, EXIT_ROUTE_POINT)
	if route.is_empty():
		_show("dialogue", "Dawn", "Preciso me aproximar da porta pelo lado da sala.", [["next", "Continuar"]])
		return
	route.append(EXIT_WAIT)
	_lock()
	var old_size := camera.size
	var old_center := camera.room_center
	var old_follow := camera.follow_amount
	var old_layer := player.collision_layer
	var old_mask := player.collision_mask
	await breakfast._walk_path(route, 1.45)
	await breakfast._turn_to(0.0)
	var focus := breakfast._move_camera(10.6, Vector3(-2.1, 0.9, 4.15), 0.0)
	await focus.finished
	await passage.reach(player.model)
	passage.show_landing(true)
	await passage.animate_open(true)
	await passage.release(player.model)
	# The closed-door static guard is preserved for manual play. Only the
	# scripted crossing temporarily ignores collision; no free exterior movement.
	player.collision_layer = 0
	player.collision_mask = 0
	var crossing: Array[Vector3] = [EXIT_THRESHOLD, EXIT_OUTSIDE]
	await breakfast._walk_path(crossing, 1.45)
	await passage.fade_to_black(true)
	await passage.animate_open(false)
	passage.show_landing(false)
	GameState.set_flag("leave_house")
	var result := SceneRouter.open(SceneRouter.HOUSE_COMPLETE)
	if result != OK:
		# If scene loading fails, restore all gameplay state inside the house.
		GameState.set_flag("leave_house", false)
		player.reset_at(EXIT_WAIT)
		player.collision_layer = old_layer
		player.collision_mask = old_mask
		camera.size = old_size
		camera.room_center = old_center
		camera.follow_amount = old_follow
		camera.snap_to_target()
		await passage.fade_to_black(false)
		_unlock()
		_show("dialogue", "Sistema", "Não foi possível concluir a transição: " + error_string(result), [["next", "Voltar"]])
