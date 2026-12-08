class_name ScoreRankEmblem
extends Control
## Emblema del rango final: rombo con doble borde (dorado y color del rango), púas y halo
## de rayos que gira despacio. La letra es un Label hijo (lo crea `ScoreScreen`).

@export var accent: Color = Color(0.88, 0.68, 0.3)
@export var rank_color: Color = Color.WHITE
@export var fill_color: Color = Color(0.08, 0.02, 0.03, 0.95)

var _start_usec: int = 0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_start_usec = Time.get_ticks_usec()
	# `ScoreScreen` lo activa al mostrarse: oculto no gasta nada.
	set_process(false)
	resized.connect(_on_resized)


func set_rank_color(color: Color) -> void:
	rank_color = color
	queue_redraw()


func _on_resized() -> void:
	pivot_offset = size * 0.5
	queue_redraw()


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	var c: Vector2 = size * 0.5
	var r: float = minf(size.x, size.y) * 0.5
	var t: float = float(Time.get_ticks_usec() - _start_usec) / 1000000.0
	var halo := Color(rank_color, 0.16)
	for i in 12:
		var angle: float = t * 0.35 + TAU * float(i) / 12.0
		var tip := c + Vector2.from_angle(angle) * r * 1.05
		var side := Vector2.from_angle(angle + PI * 0.5) * r * 0.07
		draw_colored_polygon(PackedVector2Array([c + side, tip, c - side]), halo)
	var body: float = r * 0.78
	_rhombus(c, body + 4.0, accent)
	_rhombus(c, body + 1.0, fill_color)
	_rhombus_outline(c, body - 4.0, rank_color, 2.0)
	for dir in [Vector2.UP, Vector2.RIGHT, Vector2.DOWN, Vector2.LEFT]:
		var base: Vector2 = c + dir * (body + 4.0)
		var tip: Vector2 = c + dir * (body + 14.0)
		var side: Vector2 = Vector2(-dir.y, dir.x) * 4.0
		draw_colored_polygon(PackedVector2Array([base + side, tip, base - side]), accent)


func _rhombus(c: Vector2, radius: float, color: Color) -> void:
	draw_colored_polygon(_points(c, radius), color)


func _rhombus_outline(c: Vector2, radius: float, color: Color, width: float) -> void:
	var pts := _points(c, radius)
	pts.append(pts[0])
	draw_polyline(pts, color, width)


func _points(c: Vector2, radius: float) -> PackedVector2Array:
	return PackedVector2Array(
		[
			c + Vector2(0.0, -radius),
			c + Vector2(radius, 0.0),
			c + Vector2(0.0, radius),
			c + Vector2(-radius, 0.0),
		]
	)
