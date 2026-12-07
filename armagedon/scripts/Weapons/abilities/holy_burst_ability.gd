class_name HolyBurstAbility
extends WeaponAbility
## Ráfaga Sagrada (Subfusil, GDD §6.4): durante `duration_seconds` las balas no tienen dispersión
## y atraviesan `pierce_bonus` enemigos extra (Weapon.set_ability_fire_bonus()). El enfriamiento
## empieza al terminar. Al guardar el arma, el efecto se corta. Su `.tres` usa
## `attack_lock_seconds = 0` para poder disparar en cuanto se activa.

var _cfg: HolyBurstAbilityData
var _time_left: float = 0.0


func _setup() -> void:
	_cfg = data as HolyBurstAbilityData
	if _cfg == null:
		push_error("HolyBurstAbility necesita HolyBurstAbilityData")


func _activate() -> bool:
	var player := _get_player()
	if _cfg == null or player == null:
		return false
	_active = true
	_time_left = maxf(_cfg.duration_seconds, 0.1)
	weapon.set_ability_fire_bonus(_cfg.pierce_bonus, true)
	AbilityFx.spawn_ring(
		get_tree(),
		player.global_position + Vector3.UP * 0.2,
		2.5,
		_cfg.ring_color,
		_cfg.ring_seconds
	)
	player.add_camera_punch(0.8)
	return true


func tick(delta: float) -> void:
	super.tick(delta)
	if not _active:
		return
	_time_left -= delta
	if _time_left <= 0.0:
		_end_effect()
		_start_cooldown()


func _end_effect() -> void:
	weapon.set_ability_fire_bonus(0, false)
	_active = false
	_emit_state()


func cancel() -> void:
	if _active:
		_end_effect()
		_start_cooldown()
	super.cancel()


func prewarm(pos: Vector3) -> void:
	if _cfg != null:
		AbilityFx.prewarm(get_tree(), pos, _cfg.ring_color)
