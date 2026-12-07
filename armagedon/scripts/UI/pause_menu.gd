class_name PauseMenu
extends CanvasLayer
## Menú de pausa con Configuración en borrador (General, Gráficos, Controles) y diálogo de guardado.

const PLAY_MENU_SCENE_PATH: String = "res://scenes/UI/PlayMenu.tscn"
const DEFAULT_SETTINGS_PATH: String = "res://data/default_settings.tres"
const BUS_MASTER: String = "Master"

@export var default_settings: SettingsData

var _dirty: bool = false
var _draft: Dictionary = {}
var _listening_action: StringName = &""
var _binding_buttons: Dictionary = {}
var _settings_data: SettingsData
var _theme_builder: PauseThemeBuilder

@onready var _root: Control = $Root
@onready var _backdrop: ColorRect = $Root/Backdrop
@onready var _panel: PanelContainer = $Root/Center/Panel
@onready var _main_panel: VBoxContainer = $Root/Center/Panel/Margin/MainPanel
@onready var _settings_panel: VBoxContainer = $Root/Center/Panel/Margin/SettingsPanel
@onready var _unsaved_panel: VBoxContainer = $Root/Center/Panel/Margin/UnsavedPanel
@onready var _tabs: TabContainer = $Root/Center/Panel/Margin/SettingsPanel/Tabs
@onready var _resume_button: Button = $Root/Center/Panel/Margin/MainPanel/ResumeButton
@onready var _settings_button: Button = $Root/Center/Panel/Margin/MainPanel/SettingsButton
@onready var _menu_button: Button = $Root/Center/Panel/Margin/MainPanel/MenuButton
@onready
var _save_exit_button: Button = $Root/Center/Panel/Margin/SettingsPanel/ActionsRow/SaveExitButton
@onready var _back_button: Button = $Root/Center/Panel/Margin/SettingsPanel/ActionsRow/BackButton

@onready var _unsaved_save_button: Button = $Root/Center/Panel/Margin/UnsavedPanel/SaveExitButton
@onready var _unsaved_discard_button: Button = $Root/Center/Panel/Margin/UnsavedPanel/DiscardButton
@onready var _unsaved_cancel_button: Button = $Root/Center/Panel/Margin/UnsavedPanel/CancelButton

@onready var _master_slider: HSlider = _tabs.get_node("GeneralTab/MasterRow/Slider")
@onready var _master_value: Label = _tabs.get_node("GeneralTab/MasterRow/Value")
@onready var _music_slider: HSlider = _tabs.get_node("GeneralTab/MusicRow/Slider")
@onready var _music_value: Label = _tabs.get_node("GeneralTab/MusicRow/Value")
@onready var _sfx_slider: HSlider = _tabs.get_node("GeneralTab/SfxRow/Slider")
@onready var _sfx_value: Label = _tabs.get_node("GeneralTab/SfxRow/Value")
@onready var _voice_slider: HSlider = _tabs.get_node("GeneralTab/VoiceRow/Slider")
@onready var _voice_value: Label = _tabs.get_node("GeneralTab/VoiceRow/Value")
@onready var _language_option: OptionButton = _tabs.get_node("GeneralTab/LanguageRow/OptionButton")

