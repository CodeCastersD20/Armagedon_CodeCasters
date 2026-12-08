class_name TraicionIcePrisonAttack
extends BossAttack
## Prisión de hielo (Traición, GDD §7.3): encierra al jugador en un bloque de hielo rompible.

var _active_prison: TraicionIcePrison


func _choose_target(player: Node3D) -> Vector3:
	return player.global_position if player != null else enemy.global_position


func _telegraph() -> void:
	TelegraphMarker.spawn_circle(
		enemy.get_tree(), _target, cfg.radius, cfg.telegraph_seconds, cfg.marker_color
	)


func _execute(player: Node3D) -> void:
	enemy.trigger_ability_attack_anim(0.5)
	if player == null or not is_instance_valid(player):
		return
	var diff: Vector3 = player.global_position - _target
	diff.y = 0.0
	if diff.length() <= cfg.radius:
		if _active_prison != null and is_instance_valid(_active_prison):
			_active_prison.recycle()
		var data := cfg as TraicionIcePrisonData
		_active_prison = TraicionIcePrison.spawn(
			enemy.get_tree(), player.global_position, data, player
		)
		if _active_prison != null and not _active_prison.broken.is_connected(_on_prison_broken):
			_active_prison.broken.connect(_on_prison_broken)


func on_boss_died() -> void:
	if _active_prison != null and is_instance_valid(_active_prison):
		_active_prison.recycle()
	_active_prison = null


func _on_prison_broken(prison: TraicionIcePrison) -> void:
	if _active_prison == prison:
		_active_prison = null
