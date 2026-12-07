class_name MarkAbility
extends WeaponAbility
## Marca (Rifle FX-05, GDD §6.4): dispara un tiro que marca al enemigo alcanzado (daño recibido
## × `damage_taken_multiplier` durante `mark_seconds`). Si el marcado muere, la marca salta al
## enemigo vivo más cercano (EnemyEvents.enemy_died). Sin enemigo en la mira no se gasta.

const HIT_MASK: int = 6

static var _marker_mesh: PrismMesh

var _cfg: MarkAbilityData
## Enemigo marcado (sin tipar: se valida con is_instance_valid antes de usarlo).
var _marked: Variant = null
var _mark_left: float = 0.0
var _marker: MeshInstance3D
var _shot_query: PhysicsRayQueryParameters3D


func _ready() -> void:
	EnemyEvents.enemy_died.connect(_on_enemy_died)


func _exit_tree() -> void:
	if EnemyEvents.enemy_died.is_connected(_on_enemy_died):
		EnemyEvents.enemy_died.disconnect(_on_enemy_died)
	_clear_mark()
	if is_instance_valid(_marker):
		_marker.queue_free()
	_marker = null


func _setup() -> void:
	_cfg = data as MarkAbilityData
	if _cfg == null:
		push_error("MarkAbility necesita MarkAbilityData")


func _activate() -> bool:
	var camera := _get_camera()
	if _cfg == null or camera == null:
		return false
	if _shot_query == null:
		_shot_query = PhysicsRayQueryParameters3D.new()
		_shot_query.collision_mask = HIT_MASK
	var from: Vector3 = camera.global_position
	var to: Vector3 = from - camera.global_basis.z * _cfg.reach
	_shot_query.from = from
	_shot_query.to = to
	_shot_query.exclude = weapon._player_exclude()
	var hit: Dictionary = weapon.get_world_3d().direct_space_state.intersect_ray(_shot_query)
	var enemy: Enemy = null
	if not hit.is_empty():
		enemy = hit["collider"] as Enemy
	if enemy == null or enemy.is_dead():
		return false
	weapon.play_ability_motion()
	HitscanTracer.spawn(get_tree(), from - camera.global_basis.y * 0.2, hit["position"])
	_set_mark(enemy, _cfg.mark_seconds)
	_damage_enemy(enemy, _cfg.damage)
	_start_cooldown()
	return true


## La marca dura también con el arma guardada (tick_holstered).
func tick(delta: float) -> void:
	super.tick(delta)
	if _marked == null:
		return
	_mark_left -= delta
	if _mark_left <= 0.0 or not is_instance_valid(_marked):
		_clear_mark()
		return
	_update_marker()


func _on_enemy_died(_enemy_type: StringName, death_position: Vector3) -> void:
	if _marked == null:
		return
	if is_instance_valid(_marked) and not (_marked as Enemy).is_dead():
		return
	var time_left: float = _mark_left
	_clear_mark()
	for raw: Variant in _query_enemies(
		death_position + Vector3.UP * TARGET_HEIGHT, _cfg.jump_radius, Vector3.ZERO, 360.0, false
	):
		if is_instance_valid(raw) and not (raw as Enemy).is_dead():
			_set_mark(raw as Enemy, time_left)
			return


func _set_mark(enemy: Enemy, seconds: float) -> void:
	if _marked != null and is_instance_valid(_marked) and _marked != enemy:
		(_marked as Enemy).set_damage_taken_multiplier(1.0)
	_marked = enemy
	_mark_left = seconds
	enemy.set_damage_taken_multiplier(_cfg.damage_taken_multiplier)
	_ensure_marker()
	_update_marker()


func _clear_mark() -> void:
	if _marked != null and is_instance_valid(_marked):
		(_marked as Enemy).set_damage_taken_multiplier(1.0)
	_marked = null
	_mark_left = 0.0
	if is_instance_valid(_marker):
		_marker.visible = false


func _update_marker() -> void:
	if not is_instance_valid(_marker):
		return
	var enemy := _marked as Enemy
	_marker.visible = true
	_marker.global_position = enemy.global_position + Vector3.UP * _cfg.marker_height
	_marker.rotate_y(0.05)


## Rombo rojo sobre el enemigo marcado: se crea una vez y se reutiliza.
func _ensure_marker() -> void:
	if is_instance_valid(_marker):
		return
	var scene := get_tree().current_scene
	if scene == null:
		return
	if _marker_mesh == null:
		_marker_mesh = PrismMesh.new()
		_marker_mesh.size = Vector3(0.35, 0.45, 0.1)
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.no_depth_test = true
		mat.albedo_color = _cfg.marker_color
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_marker_mesh.material = mat
	_marker = MeshInstance3D.new()
	_marker.name = "AbilityMarker"
	_marker.mesh = _marker_mesh
	_marker.top_level = true
	_marker.rotation_degrees = Vector3(180.0, 0.0, 0.0)
	_marker.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	scene.add_child(_marker)


func prewarm(pos: Vector3) -> void:
	if _cfg == null:
		return
	_ensure_marker()
	if is_instance_valid(_marker):
		_marker.global_position = pos
		_marker.visible = true
		await get_tree().process_frame
		if is_instance_valid(_marker) and _marked == null:
			_marker.visible = false
