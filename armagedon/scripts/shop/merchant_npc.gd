class_name MerchantNPC
extends Node3D
## Puesto elevador del Mercante Anónimo: sella el hoyo central en ronda y sube en descanso (#81).

const MERCHANT_TEXTURE: Texture2D = preload("res://assets/models/merchant/MaleVillagerTexture.png")
const IDLE_ANIM_NAME: StringName = &"Armature|Idle"
const PROMPT_TEXT: String = "HABLAR CON EL MERCANTE"
const SKIP_REST_TEXT: String = "INICIAR SIGUIENTE RONDA"
const RANDOM_OFFER_COUNT: int = 4
const LIGHT_ENERGY_ACTIVE: float = 1.65
const WEAPON_LIGHT_ENERGY: float = 1.0
const WEAPON_SPIN_SPEED: float = 1.35
const WEAPON_BOB_AMPLITUDE: float = 0.08
const WEAPON_BOB_SPEED: float = 2.4
const WEAPON_ANCHOR_BASE_Y: float = 0.98
const WEAPON_DISPLAY_TARGET_SIZE: float = 0.92
const LOOK_RANGE_SQ: float = 256.0
const MAX_TURN_RADIANS: float = 1.05
const KIOSK_EJECT_RADIUS: float = 2.65
const EJECT_SPEED: float = 14.0
const FALLBACK_BOB_AMPLITUDE: float = 0.04
const FALLBACK_BOB_SPEED: float = 2.2
const WEAPON_AIM_LAYER: int = 8
const WEAPON_AIM_RADIUS: float = 0.62
const WEAPON_AIM_MAX_DISTANCE: float = 8.0
const VOICE_EMERGE: Array[AudioStream] = [
	preload("res://assets/audio/voice/merchant/merchant_emerge_01.ogg"),
	preload("res://assets/audio/voice/merchant/merchant_emerge_02.ogg"),
	preload("res://assets/audio/voice/merchant/merchant_emerge_03.ogg"),
	preload("res://assets/audio/voice/merchant/merchant_emerge_04.ogg"),
	preload("res://assets/audio/voice/merchant/merchant_emerge_05.ogg"),
	preload("res://assets/audio/voice/merchant/merchant_emerge_06.ogg"),
	preload("res://assets/audio/voice/merchant/merchant_emerge_07.ogg"),
	preload("res://assets/audio/voice/merchant/merchant_emerge_08.ogg"),
	preload("res://assets/audio/voice/merchant/merchant_emerge_09.ogg"),
	preload("res://assets/audio/voice/merchant/merchant_emerge_10.ogg"),
]
const VOICE_GREET: Array[AudioStream] = [
	preload("res://assets/audio/voice/merchant/merchant_greet_01.ogg"),
	preload("res://assets/audio/voice/merchant/merchant_greet_02.ogg"),
	preload("res://assets/audio/voice/merchant/merchant_greet_03.ogg"),
	preload("res://assets/audio/voice/merchant/merchant_greet_04.ogg"),
	preload("res://assets/audio/voice/merchant/merchant_greet_05.ogg"),
]
const VOICE_BUY: Array[AudioStream] = [
	preload("res://assets/audio/voice/merchant/merchant_buy_01.ogg"),
	preload("res://assets/audio/voice/merchant/merchant_buy_02.ogg"),
	preload("res://assets/audio/voice/merchant/merchant_buy_03.ogg"),
	preload("res://assets/audio/voice/merchant/merchant_buy_04.ogg"),
	preload("res://assets/audio/voice/merchant/merchant_buy_05.ogg"),
]
const VOICE_BYE: Array[AudioStream] = [
	preload("res://assets/audio/voice/merchant/merchant_bye_01.ogg"),
	preload("res://assets/audio/voice/merchant/merchant_bye_02.ogg"),
	preload("res://assets/audio/voice/merchant/merchant_bye_03.ogg"),
	preload("res://assets/audio/voice/merchant/merchant_bye_04.ogg"),
]

@export var merchant_tint: Color = Color(0.42, 0.72, 1.0, 1.0)
@export var raised_y: float = 0.0
@export var lowered_y: float = -5.4
@export var transition_seconds: float = 1.5
@export var hole_radius: float = 5.0
@export var interaction_radius: float = 4.5
@export var turn_speed: float = 5.0
## Segundos que hay que mantener F apuntando a un arma del puesto para comprarla.
## Un toque corto abre la tienda: así no se compra un arma por abrir la tienda rápido.
@export_range(0.1, 3.0, 0.05) var weapon_buy_hold_seconds: float = 0.7

var _is_active: bool = false
var _is_retreating: bool = false
var _player_in_range: bool = false
var _rolled_this_rest: bool = false
## Arma del puesto que se está comprando con F mantenida (null = sin compra en curso).
var _hold_offer: ShopWeaponData
var _hold_time: float = 0.0
var _has_idle_anim: bool = false
var _fallback_bob_time: float = 0.0
var _display_anim_time: float = 0.0
var _model_base_y: float = 0.0
var _display_slots: Array[Dictionary] = []
var _weapon_display_cache: Dictionary = {}
var _displayed_weapons: Dictionary = {}
var _last_voice_idx: Dictionary = {}
var _spoken_this_rest: Dictionary = {}

