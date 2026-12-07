class_name LimboBetweenWorldsAttack
extends BossAttack
## Entre mundos (Limbo, GDD §7.3): se desvanece y reaparece a la espalda del jugador con un tajo;
## un suspiro (warning_sfx) y un destello avisan de dónde sale.

const ARENA_RADIUS: float = 23.0
const CENTER_HOLE_RADIUS: float = 6.0
const FLASH_HEIGHT: float = 1.3

static var _flash_pool: Array = []
static var _flash_mesh: SphereMesh
static var _flash_materials: Dictionary = {}


func cancel() -> void:
	super.cancel()
	if enemy != null and is_instance_valid(enemy):
		enemy.visible = true


func _choose_target(player: Node3D) -> Vector3:
	if player == null or not is_instance_valid(player):
		return enemy.global_position
	var data := cfg as LimboBetweenWorldsData
	var dist: float = data.behind_distance if data != null else 2.8
	var behind: Vector3 = player.global_basis.z
	behind.y = 0.0
	if behind.length_squared() < 0.0001:
		behind = Vector3.BACK
	behind = behind.normalized()
	var candidates: Array[Vector3] = [
		behind,
		behind.rotated(Vector3.UP, PI * 0.5),
		behind.rotated(Vector3.UP, -PI * 0.5),
		-behind,
	]
	for dir: Vector3 in candidates:
		var pos: Vector3 = player.global_position + dir * dist
		pos.y = enemy.global_position.y
		if _is_valid_arena_pos(pos):
			return pos
	var clamped := Vector2(player.global_position.x, player.global_position.z)
	var len_sq: float = clamped.length_squared()
	if len_sq > 0.0001:
		var r: float = clampf(sqrt(len_sq), CENTER_HOLE_RADIUS + 1.0, ARENA_RADIUS - 1.0)
		clamped = clamped.normalized() * r
	return Vector3(clamped.x, enemy.global_position.y, clamped.y)


func _telegraph() -> void:
	enemy.visible = false
	var tree: SceneTree = enemy.get_tree()
	TelegraphMarker.spawn_circle(tree, _target, cfg.radius, cfg.telegraph_seconds, cfg.marker_color)
	var data := cfg as LimboBetweenWorldsData
	var flash_color: Color = data.flash_color if data != null else Color(0.55, 0.85, 1.0, 0.85)
	_spawn_flash(tree, _target + Vector3.UP * FLASH_HEIGHT, cfg.telegraph_seconds, flash_color)


func _execute(player: Node3D) -> void:
	enemy.visible = true
	enemy.global_position = _target
	enemy.velocity = Vector3.ZERO
	_face(player)
	enemy.trigger_ability_attack_anim(0.5)
	if player == null or not is_instance_valid(player):
		return
	var diff: Vector3 = player.global_position - _target
	diff.y = 0.0
	if diff.length() <= cfg.radius:
		_damage_player(player, cfg.damage)


static func _is_valid_arena_pos(pos: Vector3) -> bool:
	var flat := Vector2(pos.x, pos.z)
	var dist: float = flat.length()
	return dist <= ARENA_RADIUS and dist >= CENTER_HOLE_RADIUS


static func _spawn_flash(tree: SceneTree, pos: Vector3, seconds: float, color: Color) -> void:
	if tree == null or tree.current_scene == null:
		return
	if _flash_mesh == null:
		_flash_mesh = SphereMesh.new()
		_flash_mesh.radius = 0.45
		_flash_mesh.height = 0.9
		_flash_mesh.radial_segments = 8
		_flash_mesh.rings = 4
	var node: MeshInstance3D = null
	while not _flash_pool.is_empty() and node == null:
		var raw: Variant = _flash_pool.pop_back()
		if is_instance_valid(raw):
			var candidate := raw as MeshInstance3D
			if candidate != null and candidate.is_inside_tree():
				node = candidate
	if node == null:
		node = MeshInstance3D.new()
		node.top_level = true
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.mesh = _flash_mesh
		tree.current_scene.add_child(node)
	node.material_override = _get_flash_material(color)
	node.global_position = pos
	node.scale = Vector3.ONE * 0.25
	node.visible = true
	var tween := node.create_tween()
	tween.tween_property(node, "scale", Vector3.ONE * 1.4, maxf(seconds, 0.05))
	tween.tween_callback(_release_flash.bind(node))


static func _release_flash(raw: Variant) -> void:
	if not is_instance_valid(raw):
		return
	var node := raw as MeshInstance3D
	if node != null and not _flash_pool.has(node):
		node.visible = false
		_flash_pool.append(node)


static func _get_flash_material(color: Color) -> StandardMaterial3D:
	var key: String = color.to_html()
	if not _flash_materials.has(key):
		var mat := StandardMaterial3D.new()
		mat.albedo_color = color
		mat.emission_enabled = true
		mat.emission = color
		mat.emission_energy_multiplier = 2.4
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_flash_materials[key] = mat
	return _flash_materials[key]