@onready
var _window_mode_option: OptionButton = _tabs.get_node("GraphicsTab/WindowModeRow/OptionButton")
@onready
var _resolution_option: OptionButton = _tabs.get_node("GraphicsTab/ResolutionRow/OptionButton")
@onready var _fps_option: OptionButton = _tabs.get_node("GraphicsTab/FpsRow/OptionButton")
@onready var _vsync_check: CheckButton = _tabs.get_node("GraphicsTab/VsyncRow/CheckButton")
@onready var _sensitivity_slider: HSlider = _tabs.get_node("ControlsTab/SensitivityRow/Slider")
@onready var _sensitivity_value: Label = _tabs.get_node("ControlsTab/SensitivityRow/Value")
@onready
var _bindings_list: VBoxContainer = _tabs.get_node("ControlsTab/BindingsScroll/BindingsList")
@onready var _reset_controls_button: Button = _tabs.get_node("ControlsTab/ResetControlsButton")


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_root.visible = false
	_main_panel.visible = true
	_settings_panel.visible = false
	_unsaved_panel.visible = false

	_resume_button.pressed.connect(resume)
	_settings_button.pressed.connect(_open_settings)
	_menu_button.pressed.connect(_return_to_menu)
	_save_exit_button.pressed.connect(_save_and_close_settings)
	_back_button.pressed.connect(_request_close_settings)
	_unsaved_save_button.pressed.connect(_save_and_close_settings)
	_unsaved_discard_button.pressed.connect(_discard_and_close_settings)
	_unsaved_cancel_button.pressed.connect(_cancel_unsaved_dialog)

	_bind_volume_slider(_master_slider, _master_value, "master")
	_bind_volume_slider(_music_slider, _music_value, "music")
	_bind_volume_slider(_sfx_slider, _sfx_value, "sfx")
	_bind_volume_slider(_voice_slider, _voice_value, "voice")

	_language_option.clear()
	_language_option.add_item("language.spanish", 0)
	_language_option.add_item("language.english", 1)
	_language_option.item_selected.connect(_on_language_selected)
	LocalizationManager.language_changed.connect(_on_language_changed)

	_setup_graphics_tab()
	_setup_controls_tab()
	_init_settings_data()
	_theme_builder = PauseThemeBuilder.new()
	_theme_builder.apply_to_pause_menu(
		_root, _backdrop, _panel, _main_panel, _settings_panel, _unsaved_panel, _tabs
	)
	_apply_binding_row_styles()
	_load_draft_from_saved()
	_sync_ui_from_draft()


func _exit_tree() -> void:
	AudioManager.set_pause_attenuation(false)
	if LocalizationManager.language_changed.is_connected(_on_language_changed):
		LocalizationManager.language_changed.disconnect(_on_language_changed)


func _input(event: InputEvent) -> void:
	if _listening_action == &"" or not _root.visible or not _settings_panel.visible:
		return
	if event is InputEventKey:
		var key := event as InputEventKey
		if not key.pressed or key.echo:
			return
		get_viewport().set_input_as_handled()
		var code: Key = key.physical_keycode if key.physical_keycode != KEY_NONE else key.keycode
		if code != KEY_ESCAPE and code != KEY_NONE:
			var new_key := InputEventKey.new()
			new_key.physical_keycode = code
			var bindings: Dictionary = _draft.get("bindings", {})
			bindings[_listening_action] = new_key
			_draft["bindings"] = bindings
			_dirty = true
		_listening_action = &""
		_sync_controls_tab()
	elif event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if not mb.pressed:
			return
		if (
			mb.button_index == MOUSE_BUTTON_WHEEL_UP
			or mb.button_index == MOUSE_BUTTON_WHEEL_DOWN
			or mb.button_index == MOUSE_BUTTON_WHEEL_LEFT
			or mb.button_index == MOUSE_BUTTON_WHEEL_RIGHT
		):
			return
		get_viewport().set_input_as_handled()
		var new_mb := InputEventMouseButton.new()
		new_mb.button_index = mb.button_index
		var bindings: Dictionary = _draft.get("bindings", {})
		bindings[_listening_action] = new_mb
		_draft["bindings"] = bindings
		_dirty = true
		_listening_action = &""
		_sync_controls_tab()


func _unhandled_input(event: InputEvent) -> void:
	if not (event.is_action_pressed("ui_cancel") or event.is_action_pressed("pause")):
		return
	var shop_ui := get_tree().get_first_node_in_group("shop_ui") as ShopUI
	if shop_ui != null and shop_ui.is_open():
		return
	get_viewport().set_input_as_handled()
	if not _root.visible:
		pause()
	elif _unsaved_panel.visible:
		_cancel_unsaved_dialog()
	elif _settings_panel.visible:
		_request_close_settings()
	else:
		resume()


## Activa la pausa, muestra el menú y libera el cursor.
func pause() -> void:
	_dirty = false
	_listening_action = &""
	_main_panel.visible = true
	_settings_panel.visible = false
	_unsaved_panel.visible = false
	_root.visible = true
	get_tree().paused = true
	AudioManager.set_pause_attenuation(true)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_resume_button.grab_focus()


