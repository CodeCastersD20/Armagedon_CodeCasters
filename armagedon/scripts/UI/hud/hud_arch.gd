class_name HudArch
extends PanelContainer
## Marco de arco apuntado (ventana gótica) con doble borde y cruz en la punta.

const CURVE_STEPS: int = 8

@export var fill_color: Color = Color(0.06, 0.03, 0.04, 0.88)
@export var border_color: Color = Color(0.85, 0.65, 0.3)
@export var inset_color: Color = Color(0.85, 0.65, 0.3, 0.35)
@export var corner_cut: float = 3.0
@export var side_padding: float = 5.0
@export var top_padding: float = 11.0
@export var bottom_padding: float = 4.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var empty := StyleBoxEmpty.new()
	empty.content_margin_left = side_padding
	empty.content_margin_right = side_padding
	empty.content_margin_top = top_padding
	empty.content_margin_bottom = bottom_padding
	add_theme_stylebox_override("panel", empty)
	resized.connect(queue_redraw)


func _draw() -> void:
	var outline: PackedVector2Array = _arch_points(size.x, size.y)
	draw_colored_polygon(outline, fill_color)
	var closed: PackedVector2Array = outline.duplicate()
	closed.append(outline[0])
	draw_polyline(closed, border_color, 2.0)
	var inner: Array[PackedVector2Array] = Geometry2D.offset_polygon(outline, -3.0)
	if not inner.is_empty():
		var ring: PackedVector2Array = inner[0].duplicate()
		ring.append(inner[0][0])
		draw_polyline(ring, inset_color, 1.0)
	var cx: float = size.x * 0.5
	draw_line(Vector2(cx, -1.0), Vector2(cx, -7.0), border_color, 2.0)
	draw_line(Vector2(cx - 2.5, -4.0), Vector2(cx + 2.5, -4.0), border_color, 2.0)


func _arch_points(w: float, h: float) -> PackedVector2Array:
	var spring: float = minf(h * 0.4, w * 0.9)
	var p0 := Vector2(w, spring)
	var p1 := Vector2(w * 0.97, spring * 0.15)
	var p2 := Vector2(w * 0.5, 0.0)
	var pts := PackedVector2Array()
	pts.append(Vector2(0.0, h - corner_cut))
	pts.append(Vector2(corner_cut, h))
	pts.append(Vector2(w - corner_cut, h))
	pts.append(Vector2(w, h - corner_cut))
	var right := PackedVector2Array()
	for i in range(CURVE_STEPS + 1):
		var t: float = float(i) / float(CURVE_STEPS)
		var a: Vector2 = p0.lerp(p1, t)
		var b: Vector2 = p1.lerp(p2, t)
		right.append(a.lerp(b, t))
	pts.append_array(right)
	for i in range(right.size() - 2, -1, -1):
		pts.append(Vector2(w - right[i].x, right[i].y))
	return pts
