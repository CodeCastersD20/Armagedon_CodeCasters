class_name ViolenciaFireRainAttack
extends BossAttack
## Lluvia de fuego (Violencia, GDD §7.3): copos de fuego caen por toda la arena unos segundos.

const ARENA_RADIUS: float = 21.5
const CENTER_HOLE_RADIUS: float = 6.5

var _rain_left: float = 0.0
var _tick_left: float = 0.0
var _pending_pos: Array[Vector3] = []
var _pending_left: Array[float] = []


func cancel() -> void:
	super.cancel()
	_rain_left = 0.0
	_pending_pos.clear()
	_pending_left.clear()


func _choose_target(_player: Node3D) -> Vector3:
	return enemy.global_position


func _telegraph() -> void:
	TelegraphMarker.spawn_circle(
		enemy.get_tree(), enemy.global_position, cfg.radius, cfg.telegraph_seconds, cfg.marker_color
	)


func _execute(_player: Node3D) -> void:
	enemy.trigger_ability_attack_anim(0.45)
	var data := cfg as ViolenciaFireRainData
	_rain_left = data.rain_duration if data != null else 4.0
	_tick_left = 0.0
	_pending_pos.clear()
	_pending_left.clear()


func _step_active(delta: float, player: Node3D) -> bool:
	var data := cfg as ViolenciaFireRainData
	var drop_r: float = data.drop_radius if data != null else 2.4
	var drop_tele: float = data.drop_telegraph if data != null else 0.75
	var interval: float = data.drop_interval if data != null else 0.45
	var per_tick: int = maxi(data.drops_per_tick, 1) if data != null else 2
	var tree: SceneTree = enemy.get_tree()
	if _rain_left > 0.0:
		_rain_left -= delta
		_tick_left -= delta
		if _tick_left <= 0.0:
			_tick_left = interval
			for i: int in range(per_tick):
				var pos: Vector3 = _pick_drop_pos(player, i == 0)
				_pending_pos.append(pos)
				_pending_left.append(drop_tele)
				TelegraphMarker.spawn_circle(tree, pos, drop_r, drop_tele, cfg.marker_color)
	var idx: int = _pending_left.size() - 1
	while idx >= 0:
		_pending_left[idx] -= delta
		if _pending_left[idx] <= 0.0:
			var impact_pos: Vector3 = _pending_pos[idx]
			_pending_pos.remove_at(idx)
			_pending_left.remove_at(idx)
			ExplosionFx.spawn(tree, impact_pos, drop_r)
			if player != null and is_instance_valid(player):
				var diff: Vector3 = player.global_position - impact_pos
				diff.y = 0.0
				if diff.length() <= drop_r:
					_damage_player(player, cfg.damage)
		idx -= 1
	return _rain_left > 0.0 or not _pending_pos.is_empty()


func _pick_drop_pos(player: Node3D, bias_player: bool) -> Vector3:
	if bias_player and player != null and is_instance_valid(player):
		var angle: float = randf() * TAU
		var offset: float = randf_range(0.0, 4.5)
		return _clamp_arena(
			player.global_position + Vector3(cos(angle) * offset, 0.0, sin(angle) * offset),
			enemy.global_position.y,
		)
	var a: float = randf() * TAU
	var r: float = randf_range(CENTER_HOLE_RADIUS, ARENA_RADIUS)
	return Vector3(cos(a) * r, enemy.global_position.y, sin(a) * r)


static func _clamp_arena(pos: Vector3, ground_y: float) -> Vector3:
	var flat := Vector2(pos.x, pos.z)
	var dist: float = flat.length()
	if dist > 0.001:
		flat = (flat / dist) * clampf(dist, CENTER_HOLE_RADIUS, ARENA_RADIUS)
	return Vector3(flat.x, ground_y, flat.y)