var _tween: Tween
var _anim_player: AnimationPlayer
var _player: Player
var _shop_ui: ShopUI
var _round_manager: RoundManager
var _weapon_manager: WeaponManager
var _weapon_cache_root: Node3D
var _stall_props_root: Node3D
var _prompt_layer: CanvasLayer
var _prompt_panel: PanelContainer
var _prompt_action_label: Label
var _prompt_font_theme: Theme
var _skip_rest_panel: PanelContainer
var _aim_query: PhysicsRayQueryParameters3D

@onready var _elevator_root: AnimatableBody3D = $PlataformaMercader/KioskBody
@onready var _kiosk_collision: CollisionShape3D = $PlataformaMercader/KioskBody/KioskCollision
@onready var _model_pivot: Node3D = $PlataformaMercader/KioskBody/ModelPivot
@onready var _model_root: Node3D = $PlataformaMercader/KioskBody/ModelPivot/MaleVillager
@onready var _mystic_light: OmniLight3D = $PlataformaMercader/KioskBody/MysticLight
@onready var _weapon_displays: Node3D = $PlataformaMercader/KioskBody/WeaponDisplays
@onready var _interaction_area: Area3D = $InteractionArea
@onready var _interaction_shape: CollisionShape3D = $InteractionArea/InteractionShape


func _ready() -> void:
	add_to_group("merchant_npc")
	_model_base_y = _model_root.position.y
	_apply_psx_blue_style()
	_stall_props_root = MerchantStallProps.populate(_elevator_root)
	_setup_idle_animation()
	_setup_weapon_displays()
	_setup_interaction_area()
	_build_prompt_ui()
	_set_lowered_immediate()
	if not ShopManager.offer_generated.is_connected(_on_offer_generated):
		ShopManager.offer_generated.connect(_on_offer_generated)
	if not ShopManager.item_purchased.is_connected(_on_item_purchased):
		ShopManager.item_purchased.connect(_on_item_purchased)
	if not ShopManager.shop_state_reset.is_connected(_on_shop_state_reset):
		ShopManager.shop_state_reset.connect(_on_shop_state_reset)
	_bind_scene_refs.call_deferred()


func _exit_tree() -> void:
	_kill_tween()
	if ShopManager.offer_generated.is_connected(_on_offer_generated):
		ShopManager.offer_generated.disconnect(_on_offer_generated)
	if ShopManager.item_purchased.is_connected(_on_item_purchased):
		ShopManager.item_purchased.disconnect(_on_item_purchased)
	if ShopManager.shop_state_reset.is_connected(_on_shop_state_reset):
		ShopManager.shop_state_reset.disconnect(_on_shop_state_reset)
	if is_instance_valid(_round_manager):
		if _round_manager.rest_started.is_connected(emerge):
			_round_manager.rest_started.disconnect(emerge)
		if _round_manager.rest_ended.is_connected(retreat):
			_round_manager.rest_ended.disconnect(retreat)
		if _round_manager.round_started.is_connected(retreat):
			_round_manager.round_started.disconnect(retreat)
		if _round_manager.round_started.is_connected(_on_round_started):
			_round_manager.round_started.disconnect(_on_round_started)
		if _round_manager.escape_started.is_connected(_on_escape_started):
			_round_manager.escape_started.disconnect(_on_escape_started)
	if is_instance_valid(_shop_ui):
		if _shop_ui.shop_opened.is_connected(on_shop_opened):
			_shop_ui.shop_opened.disconnect(on_shop_opened)
		if _shop_ui.shop_closed.is_connected(on_shop_closed):
			_shop_ui.shop_closed.disconnect(on_shop_closed)


func _process(delta: float) -> void:
	if _is_retreating:
		_push_player_out_of_shaft(delta, false)
		return
	if not _is_active:
		set_process(false)
		return
	if not _has_idle_anim:
		_fallback_bob_time += delta
		_model_root.position.y = (
			_model_base_y + sin(_fallback_bob_time * FALLBACK_BOB_SPEED) * FALLBACK_BOB_AMPLITUDE
		)
	_animate_weapon_displays(delta)
	_update_weapon_hold(delta)
	_update_aim_prompt()
	_rotate_toward_player(delta)


func _unhandled_input(event: InputEvent) -> void:
	if not _is_active or get_tree().paused or _is_shop_open():
		return
	if event.is_action_pressed("next_round"):
		_request_next_round()
		get_viewport().set_input_as_handled()
		return
	if not event.is_action_pressed("interact"):
		return
	# F según contexto (GDD §4, §8): junto al Mercante abre la tienda; lejos salta el descanso.
	if not _player_in_range:
		_request_next_round()
		get_viewport().set_input_as_handled()
		return
	_resolve_refs()
	get_viewport().set_input_as_handled()
	# Apuntando a un arma: la compra espera a ver si F se mantiene (_update_weapon_hold);
	# si se suelta antes, fue un toque y abre la tienda.
	var aimed: ShopWeaponData = _get_aimed_weapon_offer()
	if aimed != null:
		_hold_offer = aimed
		_hold_time = 0.0
		return
	_open_shop()


