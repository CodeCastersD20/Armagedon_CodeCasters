class_name Scythe
extends Weapon
## Guadaña: arma melee a dos manos. Las 5 variantes (ojo, caída, infernal, angelical, segador)
## comparten este script y stats (data/weapons/scythe_*.tres); cambian modelo y animaciones.
## 1. Golpe: arco frontal amplio compartido con la espada (Weapon._melee_arc_hit()).
## 2. Barrido procedural del arma (Tween): prepara a la derecha y corta hacia la izquierda.
## 3. Animaciones propias del modelo (.glb): una en bucle en reposo y otra al atacar.
## 4. Habilidad cargada (clic derecho, acción `block`) si la variante tiene `ability`: mientras se
##    mantiene el arma se transforma; al soltar golpea a todo el frente (Guadaña del Ojo:
##    "Cazadora de Brujas"). Las demás variantes llevan un nodo hijo `WeaponAbility` (GDD §6.4).
##    Todas se desbloquean comprándolas en la tienda.

signal ability_state_changed(charging: bool, cooldown_left: float)

const WINDUP_SECONDS: float = 0.1
const SWEEP_SECONDS: float = 0.14
const RECOVER_SECONDS: float = 0.4
const CHARGE_POSE_SECONDS: float = 0.35
## Capa 3 "Enemy": el golpe de la habilidad solo busca enemigos.
const ENEMY_MASK: int = 4
## Los recursos de estas mallas no pasan por PsxStyle (su material usa recorte por alfa).
const KEEP_MATERIAL_MESHES: Array[StringName] = [&"HuntBlade"]

## Clip del modelo en reposo (en bucle). Vacío = sin animación.
@export var idle_animation: StringName = &""
## Clip del modelo al atacar; al terminar vuelve al de reposo. Vacío = sin animación.
@export var attack_animation: StringName = &""
## Preparación del barrido, relativa a la pose de reposo (atrás y a la derecha).
@export var windup_offset: Vector3 = Vector3(0.1, 0.06, 0.0)
@export var windup_rotation_degrees: Vector3 = Vector3(0.0, -18.0, -6.0)
## Final del barrido, relativo a la pose de reposo (cruza la pantalla hacia la izquierda).
@export var sweep_offset: Vector3 = Vector3(-0.3, -0.06, -0.05)
@export var sweep_rotation_degrees: Vector3 = Vector3(-8.0, 50.0, 12.0)

@export_group("Habilidad cargada")
## Datos de la habilidad. Sin recurso = la guadaña no tiene habilidad.
@export var ability: ScytheAbilityData
## Clips del modelo: transformarse (mientras carga), mantener (en bucle) y volver.
@export var ability_charge_animation: StringName = &""
@export var ability_hold_animation: StringName = &""
@export var ability_revert_animation: StringName = &""
## Pose mientras carga (relativa al reposo): la media luna se presenta a la cámara con el ojo a la
## vista. Z se deja en 0: Weapon._process devuelve el retroceso en Z a 0 cada frame.
@export var charge_offset: Vector3 = Vector3(-0.45, 0.0, 0.0)
@export var charge_rotation_degrees: Vector3 = Vector3(5.0, 45.0, 15.0)

var _rest_position: Vector3
var _rest_rotation: Vector3
var _sweep_tween: Tween
## Cada ataque lleva un número: si cambia durante el retraso del golpe, el golpe se cancela.
var _attack_id: int = 0
var _anim: AnimationPlayer
var _charging: bool = false
var _charge_time: float = 0.0
var _release_requested: bool = false
var _ability_cooldown_left: float = 0.0
var _last_cd_tenths: int = 0
## Cazadora de Brujas comprada en la tienda (o sin `unlock_id`).
var _hunt_unlocked: bool = false
## Consulta de esfera de la habilidad, reutilizada (no se crea una por golpe).
var _hunt_shape: SphereShape3D
var _hunt_query: PhysicsShapeQueryParameters3D


func _ready() -> void:
	super._ready()
	_restore_original_materials()
	_rest_position = position
	_rest_rotation = rotation
	var players: Array[Node] = find_children("*", "AnimationPlayer", true, false)
	if not players.is_empty():
		_anim = players[0] as AnimationPlayer
		_anim.animation_finished.connect(_on_model_animation_finished)
	_play_model(idle_animation)
	_hunt_unlocked = ability != null and ability.unlock_id == &""


