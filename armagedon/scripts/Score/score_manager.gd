class_name ScoreManager
extends Node
## Score de la partida (GDD §16): bajas × combo, bonus de ronda y tiempo, orbes y poderes de Fe.
## Vive en `main.tscn` (se reinicia con cada partida) y guarda el mejor Score al escapar.
## Los valores salen de `config` (`data/score_config.tres`); las bajas, de `EnemyEvents`.

signal score_changed(total: int)
## `kills` = bajas en combo (0 sin combo); `multiplier` = multiplicador actual.
signal combo_changed(kills: int, multiplier: float)
## Cada suma de puntos, para el feed del HUD. `reason` = tipo de enemigo o `BREAKDOWN_*`.
signal points_awarded(points: int, reason: StringName)

const REASON_ROUND: StringName = &"round_clear"
const REASON_TIME: StringName = &"time_bonus"
const REASON_FAITH_ORB: StringName = &"faith_orb"
const REASON_FAITH_POWER: StringName = &"faith_power"
const BREAKDOWN_KILLS: StringName = &"kills"
const BREAKDOWN_ROUNDS: StringName = &"rounds"
const BREAKDOWN_TIME: StringName = &"time"
const BREAKDOWN_FAITH: StringName = &"faith"

@export var config: ScoreConfig

var _score: int = 0
var _combo_kills: int = 0
var _last_kill_msec: int = -1
var _finished: bool = false
var _best_before: int = 0
var _final_round: int = 0
var _kill_count: int = 0
var _best_combo: int = 0
var _played_seconds: float = 0.0
var _breakdown: Dictionary = {
	BREAKDOWN_KILLS: 0,
	BREAKDOWN_ROUNDS: 0,
	BREAKDOWN_TIME: 0,
	BREAKDOWN_FAITH: 0,
}
var _combo_timer: Timer
var _round_manager: RoundManager
var _player: Player
var _drop_manager: DropManager


func _ready() -> void:
	add_to_group("score_manager")
	if config == null:
		push_error("ScoreManager: falta `config` (data/score_config.tres).")
		return
	_combo_timer = Timer.new()
	_combo_timer.one_shot = true
	# El hit-stop deja Engine.time_scale en 0: el combo no debe congelarse ni acelerarse.
	_combo_timer.ignore_time_scale = true
	_combo_timer.timeout.connect(_reset_combo)
	add_child(_combo_timer)
	EnemyEvents.enemy_died.connect(_on_enemy_died)
	ShopManager.item_purchased.connect(_on_item_purchased)
	_connect_sources.call_deferred()


func _exit_tree() -> void:
	if EnemyEvents.enemy_died.is_connected(_on_enemy_died):
		EnemyEvents.enemy_died.disconnect(_on_enemy_died)
	if ShopManager.item_purchased.is_connected(_on_item_purchased):
		ShopManager.item_purchased.disconnect(_on_item_purchased)


func _connect_sources() -> void:
	_round_manager = get_tree().get_first_node_in_group("round_manager") as RoundManager
	_player = get_tree().get_first_node_in_group("player") as Player
	_drop_manager = get_tree().get_first_node_in_group("drop_manager") as DropManager
	if _round_manager != null:
		_round_manager.round_ended.connect(_on_round_ended)
		_round_manager.escape_started.connect(_on_escape_started)
		_round_manager.state_changed.connect(_on_round_state_changed)
	else:
		push_warning("ScoreManager: no hay RoundManager; sin bonus de ronda ni récord.")
	if _player != null:
		_player.damaged.connect(_on_player_damaged)
	if _drop_manager != null:
		_drop_manager.faith_collected.connect(_on_faith_collected)


# ------------------------------------------------------------------- consultas


func get_config() -> ScoreConfig:
	return config


func get_score() -> int:
	return _score


func get_combo_kills() -> int:
	return _combo_kills


func get_multiplier() -> float:
	return _multiplier_for(_combo_kills)


## Fracción (1..0) de la ventana de combo que queda antes de que expire.
func get_combo_time_ratio() -> float:
	if _combo_kills <= 0 or _combo_timer == null or _combo_timer.is_stopped():
		return 0.0
	return clampf(_combo_timer.time_left / maxf(config.combo_expire_time, 0.01), 0.0, 1.0)


## Letra del medidor de combo actual (`-1` = sin rango).
func get_combo_rank_index() -> int:
	if config == null:
		return -1
	return ScoreConfig.tier_index(_combo_kills, config.combo_rank_kills)


