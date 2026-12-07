extends Node3D
@onready var report: Label = %Report

func _ready() -> void:
	%BackButton.pressed.connect(_back)
	var chapter := Narrative.chapter()
	var title: String = str(chapter.get("title", "Dados indisponíveis"))
	report.text = "Cena técnica 3D • Câmera fixa • Sem controle de personagem\nCapítulo carregado: " + title + "\nRenderizador configurado: " + str(ProjectSettings.get_setting("rendering/renderer/rendering_method"))

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_back()

func _back() -> void:
	var result := SceneRouter.open(SceneRouter.MAIN_MENU)
	if result != OK:
		report.text = error_string(result)
