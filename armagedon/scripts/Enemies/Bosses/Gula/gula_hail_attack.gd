class_name GulaHailAttack
extends BossAttack
## Granizo (Gula, GDD §7.3): marca círculos en el suelo donde cae granizo poco después.

const ARENA_RADIUS: float = 22.0
const CENTER_HOLE_RADIUS: float = 6.2

var _spots: Array[Vector3] = []


func _choose_target(player: Node3D) -> Vector3:
	_spots.clear()
	var origin: Vector3 = player.global_position if player != null else enemy.global_position
	var data := cfg as GulaHailData
	var count: int = maxi(data.hail_count, 1) if data != null else 5
	var scatter: float = data.scatter_radius if data != null else 9.0
	_spots.append(_clamp_arena(origin))
	for _i: int in range(1, count):
		var angle: float = randf() * TAU
		var dist: float = randf_range(2.0, scatter)
		var pos: Vector3 = origin + Vector3(cos(angle) * dist, 0.0, sin(angle) * dist)
		_spots.append(_clamp_arena(pos))
	return origin


func _telegraph() -> void:
	var tree: SceneTree = enemy.get_tree()
	var data := cfg as GulaHailData
	var hail_r: float = data.hail_radius if data != null else 2.4
	for pos: Vector3 in _spots:
		TelegraphMarker.spawn_circle(tree, pos, hail_r, cfg.telegraph_seconds, cfg.marker_color)


func _execute(player: Node3D) -> void:
	enemy.trigger_ability_attack_anim(0.45)
	var tree: SceneTree = enemy.get_tree()
	var data := cfg as GulaHailData
	var hail_r: float = data.hail_radius if data != null else 2.4
	var hit_player: bool = false
	for pos: Vector3 in _spots:
		ExplosionFx.spawn(tree, pos, hail_r)
		if not hit_player and player != null and is_instance_valid(player):
			var diff: Vector3 = player.global_position - pos
			diff.y = 0.0
			if diff.length() <= hail_r:
				hit_player = true
	if hit_player:
		_damage_player(player, cfg.damage)


static func _clamp_arena(pos: Vector3) -> Vector3:
	var flat := Vector2(pos.x, pos.z)
	var len_val: float = flat.length()
	if len_val > 0.001:
		var clamped: float = clampf(len_val, CENTER_HOLE_RADIUS, ARENA_RADIUS)
		flat = (flat / len_val) * clamped
	return Vector3(flat.x, pos.y, flat.y)
