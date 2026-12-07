class_name Crosshair
extends Control
## Mira minimalista pixelada exactamente al centro geométrico de la pantalla (#88):
## punto central blanco/dorado de 2 px con borde negro y 4 marcas cardinales discretas en rojo.

@export var color: Color = Color(1.0, 0.95, 0.80, 0.96)
@export var cardinal_color: Color = Color(0.68, 0.10, 0.10, 0.84)
@export var outline_color: Color = Color(0.02, 0.01, 0.01, 0.92)
## Tamaño del punto central en píxeles (2 = 2x2 centrado exactamente en 640x360).
@export_range(1.0, 8.0, 1.0) var dot_radius: float = 2.0
@export var show_dot: bool = true
@export var show_cross: bool = true
## Largo de cada marca cardinal, en píxeles.
@export_range(1.0, 16.0, 1.0) var arm_length: float = 2.0
## Hueco entre el borde del punto central y cada marca cardinal.
@export_range(1.0, 16.0, 1.0) var gap: float = 3.0
@export_range(1.0, 4.0, 1.0) var thickness: float = 2.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	resized.connect(queue_redraw)


func _draw() -> void:
	var dot_s: float = maxf(roundf(dot_radius), 1.0)
	var dot_x: float = floorf((size.x - dot_s) * 0.5)
	var dot_y: float = floorf((size.y - dot_s) * 0.5)

	if show_cross:
		var t: float = maxf(roundf(thickness), 1.0)
		var arm: float = maxf(roundf(arm_length), 1.0)
		var g: float = maxf(roundf(gap), 1.0)
		var cx: float = floorf((size.x - t) * 0.5)
		var cy: float = floorf((size.y - t) * 0.5)
		var arms: Array[Rect2] = [
			Rect2(Vector2(dot_x + dot_s + g, cy), Vector2(arm, t)),
			Rect2(Vector2(dot_x - g - arm, cy), Vector2(arm, t)),
			Rect2(Vector2(cx, dot_y + dot_s + g), Vector2(t, arm)),
			Rect2(Vector2(cx, dot_y - g - arm), Vector2(t, arm)),
		]
		for rect: Rect2 in arms:
			draw_rect(rect, cardinal_color)

	if show_dot:
		var dot_rect := Rect2(Vector2(dot_x, dot_y), Vector2(dot_s, dot_s))
		if outline_color.a > 0.0:
			draw_rect(dot_rect.grow(1.0), outline_color)
		draw_rect(dot_rect, color)
