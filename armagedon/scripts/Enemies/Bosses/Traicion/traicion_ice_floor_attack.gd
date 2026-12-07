class_name TraicionIceFloorAttack
extends BossAttack
## Suelo helado (Traición, GDD §7.3): congela zonas de la arena donde el jugador patina.

const ARENA_RADIUS: float = 21.5
const CENTER_HOLE_RADIUS: float = 6.5

var _spots: Array[Vector3] = []


func _choose_target(player: Node3D) -> Vector3:
	_spots.clear()
	var origin: Vector3 = player.global_position if player != null else enemy.global_position
	var data := cfg as TraicionIceFloorData
	var count: int = maxi(data.zone_count, 1) if data != null else 3
	var scatter: float = data.scatter_radius if data != null else 9.0
	_spots.append(_clamp_arena(origin, enemy.global_position.y))
	for _i: int in range(1, count):
		var angle: float = randf() * TAU
		var dist: float = randf_range(3.0, scatter)
		var pos: Vector3 = origin + Vector3(cos(angle) * dist, 0.0, sin(angle) * dist)
		_spots.append(_clamp_arena(pos, enemy.global_position.y))
	return origin


func _telegraph() -> void:
	var tree: SceneTree = enemy.get_tree()
	var data := cfg as TraicionIceFloorData
	var zone_r: float = data.zone_radius if data != null else 4.2
	for pos: Vector3 in _spots:
		TelegraphMarker.spawn_circle(tree, pos, zone_r, cfg.telegraph_seconds, cfg.marker_color)


func _execute(player: Node3D) -> void:
	enemy.trigger_ability_attack_anim(0.45)
	var tree: SceneTree = enemy.get_tree()
	var data := cfg as TraicionIceFloorData
	for pos: Vector3 in _spots:
		TraicionIceZone.spawn(tree, pos, data, player)


static func _clamp_arena(pos: Vector3, ground_y: float) -> Vector3:
	var flat := Vector2(pos.x, pos.z)
	var dist: float = flat.length()
	if dist > 0.001:
		flat = (flat / dist) * clampf(dist, CENTER_HOLE_RADIUS, ARENA_RADIUS)
	return Vector3(flat.x, ground_y, flat.y)