## Cierra el menú de pausa, reanuda el juego y vuelve a capturar el cursor.
func resume() -> void:
	_listening_action = &""
	_root.visible = false
	_unsaved_panel.visible = false
	_settings_panel.visible = false
	get_tree().paused = false
	AudioManager.set_pause_attenuation(false)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _open_settings() -> void:
	_load_draft_from_saved()
	_sync_ui_from_draft()
	_dirty = false
	_main_panel.visible = false
	_unsaved_panel.visible = false
	_settings_panel.visible = true
	_master_slider.grab_focus()


func _request_close_settings() -> void:
	_listening_action = &""
	if not _dirty:
		_close_settings_to_main()
		return
	_settings_panel.visible = false
	_unsaved_panel.visible = true
	_unsaved_cancel_button.grab_focus()


func _save_and_close_settings() -> void:
	_apply_draft()
	_dirty = false
	_close_settings_to_main()


func _discard_and_close_settings() -> void:
	_dirty = false
	_load_draft_from_saved()
	_sync_ui_from_draft()
	_close_settings_to_main()


func _cancel_unsaved_dialog() -> void:
	_unsaved_panel.visible = false
	_settings_panel.visible = true
	_save_exit_button.grab_focus()


func _close_settings_to_main() -> void:
	_unsaved_panel.visible = false
	_settings_panel.visible = false
	_main_panel.visible = true
	_settings_button.grab_focus()


func _return_to_menu() -> void:
	AudioManager.set_pause_attenuation(false)
	get_tree().paused = false
	Engine.time_scale = 1.0
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().change_scene_to_file(PLAY_MENU_SCENE_PATH)


func _init_settings_data() -> void:
	var base: SettingsData = default_settings
	if base == null and ResourceLoader.exists(DEFAULT_SETTINGS_PATH):
		base = load(DEFAULT_SETTINGS_PATH) as SettingsData
	_settings_data = base.duplicate() as SettingsData if base != null else SettingsData.new()
	if _settings_data.load_from_disk() and _settings_data.has_saved_audio:
		AudioManager.set_bus_volume(BUS_MASTER, _settings_data.master_volume)
		AudioManager.set_bus_volume(AudioManager.BUS_MUSIC, _settings_data.music_volume)
		AudioManager.set_bus_volume(AudioManager.BUS_SFX, _settings_data.sfx_volume)
		AudioManager.set_bus_volume(AudioManager.BUS_VOICE, _settings_data.voice_volume)


func _apply_binding_row_styles() -> void:
	if _theme_builder == null:
		return
	for row: Node in _bindings_list.get_children():
		if row.get_child_count() < 2:
			continue
		var lbl := row.get_child(0) as Label
		var btn := row.get_child(1) as Button
		if lbl != null and btn != null:
			_theme_builder.style_binding_row(lbl, btn)


func _load_draft_from_saved() -> void:
	_draft = {
		"master": AudioManager.get_bus_volume(BUS_MASTER),
		"music": AudioManager.get_bus_volume(AudioManager.BUS_MUSIC),
		"sfx": AudioManager.get_bus_volume(AudioManager.BUS_SFX),
		"voice": AudioManager.get_bus_volume(AudioManager.BUS_VOICE),
		"language": LocalizationManager.get_language(),
		"window_mode": DisplayConfig.window_mode,
		"resolution": DisplayConfig.resolution,
		"fps_limit": DisplayConfig.fps_limit,
		"vsync": DisplayConfig.vsync_enabled,
		"mouse_sensitivity": DisplayConfig.mouse_sensitivity,
		"bindings": DisplayConfig.get_all_bindings(),
	}


