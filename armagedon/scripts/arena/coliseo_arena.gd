class_name ColiseoArena
extends Node3D
## Viste el Coliseo con arquitectura PSX (columnas, ruinas, bordillos, portones y braseros)
## manteniendo pasillos >= 6 m, colisiones simples y compatibilidad con CircleAtmosphere (#51).

const SCENE_PILLAR: PackedScene = preload("res://assets/models/coliseo/pillar.fbx")
const SCENE_PILLAR_BROKEN: PackedScene = preload(
	"res://assets/models/coliseo/pillar_collapsed_01.fbx"
)
const SCENE_PILLAR_FALLEN: PackedScene = preload(
	"res://assets/models/coliseo/pillar_collapsed_02.fbx"
)
const SCENE_WALL_RUIN: PackedScene = preload("res://assets/models/coliseo/wall_ruin.fbx")
const SCENE_STAIRS_WIDE: PackedScene = preload("res://assets/models/coliseo/stairs_wide.fbx")
const SCENE_BLOCK_HALF: PackedScene = preload("res://assets/models/coliseo/block_half.fbx")
const SCENE_ARCH: PackedScene = preload("res://assets/models/coliseo/arch.fbx")
const SCENE_ARCH_FENCE: PackedScene = preload("res://assets/models/coliseo/arch_fence.fbx")
const SCENE_DEBRIS: PackedScene = preload("res://assets/models/coliseo/debris.fbx")

const TEX_DUNGEON_MAP: Texture2D = preload("res://assets/textures/coliseo/dungeon_map.png")
const TEX_PILLAR: Texture2D = preload("res://assets/textures/coliseo/tex_pillar_01.png")
const TEX_METAL: Texture2D = preload("res://assets/textures/coliseo/tex_metal_01.png")
const TEX_STAIR: Texture2D = preload("res://assets/textures/coliseo/tex_stair_02.png")

const BASE_DUNGEON_COLOR: Color = Color(0.76, 0.72, 0.7, 1.0)
const BASE_PILLAR_COLOR: Color = Color(0.68, 0.64, 0.62, 1.0)
const BASE_STAIR_COLOR: Color = Color(0.7, 0.66, 0.64, 1.0)
const BRAZIER_LIGHT_COLOR: Color = Color(0.95, 0.36, 0.08, 1.0)
const BRAZIER_BASE_ENERGY: float = 0.95
const BRAZIER_FLICKER_AMP: float = 0.18
const BRAZIER_RANGE: float = 7.5
const BRAZIER_ATTENUATION: float = 1.4
const TORCH_LIGHT_COLOR: Color = Color(1.0, 0.44, 0.12, 1.0)
const TORCH_BASE_ENERGY: float = 1.35
const TORCH_RANGE: float = 8.5
const TORCH_ATTENUATION: float = 1.35
const WORLD_COLLISION_LAYER: int = 2
const ASH_PARTICLE_COUNT: int = 32
const DEFAULT_LAYOUT: ArenaLayoutData = preload("res://data/arena_layout.tres")

@export var layout_data: ArenaLayoutData

var _dungeon_mat: StandardMaterial3D
var _pillar_mat: StandardMaterial3D
var _stair_mat: StandardMaterial3D
var _metal_mat: StandardMaterial3D
var _torch_wood_mat: StandardMaterial3D
var _torch_flame_mat: StandardMaterial3D
var _torch_post_mesh: CylinderMesh
var _torch_cup_mesh: CylinderMesh
var _torch_flame_mesh: BoxMesh
var _brazier_lights: Array[OmniLight3D] = []
var _torch_flames: Array[MeshInstance3D] = []
var _flicker_time: float = 0.0
var _props_root: Node3D
var _collision_body: StaticBody3D


func _ready() -> void:
	add_to_group("coliseo_arena")
	if layout_data == null:
		layout_data = DEFAULT_LAYOUT
	_build_shared_materials()
	_props_root = Node3D.new()
	_props_root.name = "ArquitecturaPSX"
	add_child(_props_root)
	_collision_body = StaticBody3D.new()
	_collision_body.name = "CoberturasColision"
	_collision_body.collision_layer = WORLD_COLLISION_LAYER
	_collision_body.collision_mask = 0
	add_child(_collision_body)

	_build_center_pit_rim()
	_build_cover_ring()
	_build_mobility_zones()
	_build_spawn_gates()
	_build_torches()
	_build_ambient_ash()


