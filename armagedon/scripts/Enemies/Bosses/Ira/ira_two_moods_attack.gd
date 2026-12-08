class_name IraTwoMoodsAttack
extends BossAttack
## Dos humores (Ira y Pereza, GDD §7.3): alterna modo Ira (rápido, embiste en cadena) y modo
## Pereza (lento, con un aura que ralentiza al jugador).

static var _aura_mesh: CylinderMesh
static var _aura_materials: Dictionary = {}

var _is_wrath: bool = false
var _sloth_left: float = 0.0
var _charges_left: int = 0
var _phase_left: float = 0.0
var _charging: bool = false
var _charge_hit: bool = false
var _charge_dir: Vector3 = Vector3.FORWARD
var _aura: MeshInstance3D


func cancel() -> void:
	super.cancel()
	_charges_left = 0
	_charging = false


func on_boss_died() -> void:
	_sloth_left = 0.0
	_hide_aura()


func step_passive(delta: float, player: Node3D) -> void:
	if _sloth_left <= 0.0:
		_hide_aura()
		return
	_sloth_left -= delta
	if _sloth_left <= 0.0:
		_hide_aura()
		return
	_update_aura()
	var p := player as Player
	if p == null or not is_instance_valid(p):
		return
	var data := cfg as IraTwoMoodsData
	var aura_r: float = data.sloth_aura_radius if data != null else 7.5
	var slow: float = data.sloth_player_slow if data != null else 0.6
	var diff: Vector3 = p.global_position - enemy.global_position
	if Vector2(diff.x, diff.z).length() <= aura_r and absf(diff.y) < 2.0:
		p.slow_multiplier = minf(p.slow_multiplier, slow)
		p.slow_time_left = maxf(p.slow_time_left, 0.2)


func get_speed_multiplier() -> float:
	var data := cfg as IraTwoMoodsData
	if _sloth_left > 0.0:
		return data.sloth_speed_multiplier if data != null else 0.65
	if _is_wrath:
		return data.wrath_speed_multiplier if data != null else 1.35
	return 1.0


func _choose_target(player: Node3D) -> Vector3:
	_is_wrath = not _is_wrath
	_aim_charge(player)
	return enemy.global_position + _charge_dir * 10.0


func _telegraph() -> void:
	var tree: SceneTree = enemy.get_tree()
	if _is_wrath:
		(
			TelegraphMarker
			. spawn_line(
				tree,
				enemy.global_position,
				enemy.global_position + _charge_dir * 12.0,
				2.0,
				cfg.telegraph_seconds,
				cfg.marker_color,
			)
		)
	else:
		var data := cfg as IraTwoMoodsData
		var aura_r: float = data.sloth_aura_radius if data != null else 7.5
		TelegraphMarker.spawn_circle(
			tree, enemy.global_position, aura_r, cfg.telegraph_seconds, cfg.marker_color
		)


func _execute(_player: Node3D) -> void:
	var data := cfg as IraTwoMoodsData
	if _is_wrath:
		_sloth_left = 0.0
		_hide_aura()
		_charges_left = maxi(data.charge_count, 1) if data != null else 2
		_start_next_charge()
	else:
		_charges_left = 0
		_charging = false
		_sloth_left = data.sloth_duration if data != null else 5.0
		_show_aura()
		enemy.trigger_ability_attack_anim(0.45)


func _step_active(delta: float, player: Node3D) -> bool:
	if _charges_left <= 0 and not _charging:
		return false
	var data := cfg as IraTwoMoodsData
	_phase_left -= delta
	if _charging:
		var speed: float = data.charge_speed if data != null else 17.0
		var hit_r: float = data.charge_hit_radius if data != null else 2.0
		enemy.velocity.x = _charge_dir.x * speed
		enemy.velocity.z = _charge_dir.z * speed
		enemy.face_direction(_charge_dir)
		enemy.move_and_slide()
		if not _charge_hit and player != null and is_instance_valid(player):
			var diff: Vector3 = player.global_position - enemy.global_position
			diff.y = 0.0
			if diff.length() <= hit_r:
				_charge_hit = true
				_damage_player(player, cfg.damage)
		if _phase_left <= 0.0:
			_charging = false
			_charges_left -= 1
			if _charges_left <= 0:
				return false
			_phase_left = data.charge_pause if data != null else 0.35
			_aim_charge(player)
			(
				TelegraphMarker
				. spawn_line(
					enemy.get_tree(),
					enemy.global_position,
					enemy.global_position + _charge_dir * 12.0,
					2.0,
					_phase_left,
					cfg.marker_color,
				)
			)
		return true
	enemy.velocity.x = 0.0
	enemy.velocity.z = 0.0
	_face(player)
	if _phase_left <= 0.0:
		_aim_charge(player)
		_start_next_charge()
	return true


func _start_next_charge() -> void:
	var data := cfg as IraTwoMoodsData
	_charging = true
	_charge_hit = false
	_phase_left = data.charge_duration if data != null else 0.55
	enemy.trigger_ability_attack_anim(0.4)


func _aim_charge(player: Node3D) -> void:
	if player == null or not is_instance_valid(player):
		_charge_dir = Vector3.FORWARD
		return
	var diff: Vector3 = player.global_position - enemy.global_position
	diff.y = 0.0
	_charge_dir = diff.normalized() if diff.length_squared() > 0.0001 else Vector3.FORWARD


func _show_aura() -> void:
	var tree: SceneTree = enemy.get_tree()
	if tree == null or tree.current_scene == null:
		return
	if _aura_mesh == null:
		_aura_mesh = CylinderMesh.new()
		_aura_mesh.top_radius = 1.0
		_aura_mesh.bottom_radius = 1.0
		_aura_mesh.height = 0.05
		_aura_mesh.radial_segments = 24
	if _aura == null or not is_instance_valid(_aura):
		_aura = MeshInstance3D.new()
		_aura.top_level = true
		_aura.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_aura.mesh = _aura_mesh
		tree.current_scene.add_child(_aura)
	var data := cfg as IraTwoMoodsData
	var aura_r: float = data.sloth_aura_radius if data != null else 7.5
	var color: Color = data.sloth_aura_color if data != null else Color(0.45, 0.55, 0.3, 0.35)
	_aura.material_override = _get_aura_material(color)
	_aura.scale = Vector3(aura_r, 1.0, aura_r)
	_aura.visible = true
	_update_aura()


func _update_aura() -> void:
	if _aura != null and is_instance_valid(_aura):
		_aura.global_position = enemy.global_position + Vector3.UP * 0.07


func _hide_aura() -> void:
	if _aura != null and is_instance_valid(_aura):
		_aura.visible = false


static func _get_aura_material(color: Color) -> StandardMaterial3D:
	var key: String = color.to_html()
	if not _aura_materials.has(key):
		var mat := StandardMaterial3D.new()
		mat.albedo_color = color
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_aura_materials[key] = mat
	return _aura_materials[key]
