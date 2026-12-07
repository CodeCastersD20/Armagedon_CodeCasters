class_name BunkerZone
extends Node3D
## Zona del jefe secreto (GDD §7.4), de bolsillo, lejos de la arena. Tres tramos separados en X:
## bosque cerrado con un solo sendero que acaba en la fachada del búnker; pasillo de cuadros
## sucio con fluorescentes rotos y zonas a oscuras; y la arena cuadrada a oscuras con el jefe
## iluminado en una esquina. La lleva SecretBunkerTransition: `play()` termina cuando el jugador
## vence al jefe y toca el rayo de salida.

const FOREST_LENGTH: float = 44.0
const PATH_HALF_WIDTH: float = 2.4
const TREE_COUNT: int = 140
const TREE_SEED: int = 9
const CORRIDOR_ORIGIN: Vector3 = Vector3(100.0, 0.0, 0.0)
const CORRIDOR_LENGTH: float = 34.0
const CORRIDOR_WIDTH: float = 3.0
const CORRIDOR_HEIGHT: float = 3.0
const LAMP_SPACING: float = 5.5
## Lámparas apagadas (índices) para dejar tramos casi a oscuras.
const DEAD_LAMPS: Array[int] = [2, 3, 5]
const ARENA_ORIGIN: Vector3 = Vector3(200.0, 0.0, 0.0)
const ARENA_HALF: float = 12.0
const ARENA_HEIGHT: float = 6.0
const BOSS_CORNER: Vector3 = Vector3(8.5, 0.0, -8.5)
const DOOR_REACH: float = 2.6
const WALL_THICKNESS: float = 0.6
const WORLD_LAYER: int = 2
const CHECKER_SHADER: Shader = preload("res://assets/shaders/dirty_checker.gdshader")
const HORROR_SCENE: PackedScene = preload("res://scenes/PostProcess/AnalogHorror.tscn")
const FADE_COLOR: Color = Color(0.0, 0.0, 0.0)

var ctx: CircleTransitionContext
var cfg: SecretBunkerData
var cancelled: bool = false
var _boss: Enemy
var _horror: CanvasLayer
var _horror_mat: ShaderMaterial
var _env: Environment
var _prev_env: Environment
var _lamps: Array[OmniLight3D] = []
var _flicker_time: float = 0.0
var _spot: SpotLight3D
var _prompt: Label3D
var _mats: Dictionary = {}
var _box_mesh: BoxMesh


func setup(context: CircleTransitionContext, data: SecretBunkerData) -> void:
	ctx = context
	cfg = data


func _ready() -> void:
	set_process(false)
	_box_mesh = BoxMesh.new()
	_build_materials()
	_build_forest()
	_build_corridor()
	_build_arena()
	_prompt = Label3D.new()
	_prompt.text = LocalizationManager.t("secret.door_prompt", "[F] Abrir la puerta")
	_prompt.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_prompt.no_depth_test = true
	_prompt.font_size = 40
	_prompt.outline_size = 10
	_prompt.pixel_size = 0.006
	_prompt.visible = false
	add_child(_prompt)


func _exit_tree() -> void:
	_restore_view()
	_clear_boss()


## El recorrido entero. Devuelve false si se canceló.
func play() -> bool:
	if not await _walk_forest():
		return false
	if not await _walk_corridor():
		return false
	if not await _fight():
		return false
	return await _exit_ray()


func cancel() -> void:
	cancelled = true
	_restore_view()
	_clear_boss()


func alive() -> bool:
	return not cancelled and is_inside_tree()


func _process(delta: float) -> void:
	_flicker_time += delta
	for i in _lamps.size():
		var lamp: OmniLight3D = _lamps[i]
		var base: float = lamp.get_meta("base_energy", 1.0)
		if i % 2 == 0 and randf() < 0.06:
			lamp.light_energy = base * randf_range(0.0, 0.3)
		else:
			lamp.light_energy = base * (0.9 + 0.1 * sin(_flicker_time * 40.0 + float(i)))


# --- Tramos ---------------------------------------------------------------------------------


func _walk_forest() -> bool:
	_apply_view(Color(0.05, 0.06, 0.05), 0.045)
	ctx.teleport_player(global_position + Vector3(0.0, 0.3, -1.0), 0.0)
	await ctx.fade(FADE_COLOR, 0.0, 1.4)
	if not alive():
		return false
	var door: Vector3 = global_position + Vector3(0.0, 0.0, -FOREST_LENGTH + 1.5)
	if not await _wait_interact(door):
		return false
	await ctx.fade(FADE_COLOR, 1.0, 0.8)
	return alive()