func _process(delta: float) -> void:
	if _brazier_lights.is_empty():
		set_process(false)
		return
	_flicker_time += delta
	for i: int in _brazier_lights.size():
		var light: OmniLight3D = _brazier_lights[i]
		if light == null or not is_instance_valid(light):
			continue
		var phase: float = _flicker_time * (5.2 + float(i) * 0.7) + float(i) * 1.9
		var wave: float = sin(phase) * 0.6 + sin(phase * 2.3) * 0.4
		var base_energy: float = float(light.get_meta("base_energy", BRAZIER_BASE_ENERGY))
		light.light_energy = base_energy + wave * BRAZIER_FLICKER_AMP
		if i < _torch_flames.size():
			var flame: MeshInstance3D = _torch_flames[i]
			if flame != null and is_instance_valid(flame):
				var s: float = 1.0 + wave * 0.14
				flame.scale = Vector3(s, 1.0 + wave * 0.22, s)


## Ajusta el tinte de piedra de los props del Coliseo al cambiar de círculo (CircleAtmosphere).
func apply_circle_tint(fog_color: Color, blend_amount: float, active: bool) -> void:
	var target_tint: Color = fog_color.lightened(0.28)
	if _dungeon_mat != null:
		_dungeon_mat.albedo_color = (
			BASE_DUNGEON_COLOR.lerp(target_tint, blend_amount) if active else BASE_DUNGEON_COLOR
		)
	if _pillar_mat != null:
		_pillar_mat.albedo_color = (
			BASE_PILLAR_COLOR.lerp(target_tint, blend_amount) if active else BASE_PILLAR_COLOR
		)
	if _stair_mat != null:
		_stair_mat.albedo_color = (
			BASE_STAIR_COLOR.lerp(target_tint, blend_amount) if active else BASE_STAIR_COLOR
		)


func _build_shared_materials() -> void:
	_dungeon_mat = StandardMaterial3D.new()
	_dungeon_mat.albedo_texture = TEX_DUNGEON_MAP
	_dungeon_mat.albedo_color = BASE_DUNGEON_COLOR
	_dungeon_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	_dungeon_mat.metallic = 0.0
	_dungeon_mat.roughness = 0.94
	_dungeon_mat.emission_enabled = false

	_pillar_mat = StandardMaterial3D.new()
	_pillar_mat.albedo_texture = TEX_PILLAR
	_pillar_mat.albedo_color = BASE_PILLAR_COLOR
	_pillar_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	_pillar_mat.uv1_triplanar = true
	_pillar_mat.uv1_scale = Vector3(0.42, 0.42, 0.42)
	_pillar_mat.metallic = 0.0
	_pillar_mat.roughness = 0.93
	_pillar_mat.emission_enabled = false

	_stair_mat = StandardMaterial3D.new()
	_stair_mat.albedo_texture = TEX_STAIR
	_stair_mat.albedo_color = BASE_STAIR_COLOR
	_stair_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	_stair_mat.uv1_triplanar = true
	_stair_mat.uv1_scale = Vector3(0.45, 0.45, 0.45)
	_stair_mat.metallic = 0.0
	_stair_mat.roughness = 0.94
	_stair_mat.emission_enabled = false

	_metal_mat = StandardMaterial3D.new()
	_metal_mat.albedo_texture = TEX_METAL
	_metal_mat.albedo_color = Color(0.48, 0.46, 0.5, 1.0)
	_metal_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	_metal_mat.uv1_triplanar = true
	_metal_mat.uv1_scale = Vector3(0.55, 0.55, 0.55)
	_metal_mat.metallic = 0.15
	_metal_mat.roughness = 0.86
	_metal_mat.emission_enabled = false

	_torch_wood_mat = StandardMaterial3D.new()
	_torch_wood_mat.albedo_color = Color(0.22, 0.14, 0.09, 1.0)
	_torch_wood_mat.metallic = 0.0
	_torch_wood_mat.roughness = 0.95

	_torch_flame_mat = StandardMaterial3D.new()
	_torch_flame_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_torch_flame_mat.albedo_color = Color(1.0, 0.62, 0.16, 1.0)

	_torch_post_mesh = CylinderMesh.new()
	_torch_post_mesh.top_radius = 0.07
	_torch_post_mesh.bottom_radius = 0.05
	_torch_post_mesh.height = 0.62
	_torch_post_mesh.radial_segments = 6

	_torch_cup_mesh = CylinderMesh.new()
	_torch_cup_mesh.top_radius = 0.14
	_torch_cup_mesh.bottom_radius = 0.08
	_torch_cup_mesh.height = 0.16
	_torch_cup_mesh.radial_segments = 6

	_torch_flame_mesh = BoxMesh.new()
	_torch_flame_mesh.size = Vector3(0.16, 0.28, 0.16)


