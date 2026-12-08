extends Node
## Configuración general del juego (no depende del slot): audio, idioma, modo de ventana,
## resolución escalada, FPS, V-Sync, sensibilidad y teclas (GDD §12, §17.4).
## Autoload "DisplayConfig". Se guarda de forma atómica en user://settings.cfg.

signal changed

const MODE_WINDOWED: String = "windowed"
const MODE_BORDERLESS: String = "borderless"
const MODE_FULLSCREEN: String = "fullscreen"
const WINDOW_MODES: Array[String] = [MODE_WINDOWED, MODE_BORDERLESS, MODE_FULLSCREEN]

const RESOLUTION_OPTIONS: Array[Vector2i] = [
	Vector2i(1280, 720),
	Vector2i(1600, 900),
	Vector2i(1920, 1080),
	Vector2i(2560, 1440),
	Vector2i(3840, 2160),
]

## Límites permitidos. 0 = ilimitado.
const FPS_OPTIONS: Array[int] = [30, 60, 144, 180, 0]
# TODO(GDD): el valor por defecto final es [PENDIENTE] (propuesta del GDD: 60).
const DEFAULT_FPS_LIMIT: int = 60
const DEFAULT_VSYNC: bool = true
const DEFAULT_WINDOW_MODE: String = MODE_WINDOWED
const DEFAULT_RESOLUTION: Vector2i = Vector2i(1280, 720)
const MIN_MOUSE_SENSITIVITY: float = 0.0005
const MAX_MOUSE_SENSITIVITY: float = 0.01
const DEFAULT_MOUSE_SENSITIVITY: float = 0.002
const SAVE_PATH: String = "user://settings.cfg"
const TEMP_SAVE_PATH: String = "user://settings.cfg.tmp"
const SECTION: String = "display"
const CONTROLS_SECTION: String = "controls"
const BINDINGS_SECTION: String = "controls_bindings"
const AUDIO_SECTION: String = "audio"
const GENERAL_SECTION: String = "general"
const BUS_MASTER: String = "Master"
## Clave del archivo -> bus de audio.
const AUDIO_KEYS: Dictionary = {
	"master": BUS_MASTER,
	"music": "Music",
	"sfx": "SFX",
	"voice": "Voice",
}
const DEFAULT_VOLUME: float = 1.0
## Antes, audio e idioma se guardaban por slot; se importan una vez del primer slot que exista.
const LEGACY_SLOT_PATH_TEMPLATE: String = "user://save_slot_%d.cfg"
const LEGACY_SLOT_COUNT: int = 3
const REBINDABLE_ACTIONS: Array[StringName] = [
	&"move_forward",
	&"move_back",
	&"move_left",
	&"move_right",
	&"jump",
	&"dash",
	&"run_toggle",
	&"crouch",
	&"attack",
	&"block",
	&"reload",
	&"switch_weapon",
	&"interact",
	&"ability",
	&"faith_power_1",
	&"faith_power_2",
	&"faith_power_3",
	&"next_round",
]

var fps_limit: int = DEFAULT_FPS_LIMIT
var vsync_enabled: bool = DEFAULT_VSYNC
var window_mode: String = DEFAULT_WINDOW_MODE
var resolution: Vector2i = DEFAULT_RESOLUTION
var mouse_sensitivity: float = DEFAULT_MOUSE_SENSITIVITY
var custom_bindings: Dictionary = {}
## Volumen lineal (0..1) por clave de AUDIO_KEYS.
var volumes: Dictionary = {}
var language: String = ""
var _default_bindings: Dictionary = {}
var _applying_general: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_capture_default_bindings()
	_load()
	_apply()
	_apply_general()
	AudioManager.bus_volume_changed.connect(_on_bus_volume_changed)
	LocalizationManager.language_changed.connect(_on_language_changed)


func set_fps_limit(limit: int) -> void:
	if not FPS_OPTIONS.has(limit):
		push_warning("Límite de FPS no permitido: %d" % limit)
		return
	fps_limit = limit
	_apply()
	_save()


