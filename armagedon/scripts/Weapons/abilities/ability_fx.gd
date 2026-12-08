class_name AbilityFx
extends RefCounted
## Efectos visuales de las habilidades de arma (GDD §6.4) con pooling: rayo de luz, anillo de
## onda y cono de fuego. Mallas y materiales se crean una vez; los nodos se reutilizan
## (Weapon._pool_take/_pool_release). Cada efecto crece y se desvanece con un tween corto.

enum Kind { BEAM, RING, CONE }

const META_TWEEN: StringName = &"_ability_fx_tween"

static var _pools: Dictionary = {}
static var _meshes: Dictionary = {}
static var _materials: Dictionary = {}


## Columna de luz que cae del cielo sobre `pos` (Juicio).
static func spawn_beam(
	tree: SceneTree, pos: Vector3, height: float, radius: float, color: Color, seconds: float
) -> void:
	var node := _take(tree, Kind.BEAM, color)
	if node == null:
		return
	node.global_transform = Transform3D(
		Basis.from_scale(Vector3(radius, height, radius)), pos + Vector3.UP * (height * 0.5)
	)
	_fade(node, Kind.BEAM, Vector3(radius * 0.15, height, radius * 0.15), seconds)


## Anillo plano que se abre hasta `radius` (onda de choque, giro de fuego).
static func spawn_ring(
	tree: SceneTree, pos: Vector3, radius: float, color: Color, seconds: float
) -> void:
	var node := _take(tree, Kind.RING, color)
	if node == null:
		return
	node.global_transform = Transform3D(Basis.from_scale(Vector3.ONE * 0.3), pos)
	_fade(node, Kind.RING, Vector3(radius, 1.0, radius), seconds)


## Cono de fuego desde `origin` hacia `dir` (Bala de Dragón).
static func spawn_cone(
	tree: SceneTree,
	origin: Vector3,
	dir: Vector3,
	length: float,
	half_angle_degrees: float,
	color: Color,
	seconds: float
) -> void:
	var node := _take(tree, Kind.CONE, color)
	if node == null or dir.length_squared() < 0.0001:
		return
	var width: float = tan(deg_to_rad(clampf(half_angle_degrees, 1.0, 80.0))) * length
	# La malla del cono apunta a +Y con la punta abajo: se gira para que la punta quede en el arma.
	var basis_look := Basis.looking_at(dir.normalized(), Vector3.UP)
	var aim := basis_look * Basis(Vector3.RIGHT, -PI * 0.5)
	node.global_transform = Transform3D(
		aim * Basis.from_scale(Vector3(width * 0.3, length * 0.3, width * 0.3)),
		origin + dir.normalized() * (length * 0.15)
	)
	var end_basis := aim * Basis.from_scale(Vector3(width, length, width))
	var end_pos: Vector3 = origin + dir.normalized() * (length * 0.5)
	_fade_transform(node, Kind.CONE, Transform3D(end_basis, end_pos), seconds)


## Dibuja cada efecto una vez frente a la cámara para compilar sus shaders al cargar.
static func prewarm(tree: SceneTree, pos: Vector3, color: Color) -> void:
	for kind: int in [Kind.BEAM, Kind.RING, Kind.CONE]:
		var node := _take(tree, kind, color)
		if node == null:
			return
		node.global_transform = Transform3D(Basis.from_scale(Vector3.ONE * 0.01), pos)
		_fade(node, kind, Vector3.ONE * 0.01, 0.1)


static func _take(tree: SceneTree, kind: int, color: Color) -> MeshInstance3D:
	if tree == null or tree.current_scene == null:
		return null
	if not _pools.has(kind):
		_pools[kind] = []
	var node: MeshInstance3D = Weapon._pool_take(_pools[kind], tree.current_scene)
	node.mesh = _get_mesh(kind)
	node.material_override = _get_material(color)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.transparency = 0.0
	if node.has_meta(META_TWEEN):
		var old := node.get_meta(META_TWEEN) as Tween
		if old != null and old.is_valid():
			old.kill()
	return node


static func _fade(node: MeshInstance3D, kind: int, end_scale: Vector3, seconds: float) -> void:
	var end_xform := Transform3D(Basis.from_scale(end_scale), node.global_position)
	_fade_transform(node, kind, end_xform, seconds)


static func _fade_transform(
	node: MeshInstance3D, kind: int, end_xform: Transform3D, seconds: float
) -> void:
	var duration: float = maxf(seconds, 0.05)
	var tween := node.create_tween().set_parallel(true)
	(
		tween
		. tween_property(node, "global_transform", end_xform, duration)
		. set_trans(Tween.TRANS_EXPO)
		. set_ease(Tween.EASE_OUT)
	)
	tween.tween_property(node, "transparency", 1.0, duration).set_ease(Tween.EASE_IN)
	tween.chain().tween_callback(Weapon._pool_release.bind(node, _pools[kind]))
	node.set_meta(META_TWEEN, tween)


static func _get_mesh(kind: int) -> Mesh:
	if _meshes.has(kind):
		return _meshes[kind]
	var mesh: Mesh
	match kind:
		Kind.RING:
			var torus := TorusMesh.new()
			torus.inner_radius = 0.85
			torus.outer_radius = 1.0
			torus.rings = 24
			torus.ring_segments = 6
			mesh = torus
		Kind.CONE:
			var cone := CylinderMesh.new()
			cone.top_radius = 1.0
			cone.bottom_radius = 0.0
			cone.height = 1.0
			cone.radial_segments = 10
			cone.rings = 1
			mesh = cone
		_:
			var beam := CylinderMesh.new()
			beam.top_radius = 1.0
			beam.bottom_radius = 1.0
			beam.height = 1.0
			beam.radial_segments = 8
			beam.rings = 1
			mesh = beam
	_meshes[kind] = mesh
	return mesh


static func _get_material(color: Color) -> StandardMaterial3D:
	var key: String = color.to_html()
	if _materials.has(key):
		return _materials[key]
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.albedo_color = color
	_materials[key] = mat
	return mat
