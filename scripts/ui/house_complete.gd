extends Control
## End of the playable residential section, not the end of chapter 01.
@onready var summary: Label = %Summary
@onready var menu: Button = %Menu
@onready var replay: Button = %Replay
@onready var feedback: Label = %Feedback

func _ready() -> void:
	menu.pressed.connect(_menu)
	replay.pressed.connect(_replay)
	# Direct editor launch does not falsely report completed objectives.
	if not GameState.has_flag("leave_house") or not GameState.can_leave_house():
		summary.text = "Sequência residencial ainda não concluída."
		$Center/Content/Title.text = "Sequência residencial"
		$Center/Content/Description.text = "Inicie uma partida para completar os objetivos."
		menu.grab_focus()
		return
	summary.text = "[OK]  Uniforme escolar\n[OK]  Mochila\n[OK]  Café da manhã\n[OK]  Celular\n[OK]  Chaves\n[OK]  Sair de casa"
	menu.grab_focus()
	SaveSystem.finish_scene(self)

func _menu() -> void:
	_go(SceneRouter.MAIN_MENU)

func _replay() -> void:
	_go(SceneRouter.OPENING, true)

func _go(path: String, restart: bool = false) -> void:
	menu.disabled = true
	replay.disabled = true
	var result := SceneRouter.start_new_game() if restart else SceneRouter.open(path)
	if result != OK:
		feedback.text = error_string(result)
		menu.disabled = false
		replay.disabled = false

func _unhandled_key_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") and not event.is_echo() and not menu.disabled:
		get_viewport().set_input_as_handled()
		_menu()