func set_vsync(enabled: bool) -> void:
	vsync_enabled = enabled
	_apply()
	_save()


func set_window_mode(mode: String) -> void:
	if not WINDOW_MODES.has(mode):
		push_warning("Modo de ventana no permitido: %s" % mode)
		return
	window_mode = mode
	_apply()
	_save()


func set_resolution(size: Vector2i) -> void:
	if not RESOLUTION_OPTIONS.has(size):
		push_warning("Resolución no permitida: %s" % size)
		return
	resolution = size
	_apply()
	_save()


func set_mouse_sensitivity(value: float) -> void:
	mouse_sensitivity = clampf(value, MIN_MOUSE_SENSITIVITY, MAX_MOUSE_SENSITIVITY)
	changed.emit()
	_save()


## Aplica y guarda todos los ajustes gráficos y de control en una sola operación.
func apply_all(
	mode: String,
	res: Vector2i,
	fps: int,
	vsync: bool,
	sens: float,
	bindings: Dictionary = {},
) -> void:
	if WINDOW_MODES.has(mode):
		window_mode = mode
	if RESOLUTION_OPTIONS.has(res):
		resolution = res
	if FPS_OPTIONS.has(fps):
		fps_limit = fps
	vsync_enabled = vsync
	mouse_sensitivity = clampf(sens, MIN_MOUSE_SENSITIVITY, MAX_MOUSE_SENSITIVITY)
	if not bindings.is_empty():
		custom_bindings.clear()
		for action: StringName in REBINDABLE_ACTIONS:
			if bindings.has(action) and bindings[action] is InputEvent:
				var ev := bindings[action] as InputEvent
				var def_ev: InputEvent = get_default_event(action)
				if def_ev == null or not _events_equal(ev, def_ev):
					custom_bindings[action] = ev
	_apply()
	_save()


func get_action_event(action: StringName) -> InputEvent:
	if custom_bindings.has(action) and custom_bindings[action] is InputEvent:
		return custom_bindings[action] as InputEvent
	return get_default_event(action)


func get_default_event(action: StringName) -> InputEvent:
	var list: Array = _default_bindings.get(action, [])
	return list[0] as InputEvent if not list.is_empty() else null


func get_all_bindings() -> Dictionary:
	var result: Dictionary = {}
	for action: StringName in REBINDABLE_ACTIONS:
		var ev: InputEvent = get_action_event(action)
		if ev != null:
			result[action] = ev
	return result


func get_default_bindings() -> Dictionary:
	var result: Dictionary = {}
	for action: StringName in REBINDABLE_ACTIONS:
		var ev: InputEvent = get_default_event(action)
		if ev != null:
			result[action] = ev
	return result


func format_event_label(ev: InputEvent) -> String:
	var out: String = "-"
	if ev is InputEventMouseButton:
		var btn: MouseButton = (ev as InputEventMouseButton).button_index
		var mouse_labels: Dictionary = {
			MOUSE_BUTTON_LEFT: "controls.key_lmb",
			MOUSE_BUTTON_RIGHT: "controls.key_rmb",
			MOUSE_BUTTON_MIDDLE: "controls.key_mmb",
		}
		out = tr(str(mouse_labels[btn])) if mouse_labels.has(btn) else ("Mouse %d" % int(btn))
	elif ev is InputEventKey:
		var key := ev as InputEventKey
		var code: Key = key.physical_keycode if key.physical_keycode != KEY_NONE else key.keycode
		if code == KEY_SPACE:
			out = tr("controls.key_space")
		else:
			var label: String = OS.get_keycode_string(code)
			out = label if not label.is_empty() else "?"
	elif ev != null:
		out = ev.as_text()
	return out


func _apply() -> void:
	Engine.max_fps = fps_limit
	_apply_bindings()
	if DisplayServer.get_name() != "headless":
		DisplayServer.window_set_vsync_mode(
			DisplayServer.VSYNC_ENABLED if vsync_enabled else DisplayServer.VSYNC_DISABLED
		)
		_apply_window()
	changed.emit()


