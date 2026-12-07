extends Node
## Checkpoints versionados; somente cenas e indicadores narrativos conhecidos.
const Router = preload("res://scripts/core/scene_router.gd")
const DIRECTORY := "user://saves"
const SCHEMA := 1
const SLOTS := ["slot_01", "slot_02", "slot_03", "auto"]
const LOCATIONS := {
	Router.BEDROOM: "Quarto de Dawn",
	Router.HALLWAY: "Corredor e escadas",
	Router.LIVING_KITCHEN: "Sala e cozinha",
	Router.HOUSE_COMPLETE: "A caminho da escola"
}
const FLAGS := ["opening_resolved", "opening_skipped", "wakeup_seen", "dressed", "backpack_collected", "phone_collected", "keys_collected", "leave_room", "stairs", "breakfast_completed", "steve_departed", "leave_house"]
const OUTFITS := ["pajamas", "school_navy", "school_cardigan", "casual"]
const GOALS := ["dressed", "backpack_collected", "leave_room", "stairs", "breakfast_completed", "phone_collected", "keys_collected", "leave_house"]
var elapsed: float = 0.0
var pending: Dictionary = {}
var checkpoint: WeakRef
var last_auto_error: Error = OK

func _ready() -> void:
	GameState.session_reset.connect(_new_session)

func _new_session() -> void:
	elapsed = 0.0
	pending.clear()
	checkpoint = null
	last_auto_error = OK

func _process(delta: float) -> void:
	var host := get_tree().current_scene
	if host == null or not LOCATIONS.has(host.scene_file_path):
		return
	if host.scene_file_path != Router.HOUSE_COMPLETE:
		elapsed += delta
	if checkpoint != null:
		var target: Object = checkpoint.get_ref()
		if not is_instance_valid(target) or target != host:
			checkpoint = null
		elif can_save(host):
			checkpoint = null
			var begin := Time.get_ticks_usec()
			last_auto_error = _write("auto", _snapshot(host))
			PerformanceProbe.record_operation("save.auto", begin)
			if last_auto_error != OK:
				push_warning("Salvamento automático não gravado: " + error_string(last_auto_error))

func request_checkpoint(host: Node) -> void:
	checkpoint = weakref(host)

func can_save(host: Node) -> bool:
	if not is_instance_valid(host) or not LOCATIONS.has(host.scene_file_path):
		return false
	if not GameState.has_flag("opening_resolved") or not GameState.has_flag("wakeup_seen"):
		return false
	if host.scene_file_path == Router.HOUSE_COMPLETE:
		return GameState.has_flag("leave_house") and GameState.can_leave_house()
	if not host.has_method("save_ready") or not bool(host.call("save_ready")):
		return false
	var player := host.get_node("Characters/Dawn") as DawnPlayerController
	return _valid_position(host.scene_file_path, player.global_position)

func save_manual(slot: String, host: Node) -> Error:
	if slot not in SLOTS or slot == "auto" or not can_save(host):
		return ERR_UNAVAILABLE
	var begin := Time.get_ticks_usec()
	var result := _write(slot, _snapshot(host))
	PerformanceProbe.record_operation("save.manual", begin, slot)
	return result

func _snapshot(host: Node) -> Dictionary:
	var state: Dictionary = {}
	for key in FLAGS:
		state[key] = GameState.has_flag(key)
	var position := Vector3.ZERO
	var yaw := 0.0
	if host.scene_file_path != Router.HOUSE_COMPLETE:
		var player := host.get_node("Characters/Dawn") as DawnPlayerController
		position = player.global_position
		yaw = wrapf(player.visual.rotation.y, -PI, PI)
	var revision := 1
	for slot in SLOTS:
		var previous := read_slot(slot)
		if not previous.is_empty():
			revision = maxi(revision, int(previous["revision"]) + 1)
	return {"schema": SCHEMA, "revision": revision, "chapter": GameState.chapter_id,
		"scene": host.scene_file_path, "outfit": GameState.outfit, "flags": state,
		"position": [position.x, position.y, position.z], "yaw": yaw,
		"seconds": int(elapsed), "date": Time.get_datetime_string_from_system(false, true)}

