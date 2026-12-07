extends Node3D
## Relógio determinístico compartilhado: laboratório isolado ou abertura da partida.
@export var story_mode: bool = false
const DURATION := 66.0
const SHOT_STARTS := [0.0, 5.0, 10.0, 14.0, 20.0, 25.0, 31.0, 38.0, 43.0, 50.0, 56.0, 60.0]
const SHOT_NAMES := ["Passeio de verão", "Videogame no computador", "Videogame no celular", "Competição de natação", "Pódio", "Encontro com Jun", "Futuro imaginado", "Algo está errado", "A transformação", "Despertar assustado", "Retorno ao sono", "O despertador"]
const MONTAGE = preload("res://scripts/cinematics/summer_montage.gd")
const ROMANCE = preload("res://scripts/cinematics/romantic_montage.gd")
const NIGHTMARE = preload("res://scripts/cinematics/nightmare_montage.gd")
const WAKEUP = preload("res://scripts/cinematics/wakeup_montage.gd")
var wakeup: WAKEUP
var bedroom_environment: Environment
var nightmare: NIGHTMARE
var nightmare_environment: Environment
var summer_sun_energy: float
var summer_shadow_distance: float
var summer_shadow_blur: float
var romance: ROMANCE
var summer_environment: Environment
var dream_environment: Environment
var summer_sun: Color
var montage: MONTAGE
var shot_picker: OptionButton
const WALK_SPEED := 1.15
@onready var dawn: DawnPrototypeModel = $Dawn
@onready var camera: Camera3D = $Camera3D
@onready var audio: AudioStreamPlayer = $AudioStreamPlayer
var effects: AudioStreamPlayer
@onready var overlay_layer: CanvasLayer = $Interface
var elapsed: float = 0.0
var playing: bool = true
var rate: float = 1.0
var muted: bool = false
var seeking: bool = false
var timeline: HSlider
var status: Label
var play_button: Button
var rate_button: Button
var mute_button: Button
var controls: PanelContainer
var fade: ColorRect
var skip_dialog: ConfirmationDialog
var resume_after_dialog: bool = false
var leaving: bool = false
var loading: bool = false
var story_controls: PanelContainer
var story_status: Label
var story_pause_button: Button
var story_skip_button: Button
var story_mute_button: Button
const HANDOFF_COLOR := Color(0.045, 0.035, 0.055, 1.0)

func _ready() -> void:
	var ready_started := Time.get_ticks_usec()
	dawn.apply_outfit("casual")
	dawn.reset_pose()
	# O relógio cinematográfico já atualiza a pose explicitamente.
	dawn.set_process(false)
	camera.make_current()
	summer_environment = $WorldEnvironment.environment
	dream_environment = summer_environment.duplicate() as Environment
	dream_environment.background_color = Color("e5c4ce")
	dream_environment.ambient_light_color = Color("fff0e3")
	summer_sun = $Sun.light_color
	summer_sun_energy = $Sun.light_energy
	summer_shadow_distance = $Sun.directional_shadow_max_distance
	summer_shadow_blur = $Sun.shadow_blur
	nightmare_environment = dream_environment.duplicate() as Environment
	bedroom_environment = summer_environment.duplicate() as Environment
	audio.stream = preload("res://assets/audio/cinematics/opening_music_097.wav")
	audio.bus = "Music"
	effects = AudioStreamPlayer.new()
	effects.stream = preload("res://assets/audio/cinematics/opening_sfx_097.wav")
	effects.bus = "SFX"
	effects.volume_db = audio.volume_db
	add_child(effects)
	_build_interface()
	PerformanceProbe.record_operation("abertura.interface", ready_started)
	if story_mode:
		loading = true
		fade.color = HANDOFF_COLOR
		story_status.text = "Preparando a abertura…"
		_set_story_buttons_disabled(true)
		await get_tree().process_frame
		await get_tree().process_frame
		await _prepare_story()
		# Prepara o quarto sem avançar o relógio/áudio da abertura.
		story_status.text = "Preparando • próximo cenário"
		SceneRouter.prepare(SceneRouter.BEDROOM)
		await SceneRouter.wait_prepared(SceneRouter.BEDROOM)
		# Aguarda o término do último quadro de construção antes do relógio.
		await get_tree().process_frame
		await get_tree().process_frame
		loading = false
		_set_story_buttons_disabled(false)
	else:
		montage = MONTAGE.new()
		add_child(montage)
		romance = ROMANCE.new()
		add_child(romance)
	_apply_frame()
	_sync_audio()

