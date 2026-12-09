class_name Weapon
extends Node3D
## Base de todas las armas: cadencia, cargador, recarga y disparo hitscan.
## Cada arma concreta puede sobrescribir _perform_attack() (escopeta #46, espada #41).

signal attacked
signal hit_target(target: Object, hit_position: Vector3, hit_normal: Vector3)
signal ammo_changed(current: int, magazine: int)
signal reload_started(seconds: float)
signal reload_finished

const RECOIL_Z: float = 0.06
const RECOIL_RECOVERY_SPEED: float = 14.0
const MUZZLE_FLASH_DURATION: float = 0.055
const MUZZLE_FLASH_SHADER: Shader = preload("res://assets/shaders/muzzle_flash.gdshader")
const IMPACT_DURATION: float = 1.5
const MIN_ATTACK_INTERVAL: float = 0.03
const MIN_INTERVAL_SCALE: float = 0.25
const ENEMY_IMPACT_SCALE: float = 2.0
const MULTISHOT_SPREAD_RAD: float = 0.04363323  # 2.5 grados entre proyectiles
const MULTISHOT_EXTRA_RAY_SCALE: float = 0.40
## World (capa 2 = 2) | Enemy (capa 3 = 4).
const HIT_MASK: int = 6
## Melee: altura (sobre los pies) del punto al que se apunta en cada enemigo
## para la línea de visión.
const MELEE_TARGET_HEIGHT: float = 0.9
const MELEE_MAX_TARGETS: int = 32
const _HITSCAN_TRACER = preload("res://scripts/Weapons/hitscan_tracer.gd")

## Recursos compartidos por todos los disparos/impactos: se crean una vez, no por disparo.
static var _muzzle_mesh: QuadMesh
static var _muzzle_material: ShaderMaterial
static var _impact_mesh: SphereMesh
static var _ray_query: PhysicsRayQueryParameters3D
## Nodos de impacto libres para reutilizar (sin tipar: se validan tras cambiar de escena).
static var _impact_pool: Array = []

@export var data: WeaponData
@export var muzzle_offset: Vector3 = Vector3(0.15, -0.02, -0.38)

var _base_data: WeaponData
var _ammo: int = 0
var _cooldown: float = 0.0
var _reload_left: float = 0.0
var _muzzle_left: float = 0.0
var _muzzle_flash: MeshInstance3D
var _mesh_instance: MeshInstance3D
var _player_body: CollisionObject3D
var _player_exclude_cache: Array[RID] = []
var _base_recoil_tween: Tween
var _initial_rot_x: float = 0.0
var _multishot_bonus: int = 0
var _pierce_bonus: int = 0
var _initial_pos_y: float = 0.0
## Daño acumulado del disparo actual por enemigo (collider -> suma de multiplicadores).
var _pending_hits: Dictionary = {}
## Consulta de esfera del golpe melee, reutilizada (no se crea una por golpe).
var _melee_shape: SphereShape3D
var _melee_query: PhysicsShapeQueryParameters3D
## Habilidad comprable del arma (nodo hijo `WeaponAbility`, GDD §6.4). Null = sin habilidad.
var _ability: WeaponAbility
## Bonos temporales de habilidades (Ráfaga Sagrada): no los pisan las mejoras de la tienda.
var _ability_pierce_bonus: int = 0
var _ability_no_spread: bool = false


func _ready() -> void:
	_initial_rot_x = rotation.x
	_initial_pos_y = position.y
	if data == null:
		push_error("Weapon sin WeaponData: %s" % name)
		return
	_base_data = data
	data = _base_data.duplicate() as WeaponData
	if data.attack_interval <= 0.0 or data.max_range <= 0.0:
		push_warning("WeaponData con valores inválidos (attack_interval/max_range <= 0): %s" % name)
	_ammo = data.magazine_size
	if data.mesh != null:
		_mesh_instance = MeshInstance3D.new()
		_mesh_instance.mesh = data.mesh
		add_child(_mesh_instance)
	# Estilo PSX (Nearest y vertex snapping) en todas las mallas del arma; los materiales se cachean.
	PsxStyle.apply(self)
	if not is_melee():
		_setup_muzzle_flash()
	for child: Node in get_children():
		if child is WeaponAbility:
			_ability = child as WeaponAbility
			_ability.setup(self)
			break