## Reborde metálico al ras del suelo alrededor de HuecoCentral (sin colisión para no trabar).
func _build_center_pit_rim() -> void:
	var rim := MeshInstance3D.new()
	rim.name = "RebordeHuecoCentral"
	var torus := TorusMesh.new()
	var pit_radius: float = layout_data.center_hole_radius if layout_data != null else 5.0
	var safe_radius: float = layout_data.center_safe_radius if layout_data != null else 5.4
	torus.inner_radius = maxf(pit_radius - 0.04, 0.5)
	torus.outer_radius = safe_radius + 0.02
	torus.rings = 24
	torus.ring_segments = 6
	rim.mesh = torus
	rim.material_override = _metal_mat
	rim.position = Vector3(0.0, 0.01, 0.0)
	rim.scale = Vector3(1.0, 0.14, 1.0)
	rim.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_props_root.add_child(rim)


## Anillo balanceado de 6 coberturas (4 pilares diagonales + 2 ruinas laterales E/O).
func _build_cover_ring() -> void:
	var cover_root := Node3D.new()
	cover_root.name = "Coberturas"
	_props_root.add_child(cover_root)

	# Pilares monumentales al Norte (enmarcan la AgujaTrono sin taparla).
	for side: float in [-1.0, 1.0]:
		var pos := Vector3(side * 10.0, 0.0, -10.0)
		_place_fbx(SCENE_PILLAR, pos, Vector3(0.38, 0.21, 0.38), 0.0, _dungeon_mat, cover_root)
		_add_pillar_plinth(pos, Vector3(2.35, 0.45, 2.35), cover_root)
		_add_box_collider(pos + Vector3(0.0, 3.1, 0.0), Vector3(2.2, 6.2, 2.2), 0.0)

	# Pilares fracturados al Sur (abren líneas de tiro desde el spawn del jugador).
	for side: float in [-1.0, 1.0]:
		var pos := Vector3(side * 10.0, 0.0, 10.0)
		var yaw: float = 0.75 if side > 0.0 else -0.65
		_place_fbx(
			SCENE_PILLAR_BROKEN, pos, Vector3(0.39, 0.39, 0.39), yaw, _dungeon_mat, cover_root
		)
		_add_pillar_plinth(pos, Vector3(2.35, 0.42, 2.35), cover_root)
		_place_fbx(
			SCENE_DEBRIS,
			pos + Vector3(side * 0.9, 0.0, 0.75),
			Vector3(0.22, 0.22, 0.22),
			yaw + 1.1,
			_dungeon_mat,
			cover_root
		)
		_add_box_collider(pos + Vector3(0.0, 1.9, 0.0), Vector3(2.2, 3.8, 2.2), 0.0)

	# Ruina lateral Oeste (-14, 0, 0): muro en ruina tangencial.
	var west_pos := Vector3(-14.0, 0.0, 0.0)
	_place_fbx(
		SCENE_WALL_RUIN, west_pos, Vector3(0.17, 0.16, 0.22), PI * 0.5, _dungeon_mat, cover_root
	)
	_place_fbx(
		SCENE_DEBRIS,
		west_pos + Vector3(0.6, 0.0, -1.2),
		Vector3(0.2, 0.2, 0.2),
		0.4,
		_dungeon_mat,
		cover_root
	)
	_add_box_collider(west_pos + Vector3(0.0, 1.6, 0.0), Vector3(1.15, 3.2, 3.2), 0.0)

	# Ruina lateral Este (+14, 0, 0): columna quebrada + fuste caído.
	var east_pos := Vector3(14.0, 0.0, 0.0)
	_place_fbx(
		SCENE_PILLAR_BROKEN,
		east_pos + Vector3(0.0, 0.0, -0.7),
		Vector3(0.32, 0.32, 0.32),
		1.2,
		_dungeon_mat,
		cover_root
	)
	_place_fbx(
		SCENE_PILLAR_FALLEN,
		east_pos + Vector3(0.0, 0.0, 0.55),
		Vector3(0.2, 0.24, 0.24),
		PI * 0.5,
		_dungeon_mat,
		cover_root
	)
	_add_box_collider(east_pos + Vector3(0.0, 1.5, 0.0), Vector3(1.35, 3.0, 3.1), 0.0)


