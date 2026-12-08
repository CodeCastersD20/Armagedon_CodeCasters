class_name MerchantStallProps
extends RefCounted
## Construye el mostrador octogonal, los 8 postes y los props decorativos del quiosco del Mercante
## sin colisiones que traben al jugador y limpiando luces/cámaras embebidas de los FBX (#51).

const SCENE_CRATES_BARRELS: PackedScene = preload(
	"res://assets/models/props/dungeon/crates_and_barrels.glb"
)
const SCENE_AMMO_PISTOL: PackedScene = preload(
	"res://assets/models/props/ammo/mdl_item_ammo_pistol.fbx"
)
const SCENE_AMMO_ROCKET: PackedScene = preload(
	"res://assets/models/props/ammo/mdl_item_ammo_rocket.fbx"
)
const SCENE_CHEST: PackedScene = preload("res://assets/models/coliseo/chest.fbx")
const SCENE_CANDLE: PackedScene = preload("res://assets/models/coliseo/candle_01.fbx")

const TEX_CRATES: Texture2D = preload("res://assets/models/props/dungeon/crates_and_barrels_2.png")
const TEX_AMMO_PISTOL: Texture2D = preload("res://assets/models/props/ammo/t_ammo_pistol.png")
const TEX_AMMO_ROCKET: Texture2D = preload("res://assets/models/props/ammo/t_ammo_rocket.png")
const TEX_DUNGEON_MAP: Texture2D = preload("res://assets/textures/coliseo/dungeon_map.png")
const TEX_CANDLE: Texture2D = preload("res://assets/textures/coliseo/tex_candle_01.png")
const TEX_PLANKS: Texture2D = preload("res://assets/textures/coliseo/tex_planks_01.png")
const TEX_METAL: Texture2D = preload("res://assets/textures/coliseo/tex_metal_01.png")

const KIOSK_SIDES: int = 8
const COUNTER_APOTHEM: float = 1.66
const POST_RING_RADIUS: float = 1.84


## Pobla un contenedor hijo sobre `KioskBody` con la estructura octogonal y los props sin colisión.
static func populate(kiosk_root: Node3D) -> Node3D:
	var props_root := Node3D.new()
	props_root.name = "StallProps"
	kiosk_root.add_child(props_root)

	var mat_wood: StandardMaterial3D = _make_triplanar_mat(
		TEX_PLANKS, Color(0.72, 0.56, 0.42, 1.0), 0.92, 0.0, 0.65
	)
	var mat_wood_dark: StandardMaterial3D = _make_triplanar_mat(
		TEX_PLANKS, Color(0.54, 0.4, 0.3, 1.0), 0.92, 0.0, 0.75
	)
	var mat_iron: StandardMaterial3D = _make_triplanar_mat(
		TEX_METAL, Color(0.42, 0.4, 0.44, 1.0), 0.86, 0.15, 0.6
	)
	var mat_crates: StandardMaterial3D = _make_nearest_mat(TEX_CRATES, Color(0.76, 0.7, 0.64, 1.0))
	var mat_pistol: StandardMaterial3D = _make_nearest_mat(
		TEX_AMMO_PISTOL, Color(0.84, 0.82, 0.78, 1.0)
	)
	var mat_rocket: StandardMaterial3D = _make_nearest_mat(
		TEX_AMMO_ROCKET, Color(0.84, 0.82, 0.78, 1.0)
	)
	var mat_dungeon: StandardMaterial3D = _make_nearest_mat(
		TEX_DUNGEON_MAP, Color(0.7, 0.64, 0.58, 1.0)
	)
	var mat_candle: StandardMaterial3D = _make_nearest_mat(TEX_CANDLE, Color(0.92, 0.84, 0.72, 1.0))
	mat_candle.emission_enabled = true
	mat_candle.emission = Color(1.0, 0.58, 0.18, 1.0)
	mat_candle.emission_energy_multiplier = 0.28

	_build_octagonal_structure(props_root, mat_wood, mat_wood_dark, mat_iron)
	_place_crates_and_barrels(props_root, mat_crates)
	_place_ammo_props(props_root, mat_pistol, mat_rocket)
	_place_candles_and_chest(props_root, mat_candle, mat_dungeon)
	return props_root


static func _make_nearest_mat(tex: Texture2D, tint: Color) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = tex
	mat.albedo_color = tint
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	mat.metallic = 0.0
	mat.roughness = 0.92
	mat.emission_enabled = false
	return mat


static func _make_triplanar_mat(
	tex: Texture2D, tint: Color, rough: float, metal: float, uv_scale: float
) -> StandardMaterial3D:
	var mat: StandardMaterial3D = _make_nearest_mat(tex, tint)
	mat.roughness = rough
	mat.metallic = metal
	mat.uv1_triplanar = true
	mat.uv1_scale = Vector3(uv_scale, uv_scale, uv_scale)
	return mat


