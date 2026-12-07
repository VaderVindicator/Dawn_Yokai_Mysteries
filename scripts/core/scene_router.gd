extends Node
## Rotas centrais; quarto jogável e cena técnica original disponíveis no menu.
const MAIN_MENU := "res://scenes/menus/main_menu.tscn"
const TECHNICAL_ROOM := "res://scenes/technical/technical_room.tscn"
const BEDROOM := "res://scenes/chapter_01/dawn_bedroom.tscn"
const MODEL_PREVIEW := "res://scenes/characters/dawn_model_preview.tscn"
const BREAKFAST_PREVIEW := "res://scenes/characters/breakfast_preview.tscn"
const FAMILY_PREVIEW := "res://scenes/characters/family_model_preview.tscn"
const HALLWAY := "res://scenes/chapter_01/hallway.tscn"
const LIVING_KITCHEN := "res://scenes/chapter_01/living_kitchen.tscn"

const CREATURE_PREVIEW := "res://scenes/characters/creature_model_preview.tscn"
const JUN_PREVIEW := "res://scenes/characters/jun_model_preview.tscn"
const SUMMER_PREVIEW := "res://scenes/cinematics/summer_preview.tscn"
const OPENING := "res://scenes/cinematics/opening_story.tscn"

const HOUSE_COMPLETE := "res://scenes/chapter_01/house_complete.tscn"

# Abertura e quarto: preparação antecipada de uso único; escadas: cache de vizinhos.
var prepared: Dictionary = {}
var preparing: Dictionary = {}
var transition_started: int = 0
var transition_previous_frame: int = 0
var transition_peak_ms: float = 0.0
var transition_frames: int = 0
var transition_path := ""
var route_started := 0
var route_path := ""
var first_tick_started := 0
var first_tick_path := ""
var menu_warmup_done := false
var trim_countdown := 0

# Editor and internal debug builds retain labs; public feature always wins.
func technical_enabled() -> bool:
	return OS.is_debug_build() and not OS.has_feature("dawn_public")

func _ready() -> void:
	get_tree().scene_changed.connect(_on_scene_changed)

# Primeiro menu antecipa a abertura; retornos ao menu não recarregam recursos
# recém-liberados. Nova partida continua usando prepare + wait_prepared.
func prepare_initial_menu() -> void:
	if menu_warmup_done:
		return
	menu_warmup_done = true
	prepare(OPENING)

func prepare(path: String) -> void:
	if path not in [HALLWAY, LIVING_KITCHEN, OPENING, BEDROOM] or prepared.has(path) or preparing.has(path):
		return
	var result := ResourceLoader.load_threaded_request(path, "PackedScene", false)
	if result == OK:
		preparing[path] = Time.get_ticks_usec()
	else:
		push_warning("Pré-carregamento indisponível: " + path + " • " + error_string(result))

func _poll_prepared() -> void:
	for path in preparing.keys():
		var state := ResourceLoader.load_threaded_get_status(path)
		if state == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			continue
		if state == ResourceLoader.THREAD_LOAD_LOADED:
			var packed := ResourceLoader.load_threaded_get(path) as PackedScene
			if packed != null and _keep_prepared(str(path)):
				prepared[path] = packed
		else:
			push_warning("Pré-carregamento falhou: " + str(path))
		PerformanceProbe.record_operation("recursos.carregamento_antecipado", int(preparing[path]), str(path))
		preparing.erase(path)

func is_preparing(path: String) -> bool:
	_poll_prepared()
	return preparing.has(path)

# Espera responsiva; em caso de falha open() ainda possui o caminho normal.
func wait_prepared(path: String) -> void:
	var begin := Time.get_ticks_usec()
	while is_preparing(path):
		await get_tree().process_frame
	PerformanceProbe.record_operation("recursos.espera", begin, path)