func _open_shop() -> void:
	if _shop_ui == null:
		return
	var roll_new: bool = not _rolled_this_rest
	_rolled_this_rest = true
	_shop_ui.open_shop(roll_new)
	_update_prompt_visibility()


## Compra con F mantenida: suelta antes de tiempo = abre la tienda; deja de apuntar = cancela.
func _update_weapon_hold(delta: float) -> void:
	if _hold_offer == null:
		return
	if not _player_in_range or _is_shop_open() or get_tree().paused:
		_cancel_weapon_hold()
		return
	if not Input.is_action_pressed("interact"):
		_cancel_weapon_hold()
		_open_shop()
		return
	if _get_aimed_weapon_offer() != _hold_offer:
		_cancel_weapon_hold()
		return
	_hold_time += delta
	if _hold_time >= weapon_buy_hold_seconds:
		var offer: ShopWeaponData = _hold_offer
		_cancel_weapon_hold()
		_purchase_weapon(offer)


func _cancel_weapon_hold() -> void:
	_hold_offer = null
	_hold_time = 0.0


## Sube el puesto elevador hasta raised_y al iniciar el descanso de 40 s.
func emerge(_round_number: int = 0) -> void:
	_kill_tween()
	_is_retreating = false
	_is_active = true
	if not _rolled_this_rest:
		_rolled_this_rest = true
		_spoken_this_rest.clear()
		ShopManager.begin_rest(RANDOM_OFFER_COUNT)
	else:
		_sync_weapon_displays(ShopManager.current_weapon_offers)
	_elevator_root.visible = true
	if _kiosk_collision != null:
		_kiosk_collision.set_deferred("disabled", false)
	_push_player_out_of_shaft(0.0, true)
	_model_pivot.visible = true
	if _stall_props_root != null:
		_stall_props_root.visible = true
	_interaction_area.set_deferred("monitoring", true)
	_mystic_light.visible = true
	_play_idle_animation()
	_update_prompt_visibility()
	set_process(true)

	var duration: float = maxf(transition_seconds, 0.05)
	_tween = create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS).set_parallel(true)
	(
		_tween
		. tween_property(_elevator_root, "position:y", raised_y, duration)
		. set_trans(Tween.TRANS_CUBIC)
		. set_ease(Tween.EASE_OUT)
	)
	(
		_tween
		. tween_property(_mystic_light, "light_energy", LIGHT_ENERGY_ACTIVE, duration)
		. set_trans(Tween.TRANS_SINE)
		. set_ease(Tween.EASE_OUT)
	)
	for slot: Dictionary in _display_slots:
		var slot_root := slot["root"] as Node3D
		var slot_light := slot["light"] as OmniLight3D
		if slot_root.visible and slot_light != null:
			slot_light.light_energy = 0.0
			(
				_tween
				. tween_property(slot_light, "light_energy", WEAPON_LIGHT_ENERGY, duration)
				. set_trans(Tween.TRANS_SINE)
				. set_ease(Tween.EASE_OUT)
			)
	_check_overlapping_player.call_deferred()
	_play_merchant_voice(VOICE_EMERGE, &"emerge")


## Baja el puesto hasta lowered_y para sellar el hoyo al ras del suelo (Y = 0).
func retreat(_arg1: Variant = null, _arg2: Variant = null) -> void:
	_is_active = false
	_player_in_range = false
	_rolled_this_rest = false
	_cancel_weapon_hold()
	_update_prompt_visibility()
	_interaction_area.set_deferred("monitoring", false)
	_resolve_refs()
	if _shop_ui != null and _shop_ui.is_open():
		_shop_ui.close_shop()
	_kill_tween()
	if is_equal_approx(_elevator_root.position.y, lowered_y):
		_set_lowered_immediate()
		return
	_is_retreating = true
	_push_player_out_of_shaft(0.0, true)
	set_process(true)
	var duration: float = maxf(transition_seconds, 0.05)
	_tween = create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS).set_parallel(true)
	(
		_tween
		. tween_property(_elevator_root, "position:y", lowered_y, duration)
		. set_trans(Tween.TRANS_CUBIC)
		. set_ease(Tween.EASE_IN_OUT)
	)
	(
		_tween
		. tween_property(_mystic_light, "light_energy", 0.0, duration * 0.8)
		. set_trans(Tween.TRANS_SINE)
		. set_ease(Tween.EASE_IN)
	)
	for slot: Dictionary in _display_slots:
		var slot_light := slot["light"] as OmniLight3D
		if slot_light != null and slot_light.visible:
			(
				_tween
				. tween_property(slot_light, "light_energy", 0.0, duration * 0.8)
				. set_trans(Tween.TRANS_SINE)
				. set_ease(Tween.EASE_IN)
			)
	_tween.finished.connect(_on_retreat_finished, CONNECT_ONE_SHOT)