## Construye mostrador circular octogonal bajo + 8 postes delgados + vigas de cornisa.
static func _build_octagonal_structure(
	parent: Node3D,
	mat_wood: StandardMaterial3D,
	mat_wood_dark: StandardMaterial3D,
	mat_iron: StandardMaterial3D
) -> void:
	var counter_wall_mesh := BoxMesh.new()
	counter_wall_mesh.size = Vector3(1.44, 0.9, 0.36)
	var counter_top_mesh := BoxMesh.new()
	counter_top_mesh.size = Vector3(1.56, 0.08, 0.5)
	var counter_band_mesh := BoxMesh.new()
	counter_band_mesh.size = Vector3(1.46, 0.08, 0.39)
	var beam_mesh := BoxMesh.new()
	beam_mesh.size = Vector3(1.5, 0.16, 0.16)
	var post_mesh := BoxMesh.new()
	post_mesh.size = Vector3(0.15, 2.66, 0.15)
	var collar_mesh := BoxMesh.new()
	collar_mesh.size = Vector3(0.22, 0.12, 0.22)

	for i: int in KIOSK_SIDES:
		var side_angle: float = float(i) * TAU / float(KIOSK_SIDES)
		var dir := Vector3(sin(side_angle), 0.0, cos(side_angle))
		var counter_pos: Vector3 = dir * COUNTER_APOTHEM
		_add_struct_mesh(
			parent, counter_wall_mesh, counter_pos + Vector3(0.0, 0.61, 0.0), side_angle, mat_wood
		)
		_add_struct_mesh(
			parent, counter_top_mesh, counter_pos + Vector3(0.0, 1.1, 0.0), side_angle, mat_iron
		)
		_add_struct_mesh(
			parent, counter_band_mesh, counter_pos + Vector3(0.0, 0.92, 0.0), side_angle, mat_iron
		)
		_add_struct_mesh(
			parent,
			beam_mesh,
			dir * (COUNTER_APOTHEM + 0.08) + Vector3(0.0, 2.68, 0.0),
			side_angle,
			mat_wood_dark
		)

		var post_angle: float = side_angle + PI / float(KIOSK_SIDES)
		var post_pos := Vector3(sin(post_angle), 0.0, cos(post_angle)) * POST_RING_RADIUS
		_add_struct_mesh(
			parent, post_mesh, post_pos + Vector3(0.0, 1.49, 0.0), post_angle, mat_wood_dark
		)
		_add_struct_mesh(
			parent, collar_mesh, post_pos + Vector3(0.0, 0.22, 0.0), post_angle, mat_iron
		)
		_add_struct_mesh(
			parent, collar_mesh, post_pos + Vector3(0.0, 2.72, 0.0), post_angle, mat_iron
		)


static func _add_struct_mesh(
	parent: Node3D, mesh: Mesh, pos: Vector3, yaw: float, mat: Material
) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	mi.rotation.y = yaw
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)


## Extrae sub-mallas concretas de crates_and_barrels.glb para colocarlas sin encimarlas.
static func _place_crates_and_barrels(parent: Node3D, mat: StandardMaterial3D) -> void:
	var src := SCENE_CRATES_BARRELS.instantiate() as Node3D
	if src == null:
		return
	var mesh_map: Dictionary = {}
	for node in src.find_children("*", "MeshInstance3D", true, false):
		var mi := node as MeshInstance3D
		if mi != null and mi.mesh != null:
			mesh_map[mi.name] = mi.mesh
	src.free()

	# Flanco oeste-noroeste sobre la base circular (despejado de los aros de armas).
	_add_mesh_prop(parent, mesh_map.get("Crate_1"), Vector3(-2.36, 0.0, -1.04), 0.28, 0.95, mat)
	_add_mesh_prop(parent, mesh_map.get("Crate_2"), Vector3(-2.34, 0.54, -1.02), -0.25, 0.85, mat)
	_add_mesh_prop(parent, mesh_map.get("Barrel_1"), Vector3(-2.54, 0.0, -0.24), 0.5, 0.96, mat)

	# Flanco este-noreste: barril vertical y tonel horizontal en soporte.
	_add_mesh_prop(parent, mesh_map.get("Barrel_1"), Vector3(2.36, 0.0, -1.02), -0.4, 0.96, mat)
	_add_mesh_prop(parent, mesh_map.get("Barrel_Stand"), Vector3(2.54, 0.0, -0.22), 0.35, 0.92, mat)
	_add_mesh_prop(parent, mesh_map.get("Barrel_2_keg"), Vector3(2.54, 0.2, -0.22), 0.35, 0.88, mat)

	# Interior trasero del quiosco (detrás del Mercante).
	_add_mesh_prop(parent, mesh_map.get("Chest_1"), Vector3(-0.82, 0.16, -0.92), 0.32, 0.88, mat)
	_add_mesh_prop(
		parent, mesh_map.get("Chest_1_lid"), Vector3(-0.82, 0.61, -0.92), 0.32, 0.88, mat
	)


