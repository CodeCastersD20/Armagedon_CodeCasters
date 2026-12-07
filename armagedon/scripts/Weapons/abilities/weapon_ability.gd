class_name WeaponAbility
extends Node
## Habilidad única de un arma (GDD §6.4): nodo hijo de la escena del arma. `Weapon` la encuentra en
## `_ready()` y le pasa la acción secundaria (clic derecho, acción `block`). Se desbloquea al
## comprarla en la tienda (UpgradeApplier → Weapon.set_unlocked_abilities()).
## Cada habilidad hereda de aquí y sobrescribe `_activate()` (y `cancel()`/`tick()` si dura).

signal state_changed(unlocked: bool, active: bool, cooldown_left: float)

## Capa 3 "Enemy" y capa 2 "World".
const ENEMY_MASK: int = 4
const WORLD_MASK: int = 2
## Altura (sobre los pies) a la que se apunta en cada enemigo.
const TARGET_HEIGHT: float = 0.9
const MAX_QUERY_RESULTS: int = 32

@export var data: WeaponAbilityData

var weapon: Weapon
var _unlocked: bool = false
var _active: bool = false
var _cooldown_left: float = 0.0
var _last_cd_tenths: int = 0
var _player: Player
var _sphere_shape: SphereShape3D
var _sphere_query: PhysicsShapeQueryParameters3D
var _ray_query: PhysicsRayQueryParameters3D


func setup(owner_weapon: Weapon) -> void:
	weapon = owner_weapon
	if data == null:
		push_error("WeaponAbility sin data en %s" % owner_weapon.name)
		set_process(false)
		set_physics_process(false)
		return
	_unlocked = data.unlock_id == &""
	_setup()


## Configuración propia de cada habilidad (se llama una vez desde setup()).
func _setup() -> void:
	pass


func _process(delta: float) -> void:
	tick(delta)


## Enfriamiento (y efectos con duración). También corre con el arma guardada (tick_holstered).
func tick(delta: float) -> void:
	if _cooldown_left <= 0.0:
		return
	_cooldown_left = maxf(_cooldown_left - delta, 0.0)
	if ceili(_cooldown_left * 10.0) != _last_cd_tenths:
		_emit_state()


func is_unlocked_by(unlocked_ids: Dictionary) -> bool:
	return data != null and (data.unlock_id == &"" or unlocked_ids.has(data.unlock_id))


func set_unlocked(unlocked: bool) -> void:
	if _unlocked == unlocked:
		return
	_unlocked = unlocked
	if not _unlocked:
		cancel()
		_cooldown_left = 0.0
	_emit_state()


func is_unlocked() -> bool:
	return _unlocked


func is_active() -> bool:
	return _active


func get_cooldown_left() -> float:
	return _cooldown_left


func can_activate() -> bool:
	return data != null and _unlocked and not _active and _cooldown_left <= 0.0


## Clic derecho pulsado. Devuelve true si la habilidad se usó.
func try_activate() -> bool:
	if not can_activate() or weapon == null or not weapon.is_inside_tree():
		return false
	if not _activate():
		return false
	weapon.lock_attack(data.attack_lock_seconds)
	var stream: AudioStream = data.sfx_activate
	if stream == null and weapon.data != null:
		stream = weapon.data.sfx_attack
	if stream != null:
		AudioManager.play_sfx(stream, weapon.data.sfx_volume_db if weapon.data != null else 0.0)
	_emit_state()
	return true


## Lógica de cada habilidad. Devuelve false si no pudo usarse (no gasta el enfriamiento).
func _activate() -> bool:
	return false


## Clic derecho soltado.
func release() -> void:
	pass


## Al guardar el arma: corta lo que esté en curso (tweens, vuelos, duraciones).
func cancel() -> void:
	if _active:
		_active = false
		_emit_state()


## Precompila los efectos visuales de la habilidad (Weapon.prewarm()).
func prewarm(_pos: Vector3) -> void:
	pass


func _start_cooldown() -> void:
	_cooldown_left = maxf(data.cooldown_seconds, 0.01)
	_emit_state()