func _process(delta: float) -> void:
	_cooldown = maxf(_cooldown - delta, 0.0)
	position.z = move_toward(position.z, 0.0, RECOIL_RECOVERY_SPEED * delta)
	if _muzzle_left > 0.0:
		_muzzle_left -= delta
		if _muzzle_left <= 0.0 and _muzzle_flash != null:
			_muzzle_flash.visible = false
	if _reload_left > 0.0:
		_reload_left -= delta
		if _reload_left <= 0.0:
			_reload_left = 0.0
			_ammo = data.magazine_size
			reload_finished.emit()
			ammo_changed.emit(_ammo, data.magazine_size)


func is_melee() -> bool:
	return data.kind == WeaponData.Kind.MELEE


func uses_magazine() -> bool:
	return data.magazine_size > 0


func is_reloading() -> bool:
	return _reload_left > 0.0


func get_reload_seconds_left() -> float:
	return _reload_left


func get_ammo() -> int:
	return _ammo


## Habilidad única del arma (tecla de habilidad). Por defecto no hay: cada arma la sobrescribe.
func try_ability() -> bool:
	return false


## Se suelta la tecla de habilidad (habilidades que se cargan). Por defecto no hace nada.
func release_ability() -> void:
	pass


## Acción secundaria del arma (acción `block`, clic derecho). Con escudo, el jugador se cubre y el
## arma no hace nada; si el arma tiene `WeaponAbility` (GDD §6.4), la activa.
func try_secondary() -> bool:
	return _ability != null and _ability.try_activate()


## Se suelta la acción secundaria.
func release_secondary() -> void:
	if _ability != null:
		_ability.release()


## Habilidad comprable del arma (GDD §6.4), o null.
func get_ability() -> WeaponAbility:
	return _ability


## La tienda (UpgradeApplier) pasa los ids de habilidades compradas: { id: true }.
func set_unlocked_abilities(unlocked_ids: Dictionary) -> void:
	if _ability != null:
		_ability.set_unlocked(_ability.is_unlocked_by(unlocked_ids))


func supports_ability_unlock(unlock_id: StringName) -> bool:
	return _ability != null and _ability.data != null and _ability.data.unlock_id == unlock_id


## Bloquea los ataques normales durante `seconds` (mientras una habilidad está en curso).
func lock_attack(seconds: float) -> void:
	_cooldown = maxf(_cooldown, seconds)


## Gesto del arma al usar una habilidad (barrido, retroceso). Cada arma lo sobrescribe.
func play_ability_motion() -> void:
	pass


## Ráfaga Sagrada: perforación extra y disparos sin dispersión mientras dura.
func set_ability_fire_bonus(pierce_bonus: int, no_spread: bool) -> void:
	_ability_pierce_bonus = maxi(pierce_bonus, 0)
	_ability_no_spread = no_spread


## Nodo del modelo visible del arma ("Model"), o null.
func get_model_node() -> Node3D:
	return get_node_or_null("Model") as Node3D


## Ataca si la cadencia y el cargador lo permiten. Con el cargador vacío empieza a recargar.
func try_attack() -> bool:
	if _cooldown > 0.0 or is_reloading():
		return false
	if uses_magazine() and _ammo <= 0:
		try_reload()
		return false
	_cooldown = maxf(data.attack_interval, 0.01)
	if uses_magazine():
		_ammo -= 1
		ammo_changed.emit(_ammo, data.magazine_size)
	position.z = data.recoil_z_kick if data.recoil_z_kick > 0.0 else RECOIL_Z
	_perform_attack()
	attacked.emit()
	_play_sfx(data.sfx_attack)
	return true


