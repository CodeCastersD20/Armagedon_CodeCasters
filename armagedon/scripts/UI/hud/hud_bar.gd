class_name HudBar
extends Control
## Barra en paralelogramo (inclinada) con estela de daño y separadores opcionales.
## Se dibuja por código en resolución nativa: sin texturas, no se ve borrosa al escalar.

const TRAIL_DELAY: float = 0.35
const TRAIL_SECONDS: float = 0.35

@export var fill_color: Color = Color(0.85, 0.12, 0.1)
@export var back_color: Color = Color(0.0, 0.0, 0.0, 0.55)
@export var trail_color: Color = Color(1.0, 0.85, 0.6, 0.9)
@export var border_color: Color = Color(0.07, 0.05, 0.06, 0.98)
@export var rim_color: Color = Color(0.38, 0.34, 0.35, 0.85)
@export var highlight_color: Color = Color(0.86, 0.96, 1.0, 0.30)
## Inclinación de los lados, en píxeles (0 = rectángulo).
@export var slant: float = 6.0
## Divide la barra en este número de tramos (0 = continua).
@export var segments: int = 0

var _ratio: float = 1.0
var _trail: float = 1.0
var _tween: Tween


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func set_ratio(value: float) -> void:
	var clamped: float = clampf(value, 0.0, 1.0)
	if is_equal_approx(clamped, _ratio):
		return
	var dropped: bool = clamped < _ratio
	_ratio = clamped
	if _tween != null:
		_tween.kill()
	if dropped:
		_tween = create_tween().set_ignore_time_scale(true)
		_tween.tween_interval(TRAIL_DELAY)
		_tween.tween_method(_set_trail, _trail, _ratio, TRAIL_SECONDS)
	else:
		_trail = _ratio
	queue_redraw()


## Fija la estela al valor actual (sin animación): para el estado inicial.
func snap() -> void:
	if _tween != null:
		_tween.kill()
	_trail = _ratio
	queue_redraw()


func set_fill_color(color: Color) -> void:
	if fill_color != color:
		fill_color = color
		queue_redraw()


func _set_trail(value: float) -> void:
	_trail = value
	queue_redraw()


func _draw() -> void:
	var w: float = size.x
	var h: float = size.y
	var sl: float = minf(slant, w * 0.5)
	draw_colored_polygon(_slice(w, h, sl, 1.0), back_color)
	if _trail > _ratio:
		draw_colored_polygon(_slice(w, h, sl, _trail), trail_color)
	if _ratio > 0.0:
		draw_colored_polygon(_slice(w, h, sl, _ratio), fill_color)
		var fill_x: float = lerpf(sl, w, _ratio)
		if fill_x - sl > 2.0 and h >= 5.0:
			draw_line(
				Vector2(sl + 1.0, 2.0),
				Vector2(maxf(fill_x - 1.0, sl + 1.0), 2.0),
				highlight_color,
				1.0
			)
	for i in range(1, segments):
		var xt: float = lerpf(sl, w, float(i) / float(segments))
		draw_line(Vector2(xt, 0.0), Vector2(xt - sl, h), border_color, 2.0)
	if rim_color.a > 0.0:
		draw_line(Vector2(sl, 1.0), Vector2(w - 1.0, 1.0), rim_color, 1.0)
	var outline := PackedVector2Array(
		[Vector2(sl, 0.0), Vector2(w, 0.0), Vector2(w - sl, h), Vector2(0.0, h), Vector2(sl, 0.0)]
	)
	draw_polyline(outline, border_color, 1.5)


func _slice(w: float, h: float, sl: float, ratio: float) -> PackedVector2Array:
	var xt: float = lerpf(sl, w, ratio)
	return PackedVector2Array(
		[Vector2(sl, 0.0), Vector2(xt, 0.0), Vector2(maxf(xt - sl, 0.0), h), Vector2(0.0, h)]
	)
