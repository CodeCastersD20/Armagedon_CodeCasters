class_name ScoreBackdrop
extends Control
## Fondo de la pantalla de Score: degradado carmesí, rayos de luz desde arriba (el Cielo),
## brasas que suben, marco dorado doble con adornos y separadores. Todo dibujado por código.

const EMBERS: int = 36
const RAYS: int = 9

@export var accent: Color = Color(0.88, 0.68, 0.3)
@export var top_color: Color = Color(0.16, 0.03, 0.04, 0.97)
@export var bottom_color: Color = Color(0.01, 0.0, 0.01, 0.98)
## Altura (px) del separador bajo el título.
@export var header_line_y: float = 78.0
## Posición X (fracción del ancho) del separador vertical entre columnas.
@export var column_split: float = 0.37

var _start_usec: int = 0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_start_usec = Time.get_ticks_usec()
	# `ScoreScreen` lo activa al mostrarse: oculto no gasta nada.
	set_process(false)
	resized.connect(queue_redraw)


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	var w: float = size.x
	var h: float = size.y
	var t: float = float(Time.get_ticks_usec() - _start_usec) / 1000000.0
	draw_polygon(
		PackedVector2Array([Vector2.ZERO, Vector2(w, 0.0), Vector2(w, h), Vector2(0.0, h)]),
		PackedColorArray([top_color, top_color, bottom_color, bottom_color])
	)
	_draw_rays(w, h, t)
	_draw_embers(w, h, t)
	_draw_frame(w, h)
	_draw_dividers(w, h)


func _draw_rays(w: float, h: float, t: float) -> void:
	var origin := Vector2(w * 0.5, -30.0)
	var light := Color(1.0, 0.85, 0.55, 0.05)
	for i in RAYS:
		var angle: float = lerpf(-0.9, 0.9, float(i) / float(RAYS - 1)) + sin(t * 0.3 + i) * 0.04
		var spread: float = 0.05 + 0.02 * sin(t * 0.7 + float(i) * 1.7)
		var length: float = h * 1.4
		var a := origin + Vector2(sin(angle - spread), cos(angle - spread)) * length
		var b := origin + Vector2(sin(angle + spread), cos(angle + spread)) * length
		draw_colored_polygon(PackedVector2Array([origin, a, b]), light)


func _draw_embers(w: float, h: float, t: float) -> void:
	for i in EMBERS:
		var seed_x: float = fposmod(float(i) * 0.6180339 + 0.13, 1.0)
		var speed: float = 12.0 + fposmod(float(i) * 7.31, 1.0) * 22.0
		var y: float = h - fposmod(t * speed + float(i) * 37.0, h + 20.0)
		var x: float = seed_x * w + sin(t * 1.3 + float(i)) * 6.0
		var life: float = clampf(y / h, 0.0, 1.0)
		var ember := Color(1.0, 0.45 + 0.3 * life, 0.15, 0.25 + 0.5 * life)
		var side: float = 1.0 if i % 3 else 2.0
		draw_rect(Rect2(Vector2(x, y).floor(), Vector2(side, side)), ember)


func _draw_frame(w: float, h: float) -> void:
	var outer := Rect2(5.0, 5.0, w - 10.0, h - 10.0)
	var inner := Rect2(9.0, 9.0, w - 18.0, h - 18.0)
	draw_rect(outer, accent, false, 2.0)
	draw_rect(inner, Color(accent, 0.45), false, 1.0)
	for corner in [Vector2(5, 5), Vector2(w - 5, 5), Vector2(5, h - 5), Vector2(w - 5, h - 5)]:
		_diamond(corner, 7.0, accent)
		_diamond(corner, 3.0, Color(0.7, 0.1, 0.1))
	for x in [w * 0.25, w * 0.75]:
		_diamond(Vector2(x, 5.0), 3.0, accent)
		_diamond(Vector2(x, h - 5.0), 3.0, accent)


func _draw_dividers(w: float, h: float) -> void:
	var y: float = header_line_y
	var faded := Color(accent, 0.0)
	draw_polyline_colors(
		PackedVector2Array([Vector2(40.0, y), Vector2(w * 0.5, y), Vector2(w - 40.0, y)]),
		PackedColorArray([faded, accent, faded]),
		1.0
	)
	_diamond(Vector2(w * 0.5, y), 5.0, accent)
	_diamond(Vector2(w * 0.5, y), 2.0, Color(0.7, 0.1, 0.1))
	var x: float = w * column_split
	draw_polyline_colors(
		PackedVector2Array([Vector2(x, y + 14.0), Vector2(x, h * 0.6), Vector2(x, h - 44.0)]),
		PackedColorArray([faded, Color(accent, 0.6), faded]),
		1.0
	)


func _diamond(center: Vector2, radius: float, color: Color) -> void:
	draw_colored_polygon(
		PackedVector2Array(
			[
				center + Vector2(0.0, -radius),
				center + Vector2(radius, 0.0),
				center + Vector2(0.0, radius),
				center + Vector2(-radius, 0.0),
			]
		),
		color
	)
