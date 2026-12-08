class_name PlayMenu
extends Control
## Pantalla de inicio (GDD §15, escena 1): fondo 3D (TitleStage) con el logo y "Presiona ENTER
## para descender". Al aceptar, el logo sube y aparece el menú (Jugar, Configuración, Salir);
## Jugar abre los slots y carga la partida con la caída por el abismo + brasas.

enum State { SPLASH, MENU, SLOTS, CONFIRM_DELETE, SETTINGS, CREDITS, LOADING }

const MAIN_SCENE_PATH: String = "res://scenes/main.tscn"
## Cinemática "Descenso al abismo": solo la primera vez que se juega en el slot (GDD §15).
const INTRO_SCENE_PATH: String = "res://scenes/Cinematics/intro_descent.tscn"
## Solo en builds de desarrollo: Proyecto > Configuración > armagedon/debug/always_play_intro
## reproduce la intro en cada partida (para revisarla). El juego exportado lo ignora.
const ALWAYS_INTRO_SETTING: String = "armagedon/debug/always_play_intro"
const MIN_ANIM_SECONDS: float = 1.30
const EMBER_COUNT: int = 24
const CONFIRM_SFX: AudioStream = preload("res://assets/audio/sfx/transitions/SFX_Bell_Toll.ogg")
const FADE_IN_SECONDS: float = 0.8
const LOGO_MOVE_SECONDS: float = 0.45
## Logo en el menú: más pequeño y pegado arriba.
const LOGO_MENU_SCALE: float = 0.62
const LOGO_MENU_TOP: float = 10.0
const LOGO_SPLASH_TOP: float = 40.0
const BLINK_SECONDS: float = 0.7

var _state: State = State.SPLASH
var _pending_delete: int = 0
var _loading: bool = false
var _logo_tween: Tween
var _blink_tween: Tween
var _elapsed: float = 0.0
var _progress: Array = []
var _packed_scene: PackedScene
var _target_path: String = MAIN_SCENE_PATH
var _embers: Array[ColorRect] = []
var _ember_speeds: Array[float] = []

@onready var _menu_box: CenterContainer = $Center
@onready var _play_button: Button = $Center/VBox/PlayButton
@onready var _settings_button: Button = $Center/VBox/SettingsButton
@onready var _credits_button: Button = $Center/VBox/CreditsButton
@onready var _quit_button: Button = $Center/VBox/QuitButton
@onready var _slot_box: CenterContainer = $SlotCenter
@onready var _back_button: Button = $SlotCenter/VBox/BackButton
@onready var _cards: Array[SaveSlotCard] = [
	$SlotCenter/VBox/Cards/Card1,
	$SlotCenter/VBox/Cards/Card2,
	$SlotCenter/VBox/Cards/Card3,
]
@onready var _confirm_box: CenterContainer = $ConfirmCenter
@onready var _confirm_prompt: Label = $ConfirmCenter/Panel/Margin/VBox/Prompt
@onready var _confirm_delete_button: Button = $ConfirmCenter/Panel/Margin/VBox/Buttons/DeleteButton
@onready var _confirm_cancel_button: Button = $ConfirmCenter/Panel/Margin/VBox/Buttons/CancelButton
@onready var _title_stage: TitleStage = $Stage/Viewport/TitleStage
@onready var _settings_box: CenterContainer = $SettingsCenter
@onready var _settings: SettingsPanel = $SettingsCenter/Panel/Margin/SettingsPanel
@onready var _credits: CreditsScreen = $CreditsScreen
@onready var _logo: TextureRect = $Logo
@onready var _press_start: Label = $PressStart
@onready var _stage: SubViewportContainer = $Stage
@onready var _stage_viewport: SubViewport = $Stage/Viewport
@onready var _fade: ColorRect = $Fade
@onready var _overlay: Control = $LoadingOverlay
@onready var _hell_bg: ColorRect = $LoadingOverlay/HellBackground