func _apply_draft() -> void:
	AudioManager.set_bus_volume(BUS_MASTER, float(_draft["master"]))
	AudioManager.set_bus_volume(AudioManager.BUS_MUSIC, float(_draft["music"]))
	AudioManager.set_bus_volume(AudioManager.BUS_SFX, float(_draft["sfx"]))
	AudioManager.set_bus_volume(AudioManager.BUS_VOICE, float(_draft["voice"]))
	LocalizationManager.set_language(str(_draft["language"]))
	(
		DisplayConfig
		. apply_all(
			str(_draft["window_mode"]),
			_draft["resolution"] as Vector2i,
			int(_draft["fps_limit"]),
			bool(_draft["vsync"]),
			float(_draft["mouse_sensitivity"]),
			_draft.get("bindings", {}) as Dictionary,
		)
	)
	if _settings_data != null:
		_settings_data.master_volume = float(_draft["master"])
		_settings_data.music_volume = float(_draft["music"])
		_settings_data.sfx_volume = float(_draft["sfx"])
		_settings_data.voice_volume = float(_draft["voice"])
		_settings_data.mouse_sensitivity = float(_draft["mouse_sensitivity"])
		_settings_data.window_mode = str(_draft["window_mode"])
		_settings_data.resolution = _draft["resolution"] as Vector2i
		_settings_data.fps_limit = int(_draft["fps_limit"])
		_settings_data.vsync_enabled = bool(_draft["vsync"])
		_settings_data.language = str(_draft["language"])
		_settings_data.save_to_disk()


func _bind_volume_slider(slider: HSlider, value_label: Label, draft_key: String) -> void:
	slider.value_changed.connect(
		func(value: float) -> void:
			_draft[draft_key] = value
			_dirty = true
			_update_percent_label(value_label, value)
	)


func _sync_ui_from_draft() -> void:
	var master_vol: float = float(_draft.get("master", 1.0))
	var music_vol: float = float(_draft.get("music", 1.0))
	var sfx_vol: float = float(_draft.get("sfx", 1.0))
	var voice_vol: float = float(_draft.get("voice", 1.0))
	_master_slider.set_value_no_signal(master_vol)
	_update_percent_label(_master_value, master_vol)
	_music_slider.set_value_no_signal(music_vol)
	_update_percent_label(_music_value, music_vol)
	_sfx_slider.set_value_no_signal(sfx_vol)
	_update_percent_label(_sfx_value, sfx_vol)
	_voice_slider.set_value_no_signal(voice_vol)
	_update_percent_label(_voice_value, voice_vol)
	_sync_language_option()
	_sync_graphics_options()
	_sync_controls_tab()


func _sync_language_option() -> void:
	var locale: String = str(_draft.get("language", LocalizationManager.LOCALE_ES))
	_language_option.select(1 if locale == LocalizationManager.LOCALE_EN else 0)


func _on_language_selected(index: int) -> void:
	_draft["language"] = (
		LocalizationManager.LOCALE_EN if index == 1 else LocalizationManager.LOCALE_ES
	)
	_dirty = true


func _on_language_changed(_locale: String) -> void:
	if not _dirty:
		_draft["language"] = LocalizationManager.get_language()
		_sync_language_option()
	_sync_controls_tab()


func _setup_graphics_tab() -> void:
	_tabs.set_tab_title(0, "pause.tab_general")
	_tabs.set_tab_title(1, "pause.tab_graphics")

	_window_mode_option.clear()
	_window_mode_option.add_item("pause.mode_windowed", 0)
	_window_mode_option.add_item("pause.mode_borderless", 1)
	_window_mode_option.add_item("pause.mode_fullscreen", 2)
	_window_mode_option.item_selected.connect(_on_window_mode_selected)

	_resolution_option.clear()
	for i: int in DisplayConfig.RESOLUTION_OPTIONS.size():
		var res: Vector2i = DisplayConfig.RESOLUTION_OPTIONS[i]
		_resolution_option.add_item("%dx%d" % [res.x, res.y], i)
	_resolution_option.item_selected.connect(_on_resolution_selected)

	_fps_option.clear()
	for i: int in DisplayConfig.FPS_OPTIONS.size():
		var limit: int = DisplayConfig.FPS_OPTIONS[i]
		var label: String = "pause.fps_unlimited" if limit == 0 else str(limit)
		_fps_option.add_item(label, i)
	_fps_option.item_selected.connect(_on_fps_selected)

	_vsync_check.toggled.connect(
		func(pressed: bool) -> void:
			_draft["vsync"] = pressed
			_dirty = true
	)