func _number(value: Variant) -> bool:
	return (value is float or value is int) and is_finite(float(value))

func _integer(value: Variant, lower: int, upper: int) -> bool:
	return _number(value) and float(value) == floorf(float(value)) and float(value) >= lower and float(value) <= upper

func _valid_position(scene: String, p: Vector3) -> bool:
	# Envelope dos pisos originais; a gravação só ocorre com o controlador apoiado.
	match scene:
		Router.BEDROOM:
			return absf(p.x) <= 4.0 and absf(p.z) <= 3.5 and absf(p.y) <= 0.25
		Router.HALLWAY:
			if p.z <= 2.15:
				return p.x >= -3.6 and p.x <= 4.6 and p.z >= -1.65 and absf(p.y) <= 0.25
			return p.x >= 1.65 and p.x <= 4.15 and p.z <= 9.15 and p.y >= -2.95 and p.y <= 0.25
		Router.LIVING_KITCHEN:
			return absf(p.y) <= 0.25 and ((absf(p.x) <= 7.0 and absf(p.z) <= 5.0) or (absf(p.x) <= 1.35 and p.z >= -6.30 and p.z < -5.0))
		Router.HOUSE_COMPLETE:
			return p == Vector3.ZERO
	return false

func _valid(data: Dictionary) -> bool:
	if not _integer(data.get("schema"), SCHEMA, SCHEMA) or not _integer(data.get("revision"), 1, 2000000000):
		return false
	if data.get("chapter") != "chapter_01" or data.get("scene") not in LOCATIONS or data.get("outfit") not in OUTFITS:
		return false
	if not _integer(data.get("seconds"), 0, 2000000000) or not data.get("date") is String or str(data["date"]).length() != 19:
		return false
	var f: Variant = data.get("flags")
	if not f is Dictionary or f.size() != FLAGS.size():
		return false
	for key in FLAGS:
		if not f.has(key) or not f[key] is bool:
			return false
	if not f["opening_resolved"] or not f["wakeup_seen"] or f["dressed"] != (data["outfit"] in ["school_navy", "school_cardigan"]):
		return false
	if f["steve_departed"] != f["breakfast_completed"] or (f["stairs"] and not f["leave_room"]) or (f["breakfast_completed"] and not f["stairs"]) or (f["leave_room"] and not f["backpack_collected"]):
		return false
	var scene: String = data["scene"]
	if scene != Router.BEDROOM and not f["leave_room"]:
		return false
	if scene in [Router.LIVING_KITCHEN, Router.HOUSE_COMPLETE] and not f["stairs"]:
		return false
	if f["leave_house"] != (scene == Router.HOUSE_COMPLETE):
		return false
	if f["leave_house"] and (not f["dressed"] or not f["backpack_collected"] or not f["breakfast_completed"] or not f["phone_collected"] or not f["keys_collected"]):
		return false
	var coords: Variant = data.get("position")
	if not coords is Array or coords.size() != 3 or not _number(data.get("yaw")) or absf(float(data["yaw"])) > PI + 0.001:
		return false
	for coordinate in coords:
		if not _number(coordinate) or absf(float(coordinate)) > 100.0:
			return false
	return _valid_position(scene, Vector3(float(coords[0]), float(coords[1]), float(coords[2])))

func _path(slot: String) -> String:
	return DIRECTORY + "/" + slot + ".json"

