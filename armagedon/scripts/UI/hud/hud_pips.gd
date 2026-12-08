class_name HudPips
extends Control
## Cargas de dash: rombos inclinados; el que se está recargando se llena poco a poco.

@export var fill_color: Color = Color(0.88, 0.68, 0.3)
@export var back_color: Color = Color(0.0, 0.0, 0.0, 0.55)
@export var border_color: Color = Color(0.0, 0.0, 0.0, 0.9)
@export var pip_size: Vector2 = Vector2(16.0, 7.0)
@export var gap: float = 3.0
@export var slant: float = 4.0

var _count: int = 0
var _value: float = 0.0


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
			draw_colored_polygon(_shape(x, fill), fill_color)
		var outline := _shape(x, 1.0)
		outline.append(outline[0])
		draw_polyline(outline, border_color, 1.0)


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