func _capture_default_bindings() -> void:
	_default_bindings.clear()
	for action: StringName in REBINDABLE_ACTIONS:
		if not InputMap.has_action(action):
			continue
		var list: Array[InputEvent] = []
		for ev: InputEvent in InputMap.action_get_events(action):
			list.append(ev)
		_default_bindings[action] = list


func _apply_bindings() -> void:
	for action: StringName in REBINDABLE_ACTIONS:
		if not InputMap.has_action(action):
			continue
		InputMap.action_erase_events(action)
		if custom_bindings.has(action) and custom_bindings[action] is InputEvent:
			InputMap.action_add_event(action, custom_bindings[action] as InputEvent)
			if action == &"switch_weapon":
				for ev: InputEvent in _default_bindings.get(action, []):
					if ev is InputEventMouseButton:
						var mb := ev as InputEventMouseButton
						if (
							mb.button_index == MOUSE_BUTTON_WHEEL_UP
							or mb.button_index == MOUSE_BUTTON_WHEEL_DOWN
						):
							InputMap.action_add_event(action, ev)
		else:
			for ev: InputEvent in _default_bindings.get(action, []):
				InputMap.action_add_event(action, ev)


func _events_equal(a: InputEvent, b: InputEvent) -> bool:
	if a is InputEventKey and b is InputEventKey:
		var ka := a as InputEventKey
		var kb := b as InputEventKey
		var ca: Key = ka.physical_keycode if ka.physical_keycode != KEY_NONE else ka.keycode
		var cb: Key = kb.physical_keycode if kb.physical_keycode != KEY_NONE else kb.keycode
		return ca == cb
	if a is InputEventMouseButton and b is InputEventMouseButton:
		return (
			(a as InputEventMouseButton).button_index == (b as InputEventMouseButton).button_index
		)
	return false


func _apply_window() -> void:
	if Engine.is_embedded_in_editor():
		return
	var tree: SceneTree = get_tree()
	if tree == null or tree.root == null:
		return
	var win: Window = tree.root
	if window_mode == MODE_FULLSCREEN:
		if win.borderless:
			win.borderless = false
			await tree.process_frame
		if not is_inside_tree() or window_mode != MODE_FULLSCREEN:
			return
		win.mode = Window.MODE_FULLSCREEN
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
		return
	var was_fullscreen: bool = (
		win.mode == Window.MODE_FULLSCREEN or win.mode == Window.MODE_EXCLUSIVE_FULLSCREEN
	)
	win.mode = Window.MODE_WINDOWED
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	win.borderless = window_mode == MODE_BORDERLESS
	if was_fullscreen:
		await tree.process_frame
	if not is_inside_tree() or window_mode == MODE_FULLSCREEN:
		return
	win.size = resolution
	var screen_idx: int = win.current_screen
	var usable: Rect2i = DisplayServer.screen_get_usable_rect(screen_idx)
	var centered := Vector2i(
		usable.position.x + int((usable.size.x - resolution.x) * 0.5),
		usable.position.y + int((usable.size.y - resolution.y) * 0.5),
	)
	centered.x = maxi(centered.x, usable.position.x)
	centered.y = maxi(centered.y, usable.position.y)
	win.position = centered


