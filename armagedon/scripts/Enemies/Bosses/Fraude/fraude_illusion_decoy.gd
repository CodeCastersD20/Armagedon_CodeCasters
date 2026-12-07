class_name FraudeIllusionDecoy
extends StaticBody3D
## Copia ilusoria de Fraude (GDD §7.3): sin sombra (delata al real), se desvanece al recibir
## un golpe o al expirar. Usa pooling.

signal vanished(decoy: FraudeIllusionDecoy)

const ENEMY_LAYER: int = 4

static var _pool: Array = []
static var _mesh: CapsuleMesh
static var _shape: CapsuleShape3D
static var _materials: Dictionary = {}

var _visual: MeshInstance3D
var _collider: CollisionShape3D
var _player: Node3D
var _speed: float = 4.5
var _life: float = 8.0


static func spawn(
	tree: SceneTree,
	pos: Vector3,
	data: FraudeIllusionsData,
	player: Node3D,
) -> FraudeIllusionDecoy:
	if tree == null or tree.current_scene == null:
		return null
	var decoy: FraudeIllusionDecoy = _take_from_pool()
	if decoy == null:
		decoy = FraudeIllusionDecoy.new()
		decoy._build()
	if decoy.get_parent() == null:
		tree.current_scene.add_child(decoy)
	decoy._activate(pos, data, player)
	return decoy


static func _take_from_pool() -> FraudeIllusionDecoy:
	while not _pool.is_empty():
		var raw: Variant = _pool.pop_back()
		if is_instance_valid(raw):
			var candidate := raw as FraudeIllusionDecoy
			if candidate != null and candidate.is_inside_tree():
				return candidate
	return null


func take_damage(_amount: float, _is_critical: bool = false, _ignore_armor: bool = false) -> void:
	if not visible:
		return
	vanished.emit(self)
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
		_mesh = CapsuleMesh.new()
		_mesh.radius = 0.65
		_mesh.height = 2.6
	if _shape == null:
		_shape = CapsuleShape3D.new()
		_shape.radius = 0.7
		_shape.height = 2.6
	collision_layer = ENEMY_LAYER
	collision_mask = 0
	_visual = MeshInstance3D.new()
	_visual.mesh = _mesh
	_visual.position = Vector3(0.0, 1.3, 0.0)
	_visual.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_visual)
	_collider = CollisionShape3D.new()
	_collider.shape = _shape
	_collider.position = Vector3(0.0, 1.3, 0.0)
	add_child(_collider)
	visible = false
	set_physics_process(false)


func _activate(pos: Vector3, data: FraudeIllusionsData, player: Node3D) -> void:
	global_position = pos
	_life = maxf(data.illusion_duration if data != null else 8.0, 1.0)
	_speed = maxf(data.illusion_speed if data != null else 4.5, 0.5)
	_player = player
	var color: Color = data.illusion_color if data != null else Color(0.65, 0.3, 0.9, 0.8)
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
		mat.emission = color * 0.5
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_materials[key] = mat
	return _materials[key]


func _physics_process(delta: float) -> void:
	_life -= delta
	if _life <= 0.0:
		vanished.emit(self)
		recycle()
		return
	if _player == null or not is_instance_valid(_player):
		return
	var to_p: Vector3 = _player.global_position - global_position
	to_p.y = 0.0
	var dist: float = to_p.length()
	if dist > 1.5:
		global_position += (to_p / dist) * (_speed * delta)
		look_at(Vector3(_player.global_position.x, global_position.y, _player.global_position.z))
