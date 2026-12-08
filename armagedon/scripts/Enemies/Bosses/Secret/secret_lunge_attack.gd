class_name SecretLungeAttack
extends BossAttack
## Embestida (jefe secreto, GDD §7.4): marca una línea hacia el jugador y carga por ella.

var _dir: Vector3 = Vector3.FORWARD
var _travelled: float = 0.0
var _hit: bool = false


func cancel() -> void:
	super.cancel()
	_clear_animation()


func _choose_target(player: Node3D) -> Vector3:
	var data := _data()
	var dist: float = data.distance if data != null else 9.0
	_dir = -enemy.global_basis.z
	if player != null and is_instance_valid(player):
		_dir = player.global_position - enemy.global_position
	_dir.y = 0.0
	_dir = _dir.normalized() if _dir.length_squared() > 0.0001 else Vector3.FORWARD
	return enemy.global_position + _dir * dist


func _telegraph() -> void:
	var data := _data()
	TelegraphMarker.spawn_line(
		enemy.get_tree(),
		enemy.global_position,
		_target,
		data.line_width if data != null else 2.0,
		cfg.telegraph_seconds,
		cfg.marker_color
	)


func _execute(_player: Node3D) -> void:
	_travelled = 0.0
	_hit = false
	var data := _data()
	if data != null and data.animation != "":
		enemy.override_animation = data.animation
	else:
		enemy.trigger_ability_attack_anim(0.6)
	enemy.face_direction(_dir)


func _step_active(delta: float, player: Node3D) -> bool:
	var data := _data()
	var speed: float = data.speed if data != null else 16.0
	var dist: float = data.distance if data != null else 9.0
	if _travelled >= dist or (enemy.get_slide_collision_count() > 0 and _travelled > 0.5):
		enemy.velocity.x = 0.0
		enemy.velocity.z = 0.0
		_clear_animation()
		return false
	enemy.velocity.x = _dir.x * speed
	enemy.velocity.z = _dir.z * speed
	_travelled += speed * delta
	if not _hit and player != null and is_instance_valid(player):
		var diff: Vector3 = player.global_position - enemy.global_position
		diff.y = 0.0
		if diff.length() <= (data.hit_radius if data != null else 1.6):
			_hit = true
			_damage_player(player, cfg.damage)
	return true


func _clear_animation() -> void:
	var data := _data()
	if data != null and data.animation != "" and enemy.override_animation == data.animation:
		enemy.override_animation = ""


func _data() -> SecretLungeData:
	return cfg as SecretLungeData