func _add_pillar_plinth(pos: Vector3, size: Vector3, parent: Node3D) -> void:
	var plinth := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	plinth.mesh = box
	plinth.material_override = _pillar_mat
	plinth.position = pos + Vector3(0.0, size.y * 0.5, 0.0)
	parent.add_child(plinth)


## 4 zonas de movilidad perimetrales (2 terrazas con escalera E/O + 2 bordillos bajos al Norte).
func _build_mobility_zones() -> void:
	var mobility_root := Node3D.new()
	mobility_root.name = "BordillosMovilidad"
	_props_root.add_child(mobility_root)

	# Terrazas con escalera ancha en muros Este y Oeste (6.4 m libres frente a ruinas laterales).
	for side: float in [-1.0, 1.0]:
		var yaw: float = 0.0 if side > 0.0 else PI
		var stair_pos := Vector3(side * 22.1, 0.0, 0.0)
		_place_fbx(
			SCENE_STAIRS_WIDE,
			stair_pos,
			Vector3(0.13, 0.13, 0.13),
			yaw,
			_dungeon_mat,
			mobility_root
		)
		var deck_pos := Vector3(side * 24.0, 0.0, 0.0)
		_place_fbx(
			SCENE_BLOCK_HALF, deck_pos, Vector3(0.10, 0.13, 0.26), yaw, _stair_mat, mobility_root
		)
		# Colisión simple en rampa continua (evita trabar dash/slide o pathfinding en peldaños).
		var ramp_angle: float = atan2(1.3, 2.6)
		var ramp_col := CollisionShape3D.new()
		var ramp_shape := BoxShape3D.new()
		ramp_shape.size = Vector3(2.92, 0.36, 5.2)
		ramp_col.shape = ramp_shape
		var tilt_z: float = ramp_angle if side > 0.0 else -ramp_angle
		ramp_col.transform = Transform3D(
			Basis(Vector3.FORWARD, -tilt_z), Vector3(side * 22.1, 0.50, 0.0)
		)
		_collision_body.add_child(ramp_col)
		_add_box_collider(Vector3(side * 24.0, 0.65, 0.0), Vector3(2.1, 1.3, 5.2), 0.0)

	# 2 bordillos bajos flanqueando la AgujaTrono para salto / doble salto / dash aéreo.
	for side: float in [-1.0, 1.0]:
		var ledge_pos := Vector3(side * 7.2, 0.0, -21.8)
		var ledge_yaw: float = -side * 0.3
		_place_fbx(
			SCENE_BLOCK_HALF,
			ledge_pos,
			Vector3(0.14, 0.115, 0.14),
			ledge_yaw,
			_stair_mat,
			mobility_root
		)
		_add_box_collider(ledge_pos + Vector3(0.0, 0.575, 0.0), Vector3(2.8, 1.15, 2.8), ledge_yaw)