func _process(delta: float) -> void:
	super._process(delta)
	_tick_ability_cooldown(delta)
	if not _charging:
		return
	_charge_time += delta
	# Mientras carga no se ataca con clic izquierdo.
	_cooldown = maxf(_cooldown, 0.1)
	if _release_requested:
		if _charge_time >= ability.min_charge_seconds:
			_unleash(get_ability_charge())
		else:
			_cancel_charge()


## El enfriamiento de la habilidad sigue corriendo con el arma guardada.
func tick_holstered(delta: float) -> void:
	super.tick_holstered(delta)
	_tick_ability_cooldown(delta)


func _perform_attack() -> void:
	_attack_id += 1
	var attack_id: int = _attack_id
	_play_sweep()
	_play_model(attack_animation)
	if data.hit_delay_seconds > 0.0:
		await get_tree().create_timer(data.hit_delay_seconds).timeout
		# Si se guardó el arma (o hubo otro ataque) durante el barrido, el golpe se cancela.
		if not is_inside_tree() or not visible or attack_id != _attack_id:
			return
	_melee_arc_hit()


## Al guardar el arma: anula el golpe pendiente y la carga, para el barrido y vuelve al reposo.
func cancel_reload() -> void:
	super.cancel_reload()
	_attack_id += 1
	var was_charging: bool = _charging
	_charging = false
	_release_requested = false
	if _sweep_tween != null and _sweep_tween.is_valid():
		_sweep_tween.kill()
	position = _rest_position
	rotation = _rest_rotation
	_play_model(idle_animation)
	if was_charging:
		_emit_ability_state()


# ==============================================================================
# HABILIDAD CARGADA (clic derecho)
# ==============================================================================
func has_ability() -> bool:
	return ability != null


func set_unlocked_abilities(unlocked_ids: Dictionary) -> void:
	super.set_unlocked_abilities(unlocked_ids)
	var next: bool = (
		ability != null and (ability.unlock_id == &"" or unlocked_ids.has(ability.unlock_id))
	)
	if next == _hunt_unlocked:
		return
	_hunt_unlocked = next
	if not _hunt_unlocked and _charging:
		_cancel_charge()


func supports_ability_unlock(unlock_id: StringName) -> bool:
	return (
		super.supports_ability_unlock(unlock_id)
		or (ability != null and ability.unlock_id == unlock_id)
	)


func is_hunt_unlocked() -> bool:
	return _hunt_unlocked


## Gesto de las habilidades de `WeaponAbility` (GDD §6.4): el barrido y el clip de ataque.
func play_ability_motion() -> void:
	_attack_id += 1
	_play_sweep()
	_play_model(attack_animation)


## Empieza a cargar: el arma se transforma mientras se mantiene el botón. Sin Cazadora de
## Brujas, el clic derecho va a la `WeaponAbility` de la variante (si tiene).
func try_secondary() -> bool:
	if ability == null:
		return super.try_secondary()
	if not _hunt_unlocked or _charging or _ability_cooldown_left > 0.0 or _cooldown > 0.0:
		return false
	_attack_id += 1
	_charging = true
	_charge_time = 0.0
	_release_requested = false
	_play_model(ability_charge_animation)
	_tween_pose(_rest_position + charge_offset, _rest_rotation + _deg_vec(charge_rotation_degrees))
	_emit_ability_state()
	return true


func release_secondary() -> void:
	if ability == null:
		super.release_secondary()
	elif _charging:
		_release_requested = true


## Carga de 0 a 1 (completa cuando termina la transformación).
func get_ability_charge() -> float:
	if not _charging or ability == null:
		return 0.0
	return clampf(_charge_time / maxf(ability.charge_seconds, 0.01), 0.0, 1.0)


func get_ability_cooldown_left() -> float:
	return _ability_cooldown_left


func is_charging_ability() -> bool:
	return _charging


