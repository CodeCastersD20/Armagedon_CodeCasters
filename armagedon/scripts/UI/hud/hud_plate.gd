class_name HudPlate
extends PanelContainer
## Placa de esquinas cortadas con borde dorado y púas arriba: marco gótico dibujado por código.

@export var fill_color: Color = Color(0.06, 0.03, 0.04, 0.85)
@export var border_color: Color = Color(0.85, 0.65, 0.3)
@export var chamfer: float = 5.0
@export var spikes: bool = true
@export var padding: float = 8.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var empty := StyleBoxEmpty.new()
	empty.set_content_margin_all(padding + chamfer * 0.5)
	add_theme_stylebox_override("panel", empty)
	resized.connect(queue_redraw)


func _draw() -> void:
	var w: float = size.x
	var h: float = size.y
	var c: float = chamfer
	var pts := PackedVector2Array(
		[
			Vector2(c, 0.0),
			Vector2(w - c, 0.0),
			Vector2(w, c),
			Vector2(w, h - c),
			Vector2(w - c, h),
			Vector2(c, h),
			Vector2(0.0, h - c),
			Vector2(0.0, c),
		]
	)
	draw_colored_polygon(pts, fill_color)
	var closed := pts.duplicate()
	closed.append(pts[0])
	draw_polyline(closed, border_color, 2.0)
	if spikes:
		var cx: float = w * 0.5
		draw_colored_polygon(
			PackedVector2Array([Vector2(cx - 5.0, 0.0), Vector2(cx + 5.0, 0.0), Vector2(cx, -6.0)]),
			border_color
		)
		for x in [c, w - c]:
			draw_colored_polygon(
				PackedVector2Array(
					[Vector2(x - 2.0, 0.0), Vector2(x + 2.0, 0.0), Vector2(x, -3.0)]
				),
				border_color
			)
