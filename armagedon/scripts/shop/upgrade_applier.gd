class_name UpgradeApplier
extends Node
## Aplica al jugador y a las armas las mejoras compradas en la tienda (GDD §8, #79).

const ID_VIDA_CURACION: StringName = &"vida_curacion"
const ID_FE_RECARGA: StringName = &"fe_recarga"
const ID_MELEE_CRIT_CHANCE: StringName = &"melee_crit_chance"
const ID_MELEE_CRIT_DAMAGE: StringName = &"melee_crit_damage"
const ID_MELEE_FLAT_DAMAGE: StringName = &"melee_flat_damage"
const ID_MELEE_PCT_DAMAGE: StringName = &"melee_pct_damage"
const ID_FUEGO_CRIT_CHANCE: StringName = &"fuego_crit_chance"
const ID_FUEGO_CRIT_DAMAGE: StringName = &"fuego_crit_damage"
const ID_FUEGO_FLAT_DAMAGE: StringName = &"fuego_flat_damage"
const ID_FUEGO_PCT_DAMAGE: StringName = &"fuego_pct_damage"
const ID_FUEGO_CADENCIA: StringName = &"fuego_cadencia"
const ID_FUEGO_CARGADOR: StringName = &"fuego_cargador"
const ID_FUEGO_MULTISHOT: StringName = &"fuego_multishot"
const ID_FUEGO_RECARGA: StringName = &"fuego_recarga"
const ID_FUEGO_PERFORACION: StringName = &"fuego_perforacion"
const ID_PERSONAJE_VIDA_MAX: StringName = &"personaje_vida_max"
const ID_PERSONAJE_VIDA_PCT: StringName = &"personaje_vida_pct"
const ID_PERSONAJE_FE_MAX: StringName = &"personaje_fe_max"
const ID_PERSONAJE_DASH: StringName = &"personaje_dash"
const ID_PERSONAJE_DASH_RECARGA: StringName = &"personaje_dash_recarga"
const ID_PERSONAJE_VELOCIDAD: StringName = &"personaje_velocidad"
const ID_PERSONAJE_DOBLE_SALTO: StringName = &"personaje_doble_salto"
const ID_PERSONAJE_DASH_AIRE: StringName = &"personaje_dash_aire"
const ID_PERSONAJE_TIENDA_SLOTS: StringName = &"personaje_tienda_slots"
const ID_PERSONAJE_IMAN: StringName = &"personaje_iman"
const ID_PERSONAJE_DEFENSA_PCT: StringName = &"personaje_defensa_pct"
const ID_PERSONAJE_OBLEA: StringName = &"personaje_oblea"
const ID_PERSONAJE_SLAM_DANO: StringName = &"personaje_slam_dano"
const ID_PERSONAJE_SLAM_RADIO: StringName = &"personaje_slam_radio"
const ID_PERSONAJE_SLAM_COOLDOWN: StringName = &"personaje_slam_cooldown"
const ID_PERSONAJE_SLAM_EMPUJE: StringName = &"personaje_slam_empuje"
const ID_PERSONAJE_SLAM_FE: StringName = &"personaje_slam_fe"
const ID_PERSONAJE_SLAM_ALTURA: StringName = &"personaje_slam_altura"
const ID_FE_EFICIENCIA: StringName = &"fe_eficiencia"
const ID_HABILIDAD_TAJO_DISTANCIA: StringName = &"habilidad_tajo_distancia"

var melee_flat_damage: float = 0.0
var melee_pct_damage: float = 0.0
var melee_crit_chance: float = 0.0
var melee_crit_damage: float = 0.0

var fire_flat_damage: float = 0.0
var fire_pct_damage: float = 0.0
var fire_crit_chance: float = 0.0
var fire_crit_damage: float = 0.0
var fire_rate_reduction: float = 0.0
var fire_mag_bonus: int = 0
var fire_multishot_bonus: int = 0
var fire_reload_reduction: float = 0.0
var fire_pierce_bonus: int = 0