## Índice del rango final del Score actual (GDD §16.3).
func get_rank_index() -> int:
	if config == null:
		return -1
	return maxi(ScoreConfig.tier_index(_score, config.rank_thresholds), 0)


## Mejor Score del slot antes de esta partida (para la pantalla final).
func get_previous_best() -> int:
	return _best_before


func was_new_best() -> bool:
	return _finished and _score > _best_before


func get_final_round() -> int:
	return _final_round


func get_kill_count() -> int:
	return _kill_count


func get_best_combo() -> int:
	return _best_combo


func get_best_multiplier() -> float:
	return _multiplier_for(_best_combo)


func get_played_seconds() -> float:
	return _played_seconds


## Puntos por categoría (`BREAKDOWN_*`).
func get_breakdown(category: StringName) -> int:
	return int(_breakdown.get(category, 0))


# --------------------------------------------------------------------- reglas


func _multiplier_for(kills: int) -> float:
	if config == null:
		return 1.0
	return minf(1.0 + config.combo_step * float(kills), config.combo_max_multiplier)


func _add(points: int, reason: StringName, category: StringName) -> void:
	if _finished or points <= 0:
		return
	_score = mini(_score + points, SaveManager.MAX_SCORE)
	_breakdown[category] = int(_breakdown.get(category, 0)) + points
	points_awarded.emit(points, reason)
	score_changed.emit(_score)


func _on_enemy_died(enemy_type: StringName, _position: Vector3) -> void:
	if _finished:
		return
	_kill_count += 1
	var base: int = int(config.points_by_enemy_type.get(enemy_type, 0))
	var now: int = Time.get_ticks_msec()
	var window_msec: int = roundi(maxf(config.combo_start_window, 0.0) * 1000.0)
	if _combo_kills > 0:
		_combo_kills += 1
	elif _last_kill_msec >= 0 and now - _last_kill_msec <= window_msec:
		_combo_kills = 2
	_last_kill_msec = now
	if _combo_kills > 0:
		_best_combo = maxi(_best_combo, _combo_kills)
		_combo_timer.start(maxf(config.combo_expire_time, 0.01))
		combo_changed.emit(_combo_kills, get_multiplier())
	_add(roundi(float(base) * get_multiplier()), enemy_type, BREAKDOWN_KILLS)


func _reset_combo() -> void:
	_last_kill_msec = -1
	if _combo_kills == 0:
		return
	_combo_kills = 0
	_combo_timer.stop()
	combo_changed.emit(0, 1.0)


## Un golpe recorta el combo (conserva `damage_combo_keep_ratio`); si baja de 2, se rompe.
func _on_player_damaged(_amount: float, _source: Vector3) -> void:
	if _combo_kills <= 0:
		_last_kill_msec = -1
		return
	var kept: int = floori(float(_combo_kills) * clampf(config.damage_combo_keep_ratio, 0.0, 1.0))
	if kept < 2:
		_reset_combo()
		return
	_combo_kills = kept
	combo_changed.emit(_combo_kills, get_multiplier())


func _on_round_ended(round_number: int, elapsed: float, bonus_score: int, _shards: int) -> void:
	_played_seconds += maxf(elapsed, 0.0)
	_add(
		config.round_clear_points_per_round * maxi(round_number, 0), REASON_ROUND, BREAKDOWN_ROUNDS
	)
	_add(bonus_score, REASON_TIME, BREAKDOWN_TIME)


func _on_faith_collected(count: int) -> void:
	_add(config.faith_orb_points * maxi(count, 0), REASON_FAITH_ORB, BREAKDOWN_FAITH)


func _on_item_purchased(item: Resource, _new_level: int, _weapon_slot: int) -> void:
	if item is FaithPowerData:
		_add(config.faith_power_level_points, REASON_FAITH_POWER, BREAKDOWN_FAITH)


## Escapar a mitad de ronda: esa ronda no emite `round_ended`, pero su tiempo cuenta.
func _on_round_state_changed(new_state: RoundManager.State, old_state: RoundManager.State) -> void:
	if new_state == RoundManager.State.ESCAPE and old_state == RoundManager.State.ROUND:
		_played_seconds += maxf(_round_manager.get_round_elapsed_time(), 0.0)


func _on_escape_started(round_number: int) -> void:
	if _finished:
		return
	_reset_combo()
	_final_round = round_number
	_best_before = SaveManager.best_score
	_finished = true
	SaveManager.record_run_result(_score, round_number)
