class_name AvariciaBoulderAttack
extends BossAttack
## Peñasco rodante (Avaricia, GDD §7.3): empuja una roca de oro que rueda y rebota por la arena.

const LINE_LENGTH: float = 16.0


func _choose_target(player: Node3D) -> Vector3:
	if player == null or not is_instance_valid(player):
		return enemy.global_position + Vector3.FORWARD * LINE_LENGTH
	var flat: Vector3 = player.global_position - enemy.global_position
	flat.y = 0.0
	if flat.length_squared() < 0.0001:
		return enemy.global_position + Vector3.FORWARD * LINE_LENGTH
	return enemy.global_position + flat.normalized() * LINE_LENGTH


func _telegraph() -> void:
	var data := cfg as AvariciaBoulderData
	var width: float = (data.boulder_radius * 2.0) if data != null else 2.5
	(
		TelegraphMarker
		. spawn_line(
			enemy.get_tree(),
			enemy.global_position,
			_target,
			width,
			cfg.telegraph_seconds,
			cfg.marker_color,
		)
	)


func _execute(player: Node3D) -> void:
	enemy.trigger_ability_attack_anim(0.5)
	var data := cfg as AvariciaBoulderData
	var speed: float = data.boulder_speed if data != null else 12.0
	var radius: float = data.boulder_radius if data != null else 1.25
	var duration: float = data.boulder_duration if data != null else 7.0
	var max_bounces: int = data.max_bounces if data != null else 5
	var color: Color = data.boulder_color if data != null else Color(0.95, 0.78, 0.2, 1.0)
	var dir: Vector3 = _target - enemy.global_position
	dir.y = 0.0
	if dir.length_squared() < 0.0001:
		dir = Vector3.FORWARD
	else:
		dir = dir.normalized()
	(
		AvariciaBoulder
		. spawn(
			enemy.get_tree(),
			enemy.global_position + dir * (radius + 1.0),
			dir,
			speed,
			radius,
			duration,
			max_bounces,
			cfg.damage * enemy.get_damage_multiplier(),
			color,
			player,
		)
	)
