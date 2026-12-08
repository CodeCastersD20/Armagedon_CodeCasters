class_name FaithPowerManager
extends Node
## Gestiona los Poderes de Fe desbloqueados en la tienda, slots 1-3, cooldowns, efectos y VFX (#80).

signal slots_updated(slots: Array[Dictionary])
signal cooldown_updated(slot_index: int, remaining: float, duration: float, active_remaining: float)
signal power_activated(slot_index: int, power: FaithPowerData, level: int)

const SLOT_COUNT: int = 3
const SLOT_ACTIONS: Array[StringName] = [&"faith_power_1", &"faith_power_2", &"faith_power_3"]
const ID_BOLA_DE_FUEGO: StringName = &"bola_de_fuego"
const ID_CURACION_PASIVA: StringName = &"curacion_pasiva"
const ID_DANO_EXTRA_ARMA: StringName = &"dano_extra_arma"
const BUFF_VIGNETTE_SHADER: Shader = preload("res://assets/shaders/faith_buff_vignette.gdshader")

const FIREBALL_SPEED: float = 28.0
const FIREBALL_LIFETIME: float = 3.0
const FIREBALL_RADIUS: float = 0.28
const FIREBALL_SPAWN_OFFSET: float = 0.85
const FIREBALL_INITIAL_POOL: int = 4
const FIREBALL_COLLISION_MASK: int = 7
const FIREBALL_LIGHT_ENERGY: float = 2.4
const FIREBALL_LIGHT_RANGE: float = 5.5

const EXPLOSION_INITIAL_POOL: int = 4
const EXPLOSION_SPHERE_DURATION: float = 0.26
const EXPLOSION_LIGHT_DURATION: float = 0.22
const EXPLOSION_TOTAL_DURATION: float = 0.42
const EXPLOSION_START_SCALE: float = 0.35
const EXPLOSION_END_SCALE: float = 2.2
const EXPLOSION_LIGHT_ENERGY: float = 5.0
const EXPLOSION_LIGHT_RANGE: float = 7.5

const DEFAULT_HEAL_DURATION: float = 5.0
const DEFAULT_DAMAGE_BUFF_DURATION: float = 8.0
const HEAL_PULSE_PERIOD: float = 1.0
const BUFF_FADE_OUT_SECONDS: float = 0.45
const FLASH_DECAY_SPEED: float = 3.2
const WEAPON_AURA_BASE_ENERGY: float = 1.8
const WEAPON_AURA_RANGE: float = 2.6

## Recursos compartidos de VFX (creados una sola vez, sin new() por disparo/impacto).
static var _fireball_mesh: SphereMesh
static var _fireball_material: StandardMaterial3D
static var _fireball_shape: SphereShape3D
static var _spark_mesh: BoxMesh
static var _spark_material: StandardMaterial3D
static var _explosion_sphere_mesh: SphereMesh
static var _ember_mesh: BoxMesh
static var _ember_material: StandardMaterial3D
static var _trail_ramp: Gradient
static var _explosion_ramp: Gradient

var _slots: Array[FaithPowerData] = []
var _levels: Array[int] = []
var _cooldowns: Array[float] = []
var _active_timers: Array[float] = []
var _last_cd_tenths: Array[int] = []
var _last_active_tenths: Array[int] = []

var _heal_per_second: float = 0.0
var _heal_time_left: float = 0.0
var _heal_elapsed: float = 0.0
var _heal_slot_index: int = -1

var _damage_buff_amount: float = 0.0
var _damage_buff_time_left: float = 0.0
var _damage_buff_elapsed: float = 0.0
var _damage_buff_slot_index: int = -1
var _efficiency_reduction: float = 0.0

var _flash_intensity: float = 0.0
var _flash_color: Vector3 = Vector3(1.0, 0.8, 0.3)

var _fireball_pool: Array[Area3D] = []
var _active_fireballs: Array[Dictionary] = []
var _explosion_pool: Array[Node3D] = []
var _active_explosions: Array[Dictionary] = []

var _vfx_layer: CanvasLayer
var _vfx_rect: ColorRect
var _vfx_mat: ShaderMaterial
var _weapon_aura_light: OmniLight3D

var _player: Player
var _shop_ui: ShopUI
var _upgrade_applier: UpgradeApplier


