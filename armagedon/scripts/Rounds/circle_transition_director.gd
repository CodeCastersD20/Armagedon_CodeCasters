class_name CircleTransitionDirector
extends Node
## Orquesta el paso al siguiente círculo tras vencer al jefe (GDD §2.2):
## jefe muere → respiro para recoger drops → Sello del Jefe → transición al azar de
## data/rounds/circle_transition_config.tres (sin repetir la anterior) → descanso en el
## nuevo círculo. Si el círculo se hizo sin daño (SecretRouteTracker), junto al sello normal sale
## el rayo rojo de la ruta secreta, que cambia la transición por la del jefe secreto (GDD §7.4).

signal seal_broken

const DEFAULT_CONFIG: CircleTransitionConfig = preload(
	"res://data/rounds/circle_transition_config.tres"
)
const SECRET_DATA: CircleTransitionData = preload(
	"res://data/rounds/transitions/secret_bunker.tres"
)
## Separación lateral (m) entre el sello normal y el rayo rojo.
const SECRET_SEAL_OFFSET: float = 4.5

@export var config: CircleTransitionConfig

var _round_manager: RoundManager
var _boss_spawner: Node
var _ctx: CircleTransitionContext
var _transition: CircleTransition
var _seal: CircleSeal
var _secret_seal: CircleSeal
var _chose_secret: bool = false
var _active: bool = false
var _waiting_seal: bool = false
var _run_id: int = 0
## Transición en curso, la última usada (para no repetirla) y la forzada desde el menú debug.
var _current: CircleTransitionData
var _last: CircleTransitionData
var _forced: CircleTransitionData


func _ready() -> void:
	add_to_group("circle_transition_director")
	if config == null:
		config = DEFAULT_CONFIG
	set_process(false)
	_connect_signals.call_deferred()


func _connect_signals() -> void:
	_round_manager = get_tree().get_first_node_in_group("round_manager") as RoundManager
	_boss_spawner = get_tree().get_first_node_in_group("boss_spawner")
	if _round_manager == null:
		push_error("CircleTransitionDirector sin RoundManager")
		return
	_round_manager.escape_started.connect(_on_interrupted)
	_round_manager.state_changed.connect(_on_state_changed)
	if _boss_spawner != null and _boss_spawner.has_signal("boss_died"):
		_boss_spawner.connect("boss_died", _on_boss_died)


func is_active() -> bool:
	return _active


## La forzada desde debug; si no hay, la fija del .tres (o null si va al azar).
func get_selected() -> CircleTransitionData:
	if _forced != null:
		return _forced
	if config == null or config.random_order:
		return null
	return config.selected


## Menú debug: fuerza la transición en esta partida (no guarda el .tres).
func set_selected(data: CircleTransitionData) -> void:
	_forced = data


## Opción del próximo paso: forzada, fija o al azar sin repetir la anterior.
func _pick() -> CircleTransitionData:
	if _forced != null:
		return _forced
	if config == null:
		return null
	if not config.random_order:
		return config.selected
	var pool: Array[CircleTransitionData] = []
	for data in config.options:
		if data != null and data != _last:
			pool.append(data)
	if pool.is_empty():
		return _last if _last != null else config.selected
	return pool.pick_random()


## Menú debug: lanza la transición ya, sin jefe y sin respiro.
func debug_start_now() -> void:
	if not OS.is_debug_build():
		return
	var player := get_tree().get_first_node_in_group("player") as Node3D
	var spot: Vector3 = Vector3.ZERO
	if player != null:
		spot = player.global_position - player.global_basis.z * 4.0
	_start(spot, true)


func _on_boss_died(enemy: Node) -> void:
	var spot: Vector3 = (enemy as Node3D).global_position if enemy is Node3D else Vector3.ZERO
	if config == null or not config.enabled or _pick() == null:
		if _round_manager != null:
			_round_manager.end_round()
		return
	_start(spot, false)


func _start(boss_position: Vector3, from_debug: bool) -> void:
	if _active or _round_manager == null or config == null:
		return
	var data: CircleTransitionData = _pick()
	if data == null or not _round_manager.begin_transition(from_debug):
		return
	_current = data
	_last = data
	_active = true
	_run_id += 1
	_run(boss_position, from_debug, _run_id)


func _run(boss_position: Vector3, skip_breather: bool, run_id: int) -> void:
	var data: CircleTransitionData = _current
	_ctx = CircleTransitionContext.new()
	if not _ctx.setup(get_tree(), boss_position):
		_finish(run_id)
		return
	var instance: Object = data.transition_script.new() if data.transition_script else null
	_transition = instance as CircleTransition
	if _transition == null:
		push_error("CircleTransitionData '%s' sin un CircleTransition válido" % data.display_name)
		_finish(run_id)
		return
	_transition.name = "CircleTransition"
	_transition.setup(_ctx, data)
	_ctx.scene_root.add_child(_transition)
	DebugLogger.write("TRANSITION", "inicio %s ronda=%d" % [data.display_name, _ctx.boss_round])
	if not skip_breather and data.breather_seconds > 0.0:
		await get_tree().create_timer(data.breather_seconds).timeout
		if run_id != _run_id:
			return
	await _transition.prepare()
	if run_id != _run_id:
		return
	if not await _await_seals(data, run_id):
		return
	DebugLogger.write("TRANSITION", "viaje %s" % _current.display_name)
	await _transition.play()
	if run_id != _run_id:
		return
	_finish(run_id)