func _sync_graphics_options() -> void:
	var mode: String = str(_draft.get("window_mode", DisplayConfig.DEFAULT_WINDOW_MODE))
	var mode_idx: int = DisplayConfig.WINDOW_MODES.find(mode)
	_window_mode_option.select(maxi(mode_idx, 0))

	var res: Vector2i = _draft.get("resolution", DisplayConfig.DEFAULT_RESOLUTION) as Vector2i
	var res_idx: int = DisplayConfig.RESOLUTION_OPTIONS.find(res)
	_resolution_option.select(maxi(res_idx, 0))
	_resolution_option.disabled = mode == DisplayConfig.MODE_FULLSCREEN

	var fps: int = int(_draft.get("fps_limit", DisplayConfig.DEFAULT_FPS_LIMIT))
	var fps_idx: int = DisplayConfig.FPS_OPTIONS.find(fps)
	_fps_option.select(maxi(fps_idx, 0))

	_vsync_check.set_pressed_no_signal(bool(_draft.get("vsync", DisplayConfig.DEFAULT_VSYNC)))


func _on_window_mode_selected(index: int) -> void:
	if index < 0 or index >= DisplayConfig.WINDOW_MODES.size():
		return
	_draft["window_mode"] = DisplayConfig.WINDOW_MODES[index]
	_dirty = true
	_sync_graphics_options()


func _on_resolution_selected(index: int) -> void:
	if index < 0 or index >= DisplayConfig.RESOLUTION_OPTIONS.size():
		return
	_draft["resolution"] = DisplayConfig.RESOLUTION_OPTIONS[index]
	_dirty = true


func _on_fps_selected(index: int) -> void:
	if index < 0 or index >= DisplayConfig.FPS_OPTIONS.size():
		return
	_draft["fps_limit"] = DisplayConfig.FPS_OPTIONS[index]
	_dirty = true


func _setup_controls_tab() -> void:
	_tabs.set_tab_title(2, "pause.tab_controls")
	_sensitivity_slider.value_changed.connect(
		func(value: float) -> void:
			_draft["mouse_sensitivity"] = value
			_dirty = true
			_update_sensitivity_label(value)
	)
	_reset_controls_button.pressed.connect(_on_reset_controls_pressed)
	for child: Node in _bindings_list.get_children():
		child.queue_free()
	_binding_buttons.clear()
	for action: StringName in DisplayConfig.REBINDABLE_ACTIONS:
		var row := HBoxContainer.new()
		var action_lbl := Label.new()
		action_lbl.text = "controls.%s" % String(action)
		action_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var key_btn := Button.new()
		key_btn.custom_minimum_size = Vector2(120, 0)
		key_btn.pressed.connect(_on_rebind_pressed.bind(action))
		row.add_child(action_lbl)
		row.add_child(key_btn)
		_bindings_list.add_child(row)
		_binding_buttons[action] = key_btn


func _sync_controls_tab() -> void:
	var sens: float = float(
		_draft.get("mouse_sensitivity", DisplayConfig.DEFAULT_MOUSE_SENSITIVITY)
	)
	_sensitivity_slider.set_value_no_signal(sens)
	_update_sensitivity_label(sens)
	var bindings: Dictionary = _draft.get("bindings", {})
	for action: StringName in DisplayConfig.REBINDABLE_ACTIONS:
		var btn := _binding_buttons.get(action) as Button
		if btn == null:
			continue
		if _listening_action == action:
			btn.text = tr("controls.press_key")
		else:
			var ev: InputEvent = bindings.get(action) as InputEvent
			btn.text = DisplayConfig.format_event_label(ev)


func _on_rebind_pressed(action: StringName) -> void:
	_listening_action = action
	_sync_controls_tab()


func _on_reset_controls_pressed() -> void:
	_listening_action = &""
	_draft["bindings"] = DisplayConfig.get_default_bindings()
	_dirty = true
	_sync_controls_tab()


func _update_sensitivity_label(sens: float) -> void:
	var mult: float = sens / DisplayConfig.DEFAULT_MOUSE_SENSITIVITY
	_sensitivity_value.text = "%.2fx" % mult


func _update_percent_label(label: Label, linear: float) -> void:
	label.text = "%d%%" % roundi(clampf(linear, 0.0, 1.0) * 100.0)