func _walk_corridor() -> bool:
	_apply_view(Color(0.0, 0.0, 0.0), 0.05)
	set_process(true)
	ctx.teleport_player(global_position + CORRIDOR_ORIGIN + Vector3(0.0, 0.3, -1.0), 0.0)
	await ctx.fade(FADE_COLOR, 0.0, 1.2)
	if not alive():
		return false
	var door: Vector3 = (
		global_position + CORRIDOR_ORIGIN + Vector3(0.0, 0.0, -CORRIDOR_LENGTH + 1.2)
	)
	if not await _wait_interact(door):
		return false
	await ctx.fade(FADE_COLOR, 1.0, 0.6)
	set_process(false)
	return alive()


## Arena a oscuras: se enciende la luz sobre el jefe, grita y empieza la pelea.
func _fight() -> bool:
	_apply_view(Color(0.0, 0.0, 0.0), 0.02)
	var arena: Vector3 = global_position + ARENA_ORIGIN
	ctx.teleport_player(arena + Vector3(0.0, 0.3, ARENA_HALF - 2.0), 0.0)
	_spawn_boss(arena + BOSS_CORNER)
	if not await _wait(0.6):
		return false
	# TODO(GDD): SFX del interruptor de la luz [PENDIENTE] (§14).
	_spot.visible = true
	await ctx.fade(FADE_COLOR, 0.0, 0.25)
	while alive() and is_instance_valid(_boss) and not _boss.is_dead():
		await get_tree().process_frame
	return alive()


func _exit_ray() -> bool:
	var spot: Vector3 = global_position + ARENA_ORIGIN + BOSS_CORNER * 0.5
	if is_instance_valid(_boss):
		spot = _boss.global_position
	_boss = null
	CurrencyManager.add_shards(cfg.reward_shards)
	DebugLogger.write("TRANSITION", "jefe secreto vencido +%d Esquirlas" % cfg.reward_shards)
	var seal := CircleSeal.new()
	add_child(seal)
	seal.global_position = Vector3(spot.x, global_position.y, spot.z)
	var waited: float = 0.0
	while alive() and waited < cfg.max_wait_seconds:
		var near: bool = _flat_distance(seal.global_position) <= cfg.interact_distance
		seal.set_prompt_visible(near)
		if near and Input.is_action_just_pressed("interact"):
			break
		await get_tree().process_frame
		waited += get_process_delta_time()
	if not alive():
		return false
	await seal.break_open()
	return alive()


# --- Ayudas ---------------------------------------------------------------------------------


func _wait(seconds: float) -> bool:
	await get_tree().create_timer(seconds).timeout
	return alive()


## Espera a que el jugador llegue a `point` y pulse interact (o sigue solo tras el máximo).
func _wait_interact(point: Vector3) -> bool:
	_prompt.global_position = point + Vector3.UP * 2.0
	var waited: float = 0.0
	while alive() and waited < cfg.max_wait_seconds:
		var near: bool = _flat_distance(point) <= DOOR_REACH
		_prompt.visible = near
		if near and Input.is_action_just_pressed("interact"):
			break
		await get_tree().process_frame
		waited += get_process_delta_time()
	_prompt.visible = false
	return alive()


func _flat_distance(point: Vector3) -> float:
	var diff: Vector3 = point - ctx.player.global_position
	diff.y = 0.0
	return diff.length()


func _spawn_boss(pos: Vector3) -> void:
	var spawner := get_tree().get_first_node_in_group("boss_spawner") as BossSpawner
	if spawner == null or cfg.boss_scene == null:
		push_error("BunkerZone: sin BossSpawner o sin boss_scene en secret_bunker.tres")
		return
	_boss = spawner.spawn_secret_boss(cfg.boss_scene, cfg.boss_profile, pos, ctx.boss_round)
	if _boss == null:
		return
	var intro := SecretBossIntro.new()
	intro.seconds = cfg.intro_seconds
	intro.animation = cfg.intro_animation
	_boss.attach_ability(intro)
	var to_player: Vector3 = ctx.player.global_position - pos
	_boss.face_direction(Vector3(to_player.x, 0.0, to_player.z))


func _clear_boss() -> void:
	var spawner := get_tree().get_first_node_in_group("boss_spawner") as BossSpawner
	if spawner != null:
		spawner.clear_secret_boss()
	_boss = null


