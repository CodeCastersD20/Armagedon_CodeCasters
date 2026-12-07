class_name IraRageWavesAttack
extends BossAttack
## Ondas de rabia (Ira y Pereza, GDD §7.3): pisotones con anillos expansivos en serie que hay que
## saltar uno tras otro. Reutiliza BossShockwaveRing.

var _waves_left: int = 0
var _wait_left: float = 0.0


func _choose_target(_player: Node3D) -> Vector3:
	return enemy.global_position


func _telegraph() -> void:
	TelegraphMarker.spawn_circle(
		enemy.get_tree(), enemy.global_position, cfg.radius, cfg.telegraph_seconds, cfg.marker_color
	)


func _execute(player: Node3D) -> void:
	var data := cfg as IraRageWavesData
	var total: int = maxi(data.wave_count, 1) if data != null else 3
	_spawn_wave(player)
	_waves_left = total - 1
	_wait_left = data.wave_interval if data != null else 0.75


func _step_active(delta: float, player: Node3D) -> bool:
	if _waves_left <= 0:
		return false
	enemy.velocity.x = 0.0
	enemy.velocity.z = 0.0
	_face(player)
	_wait_left -= delta
	if _wait_left > 0.0:
		return true
	_spawn_wave(player)
	_waves_left -= 1
	if _waves_left <= 0:
		return false
	var data := cfg as IraRageWavesData
	_wait_left = data.wave_interval if data != null else 0.75
	return true


func _spawn_wave(player: Node3D) -> void:
	enemy.trigger_ability_attack_anim(0.4)
	var data := cfg as IraRageWavesData
	var start_r: float = data.start_radius if data != null else 1.4
	var max_r: float = data.max_radius if data != null else 22.0
	var speed: float = data.expand_speed if data != null else 11.5
	var thickness: float = data.ring_thickness if data != null else 1.2
	var clearance: float = data.jump_clearance_height if data != null else 0.85
	var color: Color = data.ring_color if data != null else Color(1.0, 0.25, 0.1, 0.9)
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
