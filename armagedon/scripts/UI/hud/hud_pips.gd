class_name HudPips
extends Control
## Cargas de dash: rombos inclinados; el que se está recargando se llena poco a poco.

@export var fill_color: Color = Color(0.96, 0.66, 0.18, 1.0)
@export var recharge_color: Color = Color(0.80, 0.44, 0.12, 0.94)
@export var back_color: Color = Color(0.08, 0.05, 0.04, 0.92)
@export var border_color: Color = Color(0.07, 0.05, 0.06, 0.98)
@export var rim_color: Color = Color(0.36, 0.30, 0.30, 0.72)
@export var pip_size: Vector2 = Vector2(16.0, 7.0)
@export var gap: float = 3.0
@export var slant: float = 4.0

var _count: int = 0
var _value: float = 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


## `count` = cargas máximas; `value` = cargas actuales (con decimales mientras recarga).
func set_values(count: int, value: float) -> void:
	var clamped_count: int = maxi(count, 0)
	if clamped_count == _count and is_equal_approx(value, _value):
		return
	_count = clamped_count
	_value = value
	custom_minimum_size = Vector2(float(_count) * (pip_size.x + gap) - gap + slant, pip_size.y)
	queue_redraw()


func _draw() -> void:
	for i in range(_count):
		var x: float = float(i) * (pip_size.x + gap)
		var fill: float = clampf(_value - float(i), 0.0, 1.0)
		draw_colored_polygon(_shape(x, 1.0), back_color)
		if fill > 0.0:
			var col: Color = fill_color if fill >= 0.999 else recharge_color
			draw_colored_polygon(_shape(x, fill), col)
			if fill >= 0.999 and pip_size.y >= 5.0:
				draw_line(
					Vector2(x + slant + 1.0, 1.5),
					Vector2(x + pip_size.x + slant - 1.0, 1.5),
					Color(1.0, 0.92, 0.62, 0.36),
					1.0
				)
		elif rim_color.a > 0.0:
			draw_line(
				Vector2(x + slant, 1.0), Vector2(x + pip_size.x + slant - 1.0, 1.0), rim_color, 1.0
			)
		var outline := _shape(x, 1.0)
		outline.append(outline[0])
		draw_polyline(outline, border_color, 1.5)


func _shape(x: float, fill: float) -> PackedVector2Array:
	var w: float = pip_size.x
	var h: float = pip_size.y
	var right: float = lerpf(slant, w + slant, fill)
	return PackedVector2Array(
		[
			Vector2(x + slant, 0.0),
			Vector2(x + right, 0.0),
			Vector2(x + maxf(right - slant, 0.0), h),
			Vector2(x, h),
		]
	)