func on_shop_opened() -> void:
	_update_prompt_visibility()
	_play_merchant_voice(VOICE_GREET, &"greet")


func on_shop_closed() -> void:
	_update_prompt_visibility()
	_play_merchant_voice(VOICE_BYE, &"bye")


func is_active() -> bool:
	return _is_active


func get_displayed_weapon_ids() -> Array[StringName]:
	var ids: Array[StringName] = []
	for weapon_id: StringName in _displayed_weapons.keys():
		ids.append(weapon_id)
	return ids


func _on_retreat_finished() -> void:
	if not _is_active:
		_push_player_out_of_shaft(0.0, true)
		_set_lowered_immediate()


func _on_shop_state_reset() -> void:
	_hide_all_weapon_displays()
	retreat()


func _on_round_started(round_number: int, _is_boss: bool) -> void:
	if round_number != 1:
		return
	if ShopManager.rest_count > 0 or not ShopManager.purchased_levels.is_empty():
		ShopManager.reset_shop_state()
		CurrencyManager.reset_balance()


func _on_escape_started(_round_number: int) -> void:
	ShopManager.reset_shop_state()
	CurrencyManager.reset_balance()


func _on_offer_generated(_always: Array[Resource], _random_items: Array[Resource]) -> void:
	if _is_active:
		_sync_weapon_displays(ShopManager.current_weapon_offers)


func _on_item_purchased(item: Resource, _new_level: int, _weapon_slot: int = -1) -> void:
	_play_merchant_voice(VOICE_BUY, &"buy")
	var shop_weapon := item as ShopWeaponData
	if shop_weapon == null:
		return
	_hide_weapon_display_by_id(shop_weapon.id)
	ShopManager.current_weapon_offers.erase(shop_weapon)


## Devuelve el arma del sorteo que el jugador está apuntando con la mira, o null.
func _get_aimed_weapon_offer() -> ShopWeaponData:
	if _displayed_weapons.is_empty():
		return null
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera == null:
		return null
	if _aim_query == null:
		_aim_query = PhysicsRayQueryParameters3D.new()
	_aim_query.collision_mask = WEAPON_AIM_LAYER
	_aim_query.collide_with_areas = true
	_aim_query.collide_with_bodies = false
	_aim_query.from = camera.global_position
	_aim_query.to = _aim_query.from - camera.global_basis.z * WEAPON_AIM_MAX_DISTANCE
	var hit: Dictionary = get_world_3d().direct_space_state.intersect_ray(_aim_query)
	if hit.is_empty():
		return null
	var collider: Object = hit["collider"]
	for slot: Dictionary in _display_slots:
		var aim_area := slot["aim_area"] as Area3D
		if aim_area == null or aim_area != collider:
			continue
		var offer := slot["offer"] as ShopWeaponData
		if offer == null or offer.weapon_data == null:
			return null
		return offer
	return null


## Compra el arma apuntada pagando su precio y reemplaza el arma equipada.
func _purchase_weapon(shop_weapon: ShopWeaponData) -> void:
	if shop_weapon == null or shop_weapon.weapon_data == null:
		return
	_resolve_refs()
	if _weapon_manager == null or not is_instance_valid(_weapon_manager):
		return
	var target_slot: int = _weapon_manager.get_current_slot()
	if target_slot < 0 or target_slot >= WeaponManager.SLOT_COUNT:
		target_slot = 0
	if _weapon_manager.get_slot_data(target_slot) == shop_weapon.weapon_data:
		return
	var price: int = maxi(shop_weapon.precio_tienda, 0)
	if not CurrencyManager.spend(price):
		return
	ShopManager.register_purchase(shop_weapon, target_slot)
	_update_aim_prompt()


## Refresca el texto del panel F: comprar el arma apuntada o hablar con el Mercader.
func _update_aim_prompt() -> void:
	if _prompt_action_label == null:
		return
	if not _is_active or not _player_in_range or _is_shop_open():
		_set_prompt_text(PROMPT_TEXT, ShopTheme.COLOR_BONE_TEXT)
		return
	var aimed: ShopWeaponData = _get_aimed_weapon_offer()
	if aimed == null:
		_set_prompt_text(PROMPT_TEXT, ShopTheme.COLOR_BONE_TEXT)
		return
	var price: int = maxi(aimed.precio_tienda, 0)
	if not CurrencyManager.can_afford(price):
		_set_prompt_text("%s · SIN ESQUIRLAS" % aimed.nombre.to_upper(), ShopTheme.COLOR_CRIMSON)
		return
	var slot: int = 0
	if _weapon_manager != null and is_instance_valid(_weapon_manager):
		slot = clampi(_weapon_manager.get_current_slot(), 0, WeaponManager.SLOT_COUNT - 1)
	var key: String = DisplayConfig.format_event_label(DisplayConfig.get_action_event(&"interact"))
	var action: String = "MANTÉN %s: COMPRAR" % key.to_upper()
	if _hold_offer == aimed:
		action = _hold_progress_text()
	_set_prompt_text(
		"%s %s · ◆ %d · H%d" % [action, aimed.nombre.to_upper(), price, slot + 1],
		ShopTheme.COLOR_GOLD_BRIGHT
	)