## Sello normal (y el rayo rojo si toca). Devuelve false si se canceló mientras tanto.
func _await_seals(data: CircleTransitionData, run_id: int) -> bool:
	var offer_secret: bool = _secret_available()
	if not data.require_interaction and not offer_secret:
		return true
	_spawn_seals(offer_secret)
	await seal_broken
	if run_id != _run_id:
		return false
	if _chose_secret:
		return await _switch_to_secret(run_id)
	return true


func _secret_available() -> bool:
	var tracker := get_tree().get_first_node_in_group("secret_route_tracker") as SecretRouteTracker
	return tracker != null and tracker.is_secret_available()


func _spawn_seals(offer_secret: bool) -> void:
	_chose_secret = false
	_seal = CircleSeal.new()
	_ctx.scene_root.add_child(_seal)
	var seal_pos: Vector3 = _transition.get_seal_position()
	_seal.global_position = seal_pos
	if offer_secret:
		_secret_seal = CircleSeal.new()
		_secret_seal.secret = true
		_ctx.scene_root.add_child(_secret_seal)
		var side := Vector3(seal_pos.z, 0.0, -seal_pos.x)
		side = side.normalized() if side.length_squared() > 0.0001 else Vector3.RIGHT
		_secret_seal.global_position = _ctx.safe_floor_point(seal_pos + side * SECRET_SEAL_OFFSET)
		DebugLogger.write("TRANSITION", "rayo secreto en %s" % str(_secret_seal.global_position))
	_waiting_seal = true
	set_process(true)
	DebugLogger.write("TRANSITION", "sello en %s" % str(seal_pos))


## El jugador tomó el rayo rojo: se descarta la transición sorteada y se usa la del jefe secreto.
func _switch_to_secret(run_id: int) -> bool:
	var tracker := get_tree().get_first_node_in_group("secret_route_tracker") as SecretRouteTracker
	if tracker != null:
		tracker.consume()
	if is_instance_valid(_transition):
		_transition.cancel()
		_transition.queue_free()
	var instance: Object = (
		SECRET_DATA.transition_script.new() if SECRET_DATA.transition_script else null
	)
	_transition = instance as CircleTransition
	if _transition == null:
		push_error("secret_bunker.tres sin un CircleTransition válido")
		_finish(run_id)
		return false
	_current = SECRET_DATA
	_transition.name = "SecretTransition"
	_transition.setup(_ctx, SECRET_DATA)
	_ctx.scene_root.add_child(_transition)
	DebugLogger.write("TRANSITION", "ruta secreta")
	await _transition.prepare()
	return run_id == _run_id


func _process(_delta: float) -> void:
	if not _waiting_seal or _seal == null or _ctx == null or _current == null:
		set_process(false)
		return
	var reach: float = _current.interact_distance
	var near_normal: bool = _flat_distance(_seal) <= reach
	var near_secret: bool = (
		is_instance_valid(_secret_seal) and _flat_distance(_secret_seal) <= reach
	)
	if near_normal and near_secret:
		near_secret = _flat_distance(_secret_seal) < _flat_distance(_seal)
		near_normal = not near_secret
	_seal.set_prompt_visible(near_normal)
	if is_instance_valid(_secret_seal):
		_secret_seal.set_prompt_visible(near_secret)
	if (near_normal or near_secret) and Input.is_action_just_pressed("interact"):
		_waiting_seal = false
		set_process(false)
		_chose_secret = near_secret
		var chosen: CircleSeal = _secret_seal if near_secret else _seal
		var other: CircleSeal = _seal if near_secret else _secret_seal
		if is_instance_valid(other):
			other.queue_free()
		var run_id: int = _run_id
		await chosen.break_open()
		if run_id == _run_id and is_inside_tree():
			seal_broken.emit()


func _flat_distance(node: Node3D) -> float:
	var diff: Vector3 = node.global_position - _ctx.player.global_position
	diff.y = 0.0
	return diff.length()


func _finish(run_id: int) -> void:
	if run_id != _run_id:
		return
	_cleanup()
	DebugLogger.write("TRANSITION", "fin → descanso")
	if _round_manager != null and _round_manager.get_state() == RoundManager.State.TRANSITION:
		_round_manager.end_round()


func _cleanup() -> void:
	_active = false
	_waiting_seal = false
	set_process(false)
	if is_instance_valid(_seal):
		_seal.queue_free()
	_seal = null
	if is_instance_valid(_secret_seal):
		_secret_seal.queue_free()
	_secret_seal = null
	_chose_secret = false
	if is_instance_valid(_transition):
		_transition.queue_free()
	_transition = null


## Escape o vuelta al menú en plena transición: se corta y se deja todo como estaba.
func _on_interrupted(_round_number: int = 0) -> void:
	if not _active:
		return
	_run_id += 1
	if is_instance_valid(_transition):
		_transition.cancel()
	_cleanup()
	DebugLogger.write("TRANSITION", "cancelada")


func _on_state_changed(new_state: RoundManager.State, _old_state: RoundManager.State) -> void:
	if new_state == RoundManager.State.IDLE:
		_on_interrupted()
