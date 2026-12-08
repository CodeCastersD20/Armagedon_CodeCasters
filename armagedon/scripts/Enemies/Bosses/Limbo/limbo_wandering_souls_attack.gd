class_name LimboWanderingSoulsAttack
extends BossAttack
## Almas en pena (Limbo, GDD §7.3): suelta almas lentas que flotan hacia el jugador y explotan
## al tocarlo; se pueden destruir a tiros.


func _choose_target(_player: Node3D) -> Vector3:
	return enemy.global_position


func _telegraph() -> void:
	TelegraphMarker.spawn_circle(
		enemy.get_tree(), enemy.global_position, cfg.radius, cfg.telegraph_seconds, cfg.marker_color
	)


func _execute(player: Node3D) -> void:
	enemy.trigger_ability_attack_anim(0.45)
	var data := cfg as LimboWanderingSoulsData
	var count: int = maxi(data.soul_count, 1) if data != null else 4
	var hp: float = data.soul_hp if data != null else 35.0
	var speed: float = data.soul_speed if data != null else 4.2
	var lifetime: float = data.soul_lifetime if data != null else 9.0
	var touch_r: float = data.soul_touch_radius if data != null else 1.1
	var expl_r: float = data.explosion_radius if data != null else 3.2
	var ring_r: float = data.spawn_ring_radius if data != null else 2.6
	var color: Color = data.soul_color if data != null else Color(0.5, 0.85, 1.0, 0.9)
	var scaled_dmg: float = cfg.damage * enemy.get_damage_multiplier()
	var tree: SceneTree = enemy.get_tree()
	var base_angle: float = randf() * TAU
	for i: int in range(count):
		var angle: float = base_angle + (TAU * float(i)) / float(count)
		var offset := Vector3(cos(angle) * ring_r, 1.4, sin(angle) * ring_r)
		(
			LimboSoul
			. spawn(
				tree,
				enemy.global_position + offset,
				player,
				hp,
				speed,
				lifetime,
				touch_r,
				expl_r,
				scaled_dmg,
				color,
			)
		)