func _ready() -> void:
	add_to_group("faith_power_manager")
	_init_slots()
	_init_vfx_pools()
	_init_screen_vfx()
	set_process(false)
	set_physics_process(false)
	if not ShopManager.item_purchased.is_connected(_on_item_purchased):
		ShopManager.item_purchased.connect(_on_item_purchased)
	if not ShopManager.shop_state_reset.is_connected(reset_powers):
		ShopManager.shop_state_reset.connect(reset_powers)
	_bind_gameplay_nodes.call_deferred()


func _exit_tree() -> void:
	if ShopManager.item_purchased.is_connected(_on_item_purchased):
		ShopManager.item_purchased.disconnect(_on_item_purchased)
	if ShopManager.shop_state_reset.is_connected(reset_powers):
		ShopManager.shop_state_reset.disconnect(reset_powers)
	_clear_damage_buff()


func _unhandled_input(event: InputEvent) -> void:
	var slot_index: int = -1
	for i: int in SLOT_ACTIONS.size():
		if event.is_action_pressed(SLOT_ACTIONS[i]):
			slot_index = i
			break
	if slot_index < 0:
		return
	if get_tree().paused or _is_shop_open():
		return
	_resolve_refs()
	if _player == null or not _player.is_physics_processing():
		return
	if _slots[slot_index] == null:
		return
	try_activate_slot(slot_index)
	get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	var any_running: bool = false

	if _heal_time_left > 0.0:
		_heal_time_left = maxf(_heal_time_left - delta, 0.0)
		_heal_elapsed += delta
		if _player != null and is_instance_valid(_player) and _heal_per_second > 0.0:
			_player.heal(_heal_per_second * delta)
		if _heal_slot_index >= 0 and _heal_slot_index < SLOT_COUNT:
			_active_timers[_heal_slot_index] = _heal_time_left
		if _heal_time_left <= 0.0:
			_heal_per_second = 0.0
			_heal_elapsed = 0.0
			_heal_slot_index = -1
		else:
			any_running = true

	if _damage_buff_time_left > 0.0:
		_damage_buff_time_left = maxf(_damage_buff_time_left - delta, 0.0)
		_damage_buff_elapsed += delta
		if _damage_buff_slot_index >= 0 and _damage_buff_slot_index < SLOT_COUNT:
			_active_timers[_damage_buff_slot_index] = _damage_buff_time_left
		if _damage_buff_time_left <= 0.0:
			_clear_damage_buff()
		else:
			any_running = true

	if _flash_intensity > 0.0:
		_flash_intensity = maxf(_flash_intensity - delta * FLASH_DECAY_SPEED, 0.0)
		if _flash_intensity > 0.0:
			any_running = true

	if _step_explosions(delta):
		any_running = true

	_update_buff_vfx()

	for i: int in SLOT_COUNT:
		if _cooldowns[i] > 0.0:
			_cooldowns[i] = maxf(_cooldowns[i] - delta, 0.0)
			if _cooldowns[i] > 0.0:
				any_running = true
		_emit_slot_timer_if_changed(i)

	if not any_running:
		set_process(false)


func _physics_process(delta: float) -> void:
	if _active_fireballs.is_empty():
		set_physics_process(false)
		return
	for i: int in range(_active_fireballs.size() - 1, -1, -1):
		var entry: Dictionary = _active_fireballs[i]
		var area := entry["area"] as Area3D
		if area == null or not is_instance_valid(area):
			_active_fireballs.remove_at(i)
			continue
		var velocity: Vector3 = entry["velocity"]
		area.global_position += velocity * delta
		var age: float = float(entry["age"]) + delta
		entry["age"] = age
		var core := entry["core"] as MeshInstance3D
		if core != null and is_instance_valid(core):
			core.rotate_y(delta * 9.0)
			core.rotate_x(delta * 6.5)
			var pulse_scale: float = 1.0 + sin(age * 24.0) * 0.14
			core.scale = Vector3.ONE * pulse_scale
		var time_left: float = float(entry["time_left"]) - delta
		entry["time_left"] = time_left
		if time_left <= 0.0:
			_recycle_fireball_at(i)
	if _active_fireballs.is_empty():
		set_physics_process(false)


