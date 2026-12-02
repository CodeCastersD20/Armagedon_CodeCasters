class_name MerchantNPC
extends Node3D
## Puesto elevador del Mercante Anónimo: sella el hoyo central en ronda y sube en descanso (#81).

const MERCHANT_TEXTURE: Texture2D = preload(
	"res://assets/models/merchant/MaleVillagerTexture.png"
)
const IDLE_ANIM_NAME: StringName = &"Armature|Idle"
const PROMPT_TEXT: String = "[E] Hablar con el Mercante Anónimo"
const LIGHT_ENERGY_ACTIVE: float = 3.0
const LOOK_RANGE_SQ: float = 256.0
const MAX_TURN_RADIANS: float = 1.05
const ROOF_TOP_LOCAL_Y: float = 3.2
const EJECT_MARGIN: float = 0.65
const EJECT_SPEED: float = 14.0
const FALLBACK_BOB_AMPLITUDE: float = 0.04
const FALLBACK_BOB_SPEED: float = 2.2

@export var merchant_tint: Color = Color(0.42, 0.72, 1.0, 1.0)
@export var raised_y: float = 0.0
@export var lowered_y: float = -3.2
@export var transition_seconds: float = 1.5
@export var hole_radius: float = 5.0
@export var interaction_radius: float = 4.2
@export var turn_speed: float = 5.0

var _is_active: bool = false
var _is_retreating: bool = false
var _player_in_range: bool = false
var _rolled_this_rest: bool = false
var _has_idle_anim: bool = false
var _fallback_bob_time: float = 0.0
var _model_base_y: float = 0.0

var _tween: Tween
var _anim_player: AnimationPlayer
var _player: Player
var _shop_ui: ShopUI
var _round_manager: RoundManager
var _prompt_layer: CanvasLayer
var _prompt_panel: PanelContainer
var _prompt_label: Label

@onready var _elevator_root: AnimatableBody3D = $PlataformaMercader
@onready var _model_pivot: Node3D = $PlataformaMercader/ModelPivot
@onready var _model_root: Node3D = $PlataformaMercader/ModelPivot/MaleVillager
@onready var _mystic_light: OmniLight3D = $PlataformaMercader/MysticLight
@onready var _interaction_area: Area3D = $InteractionArea
@onready var _interaction_shape: CollisionShape3D = $InteractionArea/InteractionShape


func _ready() -> void:
	add_to_group("merchant_npc")
	_model_base_y = _model_root.position.y
	_apply_psx_blue_style()
	_setup_idle_animation()
	_setup_interaction_area()
	_build_prompt_ui()
	_set_lowered_immediate()
	if not ShopManager.shop_state_reset.is_connected(_on_shop_state_reset):
		ShopManager.shop_state_reset.connect(_on_shop_state_reset)
	_bind_scene_refs.call_deferred()


func _exit_tree() -> void:
	_kill_tween()
	if ShopManager.shop_state_reset.is_connected(_on_shop_state_reset):
		ShopManager.shop_state_reset.disconnect(_on_shop_state_reset)
	if is_instance_valid(_round_manager):
		if _round_manager.rest_started.is_connected(emerge):
			_round_manager.rest_started.disconnect(emerge)
		if _round_manager.rest_ended.is_connected(retreat):
			_round_manager.rest_ended.disconnect(retreat)
		if _round_manager.round_started.is_connected(retreat):
			_round_manager.round_started.disconnect(retreat)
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
	_rotate_toward_player(delta)


func _unhandled_input(event: InputEvent) -> void:
	if not _is_active or not _player_in_range:
		return
	if not (event is InputEventKey):
		return
	var key_event := event as InputEventKey
	if not key_event.pressed or key_event.echo or key_event.keycode != KEY_E:
		return
	if get_tree().paused or _is_shop_open():
		return
	_resolve_refs()
	if _shop_ui == null:
		return
	var roll_new: bool = not _rolled_this_rest
	_rolled_this_rest = true
	_shop_ui.open_shop(roll_new)
	_update_prompt_visibility()
	get_viewport().set_input_as_handled()


## Sube el puesto elevador hasta raised_y al iniciar el descanso de 40 s.
func emerge(_round_number: int = 0) -> void:
	_kill_tween()
	_is_retreating = false
	_is_active = true
	_rolled_this_rest = false
	_model_pivot.visible = true
	_interaction_area.set_deferred("monitoring", true)
	_mystic_light.visible = true
	_play_idle_animation()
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
	_check_overlapping_player.call_deferred()