var bonus_max_health: float = 0.0
var bonus_max_health_pct: float = 0.0
var bonus_max_faith: float = 0.0
var bonus_dash_charges: float = 0.0
var dash_recharge_reduction: float = 0.0
var speed_pct_bonus: float = 0.0
var bonus_air_jumps: int = 0
var unlock_air_dash: bool = false
var magnet_bonus: float = 0.0
var defense_pct_bonus: float = 0.0
var damage_taken_scale: float = 1.0
var bonus_slam_damage: float = 0.0
var bonus_slam_radius: float = 0.0
var slam_cooldown_reduction: float = 0.0
var unlock_slam_push: bool = false
var slam_faith_per_hit: float = 0.0
var unlock_slam_height_scaling: bool = false
var faith_efficiency_reduction: float = 0.0
var flame_slash_unlocked: bool = false
var temporary_damage_bonus: float = 0.0
## Habilidades de arma compradas (GDD §6.4): { UpgradeData.id: true }.
var unlocked_abilities: Dictionary = {}

var _applied_levels: Dictionary = {}
var _player: Player
var _weapon_manager: WeaponManager
var _faith_manager: FaithPowerManager


func _ready() -> void:
	add_to_group("upgrade_applier")
	if not ShopManager.item_purchased.is_connected(_on_item_purchased):
		ShopManager.item_purchased.connect(_on_item_purchased)
	if not ShopManager.shop_state_reset.is_connected(reset_upgrades):
		ShopManager.shop_state_reset.connect(reset_upgrades)
	_bind_gameplay_nodes.call_deferred()


func _exit_tree() -> void:
	if ShopManager.item_purchased.is_connected(_on_item_purchased):
		ShopManager.item_purchased.disconnect(_on_item_purchased)
	if ShopManager.shop_state_reset.is_connected(reset_upgrades):
		ShopManager.shop_state_reset.disconnect(reset_upgrades)
	if (
		is_instance_valid(_weapon_manager)
		and _weapon_manager.weapon_changed.is_connected(_on_weapon_changed)
	):
		_weapon_manager.weapon_changed.disconnect(_on_weapon_changed)


## Restaura todos los modificadores acumulados a sus valores base.
func reset_upgrades() -> void:
	melee_flat_damage = 0.0
	melee_pct_damage = 0.0
	melee_crit_chance = 0.0
	melee_crit_damage = 0.0
	fire_flat_damage = 0.0
	fire_pct_damage = 0.0
	fire_crit_chance = 0.0
	fire_crit_damage = 0.0
	fire_rate_reduction = 0.0
	fire_mag_bonus = 0
	fire_multishot_bonus = 0
	fire_reload_reduction = 0.0
	fire_pierce_bonus = 0
	bonus_max_health = 0.0
	bonus_max_health_pct = 0.0
	bonus_max_faith = 0.0
	bonus_dash_charges = 0.0
	dash_recharge_reduction = 0.0
	speed_pct_bonus = 0.0
	bonus_air_jumps = 0
	unlock_air_dash = false
	magnet_bonus = 0.0
	defense_pct_bonus = 0.0
	damage_taken_scale = 1.0
	bonus_slam_damage = 0.0
	bonus_slam_radius = 0.0
	slam_cooldown_reduction = 0.0
	unlock_slam_push = false
	slam_faith_per_hit = 0.0
	unlock_slam_height_scaling = false
	faith_efficiency_reduction = 0.0
	flame_slash_unlocked = false
	temporary_damage_bonus = 0.0
	unlocked_abilities.clear()
	_applied_levels.clear()
	_resolve_refs()
	DropManager.set_magnet_bonus(get_tree(), 0.0)
	if _faith_manager != null and is_instance_valid(_faith_manager):
		_faith_manager.set_efficiency_reduction(0.0)
	if _player != null:
		_player.reset_stat_modifiers()
	_sync_weapons(0)


