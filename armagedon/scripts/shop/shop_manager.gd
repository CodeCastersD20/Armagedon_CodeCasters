extends Node
## Autoload de la tienda del Mercante Anónimo: carga pools, sortea ofertas y registra compras.

signal offer_generated(always_items: Array[Resource], random_items: Array[Resource])
signal item_purchased(item: Resource, new_level: int, weapon_slot: int)
signal shop_state_reset

const UPGRADES_DIR: String = "res://data/upgrades/"
const FAITH_POWERS_DIR: String = "res://data/faith_powers/"
const WEAPONS_DIR: String = "res://data/weapons/"
const MIN_REST_FOR_WEAPONS: int = 2
## Armas que el Mercader expone por descanso (GDD §8: "hasta 3 armas" sobre las peanas).
const MAX_WEAPON_OFFERS: int = 3
# TODO(GDD): ajustar multiplicador de peso para habilidades de armas aún no equipadas.
const UNOWNED_ABILITY_WEIGHT_MULTIPLIER: float = 0.35

var always_pool: Array[UpgradeData] = []
var random_pool: Array[Resource] = []
var weapon_pool: Array[ShopWeaponData] = []

## Cantidad de descansos transcurridos en la partida actual (armas a partir del 2.º).
var rest_count: int = 0

## Registro de niveles comprados en la partida actual: { id: nivel_actual }
var purchased_levels: Dictionary = {}
## Ofertas aleatorias adicionales desbloqueadas durante la partida.
var extra_random_offers: int = 0

## Oferta actual generada para el descanso
var current_always_offers: Array[Resource] = []
var current_random_offers: Array[Resource] = []
## Armas disponibles en este descanso (se congelan al empezar para no reofrecer las reemplazadas).
var current_weapon_offers: Array[Resource] = []


func _ready() -> void:
	_load_all_shop_data()


func _load_all_shop_data() -> void:
	always_pool.clear()
	random_pool.clear()
	weapon_pool.clear()

	# 1. Cargar Upgrades (filtrando currency_config.tres)
	for res: Resource in _load_resources_from_dir(UPGRADES_DIR):
		if res is UpgradeData:
			var upgrade := res as UpgradeData
			if upgrade.categoria == UpgradeData.Category.SIEMPRE:
				always_pool.append(upgrade)
			else:
				random_pool.append(upgrade)

	# 2. Cargar Poderes de Fe
	for res: Resource in _load_resources_from_dir(FAITH_POWERS_DIR):
		if res is FaithPowerData:
			random_pool.append(res)

	# 3. Cargar Armas de tienda (menú propio, fuera del sorteo aleatorio)
	for res: Resource in _load_resources_from_dir(WEAPONS_DIR):
		if res is ShopWeaponData:
			weapon_pool.append(res as ShopWeaponData)


func _load_resources_from_dir(dir_path: String) -> Array[Resource]:
	var result: Array[Resource] = []
	var files: PackedStringArray = ResourceLoader.list_directory(dir_path)
	if files.is_empty():
		push_warning("ShopManager: no se pudo abrir o está vacío %s" % dir_path)
		return result

	for file_name: String in files:
		if not file_name.ends_with("/") and file_name.ends_with(".tres"):
			var res: Resource = load(dir_path.path_join(file_name))
			if res != null:
				result.append(res)
	return result


## Inicia un descanso, incrementa el contador de descansos y sortea la oferta del turno.
func begin_rest(random_count: int = 4) -> Dictionary:
	rest_count += 1
	return roll_offers(random_count)


func can_offer_weapons() -> bool:
	return rest_count >= MIN_REST_FOR_WEAPONS


## Genera la oferta de la tienda: siempre Vida y Fe + 4 opciones aleatorias válidas.
func roll_offers(random_count: int = 4) -> Dictionary:
	current_always_offers.clear()
	current_random_offers.clear()

	for item: UpgradeData in always_pool:
		current_always_offers.append(item)

	var eligible: Array[Resource] = []
	for item: Resource in random_pool:
		if _is_item_eligible(item):
			eligible.append(item)

	var total_random: int = maxi(random_count + extra_random_offers, 1)
	var count: int = mini(total_random, eligible.size())
	current_random_offers = _pick_weighted_offers(eligible, count)

	_roll_weapon_offers()
	offer_generated.emit(current_always_offers, current_random_offers)
	return {
		"always": current_always_offers,
		"random": current_random_offers,
		"weapons": current_weapon_offers,
	}


## Sorteo de armas del descanso: hasta MAX_WEAPON_OFFERS (por peso) entre las válidas que el
## jugador no lleve equipadas, ordenadas por precio.
func _roll_weapon_offers() -> void:
	current_weapon_offers.clear()
	if not can_offer_weapons():
		return
	var eligible: Array[Resource] = []
	for item: ShopWeaponData in weapon_pool:
		if item == null or item.weapon_data == null:
			continue
		if _is_weapon_owned(item.weapon_data):
			continue
		eligible.append(item)
	current_weapon_offers = _pick_weighted_offers(
		eligible, mini(MAX_WEAPON_OFFERS, eligible.size())
	)
	current_weapon_offers.sort_custom(
		func(a: Resource, b: Resource) -> bool:
			var weapon_a := a as ShopWeaponData
			var weapon_b := b as ShopWeaponData
			if weapon_a.precio_tienda == weapon_b.precio_tienda:
				return weapon_a.nombre < weapon_b.nombre
			return weapon_a.precio_tienda < weapon_b.precio_tienda
	)


