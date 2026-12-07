class_name ScoreManager
extends Node
## Score de la partida (GDD §16): bajas × combo, bonus de ronda y tiempo, orbes y poderes de Fe.
## Vive en `main.tscn` (se reinicia con cada partida) y guarda el mejor Score al escapar.
## Los valores salen de `config` (`data/score_config.tres`); las bajas, de `EnemyEvents`.

signal score_changed(total: int)
## `kills` = bajas en combo (0 sin combo); `multiplier` = multiplicador actual.
signal combo_changed(kills: int, multiplier: float)

@export var config: ScoreConfig

var _score: int = 0
var _combo_kills: int = 0
var _last_kill_msec: int = -1
var _finished: bool = false
var _best_before: int = 0
var _final_round: int = 0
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
	else:
		push_warning("ScoreManager: no hay RoundManager; sin bonus de ronda ni récord.")
	if _player != null:
		_player.damaged.connect(_on_player_damaged)
	if _drop_manager != null:
		_drop_manager.faith_collected.connect(_on_faith_collected)


func get_score() -> int:
	return _score


func get_combo_kills() -> int:
	return _combo_kills


func get_multiplier() -> float:
	if config == null:
		return 1.0
	return minf(1.0 + config.combo_step * float(_combo_kills), config.combo_max_multiplier)


## Letra del rango del Score actual (GDD §16.3).
func get_rank() -> String:
	if config == null or config.rank_names.is_empty():
		return ""
	var rank: String = config.rank_names[0]
	var count: int = mini(config.rank_thresholds.size(), config.rank_names.size())
	for i in count:
		if _score >= config.rank_thresholds[i]:
			rank = config.rank_names[i]
	return rank


## Mejor Score del slot antes de esta partida (para la pantalla final).
func get_previous_best() -> int:
	return _best_before


func was_new_best() -> bool:
	return _finished and _score > _best_before


func get_final_round() -> int:
	return _final_round


func _add(points: int) -> void:
	if _finished or points <= 0:
		return
	_score = mini(_score + points, SaveManager.MAX_SCORE)
	score_changed.emit(_score)


func _on_enemy_died(enemy_type: StringName, _position: Vector3) -> void:
	if _finished:
		return
	var base: int = int(config.points_by_enemy_type.get(enemy_type, 0))
	var now: int = Time.get_ticks_msec()
	var window_msec: int = roundi(maxf(config.combo_start_window, 0.0) * 1000.0)
	if _combo_kills > 0:
		_combo_kills += 1
	elif _last_kill_msec >= 0 and now - _last_kill_msec <= window_msec:
		_combo_kills = 2
	_last_kill_msec = now
	if _combo_kills > 0:
		_combo_timer.start(maxf(config.combo_expire_time, 0.01))
		combo_changed.emit(_combo_kills, get_multiplier())
	_add(roundi(float(base) * get_multiplier()))


func _reset_combo() -> void:
	_last_kill_msec = -1
	if _combo_kills == 0:
		return
	_combo_kills = 0
	_combo_timer.stop()
	combo_changed.emit(0, 1.0)


func _on_player_damaged(_amount: float, _source: Vector3) -> void:
	_reset_combo()


func _on_round_ended(round_number: int, _elapsed: float, bonus_score: int, _shards: int) -> void:
	_add(bonus_score + config.round_clear_points_per_round * maxi(round_number, 0))


func _on_faith_collected(count: int) -> void:
	_add(config.faith_orb_points * maxi(count, 0))


func _on_item_purchased(item: Resource, _new_level: int, _weapon_slot: int) -> void:
	if item is FaithPowerData:
		_add(config.faith_power_level_points)


func _on_escape_started(round_number: int) -> void:
	if _finished:
		return
	_reset_combo()
	_final_round = round_number
	_best_before = SaveManager.best_score
	_finished = true
	SaveManager.record_run_result(_score, round_number)