## 4 portones de spawn con reja adosados al muro interior en las diagonales + luz cálida sutil.
func _build_spawn_gates() -> void:
	var gates_root := Node3D.new()
	gates_root.name = "PortonesSpawn"
	_props_root.add_child(gates_root)

	var gate_radius: float = layout_data.spawn_gate_radius if layout_data != null else 24.3
	var diag: float = gate_radius / sqrt(2.0)
	var gate_positions: Array[Vector3] = [
		Vector3(diag, 0.0, -diag),
		Vector3(-diag, 0.0, -diag),
		Vector3(diag, 0.0, diag),
		Vector3(-diag, 0.0, diag),
	]
	for i: int in gate_positions.size():
		var pos: Vector3 = gate_positions[i]
		var yaw: float = atan2(-pos.x, -pos.z)
		_place_fbx(SCENE_ARCH, pos, Vector3(0.30, 0.32, 0.30), yaw, _dungeon_mat, gates_root)
		_place_fbx(
			SCENE_ARCH_FENCE,
			pos + Vector3(-pos.x, 0.0, -pos.z).normalized() * 0.18,
			Vector3(0.30, 0.32, 0.30),
			yaw,
			_metal_mat,
			gates_root
		)
		var inward: Vector3 = Vector3(-pos.x, 0.0, -pos.z).normalized()
		_add_torch(
			pos + inward * 1.1 + Vector3(0.0, 2.35, 0.0),
			yaw,
			"BraseroPorton%d" % (i + 1),
			gates_root,
			BRAZIER_RANGE,
			BRAZIER_BASE_ENERGY,
			BRAZIER_LIGHT_COLOR,
			BRAZIER_ATTENUATION
		)


## Antorchas visibles con zonas de iluminación cálida en pilares y muros cardinales.
func _build_torches() -> void:
	var torches_root := Node3D.new()
	torches_root.name = "Antorchas"
	_props_root.add_child(torches_root)

	# 4 antorchas en los pilares diagonales del anillo de cobertura, apuntando al centro.
	var pillar_positions: Array[Vector3] = [
		Vector3(-10.0, 0.0, -10.0),
		Vector3(10.0, 0.0, -10.0),
		Vector3(-10.0, 0.0, 10.0),
		Vector3(10.0, 0.0, 10.0),
	]
	for i: int in pillar_positions.size():
		var pillar_pos: Vector3 = pillar_positions[i]
		var inward: Vector3 = Vector3(-pillar_pos.x, 0.0, -pillar_pos.z).normalized()
		var yaw: float = atan2(inward.x, inward.z)
		_add_torch(
			pillar_pos + inward * 1.25 + Vector3(0.0, 2.15, 0.0),
			yaw,
			"AntorchaPilar%d" % (i + 1),
			torches_root,
			TORCH_RANGE,
			TORCH_BASE_ENERGY,
			TORCH_LIGHT_COLOR,
			TORCH_ATTENUATION
		)

	# 4 antorchas cardinales (frente al trono y muros S/E/O) para iluminar el perímetro.
	var wall_positions: Array[Vector3] = [
		Vector3(0.0, 2.4, -20.8),
		Vector3(0.0, 2.4, 24.4),
		Vector3(24.4, 2.4, 0.0),
		Vector3(-24.4, 2.4, 0.0),
	]
	for i: int in wall_positions.size():
		var wall_pos: Vector3 = wall_positions[i]
		var yaw: float = atan2(-wall_pos.x, -wall_pos.z)
		_add_torch(
			wall_pos,
			yaw,
			"AntorchaMuro%d" % (i + 1),
			torches_root,
			TORCH_RANGE,
			TORCH_BASE_ENERGY,
			TORCH_LIGHT_COLOR,
			TORCH_ATTENUATION
		)


