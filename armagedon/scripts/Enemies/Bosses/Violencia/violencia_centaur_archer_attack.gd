class_name ViolenciaCentaurArcherAttack
extends BossAttack
## Centauro arquero (Violencia, GDD §7.3): mantiene la distancia y lanza ráfagas de flechas.

const LAUNCH_HEIGHT: float = 1.6

var _bursts_left: int = 0
var _wait_left: float = 0.0


func _choose_target(player: Node3D) -> Vector3:
	if player == null or not is_instance_valid(player):
		return enemy.global_position + Vector3.FORWARD * 14.0
	var diff: Vector3 = player.global_position - enemy.global_position
	diff.y = 0.0
	if diff.length_squared() < 0.0001:
		return enemy.global_position + Vector3.FORWARD * 14.0
	return enemy.global_position + diff.normalized() * 16.0


func _telegraph() -> void:
	(
		TelegraphMarker
		. spawn_line(
			enemy.get_tree(),
			enemy.global_position,
			_target,
			1.4,
			cfg.telegraph_seconds,
			cfg.marker_color,
		)
	)


func _execute(player: Node3D) -> void:
	var data := cfg as ViolenciaCentaurArcherData
	var total: int = maxi(data.burst_count, 1) if data != null else 3
	_fire_burst(player)
	_bursts_left = total - 1
	_wait_left = data.burst_interval if data != null else 0.55


func _step_active(delta: float, player: Node3D) -> bool:
	if _bursts_left <= 0:
		return false
	_keep_distance(player)
	_wait_left -= delta
	if _wait_left > 0.0:
		return true
	_fire_burst(player)
	_bursts_left -= 1
	if _bursts_left <= 0:
		return false
	var data := cfg as ViolenciaCentaurArcherData
	_wait_left = data.burst_interval if data != null else 0.55
	return true


func _keep_distance(player: Node3D) -> void:
	if player == null or not is_instance_valid(player):
		enemy.velocity.x = 0.0
		enemy.velocity.z = 0.0
		return
	_face(player)
	var data := cfg as ViolenciaCentaurArcherData
	var pref: float = data.preferred_distance if data != null else 12.0
	var retreat: float = data.retreat_speed if data != null else 8.5
	var to_player: Vector3 = player.global_position - enemy.global_position
	to_player.y = 0.0
	var dist: float = to_player.length()
	if dist < pref - 2.0 and dist > 0.01:
		var back_dir: Vector3 = -(to_player / dist)
		enemy.velocity.x = back_dir.x * retreat
		enemy.velocity.z = back_dir.z * retreat
		enemy.move_and_slide()
	else:
		enemy.velocity.x = 0.0
		enemy.velocity.z = 0.0


func _fire_burst(player: Node3D) -> void:
	enemy.trigger_ability_attack_anim(0.35)
	var data := cfg as ViolenciaCentaurArcherData
	var count: int = maxi(data.arrows_per_burst, 1) if data != null else 3
	var spread: float = deg_to_rad(data.spread_angle_deg if data != null else 12.0)
	var speed: float = data.arrow_speed if data != null else 22.0
	var color: Color = data.arrow_color if data != null else Color(0.95, 0.25, 0.15, 1.0)
	var from: Vector3 = enemy.global_position + Vector3.UP * LAUNCH_HEIGHT
	var aim_dir := Vector3.FORWARD
	if player != null and is_instance_valid(player):
		var to_p: Vector3 = (player.global_position + Vector3.UP * 1.0) - from
		if to_p.length_squared() > 0.0001:
			aim_dir = to_p.normalized()
	var half: float = float(count - 1) * 0.5
	var scaled_dmg: float = cfg.damage * enemy.get_damage_multiplier()
	var tree: SceneTree = enemy.get_tree()
	for i: int in range(count):
		var dir: Vector3 = aim_dir.rotated(Vector3.UP, (float(i) - half) * spread)
		ViolenciaArrow.launch(tree, from, dir * speed, scaled_dmg, color, player)