static func _add_mesh_prop(
	parent: Node3D,
	mesh_raw: Variant,
	pos: Vector3,
	yaw: float,
	uniform_scale: float,
	mat: StandardMaterial3D
) -> void:
	var mesh := mesh_raw as Mesh
	if mesh == null:
		return
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.scale = Vector3.ONE * uniform_scale
	var bounds: AABB = mesh.get_aabb()
	var center: Vector3 = bounds.get_center()
	mi.position = Vector3(
		pos.x - center.x * uniform_scale,
		pos.y - bounds.position.y * uniform_scale,
		pos.z - center.z * uniform_scale
	)
	mi.rotation.y = yaw
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)


static func _place_ammo_props(
	parent: Node3D, mat_pistol: StandardMaterial3D, mat_rocket: StandardMaterial3D
) -> void:
	# Cajas de munición de pistola sobre el mostrador circular (frente despejado para el Mercante).
	_place_grounded_fbx(
		SCENE_AMMO_PISTOL, Vector3(-1.16, 1.14, 1.18), 0.11, 0.72, mat_pistol, parent
	)
	_place_grounded_fbx(
		SCENE_AMMO_PISTOL, Vector3(-1.42, 1.14, 0.78), 0.11, 1.05, mat_pistol, parent
	)
	_place_grounded_fbx(
		SCENE_AMMO_PISTOL, Vector3(1.16, 1.14, 1.18), 0.11, -0.68, mat_pistol, parent
	)
	# Cajas de cohetes sobre la base circular, junto a los barriles.
	_place_grounded_fbx(
		SCENE_AMMO_ROCKET, Vector3(2.08, 0.0, -1.68), 0.09, -0.45, mat_rocket, parent
	)
	_place_grounded_fbx(
		SCENE_AMMO_ROCKET, Vector3(-2.08, 0.0, -1.68), 0.09, 0.55, mat_rocket, parent
	)


static func _place_candles_and_chest(
	parent: Node3D, mat_candle: StandardMaterial3D, mat_dungeon: StandardMaterial3D
) -> void:
	_place_grounded_fbx(SCENE_CANDLE, Vector3(-0.78, 1.14, 1.56), 0.055, 0.35, mat_candle, parent)
	_place_grounded_fbx(SCENE_CANDLE, Vector3(0.78, 1.14, 1.56), 0.055, -0.5, mat_candle, parent)
	_place_grounded_fbx(SCENE_CHEST, Vector3(0.84, 0.16, -0.92), 0.088, -0.38, mat_dungeon, parent)


static func _place_grounded_fbx(
	scene: PackedScene,
	pos: Vector3,
	uniform_scale: float,
	yaw: float,
	mat: StandardMaterial3D,
	parent: Node3D
) -> void:
	if scene == null:
		return
	var holder := Node3D.new()
	holder.position = pos
	holder.rotation.y = yaw
	var inst := scene.instantiate() as Node3D
	if inst == null:
		holder.queue_free()
		return
	holder.add_child(inst)
	_strip_imported_extras(inst)
	var bounds: AABB = _compute_aabb(inst)
	var center: Vector3 = bounds.get_center()
	inst.scale = Vector3.ONE * uniform_scale
	inst.position = Vector3(
		-center.x * uniform_scale, -bounds.position.y * uniform_scale, -center.z * uniform_scale
	)
	for node in inst.find_children("*", "MeshInstance3D", true, false):
		var mi := node as MeshInstance3D
		if mi == null or mi.mesh == null:
			continue
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for s: int in mi.mesh.get_surface_count():
			mi.set_surface_override_material(s, mat)
	parent.add_child(holder)


## Elimina luces y cámaras embebidas de los modelos FBX exportados desde Blender (evita 1000W).
static func _strip_imported_extras(root: Node) -> void:
	for node in root.find_children("*", "Light3D", true, false):
		node.queue_free()
	for node in root.find_children("*", "Camera3D", true, false):
		node.queue_free()


static func _compute_aabb(root: Node3D) -> AABB:
	var result := AABB()
	var has_bounds: bool = false
	var stack: Array[Array] = [[root, Transform3D.IDENTITY]]
	while not stack.is_empty():
		var pair: Array = stack.pop_back()
		var node := pair[0] as Node3D
		var xform: Transform3D = pair[1] as Transform3D
		if node is MeshInstance3D:
			var mi := node as MeshInstance3D
			if mi.mesh != null:
				var transformed: AABB = xform * mi.get_aabb()
				if not has_bounds:
					result = transformed
					has_bounds = true
				else:
					result = result.merge(transformed)
		for child: Node in node.get_children():
			if child is Node3D:
				var c3 := child as Node3D
				stack.append([c3, xform * c3.transform])
	return result