func _prepare_step(caption: String, action: Callable) -> void:
	story_status.text = "Preparando • " + caption
	# O painel e o loop principal recebem um quadro entre operações indivisíveis.
	await get_tree().process_frame
	var begin := Time.get_ticks_usec()
	action.call()
	PerformanceProbe.record_operation("abertura.preparacao", begin, caption)

func _prepare_story() -> void:
	var begin := Time.get_ticks_usec()
	montage = MONTAGE.new()
	montage.defer_build = true
	montage.hide()
	add_child(montage)
	for i in range(MONTAGE.BUILD_STEPS):
		await _prepare_step("Verão %d/4" % (i + 1), montage.build_step.bind(i))
	romance = ROMANCE.new()
	romance.defer_build = true
	romance.hide()
	add_child(romance)
	for i in range(ROMANCE.BUILD_STEPS):
		await _prepare_step("Romance %d/9" % (i + 1), romance.build_step.bind(i))
	nightmare = NIGHTMARE.new()
	nightmare.hide()
	add_child(nightmare)
	await _prepare_step("Pesadelo • cenário", nightmare.build_garden.bind(romance.garden, romance.dawn, romance.jun, romance.petals))
	await _prepare_step("Pesadelo • Dawn", nightmare.build_dawn)
	await _prepare_step("Pesadelo • Jun", nightmare.build_jun)
	await _prepare_step("Pesadelo • criatura", nightmare.build_creature)
	await _prepare_step("Pesadelo • transformação", nightmare.finish_setup)
	wakeup = WAKEUP.new()
	wakeup.defer_build = true
	wakeup.hide()
	add_child(wakeup)
	await _prepare_step("Despertar • quarto", wakeup.build_room)
	await _prepare_step("Despertar • Dawn", wakeup.build_sleeper)
	await _prepare_step("Despertar • luzes", wakeup.finish_setup)
	wakeup.sleeper.set_process(false)
	wakeup.window_light.hide()
	wakeup.bedside_light.hide()
	wakeup.fill_light.hide()
	# Os subcenários já estão ocultos; _apply_frame seleciona o plano inicial.
	montage.show()
	romance.show()
	PerformanceProbe.record_operation("abertura.preparacao_total", begin)

func _process(delta: float) -> void:
	if loading or not playing or seeking or leaving:
		return
	elapsed = minf(DURATION, elapsed + delta * rate)
	if elapsed >= DURATION:
		playing = false
		_stop_audio()
	_apply_frame()
	if story_mode and elapsed >= DURATION:
		_finish_story(false)

func _ensure_nightmare() -> void:
	if is_instance_valid(nightmare):
		return
	nightmare = NIGHTMARE.new()
	add_child(nightmare)
	nightmare.setup(romance.garden, romance.dawn, romance.jun, romance.petals)

func _ensure_wakeup() -> void:
	if is_instance_valid(wakeup):
		return
	wakeup = WAKEUP.new()
	add_child(wakeup)
	# As poses do leito já sincronizam o rig explicitamente.
	wakeup.sleeper.set_process(false)
	wakeup.window_light.hide()
	wakeup.bedside_light.hide()
	wakeup.fill_light.hide()

