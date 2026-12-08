class_name ViolenciaThornTree
extends StaticBody3D
## Árbol con espinas (Violencia, GDD §7.3): bloquea el paso, daña al contacto y se puede
## destruir (collision_layer = 6: World + Enemy). Usa pooling.

signal destroyed(tree_node: ViolenciaThornTree)

const WORLD_AND_ENEMY_LAYER: int = 6
const HIT_COOLDOWN: float = 0.7

static var _pool: Array = []
static var _mesh: CylinderMesh
static var _shape: CylinderShape3D
static var _materials: Dictionary = {}

var _visual: MeshInstance3D
var _collider: CollisionShape3D
var _player: Node3D
var _hp: float = 90.0
var _life: float = 10.0
var _thorn_radius: float = 1.6
var _damage: float = 20.0
var _hit_cooldown_left: float = 0.0


static func spawn(
	tree: SceneTree,
	pos: Vector3,
	data: ViolenciaThornForestData,
	damage: float,
	player: Node3D,
) -> ViolenciaThornTree:
	if tree == null or tree.current_scene == null:
		return null
	var node: ViolenciaThornTree = _take_from_pool()
	if node == null:
		node = ViolenciaThornTree.new()
		node._build()
	if node.get_parent() == null:
		tree.current_scene.add_child(node)
	node._activate(pos, data, damage, player)
	return node


static func _take_from_pool() -> ViolenciaThornTree:
	while not _pool.is_empty():
		var raw: Variant = _pool.pop_back()
		if is_instance_valid(raw):
			var candidate := raw as ViolenciaThornTree
			if candidate != null and candidate.is_inside_tree():
				return candidate
	return null


func take_damage(amount: float, _is_critical: bool = false, _ignore_armor: bool = false) -> void:
	if not visible:
		return
	_hp -= amount
	if _hp <= 0.0:
		destroyed.emit(self)
		recycle()


func recycle() -> void:
	visible = false
	_collider.disabled = true
	set_physics_process(false)
	_player = null
	if not _pool.has(self):
		_pool.append(self)


func _build() -> void:
	if _mesh == null:
		_mesh = CylinderMesh.new()
		_mesh.top_radius = 0.25
		_mesh.bottom_radius = 0.7
		_mesh.height = 3.2
		_mesh.radial_segments = 8
	if _shape == null:
		_shape = CylinderShape3D.new()
		_shape.radius = 0.75
		_shape.height = 3.2
	collision_layer = WORLD_AND_ENEMY_LAYER
	collision_mask = 0
	_visual = MeshInstance3D.new()
	_visual.mesh = _mesh
	_visual.position = Vector3(0.0, 1.6, 0.0)
	_visual.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_visual)
	_collider = CollisionShape3D.new()
	_collider.shape = _shape
	_collider.position = Vector3(0.0, 1.6, 0.0)
	add_child(_collider)
	visible = false
	set_physics_process(false)


func _activate(pos: Vector3, data: ViolenciaThornForestData, damage: float, player: Node3D) -> void:
	global_position = pos
	_hp = maxf(data.tree_hp if data != null else 90.0, 1.0)
	_life = maxf(data.tree_duration if data != null else 10.0, 1.0)
	_thorn_radius = maxf(data.thorn_radius if data != null else 1.6, 0.8)
	_damage = damage
	_hit_cooldown_left = 0.0
	_player = player
	var color: Color = data.tree_color if data != null else Color(0.28, 0.08, 0.1, 1.0)
	_visual.material_override = _get_material(color)
	_collider.disabled = false
	visible = true
	set_physics_process(true)


static func _get_material(color: Color) -> StandardMaterial3D:
	var key: String = color.to_html()
	if not _materials.has(key):
		var mat := StandardMaterial3D.new()
		mat.albedo_color = color
		mat.emission_enabled = true
		mat.emission = color * 0.4
		_materials[key] = mat
	return _materials[key]


func _physics_process(delta: float) -> void:
	_life -= delta
	_hit_cooldown_left = maxf(_hit_cooldown_left - delta, 0.0)
	if _life <= 0.0:
		destroyed.emit(self)
		recycle()
		return
	if _hit_cooldown_left <= 0.0 and _player != null and is_instance_valid(_player):
		var diff: Vector3 = _player.global_position - global_position
		if Vector2(diff.x, diff.z).length() <= _thorn_radius and absf(diff.y) < 3.0:
			_hit_cooldown_left = HIT_COOLDOWN
			if _player.has_method("take_damage"):
				_player.call("take_damage", _damage, global_position)