func try_reload() -> bool:
	if not uses_magazine() or is_reloading() or _ammo >= data.magazine_size:
		return false
	if data.reload_seconds <= 0.0:
		# Recarga instantánea: evita dejar el arma vacía para siempre.
		_ammo = data.magazine_size
		ammo_changed.emit(_ammo, data.magazine_size)
		return true
	_reload_left = data.reload_seconds
	reload_started.emit(data.reload_seconds)
	_play_sfx(data.sfx_reload)
	return true


## Reproduce un SFX por el AudioManager (bus SFX, pool de 8). Null = sin sonido asignado.
func _play_sfx(stream: AudioStream) -> void:
	if stream != null:
		var volume_db: float = data.sfx_volume_db if data != null else 0.0
		AudioManager.play_sfx(stream, volume_db)


## Al guardar el arma se cancela la recarga.
func cancel_reload() -> void:
	_reload_left = 0.0
	_muzzle_left = 0.0
	if _muzzle_flash != null:
		_muzzle_flash.visible = false
	if _ability != null:
		_ability.cancel()
	if _base_recoil_tween != null and _base_recoil_tween.is_valid():
		_base_recoil_tween.kill()
	rotation.x = _initial_rot_x
	position.y = _initial_pos_y
	position.z = 0.0


## Actualiza enfriamientos pasivos mientras el arma está guardada (WeaponManager la llama).
func tick_holstered(delta: float) -> void:
	if _ability != null:
		_ability.tick(delta)


## Devuelve el daño del golpe; tira el crítico. Sin relación con headshot ni Score.
func roll_damage() -> Dictionary:
	var is_crit: bool = randf() < data.crit_chance
	var amount: float = data.damage * (data.crit_multiplier if is_crit else 1.0)
	return {"damage": amount, "crit": is_crit}


## Aplica modificadores acumulados de mejoras (#79) sobre una copia limpia de _base_data.
func apply_upgrade_modifiers(
	flat_damage: float,
	pct_damage: float,
	crit_chance_bonus: float,
	crit_damage_bonus: float,
	fire_rate_reduction: float = 0.0,
	mag_size_bonus: int = 0,
	added_mag_bullets: int = 0,
	multishot_bonus: int = 0,
	reload_reduction: float = 0.0,
	pierce_bonus: int = 0
) -> void:
	if _base_data == null or data == null:
		return
	var base_dmg: float = maxf(_base_data.damage + flat_damage, 0.0)
	data.damage = maxf(base_dmg * maxf(1.0 + pct_damage, 0.01), 0.0)
	data.crit_chance = clampf(_base_data.crit_chance + crit_chance_bonus, 0.0, 1.0)
	data.crit_multiplier = maxf(_base_data.crit_multiplier + crit_damage_bonus, 1.0)
	if not is_melee():
		_multishot_bonus = maxi(multishot_bonus, 0)
		_pierce_bonus = maxi(pierce_bonus, 0)
		var interval_scale: float = maxf(1.0 - fire_rate_reduction, MIN_INTERVAL_SCALE)
		data.attack_interval = maxf(
			_base_data.attack_interval * interval_scale, MIN_ATTACK_INTERVAL
		)
		if _base_data.reload_seconds > 0.0:
			var reload_scale: float = maxf(1.0 - reload_reduction, 0.25)
			data.reload_seconds = maxf(_base_data.reload_seconds * reload_scale, 0.2)
		if _base_data.magazine_size > 0:
			data.magazine_size = maxi(_base_data.magazine_size + mag_size_bonus, 1)
			if added_mag_bullets > 0:
				_ammo = mini(_ammo + added_mag_bullets, data.magazine_size)
			else:
				_ammo = mini(_ammo, data.magazine_size)
			ammo_changed.emit(_ammo, data.magazine_size)


