class_name AvariciaGoldIdol
extends StaticBody3D
## Ídolo/cofre de oro (Avaricia, GDD §7.3): vuelve invulnerable al jefe mientras siga en pie.
## Destruible por armas (collision_layer = 4 Enemy). Usa pooling.

signal destroyed(idol: AvariciaGoldIdol)

const ENEMY_LAYER: int = 4

static var _pool: Array = []
static var _mesh: BoxMesh
static var _shape: BoxShape3D
static var _materials: Dictionary = {}

var _visual: MeshInstance3D
var _collider: CollisionShape3D
var _hp: float = 80.0


static func spawn(tree: SceneTree, pos: Vector3, hp: float, color: Color) -> AvariciaGoldIdol:
	if tree == null or tree.current_scene == null:
		return null
	var idol: AvariciaGoldIdol = _take_from_pool()
	if idol == null:
		idol = AvariciaGoldIdol.new()
		idol._build()
	if idol.get_parent() == null:
		tree.current_scene.add_child(idol)
	idol._activate(pos, hp, color)
	return idol


static func _take_from_pool() -> AvariciaGoldIdol:
	while not _pool.is_empty():
		var raw: Variant = _pool.pop_back()
		if is_instance_valid(raw):
			var candidate := raw as AvariciaGoldIdol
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
	if not _pool.has(self):
		_pool.append(self)


func _build() -> void:
	if _mesh == null:
		_mesh = BoxMesh.new()
		_mesh.size = Vector3(1.1, 1.5, 1.1)
	if _shape == null:
		_shape = BoxShape3D.new()
		_shape.size = Vector3(1.2, 1.6, 1.2)
	collision_layer = ENEMY_LAYER
	collision_mask = 0
	_visual = MeshInstance3D.new()
	_visual.mesh = _mesh
	_visual.position = Vector3(0.0, 0.75, 0.0)
	_visual.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_visual)
	_collider = CollisionShape3D.new()
	_collider.shape = _shape
	_collider.position = Vector3(0.0, 0.8, 0.0)
	add_child(_collider)
	visible = false


func _activate(pos: Vector3, hp: float, color: Color) -> void:
	global_position = pos
	_hp = maxf(hp, 1.0)
	_visual.material_override = _get_material(color)
	_collider.disabled = false
	visible = true


static func _get_material(color: Color) -> StandardMaterial3D:
	var key: String = color.to_html()
	if not _materials.has(key):
		var mat := StandardMaterial3D.new()
		mat.albedo_color = color
		mat.metallic = 0.85
		mat.roughness = 0.25
		mat.emission_enabled = true
		mat.emission = color * 0.55
		_materials[key] = mat
	return _materials[key]
