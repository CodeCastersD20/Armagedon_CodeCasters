class_name GulaDevourAttack
extends BossAttack
## Devorar (Gula, GDD §7.3): se come a enemigos de la horda cercanos para curarse y crecer.


func _choose_target(_player: Node3D) -> Vector3:
	return enemy.global_position


func _telegraph() -> void:
	TelegraphMarker.spawn_circle(
		enemy.get_tree(), enemy.global_position, cfg.radius, cfg.telegraph_seconds, cfg.marker_color
	)


func _execute(_player: Node3D) -> void:
	enemy.trigger_ability_attack_anim(0.5)
	var data := cfg as GulaDevourData
	var max_count: int = maxi(data.max_devour_count, 1) if data != null else 3
	var heal_frac: float = data.heal_fraction_per_enemy if data != null else 0.08
	var grow_factor: float = data.grow_factor_per_enemy if data != null else 1.06
	var max_scale: float = data.max_visual_scale if data != null else 2.4
	var radius_sq: float = cfg.radius * cfg.radius
	var devoured: int = 0
	var all_enemies: Array[Node] = EnemyManager.get_enemies()
	var snapshot: Array[Enemy] = []
	for raw: Node in all_enemies:
		var other := raw as Enemy
		if other == null or other == enemy or other.is_dead():
			continue
		if other.data != null and other.data.is_boss:
			continue
		var diff: Vector3 = other.global_position - enemy.global_position
		diff.y = 0.0
		if diff.length_squared() <= radius_sq:
			snapshot.append(other)
			if snapshot.size() >= max_count:
				break
	for prey: Enemy in snapshot:
		if not is_instance_valid(prey) or prey.is_dead():
			continue
		prey.take_damage(prey.get_max_health() * 10.0, false, true)
		devoured += 1
	if devoured > 0:
		enemy.heal(enemy.get_max_health() * heal_frac * float(devoured))
		for _i: int in range(devoured):
			enemy.grow(grow_factor, max_scale)