## Restaura los stats del arma a los valores base del WeaponData original.
func reset_upgrade_modifiers() -> void:
	apply_upgrade_modifiers(0.0, 0.0, 0.0, 0.0, 0.0, 0, 0, 0, 0.0, 0)


## Devuelve el Resource original sin modificadores para comparaciones en menús/tienda.
func get_base_data() -> WeaponData:
	return _base_data if _base_data != null else data


## Disparo hitscan desde el centro de la cámara para armas de fuego.
func _perform_attack() -> void:
	if is_melee():
		return
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera == null:
		return
	var from: Vector3 = camera.global_position
	var base_dir: Vector3 = -camera.global_basis.z
	var up_axis: Vector3 = camera.global_basis.y
	var tracer_from: Vector3 = _muzzle_flash.global_position if _muzzle_flash != null else from
	_show_muzzle_flash()
	_apply_fire_camera_feedback()
	_play_base_recoil()
	_pending_hits.clear()
	var pellets: int = maxi(data.pellet_count, 1)
	if pellets > 1:
		var right_axis: Vector3 = camera.global_basis.x
		var spread: float = 0.0 if _ability_no_spread else deg_to_rad(data.pellet_spread_degrees)
		for _i: int in pellets + _multishot_bonus:
			var dir: Vector3 = _random_cone_dir(base_dir, up_axis, right_axis, spread)
			_fire_single_ray(from, dir, tracer_from)
	else:
		var shots: int = 1 + _multishot_bonus
		for i: int in shots:
			var yaw: float = (float(i) - float(shots - 1) * 0.5) * MULTISHOT_SPREAD_RAD
			var dir: Vector3 = base_dir.rotated(up_axis, yaw) if shots > 1 else base_dir
			_fire_single_ray(from, dir, tracer_from)
	var damage_scale: float = 1.0 / float(pellets)
	if pellets == 1 and _multishot_bonus > 0:
		damage_scale = (
			(1.0 + MULTISHOT_EXTRA_RAY_SCALE * float(_multishot_bonus))
			/ float(1 + _multishot_bonus)
		)
	_apply_pending_hits(damage_scale)


## Dirección aleatoria dentro de un cono (distribución uniforme en el disco).
static func _random_cone_dir(
	base_dir: Vector3, up_axis: Vector3, right_axis: Vector3, half_angle: float
) -> Vector3:
	if half_angle <= 0.0:
		return base_dir
	var radius: float = sqrt(randf()) * half_angle
	var theta: float = randf() * TAU
	var dir: Vector3 = base_dir.rotated(up_axis, cos(theta) * radius)
	return dir.rotated(right_axis, sin(theta) * radius).normalized()


## Multiplicador de daño según la distancia (1 si el arma no tiene caída configurada).
func _falloff_multiplier(distance: float) -> float:
	if data.falloff_end_distance <= 0.0:
		return 1.0
	var span: float = maxf(data.falloff_end_distance - data.falloff_start_distance, 0.01)
	var t: float = clampf((distance - data.falloff_start_distance) / span, 0.0, 1.0)
	return lerpf(1.0, data.falloff_min_multiplier, t)


## Aplica el daño acumulado del disparo: un take_damage y una tirada de crítico por enemigo.
func _apply_pending_hits(per_ray_scale: float) -> void:
	for raw: Variant in _pending_hits.keys():
		var factor: float = _pending_hits[raw]
		if not is_instance_valid(raw):
			continue
		var roll: Dictionary = roll_damage()
		(raw as Object).call("take_damage", roll["damage"] * factor * per_ray_scale, roll["crit"])
	_pending_hits.clear()