func _apply_frame() -> void:
	var shot := 0
	for i in range(1, SHOT_STARTS.size()):
		if elapsed >= SHOT_STARTS[i]:
			shot = i
	var local_time := elapsed - float(SHOT_STARTS[shot])
	var shot_end := float(SHOT_STARTS[shot+1]) if shot+1 < SHOT_STARTS.size() else DURATION
	var shot_length := shot_end - float(SHOT_STARTS[shot])
	$Park.visible = shot == 0
	$WorldEnvironment.environment = summer_environment if shot < 5 else dream_environment
	$Sun.light_color = summer_sun if shot < 5 else Color("ffdfce")
	$Sun.light_energy = summer_sun_energy
	$Sun.directional_shadow_max_distance = summer_shadow_distance if shot < 9 else 24.0
	$Sun.shadow_blur = summer_shadow_blur if shot < 9 else 1.5
	if is_instance_valid(nightmare):
		nightmare.visible = shot >= 7 and shot < 9
		nightmare.violet_light.visible = shot >= 7 and shot < 9
	if is_instance_valid(wakeup):
		wakeup.visible = shot >= 9
		wakeup.window_light.visible = shot >= 9
		wakeup.bedside_light.visible = shot >= 9
		wakeup.fill_light.visible = shot >= 9
	$Sun.rotation = Vector3(-0.94, -0.62, 0) if shot < 9 else Vector3(deg_to_rad(-55.0), deg_to_rad(37.0), 0.0)
	dawn.visible = shot == 0
	if shot < 5 or shot >= 7:
		romance.select_shot(-1)
	if shot == 0:
		montage.select_shot(-1)
		_apply_walk()
	elif shot < 5:
		montage.apply_frame(shot-1, local_time, camera)
	elif shot < 7:
		montage.select_shot(-1)
		romance.apply_frame(shot-5,local_time,camera)
	elif shot < 9:
		montage.select_shot(-1)
		_ensure_nightmare()
		var nightmare_time := elapsed - 38.0
		var darkness := smoothstep(3.0, 8.0, nightmare_time)
		nightmare_environment.background_color = dream_environment.background_color.lerp(Color("21182f"), darkness)
		nightmare_environment.ambient_light_color = dream_environment.ambient_light_color.lerp(Color("8d78b6"), darkness)
		nightmare_environment.ambient_light_energy = lerpf(dream_environment.ambient_light_energy, 0.40, darkness)
		$WorldEnvironment.environment = nightmare_environment
		$Sun.light_color = Color("ffdfce").lerp(Color("9c87c7"), darkness)
		$Sun.light_energy = lerpf(summer_sun_energy, 0.33, darkness)
		nightmare.violet_light.show()
		nightmare.apply_frame(nightmare_time, camera)
	else:
		montage.select_shot(-1)
		_ensure_wakeup()
		var daylight := smoothstep(0.4,3.8,local_time) if shot == 10 else (1.0 if shot == 11 else 0.0)
		bedroom_environment.background_color = Color("182039").lerp(Color(0.17,0.18,0.22),daylight)
		bedroom_environment.ambient_light_color = Color("9baee8").lerp(Color(1.0,0.91,0.82),daylight)
		bedroom_environment.ambient_light_energy = lerpf(0.46,0.73,daylight)
		bedroom_environment.ambient_light_sky_contribution = 0.0
		$WorldEnvironment.environment = bedroom_environment
		$Sun.light_color = Color("9bb1ff").lerp(Color(1.0,0.86,0.66),daylight)
		$Sun.light_energy = lerpf(0.18,1.02,daylight)
		wakeup.window_light.show()
		wakeup.bedside_light.show()
		wakeup.fill_light.show()
		wakeup.apply_frame(shot+1,local_time,camera)
	var opacity := 0.0
	# Preserva a dissolução do passeio e faz a entrada suave no plano seguinte.
	if shot == 0:
		opacity = maxf(1.0 - smoothstep(0.0, 0.45, elapsed), smoothstep(4.55, 5.0, elapsed))
	elif shot == 1:
		opacity = 1.0-smoothstep(0.0,0.35,local_time)
	elif shot == 4:
		opacity = smoothstep(4.55,5.0,local_time)
	elif shot == 5:
		opacity = maxf(1.0-smoothstep(0.0,0.45,local_time),smoothstep(5.55,6.0,local_time))
	elif shot == 6:
		opacity = maxf(maxf(1.0-smoothstep(0.0,0.45,local_time),1.0-smoothstep(0.0,0.40,absf(local_time-3.5))),smoothstep(6.55,7.0,local_time))
	elif shot == 7:
		opacity = 1.0 - smoothstep(0.0, 0.45, local_time)
	elif shot == 8:
		opacity = smoothstep(6.55, 7.0, local_time)
	elif shot == 9:
		opacity = 1.0-smoothstep(0.0,0.45,local_time)
	elif shot == 11:
		opacity = smoothstep(5.55,6.0,local_time)
	fade.color = Color(0.035, 0.022, 0.055, opacity) if shot >= 8 else Color(1.0, 0.95, 0.82, opacity)
	if story_mode:
		if shot == 11:
			fade.color = Color(HANDOFF_COLOR.r, HANDOFF_COLOR.g, HANDOFF_COLOR.b, opacity)
		_update_story_audio()
		_update_story_controls()
	timeline.set_value_no_signal(elapsed)
	shot_picker.select(shot)
	status.text = "Plano %02d • %s | %.2f / %.2f s • Total %.2f / %.2f s" % [shot+1, SHOT_NAMES[shot], local_time, shot_length, elapsed, DURATION]
	if elapsed >= DURATION:
		status.text = "Abertura concluída • 66 segundos"
	play_button.text = "Repetir" if elapsed >= DURATION else ("Pausar" if playing else "Reproduzir")