## Baja el puesto hasta lowered_y para sellar el hoyo al ras del suelo (Y = 0).
func retreat(_arg1: Variant = null, _arg2: Variant = null) -> void:
	_is_active = false
	_player_in_range = false
	_rolled_this_rest = false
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
	_tween.finished.connect(_on_retreat_finished, CONNECT_ONE_SHOT)


func on_shop_opened() -> void:
	_update_prompt_visibility()


func on_shop_closed() -> void:
	_update_prompt_visibility()


func is_active() -> bool:
	return _is_active


func _on_retreat_finished() -> void:
	if not _is_active:
		_push_player_out_of_shaft(0.0, true)
		_set_lowered_immediate()


func _on_shop_state_reset() -> void:
	retreat()


func _set_lowered_immediate() -> void:
	_is_active = false
	_is_retreating = false
	_player_in_range = false
	_elevator_root.position.y = lowered_y
	_model_pivot.visible = false
	_model_pivot.rotation.y = 0.0
	_interaction_area.set_deferred("monitoring", false)
	_mystic_light.light_energy = 0.0
	_mystic_light.visible = false
	_stop_idle_animation()
	_update_prompt_visibility()
	set_process(false)


## Evita que Zahariel quede atrapado dentro del puesto o bajo la tapa al descender.
func _push_player_out_of_shaft(delta: float, immediate_snap: bool) -> void:
	_resolve_refs()
	if _player == null or not is_instance_valid(_player):
		return
	var safe_radius: float = hole_radius + EJECT_MARGIN
	var offset: Vector3 = _player.global_position - global_position
	var horiz := Vector3(offset.x, 0.0, offset.z)
	var dist: float = horiz.length()
	if dist >= safe_radius:
		return
	var roof_world_y: float = _elevator_root.global_position.y + ROOF_TOP_LOCAL_Y
	if _player.global_position.y >= roof_world_y - 0.15:
		return
	var dir: Vector3 = horiz / dist if dist > 0.01 else Vector3.BACK
	if immediate_snap or _player.global_position.y < global_position.y - 0.15:
		_player.global_position = Vector3(
			global_position.x + dir.x * safe_radius,
			maxf(_player.global_position.y, global_position.y + 0.05),
			global_position.z + dir.z * safe_radius
		)
		_player.velocity.y = maxf(_player.velocity.y, 0.0)
	else:
		var step: float = minf(EJECT_SPEED * maxf(delta, 0.016), safe_radius - dist)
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
	var kiosk_meshes: Array[String] = [
		"PlatformMesh",
		"PillarFL",
		"PillarFR",
		"PillarBL",
		"PillarBR",
		"CounterMesh",
		"CounterTopMesh",
		"BackWallMesh",
		"RoofLidMesh",
	]
	for mesh_name: String in kiosk_meshes:
		var mi := _elevator_root.get_node_or_null(mesh_name) as MeshInstance3D
		if mi != null:
			PsxStyle.apply(mi)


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

	_prompt_panel = PanelContainer.new()
	_prompt_panel.name = "MerchantPromptPanel"
	_prompt_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_prompt_panel.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_prompt_panel.offset_left = -135.0
	_prompt_panel.offset_right = 135.0
	_prompt_panel.offset_top = -78.0
	_prompt_panel.offset_bottom = -54.0
	_prompt_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_prompt_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN

	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.04, 0.08, 0.16, 0.88)
	style.border_color = Color(0.35, 0.72, 1.0, 0.95)
	style.set_border_width_all(1)
	style.set_corner_radius_all(3)
	style.content_margin_left = 10.0
	style.content_margin_right = 10.0
	style.content_margin_top = 3.0
	style.content_margin_bottom = 3.0
	_prompt_panel.add_theme_stylebox_override("panel", style)
	_prompt_panel.visible = false
	anchor.add_child(_prompt_panel)

	_prompt_label = Label.new()
	_prompt_label.text = PROMPT_TEXT
	_prompt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prompt_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_prompt_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_prompt_label.add_theme_font_size_override("font_size", 10)
	_prompt_label.add_theme_color_override("font_color", Color(0.76, 0.92, 1.0, 1.0))
	_prompt_panel.add_child(_prompt_label)


func _update_prompt_visibility() -> void:
	if _prompt_panel == null:
		return
	_prompt_panel.visible = _is_active and _player_in_range and not _is_shop_open()


func _kill_tween() -> void:
	if _tween != null and _tween.is_running():
		_tween.kill()
	_tween = null