## Cámara: fondo, niebla y luz ambiente de la zona, más el filtro de terror analógico.
func _apply_view(fog_color: Color, fog_density: float) -> void:
	if ctx.camera == null:
		return
	if _env == null:
		_prev_env = ctx.camera.environment
		_env = Environment.new()
		_env.background_mode = Environment.BG_COLOR
		_env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		_env.fog_enabled = true
		ctx.camera.environment = _env
	_env.background_color = fog_color
	_env.ambient_light_color = fog_color.lightened(0.15)
	_env.ambient_light_energy = 1.4
	_env.fog_light_color = fog_color
	_env.fog_density = fog_density
	if _horror == null:
		_horror = HORROR_SCENE.instantiate() as CanvasLayer
		add_child(_horror)
		var rect := _horror.get_node_or_null("Screen") as ColorRect
		_horror_mat = rect.material as ShaderMaterial if rect != null else null


func _restore_view() -> void:
	if ctx != null and ctx.camera != null and is_instance_valid(ctx.camera) and _env != null:
		if ctx.camera.environment == _env:
			ctx.camera.environment = _prev_env
	_env = null
	if is_instance_valid(_horror):
		_horror.queue_free()
	_horror = null


# --- Construcción ---------------------------------------------------------------------------


func _build_materials() -> void:
	_mats["ground"] = _flat_mat(Color(0.09, 0.1, 0.06))
	_mats["path"] = _flat_mat(Color(0.16, 0.12, 0.08))
	_mats["bark"] = _flat_mat(Color(0.1, 0.07, 0.05))
	_mats["leaves"] = _flat_mat(Color(0.05, 0.09, 0.05))
	_mats["concrete"] = _flat_mat(Color(0.36, 0.36, 0.33))
	_mats["moss"] = _flat_mat(Color(0.12, 0.17, 0.08))
	_mats["metal"] = _flat_mat(Color(0.3, 0.31, 0.32))
	_mats["dark_metal"] = _flat_mat(Color(0.12, 0.12, 0.13))
	_mats["wall"] = _flat_mat(Color(0.28, 0.29, 0.25))
	_mats["ceiling"] = _flat_mat(Color(0.08, 0.08, 0.08))
	_mats["tube"] = CircleTransition.make_unshaded(Color(0.85, 0.95, 0.9))
	var checker := ShaderMaterial.new()
	checker.shader = CHECKER_SHADER
	_mats["checker"] = checker


func _flat_mat(color: Color) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 1.0
	return mat


## Caja visible (y sólida si `solid`) en coordenadas locales de la zona.
func _box(size: Vector3, pos: Vector3, mat_key: String, solid: bool = true) -> MeshInstance3D:
	var mesh := MeshInstance3D.new()
	mesh.mesh = _box_mesh
	mesh.scale = size
	mesh.position = pos
	mesh.material_override = _mats[mat_key]
	add_child(mesh)
	if solid:
		_wall(size, pos)
	return mesh


## Colisión invisible (capa World).
func _wall(size: Vector3, pos: Vector3) -> void:
	var body := StaticBody3D.new()
	body.collision_layer = WORLD_LAYER
	body.collision_mask = 0
	body.position = pos
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	body.add_child(shape)
	add_child(body)


func _build_forest() -> void:
	var half_len: float = FOREST_LENGTH * 0.5
	_box(Vector3(40.0, 1.0, FOREST_LENGTH + 8.0), Vector3(0.0, -0.5, -half_len), "ground")
	_box(
		Vector3(PATH_HALF_WIDTH * 1.6, 0.04, FOREST_LENGTH),
		Vector3(0.0, 0.02, -half_len),
		"path",
		false
	)
	# Paredes invisibles: solo el sendero.
	var wall_x: float = PATH_HALF_WIDTH + WALL_THICKNESS * 0.5
	for side: float in [-1.0, 1.0]:
		_wall(
			Vector3(WALL_THICKNESS, 6.0, FOREST_LENGTH + 4.0),
			Vector3(side * wall_x, 3.0, -half_len)
		)
	_wall(Vector3(PATH_HALF_WIDTH * 2.0, 6.0, WALL_THICKNESS), Vector3(0.0, 3.0, 1.5))
	_build_trees()
	_build_facade()