func _apply_walk() -> void:
	# A distância percorrida controla a fase do rig. A busca de tempo não acumula poses.
	dawn.position = Vector3(0.0, 0.0, -2.875 + WALK_SPEED * elapsed)
	dawn.rotation.y = 0.0
	dawn.phase = fmod(TAU * WALK_SPEED * elapsed / 0.96, TAU)
	dawn.blend = 1.0
	dawn.run_blend = 0.0
	dawn.idle_phase = fmod(elapsed * 2.2, TAU)
	dawn.update_pose(0.0, WALK_SPEED, false)
	var target := dawn.position + Vector3(0.0, 0.92, 0.22)
	var progress := elapsed / 5.0
	camera.position = target + Vector3(5.6 - 1.1 * progress, 3.2 - 0.3 * progress, 5.0 + 0.6 * progress)
	camera.look_at(target, Vector3.UP)
	camera.size = lerpf(5.7, 4.9, progress)

func _update_story_audio() -> void:
	# Ganho de reprodução por ato, idêntico nas duas faixas.
	# Rampas suaves evitam mudanças bruscas nas fronteiras dos planos.
	var gain_db := -3.0 - smoothstep(40.0, 43.0, elapsed)
	gain_db += 3.0 * smoothstep(49.0, 50.5, elapsed)
	gain_db -= 2.0 * smoothstep(59.5, 60.3, elapsed)
	gain_db += 2.0 * smoothstep(63.25, 64.0, elapsed)
	audio.volume_db = gain_db
	effects.volume_db = gain_db

func _stop_audio() -> void:
	audio.stop()
	effects.stop()

func _sync_audio() -> void:
	_stop_audio()
	audio.pitch_scale = rate
	effects.pitch_scale = rate
	if playing and not seeking and not muted and elapsed < DURATION:
		audio.play(elapsed)
		effects.play(elapsed)

func _toggle_play() -> void:
	if elapsed >= DURATION:
		if story_mode:
			_finish_story(false)
		else:
			_restart()
		return
	playing = not playing
	_sync_audio()
	_apply_frame()

func _restart() -> void:
	elapsed = 0.0
	playing = true
	seeking = false
	_apply_frame()
	_sync_audio()

func _seek(value: float) -> void:
	elapsed = clampf(value, 0.0, DURATION)
	if elapsed >= DURATION:
		playing = false
	_apply_frame()
	_sync_audio()

func _drag_started() -> void:
	seeking = true
	_stop_audio()

func _drag_ended(_value_changed: bool) -> void:
	seeking = false
	_sync_audio()