func _fire_single_ray(from: Vector3, dir: Vector3, tracer_from: Vector3) -> void:
	if _ray_query == null:
		_ray_query = PhysicsRayQueryParameters3D.new()
	var exclude: Array[RID] = _player_exclude().duplicate()
	var end_pos: Vector3 = from + dir * data.max_range
	var cur_from: Vector3 = from
	var max_hits: int = 1 + _pierce_bonus + _ability_pierce_bonus
	var space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	for _hit_idx: int in max_hits:
		var remaining_dist: float = cur_from.distance_to(end_pos)
		if remaining_dist <= 0.05:
			break
		_ray_query.collision_mask = HIT_MASK
		_ray_query.from = cur_from
		_ray_query.to = end_pos
		_ray_query.exclude = exclude
		var hit: Dictionary = space.intersect_ray(_ray_query)
		if hit.is_empty():
			break
		var hit_pos: Vector3 = hit["position"]
		var hit_norm: Vector3 = hit["normal"]
		var collider: Object = hit["collider"]
		var is_enemy: bool = collider != null and collider.has_method("take_damage")
		_spawn_impact(hit_pos, hit_norm, ENEMY_IMPACT_SCALE if is_enemy else 1.0)
		if is_enemy:
			var factor: float = _falloff_multiplier(from.distance_to(hit_pos))
			_pending_hits[collider] = float(_pending_hits.get(collider, 0.0)) + factor
		hit_target.emit(collider, hit_pos, hit_norm)
		if not is_enemy or not (collider is CollisionObject3D):
			end_pos = hit_pos
			break
		exclude.append((collider as CollisionObject3D).get_rid())
		cur_from = hit_pos + dir * 0.05
		if _hit_idx == max_hits - 1:
			end_pos = hit_pos
	if data.tracer_enabled:
		_spawn_tracer(tracer_from, end_pos)


func _apply_fire_camera_feedback() -> void:
	var player_node := _player_body
	if player_node == null or not is_instance_valid(player_node):
		player_node = get_tree().get_first_node_in_group("player") as CollisionObject3D
		_player_body = player_node
	if player_node == null:
		return
	if data.camera_punch_on_fire > 0.0 and player_node.has_method("add_camera_punch"):
		player_node.call("add_camera_punch", data.camera_punch_on_fire)
	if data.camera_shake_on_fire > 0.0 and player_node.has_method("add_camera_shake"):
		player_node.call(
			"add_camera_shake", data.camera_shake_on_fire, maxf(data.camera_shake_duration, 0.01)
		)


func _play_base_recoil() -> void:
	if data.recoil_kick_degrees == 0.0 and data.recoil_lift == 0.0:
		return
	if _base_recoil_tween != null and _base_recoil_tween.is_valid():
		_base_recoil_tween.kill()
	_base_recoil_tween = create_tween()
	var total: float = maxf(data.recoil_recovery_seconds, 0.01)
	var kick: float = _initial_rot_x + deg_to_rad(data.recoil_kick_degrees)
	var up: float = _initial_pos_y + data.recoil_lift
	_base_recoil_tween.tween_property(self, "rotation:x", kick, total * 0.14)
	_base_recoil_tween.parallel().tween_property(self, "position:y", up, total * 0.14)
	_base_recoil_tween.tween_property(self, "rotation:x", _initial_rot_x, total * 0.86)
	_base_recoil_tween.parallel().tween_property(self, "position:y", _initial_pos_y, total * 0.86)


## RID del jugador para excluirlo de los raycasts. El nodo se busca una vez y se guarda.
func _player_exclude() -> Array[RID]:
	if _player_body == null or not is_instance_valid(_player_body):
		_player_body = get_tree().get_first_node_in_group("player") as CollisionObject3D
		_player_exclude_cache.clear()
		if _player_body != null:
			_player_exclude_cache.append(_player_body.get_rid())
	return _player_exclude_cache


