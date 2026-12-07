class_name AvariciaGoldShieldAttack
extends BossAttack
## Escudo de oro (Avaricia, GDD §7.3): el jefe es invulnerable mientras haya ídolos en la arena.

const ARENA_RADIUS: float = 21.0
const CENTER_HOLE_RADIUS: float = 7.0

var _idols: Array[AvariciaGoldIdol] = []


func _choose_target(_player: Node3D) -> Vector3:
	return enemy.global_position


func _telegraph() -> void:
	TelegraphMarker.spawn_circle(
		enemy.get_tree(), enemy.global_position, cfg.radius, cfg.telegraph_seconds, cfg.marker_color
	)


func _execute(_player: Node3D) -> void:
	enemy.trigger_ability_attack_anim(0.45)
	if not _idols.is_empty():
		return
	var data := cfg as AvariciaGoldShieldData
	var count: int = maxi(data.idol_count, 1) if data != null else 3
	var hp: float = data.idol_hp if data != null else 80.0
	var spawn_r: float = data.idol_spawn_radius if data != null else 10.0
	var color: Color = data.idol_color if data != null else Color(1.0, 0.82, 0.22, 1.0)
	var tree: SceneTree = enemy.get_tree()
	var base_angle: float = randf() * TAU
	for i: int in range(count):
		var angle: float = base_angle + (TAU * float(i)) / float(count)
		var pos := Vector3(cos(angle) * spawn_r, 0.0, sin(angle) * spawn_r)
		pos = _clamp_arena(pos, enemy.global_position.y)
		var idol: AvariciaGoldIdol = AvariciaGoldIdol.spawn(tree, pos, hp, color)
		if idol != null:
			if not idol.destroyed.is_connected(_on_idol_destroyed):
				idol.destroyed.connect(_on_idol_destroyed)
			_idols.append(idol)


func modify_damage(amount: float, _ignore_armor: bool) -> float:
	if not _idols.is_empty():
		return 0.0
	return amount


func on_boss_died() -> void:
	for idol: AvariciaGoldIdol in _idols:
		if is_instance_valid(idol):
			idol.recycle()
	_idols.clear()


func _on_idol_destroyed(idol: AvariciaGoldIdol) -> void:
	_idols.erase(idol)


static func _clamp_arena(pos: Vector3, ground_y: float) -> Vector3:
	var flat := Vector2(pos.x, pos.z)
	var dist: float = flat.length()
	if dist > 0.001:
		flat = (flat / dist) * clampf(dist, CENTER_HOLE_RADIUS, ARENA_RADIUS)
	return Vector3(flat.x, ground_y, flat.y)
