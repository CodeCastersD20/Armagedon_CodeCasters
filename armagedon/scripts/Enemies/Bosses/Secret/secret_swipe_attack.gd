class_name SecretSwipeAttack
extends BossAttack
## Zarpazo (jefe secreto, GDD §7.4): avisa con un círculo delante de él y golpea en cono.

var _active_left: float = 0.0


func cancel() -> void:
	super.cancel()
	_clear_animation()


func _choose_target(player: Node3D) -> Vector3:
	var reach: float = _data().reach if _data() != null else cfg.radius
	var dir: Vector3 = _dir_to(player)
	return enemy.global_position + dir * reach * 0.55


func _telegraph() -> void:
	var reach: float = _data().reach if _data() != null else cfg.radius
	TelegraphMarker.spawn_circle(
		enemy.get_tree(), _target, reach * 0.55, cfg.telegraph_seconds, cfg.marker_color
	)


func _execute(player: Node3D) -> void:
	var data := _data()
	_active_left = data.animation_seconds if data != null else 0.6
	if data != null and data.animation != "":
		enemy.override_animation = data.animation
	else:
		enemy.trigger_ability_attack_anim(_active_left)
	if player == null or not is_instance_valid(player):
		return
	var to_player: Vector3 = player.global_position - enemy.global_position
	to_player.y = 0.0
	var reach: float = data.reach if data != null else cfg.radius
	if to_player.length() > reach:
		return
	var forward: Vector3 = _target - enemy.global_position
	forward.y = 0.0
	var half_angle: float = deg_to_rad((data.cone_degrees if data != null else 110.0) * 0.5)
	if to_player.length() < 0.5 or forward.angle_to(to_player) <= half_angle:
		_damage_player(player, cfg.damage)


func _step_active(delta: float, _player: Node3D) -> bool:
	_active_left -= delta
	if _active_left > 0.0:
		enemy.velocity.x = 0.0
		enemy.velocity.z = 0.0
		return true
	_clear_animation()
	return false


func _clear_animation() -> void:
	var data := _data()
	if data != null and data.animation != "" and enemy.override_animation == data.animation:
		enemy.override_animation = ""


func _dir_to(player: Node3D) -> Vector3:
	var dir: Vector3 = -enemy.global_basis.z
	if player != null and is_instance_valid(player):
		dir = player.global_position - enemy.global_position
	dir.y = 0.0
	return dir.normalized() if dir.length_squared() > 0.0001 else Vector3.FORWARD


func _data() -> SecretSwipeData:
	return cfg as SecretSwipeData