## Aplica una mejora hasta `level` sin pasar por la tienda (menú de depuración). Solo sube niveles:
## para bajar, llamar antes a reset_upgrades() y reaplicar cada mejora con su nivel.
func apply_upgrade_level(upgrade: UpgradeData, level: int) -> void:
	if upgrade == null:
		return
	_resolve_refs()
	_apply_upgrade(upgrade, level)


## Aplica o retira un bono temporal de daño plano (Poderes de Fe #80) sin mutar los .tres.
func set_temporary_damage_bonus(bonus: float) -> void:
	var clamped: float = maxf(bonus, 0.0)
	if is_equal_approx(temporary_damage_bonus, clamped):
		return
	temporary_damage_bonus = clamped
	_sync_weapons(0)


func _bind_gameplay_nodes() -> void:
	_resolve_refs()
	if (
		_weapon_manager != null
		and not _weapon_manager.weapon_changed.is_connected(_on_weapon_changed)
	):
		_weapon_manager.weapon_changed.connect(_on_weapon_changed)
	_sync_existing_purchases()


func _resolve_refs() -> void:
	if _player == null or not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group("player") as Player
	if _weapon_manager == null or not is_instance_valid(_weapon_manager):
		_weapon_manager = get_tree().get_first_node_in_group("weapon_manager") as WeaponManager
	if _faith_manager == null or not is_instance_valid(_faith_manager):
		_faith_manager = (
			get_tree().get_first_node_in_group("faith_power_manager") as FaithPowerManager
		)


func _sync_existing_purchases() -> void:
	if ShopManager.purchased_levels.is_empty():
		return
	for item: Resource in ShopManager.random_pool:
		var upgrade := item as UpgradeData
		if upgrade == null:
			continue
		var level: int = ShopManager.get_item_level(upgrade)
		if level > 0:
			_apply_upgrade(upgrade, level)


func _on_item_purchased(item: Resource, new_level: int, weapon_slot: int = -1) -> void:
	if item is ShopWeaponData:
		_resolve_refs()
		_apply_weapon_purchase(item as ShopWeaponData, weapon_slot)
		return
	var upgrade := item as UpgradeData
	if upgrade == null:
		return
	_resolve_refs()
	_apply_upgrade(upgrade, new_level)


## Sustituye el arma del hueco elegido, la equipa y reaplica las mejoras globales del tipo:
## el arma nueva conserva las mejoras ya compradas (GDD §8).
func _apply_weapon_purchase(shop_weapon: ShopWeaponData, weapon_slot: int = -1) -> void:
	if shop_weapon == null or shop_weapon.weapon_data == null:
		return
	if _weapon_manager == null:
		return
	var target_slot: int = weapon_slot
	if target_slot < 0 or target_slot >= WeaponManager.SLOT_COUNT:
		target_slot = _resolve_weapon_replace_slot(shop_weapon)
	_weapon_manager.replace_weapon(shop_weapon.weapon_data, target_slot, true)
	_sync_weapons(0)


## Hueco a reemplazar: el del mismo tipo si existe; si no, el equipado (-1).
func _resolve_weapon_replace_slot(shop_weapon: ShopWeaponData) -> int:
	var wants_melee: bool = shop_weapon.slot == ShopWeaponData.WeaponSlot.MELEE
	var current_weapon: Weapon = _weapon_manager.get_current_weapon()
	var current_slot: int = _weapon_manager.get_current_slot()
	if current_weapon != null and current_weapon.is_melee() == wants_melee and current_slot >= 0:
		return current_slot
	for slot: int in range(WeaponManager.SLOT_COUNT):
		var slot_data: WeaponData = _weapon_manager.get_slot_data(slot)
		if slot_data == null:
			continue
		var slot_is_melee: bool = slot_data.kind == WeaponData.Kind.MELEE
		if slot_is_melee == wants_melee:
			return slot
	return -1