## Barra de texto con el avance de la compra mantenida (p. ej. "▰▰▰▱▱").
func _hold_progress_text() -> String:
	const STEPS: int = 5
	var ratio: float = clampf(_hold_time / maxf(weapon_buy_hold_seconds, 0.01), 0.0, 1.0)
	var filled: int = roundi(ratio * STEPS)
	return "▰".repeat(filled) + "▱".repeat(STEPS - filled)


func _set_prompt_text(text: String, color: Color) -> void:
	if _prompt_action_label == null:
		return
	_prompt_action_label.text = text
	_prompt_action_label.add_theme_color_override("font_color", color)


func _request_next_round() -> void:
	_resolve_refs()
	if _round_manager != null and _round_manager.get_state() == RoundManager.State.REST:
		_round_manager.start_next_round()


func _set_lowered_immediate() -> void:
	_is_active = false
	_is_retreating = false
	_player_in_range = false
	_elevator_root.position.y = lowered_y
	_elevator_root.visible = false
	if _kiosk_collision != null:
		_kiosk_collision.set_deferred("disabled", true)
	_model_pivot.visible = false
	_model_pivot.rotation.y = 0.0
	if _stall_props_root != null:
		_stall_props_root.visible = false
	_interaction_area.set_deferred("monitoring", false)
	_mystic_light.light_energy = 0.0
	_mystic_light.visible = false
	_hide_all_weapon_displays()
	_stop_idle_animation()
	_update_prompt_visibility()
	set_process(false)


## Evita que Zahariel quede atrapado dentro del quiosco al subir o descender.
func _push_player_out_of_shaft(delta: float, immediate_snap: bool) -> void:
	_resolve_refs()
	if _player == null or not is_instance_valid(_player):
		return
	var offset: Vector3 = _player.global_position - global_position
	var horiz := Vector3(offset.x, 0.0, offset.z)
	var dist: float = horiz.length()
	if dist >= KIOSK_EJECT_RADIUS:
		return
	var dir: Vector3 = horiz / dist if dist > 0.01 else Vector3.BACK
	if immediate_snap or _player.global_position.y < global_position.y - 0.15:
		_player.global_position = Vector3(
			global_position.x + dir.x * KIOSK_EJECT_RADIUS,
			maxf(_player.global_position.y, global_position.y + 0.05),
			global_position.z + dir.z * KIOSK_EJECT_RADIUS
		)
		_player.velocity.y = maxf(_player.velocity.y, 0.0)
	else:
		var step: float = minf(EJECT_SPEED * maxf(delta, 0.016), KIOSK_EJECT_RADIUS - dist)
		_player.global_position += dir * step
		if _player.global_position.y < global_position.y:
			_player.global_position.y = global_position.y + 0.05


func _bind_scene_refs() -> void:
	_resolve_refs()
	if _round_manager != null:
		if not _round_manager.rest_started.is_connected(emerge):
			_round_manager.rest_started.connect(emerge)
		if not _round_manager.rest_ended.is_connected(retreat):
			_round_manager.rest_ended.connect(retreat)
		if not _round_manager.round_started.is_connected(retreat):
			_round_manager.round_started.connect(retreat)
		if not _round_manager.round_started.is_connected(_on_round_started):
			_round_manager.round_started.connect(_on_round_started)
		if not _round_manager.escape_started.is_connected(_on_escape_started):
			_round_manager.escape_started.connect(_on_escape_started)
		if _round_manager.get_state() == RoundManager.State.REST:
			emerge(_round_manager.get_current_round())
	if _shop_ui != null:
		if not _shop_ui.shop_opened.is_connected(on_shop_opened):
			_shop_ui.shop_opened.connect(on_shop_opened)
		if not _shop_ui.shop_closed.is_connected(on_shop_closed):
			_shop_ui.shop_closed.connect(on_shop_closed)


func _resolve_refs() -> void:
	if _player == null or not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group("player") as Player
	if _shop_ui == null or not is_instance_valid(_shop_ui):
		_shop_ui = get_tree().get_first_node_in_group("shop_ui") as ShopUI
	if _round_manager == null or not is_instance_valid(_round_manager):
		_round_manager = get_tree().get_first_node_in_group("round_manager") as RoundManager
	if _weapon_manager == null or not is_instance_valid(_weapon_manager):
		_weapon_manager = get_tree().get_first_node_in_group("weapon_manager") as WeaponManager


func _is_shop_open() -> bool:
	_resolve_refs()
	return _shop_ui != null and _shop_ui.is_open()


func _apply_psx_blue_style() -> void:
	PsxStyle.apply(_model_root, MERCHANT_TEXTURE)
	var tinted_material: ShaderMaterial = null
	for node in _model_root.find_children("*", "MeshInstance3D", true, false):
		var mi := node as MeshInstance3D
		if mi == null or mi.mesh == null:
			continue
		for surface: int in mi.mesh.get_surface_count():
			var mat := mi.get_active_material(surface) as ShaderMaterial
			if mat == null:
				continue
			if tinted_material == null:
				tinted_material = mat.duplicate() as ShaderMaterial
				tinted_material.set_shader_parameter("albedo_color", merchant_tint)
			mi.set_surface_override_material(surface, tinted_material)


