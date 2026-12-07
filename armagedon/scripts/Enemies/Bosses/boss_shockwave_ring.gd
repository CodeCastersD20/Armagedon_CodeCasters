class_name BossShockwaveRing
extends Node3D
## Anillo expansivo por el suelo que el jugador debe saltar (GDD §7.3: Limbo, Ira).
## Usa pooling y malla/materiales compartidos (sin new() por ataque).

const GROUND_OFFSET: float = 0.14

static var _pool: Array = []
static var _mesh: TorusMesh
static var _materials: Dictionary = {}

var _visual: MeshInstance3D
var _player: Node3D
var _radius: float = 1.0
var _max_radius: float = 20.0
var _expand_speed: float = 10.0
var _thickness: float = 1.1
var _clearance_height: float = 0.85
var _damage: float = 35.0
var _hit_player: bool = false


static func spawn(
	tree: SceneTree,
	origin: Vector3,
	start_radius: float,
	max_radius: float,
	expand_speed: float,
	thickness: float,
	clearance_height: float,
	damage: float,
	color: Color,
	player: Node3D,
) -> void:
	if tree == null or tree.current_scene == null:
		return
	var ring: BossShockwaveRing = _take_from_pool()
	if ring == null:
		ring = BossShockwaveRing.new()
		ring._build()
	if ring.get_parent() == null:
		tree.current_scene.add_child(ring)
	ring._activate(
		origin,
		start_radius,
		max_radius,
		expand_speed,
		thickness,
		clearance_height,
		damage,
		color,
		player
	)


static func _take_from_pool() -> BossShockwaveRing:
	while not _pool.is_empty():
		var raw: Variant = _pool.pop_back()
		if is_instance_valid(raw):
			var candidate := raw as BossShockwaveRing
			if candidate != null and candidate.is_inside_tree():
				return candidate
	return null


func _build() -> void:
	if _mesh == null:
		_mesh = TorusMesh.new()
		_mesh.inner_radius = 0.88
		_mesh.outer_radius = 1.0
		_mesh.rings = 24
		_mesh.ring_segments = 8
	_visual = MeshInstance3D.new()
	_visual.mesh = _mesh
	_visual.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_visual)
	visible = false
	set_physics_process(false)


func _activate(
	origin: Vector3,
	start_radius: float,
	max_radius: float,
	expand_speed: float,
	thickness: float,
	clearance_height: float,
	damage: float,
	color: Color,
	player: Node3D,
) -> void:
	global_position = Vector3(origin.x, origin.y + GROUND_OFFSET, origin.z)
	_radius = maxf(start_radius, 0.2)
	_max_radius = maxf(max_radius, _radius + 0.5)
	_expand_speed = maxf(expand_speed, 0.5)
	_thickness = maxf(thickness, 0.2)
	_clearance_height = maxf(clearance_height, 0.1)
	_damage = damage
	_player = player
	_hit_player = false
	_visual.material_override = _get_material(color)
	_visual.scale = Vector3(_radius, 1.0, _radius)
	visible = true
	set_physics_process(true)


static func _get_material(color: Color) -> StandardMaterial3D:
	var key: String = color.to_html()
	if not _materials.has(key):
		var mat := StandardMaterial3D.new()
		mat.albedo_color = color
		mat.emission_enabled = true
		mat.emission = color
		mat.emission_energy_multiplier = 1.8
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_materials[key] = mat
	return _materials[key]


func _physics_process(delta: float) -> void:
	_radius += _expand_speed * delta
	_visual.scale = Vector3(_radius, 1.0, _radius)
	if not _hit_player and _player != null and is_instance_valid(_player):
		var dx: float = _player.global_position.x - global_position.x
		var dz: float = _player.global_position.z - global_position.z
		var flat_dist: float = sqrt(dx * dx + dz * dz)
		if absf(flat_dist - _radius) <= _thickness * 0.5:
			var height_above: float = (
				_player.global_position.y - (global_position.y - GROUND_OFFSET)
			)
			if height_above < _clearance_height:
				_hit_player = true
				if _player.has_method("take_damage"):
					_player.call("take_damage", _damage, global_position)
	if _radius >= _max_radius:
		_recycle()


func _recycle() -> void:
	visible = false
	set_physics_process(false)
	_player = null
	if not _pool.has(self):
		_pool.append(self)