func _build_trees() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = TREE_SEED
	var trunk := CylinderMesh.new()
	trunk.top_radius = 0.18
	trunk.bottom_radius = 0.3
	trunk.height = 1.0
	trunk.radial_segments = 6
	trunk.rings = 1
	trunk.material = _mats["bark"]
	var crown := CylinderMesh.new()
	crown.top_radius = 0.0
	crown.bottom_radius = 1.0
	crown.height = 1.0
	crown.radial_segments = 6
	crown.rings = 1
	crown.material = _mats["leaves"]
	var trunks := MultiMesh.new()
	trunks.transform_format = MultiMesh.TRANSFORM_3D
	trunks.mesh = trunk
	trunks.instance_count = TREE_COUNT
	var crowns := MultiMesh.new()
	crowns.transform_format = MultiMesh.TRANSFORM_3D
	crowns.mesh = crown
	crowns.instance_count = TREE_COUNT
	for i in TREE_COUNT:
		var side: float = -1.0 if i % 2 == 0 else 1.0
		var x: float = side * rng.randf_range(PATH_HALF_WIDTH + 0.8, 16.0)
		var z: float = rng.randf_range(-FOREST_LENGTH + 3.0, 3.0)
		var height: float = rng.randf_range(5.0, 9.0)
		var yaw := Basis(Vector3.UP, rng.randf_range(0.0, TAU))
		trunks.set_instance_transform(
			i, Transform3D(yaw.scaled(Vector3(1.0, height, 1.0)), Vector3(x, height * 0.5, z))
		)
		var crown_w: float = rng.randf_range(1.4, 2.4)
		var crown_h: float = height * 0.75
		crowns.set_instance_transform(
			i,
			Transform3D(
				yaw.scaled(Vector3(crown_w, crown_h, crown_w)),
				Vector3(x, height * 0.55 + crown_h * 0.5, z)
			)
		)
	for mm: MultiMesh in [trunks, crowns]:
		var inst := MultiMeshInstance3D.new()
		inst.multimesh = mm
		add_child(inst)


## Fachada de hormigón con musgo, puerta blindada con bisagras de pistón, rejilla y letrero.
func _build_facade() -> void:
	var z: float = -FOREST_LENGTH
	_box(Vector3(16.0, 7.0, 2.0), Vector3(0.0, 3.5, z - 1.0), "concrete")
	_box(Vector3(16.4, 0.6, 2.4), Vector3(0.0, 7.1, z - 1.0), "moss", false)
	_box(Vector3(3.2, 3.6, 0.3), Vector3(0.0, 1.8, z + 0.1), "dark_metal", false)
	var door := _box(Vector3(2.4, 3.0, 0.25), Vector3(0.0, 1.5, z + 0.3), "metal", false)
	door.name = "BunkerDoor"
	for y: float in [0.7, 2.3]:
		var hinge := _box(
			Vector3(0.18, 0.5, 0.18), Vector3(-1.35, y, z + 0.45), "dark_metal", false
		)
		hinge.name = "Hinge"
	var vent := MeshInstance3D.new()
	var vent_mesh := CylinderMesh.new()
	vent_mesh.top_radius = 0.55
	vent_mesh.bottom_radius = 0.55
	vent_mesh.height = 0.12
	vent_mesh.radial_segments = 12
	vent.mesh = vent_mesh
	vent.material_override = _mats["dark_metal"]
	vent.rotation = Vector3(PI * 0.5, 0.0, 0.0)
	vent.position = Vector3(3.2, 2.6, z + 0.05)
	add_child(vent)
	_add_sign(Vector3(0.0, 4.4, z + 0.05), cfg.facade_sign_text if cfg else "", cfg != null)
	var lamp := OmniLight3D.new()
	lamp.light_color = Color(0.9, 0.85, 0.7)
	lamp.light_energy = 0.8
	lamp.omni_range = 7.0
	lamp.position = Vector3(0.0, 4.0, z + 2.0)
	add_child(lamp)


func _add_sign(pos: Vector3, text: String, use_texture: bool) -> void:
	if use_texture and cfg.facade_sign_texture != null:
		var sprite := Sprite3D.new()
		sprite.texture = cfg.facade_sign_texture
		sprite.pixel_size = 3.0 / maxf(float(cfg.facade_sign_texture.get_width()), 1.0)
		sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		sprite.position = pos
		add_child(sprite)
		return
	var label := Label3D.new()
	label.text = text
	label.font_size = 64
	label.pixel_size = 0.012
	label.modulate = Color(0.85, 0.85, 0.8)
	label.outline_size = 0
	label.position = pos
	add_child(label)


