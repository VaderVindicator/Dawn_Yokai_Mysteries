extends Node
## Preferências independentes da sessão e dos gráficos.
const PATH := "user://audio.cfg"
const CHANNELS := {"master": "Master", "music": "Music", "sfx": "SFX"}
const DEFAULTS := {"master": 100, "music": 100, "sfx": 100}
var confirmed: Dictionary = DEFAULTS.duplicate()
var active: Dictionary = DEFAULTS.duplicate()

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	# O layout padrão é carregado pelo motor. Proteção para execução isolada.
	for channel in ["Music", "SFX"]:
		if AudioServer.get_bus_index(channel) == -1:
			AudioServer.add_bus()
			var idx := AudioServer.bus_count - 1
			AudioServer.set_bus_name(idx, channel)
			AudioServer.set_bus_send(idx, "Master")
	var cfg := ConfigFile.new()
	if cfg.load(PATH) == OK:
		for key in DEFAULTS:
			var raw: Variant = cfg.get_value("audio", key, DEFAULTS[key])
			if raw is int or raw is float:
				if is_finite(float(raw)):
					confirmed[key] = clampi(roundi(float(raw)), 0, 100)
	apply(confirmed)

func apply(values: Dictionary) -> void:
	active = confirmed.duplicate()
	for key in CHANNELS:
		var percent := clampi(int(values.get(key, DEFAULTS[key])), 0, 100)
		active[key] = percent
		var idx := AudioServer.get_bus_index(CHANNELS[key])
		if idx >= 0:
			AudioServer.set_bus_volume_db(idx, linear_to_db(maxf(float(percent) / 100.0, 0.0001)))
			AudioServer.set_bus_mute(idx, percent == 0)

func restore() -> void:
	apply(confirmed)

func save() -> Error:
	var cfg := ConfigFile.new()
	for key in CHANNELS:
		cfg.set_value("audio", key, active[key])
	var result := cfg.save(PATH)
	if result == OK:
		confirmed = active.duplicate()
	return result