## Intenta activar el poder asignado al slot (0..3). Devuelve true si se ejecutó.
func try_activate_slot(slot_index: int) -> bool:
	if slot_index < 0 or slot_index >= SLOT_COUNT:
		return false
	var power: FaithPowerData = _slots[slot_index]
	var level: int = _levels[slot_index]
	if power == null or level <= 0 or _cooldowns[slot_index] > 0.0:
		return false
	_resolve_refs()
	if _player == null:
		return false
	var scale: float = maxf(1.0 - _efficiency_reduction, 0.25)
	var cost: float = maxf(power.costo_fe * scale, 0.0)
	if not _player.consume_faith(cost):
		return false

	_cooldowns[slot_index] = maxf(power.cooldown * scale, 0.05)
	_execute_power(slot_index, power, level)
	_last_cd_tenths[slot_index] = -1
	_last_active_tenths[slot_index] = -1
	_emit_slot_timer_if_changed(slot_index)
	power_activated.emit(slot_index, power, level)
	set_process(true)
	return true


## Reinicia poderes desbloqueados, cooldowns, buffs activos, proyectiles, VFX y Fe del jugador.
func reset_powers() -> void:
	_efficiency_reduction = 0.0
	_clear_damage_buff()
	_heal_per_second = 0.0
	_heal_time_left = 0.0
	_heal_elapsed = 0.0
	_heal_slot_index = -1
	_flash_intensity = 0.0
	for i: int in range(_active_fireballs.size() - 1, -1, -1):
		_recycle_fireball_at(i)
	for i: int in range(_active_explosions.size() - 1, -1, -1):
		_recycle_explosion_at(i)
	_update_buff_vfx()
	for i: int in SLOT_COUNT:
		_slots[i] = null
		_levels[i] = 0
		_cooldowns[i] = 0.0
		_active_timers[i] = 0.0
		_last_cd_tenths[i] = 0
		_last_active_tenths[i] = 0
	set_process(false)
	set_physics_process(false)
	_resolve_refs()
	if _player != null:
		_player.reset_faith()
	slots_updated.emit(get_slots_snapshot())


## Registra o actualiza un poder de Fe a `level` sin pasar por la tienda (menú de depuración).
func set_power_level(power: FaithPowerData, level: int) -> void:
	if power == null or level <= 0:
		return
	_register_power(power, level)


func set_efficiency_reduction(reduction: float) -> void:
	_efficiency_reduction = maxf(reduction, 0.0)


func _effective_cooldown(power: FaithPowerData) -> float:
	if power == null:
		return 0.0
	var scale: float = maxf(1.0 - _efficiency_reduction, 0.25)
	return maxf(power.cooldown * scale, 0.05)


## Devuelve el estado actual de los 3 slots para inicializar el HUD.
func get_slots_snapshot() -> Array[Dictionary]:
	var snapshot: Array[Dictionary] = []
	for i: int in SLOT_COUNT:
		var power: FaithPowerData = _slots[i]
		(
			snapshot
			. append(
				{
					"slot_index": i,
					"power": power,
					"level": _levels[i],
					"cooldown": _cooldowns[i],
					"cooldown_max": _effective_cooldown(power),
					"active_remaining": _active_timers[i],
				}
			)
		)
	return snapshot


func _init_slots() -> void:
	_slots.resize(SLOT_COUNT)
	_levels.resize(SLOT_COUNT)
	_cooldowns.resize(SLOT_COUNT)
	_active_timers.resize(SLOT_COUNT)
	_last_cd_tenths.resize(SLOT_COUNT)
	_last_active_tenths.resize(SLOT_COUNT)
	for i: int in SLOT_COUNT:
		_slots[i] = null
		_levels[i] = 0
		_cooldowns[i] = 0.0
		_active_timers[i] = 0.0
		_last_cd_tenths[i] = 0
		_last_active_tenths[i] = 0


func _bind_gameplay_nodes() -> void:
	_resolve_refs()
	_sync_existing_purchases()
	slots_updated.emit(get_slots_snapshot())
	_prewarm_screen_vfx()


func _resolve_refs() -> void:
	if _player == null or not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group("player") as Player
	if _shop_ui == null or not is_instance_valid(_shop_ui):
		_shop_ui = get_tree().get_first_node_in_group("shop_ui") as ShopUI
	if _upgrade_applier == null or not is_instance_valid(_upgrade_applier):
		_upgrade_applier = get_tree().get_first_node_in_group("upgrade_applier") as UpgradeApplier


func _is_shop_open() -> bool:
	if _shop_ui == null or not is_instance_valid(_shop_ui):
		_shop_ui = get_tree().get_first_node_in_group("shop_ui") as ShopUI
	return _shop_ui != null and _shop_ui.is_open()


