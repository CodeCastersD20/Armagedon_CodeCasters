class_name LuciferCocytusWingsAttack
extends BossAttack
## Alas de Cocito (Lucifer, GDD §7.3): viento helado en toda la arena y lluvia de plumas que
## cortan.

const LINE_LENGTH: float = 16.0
const LINE_OFFSET: float = 3.6

var _wind_dir: Vector3 = Vector3.FORWARD
var _wind_left: float = 0.0
var _feather_left: float = 0.0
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
			tree, center - half, center + half, 1.0, cfg.telegraph_seconds, cfg.marker_color
		)


func _execute(_player: Node3D) -> void:
	enemy.trigger_ability_attack_anim(0.5)
	var data := cfg as LuciferCocytusWingsData
	_wind_left = data.wind_duration if data != null else 3.2
	_feather_left = 0.1


func _step_active(delta: float, player: Node3D) -> bool:
	_wind_left -= delta
	if _wind_left <= 0.0:
		return false
	var data := cfg as LuciferCocytusWingsData
	var p := player as Player
	if p != null and is_instance_valid(p):
		var push_s: float = data.push_speed if data != null else 7.0
		var slow_m: float = data.slow_multiplier if data != null else 0.6
		var slow_d: float = data.slow_duration if data != null else 0.4
		p.external_push += _wind_dir * push_s
		p.slow_multiplier = minf(p.slow_multiplier, slow_m)
		p.slow_time_left = maxf(p.slow_time_left, slow_d)
	_feather_left -= delta
	if _feather_left <= 0.0:
		_feather_left = data.feather_interval if data != null else 0.45
		_launch_feathers(player, data)
	return true


func _launch_feathers(player: Node3D, data: LuciferCocytusWingsData) -> void:
	var count: int = maxi(data.feathers_per_tick, 1) if data != null else 3
	var speed: float = data.feather_speed if data != null else 18.0
	var color: Color = data.feather_color if data != null else Color(0.75, 0.92, 1.0, 1.0)
	var scaled_dmg: float = cfg.damage * enemy.get_damage_multiplier()
	var tree: SceneTree = enemy.get_tree()
	var from: Vector3 = enemy.global_position + Vector3.UP * 2.8
	var aim_base := Vector3.FORWARD
	if player != null and is_instance_valid(player):
		var to_p: Vector3 = (player.global_position + Vector3.UP * 1.0) - from
		if to_p.length_squared() > 0.0001:
			aim_base = to_p.normalized()
	var half: float = float(count - 1) * 0.5
	for i: int in range(count):
		var dir: Vector3 = aim_base.rotated(Vector3.UP, (float(i) - half) * 0.24)
		ViolenciaArrow.launch(tree, from, dir * speed, scaled_dmg, color, player)
