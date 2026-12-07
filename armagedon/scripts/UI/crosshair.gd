class_name Crosshair
extends Control
## Mira minimalista pixel-perfect al centro geométrico de la pantalla, sin fondo (#88).

@export var color: Color = Color(0.98, 0.94, 0.84, 0.92)
## Sin fondo por defecto (alfa 0). Subir alfa solo si se desea contorno explícito.
@export var outline_color: Color = Color(0.0, 0.0, 0.0, 0.0)
## Tamaño del píxel central (1.0 = 1×1 px exacto).
@export_range(1.0, 8.0, 1.0) var dot_radius: float = 1.0
@export var show_dot: bool = true
@export var show_cross: bool = true
## Largo de cada brazo de la cruz diminuta, en píxeles.
@export_range(1.0, 20.0, 1.0) var arm_length: float = 2.0
## Hueco entre el centro y cada brazo, en píxeles.
@export_range(0.0, 16.0, 1.0) var gap: float = 1.0
@export_range(1.0, 4.0, 1.0) var thickness: float = 1.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	resized.connect(queue_redraw)


func _draw() -> void:
	var t: float = maxf(roundf(thickness), 1.0)
	var cx: float = floorf((size.x - t) * 0.5)
	var cy: float = floorf((size.y - t) * 0.5)
	var g: float = roundf(gap)
	var arm: float = maxf(roundf(arm_length), 1.0)

	if show_cross:
		var arms: Array[Rect2] = [
			Rect2(Vector2(cx + t + g, cy), Vector2(arm, t)),
			Rect2(Vector2(cx - g - arm, cy), Vector2(arm, t)),
			Rect2(Vector2(cx, cy + t + g), Vector2(t, arm)),
			Rect2(Vector2(cx, cy - g - arm), Vector2(t, arm)),
		]
		if outline_color.a > 0.0:
			for rect: Rect2 in arms:
				draw_rect(rect.grow(1.0), outline_color)
		for rect: Rect2 in arms:
			draw_rect(rect, color)

	if show_dot:
		var dot_s: float = maxf(roundf(dot_radius), 1.0)
		var dot_rect := Rect2(
			Vector2(floorf((size.x - dot_s) * 0.5), floorf((size.y - dot_s) * 0.5)),
			Vector2(dot_s, dot_s),
		)
		if outline_color.a > 0.0:
			draw_rect(dot_rect.grow(1.0), outline_color)
		draw_rect(dot_rect, color)
