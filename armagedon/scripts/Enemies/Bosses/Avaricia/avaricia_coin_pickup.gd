class_name AvariciaCoinPickup
extends Node3D
## Moneda real de «Lluvia de monedas» (Avaricia, GDD §7.3): da Esquirlas al recogerla.

const SPIN_SPEED: float = 3.2

static var _pool: Array = []
static var _mesh: CylinderMesh
static var _materials: Dictionary = {}

var _visual: MeshInstance3D
var _player: Node3D
var _life: float = 8.0
var _pickup_radius: float = 1.6
var _shards: int = 15


static func spawn(
	tree: SceneTree,
	pos: Vector3,
	duration: float,
	pickup_radius: float,
	shards: int,
	color: Color,
	player: Node3D,
) -> void:
	if tree == null or tree.current_scene == null:
		return
	var coin: AvariciaCoinPickup = _take_from_pool()
	if coin == null:
		coin = AvariciaCoinPickup.new()
		coin._build()
	if coin.get_parent() == null:
		tree.current_scene.add_child(coin)
	coin._activate(pos, duration, pickup_radius, shards, color, player)


static func _take_from_pool() -> AvariciaCoinPickup:
	while not _pool.is_empty():
		var raw: Variant = _pool.pop_back()
		if is_instance_valid(raw):
			var candidate := raw as AvariciaCoinPickup
			if candidate != null and candidate.is_inside_tree():
				return candidate
	return null


func _build() -> void:
	if _mesh == null:
		_mesh = CylinderMesh.new()
		_mesh.top_radius = 0.45
		_mesh.bottom_radius = 0.45
		_mesh.height = 0.1
		_mesh.radial_segments = 12
	_visual = MeshInstance3D.new()
	_visual.mesh = _mesh
	_visual.rotation.x = PI * 0.5
	_visual.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_visual)
	visible = false
	set_physics_process(false)


func _activate(
	pos: Vector3,
	duration: float,
	pickup_radius: float,
	shards: int,
	color: Color,
	player: Node3D,
) -> void:
	global_position = pos + Vector3.UP * 0.65
	_life = maxf(duration, 0.5)
	_pickup_radius = maxf(pickup_radius, 0.5)
	_shards = maxi(shards, 1)
	_player = player
	_visual.material_override = _get_material(color)
	visible = true
	set_physics_process(true)


static func _get_material(color: Color) -> StandardMaterial3D:
	var key: String = color.to_html()
	if not _materials.has(key):
		var mat := StandardMaterial3D.new()
		mat.albedo_color = color
		mat.metallic = 0.85
		mat.emission_enabled = true
		mat.emission = color * 0.7
		_materials[key] = mat
	return _materials[key]


func _physics_process(delta: float) -> void:
	_life -= delta
	if _life <= 0.0:
		_recycle()
		return
	_visual.rotate_y(SPIN_SPEED * delta)
	if _player == null or not is_instance_valid(_player):
		return
	var diff: Vector3 = _player.global_position - global_position
	if Vector2(diff.x, diff.z).length() <= _pickup_radius and absf(diff.y) < 2.0:
		var economy: Node = get_tree().get_first_node_in_group("economy")
		if economy != null and economy.has_method("add_shards"):
			economy.call("add_shards", _shards)
		_recycle()


func _recycle() -> void:
	visible = false
	set_physics_process(false)
	_player = null
	if not _pool.has(self):
		_pool.append(self)