func _apply_upgrade(upgrade: UpgradeData, new_level: int) -> void:
	if upgrade.id == ID_VIDA_CURACION:
		if _player != null:
			_player.heal(maxf(upgrade.valor_por_nivel, 0.0))
		return
	if upgrade.id == ID_FE_RECARGA:
		if _player != null:
			_player.add_faith(maxf(upgrade.valor_por_nivel, 0.0))
		return

	var target_level: int = maxi(new_level, 0)
	if upgrade.nivel_maximo > 0:
		target_level = mini(target_level, upgrade.nivel_maximo)
	var prev_level: int = int(_applied_levels.get(upgrade.id, 0))
	var delta_levels: int = target_level - prev_level
	if delta_levels <= 0:
		return
	_applied_levels[upgrade.id] = target_level
	if upgrade.categoria == UpgradeData.Category.HABILIDAD_ARMA:
		unlocked_abilities[upgrade.id] = true
		_sync_weapons(0)

	var amount: float = upgrade.valor_por_nivel * float(delta_levels)
	_apply_stat_delta(upgrade.id, amount)


func _apply_stat_delta(upgrade_id: StringName, amount: float) -> void:
	match upgrade_id:
		ID_MELEE_CRIT_CHANCE:
			melee_crit_chance += amount
			_sync_weapons(0)
		ID_MELEE_CRIT_DAMAGE:
			melee_crit_damage += amount
			_sync_weapons(0)
		ID_MELEE_FLAT_DAMAGE:
			melee_flat_damage += amount
			_sync_weapons(0)
		ID_MELEE_PCT_DAMAGE:
			melee_pct_damage += amount
			_sync_weapons(0)
		ID_FUEGO_CRIT_CHANCE:
			fire_crit_chance += amount
			_sync_weapons(0)
		ID_FUEGO_CRIT_DAMAGE:
			fire_crit_damage += amount
			_sync_weapons(0)
		ID_FUEGO_FLAT_DAMAGE:
			fire_flat_damage += amount
			_sync_weapons(0)
		ID_FUEGO_PCT_DAMAGE:
			fire_pct_damage += amount
			_sync_weapons(0)
		ID_FUEGO_CADENCIA:
			fire_rate_reduction += amount
			_sync_weapons(0)
		ID_FUEGO_CARGADOR:
			var added_bullets: int = int(round(amount))
			fire_mag_bonus += added_bullets
			_sync_weapons(added_bullets)
		ID_FUEGO_MULTISHOT:
			fire_multishot_bonus += int(round(amount))
			_sync_weapons(0)
		ID_FUEGO_RECARGA:
			fire_reload_reduction += amount
			_sync_weapons(0)
		ID_FUEGO_PERFORACION:
			fire_pierce_bonus += int(round(amount))
			_sync_weapons(0)
		ID_PERSONAJE_VIDA_MAX:
			bonus_max_health += amount
			_sync_player(amount * (1.0 + bonus_max_health_pct), 0.0, 0.0)
		ID_PERSONAJE_VIDA_PCT:
			var base_hp: float = 100.0
			if _player != null and _player.stats != null:
				base_hp = maxf(
					_player.stats.max_health / maxf(1.0 + bonus_max_health_pct, 0.01), 1.0
				)
			bonus_max_health_pct += amount
			_sync_player(base_hp * amount, 0.0, 0.0)
		ID_PERSONAJE_FE_MAX:
			bonus_max_faith += amount
			_sync_player(0.0, 0.0, amount)
		ID_PERSONAJE_DASH:
			bonus_dash_charges += amount
			_sync_player(0.0, amount, 0.0)
		ID_PERSONAJE_DASH_RECARGA:
			dash_recharge_reduction += amount
			_sync_player(0.0, 0.0, 0.0)
		ID_PERSONAJE_VELOCIDAD:
			speed_pct_bonus += amount
			_sync_player(0.0, 0.0, 0.0)
		ID_PERSONAJE_DOBLE_SALTO:
			bonus_air_jumps += int(round(amount))
			_sync_player(0.0, 0.0, 0.0)
		ID_PERSONAJE_DASH_AIRE:
			unlock_air_dash = true
			_sync_player(0.0, 0.0, 0.0)
		ID_PERSONAJE_TIENDA_SLOTS:
			ShopManager.extra_random_offers += int(round(amount))
		ID_PERSONAJE_IMAN:
			magnet_bonus += amount
			DropManager.set_magnet_bonus(get_tree(), magnet_bonus)
		ID_PERSONAJE_DEFENSA_PCT:
			defense_pct_bonus = clampf(defense_pct_bonus + amount, 0.0, 0.75)
			_sync_player(0.0, 0.0, 0.0)
		ID_PERSONAJE_OBLEA:
			damage_taken_scale *= clampf(amount, 0.05, 1.0)
			_sync_player(0.0, 0.0, 0.0)
		ID_PERSONAJE_SLAM_DANO:
			bonus_slam_damage += amount
			_sync_player(0.0, 0.0, 0.0)
		ID_PERSONAJE_SLAM_RADIO:
			bonus_slam_radius += amount
			_sync_player(0.0, 0.0, 0.0)
		ID_PERSONAJE_SLAM_COOLDOWN:
			slam_cooldown_reduction += amount
			_sync_player(0.0, 0.0, 0.0)
		ID_PERSONAJE_SLAM_EMPUJE:
			unlock_slam_push = true
			_sync_player(0.0, 0.0, 0.0)
		ID_PERSONAJE_SLAM_FE:
			slam_faith_per_hit += amount
			_sync_player(0.0, 0.0, 0.0)
		ID_PERSONAJE_SLAM_ALTURA:
			unlock_slam_height_scaling = true
			_sync_player(0.0, 0.0, 0.0)
		ID_FE_EFICIENCIA:
			faith_efficiency_reduction += amount
			_resolve_refs()
			if _faith_manager != null and is_instance_valid(_faith_manager):
				_faith_manager.set_efficiency_reduction(faith_efficiency_reduction)
		ID_HABILIDAD_TAJO_DISTANCIA:
			flame_slash_unlocked = true
			_sync_weapons(0)


