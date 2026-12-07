class_name FaithSystem
extends Node
## Gestiona la barra de Fe, los 4 slots de Poderes de Fe (teclas 1-4), cooldowns y buffs (#80).

signal faith_changed(current: float, max_val: float)
signal slots_changed
signal power_activated(slot_index: int, power: FaithPowerData, level: int)

const MAX_SLOTS: int = 4
const FIREBALL_SPAWN_OFFSET: float = 0.85
const ID_BOLA_DE_FUEGO: StringName = &"bola_de_fuego"
const ID_CURACION_PASIVA: StringName = &"curacion_pasiva"
const ID_DANO_EXTRA_ARMA: StringName = &"dano_extra_arma"

# TODO(GDD §5.1): confirmar Fe máxima y Fe inicial al arrancar la partida.
@export var max_faith: float = 100.0
@export var initial_faith: float = 0.0

var current_faith: float = 0.0

var _slots: Array[FaithPowerData] = []
var _slot_levels: Array[int] = []
var _slot_cooldowns: Array[float] = []
var _heal_buff_time_left: float = 0.0
var _heal_buff_rate: float = 0.0
var _dmg_buff_time_left: float = 0.0
var _dmg_buff_bonus: float = 0.0
var _player: Player
var _upgrade_applier: UpgradeApplier
var _shop_ui: ShopUI


func _ready() -> void:
	add_to_group("faith_system")
	_init_slot_arrays()
	current_faith = clampf(initial_faith, 0.0, maxf(max_faith, 1.0))
	set_process(false)
	if not ShopManager.item_purchased.is_connected(_on_item_purchased):
		ShopManager.item_purchased.connect(_on_item_purchased)
	if not ShopManager.shop_state_reset.is_connected(reset_faith_system):
		ShopManager.shop_state_reset.connect(reset_faith_system)
	_bind_refs.call_deferred()


func _exit_tree() -> void:
	if ShopManager.item_purchased.is_connected(_on_item_purchased):
		ShopManager.item_purchased.disconnect(_on_item_purchased)
	if ShopManager.shop_state_reset.is_connected(reset_faith_system):
		ShopManager.shop_state_reset.disconnect(reset_faith_system)


func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey):
		return
	var key_event := event as InputEventKey
	if not key_event.pressed or key_event.echo:
		return
	var slot_index: int = _keycode_to_slot(key_event.keycode)
	if slot_index < 0:
		return
	_resolve_refs()
	if _shop_ui != null and _shop_ui.is_open():
		return
	if _player != null and not _player.is_physics_processing():
		return
	if try_activate_slot(slot_index):
		get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	var any_active: bool = false
	for i: int in MAX_SLOTS:
		if _slot_cooldowns[i] > 0.0:
			_slot_cooldowns[i] = maxf(_slot_cooldowns[i] - delta, 0.0)
			if _slot_cooldowns[i] > 0.0:
				any_active = true
			else:
				slots_changed.emit()

	if _heal_buff_time_left > 0.0:
		var step: float = minf(delta, _heal_buff_time_left)
		_heal_buff_time_left = maxf(_heal_buff_time_left - delta, 0.0)
		_resolve_refs()
		if _player != null and _heal_buff_rate > 0.0:
			_player.heal(_heal_buff_rate * step)
		if _heal_buff_time_left > 0.0:
			any_active = true
		else:
			_heal_buff_rate = 0.0
			slots_changed.emit()

	if _dmg_buff_time_left > 0.0:
		_dmg_buff_time_left = maxf(_dmg_buff_time_left - delta, 0.0)
		if _dmg_buff_time_left > 0.0:
			any_active = true
		else:
			_dmg_buff_bonus = 0.0
			_sync_damage_buff()
			slots_changed.emit()

	if not any_active:
		set_process(false)


func restore_faith(amount: float) -> void:
	if amount <= 0.0:
		return
	var cap: float = maxf(max_faith, 1.0)
	var next_val: float = minf(current_faith + amount, cap)
	if is_equal_approx(next_val, current_faith):
		return
	current_faith = next_val
	faith_changed.emit(current_faith, cap)


func consume_faith(cost: float) -> bool:
	if cost < 0.0 or current_faith < cost:
		return false
	current_faith = maxf(current_faith - cost, 0.0)
	faith_changed.emit(current_faith, maxf(max_faith, 1.0))
	return true


func try_activate_slot(slot_index: int) -> bool:
	if slot_index < 0 or slot_index >= MAX_SLOTS:
		return false
	var power: FaithPowerData = _slots[slot_index]
	var level: int = _slot_levels[slot_index]
	if power == null or level <= 0:
		return false
	if _slot_cooldowns[slot_index] > 0.0:
		return false
	var cost: float = maxf(power.costo_fe, 0.0)
	if not consume_faith(cost):
		return false
	_slot_cooldowns[slot_index] = maxf(power.cooldown, 0.0)
	_execute_power(power, level)
	set_process(true)
	slots_changed.emit()
	power_activated.emit(slot_index, power, level)
	return true


