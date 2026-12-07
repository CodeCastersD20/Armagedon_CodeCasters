class_name TraicionIceZone
extends Node3D
## Zona de suelo helado (Traición, GDD §7.3): reduce la fricción del jugador para que patine.

static var _pool: Array = []
static var _mesh: CylinderMesh
static var _materials: Dictionary = {}

var _visual: MeshInstance3D
var _player: Node3D
var _radius: float = 4.2
var _life: float = 8.0
var _friction_mult: float = 0.12


static func spawn(
	tree: SceneTree, pos: Vector3, data: TraicionIceFloorData, player: Node3D
) -> void:
	if tree == null or tree.current_scene == null:
		return
	var zone: TraicionIceZone = _take_from_pool()
	if zone == null:
		zone = TraicionIceZone.new()
		zone._build()
	if zone.get_parent() == null:
		tree.current_scene.add_child(zone)
	zone._activate(pos, data, player)


static func _take_from_pool() -> TraicionIceZone:
	while not _pool.is_empty():
		var raw: Variant = _pool.pop_back()
		if is_instance_valid(raw):
			var candidate := raw as TraicionIceZone
			if candidate != null and candidate.is_inside_tree():
				return candidate
	return null


func _build() -> void:
	if _mesh == null:
		_mesh = CylinderMesh.new()
		_mesh.top_radius = 1.0
		_mesh.bottom_radius = 1.0
		_mesh.height = 0.04
		_mesh.radial_segments = 16
		_mesh.rings = 1
	_visual = MeshInstance3D.new()
	_visual.mesh = _mesh
	_visual.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_visual)
	visible = false
	set_physics_process(false)


func _activate(pos: Vector3, data: TraicionIceFloorData, player: Node3D) -> void:
	global_position = pos + Vector3.UP * 0.05
	_radius = maxf(data.zone_radius if data != null else 4.2, 0.5)
	_life = maxf(data.zone_duration if data != null else 8.0, 0.5)
	_friction_mult = clampf(data.friction_multiplier if data != null else 0.12, 0.02, 1.0)
	_player = player
	var color: Color = data.ice_color if data != null else Color(0.55, 0.88, 1.0, 0.55)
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
		mat.emission = color * 0.45
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_materials[key] = mat
	return _materials[key]


func _physics_process(delta: float) -> void:
	_life -= delta
	if _life <= 0.0:
		_recycle()
		return
	var p := _player as Player
	if p == null or not is_instance_valid(p):
		return
	var diff: Vector3 = p.global_position - global_position
	if Vector2(diff.x, diff.z).length() <= _radius and absf(diff.y) < 1.5:
		p.friction_multiplier = minf(p.friction_multiplier, _friction_mult)
		p.friction_time_left = maxf(p.friction_time_left, 0.25)


func _recycle() -> void:
	visible = false
	set_physics_process(false)
	_player = null
	if not _pool.has(self):
		_pool.append(self)
