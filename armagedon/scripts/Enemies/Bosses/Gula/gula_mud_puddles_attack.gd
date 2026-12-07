class_name GulaMudPuddlesAttack
extends BossAttack
## Charcos de lodo (Gula, GDD §7.3): vomita lodo que deja charcos que ralentizan.

const ARENA_RADIUS: float = 22.0
const CENTER_HOLE_RADIUS: float = 6.2

var _spots: Array[Vector3] = []


func _choose_target(player: Node3D) -> Vector3:
	_spots.clear()
	var origin: Vector3 = player.global_position if player != null else enemy.global_position
	var data := cfg as GulaMudPuddlesData
	var count: int = maxi(data.puddle_count, 1) if data != null else 3
	var scatter: float = data.scatter_radius if data != null else 7.0
	_spots.append(_clamp_arena(origin))
	for _i: int in range(1, count):
		var angle: float = randf() * TAU
		var dist: float = randf_range(2.5, scatter)
		var pos: Vector3 = origin + Vector3(cos(angle) * dist, 0.0, sin(angle) * dist)
		_spots.append(_clamp_arena(pos))
	return origin


func _telegraph() -> void:
	var tree: SceneTree = enemy.get_tree()
	for pos: Vector3 in _spots:
		TelegraphMarker.spawn_circle(tree, pos, cfg.radius, cfg.telegraph_seconds, cfg.marker_color)


func _execute(player: Node3D) -> void:
	enemy.trigger_ability_attack_anim(0.45)
	var tree: SceneTree = enemy.get_tree()
	var data := cfg as GulaMudPuddlesData
	var duration: float = data.puddle_duration if data != null else 7.0
	var slow_mult: float = data.slow_multiplier if data != null else 0.55
	var slow_dur: float = data.slow_duration if data != null else 0.4
	var color: Color = data.puddle_color if data != null else Color(0.32, 0.22, 0.12, 0.72)
	for pos: Vector3 in _spots:
		GulaMudPuddle.spawn(tree, pos, cfg.radius, duration, slow_mult, slow_dur, color, player)


static func _clamp_arena(pos: Vector3) -> Vector3:
	var flat := Vector2(pos.x, pos.z)
	var len_val: float = flat.length()
	if len_val > 0.001:
		var clamped: float = clampf(len_val, CENTER_HOLE_RADIUS, ARENA_RADIUS)
		flat = (flat / len_val) * clamped
	return Vector3(flat.x, pos.y, flat.y)