func _setup_idle_animation() -> void:
	_anim_player = _model_root.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if _anim_player == null:
		_has_idle_anim = false
		return
	var anim_name: StringName = &""
	if _anim_player.has_animation(IDLE_ANIM_NAME):
		anim_name = IDLE_ANIM_NAME
	else:
		for candidate: StringName in _anim_player.get_animation_list():
			if String(candidate).to_lower().contains("idle"):
				anim_name = candidate
				break
	if anim_name == &"":
		_has_idle_anim = false
		return
	var anim: Animation = _anim_player.get_animation(anim_name)
	if anim != null:
		anim.loop_mode = Animation.LOOP_LINEAR
	_has_idle_anim = true


func _play_idle_animation() -> void:
	if not _has_idle_anim or _anim_player == null:
		return
	if _anim_player.has_animation(IDLE_ANIM_NAME):
		_anim_player.play(IDLE_ANIM_NAME)
	else:
		for candidate: StringName in _anim_player.get_animation_list():
			if String(candidate).to_lower().contains("idle"):
				_anim_player.play(candidate)
				break


func _stop_idle_animation() -> void:
	if _anim_player != null and _anim_player.is_playing():
		_anim_player.stop()


func _setup_interaction_area() -> void:
	var sphere := _interaction_shape.shape as SphereShape3D
	if sphere != null:
		sphere.radius = maxf(interaction_radius, 0.5)
	if not _interaction_area.body_entered.is_connected(_on_interaction_body_entered):
		_interaction_area.body_entered.connect(_on_interaction_body_entered)
	if not _interaction_area.body_exited.is_connected(_on_interaction_body_exited):
		_interaction_area.body_exited.connect(_on_interaction_body_exited)


func _check_overlapping_player() -> void:
	if not _is_active or not is_inside_tree():
		return
	for body: Node3D in _interaction_area.get_overlapping_bodies():
		if body != null and body.is_in_group("player"):
			_player_in_range = true
			_update_prompt_visibility()
			return


func _on_interaction_body_entered(body: Node3D) -> void:
	if body == null or not body.is_in_group("player"):
		return
	_player_in_range = true
	_update_prompt_visibility()


func _on_interaction_body_exited(body: Node3D) -> void:
	if body == null or not body.is_in_group("player"):
		return
	_player_in_range = false
	_update_prompt_visibility()


func _rotate_toward_player(delta: float) -> void:
	if _player == null or not is_instance_valid(_player):
		_resolve_refs()
		if _player == null:
			return
	var to_player: Vector3 = _player.global_position - _model_pivot.global_position
	to_player.y = 0.0
	var dist_sq: float = to_player.length_squared()
	if dist_sq < 0.01 or dist_sq > LOOK_RANGE_SQ:
		return
	# MaleVillager.fbx mira hacia +Z; limitamos el giro a ±60° detrás del mostrador.
	var desired: float = wrapf(atan2(to_player.x, to_player.z) - global_rotation.y, -PI, PI)
	var target_yaw: float = clampf(desired, -MAX_TURN_RADIANS, MAX_TURN_RADIANS)
	_model_pivot.rotation.y = lerp_angle(
		_model_pivot.rotation.y, target_yaw, clampf(turn_speed * delta, 0.0, 1.0)
	)


func _build_prompt_ui() -> void:
	_prompt_layer = CanvasLayer.new()
	_prompt_layer.name = "MerchantPromptLayer"
	_prompt_layer.layer = 8
	add_child(_prompt_layer)

	var anchor := Control.new()
	anchor.set_anchors_preset(Control.PRESET_FULL_RECT)
	anchor.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_prompt_layer.add_child(anchor)

	var bottom_center := CenterContainer.new()
	bottom_center.name = "MerchantPromptCenter"
	bottom_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bottom_center.anchor_left = 0.0
	bottom_center.anchor_right = 1.0
	bottom_center.anchor_top = 1.0
	bottom_center.anchor_bottom = 1.0
	bottom_center.offset_top = -98.0
	bottom_center.offset_bottom = -68.0
	anchor.add_child(bottom_center)

	_prompt_panel = ShopTheme.make_prompt_ribbon(
		"F",
		PROMPT_TEXT,
		ShopTheme.COLOR_CYAN_BG,
		ShopTheme.COLOR_SPECTRAL_CYAN,
		ShopTheme.COLOR_SPECTRAL_CYAN,
		ShopTheme.COLOR_SPECTRAL_CYAN,
		10
	)
	_prompt_panel.name = "MerchantPromptPanel"
	_prompt_panel.visible = false
	_prompt_action_label = _prompt_panel.find_child("ActionLabel", true, false) as Label
	bottom_center.add_child(_prompt_panel)

	var top_center := CenterContainer.new()
	top_center.name = "SkipRestHintCenter"
	top_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_center.anchor_left = 0.0
	top_center.anchor_right = 1.0
	top_center.anchor_top = 0.0
	top_center.anchor_bottom = 0.0
	top_center.offset_top = 8.0
	top_center.offset_bottom = 34.0
	anchor.add_child(top_center)

	_skip_rest_panel = ShopTheme.make_prompt_ribbon(
		"F",
		SKIP_REST_TEXT,
		ShopTheme.COLOR_CRIMSON_BG,
		ShopTheme.COLOR_GOLD,
		ShopTheme.COLOR_GOLD_BRIGHT,
		ShopTheme.COLOR_GOLD,
		9
	)
	_skip_rest_panel.name = "SkipRestHintPanel"
	_skip_rest_panel.visible = false
	top_center.add_child(_skip_rest_panel)


