class_name TraicionTraitorStabAttack
extends BossAttack
## Puñalada traidora (Traición, GDD §7.3): vuelve invisibles a enemigos de la horda que explotan
## al acercarse al jugador.

var _cloaked: Array[Enemy] = []
var _cloak_left: float = 0.0


func cancel() -> void:
	super.cancel()
	_uncloak_all()


func on_boss_died() -> void:
	_uncloak_all()


func _choose_target(_player: Node3D) -> Vector3:
	return enemy.global_position


func _telegraph() -> void:
	TelegraphMarker.spawn_circle(
		enemy.get_tree(), enemy.global_position, cfg.radius, cfg.telegraph_seconds, cfg.marker_color
	)


func _execute(_player: Node3D) -> void:
	enemy.trigger_ability_attack_anim(0.45)
	_uncloak_all()
	var data := cfg as TraicionTraitorStabData
	var max_n: int = maxi(data.max_affected, 1) if data != null else 3
	_cloak_left = data.cloak_duration if data != null else 5.5
	for raw: Node in EnemyManager.get_enemies():
		var other := raw as Enemy
		if other == null or other == enemy or other.is_dead():
			continue
		if other.data != null and other.data.is_boss:
			continue
		other.visible = false
		_cloaked.append(other)
		if _cloaked.size() >= max_n:
			break


func _step_active(delta: float, player: Node3D) -> bool:
	if _cloaked.is_empty():
		return false
	_cloak_left -= delta
	var data := cfg as TraicionTraitorStabData
	var trig_r: float = data.trigger_radius if data != null else 2.2
	var expl_r: float = data.explosion_radius if data != null else 3.5
	var idx: int = _cloaked.size() - 1
	while idx >= 0:
		var other: Enemy = _cloaked[idx]
		if not is_instance_valid(other) or other.is_dead():
			_cloaked.remove_at(idx)
		elif player != null and is_instance_valid(player):
			var diff: Vector3 = player.global_position - other.global_position
			diff.y = 0.0
			if diff.length() <= trig_r:
				_cloaked.remove_at(idx)
				other.visible = true
				ExplosionFx.spawn(enemy.get_tree(), other.global_position, expl_r)
				if diff.length() <= expl_r:
					_damage_player(player, cfg.damage)
				other.take_damage(other.get_max_health() * 10.0, false, true)
		idx -= 1
	if _cloak_left <= 0.0:
		_uncloak_all()
		return false
	return not _cloaked.is_empty()


func _uncloak_all() -> void:
	for other: Enemy in _cloaked:
		if is_instance_valid(other):
			other.visible = true
	_cloaked.clear()
