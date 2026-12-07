extends Node
## Preferências da interface e teclas físicas. Nenhuma alteração no GameState.
signal changed
const PATH := "user://accessibility.cfg"
const DEFAULT_KEYS := {"move_forward": KEY_W, "move_back": KEY_S, "move_left": KEY_A, "move_right": KEY_D, "run": KEY_SHIFT, "interact": KEY_E, "inventory": KEY_I, "journal": KEY_J, "dialogue_next": KEY_SPACE, "reset_prototype": KEY_R}
const ACTION_NAMES := {"move_forward": "Mover para frente", "move_back": "Mover para trás", "move_left": "Mover à esquerda", "move_right": "Mover à direita", "run": "Correr", "interact": "Interagir", "inventory": "Inventário", "journal": "Diário", "dialogue_next": "Avançar diálogo", "reset_prototype": "Repor posição"}
const ARROWS := {"move_forward": KEY_UP, "move_back": KEY_DOWN, "move_left": KEY_LEFT, "move_right": KEY_RIGHT}
const DEFAULT_OPTIONS := {"text_scale": 100, "dialogue_speed": 48, "instant": false, "reduced_effects": false}
var keys: Dictionary = DEFAULT_KEYS.duplicate()
var options: Dictionary = DEFAULT_OPTIONS.duplicate()

func _ready() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(PATH) == OK:
		var stored_keys := DEFAULT_KEYS.duplicate()
		var stored_options := DEFAULT_OPTIONS.duplicate()
		for action in DEFAULT_KEYS:
			stored_keys[action] = cfg.get_value("keys", action, DEFAULT_KEYS[action])
		for option in DEFAULT_OPTIONS:
			stored_options[option] = cfg.get_value("accessibility", option, DEFAULT_OPTIONS[option])
		if valid_keys(stored_keys):
			keys = stored_keys
		options = sanitize_options(stored_options)
	_apply_keys()

func valid_key(action: String, code: int) -> bool:
	return (code >= KEY_A and code <= KEY_Z) or (code >= KEY_0 and code <= KEY_9) or (action == "run" and code == KEY_SHIFT) or (action == "dialogue_next" and code == KEY_SPACE)

func valid_keys(candidate: Dictionary) -> bool:
	var seen := []
	for action in DEFAULT_KEYS:
		var code: Variant = candidate.get(action)
		if typeof(code) != TYPE_INT or not valid_key(action, int(code)) or code in seen:
			return false
		seen.append(code)
	return true

func sanitize_options(candidate: Dictionary) -> Dictionary:
	var result := DEFAULT_OPTIONS.duplicate()
	for key in ["text_scale", "dialogue_speed"]:
		var value: Variant = candidate.get(key)
		var allowed := [100, 115, 130] if key == "text_scale" else [24, 48, 80]
		if typeof(value) == TYPE_INT and value in allowed:
			result[key] = value
	for key in ["instant", "reduced_effects"]:
		if typeof(candidate.get(key)) == TYPE_BOOL:
			result[key] = candidate[key]
	return result

func _apply_keys() -> void:
	for action in DEFAULT_KEYS:
		Input.action_release(action)
		InputMap.action_erase_events(action)
		_add_key(action, int(keys[action]))
		if ARROWS.has(action):
			_add_key(action, int(ARROWS[action]))

func _add_key(action: String, code: int) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	InputMap.action_add_event(action, event)

func save(candidate_keys: Dictionary, candidate_options: Dictionary) -> Error:
	if not valid_keys(candidate_keys):
		return ERR_INVALID_PARAMETER
	var normalized := sanitize_options(candidate_options)
	var cfg := ConfigFile.new()
	for action in DEFAULT_KEYS:
		cfg.set_value("keys", action, candidate_keys[action])
	for option in normalized:
		cfg.set_value("accessibility", option, normalized[option])
	var result := cfg.save(PATH)
	if result != OK:
		return result
	keys = candidate_keys.duplicate()
	options = normalized
	_apply_keys()
	changed.emit()
	return OK

func key_name(code: int) -> String:
	if code == KEY_SPACE:
		return "Espaço"
	if code == KEY_SHIFT:
		return "Shift"
	return OS.get_keycode_string(code)

func binding(action: String) -> String:
	return key_name(int(keys[action]))

func text_size(base: int) -> int:
	return roundi(base * float(options["text_scale"]) / 100.0)

func footer_hint() -> String:
	return "%s: Inventário • %s: Diário | %s: interagir • %s/%s/%s/%s ou setas: mover • %s: correr • %s: posição" % [binding("inventory"), binding("journal"), binding("interact"), binding("move_forward"), binding("move_left"), binding("move_back"), binding("move_right"), binding("run"), binding("reset_prototype")]

func dialogue_hint(complete: bool) -> String:
	return "%s / %s: %s • Esc: pausar" % [binding("dialogue_next"), binding("interact"), "continuar" if complete else "mostrar tudo"]

func collection_hint() -> String:
	return "%s: inventário • %s: diário • Esc: fechar" % [binding("inventory"), binding("journal")]