func _add_torch(
	pos: Vector3,
	yaw: float,
	torch_name: String,
	parent: Node3D,
	light_range: float,
	energy: float,
	color: Color,
	attenuation: float,
) -> void:
	var mount := Node3D.new()
	mount.name = torch_name
	mount.position = pos
	mount.rotation.y = yaw
	parent.add_child(mount)

	var post := MeshInstance3D.new()
	post.mesh = _torch_post_mesh
	post.material_override = _torch_wood_mat
	post.position = Vector3(0.0, 0.0, 0.12)
	post.rotation.x = 0.35
	post.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mount.add_child(post)

	var cup := MeshInstance3D.new()
	cup.mesh = _torch_cup_mesh
	cup.material_override = _metal_mat
	cup.position = Vector3(0.0, 0.31, 0.23)
	cup.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mount.add_child(cup)

	var flame := MeshInstance3D.new()
	flame.mesh = _torch_flame_mesh
	flame.material_override = _torch_flame_mat
	flame.position = Vector3(0.0, 0.50, 0.23)
	flame.rotation.y = PI * 0.25
	flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mount.add_child(flame)
	_torch_flames.append(flame)

	var light := OmniLight3D.new()
	light.position = Vector3(0.0, 0.62, 0.35)
	light.light_color = color
	light.light_energy = energy
	light.omni_range = light_range
	light.omni_attenuation = attenuation
	light.shadow_enabled = false
	light.set_meta("base_energy", energy)
	mount.add_child(light)
	_brazier_lights.append(light)


## Partículas discretas de ceniza flotante de bajo costo (1 solo nodo, sin sombras).
func _build_ambient_ash() -> void:
	var ash := CPUParticles3D.new()
	ash.name = "CenizaAmbiental"
	ash.position = Vector3(0.0, 3.5, 0.0)
	ash.amount = ASH_PARTICLE_COUNT
	ash.lifetime = 6.0
	ash.preprocess = 3.0
	ash.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	ash.emission_box_extents = Vector3(20.0, 3.0, 20.0)
	ash.direction = Vector3(0.2, 1.0, -0.15)
	ash.spread = 45.0
	ash.gravity = Vector3(0.0, 0.08, 0.0)
	ash.initial_velocity_min = 0.25
	ash.initial_velocity_max = 0.65
	ash.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	var ember_mat := StandardMaterial3D.new()
	ember_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ember_mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	ember_mat.albedo_color = Color(1.0, 0.52, 0.24, 0.72)
	ember_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA

	var quad := QuadMesh.new()
	quad.size = Vector2(0.07, 0.07)
	quad.material = ember_mat
	ash.mesh = quad
	_props_root.add_child(ash)


func _place_fbx(
	scene: PackedScene,
	world_pos: Vector3,
	scale_vec: Vector3,
	yaw: float,
	mat: Material,
	parent: Node3D
) -> Node3D:
	if scene == null:
		return null
	var holder := Node3D.new()
	holder.position = world_pos
	holder.rotation.y = yaw
	var inst := scene.instantiate() as Node3D
	if inst == null:
		holder.queue_free()
		return null
	holder.add_child(inst)
	_strip_imported_extras(inst)
	var bounds: AABB = _compute_local_aabb(inst)
	var center: Vector3 = bounds.get_center()
	inst.scale = scale_vec
	inst.position = Vector3(
		-center.x * scale_vec.x, -bounds.position.y * scale_vec.y, -center.z * scale_vec.z
	)
	_apply_material_recursive(inst, mat)
	parent.add_child(holder)
	return holder


func _add_box_collider(center_pos: Vector3, size: Vector3, yaw: float) -> void:
	var col := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	col.shape = box
	col.transform = Transform3D(Basis(Vector3.UP, yaw), center_pos)
	_collision_body.add_child(col)


func _strip_imported_extras(root: Node) -> void:
	for node in root.find_children("*", "Light3D", true, false):
		node.queue_free()
	for node in root.find_children("*", "Camera3D", true, false):
		node.queue_free()


func _apply_material_recursive(root: Node, mat: Material) -> void:
	if mat == null:
		return
	for node in root.find_children("*", "MeshInstance3D", true, false):
		var mi := node as MeshInstance3D
		if mi == null or mi.mesh == null:
			continue
		for s: int in mi.mesh.get_surface_count():
			mi.set_surface_override_material(s, mat)


func _compute_local_aabb(root: Node3D) -> AABB:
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
				var child_3d := child as Node3D
				stack.append([child_3d, xform * child_3d.transform])
	return result