func _ready() -> void:
	Engine.time_scale = 1.0
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	AudioManager.stop_voice()
	set_process(false)
	_build_embers_once()
	_slot_box.visible = false
	_settings_box.visible = false
	_credits.visible = false
	_menu_box.visible = false
	_play_button.pressed.connect(_open_slot_selector)
	_settings_button.pressed.connect(_open_settings)
	_settings.closed.connect(_close_settings)
	_credits_button.pressed.connect(_open_credits)
	_credits.closed.connect(_close_credits)
	_quit_button.pressed.connect(_on_quit_pressed)
	_back_button.pressed.connect(_close_slot_selector)
	_confirm_box.visible = false
	_confirm_delete_button.pressed.connect(_confirm_delete)
	_confirm_cancel_button.pressed.connect(_cancel_delete)
	for card: SaveSlotCard in _cards:
		card.play_requested.connect(_on_slot_selected)
		card.delete_requested.connect(_ask_delete)
		card.slot_focused.connect(_on_slot_focused)
	LocalizationManager.language_changed.connect(_on_language_changed)
	_refresh_slots()
	_show_splash(false)
	_fade.color = Color.BLACK
	_fade.visible = true
	var fade := create_tween()
	fade.tween_property(_fade, "color:a", 0.0, FADE_IN_SECONDS)
	fade.tween_callback(func() -> void: _fade.visible = false)
	AudioManager.play_menu_music()


## La portada se atiende en _input: los Control a pantalla completa (contenedores, post-proceso)
## consumen los clics del mouse antes de que lleguen a _unhandled_input.
func _input(event: InputEvent) -> void:
	if _state == State.SPLASH and _is_any_key(event):
		get_viewport().set_input_as_handled()
		_enter_menu()


func _unhandled_input(event: InputEvent) -> void:
	match _state:
		State.MENU:
			if event.is_action_pressed("ui_cancel"):
				get_viewport().set_input_as_handled()
				_show_splash(true)
		State.SLOTS:
			if event.is_action_pressed("ui_cancel"):
				get_viewport().set_input_as_handled()
				_close_slot_selector()
		State.CONFIRM_DELETE:
			if event.is_action_pressed("ui_cancel"):
				get_viewport().set_input_as_handled()
				_cancel_delete()
		State.SETTINGS:
			if event.is_action_pressed("ui_cancel"):
				get_viewport().set_input_as_handled()
				_settings.handle_cancel()
		State.CREDITS:
			if event.is_action_pressed("ui_cancel"):
				get_viewport().set_input_as_handled()
				_credits.close()


## Cualquier tecla, botón del mouse o del mando (sin repeticiones ni movimiento) abre el menú.
func _is_any_key(event: InputEvent) -> bool:
	if not event.is_pressed() or event.is_echo():
		return false
	return (
		event is InputEventKey or event is InputEventMouseButton or event is InputEventJoypadButton
	)


## Pantalla de título: logo grande y "Presiona cualquier tecla" parpadeando; menú oculto.
func _show_splash(animate: bool) -> void:
	_state = State.SPLASH
	_menu_box.visible = false
	_move_logo(1.0, LOGO_SPLASH_TOP, animate)
	_press_start.visible = true
	_press_start.modulate.a = 1.0
	if _blink_tween != null and _blink_tween.is_valid():
		_blink_tween.kill()
	_blink_tween = create_tween().set_loops()
	_blink_tween.tween_property(_press_start, "modulate:a", 0.15, BLINK_SECONDS)
	_blink_tween.tween_property(_press_start, "modulate:a", 1.0, BLINK_SECONDS)


func _enter_menu() -> void:
	_state = State.MENU
	AudioManager.play_sfx(CONFIRM_SFX, -6.0)
	if _blink_tween != null and _blink_tween.is_valid():
		_blink_tween.kill()
	_press_start.visible = false
	_move_logo(LOGO_MENU_SCALE, LOGO_MENU_TOP, true)
	_menu_box.visible = true
	_menu_box.modulate.a = 0.0
	create_tween().tween_property(_menu_box, "modulate:a", 1.0, LOGO_MOVE_SECONDS)
	_play_button.grab_focus.call_deferred()