func _sync_existing_purchases() -> void:
	if ShopManager.purchased_levels.is_empty():
		return
	for item: Resource in ShopManager.random_pool:
		var power := item as FaithPowerData
		if power == null:
			continue
		var level: int = ShopManager.get_item_level(power)
		if level > 0:
			_register_power(power, level)


func _on_item_purchased(item: Resource, new_level: int, _weapon_slot: int = -1) -> void:
	var power := item as FaithPowerData
	if power == null:
		return
	_register_power(power, new_level)


func _register_power(power: FaithPowerData, new_level: int) -> void:
	var max_lvl: int = maxi(power.nivel_maximo, 1)
	var clamped_level: int = clampi(new_level, 1, max_lvl)
	var existing_slot: int = _find_slot_by_id(power.id)
	if existing_slot >= 0:
		_slots[existing_slot] = power
		_levels[existing_slot] = clamped_level
		slots_updated.emit(get_slots_snapshot())
		return
	var free_slot: int = _find_first_free_slot()
	if free_slot < 0:
		push_warning("FaithPowerManager: no hay slots libres para %s" % power.nombre)
		return
	_slots[free_slot] = power
	_levels[free_slot] = clamped_level
	_cooldowns[free_slot] = 0.0
	_active_timers[free_slot] = 0.0
	_last_cd_tenths[free_slot] = 0
	_last_active_tenths[free_slot] = 0
	slots_updated.emit(get_slots_snapshot())


func _find_slot_by_id(power_id: StringName) -> int:
	for i: int in SLOT_COUNT:
		if _slots[i] != null and _slots[i].id == power_id:
			return i
	return -1


func _find_first_free_slot() -> int:
	for i: int in SLOT_COUNT:
		if _slots[i] == null:
			return i
	return -1


func _execute_power(slot_index: int, power: FaithPowerData, level: int) -> void:
	var power_value: float = maxf(power.valor_por_nivel, 0.0) * float(level)
	match power.id:
		ID_BOLA_DE_FUEGO:
			_cast_fireball(power_value)
		ID_CURACION_PASIVA:
			var duration: float = power.duracion if power.duracion > 0.0 else DEFAULT_HEAL_DURATION
			_heal_per_second = power_value
			_heal_time_left = duration
			_heal_elapsed = 0.0
			_heal_slot_index = slot_index
			_active_timers[slot_index] = duration
			_trigger_screen_flash(Vector3(0.35, 1.0, 0.56), 0.85)
		ID_DANO_EXTRA_ARMA:
			var duration: float = (
				power.duracion if power.duracion > 0.0 else DEFAULT_DAMAGE_BUFF_DURATION
			)
			_damage_buff_amount = power_value
			_damage_buff_time_left = duration
			_damage_buff_elapsed = 0.0
			_damage_buff_slot_index = slot_index
			_active_timers[slot_index] = duration
			_apply_damage_buff(_damage_buff_amount)
			_trigger_screen_flash(Vector3(1.0, 0.62, 0.18), 0.90)


func _apply_damage_buff(bonus: float) -> void:
	_resolve_refs()
	if _upgrade_applier != null:
		_upgrade_applier.set_temporary_damage_bonus(bonus)


func _clear_damage_buff() -> void:
	if _damage_buff_slot_index >= 0 and _damage_buff_slot_index < SLOT_COUNT:
		_active_timers[_damage_buff_slot_index] = 0.0
	var had_bonus: bool = _damage_buff_amount > 0.0
	_damage_buff_amount = 0.0
	_damage_buff_time_left = 0.0
	_damage_buff_elapsed = 0.0
	_damage_buff_slot_index = -1
	if had_bonus:
		_apply_damage_buff(0.0)


func _emit_slot_timer_if_changed(slot_index: int) -> void:
	var cd: float = _cooldowns[slot_index]
	var active: float = _active_timers[slot_index]
	var cd_tenths: int = int(ceil(cd * 10.0)) if cd > 0.0 else 0
	var active_tenths: int = int(ceil(active * 10.0)) if active > 0.0 else 0
	if (
		cd_tenths == _last_cd_tenths[slot_index]
		and active_tenths == _last_active_tenths[slot_index]
	):
		return
	_last_cd_tenths[slot_index] = cd_tenths
	_last_active_tenths[slot_index] = active_tenths
	var power: FaithPowerData = _slots[slot_index]
	var max_cd: float = _effective_cooldown(power)
	cooldown_updated.emit(slot_index, cd, max_cd, active)


