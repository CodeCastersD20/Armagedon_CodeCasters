class_name PauseMenu
extends CanvasLayer
## Menú de pausa: Reanudar, Configuración (SettingsPanel, global) y volver al menú principal.

const PLAY_MENU_SCENE_PATH: String = "res://scenes/UI/PlayMenu.tscn"
const DEFAULT_SETTINGS_PATH: String = "res://data/default_settings.tres"
const BUS_MASTER: String = "Master"

@export var default_settings: SettingsData

var _settings_data: SettingsData
var _theme_builder: PauseThemeBuilder

@onready var _root: Control = $Root
@onready var _backdrop: ColorRect = $Root/Backdrop
@onready var _panel: PanelContainer = $Root/Center/Panel
@onready var _main_panel: VBoxContainer = $Root/Center/Panel/Margin/MainPanel
@onready var _settings: SettingsPanel = $Root/Center/Panel/Margin/SettingsPanel
@onready var _resume_button: Button = $Root/Center/Panel/Margin/MainPanel/ResumeButton
@onready var _settings_button: Button = $Root/Center/Panel/Margin/MainPanel/SettingsButton
@onready var _menu_button: Button = $Root/Center/Panel/Margin/MainPanel/MenuButton


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_root.visible = false
	_main_panel.visible = true
	_settings.visible = false
	_resume_button.pressed.connect(resume)
	_settings_button.pressed.connect(_open_settings)
	_menu_button.pressed.connect(_return_to_menu)
	_settings.closed.connect(_on_settings_closed)
	_init_settings_data()
	_apply_pause_theme()


func _exit_tree() -> void:
	AudioManager.set_pause_attenuation(false)


func _unhandled_input(event: InputEvent) -> void:
	if not (event.is_action_pressed("ui_cancel") or event.is_action_pressed("pause")):
		return
	var shop_ui := get_tree().get_first_node_in_group("shop_ui") as ShopUI
	if shop_ui != null and shop_ui.is_open():
		return
	get_viewport().set_input_as_handled()
	if not _root.visible:
		pause()
	elif _settings.visible:
		_settings.handle_cancel()
	else:
		resume()


## Activa la pausa, muestra el menú y libera el cursor.
func pause() -> void:
	_settings.force_close()
	_main_panel.visible = true
	_root.visible = true
	get_tree().paused = true
	AudioManager.set_pause_attenuation(true)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_resume_button.grab_focus()


## Cierra el menú de pausa, reanuda el juego y vuelve a capturar el cursor.
func resume() -> void:
	_settings.force_close()
	_root.visible = false
	get_tree().paused = false
	AudioManager.set_pause_attenuation(false)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _open_settings() -> void:
	_main_panel.visible = false
	_settings.open()


func _on_settings_closed() -> void:
	_main_panel.visible = true
	_settings_button.grab_focus()


func _return_to_menu() -> void:
	AudioManager.set_pause_attenuation(false)
	AudioManager.stop_voice()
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


func _apply_pause_theme() -> void:
	_theme_builder = PauseThemeBuilder.new()
	_theme_builder.apply_to_pause_menu(_root, _backdrop, _panel, _main_panel)