func _move_logo(logo_scale: float, top: float, animate: bool) -> void:
	if _logo_tween != null and _logo_tween.is_valid():
		_logo_tween.kill()
	var height: float = _logo.size.y
	if not animate:
		_logo.scale = Vector2.ONE * logo_scale
		_logo.offset_top = top
		_logo.offset_bottom = top + height
		return
	_logo_tween = create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC)
	_logo_tween.tween_property(_logo, "scale", Vector2.ONE * logo_scale, LOGO_MOVE_SECONDS)
	_logo_tween.tween_property(_logo, "offset_top", top, LOGO_MOVE_SECONDS)
	_logo_tween.tween_property(_logo, "offset_bottom", top + height, LOGO_MOVE_SECONDS)


func _open_settings() -> void:
	_state = State.SETTINGS
	_menu_box.visible = false
	_logo.visible = false
	_settings_box.visible = true
	_settings.open()


func _close_settings() -> void:
	_state = State.MENU
	_settings_box.visible = false
	_logo.visible = true
	_menu_box.visible = true
	_settings_button.grab_focus()


func _open_credits() -> void:
	_state = State.CREDITS
	_menu_box.visible = false
	_logo.visible = false
	_credits.open()


func _close_credits() -> void:
	_state = State.MENU
	_logo.visible = true
	_menu_box.visible = true
	_credits_button.grab_focus()


func _open_slot_selector() -> void:
	_refresh_slots()
	_state = State.SLOTS
	_menu_box.visible = false
	_logo.visible = false
	_slot_box.visible = true
	_title_stage.set_slot_view(true)
	_cards[0].grab_focus.call_deferred()


func _close_slot_selector() -> void:
	_state = State.MENU
	_slot_box.visible = false
	_title_stage.set_slot_view(false)
	_logo.visible = true
	_menu_box.visible = true
	_play_button.grab_focus()


func _on_quit_pressed() -> void:
	get_tree().quit()


func _on_slot_selected(slot: int) -> void:
	SaveManager.select_slot(slot)
	_start_load()


## Pide confirmación antes de borrar: el borrado no se puede deshacer.
func _ask_delete(slot: int) -> void:
	_pending_delete = slot
	_state = State.CONFIRM_DELETE
	_confirm_prompt.text = LocalizationManager.tf(
		"menu.delete_confirm", [SaveSlotCard.NUMERALS[clampi(slot - 1, 0, 2)]]
	)
	_confirm_box.visible = true
	_confirm_cancel_button.grab_focus()


func _confirm_delete() -> void:
	if _pending_delete > 0:
		SaveManager.delete_slot(_pending_delete)
	_refresh_slots()
	_cancel_delete()


func _cancel_delete() -> void:
	var slot: int = _pending_delete
	_pending_delete = 0
	_state = State.SLOTS
	_confirm_box.visible = false
	var index: int = clampi(slot - 1, 0, _cards.size() - 1)
	_cards[index].grab_focus()


func _on_slot_focused(slot: int) -> void:
	if _state == State.SLOTS:
		_title_stage.highlight_slot(slot - 1)


func _refresh_slots() -> void:
	for i: int in _cards.size():
		_cards[i].setup(i + 1, SaveManager.get_slot_summary(i + 1))
	_link_card_focus()


## ←/→ entre tarjetas, ↓ a su Borrar (si lo hay) y de ahí a Volver.
func _link_card_focus() -> void:
	for i: int in _cards.size():
		var card: SaveSlotCard = _cards[i]
		var left: SaveSlotCard = _cards[(i - 1 + _cards.size()) % _cards.size()]
		var right: SaveSlotCard = _cards[(i + 1) % _cards.size()]
		card.focus_neighbor_left = card.get_path_to(left)
		card.focus_neighbor_right = card.get_path_to(right)
		var delete_button: Button = card.get_delete_button()
		var below: Control = delete_button if delete_button.visible else _back_button
		card.focus_neighbor_bottom = card.get_path_to(below)
		delete_button.focus_neighbor_top = delete_button.get_path_to(card)
		delete_button.focus_neighbor_bottom = delete_button.get_path_to(_back_button)
		delete_button.focus_neighbor_left = delete_button.get_path_to(left)
		delete_button.focus_neighbor_right = delete_button.get_path_to(right)
	_back_button.focus_neighbor_top = _back_button.get_path_to(_cards[0])


