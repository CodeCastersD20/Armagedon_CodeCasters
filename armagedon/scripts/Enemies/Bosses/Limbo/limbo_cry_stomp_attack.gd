class_name LimboCryStompAttack
extends BossAttack
## Golpe de llanto (Limbo, GDD §7.3): pisotón que lanza un anillo de almas por el suelo que hay
## que saltar.


func _choose_target(_player: Node3D) -> Vector3:
	return enemy.global_position


func _telegraph() -> void:
	TelegraphMarker.spawn_circle(
		enemy.get_tree(), enemy.global_position, cfg.radius, cfg.telegraph_seconds, cfg.marker_color
	)


func _execute(player: Node3D) -> void:
	enemy.trigger_ability_attack_anim(0.5)
	var data := cfg as LimboCryStompData
	var start_r: float = data.start_radius if data != null else 1.4
	var max_r: float = data.max_radius if data != null else 22.0
	var speed: float = data.expand_speed if data != null else 10.5
	var thickness: float = data.ring_thickness if data != null else 1.2
	var clearance: float = data.jump_clearance_height if data != null else 0.85
	var color: Color = data.ring_color if data != null else Color(0.55, 0.88, 1.0, 0.85)
	(
		BossShockwaveRing
		. spawn(
			enemy.get_tree(),
			enemy.global_position,
			start_r,
			max_r,
			speed,
			thickness,
			clearance,
			cfg.damage * enemy.get_damage_multiplier(),
			color,
			player,
		)
	)