func _load() -> void:
	var config := ConfigFile.new()
	if config.load(SAVE_PATH) != OK:
		config = ConfigFile.new()
	if not config.has_section(AUDIO_SECTION) and not config.has_section(GENERAL_SECTION):
		_import_legacy_slot_settings(config)
	_load_general(config)
	var raw_limit: Variant = config.get_value(SECTION, "fps_limit", DEFAULT_FPS_LIMIT)
	var saved_limit: int = DEFAULT_FPS_LIMIT
	if typeof(raw_limit) == TYPE_INT:
		saved_limit = int(raw_limit)
	elif typeof(raw_limit) == TYPE_FLOAT:
		var fval: float = float(raw_limit)
		if not is_nan(fval) and not is_inf(fval):
			saved_limit = int(fval)
	fps_limit = saved_limit if FPS_OPTIONS.has(saved_limit) else DEFAULT_FPS_LIMIT
	var raw_vsync: Variant = config.get_value(SECTION, "vsync", DEFAULT_VSYNC)
	vsync_enabled = raw_vsync if typeof(raw_vsync) == TYPE_BOOL else DEFAULT_VSYNC
	var raw_mode: Variant = config.get_value(SECTION, "window_mode", DEFAULT_WINDOW_MODE)
	var saved_mode: String = (
		str(raw_mode) if typeof(raw_mode) == TYPE_STRING else DEFAULT_WINDOW_MODE
	)
	window_mode = saved_mode if WINDOW_MODES.has(saved_mode) else DEFAULT_WINDOW_MODE
	var raw_w: Variant = config.get_value(SECTION, "resolution_w", DEFAULT_RESOLUTION.x)
	var raw_h: Variant = config.get_value(SECTION, "resolution_h", DEFAULT_RESOLUTION.y)
	if typeof(raw_w) == TYPE_INT and typeof(raw_h) == TYPE_INT:
		var candidate := Vector2i(int(raw_w), int(raw_h))
		if RESOLUTION_OPTIONS.has(candidate):
			resolution = candidate
	var raw_sens: Variant = config.get_value(
		CONTROLS_SECTION, "mouse_sensitivity", DEFAULT_MOUSE_SENSITIVITY
	)
	if typeof(raw_sens) == TYPE_FLOAT or typeof(raw_sens) == TYPE_INT:
		var f_sens: float = float(raw_sens)
		if not is_nan(f_sens) and not is_inf(f_sens):
			mouse_sensitivity = clampf(f_sens, MIN_MOUSE_SENSITIVITY, MAX_MOUSE_SENSITIVITY)
	custom_bindings.clear()
	if config.has_section(BINDINGS_SECTION):
		for action: StringName in REBINDABLE_ACTIONS:
			if not config.has_section_key(BINDINGS_SECTION, String(action)):
				continue
			var raw_ev: Variant = config.get_value(BINDINGS_SECTION, String(action))
			var parsed: InputEvent = _deserialize_event(raw_ev)
			if parsed != null:
				custom_bindings[action] = parsed


func _save() -> void:
	var config := ConfigFile.new()
	var load_err: Error = config.load(SAVE_PATH)  # conserva otras secciones si existen
	if load_err != OK and load_err != ERR_FILE_NOT_FOUND:
		push_warning("DisplayConfig: no se pudo leer %s (err=%d)" % [SAVE_PATH, load_err])
	config.set_value(SECTION, "fps_limit", fps_limit)
	config.set_value(SECTION, "vsync", vsync_enabled)
	config.set_value(SECTION, "window_mode", window_mode)
	config.set_value(SECTION, "resolution_w", resolution.x)
	config.set_value(SECTION, "resolution_h", resolution.y)
	config.set_value(CONTROLS_SECTION, "mouse_sensitivity", mouse_sensitivity)
	for key: String in AUDIO_KEYS:
		config.set_value(AUDIO_SECTION, key, float(volumes.get(key, DEFAULT_VOLUME)))
	config.set_value(GENERAL_SECTION, "language", language)
	if config.has_section(BINDINGS_SECTION):
		config.erase_section(BINDINGS_SECTION)
	for action: StringName in REBINDABLE_ACTIONS:
		if custom_bindings.has(action) and custom_bindings[action] is InputEvent:
			var serialized: Dictionary = _serialize_event(custom_bindings[action] as InputEvent)
			if not serialized.is_empty():
				config.set_value(BINDINGS_SECTION, String(action), serialized)
	var save_err: Error = config.save(TEMP_SAVE_PATH)
	if save_err != OK:
		push_warning("DisplayConfig: no se pudo escribir %s (err=%d)" % [TEMP_SAVE_PATH, save_err])
		return
	var rename_err: Error = (
		DirAccess
		. rename_absolute(
			ProjectSettings.globalize_path(TEMP_SAVE_PATH),
			ProjectSettings.globalize_path(SAVE_PATH),
		)
	)
	if rename_err != OK:
		push_warning("DisplayConfig: no se pudo guardar %s (err=%d)" % [SAVE_PATH, rename_err])