func get_item_id(item: Resource) -> StringName:
	if item is UpgradeData:
		return (item as UpgradeData).id
	if item is FaithPowerData:
		return (item as FaithPowerData).id
	if item is ShopWeaponData:
		return (item as ShopWeaponData).id
	return &""


func get_item_level(item: Resource) -> int:
	var item_id: StringName = get_item_id(item)
	return int(purchased_levels.get(item_id, 0))


func is_max_level(item: Resource) -> bool:
	var current: int = get_item_level(item)
	if item is UpgradeData:
		var upgrade := item as UpgradeData
		return upgrade.nivel_maximo > 0 and current >= upgrade.nivel_maximo
	if item is FaithPowerData:
		var power := item as FaithPowerData
		return power.nivel_maximo > 0 and current >= power.nivel_maximo
	# Las armas se pueden volver a ofrecer cuando el jugador no las lleva equipadas.
	return false


## True si la mejora pertenece a un grupo exclusivo donde ya se compró otra mejora distinta.
func is_locked_by_exclusion(item: Resource) -> bool:
	var upgrade := item as UpgradeData
	if upgrade == null or upgrade.exclusive_group == &"":
		return false
	if get_item_level(upgrade) > 0:
		return false
	for other: Resource in random_pool:
		var other_up := other as UpgradeData
		if other_up == null or other_up.id == upgrade.id:
			continue
		if other_up.exclusive_group == upgrade.exclusive_group and get_item_level(other_up) > 0:
			return true
	return false


func register_purchase(item: Resource, weapon_slot: int = -1) -> int:
	var item_id: StringName = get_item_id(item)
	if item_id == &"":
		return 0
	var new_level: int = get_item_level(item) + 1
	purchased_levels[item_id] = new_level
	item_purchased.emit(item, new_level, weapon_slot)
	return new_level


## Llamar al iniciar una nueva partida.
func reset_shop_state() -> void:
	rest_count = 0
	extra_random_offers = 0
	purchased_levels.clear()
	current_always_offers.clear()
	current_random_offers.clear()
	current_weapon_offers.clear()
	shop_state_reset.emit()


func _pick_weighted_offers(eligible: Array[Resource], count: int) -> Array[Resource]:
	var picked: Array[Resource] = []
	var pool: Array[Resource] = eligible.duplicate()
	for _i: int in range(count):
		if pool.is_empty():
			break
		var total_weight: float = 0.0
		for item: Resource in pool:
			total_weight += _get_item_weight(item)
		var chosen_index: int = pool.size() - 1
		if total_weight <= 0.0:
			chosen_index = randi() % pool.size()
		else:
			var roll: float = randf() * total_weight
			for idx: int in range(pool.size()):
				roll -= _get_item_weight(pool[idx])
				if roll <= 0.0:
					chosen_index = idx
					break
		picked.append(pool[chosen_index])
		pool.remove_at(chosen_index)
	return picked


func _get_item_weight(item: Resource) -> float:
	if item is UpgradeData:
		var upgrade := item as UpgradeData
		var weight: float = maxf(upgrade.weight, 0.0)
		if (
			upgrade.categoria == UpgradeData.Category.HABILIDAD_ARMA
			and not _is_ability_weapon_owned(upgrade.id)
		):
			weight *= UNOWNED_ABILITY_WEIGHT_MULTIPLIER
		return weight
	if item is FaithPowerData:
		return maxf((item as FaithPowerData).weight, 0.0)
	if item is ShopWeaponData:
		return maxf((item as ShopWeaponData).weight, 0.0)
	return 1.0


func _is_item_eligible(item: Resource) -> bool:
	return not is_max_level(item)


func _is_ability_weapon_owned(unlock_id: StringName) -> bool:
	if unlock_id == &"" or not is_inside_tree():
		return false
	var weapon_manager := get_tree().get_first_node_in_group("weapon_manager") as WeaponManager
	if weapon_manager == null:
		return false
	for weapon: Weapon in weapon_manager.get_weapons():
		if weapon != null and weapon.supports_ability_unlock(unlock_id):
			return true
	return false


func _is_weapon_owned(weapon_data: WeaponData) -> bool:
	if weapon_data == null or not is_inside_tree():
		return false
	var weapon_manager := get_tree().get_first_node_in_group("weapon_manager") as WeaponManager
	if weapon_manager == null:
		return false
	for slot: int in range(WeaponManager.SLOT_COUNT):
		if weapon_manager.get_slot_data(slot) == weapon_data:
			return true
	return false
