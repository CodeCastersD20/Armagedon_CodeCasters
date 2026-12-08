class_name FraudeStealWeaponAttack
extends BossAttack
## Robar arma (Fraude, GDD §7.3): quita el arma equipada unos segundos; obliga a usar la otra.


func _choose_target(player: Node3D) -> Vector3:
	return player.global_position if player != null else enemy.global_position


func _telegraph() -> void:
	TelegraphMarker.spawn_circle(
		enemy.get_tree(), enemy.global_position, cfg.radius, cfg.telegraph_seconds, cfg.marker_color
	)


func _execute(player: Node3D) -> void:
	enemy.trigger_ability_attack_anim(0.5)
	if player == null or not is_instance_valid(player):
		return
	var diff: Vector3 = player.global_position - enemy.global_position
	diff.y = 0.0
	if diff.length() <= cfg.radius:
		_damage_player(player, cfg.damage)
		var wm: Node = enemy.get_tree().get_first_node_in_group("weapon_manager")
		if wm != null and wm.has_method("lock_current_weapon"):
			var data := cfg as FraudeStealWeaponData
			wm.call("lock_current_weapon", data.steal_duration if data != null else 5.0)


func on_boss_died() -> void:
	if enemy == null or not enemy.is_inside_tree():
		return
	var wm: Node = enemy.get_tree().get_first_node_in_group("weapon_manager")
	if wm != null and wm.has_method("unlock_stolen_weapon"):
		wm.call("unlock_stolen_weapon")
