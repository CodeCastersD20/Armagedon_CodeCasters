class_name HordeSpawner
extends Node
## Mantiene la horda de la ronda (GDD §9): repone enemigos hasta `target_count`
## desde un cupo total por ronda, con aparición escalonada para no bajar los FPS.
## Elige el tipo por ronda, variantes con habilidad y campeones.

const FALLBACK_SPAWN_RADIUS: float = 21.5
const SPAWN_JITTER: float = 1.5
const MIN_SPAWN_CLEARANCE: float = 1.5
## Si no se puede instanciar (tope duro o datos inválidos), espera antes de reintentar.
const RETRY_COOLDOWN: float = 0.25
const DEFAULT_ARENA_LAYOUT: ArenaLayoutData = preload("res://data/arena_layout.tres")

@export var enabled: bool = true
@export var config: HordeConfig
@export var arena_layout: ArenaLayoutData

var _round_manager: RoundManager
var _spawn_points: Array[Node3D] = []
## Sin tipar: pueden contener instancias ya liberadas (se comprueban con is_instance_valid).
var _alive: Array = []
var _round: int = 0
var _is_boss_round: bool = false
var _active: bool = false
var _finishing: bool = false
var _remaining_spawns: int = 0
var _spawn_cooldown: float = 0.0
var _avoid_center_hole: bool = false


func _ready() -> void:
	if not enabled:
		return
	if config == null:
		push_error("HordeSpawner sin HordeConfig: desactivado")
		return
	if arena_layout == null:
		arena_layout = DEFAULT_ARENA_LAYOUT
	_connect_round_manager.call_deferred()
	if not EnemyEvents.enemy_died.is_connected(_on_enemy_died):
		EnemyEvents.enemy_died.connect(_on_enemy_died)


func _exit_tree() -> void:
	if EnemyEvents.enemy_died.is_connected(_on_enemy_died):
		EnemyEvents.enemy_died.disconnect(_on_enemy_died)
	if not is_instance_valid(_round_manager):
		return
	if _round_manager.round_started.is_connected(_on_round_started):
		_round_manager.round_started.disconnect(_on_round_started)
	if _round_manager.rest_started.is_connected(_on_round_over):
		_round_manager.rest_started.disconnect(_on_round_over)
	if _round_manager.escape_started.is_connected(_on_round_over):
		_round_manager.escape_started.disconnect(_on_round_over)
	if _round_manager.transition_started.is_connected(_on_round_over):
		_round_manager.transition_started.disconnect(_on_round_over)
	if _round_manager.state_changed.is_connected(_on_state_changed):
		_round_manager.state_changed.disconnect(_on_state_changed)


func _connect_round_manager() -> void:
	_round_manager = get_tree().get_first_node_in_group("round_manager") as RoundManager
	if _round_manager == null:
		push_error("HordeSpawner sin RoundManager")
		return
	_round_manager.round_started.connect(_on_round_started)
	_round_manager.rest_started.connect(_on_round_over)
	_round_manager.escape_started.connect(_on_round_over)
	_round_manager.transition_started.connect(_on_round_over)
	_round_manager.state_changed.connect(_on_state_changed)
	var scene: Node = get_tree().current_scene
	_avoid_center_hole = scene != null and scene.find_child("HuecoCentral", true, false) != null
	var points_root: Node = scene.find_child("SpawnPoints", true, false) if scene != null else null
	if points_root != null:
		for child in points_root.get_children():
			if child is Node3D:
				_spawn_points.append(child as Node3D)


func _physics_process(delta: float) -> void:
	if not _active:
		return
	_spawn_cooldown = maxf(_spawn_cooldown - delta, 0.0)
	_prune_alive()
	if _spawn_cooldown > 0.0 or _remaining_spawns <= 0:
		return
	var budget: int = maxi(config.max_spawns_per_tick, 1)
	budget = mini(budget, mini(config.target_count - _alive.size(), _remaining_spawns))
	var spawned: int = 0
	while spawned < budget:
		if not _spawn_one():
			_spawn_cooldown = RETRY_COOLDOWN
			return
		spawned += 1


func _on_round_started(round_number: int, is_boss: bool) -> void:
	_clear_horde()
	_round = round_number
	_is_boss_round = is_boss
	_active = true
	_finishing = false
	_remaining_spawns = maxi(config.round_spawn_quota, 0)
	_spawn_cooldown = 0.0


func _on_round_over(_round_number: int) -> void:
	_active = false
	_finishing = false
	_clear_horde()


func _on_state_changed(new_state: RoundManager.State, _old_state: RoundManager.State) -> void:
	if new_state == RoundManager.State.IDLE:
		_active = false
		_finishing = false
		_clear_horde()


## Las bajas llegan por EnemyEvents (canal global); la reposición es por déficit real.
func _on_enemy_died(_enemy_type: StringName, _death_position: Vector3) -> void:
	if not _active:
		return
	_prune_alive()
	var missing: int = config.target_count - _alive.size()
	if missing > 0 and _remaining_spawns > 0:
		_spawn_cooldown = maxf(_spawn_cooldown, config.respawn_delay)
	_try_finish_round.call_deferred()


func _clear_horde() -> void:
	for raw in _alive:
		if is_instance_valid(raw) and not (raw as Enemy).is_dead():
			(raw as Enemy).queue_free()
	_alive.clear()


