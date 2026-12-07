class_name AvariciaBoulder
extends Node3D
## Peñasco rodante de oro (Avaricia, GDD §7.3): rueda y rebota por la arena. Usa pooling.

const ARENA_RADIUS: float = 22.5
const CENTER_HOLE_RADIUS: float = 6.2
const WORLD_MASK: int = 2
const HIT_COOLDOWN: float = 0.75

static var _pool: Array = []
static var _mesh: SphereMesh
static var _materials: Dictionary = {}
static var _ray: PhysicsRayQueryParameters3D

var _visual: MeshInstance3D
var _dir: Vector3 = Vector3.FORWARD
var _speed: float = 12.0
var _radius: float = 1.25
var _life: float = 7.0
var _bounces_left: int = 5
var _damage: float = 40.0
var _hit_cooldown_left: float = 0.0
var _player: Node3D


static func spawn(
	tree: SceneTree,
	pos: Vector3,
	dir: Vector3,
	speed: float,
	radius: float,
	duration: float,
	max_bounces: int,
	damage: float,
	color: Color,
	player: Node3D,
) -> void:
	if tree == null or tree.current_scene == null:
		return
	var boulder: AvariciaBoulder = _take_from_pool()
	if boulder == null:
		boulder = AvariciaBoulder.new()
		boulder._build()
	if boulder.get_parent() == null:
		tree.current_scene.add_child(boulder)
	boulder._activate(pos, dir, speed, radius, duration, max_bounces, damage, color, player)


static func _take_from_pool() -> AvariciaBoulder:
	while not _pool.is_empty():
		var raw: Variant = _pool.pop_back()
		if is_instance_valid(raw):
			var candidate := raw as AvariciaBoulder
			if candidate != null and candidate.is_inside_tree():
				return candidate
	return null


func _build() -> void:
	if _mesh == null:
		_mesh = SphereMesh.new()
		_mesh.radius = 1.0
		_mesh.height = 2.0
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
	dir: Vector3,
	speed: float,
	radius: float,
	duration: float,
	max_bounces: int,
	damage: float,
	color: Color,
	player: Node3D,
) -> void:
	_radius = maxf(radius, 0.5)
	global_position = Vector3(pos.x, pos.y + _radius, pos.z)
	var flat_dir := Vector3(dir.x, 0.0, dir.z)
	_dir = flat_dir.normalized() if flat_dir.length_squared() > 0.0001 else Vector3.FORWARD
	_speed = maxf(speed, 1.0)
	_life = maxf(duration, 0.5)
	_bounces_left = maxi(max_bounces, 0)
	_damage = damage
	_hit_cooldown_left = 0.0
	_player = player
	_visual.material_override = _get_material(color)
	_visual.scale = Vector3.ONE * _radius
	visible = true
	set_physics_process(true)


static func _get_material(color: Color) -> StandardMaterial3D:
	var key: String = color.to_html()
	if not _materials.has(key):
		var mat := StandardMaterial3D.new()
		mat.albedo_color = color
		mat.metallic = 0.8
		mat.roughness = 0.25
		mat.emission_enabled = true
		mat.emission = color * 0.45
		_materials[key] = mat
	return _materials[key]


func _physics_process(delta: float) -> void:
	_life -= delta
	_hit_cooldown_left = maxf(_hit_cooldown_left - delta, 0.0)
	if _life <= 0.0:
		_recycle()
		return
	var step_vec: Vector3 = _dir * (_speed * delta)
	var next: Vector3 = global_position + step_vec
	if _check_world_bounce(global_position, next) or _check_arena_bounce(next):
		if _bounces_left <= 0:
			_recycle()
			return
		_bounces_left -= 1
	else:
		global_position = next
	var roll_axis: Vector3 = Vector3.UP.cross(_dir)
	if roll_axis.length_squared() > 0.0001:
		_visual.rotate(roll_axis.normalized(), (_speed * delta) / _radius)
	if _hit_cooldown_left <= 0.0 and _player != null and is_instance_valid(_player):
		var diff: Vector3 = _player.global_position + Vector3.UP - global_position
		if diff.length() <= _radius + 0.65:
			_hit_cooldown_left = HIT_COOLDOWN
			if _player.has_method("take_damage"):
				_player.call("take_damage", _damage, global_position)


func _check_world_bounce(from: Vector3, to: Vector3) -> bool:
	if _ray == null:
		_ray = PhysicsRayQueryParameters3D.new()
		_ray.collision_mask = WORLD_MASK
	_ray.from = from
	_ray.to = to + _dir * _radius
	var hit: Dictionary = get_world_3d().direct_space_state.intersect_ray(_ray)
	if hit.is_empty():
		return false
	var normal: Vector3 = hit["normal"]
	normal.y = 0.0
	if normal.length_squared() > 0.0001:
		_dir = _dir.bounce(normal.normalized()).normalized()
	else:
		_dir = -_dir
	return true


func _check_arena_bounce(next: Vector3) -> bool:
	var flat := Vector2(next.x, next.z)
	var dist: float = flat.length()
	if dist < 0.001:
		return false
	if dist >= ARENA_RADIUS - _radius:
		var normal := Vector3(-flat.x / dist, 0.0, -flat.y / dist)
		_dir = _dir.bounce(normal).normalized()
		return true
	if dist <= CENTER_HOLE_RADIUS + _radius:
		var normal := Vector3(flat.x / dist, 0.0, flat.y / dist)
		_dir = _dir.bounce(normal).normalized()
		return true
	return false


func _recycle() -> void:
	visible = false
	set_physics_process(false)
	_player = null
	if not _pool.has(self):
		_pool.append(self)
