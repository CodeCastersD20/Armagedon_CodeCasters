class_name Kamikaze
extends EnemyAbility
## Kamikaze (#9): corre más rápido y explota al llegar. Su explosión daña a otros enemigos
## con `enemy_damage_factor` del daño al jugador.
## Al entrar en `warning_range` suena una mecha en 3D desde el enemigo (se oye de dónde viene)
## y una luz parpadea sobre él; el tono y el parpadeo se aceleran conforme se acerca.

const LIGHT_HEIGHT: float = 1.2

var _warning: AudioStreamPlayer3D
var _light: OmniLight3D
var _blink_phase: float = 0.0


func _on_setup() -> void:
	enemy.speed_scale *= cfg.speed_multiplier
	if cfg.warning_range <= 0.0:
		return
	enemy.died.connect(_on_enemy_died)
	if cfg.warning_light_energy > 0.0:
		_light = OmniLight3D.new()
		_light.light_color = cfg.warning_light_color
		_light.omni_range = cfg.warning_light_range
		_light.light_energy = 0.0
		_light.shadow_enabled = false
		_light.position = Vector3.UP * LIGHT_HEIGHT
		_light.visible = false
		enemy.add_child.call_deferred(_light)
	if cfg.warning_sound == null:
		return
	_warning = AudioStreamPlayer3D.new()
	_warning.stream = cfg.warning_sound
	_warning.bus = AudioManager.BUS_SFX
	_warning.volume_db = cfg.warning_volume_db
	_warning.max_distance = cfg.warning_range * 2.0
	_warning.unit_size = maxf(cfg.warning_range * 0.5, 0.01)
	_warning.finished.connect(_on_warning_finished)
	enemy.add_child.call_deferred(_warning)


func step(delta: float, player: Node3D) -> bool:
	if player == null or not is_instance_valid(player):
		_stop_warning()
		return false
	var distance: float = _flat_distance(player)
	_update_warning(distance, delta)
	if distance > enemy.data.contact_range:
		return false
	_explode(player)
	return true


func _update_warning(distance: float, delta: float) -> void:
	if cfg.warning_range <= 0.0:
		return
	if distance > cfg.warning_range or enemy.is_dead():
		_stop_warning()
		return
	var closeness: float = 1.0 - clampf(distance / maxf(cfg.warning_range, 0.01), 0.0, 1.0)
	if _warning != null and _warning.is_inside_tree():
		_warning.pitch_scale = lerpf(cfg.warning_pitch_far, cfg.warning_pitch_near, closeness)
		if not _warning.playing:
			_warning.play()
	if _light != null and _light.is_inside_tree():
		var rate: float = lerpf(cfg.warning_blink_far, cfg.warning_blink_near, closeness)
		_blink_phase = fmod(_blink_phase + delta * rate, 1.0)
		_light.visible = true
		_light.light_energy = cfg.warning_light_energy if _blink_phase < 0.5 else 0.0


func _stop_warning() -> void:
	if _warning != null and _warning.playing:
		_warning.stop()
	if _light != null and _light.visible:
		_light.visible = false
		_blink_phase = 0.0


## La mecha se repite mientras siga en rango (el .ogg no trae bucle en la importación).
func _on_warning_finished() -> void:
	if not enemy.is_dead():
		_warning.play()


func _on_enemy_died(_who: Node) -> void:
	_stop_warning()


func _explode(player: Node3D) -> void:
	_stop_warning()
	var damage: float = cfg.damage * enemy.get_damage_multiplier()
	var origin: Vector3 = enemy.global_position
	ExplosionFx.spawn(enemy.get_tree(), origin, cfg.radius)
	if origin.distance_to(player.global_position) <= cfg.radius:
		if player.has_method("take_damage"):
			player.call("take_damage", damage, origin)
		_push_player(player, origin)
	for other: Node in enemy.get_tree().get_nodes_in_group("enemies"):
		var victim := other as Enemy
		if victim == null or victim == enemy or victim.is_dead():
			continue
		if origin.distance_to(victim.global_position) <= cfg.radius:
			victim.take_damage(damage * cfg.enemy_damage_factor)
	enemy.die()


func _push_player(player: Node3D, origin: Vector3) -> void:
	var away: Vector3 = player.global_position - origin
	away.y = 0.0
	if away.length_squared() < 0.0001:
		away = player.global_basis.z
		away.y = 0.0
	if cfg.knockback_speed > 0.0 and player.has_method("apply_knockback"):
		player.call("apply_knockback", away.normalized() * cfg.knockback_speed)
	if cfg.camera_shake_strength > 0.0 and player.has_method("add_camera_shake"):
		player.call("add_camera_shake", cfg.camera_shake_strength, cfg.camera_shake_duration)
