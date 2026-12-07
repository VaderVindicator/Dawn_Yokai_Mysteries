extends Node
## Carrega dados narrativos; a apresentação dos diálogos será feita em outra etapa.
const CHAPTER_PATH := "res://data/chapters/chapter_01.json"

func read_json(path: String) -> Dictionary:
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		push_error("Falha ao abrir: " + path)
		return {}
	var parser := JSON.new()
	if parser.parse(file.get_as_text()) != OK:
		push_error("JSON inválido: " + path + " / " + parser.get_error_message())
		return {}
	if not parser.data is Dictionary:
		push_error("Esperado um objeto JSON: " + path)
		return {}
	return parser.data as Dictionary

func chapter() -> Dictionary:
	return read_json(CHAPTER_PATH)
