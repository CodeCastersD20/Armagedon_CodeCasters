class_name HerejiaGroundFireAttack
extends BossAttack
## Fuego del suelo (Herejía, GDD §7.3): líneas de fuego que avanzan por el suelo hacia el jugador.

var _dirs: Array[Vector3] = []


func _choose_target(player: Node3D) -> Vector3:
	_dirs.clear()
	var base_dir := Vector3.FORWARD
	if player != null and is_instance_valid(player):
		var diff: Vector3 = player.global_position - enemy.global_position
		diff.y = 0.0
		if diff.length_squared() > 0.0001:
			base_dir = diff.normalized()
	var data := cfg as HerejiaGroundFireData
	var count: int = maxi(data.line_count, 1) if data != null else 3
	var spread: float = deg_to_rad(data.spread_angle_deg if data != null else 28.0)
	var half: float = float(count - 1) * 0.5
	for i: int in range(count):
		var offset: float = (float(i) - half) * spread
		_dirs.append(base_dir.rotated(Vector3.UP, offset).normalized())
	return enemy.global_position + base_dir * 10.0


func _telegraph() -> void:
	var tree: SceneTree = enemy.get_tree()
	var data := cfg as HerejiaGroundFireData
	var length: float = data.line_length if data != null else 20.0
	var width: float = data.wave_width if data != null else 1.6
	for dir: Vector3 in _dirs:
		(
			TelegraphMarker
			. spawn_line(
				tree,
				enemy.global_position,
				enemy.global_position + dir * length,
				width,
				cfg.telegraph_seconds,
				cfg.marker_color,
			)
		)


func _execute(player: Node3D) -> void:
	enemy.trigger_ability_attack_anim(0.45)
	var tree: SceneTree = enemy.get_tree()
	var data := cfg as HerejiaGroundFireData
	var speed: float = data.wave_speed if data != null else 11.0
	var length: float = data.line_length if data != null else 20.0
	var width: float = data.wave_width if data != null else 1.6
	var color: Color = data.flame_color if data != null else Color(1.0, 0.35, 0.08, 0.9)
	var scaled_dmg: float = cfg.damage * enemy.get_damage_multiplier()
	for dir: Vector3 in _dirs:
		HerejiaGroundFireWave.spawn(
			tree, enemy.global_position, dir, speed, length, width, scaled_dmg, color, player
		)
