class_name IraSwampEmergeAttack
extends BossAttack
## Emerger del pantano (Ira y Pereza, GDD §7.3): se hunde en el suelo y sale bajo los pies del
## jugador; una burbuja avisa dónde.

const ARENA_RADIUS: float = 22.0
const CENTER_HOLE_RADIUS: float = 6.2

static var _bubble_pool: Array = []
static var _bubble_mesh: SphereMesh
static var _bubble_materials: Dictionary = {}


func cancel() -> void:
	super.cancel()
	if enemy != null and is_instance_valid(enemy):
		enemy.visible = true


func _choose_target(player: Node3D) -> Vector3:
	if player == null or not is_instance_valid(player):
		return enemy.global_position
	var flat := Vector2(player.global_position.x, player.global_position.z)
	var dist: float = flat.length()
	if dist > 0.001:
		flat = (flat / dist) * clampf(dist, CENTER_HOLE_RADIUS, ARENA_RADIUS)
	return Vector3(flat.x, enemy.global_position.y, flat.y)


func _telegraph() -> void:
	enemy.visible = false
	var tree: SceneTree = enemy.get_tree()
	TelegraphMarker.spawn_circle(tree, _target, cfg.radius, cfg.telegraph_seconds, cfg.marker_color)
	var data := cfg as IraSwampEmergeData
	var color: Color = data.bubble_color if data != null else Color(0.55, 0.75, 0.25, 0.85)
	_spawn_bubble(tree, _target, cfg.telegraph_seconds, color)


func _execute(player: Node3D) -> void:
	enemy.visible = true
	enemy.global_position = _target
	enemy.velocity = Vector3.ZERO
	_face(player)
	enemy.trigger_ability_attack_anim(0.5)
	ExplosionFx.spawn(enemy.get_tree(), _target, cfg.radius * 0.8)
	if player == null or not is_instance_valid(player):
		return
	var diff: Vector3 = player.global_position - _target
	diff.y = 0.0
	if diff.length() <= cfg.radius:
		_damage_player(player, cfg.damage)


static func _spawn_bubble(tree: SceneTree, pos: Vector3, seconds: float, color: Color) -> void:
	if tree == null or tree.current_scene == null:
		return
	if _bubble_mesh == null:
		_bubble_mesh = SphereMesh.new()
		_bubble_mesh.radius = 0.65
		_bubble_mesh.height = 1.3
		_bubble_mesh.radial_segments = 10
		_bubble_mesh.rings = 5
	var node: MeshInstance3D = null
	while not _bubble_pool.is_empty() and node == null:
		var raw: Variant = _bubble_pool.pop_back()
		if is_instance_valid(raw):
			var candidate := raw as MeshInstance3D
			if candidate != null and candidate.is_inside_tree():
				node = candidate
	if node == null:
		node = MeshInstance3D.new()
		node.top_level = true
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.mesh = _bubble_mesh
		tree.current_scene.add_child(node)
	node.material_override = _get_bubble_material(color)
	node.global_position = pos + Vector3.UP * 0.1
	node.scale = Vector3(0.3, 0.15, 0.3)
	node.visible = true
	var tween := node.create_tween()
	tween.tween_property(node, "scale", Vector3(1.5, 0.9, 1.5), maxf(seconds, 0.05))
	tween.tween_callback(_release_bubble.bind(node))


static func _release_bubble(raw: Variant) -> void:
	if not is_instance_valid(raw):
		return
	var node := raw as MeshInstance3D
	if node != null and not _bubble_pool.has(node):
		node.visible = false
		_bubble_pool.append(node)


static func _get_bubble_material(color: Color) -> StandardMaterial3D:
	var key: String = color.to_html()
	if not _bubble_materials.has(key):
		var mat := StandardMaterial3D.new()
		mat.albedo_color = color
		mat.emission_enabled = true
		mat.emission = color * 0.6
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_bubble_materials[key] = mat
	return _bubble_materials[key]
