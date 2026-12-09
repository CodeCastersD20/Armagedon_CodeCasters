class_name HudStaminaDividers
extends Control
## Dibuja marcas diagonales finas dentro de la barra única de Estamina para dividirla
## en `max_charges` segmentos iguales sin cubrir el borde de cadena (#88).

const DIVIDER_COLOR := Color(0.086, 0.071, 0.086, 0.88)
const DIVIDER_WIDTH: float = 1.5
const REF_WIDTH: float = 104.0
const REF_HEIGHT: float = 16.0
const INNER_TOP_Y: float = 4.0
const INNER_BOT_Y: float = 12.0
const INNER_LEFT_TOP_X: float = 12.0
const INNER_RIGHT_TOP_X: float = 98.0
const INNER_LEFT_BOT_X: float = 5.0
const INNER_RIGHT_BOT_X: float = 91.0

var _max_charges: int = 3


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


## Actualiza el número de cargas máximas y redibuja solo cuando cambia.
func set_max_charges(charges: int) -> void:
	var clamped: int = maxi(charges, 1)
	if clamped == _max_charges:
		return
	_max_charges = clamped
	queue_redraw()


func get_max_charges() -> int:
	return _max_charges


func _draw() -> void:
	if _max_charges <= 1 or size.x <= 0.0 or size.y <= 0.0:
		return
	var sx: float = size.x / REF_WIDTH
	var sy: float = size.y / REF_HEIGHT
	var y_top: float = INNER_TOP_Y * sy
	var y_bot: float = INNER_BOT_Y * sy
	var left_top: float = INNER_LEFT_TOP_X * sx
	var right_top: float = INNER_RIGHT_TOP_X * sx
	var left_bot: float = INNER_LEFT_BOT_X * sx
	var right_bot: float = INNER_RIGHT_BOT_X * sx
	for i: int in range(1, _max_charges):
		var ratio: float = float(i) / float(_max_charges)
		var x_top: float = lerpf(left_top, right_top, ratio)
		var x_bot: float = lerpf(left_bot, right_bot, ratio)
		draw_line(Vector2(x_top, y_top), Vector2(x_bot, y_bot), DIVIDER_COLOR, DIVIDER_WIDTH)