## Suelta el golpe: barrido rápido, daño a todo el frente y vuelta a la forma normal.
func _unleash(charge: float) -> void:
	_charging = false
	_release_requested = false
	_ability_cooldown_left = maxf(ability.cooldown_seconds, 0.01)
	_cooldown = maxf(ability.linger_seconds, 0.0) + 0.3
	_attack_id += 1
	var attack_id: int = _attack_id
	_play_sweep()
	_play_sfx(data.sfx_attack)
	_hunt_hit(charge)
	_emit_ability_state()
	var player := _player_body as Player
	if player != null:
		player.add_camera_punch(lerpf(1.0, 2.0, charge))
		player.add_camera_shake(lerpf(0.5, 1.0, charge), 0.3)
	await get_tree().create_timer(maxf(ability.linger_seconds, 0.0)).timeout
	if not is_inside_tree() or attack_id != _attack_id:
		return
	_play_model(ability_revert_animation)


## Soltado antes de la carga mínima: vuelve a la forma normal sin gastar la habilidad.
func _cancel_charge() -> void:
	_charging = false
	_release_requested = false
	_play_model(ability_revert_animation)
	_tween_pose(_rest_position, _rest_rotation)
	_emit_ability_state()


## Daña a todos los enemigos dentro del frente (cono horizontal de `cone_degrees` y `reach`
## metros) con línea de visión: más daño cerca, menos lejos; los jefes, daño reducido.
func _hunt_hit(charge: float) -> void:
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera == null:
		return
	var origin: Vector3 = camera.global_position
	var forward: Vector3 = -camera.global_basis.z
	forward.y = 0.0
	if forward.length_squared() < 0.0001:
		forward = -camera.global_basis.y
		forward.y = 0.0
	forward = forward.normalized()
	if _hunt_shape == null:
		_hunt_shape = SphereShape3D.new()
		_hunt_query = PhysicsShapeQueryParameters3D.new()
		_hunt_query.shape = _hunt_shape
		_hunt_query.collision_mask = ENEMY_MASK
	var reach: float = maxf(ability.reach, 0.1)
	_hunt_shape.radius = reach
	_hunt_query.transform = Transform3D(Basis.IDENTITY, origin)
	var exclude: Array[RID] = _player_exclude()
	_hunt_query.exclude = exclude
	var space := get_world_3d().direct_space_state
	var min_dot: float = cos(deg_to_rad(ability.cone_degrees * 0.5))
	var charge_mult: float = lerpf(ability.min_charge_multiplier, 1.0, charge)
	var hit_any: bool = false
	var hit_targets: Array[Object] = []
	for result in space.intersect_shape(_hunt_query, maxi(ability.max_targets, 1)):
		var collider := result["collider"] as Node3D
		if collider == null or hit_targets.has(collider) or not collider.has_method("take_damage"):
			continue
		var target_point: Vector3 = collider.global_position + Vector3.UP * MELEE_TARGET_HEIGHT
		var to_target: Vector3 = target_point - origin
		var flat: Vector3 = Vector3(to_target.x, 0.0, to_target.z)
		var dist: float = flat.length()
		if dist > reach or (dist > 0.3 and forward.dot(flat / dist) < min_dot):
			continue
		if not _has_line_of_sight(space, origin, target_point, exclude):
			continue
		hit_targets.append(collider)
		var amount: float = _hunt_damage(collider, dist / reach) * charge_mult
		var is_crit: bool = randf() < data.crit_chance
		if is_crit:
			amount *= data.crit_multiplier
		collider.call("take_damage", amount, is_crit, ability.ignores_armor)
		var normal: Vector3 = -to_target.normalized()
		_spawn_impact(target_point, normal, ENEMY_IMPACT_SCALE)
		hit_target.emit(collider, target_point, normal)
		hit_any = true
	if hit_any:
		Enemy._trigger_hit_stop(get_tree(), 0.06, 0.85, false)


## Daño base según la distancia relativa (0 = pegado, 1 = borde del alcance); jefes reducido.
func _hunt_damage(target: Object, distance_ratio: float) -> float:
	var amount: float = lerpf(
		ability.near_damage, ability.far_damage, clampf(distance_ratio, 0.0, 1.0)
	)
	var enemy := target as Enemy
	if enemy != null and enemy.data != null and enemy.data.is_boss:
		amount *= ability.boss_damage_multiplier
	return amount


