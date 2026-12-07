class_name JudgmentAbility
extends WeaponAbility
## Juicio (Guadaña Angelical, GDD §6.4): a los enemigos del frente (hasta `max_targets`, los más
## cercanos primero) les cae un rayo de luz con daño fijo. Sin objetivos no se gasta.

var _cfg: JudgmentAbilityData


func _setup() -> void:
	_cfg = data as JudgmentAbilityData
	if _cfg == null:
		push_error("JudgmentAbility necesita JudgmentAbilityData")


func _activate() -> bool:
	var camera := _get_camera()
	if _cfg == null or camera == null:
		return false
	var origin: Vector3 = camera.global_position
	var targets: Array = _query_enemies(origin, _cfg.reach, flat_forward(camera), _cfg.cone_degrees)
	if targets.is_empty():
		return false
	weapon.play_ability_motion()
	var count: int = mini(targets.size(), maxi(_cfg.max_targets, 1))
	for i: int in count:
		var enemy := targets[i] as Enemy
		if enemy == null or not is_instance_valid(enemy):
			continue
		AbilityFx.spawn_beam(
			get_tree(),
			enemy.global_position,
			_cfg.beam_height,
			_cfg.beam_radius,
			_cfg.beam_color,
			_cfg.beam_seconds
		)
		_damage_enemy(enemy, _cfg.damage)
	var player := _get_player()
	if player != null:
		player.add_camera_shake(0.8, 0.3)
	Enemy._trigger_hit_stop(get_tree(), 0.06, 0.85, false)
	_start_cooldown()
	return true


func prewarm(pos: Vector3) -> void:
	if _cfg != null:
		AbilityFx.prewarm(get_tree(), pos, _cfg.beam_color)