func _init_screen_vfx() -> void:
	_vfx_layer = CanvasLayer.new()
	_vfx_layer.name = "FaithVfxLayer"
	_vfx_layer.layer = -116
	add_child(_vfx_layer)

	_vfx_mat = ShaderMaterial.new()
	_vfx_mat.shader = BUFF_VIGNETTE_SHADER

	_vfx_rect = ColorRect.new()
	_vfx_rect.name = "FaithBuffVignette"
	_vfx_rect.material = _vfx_mat
	_vfx_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_vfx_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_vfx_rect.visible = false
	_vfx_layer.add_child(_vfx_rect)

	_weapon_aura_light = OmniLight3D.new()
	_weapon_aura_light.name = "FaithWeaponAuraLight"
	_weapon_aura_light.top_level = true
	_weapon_aura_light.light_color = Color(1.0, 0.62, 0.20, 1.0)
	_weapon_aura_light.light_energy = 0.0
	_weapon_aura_light.omni_range = WEAPON_AURA_RANGE
	_weapon_aura_light.shadow_enabled = false
	_weapon_aura_light.visible = false
	add_child(_weapon_aura_light)


func _prewarm_screen_vfx() -> void:
	if _vfx_rect == null or _vfx_mat == null or not is_inside_tree():
		return
	_vfx_mat.set_shader_parameter("heal_intensity", 0.0)
	_vfx_mat.set_shader_parameter("damage_intensity", 0.0)
	_vfx_mat.set_shader_parameter("flash_intensity", 0.0)
	_vfx_rect.visible = true
	await get_tree().process_frame
	if is_instance_valid(_vfx_rect) and _heal_time_left <= 0.0 and _damage_buff_time_left <= 0.0:
		if _flash_intensity <= 0.0:
			_vfx_rect.visible = false


func _trigger_screen_flash(color: Vector3, strength: float) -> void:
	_flash_color = color
	_flash_intensity = clampf(strength, 0.0, 1.0)
	_update_buff_vfx()


func _update_buff_vfx() -> void:
	if _vfx_mat == null or _vfx_rect == null:
		return
	var heal_val: float = 0.0
	if _heal_time_left > 0.0:
		var fade: float = clampf(_heal_time_left / BUFF_FADE_OUT_SECONDS, 0.0, 1.0)
		var tick_phase: float = fmod(_heal_elapsed, HEAL_PULSE_PERIOD) / HEAL_PULSE_PERIOD
		var tick_pulse: float = exp(-tick_phase * 4.0)
		heal_val = (0.30 + 0.42 * tick_pulse) * fade

	var dmg_val: float = 0.0
	if _damage_buff_time_left > 0.0:
		var fade: float = clampf(_damage_buff_time_left / BUFF_FADE_OUT_SECONDS, 0.0, 1.0)
		var breath: float = 0.5 + 0.5 * sin(_damage_buff_elapsed * 6.0)
		dmg_val = (0.42 + 0.24 * breath) * fade

	var any_screen: bool = heal_val > 0.001 or dmg_val > 0.001 or _flash_intensity > 0.001
	_vfx_rect.visible = any_screen
	if any_screen:
		_vfx_mat.set_shader_parameter("heal_intensity", heal_val)
		_vfx_mat.set_shader_parameter("damage_intensity", dmg_val)
		_vfx_mat.set_shader_parameter("flash_intensity", _flash_intensity)
		_vfx_mat.set_shader_parameter("flash_color", _flash_color)

	if _weapon_aura_light != null and is_instance_valid(_weapon_aura_light):
		if dmg_val > 0.001:
			var camera: Camera3D = get_viewport().get_camera_3d()
			if camera != null:
				var forward: Vector3 = -camera.global_basis.z
				var right: Vector3 = camera.global_basis.x
				var up: Vector3 = camera.global_basis.y
				_weapon_aura_light.global_position = (
					camera.global_position + forward * 0.48 + right * 0.22 - up * 0.18
				)
				_weapon_aura_light.light_energy = WEAPON_AURA_BASE_ENERGY * (0.75 + dmg_val)
				_weapon_aura_light.visible = true
			else:
				_weapon_aura_light.visible = false
		elif _weapon_aura_light.visible:
			_weapon_aura_light.light_energy = 0.0
			_weapon_aura_light.visible = false


func _init_vfx_pools() -> void:
	_ensure_shared_vfx_resources()
	for _i: int in FIREBALL_INITIAL_POOL:
		_fireball_pool.append(_create_fireball_node())
	for _j: int in EXPLOSION_INITIAL_POOL:
		_explosion_pool.append(_create_explosion_node())


