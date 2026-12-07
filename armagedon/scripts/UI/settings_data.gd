class_name SettingsData
extends Resource
## Recurso de configuración local persistida en user://settings.cfg (#91).

const SAVE_PATH: String = "user://settings.cfg"
const TEMP_SAVE_PATH: String = "user://settings.cfg.tmp"
const SECTION_AUDIO: String = "audio"
const SECTION_CONTROLS: String = "controls"
const SECTION_DISPLAY: String = "display"
const SECTION_SETTINGS: String = "settings"

@export_range(0.0, 1.0, 0.01) var master_volume: float = 1.0
@export_range(0.0, 1.0, 0.01) var music_volume: float = 1.0
@export_range(0.0, 1.0, 0.01) var sfx_volume: float = 1.0
@export_range(0.0, 1.0, 0.01) var voice_volume: float = 1.0
@export_range(0.0005, 0.01, 0.0005) var mouse_sensitivity: float = 0.002
@export var window_mode: String = "windowed"
@export var resolution: Vector2i = Vector2i(1280, 720)
@export var fps_limit: int = 60
@export var vsync_enabled: bool = true
@export var language: String = "es"

var has_saved_audio: bool = false


## Carga los valores guardados en ConfigFile respetando límites y valores por defecto.
func load_from_disk(path: String = SAVE_PATH) -> bool:
	has_saved_audio = false
	var config := ConfigFile.new()
	if config.load(path) != OK:
		return false
	has_saved_audio = config.has_section(SECTION_AUDIO)
	master_volume = _read_float(config, SECTION_AUDIO, "master", master_volume, 0.0, 1.0)
	music_volume = _read_float(config, SECTION_AUDIO, "music", music_volume, 0.0, 1.0)
	sfx_volume = _read_float(config, SECTION_AUDIO, "sfx", sfx_volume, 0.0, 1.0)
	voice_volume = _read_float(config, SECTION_AUDIO, "voice", voice_volume, 0.0, 1.0)
	mouse_sensitivity = _read_float(
		config,
		SECTION_CONTROLS,
		"mouse_sensitivity",
		mouse_sensitivity,
		DisplayConfig.MIN_MOUSE_SENSITIVITY,
		DisplayConfig.MAX_MOUSE_SENSITIVITY,
	)
	var raw_mode: Variant = config.get_value(SECTION_DISPLAY, "window_mode", window_mode)
	if typeof(raw_mode) == TYPE_STRING and DisplayConfig.WINDOW_MODES.has(str(raw_mode)):
		window_mode = str(raw_mode)
	var raw_w: Variant = config.get_value(SECTION_DISPLAY, "resolution_w", resolution.x)
	var raw_h: Variant = config.get_value(SECTION_DISPLAY, "resolution_h", resolution.y)
	if typeof(raw_w) == TYPE_INT and typeof(raw_h) == TYPE_INT:
		var candidate := Vector2i(int(raw_w), int(raw_h))
		if DisplayConfig.RESOLUTION_OPTIONS.has(candidate):
			resolution = candidate
	var raw_fps: Variant = config.get_value(SECTION_DISPLAY, "fps_limit", fps_limit)
	if typeof(raw_fps) == TYPE_INT and DisplayConfig.FPS_OPTIONS.has(int(raw_fps)):
		fps_limit = int(raw_fps)
	var raw_vsync: Variant = config.get_value(SECTION_DISPLAY, "vsync", vsync_enabled)
	if typeof(raw_vsync) == TYPE_BOOL:
		vsync_enabled = bool(raw_vsync)
	var raw_lang: Variant = config.get_value(SECTION_SETTINGS, "language", language)
	if typeof(raw_lang) == TYPE_STRING and not str(raw_lang).is_empty():
		language = str(raw_lang)
	return true


## Guarda los ajustes en user://settings.cfg de forma atómica preservando otras secciones.
func save_to_disk(path: String = SAVE_PATH) -> Error:
	var config := ConfigFile.new()
	var load_err: Error = config.load(path)
	if load_err != OK and load_err != ERR_FILE_NOT_FOUND:
		push_warning("SettingsData: no se pudo leer %s (err=%d)" % [path, load_err])
	config.set_value(SECTION_AUDIO, "master", clampf(master_volume, 0.0, 1.0))
	config.set_value(SECTION_AUDIO, "music", clampf(music_volume, 0.0, 1.0))
	config.set_value(SECTION_AUDIO, "sfx", clampf(sfx_volume, 0.0, 1.0))
	config.set_value(SECTION_AUDIO, "voice", clampf(voice_volume, 0.0, 1.0))
	(
		config
		. set_value(
			SECTION_CONTROLS,
			"mouse_sensitivity",
			clampf(
				mouse_sensitivity,
				DisplayConfig.MIN_MOUSE_SENSITIVITY,
				DisplayConfig.MAX_MOUSE_SENSITIVITY,
			),
		)
	)
	config.set_value(SECTION_DISPLAY, "window_mode", window_mode)
	config.set_value(SECTION_DISPLAY, "resolution_w", resolution.x)
	config.set_value(SECTION_DISPLAY, "resolution_h", resolution.y)
	config.set_value(SECTION_DISPLAY, "fps_limit", fps_limit)
	config.set_value(SECTION_DISPLAY, "vsync", vsync_enabled)
	config.set_value(SECTION_SETTINGS, "language", language)

	var tmp_path: String = path + ".tmp" if path != SAVE_PATH else TEMP_SAVE_PATH
	var save_err: Error = config.save(tmp_path)
	if save_err != OK:
		push_warning("SettingsData: no se pudo escribir %s (err=%d)" % [tmp_path, save_err])
		return save_err
	var rename_err: Error = (
		DirAccess
		. rename_absolute(
			ProjectSettings.globalize_path(tmp_path),
			ProjectSettings.globalize_path(path),
		)
	)
	if rename_err != OK:
		push_warning("SettingsData: no se pudo guardar %s (err=%d)" % [path, rename_err])
	return rename_err


func _read_float(
	config: ConfigFile,
	section: String,
	key: String,
	fallback: float,
	min_v: float,
	max_v: float,
) -> float:
	var raw: Variant = config.get_value(section, key, fallback)
	if typeof(raw) == TYPE_FLOAT or typeof(raw) == TYPE_INT:
		var val: float = float(raw)
		if not is_nan(val) and not is_inf(val):
			return clampf(val, min_v, max_v)
	return fallback