func _read_path(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null or file.get_length() > 32768:
		return {}
	var envelope: Variant = JSON.parse_string(file.get_as_text())
	if not envelope is Dictionary or not envelope.get("payload") is String or not envelope.get("sha256") is String:
		return {}
	var payload: String = envelope["payload"]
	if payload.sha256_text() != envelope["sha256"]:
		return {}
	var data: Variant = JSON.parse_string(payload)
	if not data is Dictionary or not _valid(data):
		return {}
	return data

func read_slot(slot: String) -> Dictionary:
	if slot not in SLOTS:
		return {}
	var data := _read_path(_path(slot))
	return data if not data.is_empty() else _read_path(_path(slot) + ".bak")

func occupied(slot: String) -> bool:
	return slot in SLOTS and (FileAccess.file_exists(_path(slot)) or FileAccess.file_exists(_path(slot) + ".bak"))

func _write(slot: String, data: Dictionary) -> Error:
	if slot not in SLOTS or not _valid(data):
		return ERR_INVALID_DATA
	var result := DirAccess.make_dir_recursive_absolute(DIRECTORY)
	if result != OK and result != ERR_ALREADY_EXISTS:
		return result
	result = OK
	var path := _path(slot)
	var temp := path + ".tmp"
	var backup := path + ".bak"
	var payload := JSON.stringify(data, "", true, true)
	var file := FileAccess.open(temp, FileAccess.WRITE)
	if file == null:
		return FileAccess.get_open_error()
	file.store_string(JSON.stringify({"payload": payload, "sha256": payload.sha256_text()}))
	file.flush()
	result = file.get_error()
	file.close()
	if result != OK:
		return result
	if _read_path(temp).is_empty():
		return ERR_FILE_CORRUPT
	# Só substituir depois de verificar o temporário; preservar a última cópia válida.
	if FileAccess.file_exists(path):
		if not _read_path(path).is_empty():
			if FileAccess.file_exists(backup):
				result = DirAccess.remove_absolute(backup)
				if result != OK:
					return result
			result = DirAccess.rename_absolute(path, backup)
		else:
			result = DirAccess.remove_absolute(path)
		if result != OK:
			return result
	result = DirAccess.rename_absolute(temp, path)
	return result # Se falhar, read_slot ainda consulta a cópia anterior.

func latest_slot() -> String:
	var best := ""
	var revision := 0
	for slot in SLOTS:
		var data := read_slot(slot)
		if not data.is_empty() and int(data["revision"]) > revision:
			best = slot
			revision = int(data["revision"])
	return best

func slot_name(slot: String) -> String:
	return "Automático" if slot == "auto" else "Espaço " + slot.right(2)

func description(slot: String) -> String:
	var data := read_slot(slot)
	if data.is_empty():
		return "Arquivo inválido ou incompatível" if occupied(slot) else "Nenhuma partida salva"
	var count := 0
	for goal in GOALS:
		if data["flags"][goal]:
			count += 1
	var seconds := int(data["seconds"])
	var recovered := " • cópia anterior" if _read_path(_path(slot)).is_empty() else ""
	return "%s • %d/8 objetivos\n%s • %02dh %02dmin%s" % [LOCATIONS[data["scene"]], count, str(data["date"]).substr(0, 16), floori(seconds / 3600.0), floori(seconds / 60.0) % 60, recovered]

func load_slot(slot: String) -> Error:
	var data := read_slot(slot)
	if data.is_empty():
		return ERR_FILE_CORRUPT if occupied(slot) else ERR_FILE_NOT_FOUND
	var tree := get_tree()
	var was_paused := tree.paused
	tree.paused = false
	var result := SceneRouter.open(str(data["scene"]))
	if result != OK:
		tree.paused = was_paused
		return result
	# change_scene_to_file remove a cena anterior agora; a próxima entra no fim do quadro.
	checkpoint = null
	last_auto_error = OK
	pending = data
	elapsed = float(data["seconds"])
	GameState.chapter_id = str(data["chapter"])
	GameState.outfit = str(data["outfit"])
	GameState.flags = data["flags"].duplicate(true)
	return OK

func restore_position(host: Node, player: DawnPlayerController, camera: DawnFollowCamera) -> bool:
	if pending.is_empty() or pending["scene"] != host.scene_file_path:
		return false
	var coords: Array = pending["position"]
	player.reset_at(Vector3(float(coords[0]), float(coords[1]), float(coords[2])) + Vector3(0, 0.015, 0))
	player.visual.rotation.y = float(pending["yaw"])
	camera.snap_to_target()
	pending.clear()
	return true

func finish_scene(host: Node) -> void:
	if not pending.is_empty() and pending["scene"] == host.scene_file_path:
		pending.clear() # Carregar não sobrescreve o automático.
	else:
		request_checkpoint(host)