static func _ensure_shared_vfx_resources() -> void:
	if _fireball_mesh == null:
		_fireball_mesh = SphereMesh.new()
		_fireball_mesh.radius = FIREBALL_RADIUS
		_fireball_mesh.height = FIREBALL_RADIUS * 2.0
		_fireball_mesh.radial_segments = 8
		_fireball_mesh.rings = 5
	if _fireball_material == null:
		_fireball_material = StandardMaterial3D.new()
		_fireball_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_fireball_material.albedo_color = Color(1.0, 0.38, 0.06, 1.0)
		_fireball_material.emission_enabled = true
		_fireball_material.emission = Color(1.0, 0.45, 0.08, 1.0)
		_fireball_material.emission_energy_multiplier = 2.2
	if _fireball_shape == null:
		_fireball_shape = SphereShape3D.new()
		_fireball_shape.radius = FIREBALL_RADIUS
	if _spark_mesh == null:
		_spark_mesh = BoxMesh.new()
		_spark_mesh.size = Vector3.ONE * 0.08
	if _spark_material == null:
		_spark_material = StandardMaterial3D.new()
		_spark_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_spark_material.vertex_color_use_as_albedo = true
		_spark_material.albedo_color = Color(1.0, 0.85, 0.4, 1.0)
	if _explosion_sphere_mesh == null:
		_explosion_sphere_mesh = SphereMesh.new()
		_explosion_sphere_mesh.radius = 0.55
		_explosion_sphere_mesh.height = 1.1
		_explosion_sphere_mesh.radial_segments = 10
		_explosion_sphere_mesh.rings = 6
	if _ember_mesh == null:
		_ember_mesh = BoxMesh.new()
		_ember_mesh.size = Vector3.ONE * 0.11
	if _ember_material == null:
		_ember_material = StandardMaterial3D.new()
		_ember_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_ember_material.vertex_color_use_as_albedo = true
		_ember_material.albedo_color = Color(1.0, 0.9, 0.5, 1.0)
	if _trail_ramp == null:
		_trail_ramp = Gradient.new()
		_trail_ramp.offsets = PackedFloat32Array([0.0, 0.5, 1.0])
		_trail_ramp.colors = PackedColorArray(
			[
				Color(1.0, 0.92, 0.32, 1.0),
				Color(1.0, 0.44, 0.08, 0.9),
				Color(0.65, 0.10, 0.02, 0.0),
			]
		)
	if _explosion_ramp == null:
		_explosion_ramp = Gradient.new()
		_explosion_ramp.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
		_explosion_ramp.colors = PackedColorArray(
			[
				Color(1.0, 0.96, 0.55, 1.0),
				Color(1.0, 0.42, 0.06, 0.95),
				Color(0.35, 0.04, 0.02, 0.0),
			]
		)


func _create_fireball_node() -> Area3D:
	_ensure_shared_vfx_resources()
	var area := Area3D.new()
	area.top_level = true
	area.collision_layer = 0
	area.collision_mask = FIREBALL_COLLISION_MASK
	area.monitoring = false
	area.monitorable = false
	area.visible = false

	var core := MeshInstance3D.new()
	core.name = "CoreMesh"
	core.mesh = _fireball_mesh
	core.material_override = _fireball_material
	area.add_child(core)

	var col := CollisionShape3D.new()
	col.shape = _fireball_shape
	area.add_child(col)

	var light := OmniLight3D.new()
	light.name = "FireLight"
	light.light_color = Color(1.0, 0.50, 0.14, 1.0)
	light.light_energy = FIREBALL_LIGHT_ENERGY
	light.omni_range = FIREBALL_LIGHT_RANGE
	light.shadow_enabled = false
	light.visible = false
	area.add_child(light)

	var trail := CPUParticles3D.new()
	trail.name = "SparkTrail"
	trail.mesh = _spark_mesh
	trail.material_override = _spark_material
	trail.amount = 14
	trail.lifetime = 0.24
	trail.local_coords = false
	trail.emitting = false
	trail.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	trail.emission_sphere_radius = 0.14
	trail.direction = Vector3.UP
	trail.spread = 180.0
	trail.gravity = Vector3(0.0, 1.8, 0.0)
	trail.initial_velocity_min = 0.6
	trail.initial_velocity_max = 2.0
	trail.scale_amount_min = 0.6
	trail.scale_amount_max = 1.25
	trail.color_ramp = _trail_ramp
	area.add_child(trail)

	area.body_entered.connect(_on_fireball_body_entered.bind(area))
	add_child(area)
	return area


