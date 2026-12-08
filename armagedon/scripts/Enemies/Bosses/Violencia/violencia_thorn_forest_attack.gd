class_name ViolenciaThornForestAttack
extends BossAttack
## Bosque de espinas (Violencia, GDD §7.3): brotan árboles con espinas del suelo que bloquean
## el paso y dañan.

const ARENA_RADIUS: float = 21.0
const CENTER_HOLE_RADIUS: float = 7.0

var _spots: Array[Vector3] = []
var _trees: Array[ViolenciaThornTree] = []


func _choose_target(player: Node3D) -> Vector3:
	_spots.clear()
	var origin: Vector3 = player.global_position if player != null else enemy.global_position
	var data := cfg as ViolenciaThornForestData
	var count: int = maxi(data.tree_count, 1) if data != null else 5
	var scatter: float = data.scatter_radius if data != null else 11.0
	for _i: int in range(count):
		var angle: float = randf() * TAU
		var dist: float = randf_range(2.5, scatter)
		var pos: Vector3 = origin + Vector3(cos(angle) * dist, 0.0, sin(angle) * dist)
		_spots.append(_clamp_arena(pos, enemy.global_position.y))
	return origin


func _telegraph() -> void:
	var tree: SceneTree = enemy.get_tree()
	var data := cfg as ViolenciaThornForestData
	var thorn_r: float = data.thorn_radius if data != null else 1.6
	for pos: Vector3 in _spots:
		TelegraphMarker.spawn_circle(tree, pos, thorn_r, cfg.telegraph_seconds, cfg.marker_color)


func _execute(player: Node3D) -> void:
	enemy.trigger_ability_attack_anim(0.5)
	var tree: SceneTree = enemy.get_tree()
	var data := cfg as ViolenciaThornForestData
	var scaled_dmg: float = cfg.damage * enemy.get_damage_multiplier()
	for pos: Vector3 in _spots:
		var node: ViolenciaThornTree = ViolenciaThornTree.spawn(tree, pos, data, scaled_dmg, player)
		if node != null:
			if not node.destroyed.is_connected(_on_tree_destroyed):
				node.destroyed.connect(_on_tree_destroyed)
			_trees.append(node)


func on_boss_died() -> void:
	for node: ViolenciaThornTree in _trees:
		if is_instance_valid(node):
			node.recycle()
	_trees.clear()


func _on_tree_destroyed(node: ViolenciaThornTree) -> void:
	_trees.erase(node)


static func _clamp_arena(pos: Vector3, ground_y: float) -> Vector3:
	var flat := Vector2(pos.x, pos.z)
	var dist: float = flat.length()
	if dist > 0.001:
		flat = (flat / dist) * clampf(dist, CENTER_HOLE_RADIUS, ARENA_RADIUS)
	return Vector3(flat.x, ground_y, flat.y)
