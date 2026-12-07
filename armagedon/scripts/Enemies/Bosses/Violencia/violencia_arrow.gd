class_name ViolenciaArrow
extends Node3D
## Flecha de «Centauro arquero» (Violencia, GDD §7.3). Usa pooling y recursos compartidos.

const MAX_LIFETIME: float = 4.0
const WORLD_MASK: int = 2
const HIT_RADIUS: float = 0.75

static var _pool: Array = []
static var _mesh: BoxMesh
static var _materials: Dictionary = {}
static var _ray: PhysicsRayQueryParameters3D

var _visual: MeshInstance3D
var _velocity: Vector3 = Vector3.ZERO
var _damage: float = 24.0
var _life: float = 0.0
var _player: Node3D
var _source_pos: Vector3 = Vector3.ZERO


static func launch(
	tree: SceneTree,
	from: Vector3,
	velocity: Vector3,
	damage: float,
	color: Color,
	player: Node3D,
) -> void:
	if tree == null or tree.current_scene == null:
		return
	var arrow: ViolenciaArrow = _take_from_pool()
	if arrow == null:
		arrow = ViolenciaArrow.new()
		arrow._build()
	if arrow.get_parent() == null:
		tree.current_scene.add_child(arrow)
	arrow._activate(from, velocity, damage, color, player)


static func _take_from_pool() -> ViolenciaArrow:
	while not _pool.is_empty():
		var raw: Variant = _pool.pop_back()
		if is_instance_valid(raw):
			var candidate := raw as ViolenciaArrow
			if candidate != null and candidate.is_inside_tree():
				return candidate
	return null


func _build() -> void:
	if _mesh == null:
		_mesh = BoxMesh.new()
		_mesh.size = Vector3(0.1, 0.1, 0.95)
	_visual = MeshInstance3D.new()
	_visual.mesh = _mesh
	_visual.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_visual)
	visible = false
	set_physics_process(false)


func _activate(
	from: Vector3, velocity: Vector3, damage: float, color: Color, player: Node3D
) -> void:
	global_position = from
	_source_pos = from
	_velocity = velocity
	_damage = damage
	_life = MAX_LIFETIME
	_player = player
	if velocity.length_squared() > 0.001:
		_visual.basis = Basis.looking_at(velocity.normalized(), Vector3.UP)
	_visual.material_override = _get_material(color)
	visible = true
	set_physics_process(true)


static func _get_material(color: Color) -> StandardMaterial3D:
	var key: String = color.to_html()
	if not _materials.has(key):
		var mat := StandardMaterial3D.new()
		mat.albedo_color = color
		mat.emission_enabled = true
		mat.emission = color
		mat.emission_energy_multiplier = 2.0
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_materials[key] = mat
	return _materials[key]


func _physics_process(delta: float) -> void:
	_life -= delta
	if _life <= 0.0:
		_recycle()
		return
	var prev: Vector3 = global_position
	var next: Vector3 = prev + _velocity * delta
	if _ray == null:
		_ray = PhysicsRayQueryParameters3D.new()
		_ray.collision_mask = WORLD_MASK
	_ray.from = prev
	_ray.to = next
	var hit: Dictionary = get_world_3d().direct_space_state.intersect_ray(_ray)
	if not hit.is_empty():
		_recycle()
		return
	global_position = next
	if _player != null and is_instance_valid(_player):
		var center: Vector3 = _player.global_position + Vector3.UP
		if center.distance_to(next) <= HIT_RADIUS:
			if _player.has_method("take_damage"):
				_player.call("take_damage", _damage, _source_pos)
			_recycle()


func _recycle() -> void:
	visible = false
	set_physics_process(false)
	_player = null
	if not _pool.has(self):
		_pool.append(self)