func start_stair_trace(path: String, waiting_ms: int) -> void:
	transition_path = path
	transition_started = Time.get_ticks_usec()
	transition_previous_frame = transition_started
	transition_peak_ms = 0.0
	transition_frames = 0
	if technical_enabled():
		print("[Escadas] destino=", path, " espera_ms=", waiting_ms, " cache=", prepared.has(path))

func cancel_stair_trace() -> void:
	transition_path = ""

func _keep_prepared(path: String) -> bool:
	var host := get_tree().current_scene
	if host == null:
		return true
	match host.scene_file_path:
		MAIN_MENU:
			return path == OPENING
		OPENING:
			return path == BEDROOM
		BEDROOM, HALLWAY, LIVING_KITCHEN:
			return path in [BEDROOM, HALLWAY, LIVING_KITCHEN]
	return false

func _trim_prepared() -> bool:
	for path in prepared.keys():
		if not _keep_prepared(str(path)):
			var begin := Time.get_ticks_usec()
			prepared.erase(path)
			PerformanceProbe.record_operation("memoria.liberar_cenas", begin, str(path))
			return true
	return false

func _on_scene_changed() -> void:
	trim_countdown = 8
	if route_started != 0:
		PerformanceProbe.record_operation("cena.ate_scene_changed", route_started, route_path)
		first_tick_started = Time.get_ticks_usec()
		first_tick_path = route_path
		route_started = 0
	if transition_path.is_empty():
		return
	var host := get_tree().current_scene
	if host == null or host.scene_file_path != transition_path:
		cancel_stair_trace()
		return
	if technical_enabled():
		print("[Escadas] cena_pronta_ms=", snappedf(float(Time.get_ticks_usec() - transition_started) / 1000.0, 0.01))

func _process(_delta: float) -> void:
	if first_tick_started != 0:
		PerformanceProbe.record_operation("cena.primeiro_tick", first_tick_started, first_tick_path)
		first_tick_started = 0
	_poll_prepared()
	if trim_countdown > 1:
		trim_countdown -= 1
	elif trim_countdown == 1 and get_tree().current_scene != null:
		if not _trim_prepared():
			trim_countdown = 0
	if transition_path.is_empty():
		return
	var host := get_tree().current_scene
	if host == null:
		return
	if host.scene_file_path != transition_path:
		cancel_stair_trace()
		return
	var now := Time.get_ticks_usec()
	transition_peak_ms = maxf(transition_peak_ms, float(now - transition_previous_frame) / 1000.0)
	transition_previous_frame = now
	transition_frames += 1
	if transition_frames >= 120:
		if technical_enabled():
			print("[Escadas] maior_intervalo_ms=", snappedf(transition_peak_ms, 0.01), " amostra_quadros=", transition_frames)
		cancel_stair_trace()

func open(path: String) -> Error:
	if not technical_enabled() and path not in [MAIN_MENU, OPENING, BEDROOM, HALLWAY, LIVING_KITCHEN, HOUSE_COMPLETE]:
		return ERR_UNAUTHORIZED
	_poll_prepared()
	var begin := Time.get_ticks_usec()
	var packed := prepared.get(path) as PackedScene
	if packed == null:
		if not ResourceLoader.exists(path, "PackedScene"):
			push_error("Cena não encontrada: " + path)
			return ERR_FILE_NOT_FOUND
		packed = ResourceLoader.load(path, "PackedScene") as PackedScene
		PerformanceProbe.record_operation("recursos.carregamento_sincrono", begin, path)
	if packed == null:
		return ERR_CANT_OPEN
	var instantiate_started := Time.get_ticks_usec()
	var result := get_tree().change_scene_to_packed(packed)
	PerformanceProbe.record_operation("cena.solicitar_troca", instantiate_started, path)
	if result == OK:
		route_started = begin
		route_path = path
		if path in [OPENING, BEDROOM]:
			prepared.erase(path)
	return result

# Uma nova sessão começa pela abertura, independentemente do ponto de origem.
func start_new_game() -> Error:
	var result := open(OPENING)
	if result == OK:
		GameState.reset_session()
	return result
