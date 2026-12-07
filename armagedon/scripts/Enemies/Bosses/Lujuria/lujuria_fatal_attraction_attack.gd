class_name LujuriaFatalAttractionAttack
extends BossAttack
## Atracción fatal (Lujuria, GDD §7.3): jala al jugador hacia el jefe y remata con un golpe;
## se corta si el jugador usa dash.

const BEAM_HEIGHT: float = 1.2
const MIN_PULL_DISTANCE: float = 1.4

static var _beam_mesh: BoxMesh
static var _beam_materials: Dictionary = {}

var _pull_left: float = 0.0
var _beam: MeshInstance3D


func cancel() -> void:
	super.cancel()
	_hide_beam()


func _choose_target(player: Node3D) -> Vector3:
	return player.global_position if player != null else enemy.global_position


func _telegraph() -> void:
	var tree: SceneTree = enemy.get_tree()
	TelegraphMarker.spawn_circle(
		tree, enemy.global_position, cfg.radius, cfg.telegraph_seconds, cfg.marker_color
	)
	TelegraphMarker.spawn_line(
		tree, enemy.global_position, _target, 0.8, cfg.telegraph_seconds, cfg.marker_color
	)


func _execute(player: Node3D) -> void:
	var data := cfg as LujuriaFatalAttractionData
	_pull_left = data.pull_duration if data != null else 1.6
	_show_beam(player)


func _step_active(delta: float, player: Node3D) -> bool:
	enemy.velocity.x = 0.0
	enemy.velocity.z = 0.0
	_face(player)
	if player == null or not is_instance_valid(player):
		_hide_beam()
		return false
	if player.has_method("is_dashing") and player.call("is_dashing"):
		_hide_beam()
		return false
	_pull_left -= delta
	var to_boss: Vector3 = enemy.global_position - player.global_position
	to_boss.y = 0.0
	var dist: float = to_boss.length()
	var p := player as Player
	if dist > MIN_PULL_DISTANCE and p != null:
		var data := cfg as LujuriaFatalAttractionData
		var pull_speed: float = data.pull_speed if data != null else 9.5
		p.external_push += (to_boss / dist) * pull_speed
	_update_beam(player)
	if _pull_left <= 0.0:
		_hide_beam()
		enemy.trigger_ability_attack_anim(0.5)
		if dist <= cfg.radius:
			_damage_player(player, cfg.damage)
		return false
	return true


func _show_beam(player: Node3D) -> void:
	var tree: SceneTree = enemy.get_tree()
	if tree == null or tree.current_scene == null:
		return
	if _beam_mesh == null:
		_beam_mesh = BoxMesh.new()
		_beam_mesh.size = Vector3(0.16, 0.16, 1.0)
	if _beam == null or not is_instance_valid(_beam):
		_beam = MeshInstance3D.new()
		_beam.top_level = true
		_beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_beam.mesh = _beam_mesh
		tree.current_scene.add_child(_beam)
	var data := cfg as LujuriaFatalAttractionData
	var color: Color = data.beam_color if data != null else Color(1.0, 0.25, 0.65, 0.75)
	_beam.material_override = _get_beam_material(color)
	_beam.visible = true
	_update_beam(player)


func _update_beam(player: Node3D) -> void:
	if _beam == null or not is_instance_valid(_beam) or player == null:
		return
	var from: Vector3 = enemy.global_position + Vector3.UP * BEAM_HEIGHT
	var to: Vector3 = player.global_position + Vector3.UP * BEAM_HEIGHT
	var delta_vec: Vector3 = to - from
	var length: float = delta_vec.length()
	if length < 0.05:
		_beam.visible = false
		return
	_beam.visible = true
	var basis := Basis.looking_at(delta_vec / length, Vector3.UP)
	_beam.global_transform = Transform3D(
		basis.scaled_local(Vector3(1.0, 1.0, length)), (from + to) * 0.5
	)


func _hide_beam() -> void:
	if _beam != null and is_instance_valid(_beam):
		_beam.visible = false


static func _get_beam_material(color: Color) -> StandardMaterial3D:
	var key: String = color.to_html()
	if not _beam_materials.has(key):
		var mat := StandardMaterial3D.new()
		mat.albedo_color = color
		mat.emission_enabled = true
		mat.emission = color
		mat.emission_energy_multiplier = 2.0
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_beam_materials[key] = mat
	return _beam_materials[key]
