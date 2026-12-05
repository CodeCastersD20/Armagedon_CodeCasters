class_name HudEmblem
extends Control
## Emblema de halo: anillo dorado con púas y un arco interior que muestra la vida.

const RAY_COUNT: int = 12

@export var ring_color: Color = Color(0.85, 0.65, 0.3)
@export var core_color: Color = Color(0.05, 0.02, 0.03, 0.92)
@export var fill_color: Color = Color(0.85, 0.12, 0.1)
@export var back_color: Color = Color(0.25, 0.05, 0.05, 0.8)

var _ratio: float = 1.0


func set_ratio(value: float) -> void:
	var clamped: float = clampf(value, 0.0, 1.0)
	if not is_equal_approx(clamped, _ratio):
		_ratio = clamped
		queue_redraw()


func set_fill_color(color: Color) -> void:
	if fill_color != color:
		fill_color = color
		queue_redraw()


func _draw() -> void:
	var center: Vector2 = size * 0.5
	var radius: float = minf(size.x, size.y) * 0.5 - 6.0
	draw_circle(center, radius, core_color)
	draw_arc(center, radius - 3.0, 0.0, TAU, 40, back_color, 3.0)
	if _ratio > 0.0:
		draw_arc(center, radius - 3.0, -PI * 0.5, -PI * 0.5 + TAU * _ratio, 40, fill_color, 3.0)
	draw_arc(center, radius, 0.0, TAU, 40, ring_color, 2.0)
	for i in range(RAY_COUNT):
		var angle: float = TAU * float(i) / float(RAY_COUNT) - PI * 0.5
		var dir := Vector2(cos(angle), sin(angle))
		var long_ray: bool = i % 3 == 0
		var tip: float = radius + (6.0 if long_ray else 3.0)
		var side := Vector2(-dir.y, dir.x) * (2.0 if long_ray else 1.5)
		draw_colored_polygon(
			PackedVector2Array(
				[
					center + dir * (radius + 1.0) + side,
					center + dir * tip,
					center + dir * (radius + 1.0) - side
				]
			),
			ring_color
		)
