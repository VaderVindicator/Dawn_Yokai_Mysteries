extends Node
## Referências fortes de geometria gerada. Instâncias continuam donas de suas malhas.
var dawn_meshes: Dictionary = {}
var family_meshes: Dictionary = {}
var jun_meshes: Dictionary = {}
var jun_faces: Dictionary = {}
var route_grid: AStarGrid2D
var route_boxes: Array = []
var released_entries := 0
var last_scene := ""
var stable_frames := 0
const BATCH := 16
const RESIDENTIAL := ["dawn_bedroom", "hallway", "living_kitchen"]
const CINEMATIC := ["opening_story", "summer_preview"]

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS

func counts() -> Dictionary:
	return {"dawn": dawn_meshes.size(), "family": family_meshes.size(), "jun": jun_meshes.size(), "face": jun_faces.size(), "route": int(route_grid != null), "released": released_entries}

func _process(_delta: float) -> void:
	var host := get_tree().current_scene
	if host == null:
		stable_frames = 0
		return
	var scene := host.scene_file_path.get_file().get_basename()
	if scene != last_scene:
		last_scene = scene
		stable_frames = 0
	stable_frames += 1
	# Não compete com a entrada da cena ou uma sequência de troca rápida.
	if stable_frames < 8:
		return
	var home := scene in RESIDENTIAL
	var cinema := scene in CINEMATIC
	var family_lab := scene in ["family_model_preview", "breakfast_preview"]
	var dawn_lab := scene in ["dawn_model_preview", "breakfast_preview", "technical_room"]
	var jun_lab := scene == "jun_model_preview"
	# Uma família de recursos por quadro; referências de instâncias vivas não são tocadas.
	if not cinema and not jun_lab and _release_batch(jun_faces, "jun_face"):
		return
	if not cinema and not jun_lab and _release_batch(jun_meshes, "jun"):
		return
	if not home and not family_lab and _release_batch(family_meshes, "familia"):
		return
	if not home and not cinema and not dawn_lab and _release_batch(dawn_meshes, "dawn"):
		return
	if not home and not family_lab and route_grid != null:
		var begin := Time.get_ticks_usec()
		route_grid = null
		route_boxes.clear()
		released_entries += 1
		PerformanceProbe.record_operation("memoria.liberar_cache", begin, "grade_rotas")

func _release_batch(cache: Dictionary, detail: String) -> bool:
	if cache.is_empty():
		return false
	var begin := Time.get_ticks_usec()
	var keys := cache.keys()
	var amount := mini(BATCH, keys.size())
	for i in range(amount):
		cache.erase(keys[i])
	# Não mantém uma segunda lista de referências após sair da função.
	keys.clear()
	released_entries += amount
	PerformanceProbe.record_operation("memoria.liberar_cache", begin, detail + ":" + str(amount))
	return true