func _change_rate() -> void:
	rate = 0.5 if is_equal_approx(rate, 1.0) else (0.25 if is_equal_approx(rate, 0.5) else 1.0)
	rate_button.text = "Velocidade: %d%%" % roundi(rate * 100.0)
	_sync_audio()

func _toggle_mute() -> void:
	muted = not muted
	mute_button.text = "Som: desligado" if muted else "Som: ligado"
	if story_mode:
		_update_story_controls()
	_sync_audio()

func _step_frame() -> void:
	playing = false
	_seek(elapsed + 1.0 / 60.0)

func _request_skip() -> void:
	if loading or leaving or skip_dialog.visible:
		return
	resume_after_dialog = playing
	playing = false
	_sync_audio()
	_apply_frame()
	skip_dialog.popup_centered(Vector2i(650, 240))

func _cancel_skip() -> void:
	playing = resume_after_dialog and elapsed < DURATION
	_sync_audio()
	_apply_frame()

func _confirm_skip() -> void:
	if story_mode:
		_finish_story(elapsed < DURATION)
	else:
		_return_menu()

func _finish_story(skipped: bool) -> void:
	if leaving or loading:
		return
	leaving = true
	playing = false
	_stop_audio()
	story_controls.hide()
	# Na conclusão normal o último quadro já está coberto. No skip, dissolve.
	if skipped:
		var transition := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		transition.tween_property(fade, "color", HANDOFF_COLOR, 0.28)
		await transition.finished
	else:
		fade.color = HANDOFF_COLOR
	SceneRouter.prepare(SceneRouter.BEDROOM)
	await SceneRouter.wait_prepared(SceneRouter.BEDROOM)
	var result := SceneRouter.open(SceneRouter.BEDROOM)
	if result == OK:
		# change_scene_to_file adiciona a nova cena no fim do quadro.
		GameState.set_flag("opening_resolved")
		GameState.set_flag("opening_skipped", skipped)
	else:
		leaving = false
		story_controls.show()
		_apply_frame()
		story_status.text = "Não foi possível abrir o quarto: " + error_string(result) + " • Tente novamente."

func _return_menu() -> void:
	if leaving:
		return
	leaving = true
	playing = false
	_stop_audio()
	var result := SceneRouter.open(SceneRouter.MAIN_MENU)
	if result != OK:
		leaving = false
		status.text = error_string(result)

func _build_interface() -> void:
	fade = ColorRect.new()
	overlay_layer.add_child(fade)
	fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	controls = PanelContainer.new()
	overlay_layer.add_child(controls)
	controls.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	controls.offset_top = -210.0
	controls.offset_bottom = -16.0
	controls.offset_left = 24.0
	controls.offset_right = -24.0
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.10, 0.075, 0.15, 0.92)
	style.set_corner_radius_all(10)
	style.content_margin_left = 20
	style.content_margin_right = 20
	style.content_margin_top = 10
	style.content_margin_bottom = 10
	controls.add_theme_stylebox_override("panel", style)
	var stack := VBoxContainer.new()
	controls.add_child(stack)
	status = Label.new()
	status.add_theme_font_size_override("font_size", 24)
	stack.add_child(status)
	timeline = HSlider.new()
	timeline.min_value = 0.0
	timeline.max_value = DURATION
	timeline.step = 0.0
	timeline.custom_minimum_size.y = 28.0
	stack.add_child(timeline)
	timeline.value_changed.connect(_seek)
	timeline.drag_started.connect(_drag_started)
	timeline.drag_ended.connect(_drag_ended)
	shot_picker = OptionButton.new()
	for i in range(SHOT_NAMES.size()):
		shot_picker.add_item("%02d — %s (%d s)" % [i+1, SHOT_NAMES[i], int(SHOT_STARTS[i])])
	stack.add_child(shot_picker)
	shot_picker.item_selected.connect(func(index: int) -> void: _seek(float(SHOT_STARTS[index])))
	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 10)
	stack.add_child(buttons)
	play_button = _button(buttons, "Pausar", _toggle_play)
	_button(buttons, "Reiniciar", _restart)
	_button(buttons, "+1 quadro", _step_frame)
	rate_button = _button(buttons, "Velocidade: 100%", _change_rate)
	mute_button = _button(buttons, "Som: ligado", _toggle_mute)
	_button(buttons, "Pular / menu", _request_skip)
	var hint := Label.new()
	hint.text = "Espaço: pausa  •  R: reiniciar  •  H: ocultar controles  •  Esc: pular com confirmação"
	hint.add_theme_font_size_override("font_size", 18)
	stack.add_child(hint)
	skip_dialog = ConfirmationDialog.new()
	overlay_layer.add_child(skip_dialog)
	skip_dialog.title = "Sair da prévia?"
	skip_dialog.dialog_text = "Pular a montagem e voltar ao menu? A história principal não será alterada."
	skip_dialog.ok_button_text = "Voltar ao menu"
	skip_dialog.cancel_button_text = "Continuar prévia"
	skip_dialog.confirmed.connect(_confirm_skip)
	skip_dialog.canceled.connect(_cancel_skip)
	if story_mode:
		controls.hide()
		skip_dialog.title = "Pular a abertura?"
		skip_dialog.dialog_text = "A história continuará no quarto de Dawn, antes da entrada de Makoto. Nenhum objetivo será concluído automaticamente."
		skip_dialog.ok_button_text = "Pular abertura"
		skip_dialog.cancel_button_text = "Continuar assistindo"
		_build_story_controls(style)

