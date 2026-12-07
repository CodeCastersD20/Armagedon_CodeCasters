class_name LujuriaCharmAttack
extends BossAttack
## Encanto (Lujuria, GDD §7.3): lanza un proyectil que, si impacta, invierte los controles 2–3 s.

const LINE_LENGTH: float = 16.0
const LINE_WIDTH: float = 1.0
const LAUNCH_HEIGHT: float = 1.5


func _choose_target(player: Node3D) -> Vector3:
	if player == null or not is_instance_valid(player):
		return enemy.global_position + enemy.global_basis.z * LINE_LENGTH
	var flat: Vector3 = player.global_position - enemy.global_position
	flat.y = 0.0
	if flat.length_squared() < 0.0001:
		return enemy.global_position + Vector3.FORWARD * LINE_LENGTH
	return enemy.global_position + flat.normalized() * LINE_LENGTH


func _telegraph() -> void:
	(
		TelegraphMarker
		. spawn_line(
			enemy.get_tree(),
			enemy.global_position,
			_target,
			LINE_WIDTH,
			cfg.telegraph_seconds,
			cfg.marker_color,
		)
	)


func _execute(player: Node3D) -> void:
	enemy.trigger_ability_attack_anim(0.45)
	var data := cfg as LujuriaCharmData
	var speed: float = data.projectile_speed if data != null else 14.0
	var invert_s: float = data.invert_seconds if data != null else 2.5
	var hit_r: float = data.hit_radius if data != null else 0.85
	var color: Color = data.projectile_color if data != null else Color(1.0, 0.3, 0.75, 0.95)
	var from: Vector3 = enemy.global_position + Vector3.UP * LAUNCH_HEIGHT
	var aim: Vector3 = _target + Vector3.UP * 1.0
	if player != null and is_instance_valid(player):
		aim = player.global_position + Vector3.UP * 1.0
	var dir: Vector3 = aim - from
	if dir.length_squared() < 0.0001:
		dir = Vector3.FORWARD
	else:
		dir = dir.normalized()
	(
		LujuriaCharmProjectile
		. launch(
			enemy.get_tree(),
			from,
			dir * speed,
			cfg.damage * enemy.get_damage_multiplier(),
			invert_s,
			hit_r,
			color,
			player,
		)
	)
