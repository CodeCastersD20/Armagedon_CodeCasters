class_name HerejiaGroundFireWave
extends Node3D
## Ola de fuego por el suelo (Herejía, GDD §7.3): avanza en línea hacia el jugador. Usa pooling.

static var _pool: Array = []
static var _mesh: BoxMesh
static var _materials: Dictionary = {}

var _visual: MeshInstance3D
var _dir: Vector3 = Vector3.FORWARD
var _speed: float = 11.0
var _dist_left: float = 20.0
var _width: float = 1.6
var _damage: float = 32.0
var _hit_player: bool = false
var _player: Node3D


static func spawn(
	tree: SceneTree,
	pos: Vector3,
	dir: Vector3,
	speed: float,
	length: float,
	width: float,
	damage: float,
	color: Color,
	player: Node3D,
) -> void:
	if tree == null or tree.current_scene == null:
		return
	var wave: HerejiaGroundFireWave = _take_from_pool()
	if wave == null:
		wave = HerejiaGroundFireWave.new()
		wave._build()
	if wave.get_parent() == null:
		tree.current_scene.add_child(wave)
	wave._activate(pos, dir, speed, length, width, damage, color, player)


static func _take_from_pool() -> HerejiaGroundFireWave:
	while not _pool.is_empty():
		var raw: Variant = _pool.pop_back()
		if is_instance_valid(raw):
			var candidate := raw as HerejiaGroundFireWave
			if candidate != null and candidate.is_inside_tree():
				return candidate
	return null


func _build() -> void:
	if _mesh == null:
		_mesh = BoxMesh.new()
		_mesh.size = Vector3(1.0, 1.3, 1.2)
	_visual = MeshInstance3D.new()
	_visual.mesh = _mesh
	_visual.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_visual)
	visible = false
	set_physics_process(false)


func _activate(
	pos: Vector3,
	dir: Vector3,
	speed: float,
	length: float,
	width: float,
	damage: float,
	color: Color,
	player: Node3D,
) -> void:
	global_position = pos + Vector3.UP * 0.65
	_dir = Vector3(dir.x, 0.0, dir.z).normalized()
	_speed = maxf(speed, 1.0)
	_dist_left = maxf(length, 2.0)
	_width = maxf(width, 0.5)
	_damage = damage
	_hit_player = false
	_player = player
	var yaw := Basis.looking_at(_dir, Vector3.UP)
	_visual.transform = Transform3D(yaw.scaled_local(Vector3(_width, 1.0, 1.0)), Vector3.ZERO)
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
		mat.emission_energy_multiplier = 2.2
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_materials[key] = mat
	return _materials[key]


func _physics_process(delta: float) -> void:
	var step_dist: float = _speed * delta
	global_position += _dir * step_dist
	_dist_left -= step_dist
	if not _hit_player and _player != null and is_instance_valid(_player):
		var diff: Vector3 = _player.global_position - (global_position - Vector3.UP * 0.65)
		var flat := Vector2(diff.x, diff.z)
		if flat.length() <= _width * 0.65 and diff.y < 1.3:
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
