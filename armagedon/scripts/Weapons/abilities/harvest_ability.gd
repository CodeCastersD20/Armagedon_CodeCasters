class_name HarvestAbility
extends WeaponAbility
## Cosecha (Guadaña del Segador, GDD §6.4): lanza una copia del modelo del arma que gira en vuelo,
## atraviesa enemigos (un golpe por enemigo en la ida y otro en la vuelta) y vuelve a la mano.
## Mientras vuela, el arma de la mano se oculta y no ataca. Cada baja en vuelo resta
## `kill_cooldown_reduction` al enfriamiento (que empieza al lanzarla).

enum Phase { NONE, OUT, BACK }

var _cfg: HarvestAbilityData
var _phase: Phase = Phase.NONE
var _projectile: Node3D
var _spinner: Node3D
var _dir: Vector3 = Vector3.FORWARD
var _traveled: float = 0.0
var _flight_time: float = 0.0
var _hit_this_leg: Dictionary = {}
var _wall_query: PhysicsRayQueryParameters3D


func _setup() -> void:
	_cfg = data as HarvestAbilityData
	if _cfg == null:
		push_error("HarvestAbility necesita HarvestAbilityData")
	set_physics_process(false)


func _exit_tree() -> void:
	if is_instance_valid(_projectile):
		_projectile.queue_free()
	_projectile = null


func _activate() -> bool:
	var camera := _get_camera()
	if _cfg == null or camera == null or not _ensure_projectile():
		return false
	_dir = -camera.global_basis.z
	_projectile.global_position = camera.global_position + _dir * 0.8
	_projectile.visible = true
	_traveled = 0.0
	_flight_time = 0.0
	_hit_this_leg.clear()
	_phase = Phase.OUT
	_active = true
	_set_hand_visible(false)
	weapon.play_ability_motion()
	set_physics_process(true)
	_start_cooldown()
	return true


func _physics_process(delta: float) -> void:
	var camera := _get_camera()
	if _phase == Phase.NONE or camera == null or not is_instance_valid(_projectile):
		_catch()
		return
	weapon.lock_attack(0.1)
	_flight_time += delta
	_spinner.rotate_y(TAU * _cfg.spin_turns_per_second * delta)
	if _flight_time >= _cfg.max_flight_seconds:
		_catch()
		return
	var pos: Vector3 = _projectile.global_position
	if _phase == Phase.OUT:
		var step: Vector3 = _dir * _cfg.speed * delta
		if _hits_wall(pos, pos + step) or _traveled >= _cfg.reach:
			_turn_back()
		else:
			_projectile.global_position = pos + step
			_traveled += step.length()
	else:
		var hand: Vector3 = camera.global_position - camera.global_basis.y * 0.3
		var to_hand: Vector3 = hand - pos
		var dist: float = to_hand.length()
		var move: float = _cfg.return_speed * delta
		if dist <= maxf(move, 0.8):
			_catch()
			return
		_projectile.global_position = pos + to_hand / dist * move
	_hit_enemies()


func _turn_back() -> void:
	_phase = Phase.BACK
	_hit_this_leg.clear()


func _hit_enemies() -> void:
	for raw: Variant in _query_enemies(_projectile.global_position, _cfg.hit_radius, Vector3.ZERO):
		if not is_instance_valid(raw) or _hit_this_leg.has(raw):
			continue
		_hit_this_leg[raw] = true
		if _damage_enemy(raw as Enemy, _cfg.damage):
			reduce_cooldown(_cfg.kill_cooldown_reduction)


func _hits_wall(from: Vector3, to: Vector3) -> bool:
	if _wall_query == null:
		_wall_query = PhysicsRayQueryParameters3D.new()
		_wall_query.collision_mask = WORLD_MASK
	_wall_query.from = from
	_wall_query.to = to
	return not weapon.get_world_3d().direct_space_state.intersect_ray(_wall_query).is_empty()


## La guadaña vuelve a la mano (o se corta el vuelo al guardar el arma).
func _catch() -> void:
	_phase = Phase.NONE
	set_physics_process(false)
	if is_instance_valid(_projectile):
		_projectile.visible = false
	_set_hand_visible(true)
	if _active:
		_active = false
		_emit_state()


func cancel() -> void:
	_catch()
	super.cancel()


func _set_hand_visible(shown: bool) -> void:
	var model := weapon.get_model_node()
	if model != null:
		model.visible = shown


## Crea la guadaña voladora una vez (copia del modelo del arma) y la reutiliza.
func _ensure_projectile() -> bool:
	if is_instance_valid(_projectile):
		return true
	var scene := get_tree().current_scene
	var model := weapon.get_model_node()
	if scene == null or model == null:
		return false
	_projectile = Node3D.new()
	_projectile.name = "HarvestProjectile"
	_projectile.top_level = true
	_spinner = Node3D.new()
	_projectile.add_child(_spinner)
	var copy := model.duplicate() as Node3D
	copy.visible = true
	copy.transform = Transform3D(
		Basis.from_euler(_deg_vec(_cfg.model_rotation_degrees)).scaled(
			model.transform.basis.get_scale() * _cfg.model_scale
		),
		Vector3.ZERO
	)
	_spinner.add_child(copy)
	scene.add_child(_projectile)
	_projectile.visible = false
	return true


static func _deg_vec(v: Vector3) -> Vector3:
	return Vector3(deg_to_rad(v.x), deg_to_rad(v.y), deg_to_rad(v.z))