## Quita de `_alive` los enemigos liberados o muertos (sin tipar: pueden estar liberados).
func _prune_alive() -> void:
	for i in range(_alive.size() - 1, -1, -1):
		var raw: Variant = _alive[i]
		if not is_instance_valid(raw) or (raw as Enemy).is_dead():
			_alive.remove_at(i)


## Cierra la ronda normal cuando se agotó el cupo y no queda ningún enemigo vivo.
## En rondas con jefe el cierre lo hace la muerte del jefe (transición).
func _try_finish_round() -> void:
	if not _active or _finishing or _is_boss_round or _round_manager == null:
		return
	_prune_alive()
	if _remaining_spawns > 0 or not _alive.is_empty() or _has_live_enemies():
		return
	_finishing = true
	_active = false
	_round_manager.end_round()


func _has_live_enemies() -> bool:
	for raw in get_tree().get_nodes_in_group("enemies"):
		if not is_instance_valid(raw):
			continue
		var enemy := raw as Enemy
		if enemy != null and not enemy.is_dead():
			return true
	return false


func _spawn_one() -> bool:
	if not _active or _remaining_spawns <= 0:
		return false
	var hard_cap: int = config.hard_cap
	if arena_layout != null:
		hard_cap = mini(hard_cap, arena_layout.max_concurrent_enemies)
	if get_tree().get_nodes_in_group("enemies").size() >= hard_cap:
		return false
	var entry: HordeEntry = _pick_entry()
	var scene: Node = get_tree().current_scene
	if entry == null or entry.scene == null or scene == null:
		return false
	var enemy: Enemy = entry.scene.instantiate() as Enemy
	if enemy == null:
		push_error("HordeSpawner: escena de horda no es un Enemy")
		return false
	enemy.start_round = _round
	var variant: HordeVariant = _pick_variant(entry)
	if variant != null:
		enemy.data = variant.data
	if _should_be_champion():
		enemy.champion_data = config.champion
	scene.add_child(enemy)
	enemy.set_spawn_position(_pick_spawn_position())
	DebugLogger.log_spawn("HordeSpawner", enemy, enemy.global_position, _round)
	_alive.append(enemy)
	_remaining_spawns -= 1
	return true


func _pick_entry() -> HordeEntry:
	var total: float = 0.0
	for entry in config.entries:
		if entry != null and entry.min_round <= _round:
			total += maxf(entry.weight, 0.0)
	if total <= 0.0:
		return null
	var roll: float = randf() * total
	for entry in config.entries:
		if entry == null or entry.min_round > _round:
			continue
		roll -= maxf(entry.weight, 0.0)
		if roll <= 0.0:
			return entry
	return null


func _pick_variant(entry: HordeEntry) -> HordeVariant:
	if randf() >= config.variant_chance or _count_variants() >= config.max_variants:
		return null
	var total: float = 0.0
	for variant in entry.variants:
		if variant != null and variant.data != null and variant.min_round <= _round:
			total += maxf(variant.weight, 0.0)
	if total <= 0.0:
		return null
	var roll: float = randf() * total
	for variant in entry.variants:
		if variant == null or variant.data == null or variant.min_round > _round:
			continue
		roll -= maxf(variant.weight, 0.0)
		if roll <= 0.0:
			return variant
	return null


func _count_variants() -> int:
	var count: int = 0
	for raw in _alive:
		if not is_instance_valid(raw):
			continue
		var enemy := raw as Enemy
		if not enemy.is_dead() and enemy.data.ability_script != null:
			count += 1
	return count


func _should_be_champion() -> bool:
	var champion: ChampionData = config.champion
	if champion == null or _round < champion.min_round or randf() >= champion.spawn_chance:
		return false
	var count: int = 0
	for raw in _alive:
		if not is_instance_valid(raw):
			continue
		var enemy := raw as Enemy
		if not enemy.is_dead() and enemy.champion_data != null:
			count += 1
	return count < champion.max_simultaneous


func _pick_spawn_position() -> Vector3:
	var base: Vector3
	if _spawn_points.is_empty():
		var angle: float = randf() * TAU
		base = Vector3(cos(angle), 0.0, sin(angle)) * FALLBACK_SPAWN_RADIUS
	else:
		base = _spawn_points[randi() % _spawn_points.size()].global_position
	var occupied: Array[Node] = get_tree().get_nodes_in_group("enemies")
	var candidate: Vector3 = base
	for attempt in 8:
		candidate = (
			base
			+ Vector3(
				randf_range(-SPAWN_JITTER, SPAWN_JITTER),
				0.0,
				randf_range(-SPAWN_JITTER, SPAWN_JITTER)
			)
		)
		if _is_clear(candidate, occupied):
			return candidate
	return base


func _is_clear(pos: Vector3, occupied: Array[Node]) -> bool:
	if arena_layout != null:
		var layout_ok: bool = (
			arena_layout.is_within_walkable_bounds(pos, _avoid_center_hole)
			and arena_layout.is_clear_of_covers(pos, 0.6)
			and arena_layout.is_clear_of_ledges(pos, 0.5)
		)
		if not layout_ok:
			return false
	elif (
		_avoid_center_hole
		and (
			Vector2(pos.x, pos.z).length_squared()
			< Enemy.CENTER_HOLE_RADIUS * Enemy.CENTER_HOLE_RADIUS
		)
	):
		return false
	var min_sq: float = MIN_SPAWN_CLEARANCE * MIN_SPAWN_CLEARANCE
	for other in occupied:
		if other is Node3D:
			var diff: Vector3 = pos - (other as Node3D).global_position
			diff.y = 0.0
			if diff.length_squared() < min_sq:
				return false
	return true
