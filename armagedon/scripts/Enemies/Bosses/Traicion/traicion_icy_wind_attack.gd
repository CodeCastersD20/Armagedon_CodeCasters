class_name TraicionIcyWindAttack
extends BossAttack
## Viento helado (Traición, GDD §7.3): ráfagas que ralentizan al jugador y lo empujan hacia atrás.

const LINE_LENGTH: float = 14.0
const LINE_OFFSET: float = 3.2

var _wind_dir: Vector3 = Vector3.FORWARD
var _wind_left: float = 0.0
var _origin: Vector3 = Vector3.ZERO


func _choose_target(player: Node3D) -> Vector3:
	_origin = player.global_position if player != null else enemy.global_position
	var diff: Vector3 = _origin - enemy.global_position
	diff.y = 0.0
	_wind_dir = diff.normalized() if diff.length_squared() > 0.0001 else Vector3.FORWARD
	return _origin


func _telegraph() -> void:
	var tree: SceneTree = enemy.get_tree()
	var perp := Vector3(-_wind_dir.z, 0.0, _wind_dir.x)
	var half: Vector3 = _wind_dir * (LINE_LENGTH * 0.5)
	for lane: int in [-1, 0, 1]:
		var center: Vector3 = _origin + perp * (float(lane) * LINE_OFFSET)
		TelegraphMarker.spawn_line(
			tree, center - half, center + half, 0.9, cfg.telegraph_seconds, cfg.marker_color
		)


func _execute(_player: Node3D) -> void:
	enemy.trigger_ability_attack_anim(0.45)
	var data := cfg as TraicionIcyWindData
	_wind_left = data.wind_duration if data != null else 3.0


func _step_active(delta: float, player: Node3D) -> bool:
	_wind_left -= delta
	if _wind_left <= 0.0:
		return false
	var p := player as Player
	if p == null or not is_instance_valid(p):
		return false
	var data := cfg as TraicionIcyWindData
	var push_s: float = data.push_speed if data != null else 7.5
	var slow_m: float = data.slow_multiplier if data != null else 0.55
	var slow_d: float = data.slow_duration if data != null else 0.4
	p.external_push += _wind_dir * push_s
	p.slow_multiplier = minf(p.slow_multiplier, slow_m)
	p.slow_time_left = maxf(p.slow_time_left, slow_d)
	return true
