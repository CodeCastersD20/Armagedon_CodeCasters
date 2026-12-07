class_name HerejiaBurningTombsAttack
extends BossAttack
## Tumbas ardientes (Herejía, GDD §7.3): brotan sarcófagos que escupen columnas de fuego en línea.

const ARENA_RADIUS: float = 21.0
const CENTER_HOLE_RADIUS: float = 7.0

var _tombs: Array[HerejiaBurningTomb] = []


func _choose_target(_player: Node3D) -> Vector3:
	return enemy.global_position


func _telegraph() -> void:
	TelegraphMarker.spawn_circle(
		enemy.get_tree(), enemy.global_position, cfg.radius, cfg.telegraph_seconds, cfg.marker_color
	)


func _execute(player: Node3D) -> void:
	enemy.trigger_ability_attack_anim(0.5)
	var data := cfg as HerejiaBurningTombsData
	var count: int = maxi(data.tomb_count, 1) if data != null else 3
	var spawn_r: float = data.spawn_radius if data != null else 8.0
	var scaled_dmg: float = cfg.damage * enemy.get_damage_multiplier()
	var tree: SceneTree = enemy.get_tree()
	var base_angle: float = randf() * TAU
	for i: int in range(count):
		var angle: float = base_angle + (TAU * float(i)) / float(count)
		var offset := Vector3(cos(angle) * spawn_r, 0.0, sin(angle) * spawn_r)
		var pos: Vector3 = _clamp_arena(enemy.global_position + offset, enemy.global_position.y)
		var tomb: HerejiaBurningTomb = HerejiaBurningTomb.spawn(tree, pos, data, scaled_dmg, player)
		if tomb != null:
			if not tomb.destroyed.is_connected(_on_tomb_destroyed):
				tomb.destroyed.connect(_on_tomb_destroyed)
			_tombs.append(tomb)


func on_boss_died() -> void:
	for tomb: HerejiaBurningTomb in _tombs:
		if is_instance_valid(tomb):
			tomb.recycle()
	_tombs.clear()


func _on_tomb_destroyed(tomb: HerejiaBurningTomb) -> void:
	_tombs.erase(tomb)


static func _clamp_arena(pos: Vector3, ground_y: float) -> Vector3:
	var flat := Vector2(pos.x, pos.z)
	var dist: float = flat.length()
	if dist > 0.001:
		flat = (flat / dist) * clampf(dist, CENTER_HOLE_RADIUS, ARENA_RADIUS)
	return Vector3(flat.x, ground_y, flat.y)
