class_name PsxPostProcess
extends CanvasLayer
## Aplica los ajustes de data/psx_style.tres. La ventana escala en modo `canvas_items` con la
## resolución interna como tamaño base: la interfaz se dibuja a la resolución real de la
## pantalla (letras finas) y el 3D se renderiza a menor resolución (escalado 3D) y se pixela a
## la resolución interna con dithering en esta capa (−100). El HUD del jugador (capas −120 a
## −101: MainHud, mira, indicador de daño, overlays) va por debajo y se pixela con el 3D; la
## tienda, la pausa y los menús van por encima, en alta resolución.

const MIN_3D_SCALE: float = 0.25

@export var settings: PsxStyleSettings

@onready var _screen: ColorRect = $Dither


func _ready() -> void:
	if settings == null:
		settings = load("res://data/psx_style.tres")
	apply_settings()
	get_window().size_changed.connect(_update_3d_scale)


func _exit_tree() -> void:
	if get_window().size_changed.is_connected(_update_3d_scale):
		get_window().size_changed.disconnect(_update_3d_scale)


func apply_settings() -> void:
	get_window().content_scale_size = settings.internal_resolution
	var material := _screen.material as ShaderMaterial
	material.set_shader_parameter("internal_size", Vector2(settings.internal_resolution))
	material.set_shader_parameter("strength", settings.dither_strength)
	material.set_shader_parameter("color_levels", settings.color_levels)
	set_dither_enabled(settings.dither_enabled)
	_update_3d_scale()


## El pixelado del 3D sigue siempre activo; solo se quita el patrón y la cuantización.
func set_dither_enabled(enabled: bool) -> void:
	settings.dither_enabled = enabled
	var material := _screen.material as ShaderMaterial
	material.set_shader_parameter("dither_enabled", enabled)


## Renderiza el 3D cerca de la resolución interna (ahorro en iGPU, GDD §17) aunque la ventana
## sea más grande; el shader lo pixela después a la resolución interna exacta.
func _update_3d_scale() -> void:
	var window := get_window()
	var height: float = maxf(float(window.size.y), 1.0)
	var target: float = float(settings.internal_resolution.y) / height
	window.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
	window.scaling_3d_scale = clampf(target, MIN_3D_SCALE, 1.0)