func _create_explosion_node() -> Node3D:
	_ensure_shared_vfx_resources()
	var root := Node3D.new()
	root.top_level = true
	root.visible = false

	var blast_mat := StandardMaterial3D.new()
	blast_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	blast_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	blast_mat.albedo_color = Color(1.0, 0.58, 0.14, 0.95)
	blast_mat.emission_enabled = true
	blast_mat.emission = Color(1.0, 0.45, 0.08, 1.0)
	blast_mat.emission_energy_multiplier = 2.5

	var sphere := MeshInstance3D.new()
	sphere.name = "BlastSphere"
	sphere.mesh = _explosion_sphere_mesh
	sphere.material_override = blast_mat
	root.add_child(sphere)

	var embers := CPUParticles3D.new()
	embers.name = "EmberBurst"
	embers.mesh = _ember_mesh
	embers.material_override = _ember_material
	embers.amount = 16
	embers.lifetime = 0.35
	embers.one_shot = true
	embers.explosiveness = 0.92
	embers.emitting = false
	embers.direction = Vector3.UP
	embers.spread = 180.0
	embers.gravity = Vector3(0.0, -7.5, 0.0)
	embers.initial_velocity_min = 3.5
	embers.initial_velocity_max = 8.0
	embers.scale_amount_min = 0.7
	embers.scale_amount_max = 1.4
	embers.color_ramp = _explosion_ramp
	root.add_child(embers)

	var flash_light := OmniLight3D.new()
	flash_light.name = "FlashLight"
	flash_light.light_color = Color(1.0, 0.56, 0.16, 1.0)
	flash_light.light_energy = 0.0
	flash_light.omni_range = EXPLOSION_LIGHT_RANGE
	flash_light.shadow_enabled = false
	flash_light.visible = false
	root.add_child(flash_light)

	add_child(root)
	return root


func _take_fireball_from_pool() -> Area3D:
	while not _fireball_pool.is_empty():
		var raw: Variant = _fireball_pool.pop_back()
		if is_instance_valid(raw):
			var candidate := raw as Area3D
			if candidate != null and candidate.is_inside_tree():
				return candidate
	return _create_fireball_node()


func _take_explosion_from_pool() -> Node3D:
	while not _explosion_pool.is_empty():
		var raw: Variant = _explosion_pool.pop_back()
		if is_instance_valid(raw):
			var candidate := raw as Node3D
			if candidate != null and candidate.is_inside_tree():
				return candidate
	return _create_explosion_node()


func _cast_fireball(damage: float) -> void:
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera == null:
		return
	var direction: Vector3 = -camera.global_basis.z.normalized()
	var spawn_pos: Vector3 = camera.global_position + direction * FIREBALL_SPAWN_OFFSET
	var area: Area3D = _take_fireball_from_pool()
	var core := area.get_node_or_null("CoreMesh") as MeshInstance3D
	var light := area.get_node_or_null("FireLight") as OmniLight3D
	var trail := area.get_node_or_null("SparkTrail") as CPUParticles3D
	area.global_position = spawn_pos
	area.visible = true
	area.monitoring = true
	if core != null:
		core.scale = Vector3.ONE
	if light != null:
		light.visible = true
	if trail != null:
		trail.restart()
		trail.emitting = true
	(
		_active_fireballs
		. append(
			{
				"area": area,
				"core": core,
				"light": light,
				"trail": trail,
				"velocity": direction * FIREBALL_SPEED,
				"damage": maxf(damage, 0.0),
				"time_left": FIREBALL_LIFETIME,
				"age": 0.0,
			}
		)
	)
	set_physics_process(true)


func _spawn_explosion(pos: Vector3) -> void:
	var root: Node3D = _take_explosion_from_pool()
	var sphere := root.get_node_or_null("BlastSphere") as MeshInstance3D
	var embers := root.get_node_or_null("EmberBurst") as CPUParticles3D
	var flash_light := root.get_node_or_null("FlashLight") as OmniLight3D
	var blast_mat: StandardMaterial3D = (
		sphere.material_override as StandardMaterial3D if sphere != null else null
	)
	root.global_position = pos
	root.visible = true
	if sphere != null:
		sphere.visible = true
		sphere.scale = Vector3.ONE * EXPLOSION_START_SCALE
	if blast_mat != null:
		blast_mat.albedo_color = Color(1.0, 0.58, 0.14, 0.95)
	if embers != null:
		embers.restart()
		embers.emitting = true
	if flash_light != null:
		flash_light.light_energy = EXPLOSION_LIGHT_ENERGY
		flash_light.visible = true
	(
		_active_explosions
		. append(
			{
				"root": root,
				"sphere": sphere,
				"mat": blast_mat,
				"embers": embers,
				"light": flash_light,
				"elapsed": 0.0,
			}
		)
	)
	set_process(true)


