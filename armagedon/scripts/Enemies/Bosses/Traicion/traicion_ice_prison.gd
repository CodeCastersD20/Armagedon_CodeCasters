class_name TraicionIcePrison
extends StaticBody3D
## Prisión de hielo (Traición, GDD §7.3): encierra al jugador hasta que la rompa a golpes.
## Usa 4 paredes delgadas (collision_layer = 4 Enemy) para que los raycasts internos impacten.

signal broken(prison: TraicionIcePrison)

const ENEMY_LAYER: int = 4
const WALL_OFFSET: float = 1.15

static var _pool: Array = []
static var _mesh: BoxMesh
static var _wall_shape_x: BoxShape3D
static var _wall_shape_z: BoxShape3D
static var _materials: Dictionary = {}

var _visual: MeshInstance3D
var _colliders: Array[CollisionShape3D] = []
var _player: Node3D
var _hp: float = 110.0
var _life: float = 5.0


static func spawn(
	tree: SceneTree, pos: Vector3, data: TraicionIcePrisonData, player: Node3D
) -> TraicionIcePrison:
	if tree == null or tree.current_scene == null:
		return null
	var prison: TraicionIcePrison = _take_from_pool()
	if prison == null:
		prison = TraicionIcePrison.new()
		prison._build()
	if prison.get_parent() == null:
		tree.current_scene.add_child(prison)
	prison._activate(pos, data, player)
	return prison


static func _take_from_pool() -> TraicionIcePrison:
	while not _pool.is_empty():
		var raw: Variant = _pool.pop_back()
		if is_instance_valid(raw):
			var candidate := raw as TraicionIcePrison
			if candidate != null and candidate.is_inside_tree():
				return candidate
	return null


func take_damage(amount: float, _is_critical: bool = false, _ignore_armor: bool = false) -> void:
	if not visible:
		return
	_hp -= amount
	if _hp <= 0.0:
		broken.emit(self)
		recycle()


func recycle() -> void:
	visible = false
	for col: CollisionShape3D in _colliders:
		col.disabled = true
	set_physics_process(false)
	if _player != null and is_instance_valid(_player) and _player.has_method("set_movement_locked"):
		_player.call("set_movement_locked", false)
	_player = null
	if not _pool.has(self):
		_pool.append(self)


func _build() -> void:
	if _mesh == null:
		_mesh = BoxMesh.new()
		_mesh.size = Vector3(2.3, 2.4, 2.3)
	if _wall_shape_x == null:
		_wall_shape_x = BoxShape3D.new()
		_wall_shape_x.size = Vector3(0.25, 2.4, 2.3)
	if _wall_shape_z == null:
		_wall_shape_z = BoxShape3D.new()
		_wall_shape_z.size = Vector3(2.3, 2.4, 0.25)
	collision_layer = ENEMY_LAYER
	collision_mask = 0
	_visual = MeshInstance3D.new()
	_visual.mesh = _mesh
	_visual.position = Vector3(0.0, 1.2, 0.0)
	_visual.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_visual)
	var wall_defs: Array = [
		[_wall_shape_x, Vector3(WALL_OFFSET, 1.2, 0.0)],
		[_wall_shape_x, Vector3(-WALL_OFFSET, 1.2, 0.0)],
		[_wall_shape_z, Vector3(0.0, 1.2, WALL_OFFSET)],
		[_wall_shape_z, Vector3(0.0, 1.2, -WALL_OFFSET)],
	]
	for def: Array in wall_defs:
		var col := CollisionShape3D.new()
		col.shape = def[0]
		col.position = def[1]
		add_child(col)
		_colliders.append(col)
	visible = false
	set_physics_process(false)


func _activate(pos: Vector3, data: TraicionIcePrisonData, player: Node3D) -> void:
	global_position = pos
	_hp = maxf(data.prison_hp if data != null else 110.0, 1.0)
	_life = maxf(data.prison_duration if data != null else 5.0, 0.5)
	_player = player
	var color: Color = data.ice_color if data != null else Color(0.45, 0.85, 1.0, 0.5)
	_visual.material_override = _get_material(color)
	for col: CollisionShape3D in _colliders:
		col.disabled = false
	visible = true
	set_physics_process(true)
	if _player != null and is_instance_valid(_player) and _player.has_method("set_movement_locked"):
		_player.call("set_movement_locked", true)


static func _get_material(color: Color) -> StandardMaterial3D:
	var key: String = color.to_html()
	if not _materials.has(key):
		var mat := StandardMaterial3D.new()
		mat.albedo_color = color
		mat.emission_enabled = true
		mat.emission = color * 0.45
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		_materials[key] = mat
	return _materials[key]


func _physics_process(delta: float) -> void:
	_life -= delta
	if _life <= 0.0:
		broken.emit(self)
		recycle()