func _build_story_controls(style: StyleBoxFlat) -> void:
	story_controls = PanelContainer.new()
	overlay_layer.add_child(story_controls)
	story_controls.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	story_controls.offset_left = -580.0
	story_controls.offset_top = -106.0
	story_controls.offset_right = -24.0
	story_controls.offset_bottom = -20.0
	story_controls.add_theme_stylebox_override("panel", style)
	var stack := VBoxContainer.new()
	story_controls.add_child(stack)
	story_status = Label.new()
	story_status.add_theme_font_size_override("font_size", 18)
	stack.add_child(story_status)
	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 8)
	stack.add_child(buttons)
	story_pause_button = _button(buttons, "Pausar", _toggle_play)
	story_mute_button = _button(buttons, "Som: ligado", _toggle_mute)
	story_skip_button = _button(buttons, "Pular abertura", _request_skip)
	for story_button in [story_pause_button, story_mute_button, story_skip_button]:
		(story_button as Button).add_theme_font_size_override("font_size", 18)
		(story_button as Button).focus_mode = Control.FOCUS_NONE

func _set_story_buttons_disabled(disabled: bool) -> void:
	story_pause_button.disabled = disabled
	story_mute_button.disabled = disabled
	story_skip_button.disabled = disabled

func _update_story_controls() -> void:
	story_pause_button.text = "Continuar" if not playing else "Pausar"
	story_mute_button.text = "Som: desligado" if muted else "Som: ligado"
	story_status.text = "Espaço: pausa • M: som • Esc: pular" if playing else "Abertura pausada • Espaço: continuar"

func _button(parent: HBoxContainer, caption: String, callback: Callable) -> Button:
	var button := Button.new()
	button.text = caption
	button.custom_minimum_size.y = 42.0
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.add_theme_font_size_override("font_size", 22)
	button.pressed.connect(callback)
	parent.add_child(button)
	return button

func _input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo or loading or leaving or skip_dialog == null or skip_dialog.visible:
		return
	var code := key.physical_keycode if key.physical_keycode != 0 else key.keycode
	if story_mode:
		if code == KEY_SPACE:
			_toggle_play()
		elif code == KEY_ESCAPE:
			_request_skip()
		elif code == KEY_M:
			_toggle_mute()
		else:
			return
		get_viewport().set_input_as_handled()
		return
	match code:
		KEY_SPACE: _toggle_play()
		KEY_R: _restart()
		KEY_H: controls.visible = not controls.visible
		KEY_ESCAPE: _request_skip()
		_: return
	get_viewport().set_input_as_handled()
