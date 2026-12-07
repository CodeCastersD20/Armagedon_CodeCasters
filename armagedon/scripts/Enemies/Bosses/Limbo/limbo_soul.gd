class_name LimboSoul
extends StaticBody3D
## Alma en pena (Limbo, GDD §7.3): flota hacia el jugador y explota al tocarlo; destruible a
## tiros (collision_layer = 4 Enemy para que los hitscans/melee la detecten). Usa pooling.

const ENEMY_LAYER: int = 4
const BOB_AMPLITUDE: float = 0.16
const BOB_SPEED: float = 4.0

static var _pool: Array = []
static var _mesh: SphereMesh
static var _shape: SphereShape3D
static var _materials: Dictionary = {}

var _visual: MeshInstance3D
var _collider: CollisionShape3D
var _player: Node3D
var _hp: float = 35.0
var _speed: float = 4.2
var _life: float = 9.0
var _age: float = 0.0
var _touch_radius: float = 1.1
var _explosion_radius: float = 3.2
var _damage: float = 30.0
var _base_y: float = 1.4
var _source_pos: Vector3 = Vector3.ZERO


static func spawn(
	tree: SceneTree,
	pos: Vector3,
	player: Node3D,
	hp: float,
	speed: float,
	lifetime: float,
	touch_radius: float,
	explosion_radius: float,
	damage: float,
	color: Color,
) -> void:
	if tree == null or tree.current_scene == null:
		return
	var soul: LimboSoul = _take_from_pool()
	if soul == null:
		soul = LimboSoul.new()
		soul._build()
	if soul.get_parent() == null:
		tree.current_scene.add_child(soul)
	soul._activate(pos, player, hp, speed, lifetime, touch_radius, explosion_radius, damage, color)


static func _take_from_pool() -> LimboSoul:
	while not _pool.is_empty():
		var raw: Variant = _pool.pop_back()
		if is_instance_valid(raw):
			var candidate := raw as LimboSoul
			if candidate != null and candidate.is_inside_tree():
				return candidate
	return null


func take_damage(amount: float, _is_critical: bool = false, _ignore_armor: bool = false) -> void:
	if not visible:
		return
	_hp -= amount
	if _hp <= 0.0:
		_recycle()


func _build() -> void:
	if _mesh == null:
		_mesh = SphereMesh.new()
		_mesh.radius = 0.42
		_mesh.height = 0.84
		_mesh.radial_segments = 10
		_mesh.rings = 5
	if _shape == null:
		_shape = SphereShape3D.new()
		_shape.radius = 0.55
	collision_layer = ENEMY_LAYER
	collision_mask = 0
	_visual = MeshInstance3D.new()
	_visual.mesh = _mesh
	_visual.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_visual)
	_collider = CollisionShape3D.new()
	_collider.shape = _shape
	add_child(_collider)
	visible = false
	set_physics_process(false)


func _activate(
	pos: Vector3,
	player: Node3D,
	hp: float,
	speed: float,
	lifetime: float,
	touch_radius: float,
	explosion_radius: float,
	damage: float,
	color: Color,
) -> void:
	global_position = pos
	_base_y = pos.y
	_source_pos = pos
	_player = player
	_hp = maxf(hp, 1.0)
	_speed = maxf(speed, 0.5)
	_life = maxf(lifetime, 0.5)
	_age = randf() * TAU
	_touch_radius = maxf(touch_radius, 0.4)
	_explosion_radius = maxf(explosion_radius, 0.5)
	_damage = damage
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
		mat.emission = color
		mat.emission_energy_multiplier = 2.0
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_materials[key] = mat
	return _materials[key]


func _physics_process(delta: float) -> void:
	_life -= delta
	_age += delta
	if _life <= 0.0:
		_recycle()
		return
	if _player == null or not is_instance_valid(_player):
		return
	var target: Vector3 = _player.global_position + Vector3.UP * 1.1
	var to_target: Vector3 = target - global_position
	var dist: float = to_target.length()
	if dist <= _touch_radius:
		_explode()
		return
	if dist > 0.001:
		var step_pos: Vector3 = global_position + (to_target / dist) * _speed * delta
		_base_y = lerpf(_base_y, target.y, minf(delta * 2.0, 1.0))
		step_pos.y = _base_y + sin(_age * BOB_SPEED) * BOB_AMPLITUDE
		global_position = step_pos


func _explode() -> void:
	ExplosionFx.spawn(get_tree(), global_position, _explosion_radius)
	if _player != null and is_instance_valid(_player):
		var center: Vector3 = _player.global_position + Vector3.UP
		if center.distance_to(global_position) <= _explosion_radius:
			if _player.has_method("take_damage"):
				_player.call("take_damage", _damage, _source_pos)
	_recycle()


func _recycle() -> void:
	visible = false
	_collider.disabled = true
	set_physics_process(false)
	_player = null
	if not _pool.has(self):
		_pool.append(self)
