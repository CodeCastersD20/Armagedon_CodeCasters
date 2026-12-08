class_name HerejiaFalseFaithTrap
extends Node3D
## Esfera trampa de «Falsa fe» (Herejía, GDD §7.3): imita Vida/Fe y explota al acercarse.

const BOB_SPEED: float = 3.5

static var _pool: Array = []
static var _mesh: SphereMesh
static var _materials: Dictionary = {}

var _visual: MeshInstance3D
var _player: Node3D
var _life: float = 10.0
var _age: float = 0.0
var _base_y: float = 0.65
var _trigger_radius: float = 1.8
var _explosion_radius: float = 3.6
var _damage: float = 35.0


static func spawn(
	tree: SceneTree,
	pos: Vector3,
	duration: float,
	trigger_radius: float,
	explosion_radius: float,
	damage: float,
	color: Color,
	player: Node3D,
) -> void:
	if tree == null or tree.current_scene == null:
		return
	var trap: HerejiaFalseFaithTrap = _take_from_pool()
	if trap == null:
		trap = HerejiaFalseFaithTrap.new()
		trap._build()
	if trap.get_parent() == null:
		tree.current_scene.add_child(trap)
	trap._activate(pos, duration, trigger_radius, explosion_radius, damage, color, player)


static func _take_from_pool() -> HerejiaFalseFaithTrap:
	while not _pool.is_empty():
		var raw: Variant = _pool.pop_back()
		if is_instance_valid(raw):
			var candidate := raw as HerejiaFalseFaithTrap
			if candidate != null and candidate.is_inside_tree():
				return candidate
	return null


func _build() -> void:
	if _mesh == null:
		_mesh = SphereMesh.new()
		_mesh.radius = 0.36
		_mesh.height = 0.72
		_mesh.radial_segments = 10
		_mesh.rings = 5
	_visual = MeshInstance3D.new()
	_visual.mesh = _mesh
	_visual.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_visual)
	visible = false
	set_physics_process(false)


func _activate(
	pos: Vector3,
	duration: float,
	trigger_radius: float,
	explosion_radius: float,
	damage: float,
	color: Color,
	player: Node3D,
) -> void:
	_base_y = pos.y + 0.65
	global_position = Vector3(pos.x, _base_y, pos.z)
	_life = maxf(duration, 1.0)
	_age = randf() * TAU
	_trigger_radius = maxf(trigger_radius, 0.5)
	_explosion_radius = maxf(explosion_radius, 1.0)
	_damage = damage
	_player = player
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
		mat.emission_energy_multiplier = 1.8
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_materials[key] = mat
	return _materials[key]


func _physics_process(delta: float) -> void:
	_life -= delta
	_age += delta
	if _life <= 0.0:
		_recycle()
		return
	global_position.y = _base_y + sin(_age * BOB_SPEED) * 0.14
	if _player == null or not is_instance_valid(_player):
		return
	var diff: Vector3 = _player.global_position - global_position
	if Vector2(diff.x, diff.z).length() <= _trigger_radius and absf(diff.y) < 2.0:
		_explode()


func _explode() -> void:
	ExplosionFx.spawn(get_tree(), global_position, _explosion_radius)
	if _player != null and is_instance_valid(_player):
		var diff: Vector3 = _player.global_position - global_position
		if Vector2(diff.x, diff.z).length() <= _explosion_radius:
			if _player.has_method("take_damage"):
				_player.call("take_damage", _damage, global_position)
	_recycle()


func _recycle() -> void:
	visible = false
	set_physics_process(false)
	_player = null
	if not _pool.has(self):
		_pool.append(self)