func _tick_ability_cooldown(delta: float) -> void:
	if _ability_cooldown_left <= 0.0:
		return
	_ability_cooldown_left = maxf(_ability_cooldown_left - delta, 0.0)
	var cd_tenths: int = ceili(_ability_cooldown_left * 10.0)
	if cd_tenths != _last_cd_tenths:
		_emit_ability_state()


func _emit_ability_state() -> void:
	_last_cd_tenths = ceili(_ability_cooldown_left * 10.0)
	ability_state_changed.emit(_charging, _ability_cooldown_left)


## PsxStyle (Weapon._ready) cambia todos los materiales; la media luna necesita el suyo
## (recorte por alfa y emisión), así que se le quitan las sustituciones.
func _restore_original_materials() -> void:
	for mesh_name: StringName in KEEP_MATERIAL_MESHES:
		var mesh_instance := find_child(String(mesh_name), true, false) as MeshInstance3D
		if mesh_instance == null or mesh_instance.mesh == null:
			continue
		for surface in mesh_instance.mesh.get_surface_count():
			mesh_instance.set_surface_override_material(surface, null)


# ==============================================================================
# ANIMACIÓN
# ==============================================================================
func _play_sweep() -> void:
	if _sweep_tween != null and _sweep_tween.is_valid():
		_sweep_tween.kill()
	var windup_pos: Vector3 = _rest_position + windup_offset
	var windup_rot: Vector3 = _rest_rotation + _deg_vec(windup_rotation_degrees)
	var sweep_pos: Vector3 = _rest_position + sweep_offset
	var sweep_rot: Vector3 = _rest_rotation + _deg_vec(sweep_rotation_degrees)
	_sweep_tween = create_tween()
	(
		_sweep_tween
		. tween_property(self, "position", windup_pos, WINDUP_SECONDS)
		. set_trans(Tween.TRANS_QUAD)
		. set_ease(Tween.EASE_OUT)
	)
	_sweep_tween.parallel().tween_property(self, "rotation", windup_rot, WINDUP_SECONDS)
	(
		_sweep_tween
		. tween_property(self, "position", sweep_pos, SWEEP_SECONDS)
		. set_trans(Tween.TRANS_EXPO)
		. set_ease(Tween.EASE_OUT)
	)
	(
		_sweep_tween
		. parallel()
		. tween_property(self, "rotation", sweep_rot, SWEEP_SECONDS)
		. set_trans(Tween.TRANS_EXPO)
		. set_ease(Tween.EASE_OUT)
	)
	(
		_sweep_tween
		. tween_property(self, "position", _rest_position, RECOVER_SECONDS)
		. set_trans(Tween.TRANS_SINE)
		. set_ease(Tween.EASE_OUT)
	)
	(
		_sweep_tween
		. parallel()
		. tween_property(self, "rotation", _rest_rotation, RECOVER_SECONDS)
		. set_trans(Tween.TRANS_SINE)
		. set_ease(Tween.EASE_OUT)
	)


## Lleva el arma a una pose (carga o reposo) con un tween suave.
func _tween_pose(target_position: Vector3, target_rotation: Vector3) -> void:
	if _sweep_tween != null and _sweep_tween.is_valid():
		_sweep_tween.kill()
	_sweep_tween = create_tween().set_parallel(true)
	(
		_sweep_tween
		. tween_property(self, "position", target_position, CHARGE_POSE_SECONDS)
		. set_trans(Tween.TRANS_BACK)
		. set_ease(Tween.EASE_OUT)
	)
	(
		_sweep_tween
		. tween_property(self, "rotation", target_rotation, CHARGE_POSE_SECONDS)
		. set_trans(Tween.TRANS_BACK)
		. set_ease(Tween.EASE_OUT)
	)


## Reproduce un clip del modelo desde el principio (si existe).
func _play_model(clip: StringName) -> void:
	if _anim == null or clip == &"" or not _anim.has_animation(clip):
		return
	if _anim.current_animation == clip:
		_anim.seek(0.0, true)
	_anim.play(clip)


func _on_model_animation_finished(clip: StringName) -> void:
	if clip == ability_charge_animation and _charging:
		_play_model(ability_hold_animation)
	elif clip == attack_animation or clip == ability_revert_animation:
		_play_model(idle_animation)


static func _deg_vec(v: Vector3) -> Vector3:
	return Vector3(deg_to_rad(v.x), deg_to_rad(v.y), deg_to_rad(v.z))