func reset_faith_system() -> void:
	var cap: float = maxf(max_faith, 1.0)
	current_faith = clampf(initial_faith, 0.0, cap)
	for i: int in MAX_SLOTS:
		_slots[i] = null
		_slot_levels[i] = 0
		_slot_cooldowns[i] = 0.0
	_heal_buff_time_left = 0.0
	_heal_buff_rate = 0.0
	_dmg_buff_time_left = 0.0
	_dmg_buff_bonus = 0.0
	_sync_damage_buff()
	set_process(false)
	faith_changed.emit(current_faith, cap)
	slots_changed.emit()


func get_slot_power(slot_index: int) -> FaithPowerData:
	if slot_index < 0 or slot_index >= MAX_SLOTS:
		return null
	return _slots[slot_index]


func get_slot_level(slot_index: int) -> int:
	if slot_index < 0 or slot_index >= MAX_SLOTS:
		return 0
	return _slot_levels[slot_index]


func get_slot_cooldown(slot_index: int) -> float:
	if slot_index < 0 or slot_index >= MAX_SLOTS:
		return 0.0
	return _slot_cooldowns[slot_index]


func get_heal_buff_time_left() -> float:
	return _heal_buff_time_left


func get_damage_buff_time_left() -> float:
	return _dmg_buff_time_left


func _init_slot_arrays() -> void:
	_slots.clear()
	_slot_levels.clear()
	_slot_cooldowns.clear()
	for _i: int in MAX_SLOTS:
		_slots.append(null)
		_slot_levels.append(0)
		_slot_cooldowns.append(0.0)


func _bind_refs() -> void:
	_resolve_refs()
	_sync_existing_powers()
	faith_changed.emit(current_faith, maxf(max_faith, 1.0))
	slots_changed.emit()


func _resolve_refs() -> void:
	if _player == null or not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group("player") as Player
	if _upgrade_applier == null or not is_instance_valid(_upgrade_applier):
		_upgrade_applier = get_tree().get_first_node_in_group("upgrade_applier") as UpgradeApplier
	if _shop_ui == null or not is_instance_valid(_shop_ui):
		_shop_ui = get_tree().get_first_node_in_group("shop_ui") as ShopUI


func _sync_existing_powers() -> void:
	if ShopManager.purchased_levels.is_empty():
		return
	for item: Resource in ShopManager.random_pool:
		var power := item as FaithPowerData
		if power == null:
			continue
		var level: int = ShopManager.get_item_level(power)
		if level > 0:
			_unlock_or_upgrade_power(power, level)


func _on_item_purchased(item: Resource, new_level: int) -> void:
	var power := item as FaithPowerData
	if power == null:
		return
	_unlock_or_upgrade_power(power, new_level)


func _unlock_or_upgrade_power(power: FaithPowerData, new_level: int) -> void:
	var target_level: int = maxi(new_level, 1)
	if power.nivel_maximo > 0:
		target_level = mini(target_level, power.nivel_maximo)

	for i: int in MAX_SLOTS:
		if _slots[i] != null and _slots[i].id == power.id:
			_slot_levels[i] = target_level
			slots_changed.emit()
			return

	for i: int in MAX_SLOTS:
		if _slots[i] == null:
			_slots[i] = power
			_slot_levels[i] = target_level
			slots_changed.emit()
			return


func _execute_power(power: FaithPowerData, level: int) -> void:
	match power.id:
		ID_BOLA_DE_FUEGO:
			_cast_fireball(power, level)
		ID_CURACION_PASIVA:
			_cast_passive_heal(power, level)
		ID_DANO_EXTRA_ARMA:
			_cast_weapon_damage_buff(power, level)


func _cast_fireball(power: FaithPowerData, level: int) -> void:
	_resolve_refs()
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera == null:
		return
	var scene_root: Node = get_tree().current_scene
	if scene_root == null:
		scene_root = get_parent()
	if scene_root == null:
		return
	var dir: Vector3 = -camera.global_basis.z.normalized()
	var damage: float = maxf(power.valor_por_nivel * float(level), 1.0)
	var fireball := FaithFireball.new()
	fireball.setup(dir, damage, _player)
	scene_root.add_child(fireball)
	fireball.global_position = camera.global_position + dir * FIREBALL_SPAWN_OFFSET


func _cast_passive_heal(power: FaithPowerData, level: int) -> void:
	_heal_buff_rate = maxf(power.valor_por_nivel * float(level), 0.0)
	_heal_buff_time_left = maxf(power.duracion, 0.1)


func _cast_weapon_damage_buff(power: FaithPowerData, level: int) -> void:
	_dmg_buff_bonus = maxf(power.valor_por_nivel * float(level), 0.0)
	_dmg_buff_time_left = maxf(power.duracion, 0.1)
	_sync_damage_buff()


func _sync_damage_buff() -> void:
	_resolve_refs()
	if _upgrade_applier != null:
		_upgrade_applier.set_temporary_weapon_damage_bonus(_dmg_buff_bonus)


func _keycode_to_slot(keycode: Key) -> int:
	match keycode:
		KEY_1, KEY_KP_1:
			return 0
		KEY_2, KEY_KP_2:
			return 1
		KEY_3, KEY_KP_3:
			return 2
		KEY_4, KEY_KP_4:
			return 3
	return -1