func _sync_player(health_delta: float, dash_delta: float, faith_delta: float = 0.0) -> void:
	_resolve_refs()
	if _player == null:
		return
	_player.upgrade_max_health_pct = bonus_max_health_pct
	_player.upgrade_slam_damage = bonus_slam_damage
	_player.upgrade_slam_radius = bonus_slam_radius
	_player.upgrade_slam_cooldown_reduction = slam_cooldown_reduction
	_player.upgrade_slam_push = unlock_slam_push
	_player.upgrade_slam_faith_per_hit = slam_faith_per_hit
	_player.upgrade_slam_height_scaling = unlock_slam_height_scaling
	_player.apply_upgrade_modifiers(
		bonus_max_health,
		bonus_dash_charges,
		speed_pct_bonus,
		bonus_air_jumps,
		unlock_air_dash,
		health_delta,
		dash_delta,
		bonus_max_faith,
		dash_recharge_reduction,
		faith_delta
	)
	_player.upgrade_damage_multiplier = clampf(
		damage_taken_scale * (1.0 - defense_pct_bonus), 0.05, 1.0
	)


func _sync_weapons(added_mag_bullets: int) -> void:
	_resolve_refs()
	if _weapon_manager == null:
		return
	for weapon: Weapon in _weapon_manager.get_weapons():
		if weapon == null:
			continue
		if weapon is Sword:
			(weapon as Sword).set_flame_slash_unlocked(flame_slash_unlocked)
		weapon.set_unlocked_abilities(unlocked_abilities)
		if weapon.is_melee():
			weapon.apply_upgrade_modifiers(
				melee_flat_damage + temporary_damage_bonus,
				melee_pct_damage,
				melee_crit_chance,
				melee_crit_damage
			)
		else:
			weapon.apply_upgrade_modifiers(
				fire_flat_damage + temporary_damage_bonus,
				fire_pct_damage,
				fire_crit_chance,
				fire_crit_damage,
				fire_rate_reduction,
				fire_mag_bonus,
				added_mag_bullets,
				fire_multishot_bonus,
				fire_reload_reduction,
				fire_pierce_bonus
			)


func _on_weapon_changed(_weapon: Weapon) -> void:
	_sync_weapons(0)
