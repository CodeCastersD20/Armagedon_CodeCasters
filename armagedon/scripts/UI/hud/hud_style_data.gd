class_name HudStyleData
extends Resource
## Estilo visual del HUD (colores, tamaños, textos y mira). La distribución la decide `layout`.

enum Layout { CLASSIC, CORNER_BOXES, FLOATING, THIN_BARS, HALO, VOLT }
enum PowersAnchor { BOTTOM_CENTER, BOTTOM_LEFT, BOTTOM_RIGHT }

@export var display_name: String = ""
@export var layout: Layout = Layout.CORNER_BOXES

@export_group("Imágenes")
@export var show_icons: bool = false
@export var show_captions: bool = true
@export var icon_size: int = 16
## Marco 9-slice para los paneles (vacío = caja plana con `color_bg`).
@export var panel_texture: Texture2D
@export var panel_texture_margin: int = 6

@export_group("Habilidades (barra de poderes)")
@export var powers_anchor: PowersAnchor = PowersAnchor.BOTTOM_CENTER
@export_range(0.4, 1.5, 0.05) var powers_scale: float = 1.0
## Separación extra sobre el borde inferior, en píxeles.
@export var powers_extra_bottom: float = 0.0
## Fichas claras con la tecla debajo (estilo Overwatch) en vez de las cajas oscuras.
@export var powers_tiles: bool = false

@export_group("Colores")
@export var color_main: Color = Color(1.0, 0.69, 0.0)
@export var color_low: Color = Color(1.0, 0.2, 0.1)
@export var color_faith: Color = Color(0.35, 0.6, 1.0)
@export var color_dim: Color = Color(1.0, 1.0, 1.0, 0.18)
@export var color_bg: Color = Color(0.0, 0.0, 0.0, 0.45)
@export var color_border: Color = Color(0.0, 0.0, 0.0, 0.0)
@export var color_outline: Color = Color(0.0, 0.0, 0.0, 0.8)
## Dorado / acento de marcos y emblemas.
@export var color_accent: Color = Color(0.85, 0.65, 0.3)
@export var bar_slant: float = 6.0

@export_group("Tipografía")
## Fuente de los números grandes (vacío = la fuente por defecto del proyecto).
@export var font_numbers: Font
@export var font_big: int = 40
@export var font_small: int = 14
@export var outline_size: int = 3

## Fracción de vida por debajo de la cual el número de vida usa `color_low`.
@export_range(0.0, 1.0) var low_health_ratio: float = 0.25
@export var margin: int = 24

@export_group("Textos")
@export var label_health: String = "VIDA"
@export var label_faith: String = "FE"
@export var label_ammo: String = "MUNICION"
@export var label_dash: String = "DASH"
@export var label_round: String = "RONDA"
@export var label_shards: String = "ALMAS"

@export_group("Mira")
@export var show_dot: bool = true
@export var show_cross: bool = false
@export var dot_radius: float = 2.0
@export var cross_gap: float = 4.0
@export var cross_arm: float = 8.0
@export var cross_thickness: float = 2.0
@export var crosshair_color: Color = Color(1.0, 1.0, 1.0, 0.9)