## Golpe melee en el sector frontal (espada, guadañas). Todo en espacio de mundo desde la cámara,
## sin usar la rotación del modelo: cuerpos dentro de una esfera de radio max_range, dentro del arco
## arc_angle_degrees (en el plano horizontal, así acierta a cualquier altura) y sin pared de por
## medio. Aplica daño una vez por enemigo, impactos, sacudida y hit-stop.
## Devuelve los golpes como [{"collider": Object, "point": Vector3}].
func _melee_arc_hit() -> Array[Dictionary]:
	var hits: Array[Dictionary] = []
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera == null:
		return hits
	var origin: Vector3 = camera.global_position
	var forward: Vector3 = -camera.global_basis.z
	forward.y = 0.0
	if forward.length_squared() < 0.0001:
		# Mirando casi recto arriba o abajo: se usa el frente del jugador.
		forward = -camera.global_basis.y
		forward.y = 0.0
	forward = forward.normalized()
	var exclude: Array[RID] = _player_exclude()
	var space_state := get_world_3d().direct_space_state
	if _melee_shape == null:
		_melee_shape = SphereShape3D.new()
		_melee_query = PhysicsShapeQueryParameters3D.new()
		_melee_query.shape = _melee_shape
		_melee_query.collision_mask = HIT_MASK
	_melee_shape.radius = maxf(data.max_range, 0.01)
	_melee_query.transform = Transform3D(Basis.IDENTITY, origin)
	_melee_query.exclude = exclude
	var min_dot: float = cos(deg_to_rad(data.arc_angle_degrees * 0.5))
	var hit_targets: Array[Object] = []
	for result in space_state.intersect_shape(_melee_query, MELEE_MAX_TARGETS):
		var collider := result["collider"] as Node3D
		# El daño solo se aplica una vez por enemigo en este golpe.
		if collider == null or hit_targets.has(collider) or not collider.has_method("take_damage"):
			continue
		var target_point: Vector3 = collider.global_position + Vector3.UP * MELEE_TARGET_HEIGHT
		var to_target: Vector3 = target_point - origin
		var flat: Vector3 = Vector3(to_target.x, 0.0, to_target.z)
		# Pegado al jugador siempre cuenta; si no, debe caer dentro del arco.
		if flat.length() > 0.3 and forward.dot(flat.normalized()) < min_dot:
			continue
		if not _has_line_of_sight(space_state, origin, target_point, exclude):
			continue
		hit_targets.append(collider)
		var roll: Dictionary = roll_damage()
		collider.call("take_damage", roll["damage"], roll["crit"])
		var normal: Vector3 = -to_target.normalized()
		_spawn_impact(target_point, normal, ENEMY_IMPACT_SCALE)
		hit_target.emit(collider, target_point, normal)
		hits.append({"collider": collider, "point": target_point})
	if not hits.is_empty():
		_melee_hit_feedback()
	return hits


## Sacudida de cámara y hit-stop corto cuando un golpe melee conecta.
func _melee_hit_feedback() -> void:
	var player_node := _player_body
	if player_node == null or not is_instance_valid(player_node):
		player_node = get_tree().get_first_node_in_group("player") as CollisionObject3D
		_player_body = player_node
	if player_node != null:
		if player_node.has_method("add_camera_punch"):
			player_node.call("add_camera_punch", 0.85)
		if player_node.has_method("add_camera_shake"):
			player_node.call("add_camera_shake", 0.35, 0.12)
	Enemy._trigger_hit_stop(get_tree(), 0.035, 0.85, false)


## Ninguna pared (capa World) debe estar entre el jugador y el enemigo.
func _has_line_of_sight(
	space_state: PhysicsDirectSpaceState3D, from: Vector3, to: Vector3, exclude: Array[RID]
) -> bool:
	if _ray_query == null:
		_ray_query = PhysicsRayQueryParameters3D.new()
	_ray_query.from = from
	_ray_query.to = to
	_ray_query.collision_mask = 2
	_ray_query.exclude = exclude
	return space_state.intersect_ray(_ray_query).is_empty()


