class_name FallenAngelAbility
extends WeaponAbility
## Ángel Caído (Guadaña Caída, GDD §6.4): Zahariel salta, cae en picado y, al tocar el suelo,
## suelta una onda de choque que daña y empuja a los enemigos alrededor.

enum Phase { NONE, RISING, DIVING }

var _cfg: FallenAngelAbilityData
var _phase: Phase = Phase.NONE
var _phase_time: float = 0.0
var _air_time: float = 0.0


func _setup() -> void:
	_cfg = data as FallenAngelAbilityData
	if _cfg == null:
		push_error("FallenAngelAbility necesita FallenAngelAbilityData")
	set_physics_process(false)


func _activate() -> bool:
	var player := _get_player()
	if _cfg == null or player == null or not player.is_on_floor() or player.is_stunned():
		return false
	_active = true
	_phase = Phase.RISING
	_phase_time = 0.0
	_air_time = 0.0
	player.set_vertical_speed(_cfg.jump_speed)
	set_physics_process(true)
	_start_cooldown()
	return true


func _physics_process(delta: float) -> void:
	var player := _get_player()
	if _phase == Phase.NONE or player == null:
		_finish()
		return
	# Sin ataques normales mientras salta y cae.
	weapon.lock_attack(0.1)
	_phase_time += delta
	_air_time += delta
	if _air_time >= _cfg.max_air_seconds:
		_finish()
		return
	if _phase == Phase.RISING:
		if _phase_time >= _cfg.rise_seconds:
			_phase = Phase.DIVING
			_phase_time = 0.0
		return
	if player.is_on_floor():
		_impact(player)
		_finish()
		return
	player.set_vertical_speed(-_cfg.dive_speed)


func _impact(player: Player) -> void:
	weapon.play_ability_motion()
	var feet: Vector3 = player.global_position + Vector3.UP * 0.15
	AbilityFx.spawn_ring(get_tree(), feet, _cfg.radius, _cfg.ring_color, _cfg.ring_seconds)
	player.add_camera_punch(1.6)
	player.add_camera_shake(1.0, 0.35)
	var origin: Vector3 = player.global_position + Vector3.UP * TARGET_HEIGHT
	var hit_any: bool = false
	for raw: Variant in _query_enemies(origin, _cfg.radius):
		if not is_instance_valid(raw):
			continue
		var enemy := raw as Enemy
		if not _damage_enemy(enemy, _cfg.damage):
			var away: Vector3 = enemy.global_position - player.global_position
			away.y = 0.0
			if away.length_squared() > 0.0001:
				enemy.apply_impulse(away.normalized() * _cfg.knockback)
		hit_any = true
	if hit_any:
		Enemy._trigger_hit_stop(get_tree(), 0.07, 0.9, false)


func _finish() -> void:
	_phase = Phase.NONE
	set_physics_process(false)
	if _active:
		_active = false
		_emit_state()


## Al guardar el arma en el aire, la caída se corta (sin onda).
func cancel() -> void:
	_phase = Phase.NONE
	set_physics_process(false)
	super.cancel()


func prewarm(pos: Vector3) -> void:
	if _cfg != null:
		AbilityFx.prewarm(get_tree(), pos, _cfg.ring_color)
