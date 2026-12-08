class_name SecretRouteTracker
extends Node
## Ruta secreta (GDD §7.4): si el jugador pasa un círculo entero (rondas 1–10, jefe incluido)
## sin recibir daño, al vencer al jefe aparece un segundo rayo (rojo, con estática) que lleva a la
## zona del jefe secreto. Una sola vez por partida. Con el modo dios activo no cuenta.

const ROUNDS_PER_CIRCLE: int = 10

var _round_manager: RoundManager
var _player: Player
var _circle_clean: bool = true
var _used: bool = false
## Menú debug: ofrece el rayo rojo en la próxima transición, sea cual sea la ronda.
var _debug_forced: bool = false


func _ready() -> void:
	add_to_group("secret_route_tracker")
	_connect_systems.call_deferred()


func _exit_tree() -> void:
	if _player != null and _player.damaged.is_connected(_on_player_damaged):
		_player.damaged.disconnect(_on_player_damaged)
	if _round_manager != null and _round_manager.round_started.is_connected(_on_round_started):
		_round_manager.round_started.disconnect(_on_round_started)


func _connect_systems() -> void:
	_round_manager = get_tree().get_first_node_in_group("round_manager") as RoundManager
	_player = get_tree().get_first_node_in_group("player") as Player
	if _round_manager == null or _player == null:
		push_error("SecretRouteTracker sin RoundManager o Player")
		return
	_round_manager.round_started.connect(_on_round_started)
	_player.damaged.connect(_on_player_damaged)


## true si el círculo que acaba de terminar se hizo sin daño y la ruta no se usó aún.
func is_secret_available() -> bool:
	if _debug_forced:
		return true
	if _used or not _circle_clean or _round_manager == null:
		return false
	if _player != null and _player.is_god_mode():
		return false
	var boss_round: int = _round_manager.get_current_round()
	if boss_round <= 0 or boss_round % ROUNDS_PER_CIRCLE != 0:
		return false
	# Ni Lucifer ni El Vacío (GDD §7.4).
	return boss_round < _round_manager.config.lucifer_round


## Se tomó el rayo rojo: no vuelve a salir en esta partida.
func consume() -> void:
	_used = true
	_circle_clean = false
	_debug_forced = false


## Menú debug: la próxima transición ofrece el rayo rojo (ignora ronda, daño y modo dios).
func debug_force_clean() -> void:
	if OS.is_debug_build():
		_circle_clean = true
		_used = false
		_debug_forced = true


func _on_round_started(round_number: int, _is_boss_round: bool) -> void:
	if round_number <= 1:
		_used = false
	if (round_number - 1) % ROUNDS_PER_CIRCLE == 0:
		_circle_clean = true
	if _player != null and _player.is_god_mode():
		_circle_clean = false


func _on_player_damaged(_amount: float, _source_position: Vector3) -> void:
	_circle_clean = false