## Aplica la fuente de la tienda a los avisos del Mercader (comprar arma, saltar descanso).
func set_font(font: Font, size_scale: float = 1.0) -> void:
	if _prompt_layer == null:
		return
	if _prompt_font_theme == null:
		_prompt_font_theme = Theme.new()
	_prompt_font_theme.default_font = font
	ShopTheme.apply_font_to_layer(_prompt_layer, _prompt_font_theme, size_scale)


func _update_prompt_visibility() -> void:
	var shop_open: bool = _is_shop_open()
	if _prompt_panel != null:
		_prompt_panel.visible = _is_active and _player_in_range and not shop_open
	if _skip_rest_panel != null:
		# Junto al Mercante, F abre la tienda; el salto directo se muestra solo fuera de rango.
		_skip_rest_panel.visible = _is_active and not shop_open and not _player_in_range


func _setup_weapon_displays() -> void:
	_display_slots.clear()
	if _weapon_displays == null:
		return
	_weapon_cache_root = Node3D.new()
	_weapon_cache_root.name = "WeaponModelCache"
	_weapon_cache_root.visible = false
	_weapon_displays.add_child(_weapon_cache_root)
	for child: Node in _weapon_displays.get_children():
		if child == _weapon_cache_root or not (child is Node3D):
			continue
		var slot_root := child as Node3D
		var anchor := slot_root.get_node_or_null("ModelAnchor") as Node3D
		var light := slot_root.get_node_or_null("DisplayLight") as OmniLight3D
		if anchor == null:
			continue
		var slot_entry: Dictionary = {
			"root": slot_root,
			"anchor": anchor,
			"light": light,
			"weapon_id": &"",
			"model": null,
			"offer": null,
			"aim_area": _create_aim_area(slot_root),
		}
		_display_slots.append(slot_entry)


## Área invisible sobre el arma flotante para detectar hacia dónde apunta la mira.
func _create_aim_area(slot_root: Node3D) -> Area3D:
	var area := Area3D.new()
	area.name = "AimArea"
	area.collision_layer = 0
	area.collision_mask = 0
	area.monitoring = false
	area.monitorable = true
	var shape := CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = WEAPON_AIM_RADIUS
	shape.shape = sphere
	shape.position.y = WEAPON_ANCHOR_BASE_Y
	area.add_child(shape)
	slot_root.add_child(area)
	return area


func _sync_weapon_displays(offers: Array[Resource]) -> void:
	_hide_all_weapon_displays()
	if not _is_active or not ShopManager.can_offer_weapons() or _display_slots.is_empty():
		return
	var slot_idx: int = 0
	for item: Resource in offers:
		if slot_idx >= _display_slots.size():
			break
		var shop_weapon := item as ShopWeaponData
		if shop_weapon == null or shop_weapon.display_model == null:
			continue
		var model: Node3D = _get_or_create_weapon_display_model(shop_weapon)
		if model == null:
			continue
		var slot: Dictionary = _display_slots[slot_idx]
		var slot_root := slot["root"] as Node3D
		var anchor := slot["anchor"] as Node3D
		var light := slot["light"] as OmniLight3D
		var aim_area := slot["aim_area"] as Area3D
		_attach_display_model(model, anchor)
		anchor.position.y = WEAPON_ANCHOR_BASE_Y
		slot_root.visible = true
		if light != null:
			light.visible = true
			var is_tweening: bool = _tween != null and _tween.is_running()
			light.light_energy = 0.0 if is_tweening else WEAPON_LIGHT_ENERGY
		if aim_area != null:
			aim_area.collision_layer = WEAPON_AIM_LAYER
		slot["weapon_id"] = shop_weapon.id
		slot["model"] = model
		slot["offer"] = shop_weapon
		_displayed_weapons[shop_weapon.id] = slot_idx
		slot_idx += 1


func _hide_weapon_display_by_id(weapon_id: StringName) -> void:
	if not _displayed_weapons.has(weapon_id):
		return
	var slot_idx: int = int(_displayed_weapons[weapon_id])
	_displayed_weapons.erase(weapon_id)
	if slot_idx < 0 or slot_idx >= _display_slots.size():
		return
	_clear_display_slot(_display_slots[slot_idx])


