class_name AvariciaCoinRainAttack
extends BossAttack
## Lluvia de monedas (Avaricia, GDD §7.3): monedas que caen y explotan; algunas son reales y se
## pueden recoger para ganar Esquirlas.

const ARENA_RADIUS: float = 22.0
const CENTER_HOLE_RADIUS: float = 6.2

var _spots: Array[Vector3] = []


func _choose_target(player: Node3D) -> Vector3:
	_spots.clear()
	var origin: Vector3 = player.global_position if player != null else enemy.global_position
	var data := cfg as AvariciaCoinRainData
	var count: int = maxi(data.coin_count, 1) if data != null else 6
	var scatter: float = data.scatter_radius if data != null else 10.0
	_spots.append(_clamp_arena(origin))
	for _i: int in range(1, count):
		var angle: float = randf() * TAU
		var dist: float = randf_range(2.0, scatter)
		var pos: Vector3 = origin + Vector3(cos(angle) * dist, 0.0, sin(angle) * dist)
		_spots.append(_clamp_arena(pos))
	return origin


func _telegraph() -> void:
	var tree: SceneTree = enemy.get_tree()
	var data := cfg as AvariciaCoinRainData
	var coin_r: float = data.coin_radius if data != null else 2.2
	for pos: Vector3 in _spots:
		TelegraphMarker.spawn_circle(tree, pos, coin_r, cfg.telegraph_seconds, cfg.marker_color)


func _execute(player: Node3D) -> void:
	enemy.trigger_ability_attack_anim(0.45)
	var tree: SceneTree = enemy.get_tree()
	var data := cfg as AvariciaCoinRainData
	var coin_r: float = data.coin_radius if data != null else 2.2
	var chance: float = data.real_coin_chance if data != null else 0.35
	var shards: int = data.real_coin_shards if data != null else 15
	var dur: float = data.pickup_duration if data != null else 8.0
	var pickup_r: float = data.pickup_radius if data != null else 1.6
	var color: Color = data.coin_color if data != null else Color(1.0, 0.85, 0.15, 0.95)
	var hit_player: bool = false
	var spawned_real: bool = false
	for i: int in range(_spots.size()):
		var pos: Vector3 = _spots[i]
		ExplosionFx.spawn(tree, pos, coin_r)
		if not hit_player and player != null and is_instance_valid(player):
			var diff: Vector3 = player.global_position - pos
			diff.y = 0.0
			if diff.length() <= coin_r:
				hit_player = true
		var is_last_and_none: bool = (i == _spots.size() - 1) and not spawned_real
		if is_last_and_none or randf() < chance:
			spawned_real = true
			AvariciaCoinPickup.spawn(tree, pos, dur, pickup_r, shards, color, player)
	if hit_player:
		_damage_player(player, cfg.damage)


static func _clamp_arena(pos: Vector3) -> Vector3:
	var flat := Vector2(pos.x, pos.z)
	var len_val: float = flat.length()
	if len_val > 0.001:
		flat = (flat / len_val) * clampf(len_val, CENTER_HOLE_RADIUS, ARENA_RADIUS)
	return Vector3(flat.x, pos.y, flat.y)