## Resta segundos al enfriamiento (Cosecha: por cada baja en vuelo).
func reduce_cooldown(seconds: float) -> void:
	_cooldown_left = maxf(_cooldown_left - seconds, 0.0)
	_emit_state()


func _emit_state() -> void:
	_last_cd_tenths = ceili(_cooldown_left * 10.0)
	state_changed.emit(_unlocked, _active, _cooldown_left)


# ==============================================================================
# AYUDAS COMPARTIDAS
# ==============================================================================
func _get_player() -> Player:
	if _player == null or not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group("player") as Player
	return _player


func _get_camera() -> Camera3D:
	return get_viewport().get_camera_3d() if is_inside_tree() else null


## Frente horizontal de la cámara (normalizado).
static func flat_forward(camera: Camera3D) -> Vector3:
	var forward: Vector3 = -camera.global_basis.z
	forward.y = 0.0
	if forward.length_squared() < 0.0001:
		forward = -camera.global_basis.y
		forward.y = 0.0
	return forward.normalized()


## Enemigos vivos dentro de una esfera (sin tipar: se valida cada uno al usarlo).
## Con `cone_degrees` < 360 solo los que caen en ese cono horizontal desde `origin` hacia
## `forward`. Con `need_sight`, sin pared de por medio. Ordenados del más cercano al más lejano.
func _query_enemies(
	origin: Vector3,
	radius: float,
	forward: Vector3 = Vector3.ZERO,
	cone_degrees: float = 360.0,
	need_sight: bool = true
) -> Array:
	var found: Array = []
	if not is_inside_tree():
		return found
	if _sphere_query == null:
		_sphere_shape = SphereShape3D.new()
		_sphere_query = PhysicsShapeQueryParameters3D.new()
		_sphere_query.shape = _sphere_shape
		_sphere_query.collision_mask = ENEMY_MASK
	_sphere_shape.radius = maxf(radius, 0.1)
	_sphere_query.transform = Transform3D(Basis.IDENTITY, origin)
	var space := weapon.get_world_3d().direct_space_state
	var min_dot: float = cos(deg_to_rad(cone_degrees * 0.5))
	var use_cone: bool = cone_degrees < 360.0 and forward != Vector3.ZERO
	var dists: Dictionary = {}
	for result: Dictionary in space.intersect_shape(_sphere_query, MAX_QUERY_RESULTS):
		var enemy := result["collider"] as Enemy
		if enemy == null or enemy.is_dead() or dists.has(enemy):
			continue
		var target_point: Vector3 = enemy.global_position + Vector3.UP * TARGET_HEIGHT
		var to_target: Vector3 = target_point - origin
		var flat := Vector3(to_target.x, 0.0, to_target.z)
		var dist: float = flat.length()
		if dist > radius:
			continue
		if use_cone and dist > 0.3 and forward.dot(flat / dist) < min_dot:
			continue
		if need_sight and not _has_line_of_sight(space, origin, target_point):
			continue
		dists[enemy] = dist
		found.append(enemy)
	found.sort_custom(func(a: Variant, b: Variant) -> bool: return dists[a] < dists[b])
	return found


func _has_line_of_sight(space: PhysicsDirectSpaceState3D, from: Vector3, to: Vector3) -> bool:
	if _ray_query == null:
		_ray_query = PhysicsRayQueryParameters3D.new()
		_ray_query.collision_mask = WORLD_MASK
	_ray_query.from = from
	_ray_query.to = to
	return space.intersect_ray(_ray_query).is_empty()


## Daño fijo de la habilidad a un enemigo (crítico con la tirada del arma; jefes reducido).
## Devuelve true si el golpe lo mató.
func _damage_enemy(enemy: Enemy, amount: float) -> bool:
	if enemy == null or not is_instance_valid(enemy) or enemy.is_dead():
		return false
	if enemy.data != null and enemy.data.is_boss:
		amount *= data.boss_damage_multiplier
	var is_crit: bool = weapon.data != null and randf() < weapon.data.crit_chance
	if is_crit:
		amount *= weapon.data.crit_multiplier
	enemy.take_damage(amount, is_crit, data.ignores_armor)
	return enemy.is_dead()
