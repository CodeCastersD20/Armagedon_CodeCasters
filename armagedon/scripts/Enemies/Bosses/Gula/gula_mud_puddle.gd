class_name GulaMudPuddle
extends Node3D
## Charco de lodo (Gula, GDD §7.3): zona en el suelo que ralentiza al jugador. Usa pooling.

static var _pool: Array = []
static var _mesh: CylinderMesh
static var _materials: Dictionary = {}

var _visual: MeshInstance3D
var _player: Node3D
var _radius: float = 3.2
var _life: float = 7.0
var _slow_multiplier: float = 0.55
var _slow_duration: float = 0.4


static func spawn(
	tree: SceneTree,
	pos: Vector3,
	radius: float,
	duration: float,
	slow_multiplier: float,
	slow_duration: float,
	color: Color,
	player: Node3D,
) -> void:
	if tree == null or tree.current_scene == null:
		return
	var puddle: GulaMudPuddle = _take_from_pool()
	if puddle == null:
		puddle = GulaMudPuddle.new()
		puddle._build()
	if puddle.get_parent() == null:
		tree.current_scene.add_child(puddle)
	puddle._activate(pos, radius, duration, slow_multiplier, slow_duration, color, player)


static func _take_from_pool() -> GulaMudPuddle:
	while not _pool.is_empty():
		var raw: Variant = _pool.pop_back()
		if is_instance_valid(raw):
			var candidate := raw as GulaMudPuddle
			if candidate != null and candidate.is_inside_tree():
				return candidate
	return null


func _build() -> void:
	if _mesh == null:
		_mesh = CylinderMesh.new()
		_mesh.top_radius = 1.0
		_mesh.bottom_radius = 1.0
		_mesh.height = 0.04
		_mesh.radial_segments = 14
		_mesh.rings = 1
	_visual = MeshInstance3D.new()
	_visual.mesh = _mesh
	_visual.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_visual)
	visible = false
	set_physics_process(false)


func _activate(
	pos: Vector3,
	radius: float,
	duration: float,
	slow_multiplier: float,
	slow_duration: float,
	color: Color,
	player: Node3D,
) -> void:
	global_position = pos + Vector3.UP * 0.05
	_radius = maxf(radius, 0.5)
	_life = maxf(duration, 0.5)
	_slow_multiplier = clampf(slow_multiplier, 0.1, 1.0)
	_slow_duration = maxf(slow_duration, 0.1)
	_player = player
	_visual.material_override = _get_material(color)
	_visual.scale = Vector3(_radius, 1.0, _radius)
	visible = true
	set_physics_process(true)


static func _get_material(color: Color) -> StandardMaterial3D:
	var key: String = color.to_html()
	if not _materials.has(key):
		var mat := StandardMaterial3D.new()
		mat.albedo_color = color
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
		p.slow_multiplier = minf(p.slow_multiplier, _slow_multiplier)
		p.slow_time_left = maxf(p.slow_time_left, _slow_duration)


func _recycle() -> void:
	visible = false
	set_physics_process(false)
	_player = null
	if not _pool.has(self):
		_pool.append(self)