## Toma un nodo libre del pool o crea uno nuevo (solo la primera vez que hace falta).
## Devuelve null si no hay escena activa.
static func _pool_take(pool: Array, scene: Node) -> MeshInstance3D:
	var node: MeshInstance3D = null
	while not pool.is_empty() and node == null:
		var raw: Variant = pool.pop_back()
		# Si cambió la escena, los nodos del pool pueden estar liberados; validar antes de tipar.
		if is_instance_valid(raw):
			var candidate := raw as MeshInstance3D
			if candidate != null and candidate.is_inside_tree():
				node = candidate
	if node == null:
		node = MeshInstance3D.new()
		node.top_level = true
		scene.add_child(node)
	node.visible = true
	return node


static func _pool_release(raw_node: Variant, pool: Array) -> void:
	if not is_instance_valid(raw_node):
		return
	var node := raw_node as MeshInstance3D
	if node != null and not pool.has(node):
		node.visible = false
		pool.append(node)


func _setup_muzzle_flash() -> void:
	if _muzzle_mesh == null:
		_muzzle_mesh = QuadMesh.new()
		_muzzle_mesh.size = Vector2(0.24, 0.24)
	if _muzzle_material == null:
		_muzzle_material = ShaderMaterial.new()
		_muzzle_material.shader = MUZZLE_FLASH_SHADER
	_muzzle_flash = MeshInstance3D.new()
	_muzzle_flash.mesh = _muzzle_mesh
	_muzzle_flash.material_override = _muzzle_material
	var muzzle_node := get_node_or_null("Muzzle") as Node3D
	_muzzle_flash.position = muzzle_node.position if muzzle_node != null else muzzle_offset
	_muzzle_flash.visible = false
	add_child(_muzzle_flash)


func _show_muzzle_flash() -> void:
	if _muzzle_flash == null:
		return
	_muzzle_flash.visible = true
	_muzzle_flash.rotation.z = randf() * TAU
	_muzzle_flash.scale = Vector3.ONE * randf_range(0.85, 1.2)
	_muzzle_left = MUZZLE_FLASH_DURATION


func _acquire_impact(pos: Vector3, normal: Vector3) -> MeshInstance3D:
	var scene := get_tree().current_scene
	if scene == null:
		return null
	if _impact_mesh == null:
		_impact_mesh = SphereMesh.new()
		_impact_mesh.radius = 0.05
		_impact_mesh.height = 0.1
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.albedo_color = Color(1.0, 0.25, 0.1)
		# Visible aunque el punto quede dentro del cuerpo del enemigo (golpes melee).
		mat.no_depth_test = true
		_impact_mesh.material = mat
	var node := _pool_take(_impact_pool, scene)
	node.mesh = _impact_mesh
	node.scale = Vector3.ONE
	node.global_position = pos + normal * 0.02
	return node


func _spawn_impact(pos: Vector3, normal: Vector3, scale_mult: float = 1.0) -> void:
	var node := _acquire_impact(pos, normal)
	if node != null:
		node.scale = Vector3.ONE * scale_mult
		get_tree().create_timer(IMPACT_DURATION).timeout.connect(
			Weapon._pool_release.bind(node, _impact_pool)
		)


func _spawn_tracer(from_pos: Vector3, to_pos: Vector3) -> void:
	_HITSCAN_TRACER.spawn(get_tree(), from_pos, to_pos)


## Dibuja una vez, frente a la cámara, cada efecto del arma para que sus shaders se compilen
## al cargar y no en el primer disparo. Las subclases añaden sus propios efectos.
func prewarm() -> void:
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera == null:
		return
	var pos: Vector3 = camera.global_position - camera.global_basis.z * 0.5
	var impact := _acquire_impact(pos, Vector3.ZERO)
	if _muzzle_flash != null:
		_muzzle_flash.visible = true
	if _ability != null:
		_ability.prewarm(pos)
	await _HITSCAN_TRACER.prewarm(get_tree())
	_pool_release(impact, _impact_pool)
	if is_instance_valid(_muzzle_flash):
		_muzzle_flash.visible = false
