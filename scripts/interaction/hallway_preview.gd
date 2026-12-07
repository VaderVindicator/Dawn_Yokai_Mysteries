extends "res://scripts/interaction/house_area.gd"
## Corredor e escadaria. Mantém a passagem animada de/para o quarto aprovada.
const WAIT_POINT := Vector3(-1.5, 0.03, 0.35)
const CROSS_POINT := Vector3(-1.5, 0.03, -0.82)

func _ready() -> void:
	room_title = "Corredor e escadas"
	targets = {"Bedroom": "Voltar ao quarto", "Parents": "Quarto dos pais", "Downstairs": "Entrar na sala e cozinha"}
	setup_area()
	player.floor_snap_length = 0.22
	player.floor_constant_speed = true
	passage.configure_shared($Geometry/BedroomDoor)
	_reset()
	SceneRouter.prepare(SceneRouter.LIVING_KITCHEN)
	if SaveSystem.restore_position(self, player, camera):
		return
	SaveSystem.request_checkpoint(self)
	if GameState.has_flag("entering_hallway"):
		GameState.set_flag("entering_hallway", false)
		_arrive()
	elif GameState.has_flag("returning_upstairs"):
		GameState.set_flag("returning_upstairs", false)
		player.reset_at($Interactables/ReturnFromDownstairs.global_position + Vector3(0, 0.03, 0))
		player.visual.rotation.y = PI
		camera.snap_to_target()

func _interact() -> void:
	match target_id:
		"Bedroom":
			_return_room()
		"Parents":
			_say("parents")
		"Downstairs":
			_switch_area(SceneRouter.LIVING_KITCHEN, "entering_downstairs")

func _arrive() -> void:
	_lock()
	passage.set_black_instant()
	passage.set_open_instant()
	player.reset_at(CROSS_POINT)
	player.visual.rotation.y = 0.0
	camera.snap_to_target()
	await passage.fade_to_black(false)
	await passage.walk(player, player.model, player.visual, WAIT_POINT)
	await passage.animate_open(false)
	_unlock()

func _return_room() -> void:
	if busy:
		return
	_lock()
	await passage.walk(player, player.model, player.visual, WAIT_POINT)
	passage.face(player, player.visual, Vector3(-2.11, 0.03, -1.49))
	await passage.reach(player.model)
	await passage.animate_open(true)
	await passage.release(player.model)
	await passage.walk(player, player.model, player.visual, CROSS_POINT)
	# Finish the fade before entering the off-map threshold.
	await passage.fade_to_black(true)
	await passage.walk(player, player.model, player.visual, Vector3(-1.5, 0.03, -1.53), 1.45)
	GameState.set_flag("returning_bedroom")
	var result := SceneRouter.open(SceneRouter.BEDROOM)
	if result != OK:
		GameState.set_flag("returning_bedroom", false)
		player.reset_at(WAIT_POINT)
		await passage.animate_open(false)
		await passage.fade_to_black(false)
		_unlock()
		_show("dialogue", "Sistema", error_string(result), [["next", "Voltar"]])