func _on_language_changed(_locale: String) -> void:
	_refresh_slots()


func _start_load() -> void:
	if _loading:
		return
	_loading = true
	_state = State.LOADING
	_elapsed = 0.0
	_packed_scene = null
	_menu_box.visible = false
	_slot_box.visible = false
	_logo.visible = false
	_overlay.visible = true
	_title_stage.set_slot_view(false)
	_set_stage_active(false)
	var force_intro: bool = (
		OS.is_debug_build() and bool(ProjectSettings.get_setting(ALWAYS_INTRO_SETTING, false))
	)
	var show_intro: bool = force_intro or not SaveManager.intro_seen
	_target_path = INTRO_SCENE_PATH if show_intro else MAIN_SCENE_PATH

	var err: Error = ResourceLoader.load_threaded_request(_target_path)
	if err != OK:
		get_tree().change_scene_to_file(_target_path)
		return
	set_process(true)


func _process(delta: float) -> void:
	if not _loading:
		return
	_elapsed += delta
	_animate_hell_fall(delta)

	if _packed_scene == null:
		var status: ResourceLoader.ThreadLoadStatus = ResourceLoader.load_threaded_get_status(
			_target_path, _progress
		)
		if status == ResourceLoader.THREAD_LOAD_LOADED:
			_packed_scene = ResourceLoader.load_threaded_get(_target_path) as PackedScene
		elif (
			status == ResourceLoader.THREAD_LOAD_FAILED
			or status == ResourceLoader.THREAD_LOAD_INVALID_RESOURCE
		):
			_loading = false
			set_process(false)
			_overlay.visible = false
			_set_stage_active(true)
			_close_slot_selector()
			push_error("PlayMenu: fallo al cargar %s" % _target_path)
			return

	if _packed_scene != null and _elapsed >= MIN_ANIM_SECONDS:
		_loading = false
		set_process(false)
		get_tree().change_scene_to_packed(_packed_scene)


func _build_embers_once() -> void:
	var vp_size: Vector2 = get_viewport_rect().size
	for i: int in EMBER_COUNT:
		var ember := ColorRect.new()
		var is_gold: bool = (i % 3) == 0
		ember.color = Color(1.0, 0.78, 0.25, 0.95) if is_gold else Color(1.0, 0.28, 0.06, 0.90)
		var s: float = randf_range(3.0, 7.0)
		ember.size = Vector2(s, s)
		ember.position = Vector2(randf_range(0.0, vp_size.x), randf_range(0.0, vp_size.y))
		ember.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_overlay.add_child(ember)
		_embers.append(ember)
		_ember_speeds.append(randf_range(160.0, 320.0))


func _animate_hell_fall(delta: float) -> void:
	var mat := _hell_bg.material as ShaderMaterial
	if mat != null:
		mat.set_shader_parameter("scroll_time", _elapsed)

	var vp_size: Vector2 = get_viewport_rect().size
	for i: int in _embers.size():
		var ember: ColorRect = _embers[i]
		ember.position.y -= _ember_speeds[i] * delta
		ember.position.x += sin(_elapsed * 5.0 + float(i)) * 28.0 * delta
		if ember.position.y + ember.size.y < 0.0:
			ember.position.y = vp_size.y + randf_range(0.0, 30.0)
			ember.position.x = randf_range(0.0, vp_size.x)


## Durante la caída el fondo 3D queda tapado: se deja de renderizar y simular.
func _set_stage_active(active: bool) -> void:
	_stage_viewport.render_target_update_mode = (
		SubViewport.UPDATE_ALWAYS if active else SubViewport.UPDATE_DISABLED
	)
	_stage.process_mode = Node.PROCESS_MODE_INHERIT if active else Node.PROCESS_MODE_DISABLED
