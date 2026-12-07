class_name ViolenciaBloodTideWave
extends Node3D
## Ola de sangre (Violencia, GDD §7.3): cruza la arena; hay que saltarla o subir a cobertura.

const SWEEP_HALF_SPAN: float = 23.0

static var _pool: Array = []
static var _mesh: BoxMesh
static var _materials: Dictionary = {}

var _visual: MeshInstance3D
var _dir: Vector3 = Vector3.FORWARD
var _perp: Vector3 = Vector3.RIGHT
var _speed: float = 10.0
var _dist_left: float = 46.0
var _width: float = 46.0
var _depth: float = 2.2
var _clearance: float = 0.9
var _ground_y: float = 0.0
var _damage: float = 40.0
var _hit_player: bool = false
var _player: Node3D


static func spawn(
	tree: SceneTree,
	origin: Vector3,
	dir: Vector3,
	data: ViolenciaBloodTideData,
	damage: float,
	player: Node3D,
) -> void:
	if tree == null or tree.current_scene == null:
		return
	var wave: ViolenciaBloodTideWave = _take_from_pool()
	if wave == null:
		wave = ViolenciaBloodTideWave.new()
		wave._build()
	if wave.get_parent() == null:
		tree.current_scene.add_child(wave)
	wave._activate(origin, dir, data, damage, player)


static func _take_from_pool() -> ViolenciaBloodTideWave:
	while not _pool.is_empty():
		var raw: Variant = _pool.pop_back()
		if is_instance_valid(raw):
			var candidate := raw as ViolenciaBloodTideWave
			if candidate != null and candidate.is_inside_tree():
				return candidate
	return null


func _build() -> void:
	if _mesh == null:
		_mesh = BoxMesh.new()
		_mesh.size = Vector3(1.0, 0.95, 1.0)
	_visual = MeshInstance3D.new()
	_visual.mesh = _mesh
	_visual.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_visual)
	visible = false
	set_physics_process(false)


func _activate(
	origin: Vector3,
	dir: Vector3,
	data: ViolenciaBloodTideData,
	damage: float,
	player: Node3D,
) -> void:
	_dir = Vector3(dir.x, 0.0, dir.z).normalized()
	_perp = Vector3(-_dir.z, 0.0, _dir.x)
	_speed = maxf(data.wave_speed if data != null else 10.0, 1.0)
	_width = maxf(data.wave_width if data != null else 46.0, 4.0)
	_depth = maxf(data.wave_depth if data != null else 2.2, 0.5)
	_clearance = maxf(data.jump_clearance_height if data != null else 0.9, 0.2)
	_ground_y = origin.y
	_dist_left = SWEEP_HALF_SPAN * 2.0
	_damage = damage
	_hit_player = false
	_player = player
	global_position = Vector3(origin.x, _ground_y + 0.48, origin.z)
	var yaw := Basis.looking_at(_dir, Vector3.UP)
	_visual.transform = Transform3D(yaw.scaled_local(Vector3(_width, 1.0, _depth)), Vector3.ZERO)
	var color: Color = data.wave_color if data != null else Color(0.65, 0.04, 0.08, 0.85)
	_visual.material_override = _get_material(color)
	visible = true
	set_physics_process(true)


static func _get_material(color: Color) -> StandardMaterial3D:
	var key: String = color.to_html()
	if not _materials.has(key):
		var mat := StandardMaterial3D.new()
		mat.albedo_color = color
		mat.emission_enabled = true
		mat.emission = color * 0.7
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_materials[key] = mat
	return _materials[key]


func _physics_process(delta: float) -> void:
	var step_dist: float = _speed * delta
	global_position += _dir * step_dist
	_dist_left -= step_dist
	if not _hit_player and _player != null and is_instance_valid(_player):
		var diff: Vector3 = _player.global_position - global_position
		var along: float = absf(diff.x * _dir.x + diff.z * _dir.z)
		var across: float = absf(diff.x * _perp.x + diff.z * _perp.z)
		var height_above: float = _player.global_position.y - _ground_y
		if along <= _depth * 0.5 and across <= _width * 0.5 and height_above < _clearance:
			_hit_player = true
			if _player.has_method("take_damage"):
				_player.call("take_damage", _damage, global_position)
	if _dist_left <= 0.0:
		_recycle()


func _recycle() -> void:
	visible = false
	set_physics_process(false)
	_player = null
	if not _pool.has(self):
		_pool.append(self)
