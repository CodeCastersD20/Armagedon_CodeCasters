class_name InfernalReapAbility
extends WeaponAbility
## Siega Ígnea (Guadaña Infernal, GDD §6.4): giro de 360° que golpea con daño fijo a todo lo que
## esté en `radius` y lo deja quemado (Enemy.apply_burn()).

var _cfg: InfernalReapAbilityData


func _setup() -> void:
	_cfg = data as InfernalReapAbilityData
	if _cfg == null:
		push_error("InfernalReapAbility necesita InfernalReapAbilityData")


func _activate() -> bool:
	var player := _get_player()
	var camera := _get_camera()
	if _cfg == null or player == null or camera == null:
		return false
	weapon.play_ability_motion()
	var feet: Vector3 = player.global_position + Vector3.UP * 0.2
	AbilityFx.spawn_ring(get_tree(), feet, _cfg.radius, _cfg.ring_color, _cfg.ring_seconds)
	var origin: Vector3 = player.global_position + Vector3.UP * TARGET_HEIGHT
	var hit_any: bool = false
	for raw: Variant in _query_enemies(origin, _cfg.radius):
		if not is_instance_valid(raw):
			continue
		var enemy := raw as Enemy
		if not _damage_enemy(enemy, _cfg.damage):
			enemy.apply_burn(_cfg.burn_dps, _cfg.burn_seconds)
		hit_any = true
	player.add_camera_shake(0.6, 0.25)
	if hit_any:
		Enemy._trigger_hit_stop(get_tree(), 0.05, 0.85, false)
	_start_cooldown()
	return true


func prewarm(pos: Vector3) -> void:
	if _cfg != null:
		AbilityFx.prewarm(get_tree(), pos, _cfg.ring_color)