func _hide_all_weapon_displays() -> void:
	_displayed_weapons.clear()
	for slot: Dictionary in _display_slots:
		_clear_display_slot(slot)


func _clear_display_slot(slot: Dictionary) -> void:
	var slot_root := slot["root"] as Node3D
	var light := slot["light"] as OmniLight3D
	var model := slot["model"] as Node3D
	var aim_area := slot["aim_area"] as Area3D
	if model != null and is_instance_valid(model):
		model.visible = false
		if _weapon_cache_root != null and model.get_parent() != _weapon_cache_root:
			_attach_display_model(model, _weapon_cache_root)
	if slot_root != null:
		slot_root.visible = false
	if light != null:
		light.light_energy = 0.0
		light.visible = false
	if aim_area != null:
		aim_area.collision_layer = 0
	slot["weapon_id"] = &""
	slot["model"] = null
	slot["offer"] = null


func _attach_display_model(model: Node3D, target_parent: Node3D) -> void:
	var current_parent: Node = model.get_parent()
	if current_parent != null and current_parent != target_parent:
		current_parent.remove_child(model)
	if model.get_parent() != target_parent:
		target_parent.add_child(model)
	model.position = Vector3.ZERO
	model.visible = target_parent != _weapon_cache_root


func _get_or_create_weapon_display_model(shop_weapon: ShopWeaponData) -> Node3D:
	if _weapon_display_cache.has(shop_weapon.id):
		var cached_raw: Variant = _weapon_display_cache[shop_weapon.id]
		if is_instance_valid(cached_raw):
			return cached_raw as Node3D
		_weapon_display_cache.erase(shop_weapon.id)
	var wrapper := Node3D.new()
	wrapper.name = "Display_%s" % String(shop_weapon.id)
	var instance := shop_weapon.display_model.instantiate() as Node3D
	if instance == null:
		wrapper.queue_free()
		return null
	var bullet := instance.find_child("Bullet", true, false) as Node3D
	if bullet != null:
		bullet.visible = false
	PsxStyle.apply(instance)
	wrapper.add_child(instance)
	var bounds: AABB = _compute_local_aabb(instance)
	if bounds.size.length_squared() > 0.0001:
		var max_axis: float = maxf(bounds.size.x, maxf(bounds.size.y, bounds.size.z))
		var scale_factor: float = WEAPON_DISPLAY_TARGET_SIZE / maxf(max_axis, 0.01)
		instance.scale = Vector3.ONE * scale_factor
		instance.position = -bounds.get_center() * scale_factor
	else:
		instance.scale = Vector3.ONE * 0.65
	wrapper.rotation_degrees = Vector3(0.0, 0.0, 12.0)
	if _weapon_cache_root != null:
		_weapon_cache_root.add_child(wrapper)
	_weapon_display_cache[shop_weapon.id] = wrapper
	return wrapper


func _compute_local_aabb(root: Node3D) -> AABB:
	var result := AABB()
	var has_bounds: bool = false
	var stack: Array[Array] = [[root, Transform3D.IDENTITY]]
	while not stack.is_empty():
		var pair: Array = stack.pop_back()
		var node := pair[0] as Node3D
		var xform: Transform3D = pair[1] as Transform3D
		if not node.visible:
			continue
		if node is MeshInstance3D:
			var mi := node as MeshInstance3D
			if mi.mesh != null:
				var transformed: AABB = xform * mi.get_aabb()
				if not has_bounds:
					result = transformed
					has_bounds = true
				else:
					result = result.merge(transformed)
		for child: Node in node.get_children():
			if child is Node3D:
				var child_3d := child as Node3D
				stack.append([child_3d, xform * child_3d.transform])
	return result


func _animate_weapon_displays(delta: float) -> void:
	if _displayed_weapons.is_empty():
		return
	_display_anim_time += delta
	for i: int in _display_slots.size():
		var slot: Dictionary = _display_slots[i]
		var slot_root := slot["root"] as Node3D
		if slot_root == null or not slot_root.visible:
			continue
		var anchor := slot["anchor"] as Node3D
		if anchor == null:
			continue
		anchor.rotation.y = _display_anim_time * WEAPON_SPIN_SPEED + float(i) * 1.1
		anchor.position.y = (
			WEAPON_ANCHOR_BASE_Y
			+ sin(_display_anim_time * WEAPON_BOB_SPEED + float(i)) * WEAPON_BOB_AMPLITUDE
		)


func _kill_tween() -> void:
	if _tween != null and _tween.is_running():
		_tween.kill()
	_tween = null


func _play_merchant_voice(pool: Array[AudioStream], category: StringName) -> void:
	if _spoken_this_rest.has(category):
		return
	if AudioManager.is_voice_playing():
		return
	var count: int = pool.size()
	if count == 0:
		return
	var idx: int = randi() % count
	var last_idx: int = int(_last_voice_idx.get(category, -1))
	if count > 1 and idx == last_idx:
		idx = (idx + 1 + (randi() % (count - 1))) % count
	_last_voice_idx[category] = idx
	_spoken_this_rest[category] = true
	AudioManager.play_voice(pool[idx])
