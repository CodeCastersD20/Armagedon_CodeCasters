class_name GulaThreeHeadsAttack
extends BossAttack
## Tres cabezas (Gula, GDD §7.3): tres mordidas en cono seguidas, cada una hacia donde esté el
## jugador en ese momento.

var _bites_left: int = 0
var _wait_left: float = 0.0
var _bite_dir: Vector3 = Vector3.FORWARD


func _choose_target(player: Node3D) -> Vector3:
	_aim_toward(player)
	return enemy.global_position + _bite_dir * cfg.radius


func _telegraph() -> void:
	_spawn_bite_telegraph(cfg.telegraph_seconds)


func _execute(player: Node3D) -> void:
	var data := cfg as GulaThreeHeadsData
	var total_bites: int = maxi(data.bite_count, 1) if data != null else 3
	_do_bite(player)
	_bites_left = total_bites - 1
	if _bites_left > 0:
		var interval: float = data.bite_interval if data != null else 0.65
		_wait_left = interval
		_aim_toward(player)
		_spawn_bite_telegraph(interval)


func _step_active(delta: float, player: Node3D) -> bool:
	if _bites_left <= 0:
		return false
	enemy.velocity.x = 0.0
	enemy.velocity.z = 0.0
	_face(player)
	_wait_left -= delta
	if _wait_left > 0.0:
		return true
	_do_bite(player)
	_bites_left -= 1
	if _bites_left <= 0:
		return false
	var data := cfg as GulaThreeHeadsData
	var interval: float = data.bite_interval if data != null else 0.65
	_wait_left = interval
	_aim_toward(player)
	_spawn_bite_telegraph(interval)
	return true


func _aim_toward(player: Node3D) -> void:
	if player == null or not is_instance_valid(player):
		_bite_dir = -enemy.global_basis.z
		_bite_dir.y = 0.0
	else:
		_bite_dir = player.global_position - enemy.global_position
		_bite_dir.y = 0.0
	if _bite_dir.length_squared() < 0.0001:
		_bite_dir = Vector3.FORWARD
	else:
		_bite_dir = _bite_dir.normalized()


func _spawn_bite_telegraph(seconds: float) -> void:
	var data := cfg as GulaThreeHeadsData
	var half_deg: float = data.cone_half_angle_deg if data != null else 38.0
	var width: float = maxf(2.0 * cfg.radius * sin(deg_to_rad(half_deg)), 1.2)
	(
		TelegraphMarker
		. spawn_line(
			enemy.get_tree(),
			enemy.global_position,
			enemy.global_position + _bite_dir * cfg.radius,
			width,
			seconds,
			cfg.marker_color,
		)
	)


func _do_bite(player: Node3D) -> void:
	enemy.trigger_ability_attack_anim(0.35)
	if player == null or not is_instance_valid(player):
		return
	var diff: Vector3 = player.global_position - enemy.global_position
	diff.y = 0.0
	var dist: float = diff.length()
	if dist > cfg.radius:
		return
	if dist < 0.05:
		_damage_player(player, cfg.damage)
		return
	var data := cfg as GulaThreeHeadsData
	var half_deg: float = data.cone_half_angle_deg if data != null else 38.0
	if _bite_dir.dot(diff / dist) >= cos(deg_to_rad(half_deg)):
		_damage_player(player, cfg.damage)
