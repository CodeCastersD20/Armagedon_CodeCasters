class_name TelegraphMarker
extends RefCounted
## Marca de aviso en el suelo de los ataques de jefe (GDD §7.3): un contorno tenue del área y un
## relleno que crece hasta llenarla justo cuando llega el golpe. Mallas y materiales se crean
## una vez y los nodos van en un pool (nada de new() por ataque).

const GROUND_OFFSET: float = 0.06
const META_TWEEN: StringName = &"_telegraph_tween"

static var _pool: Array = []
static var _disc_mesh: CylinderMesh
static var _box_mesh: BoxMesh
static var _materials: Dictionary = {}


## Círculo de radio `radius` en `pos` que se llena en `seconds`.
static func spawn_circle(
	tree: SceneTree, pos: Vector3, radius: float, seconds: float, color: Color
) -> void:
	_ensure_meshes()
	var ground: Vector3 = pos + Vector3.UP * GROUND_OFFSET
	var full := Basis.from_scale(Vector3(radius, 1.0, radius))
	var outline := _take(tree, _disc_mesh, Color(color, color.a * 0.35))
	var fill := _take(tree, _disc_mesh, color)
	if outline == null or fill == null:
		return
	outline.global_transform = Transform3D(full, ground)
	fill.global_transform = Transform3D(Basis.from_scale(Vector3(0.05, 1.0, 0.05)), ground)
	_grow(fill, Transform3D(full, ground + Vector3.UP * 0.01), seconds)
	_release_after(outline, seconds)


## Línea de `from` a `to` (ancho `width`) que se llena en `seconds`.
static func spawn_line(
	tree: SceneTree, from: Vector3, to: Vector3, width: float, seconds: float, color: Color
) -> void:
	_ensure_meshes()
	var flat := Vector3(to.x - from.x, 0.0, to.z - from.z)
	var length: float = flat.length()
	if length < 0.01:
		return
	var outline := _take(tree, _box_mesh, Color(color, color.a * 0.35))
	var fill := _take(tree, _box_mesh, color)
	if outline == null or fill == null:
		return
	var yaw := Basis.looking_at(flat / length, Vector3.UP)
	var center: Vector3 = from + flat * 0.5 + Vector3.UP * GROUND_OFFSET
	outline.global_transform = Transform3D(yaw.scaled_local(Vector3(width, 1.0, length)), center)
	fill.global_transform = Transform3D(yaw.scaled_local(Vector3(0.05, 1.0, length)), center)
	var end := Transform3D(
		yaw.scaled_local(Vector3(width, 1.0, length)), center + Vector3.UP * 0.01
	)
	_grow(fill, end, seconds)
	_release_after(outline, seconds)


## Dibuja una marca unos fotogramas frente a la cámara para compilar su shader al cargar.
static func prewarm(tree: SceneTree) -> void:
	var camera: Camera3D = tree.root.get_camera_3d() if tree != null else null
	if camera == null:
		return
	var pos: Vector3 = camera.global_position - camera.global_basis.z * 1.5
	spawn_circle(tree, pos, 0.01, 0.1, Color(1.0, 0.1, 0.05, 0.55))


static func _ensure_meshes() -> void:
	if _disc_mesh == null:
		_disc_mesh = CylinderMesh.new()
		_disc_mesh.top_radius = 1.0
		_disc_mesh.bottom_radius = 1.0
		_disc_mesh.height = 0.02
		_disc_mesh.radial_segments = 24
		_disc_mesh.rings = 1
	if _box_mesh == null:
		_box_mesh = BoxMesh.new()
		_box_mesh.size = Vector3(1.0, 0.02, 1.0)


static func _take(tree: SceneTree, mesh: Mesh, color: Color) -> MeshInstance3D:
	if tree == null or tree.current_scene == null:
		return null
	var node: MeshInstance3D = null
	while not _pool.is_empty() and node == null:
		var raw: Variant = _pool.pop_back()
		if is_instance_valid(raw):
			var candidate := raw as MeshInstance3D
			if candidate != null and candidate.is_inside_tree():
				node = candidate
	if node == null:
		node = MeshInstance3D.new()
		node.top_level = true
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		tree.current_scene.add_child(node)
	if node.has_meta(META_TWEEN):
		var old := node.get_meta(META_TWEEN) as Tween
		if old != null and old.is_valid():
			old.kill()
	node.mesh = mesh
	node.material_override = _get_material(color)
	node.visible = true
	return node


static func _grow(node: MeshInstance3D, end_xform: Transform3D, seconds: float) -> void:
	var duration: float = maxf(seconds, 0.05)
	var tween := node.create_tween()
	tween.tween_property(node, "global_transform", end_xform, duration)
	tween.tween_callback(_release.bind(node))
	node.set_meta(META_TWEEN, tween)


static func _release_after(node: MeshInstance3D, seconds: float) -> void:
	var tween := node.create_tween()
	tween.tween_interval(maxf(seconds, 0.05))
	tween.tween_callback(_release.bind(node))
	node.set_meta(META_TWEEN, tween)


static func _release(raw: Variant) -> void:
	if not is_instance_valid(raw):
		return
	var node := raw as MeshInstance3D
	if node != null and not _pool.has(node):
		node.visible = false
		_pool.append(node)


static func _get_material(color: Color) -> StandardMaterial3D:
	var key: String = color.to_html()
	if _materials.has(key):
		return _materials[key]
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.albedo_color = color
	_materials[key] = mat
	return mat