func _step_explosions(delta: float) -> bool:
	if _active_explosions.is_empty():
		return false
	for i: int in range(_active_explosions.size() - 1, -1, -1):
		var entry: Dictionary = _active_explosions[i]
		var elapsed: float = float(entry["elapsed"]) + delta
		entry["elapsed"] = elapsed
		var sphere := entry["sphere"] as MeshInstance3D
		var blast_mat := entry["mat"] as StandardMaterial3D
		var flash_light := entry["light"] as OmniLight3D

		if sphere != null and is_instance_valid(sphere):
			var st: float = clampf(elapsed / EXPLOSION_SPHERE_DURATION, 0.0, 1.0)
			if st >= 1.0:
				sphere.visible = false
			else:
				var eased: float = 1.0 - pow(1.0 - st, 2.0)
				var blast_scale: float = lerpf(EXPLOSION_START_SCALE, EXPLOSION_END_SCALE, eased)
				sphere.scale = Vector3.ONE * blast_scale
				if blast_mat != null:
					blast_mat.albedo_color = Color(
						1.0, lerpf(0.62, 0.18, st), lerpf(0.18, 0.02, st), (1.0 - st) * 0.95
					)

		if flash_light != null and is_instance_valid(flash_light):
			var lt: float = clampf(elapsed / EXPLOSION_LIGHT_DURATION, 0.0, 1.0)
			if lt >= 1.0:
				flash_light.light_energy = 0.0
				flash_light.visible = false
			else:
				flash_light.light_energy = EXPLOSION_LIGHT_ENERGY * (1.0 - lt)

		if elapsed >= EXPLOSION_TOTAL_DURATION:
			_recycle_explosion_at(i)

	return not _active_explosions.is_empty()


func _on_fireball_body_entered(body: Node3D, area: Area3D) -> void:
	if body == null or body == _player:
		return
	var active_index: int = _find_active_fireball_index(area)
	if active_index < 0:
		return
	var entry: Dictionary = _active_fireballs[active_index]
	var damage: float = float(entry["damage"])
	var impact_pos: Vector3 = area.global_position
	if body.has_method("take_damage"):
		body.call("take_damage", damage, false)
	_recycle_fireball_at(active_index)
	_spawn_explosion(impact_pos)


func _find_active_fireball_index(area: Area3D) -> int:
	for i: int in _active_fireballs.size():
		if _active_fireballs[i]["area"] == area:
			return i
	return -1


func _recycle_fireball_at(index: int) -> void:
	if index < 0 or index >= _active_fireballs.size():
		return
	var entry: Dictionary = _active_fireballs[index]
	_active_fireballs.remove_at(index)
	var area := entry["area"] as Area3D
	var light := entry["light"] as OmniLight3D
	var trail := entry["trail"] as CPUParticles3D
	if light != null and is_instance_valid(light):
		light.visible = false
	if trail != null and is_instance_valid(trail):
		trail.emitting = false
	if area != null and is_instance_valid(area):
		area.visible = false
		area.set_deferred("monitoring", false)
		if not _fireball_pool.has(area):
			_fireball_pool.append(area)


func _recycle_explosion_at(index: int) -> void:
	if index < 0 or index >= _active_explosions.size():
		return
	var entry: Dictionary = _active_explosions[index]
	_active_explosions.remove_at(index)
	var root := entry["root"] as Node3D
	var sphere := entry["sphere"] as MeshInstance3D
	var embers := entry["embers"] as CPUParticles3D
	var flash_light := entry["light"] as OmniLight3D
	if sphere != null and is_instance_valid(sphere):
		sphere.visible = false
	if embers != null and is_instance_valid(embers):
		embers.emitting = false
	if flash_light != null and is_instance_valid(flash_light):
		flash_light.light_energy = 0.0
		flash_light.visible = false
	if root != null and is_instance_valid(root):
		root.visible = false
		if not _explosion_pool.has(root):
			_explosion_pool.append(root)
