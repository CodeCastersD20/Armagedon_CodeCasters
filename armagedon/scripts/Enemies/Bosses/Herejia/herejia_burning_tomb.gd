class_name HerejiaBurningTomb
extends StaticBody3D
## Sarcófago ardiente (Herejía, GDD §7.3): escupe columnas de fuego en línea hacia el jugador.
## Destruible por armas (collision_layer = 4 Enemy). Usa pooling.

signal destroyed(tomb: HerejiaBurningTomb)

const ENEMY_LAYER: int = 4
const FLAME_SHOW_SECONDS: float = 0.3

static var _pool: Array = []
static var _tomb_mesh: BoxMesh
static var _flame_mesh: BoxMesh
static var _shape: BoxShape3D
static var _materials: Dictionary = {}

var _visual: MeshInstance3D
var _flame: MeshInstance3D
var _collider: CollisionShape3D
var _player: Node3D
var _hp: float = 70.0
var _life: float = 7.5
var _fire_interval: float = 2.1
var _fire_telegraph: float = 0.75
var _line_length: float = 16.0
var _line_width: float = 1.6
var _damage: float = 35.0
var _cooldown_left: float = 1.0
var _telegraph_left: float = 0.0
var _flame_left: float = 0.0
var _aim_dir: Vector3 = Vector3.FORWARD
var _flame_color: Color = Color(1.0, 0.4, 0.1, 0.85)


static func spawn(
	tree: SceneTree,
	pos: Vector3,
	data: HerejiaBurningTombsData,
	damage: float,
	player: Node3D,
) -> HerejiaBurningTomb:
	if tree == null or tree.current_scene == null:
		return null
	var tomb: HerejiaBurningTomb = _take_from_pool()
	if tomb == null:
		tomb = HerejiaBurningTomb.new()
		tomb._build()
	if tomb.get_parent() == null:
		tree.current_scene.add_child(tomb)
	tomb._activate(pos, data, damage, player)
	return tomb


static func _take_from_pool() -> HerejiaBurningTomb:
	while not _pool.is_empty():
		var raw: Variant = _pool.pop_back()
		if is_instance_valid(raw):
			var candidate := raw as HerejiaBurningTomb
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
	_flame.visible = false
	_collider.disabled = true
	set_physics_process(false)
	_player = null
	if not _pool.has(self):
		_pool.append(self)


func _build() -> void:
	if _tomb_mesh == null:
		_tomb_mesh = BoxMesh.new()
		_tomb_mesh.size = Vector3(1.1, 1.8, 1.1)
	if _flame_mesh == null:
		_flame_mesh = BoxMesh.new()
		_flame_mesh.size = Vector3(1.0, 1.2, 1.0)
	if _shape == null:
		_shape = BoxShape3D.new()
		_shape.size = Vector3(1.2, 1.9, 1.2)
	collision_layer = ENEMY_LAYER
	collision_mask = 0
	_visual = MeshInstance3D.new()
	_visual.mesh = _tomb_mesh
	_visual.position = Vector3(0.0, 0.9, 0.0)
	_visual.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_visual)
	_flame = MeshInstance3D.new()
	_flame.top_level = true
	_flame.mesh = _flame_mesh
	_flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_flame.visible = false
	add_child(_flame)
	_collider = CollisionShape3D.new()
	_collider.shape = _shape
	_collider.position = Vector3(0.0, 0.95, 0.0)
	add_child(_collider)
	visible = false
	set_physics_process(false)


func _activate(pos: Vector3, data: HerejiaBurningTombsData, damage: float, player: Node3D) -> void:
	global_position = pos
	_hp = maxf(data.tomb_hp if data != null else 70.0, 1.0)
	_life = maxf(data.tomb_duration if data != null else 7.5, 1.0)
	_fire_interval = maxf(data.fire_interval if data != null else 2.1, 0.5)
	_fire_telegraph = maxf(data.fire_telegraph if data != null else 0.75, 0.2)
	_line_length = maxf(data.line_length if data != null else 16.0, 2.0)
	_line_width = maxf(data.line_width if data != null else 1.6, 0.5)
	_damage = damage
	var tomb_color: Color = data.tomb_color if data != null else Color(0.28, 0.22, 0.25, 1.0)
	_flame_color = data.flame_color if data != null else Color(1.0, 0.4, 0.1, 0.85)
	_player = player
	_cooldown_left = randf_range(0.4, _fire_interval * 0.6)
	_telegraph_left = 0.0
	_flame_left = 0.0
	_visual.material_override = _get_material(tomb_color, false)
	_flame.material_override = _get_material(_flame_color, true)
	_flame.visible = false
	_collider.disabled = false
	visible = true
	set_physics_process(true)


static func _get_material(color: Color, emissive: bool) -> StandardMaterial3D:
	var key: String = "%s_%s" % [color.to_html(), str(emissive)]
	if not _materials.has(key):
		var mat := StandardMaterial3D.new()
		mat.albedo_color = color
		if emissive:
			mat.emission_enabled = true
			mat.emission = color
			mat.emission_energy_multiplier = 2.2
			mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_materials[key] = mat
	return _materials[key]


func _physics_process(delta: float) -> void:
	_life -= delta
	if _life <= 0.0:
		destroyed.emit(self)
		recycle()
		return
	if _flame_left > 0.0:
		_flame_left -= delta
		if _flame_left <= 0.0:
			_flame.visible = false
	if _telegraph_left > 0.0:
		_telegraph_left -= delta
		if _telegraph_left <= 0.0:
			_spit_flame()
			_cooldown_left = _fire_interval
		return
	_cooldown_left -= delta
	if _cooldown_left <= 0.0:
		_start_telegraph()


func _start_telegraph() -> void:
	_aim_dir = Vector3.FORWARD
	if _player != null and is_instance_valid(_player):
		var diff: Vector3 = _player.global_position - global_position
		diff.y = 0.0
		if diff.length_squared() > 0.0001:
			_aim_dir = diff.normalized()
	_telegraph_left = _fire_telegraph
	(
		TelegraphMarker
		. spawn_line(
			get_tree(),
			global_position,
			global_position + _aim_dir * _line_length,
			_line_width,
			_fire_telegraph,
			_flame_color,
		)
	)


func _spit_flame() -> void:
	_flame_left = FLAME_SHOW_SECONDS
	var center: Vector3 = global_position + _aim_dir * (_line_length * 0.5) + Vector3.UP * 0.7
	var yaw := Basis.looking_at(_aim_dir, Vector3.UP)
	_flame.global_transform = Transform3D(
		yaw.scaled_local(Vector3(_line_width, 1.0, _line_length)), center
	)
	_flame.visible = true
	if _player == null or not is_instance_valid(_player):
		return
	var to_player: Vector3 = _player.global_position - global_position
	to_player.y = 0.0
	var proj: float = to_player.dot(_aim_dir)
	if proj < 0.0 or proj > _line_length:
		return
	var perp: Vector3 = to_player - _aim_dir * proj
	if perp.length() <= _line_width * 0.55 and _player.has_method("take_damage"):
		_player.call("take_damage", _damage, global_position)
