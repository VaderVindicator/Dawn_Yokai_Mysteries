extends Node
## Estado da sessão em memória; SaveSystem serializa somente pontos estáveis.
signal session_reset
signal flag_changed(flag: String, value: bool)
var flags: Dictionary = {}
var chapter_id: String = "chapter_01"
var outfit: String = "pajamas"
const ITEM_FLAGS := {"backpack": "backpack_collected", "phone": "phone_collected", "keys": "keys_collected"}

func reset_session() -> void:
	flags.clear()
	chapter_id = "chapter_01"
	outfit = "pajamas"
	session_reset.emit()

func set_flag(flag: String, value: bool = true) -> void:
	flags[flag] = value
	flag_changed.emit(flag, value)

func has_flag(flag: String) -> bool:
	return bool(flags.get(flag, false))

func collect(item_id: String) -> bool:
	if not ITEM_FLAGS.has(item_id) or owns(item_id):
		return false
	set_flag(str(ITEM_FLAGS[item_id]))
	return true

func owns(item_id: String) -> bool:
	return ITEM_FLAGS.has(item_id) and has_flag(str(ITEM_FLAGS[item_id]))

func choose_outfit(id: String) -> void:
	if id not in ["pajamas", "school_navy", "school_cardigan", "casual"]:
		return
	outfit = id
	set_flag("dressed", id in ["school_navy", "school_cardigan"])

func can_leave_bedroom() -> bool:
	return has_flag("dressed") and owns("backpack")

# Celular e chaves são opcionais ao sair do quarto, mas obrigatórios ao sair de casa.
func can_leave_house() -> bool:
	return missing_house_requirements().is_empty()

func missing_house_requirements() -> Array[String]:
	var missing: Array[String] = []
	if not has_flag("dressed"):
		missing.append("vestir o uniforme escolar")
	if not owns("backpack"):
		missing.append("pegar a mochila")
	if not has_flag("breakfast_completed"):
		missing.append("terminar o café da manhã com meus pais")
	if not owns("phone"):
		missing.append("pegar o celular")
	if not owns("keys"):
		missing.append("pegar as chaves")
	return missing
