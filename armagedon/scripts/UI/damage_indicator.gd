class_name DamageIndicator
extends Control
## Indicador de daño: un arco rojo alrededor de la mira apunta hacia donde está quien pegó
## (se recalcula cada frame con el giro del jugador) y se desvanece. Los golpes sin origen
## (zonas, debug) encienden un anillo completo tenue. Escucha `Player.damaged`.

@export var color: Color = Color(0.9, 0.05, 0.02, 0.95)
@export var outline_color: Color = Color(0.05, 0.0, 0.0, 0.7)
## Distancia del arco al centro de la pantalla, en píxeles.
@export_range(20.0, 160.0, 1.0) var radius: float = 62.0
@export_range(1.0, 12.0, 0.5) var thickness: float = 5.0
## Ancho del arco, en grados.
@export_range(10.0, 120.0, 1.0) var arc_degrees: float = 46.0
## Segundos que tarda en desvanecerse cada golpe.
@export_range(0.2, 4.0, 0.05) var lifetime: float = 1.3
## Golpes simultáneos como máximo (el más viejo se reemplaza).
@export_range(1, 12, 1) var max_hits: int = 6
## Golpes a menos de estos grados de uno activo lo refrescan en vez de añadir otro arco.
@export_range(0.0, 90.0, 1.0) var merge_degrees: float = 20.0

var _player: Player
## Cada golpe: {"source": Vector3, "age": float}.
var _hits: Array[Dictionary] = []


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	set_process(false)
	_connect_player.call_deferred()


func _exit_tree() -> void:
	if is_instance_valid(_player) and _player.damaged.is_connected(_on_player_damaged):
		_player.damaged.disconnect(_on_player_damaged)


func _connect_player() -> void:
	_player = get_tree().get_first_node_in_group("player") as Player
	if _player == null:
		return
	_player.damaged.connect(_on_player_damaged)


func _on_player_damaged(_amount: float, source_position: Vector3) -> void:
	if source_position != Vector3.INF:
		var angle: float = _screen_angle(source_position)
		for hit in _hits:
			var src: Vector3 = hit["source"]
			if src == Vector3.INF:
				continue
			if absf(angle_difference(angle, _screen_angle(src))) <= deg_to_rad(merge_degrees):
				hit["source"] = source_position
				hit["age"] = 0.0
				_start()
				return
	if _hits.size() >= max_hits:
		_hits.pop_front()
	_hits.append({"source": source_position, "age": 0.0})
	_start()


func _start() -> void:
	set_process(true)
	queue_redraw()


func _process(delta: float) -> void:
	for i in range(_hits.size() - 1, -1, -1):
		_hits[i]["age"] = float(_hits[i]["age"]) + delta
		if float(_hits[i]["age"]) >= lifetime:
			_hits.remove_at(i)
	if _hits.is_empty() or not is_instance_valid(_player):
		_hits.clear()
		set_process(false)
	queue_redraw()


## Ángulo en pantalla hacia el origen del golpe: 0 = delante (arriba), positivo = derecha.
func _screen_angle(source: Vector3) -> float:
	var to_source: Vector3 = source - _player.global_position
	var basis_now: Basis = _player.global_basis
	var ahead: float = to_source.dot(-basis_now.z)
	var right: float = to_source.dot(basis_now.x)
	return atan2(right, ahead)


func _draw() -> void:
	if not is_instance_valid(_player):
		return
	var center: Vector2 = size * 0.5
	var half: float = deg_to_rad(arc_degrees) * 0.5
	for hit in _hits:
		var fade: float = 1.0 - float(hit["age"]) / maxf(lifetime, 0.01)
		var src: Vector3 = hit["source"]
		var tint := Color(color, color.a * fade)
		var dark := Color(outline_color, outline_color.a * fade)
		if src == Vector3.INF:
			tint.a *= 0.45
			draw_arc(center, radius, 0.0, TAU, 48, tint, thickness * 0.6)
			continue
		# draw_arc mide desde +X en sentido horario (Y hacia abajo): arriba = -PI/2.
		var mid: float = _screen_angle(src) - PI * 0.5
		draw_arc(center, radius, mid - half, mid + half, 16, dark, thickness + 2.0)
		draw_arc(center, radius, mid - half, mid + half, 16, tint, thickness)
		# Punta hacia afuera para que se lea la dirección de un vistazo.
		var dir := Vector2(cos(mid), sin(mid))
		var side := Vector2(-dir.y, dir.x)
		var base: Vector2 = center + dir * (radius + thickness * 0.5)
		var tip: Vector2 = center + dir * (radius + thickness * 2.4)
		var points := PackedVector2Array(
			[base + side * thickness * 1.4, tip, base - side * thickness * 1.4]
		)
		draw_colored_polygon(points, tint)
