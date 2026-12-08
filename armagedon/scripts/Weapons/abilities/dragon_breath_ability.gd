class_name DragonBreathAbility
extends WeaponAbility
## Bala de Dragón (Escopeta, GDD §6.4): un disparo que suelta un cono de fuego delante: daño fijo
## a todo lo que esté dentro y empuje hacia fuera (opcionalmente, quemado).

var _cfg: DragonBreathAbilityData


func _setup() -> void:
	_cfg = data as DragonBreathAbilityData
	if _cfg == null:
		push_error("DragonBreathAbility necesita DragonBreathAbilityData")


func _activate() -> bool:
	var camera := _get_camera()
	var player := _get_player()
	if _cfg == null or camera == null or player == null:
		return false
	var origin: Vector3 = camera.global_position
	var aim: Vector3 = -camera.global_basis.z
	weapon.play_ability_motion()
	AbilityFx.spawn_cone(
		get_tree(),
		origin - camera.global_basis.y * 0.25 + aim * 0.4,
		aim,
		_cfg.reach,
		_cfg.cone_degrees * 0.5,
		_cfg.cone_color,
		_cfg.cone_seconds
	)
	player.add_camera_punch(1.4)
	player.add_camera_shake(0.7, 0.25)
	var forward: Vector3 = flat_forward(camera)
	for raw: Variant in _query_enemies(origin, _cfg.reach, forward, _cfg.cone_degrees):
		if not is_instance_valid(raw):
			continue
		var enemy := raw as Enemy
		if _damage_enemy(enemy, _cfg.damage):
			continue
		var away: Vector3 = enemy.global_position - player.global_position
		away.y = 0.0
		if away.length_squared() > 0.0001:
			enemy.apply_impulse(away.normalized() * _cfg.knockback)
		if _cfg.burn_seconds > 0.0:
			enemy.apply_burn(_cfg.burn_dps, _cfg.burn_seconds)
	_start_cooldown()
	return true


func prewarm(pos: Vector3) -> void:
	if _cfg != null:
		AbilityFx.prewarm(get_tree(), pos, _cfg.cone_color)
