class_name LuciferHellSummaryAttack
extends BossAttack
## Resumen del Infierno (Lucifer, GDD §7.3): usa ataques de los distintos círculos en cadena.

var _pool: Array[BossAttack] = []
var _deck_idx: int = 0
var _remaining: int = 0
var _current_sub: BossAttack


func cancel() -> void:
	super.cancel()
	if _current_sub != null:
		_current_sub.cancel()
		_current_sub = null
	_remaining = 0


func on_boss_died() -> void:
	for sub: BossAttack in _pool:
		sub.on_boss_died()


func _choose_target(_player: Node3D) -> Vector3:
	_ensure_pool()
	return enemy.global_position


func _telegraph() -> void:
	TelegraphMarker.spawn_circle(
		enemy.get_tree(), enemy.global_position, cfg.radius, cfg.telegraph_seconds, cfg.marker_color
	)


func _execute(player: Node3D) -> void:
	_ensure_pool()
	if _pool.is_empty():
		return
	var data := cfg as LuciferHellSummaryData
	_remaining = maxi(data.sub_attack_count, 1) if data != null else 3
	_start_next_sub(player)


func _step_active(delta: float, player: Node3D) -> bool:
	if _current_sub == null:
		return false
	_current_sub.step(delta, player)
	if _current_sub.is_running():
		return true
	_current_sub = null
	_remaining -= 1
	if _remaining <= 0:
		return false
	_start_next_sub(player)
	return _current_sub != null


func _start_next_sub(player: Node3D) -> void:
	if _pool.is_empty():
		return
	if _deck_idx >= _pool.size():
		_pool.shuffle()
		_deck_idx = 0
	_current_sub = _pool[_deck_idx]
	_deck_idx += 1
	_current_sub.begin(player)


func _ensure_pool() -> void:
	if not _pool.is_empty():
		return
	var data := cfg as LuciferHellSummaryData
	if data == null:
		return
	for sub_data: BossAttackData in data.circle_attacks:
		if sub_data == null or sub_data.attack_script == null:
			continue
		var sub := sub_data.attack_script.new() as BossAttack
		if sub == null:
			continue
		sub.setup(enemy, sub_data)
		_pool.append(sub)
	_pool.shuffle()
	_deck_idx = 0