func _serialize_event(ev: InputEvent) -> Dictionary:
	if ev is InputEventKey:
		var key := ev as InputEventKey
		var code: int = int(
			key.physical_keycode if key.physical_keycode != KEY_NONE else key.keycode
		)
		return {"type": "key", "code": code}
	if ev is InputEventMouseButton:
		return {"type": "mouse", "button": int((ev as InputEventMouseButton).button_index)}
	return {}


func _deserialize_event(raw: Variant) -> InputEvent:
	if typeof(raw) != TYPE_DICTIONARY:
		return null
	var data := raw as Dictionary
	var ev_type: String = str(data.get("type", ""))
	if ev_type == "key":
		var code: int = int(data.get("code", 0))
		if code <= 0:
			return null
		var key_ev := InputEventKey.new()
		key_ev.physical_keycode = code as Key
		return key_ev
	if ev_type == "mouse":
		var btn: int = int(data.get("button", 0))
		if btn <= 0:
			return null
		var mouse_ev := InputEventMouseButton.new()
		mouse_ev.button_index = btn as MouseButton
		return mouse_ev
	return null


func _load_general(config: ConfigFile) -> void:
	volumes.clear()
	for key: String in AUDIO_KEYS:
		var raw: Variant = config.get_value(AUDIO_SECTION, key, DEFAULT_VOLUME)
		var vol: float = DEFAULT_VOLUME
		if typeof(raw) == TYPE_FLOAT or typeof(raw) == TYPE_INT:
			var fval: float = float(raw)
			if not is_nan(fval) and not is_inf(fval):
				vol = clampf(fval, 0.0, 1.0)
		volumes[key] = vol
	var raw_lang: Variant = config.get_value(
		GENERAL_SECTION, "language", LocalizationManager.DEFAULT_LOCALE
	)
	var lang: String = str(raw_lang) if typeof(raw_lang) == TYPE_STRING else ""
	language = (
		lang
		if LocalizationManager.SUPPORTED_LOCALES.has(lang)
		else LocalizationManager.DEFAULT_LOCALE
	)


## Copia audio e idioma del primer guardado antiguo (esquema v1) a `config`, sin validar el
## checksum: son preferencias, no progreso.
func _import_legacy_slot_settings(config: ConfigFile) -> void:
	for slot: int in range(1, LEGACY_SLOT_COUNT + 1):
		var legacy := ConfigFile.new()
		if legacy.load(LEGACY_SLOT_PATH_TEMPLATE % slot) != OK:
			continue
		if not legacy.has_section(AUDIO_SECTION):
			continue
		for key: String in AUDIO_KEYS:
			config.set_value(
				AUDIO_SECTION, key, legacy.get_value(AUDIO_SECTION, key, DEFAULT_VOLUME)
			)
		var lang: Variant = legacy.get_value("settings", "language", "")
		if typeof(lang) == TYPE_STRING:
			config.set_value(GENERAL_SECTION, "language", lang)
		return


func _apply_general() -> void:
	_applying_general = true
	for key: String in AUDIO_KEYS:
		AudioManager.set_bus_volume(
			String(AUDIO_KEYS[key]), float(volumes.get(key, DEFAULT_VOLUME))
		)
	LocalizationManager.set_language(language)
	_applying_general = false


func _on_bus_volume_changed(bus_name: String, linear: float) -> void:
	if _applying_general:
		return
	for key: String in AUDIO_KEYS:
		if String(AUDIO_KEYS[key]) == bus_name:
			volumes[key] = clampf(linear, 0.0, 1.0)
			_save()
			return


func _on_language_changed(locale: String) -> void:
	if _applying_general or locale == language:
		return
	language = locale
	_save()