func _build_corridor() -> void:
	var o: Vector3 = CORRIDOR_ORIGIN
	var half_len: float = CORRIDOR_LENGTH * 0.5
	var center: Vector3 = o + Vector3(0.0, 0.0, -half_len + 1.0)
	_box(
		Vector3(CORRIDOR_WIDTH, 1.0, CORRIDOR_LENGTH + 2.0), center + Vector3.DOWN * 0.5, "checker"
	)
	_box(
		Vector3(CORRIDOR_WIDTH, 0.4, CORRIDOR_LENGTH + 2.0),
		center + Vector3.UP * (CORRIDOR_HEIGHT + 0.2),
		"ceiling"
	)
	for side: float in [-1.0, 1.0]:
		_box(
			Vector3(WALL_THICKNESS, CORRIDOR_HEIGHT, CORRIDOR_LENGTH + 2.0),
			(
				center
				+ Vector3(
					side * (CORRIDOR_WIDTH + WALL_THICKNESS) * 0.5, CORRIDOR_HEIGHT * 0.5, 0.0
				)
			),
			"wall"
		)
	# Puerta cerrada a la espalda y la del final, con su nombre.
	_box(Vector3(CORRIDOR_WIDTH, CORRIDOR_HEIGHT, 0.3), o + Vector3(0.0, 1.5, 1.2), "metal")
	var end_z: float = -CORRIDOR_LENGTH + 0.2
	_box(Vector3(CORRIDOR_WIDTH, CORRIDOR_HEIGHT, 0.3), o + Vector3(0.0, 1.5, end_z), "wall")
	_box(Vector3(1.3, 2.4, 0.12), o + Vector3(0.0, 1.2, end_z + 0.2), "metal", false)
	var label := Label3D.new()
	label.text = cfg.door_label_text if cfg != null else ""
	label.font_size = 48
	label.pixel_size = 0.01
	label.modulate = Color(0.1, 0.1, 0.1)
	label.outline_size = 0
	label.position = o + Vector3(0.0, 1.9, end_z + 0.28)
	add_child(label)
	var lamp_count: int = floori(CORRIDOR_LENGTH / LAMP_SPACING)
	for i in lamp_count:
		var z: float = -1.5 - float(i) * LAMP_SPACING
		_box(Vector3(0.12, 0.06, 1.2), o + Vector3(0.0, CORRIDOR_HEIGHT - 0.05, z), "tube", false)
		if DEAD_LAMPS.has(i):
			continue
		var lamp := OmniLight3D.new()
		lamp.light_color = Color(0.8, 0.95, 0.85)
		lamp.omni_range = 4.2
		lamp.light_energy = 1.1
		lamp.set_meta("base_energy", 1.1)
		lamp.position = o + Vector3(0.0, CORRIDOR_HEIGHT - 0.4, z)
		add_child(lamp)
		_lamps.append(lamp)


func _build_arena() -> void:
	var o: Vector3 = ARENA_ORIGIN
	var size: float = ARENA_HALF * 2.0
	_box(Vector3(size, 1.0, size), o + Vector3.DOWN * 0.5, "checker")
	_box(Vector3(size, 0.4, size), o + Vector3.UP * (ARENA_HEIGHT + 0.2), "ceiling")
	var edge: float = ARENA_HALF + WALL_THICKNESS * 0.5
	var mid_y: float = ARENA_HEIGHT * 0.5
	_box(Vector3(size, ARENA_HEIGHT, WALL_THICKNESS), o + Vector3(0.0, mid_y, -edge), "wall")
	_box(Vector3(size, ARENA_HEIGHT, WALL_THICKNESS), o + Vector3(0.0, mid_y, edge), "wall")
	_box(Vector3(WALL_THICKNESS, ARENA_HEIGHT, size), o + Vector3(-edge, mid_y, 0.0), "wall")
	_box(Vector3(WALL_THICKNESS, ARENA_HEIGHT, size), o + Vector3(edge, mid_y, 0.0), "wall")
	_spot = SpotLight3D.new()
	_spot.light_color = Color(1.0, 0.95, 0.85)
	_spot.light_energy = 6.0
	_spot.spot_range = ARENA_HEIGHT + 3.0
	_spot.spot_angle = 28.0
	_spot.position = o + BOSS_CORNER + Vector3.UP * (ARENA_HEIGHT - 0.3)
	_spot.rotation = Vector3(-PI * 0.5, 0.0, 0.0)
	_spot.visible = false
	add_child(_spot)
