class_name HudStyleData
extends Resource
## Estilo centralizado del HUD gótico (#88): colores, tipografía, texturas y StyleBoxes
## intercambiables para cambiar el arte final sin tocar posiciones ni lógica de señales.

enum PowersAnchor { BOTTOM_CENTER, BOTTOM_LEFT, BOTTOM_RIGHT }

const DEFAULT_ICON_AMMO: Texture2D = preload("res://assets/icons/hud/icon_ammo.png")
const DEFAULT_ICON_SHARD: Texture2D = preload("res://assets/icons/hud/icon_shard.png")
const DEFAULT_ICON_ROUND: Texture2D = preload("res://assets/icons/hud/icon_round.png")
const DEFAULT_ICON_GUN: Texture2D = preload("res://assets/icons/hud/icon_gun.png")
const DEFAULT_ICON_MELEE: Texture2D = preload("res://assets/icons/hud/icon_melee.png")
const DEFAULT_PANEL_IRON: Texture2D = preload("res://assets/ui/shop/panel_wood_iron.png")
const DEFAULT_BTN_IRON: Texture2D = preload("res://assets/ui/shop/btn_iron.png")
const DEFAULT_PENTAGRAM: Texture2D = preload("res://assets/ui/pause/blood_pentagram.png")
const COMPACT_PANEL_SCALE: float = 0.62
const COMPACT_BTN_SCALE: float = 0.55

static var _compact_panel_cache: Dictionary = {}
static var _compact_btn_cache: Dictionary = {}

@export var display_name: String = ""

@export_group("Imágenes")
@export var show_icons: bool = false
@export var show_captions: bool = true
@export var icon_size: int = 16

@export_group("Texturas Intercambiables")
## Dejar vacío para usar el sprite pixel-art procedural por defecto (HudPixelArt).
@export var orb_under_texture: Texture2D
@export var orb_progress_texture: Texture2D
@export var orb_over_texture: Texture2D
@export var faith_under_texture: Texture2D
@export var faith_progress_texture: Texture2D
@export var faith_over_texture: Texture2D
@export var stamina_under_texture: Texture2D
@export var stamina_progress_texture: Texture2D
@export var stamina_over_texture: Texture2D
@export var iron_plate_texture: Texture2D
@export var ability_slot_texture: Texture2D
@export var ability_chain_texture: Texture2D
@export var score_watermark_texture: Texture2D
@export_range(0.0, 1.0, 0.05) var score_watermark_alpha: float = 0.18
@export var icon_faith_cross: Texture2D
@export var icon_stamina_chevron: Texture2D
@export var icon_weapon_gun: Texture2D
@export var icon_weapon_sword: Texture2D
@export var icon_weapon_scythe: Texture2D
@export var icon_ammo: Texture2D
@export var icon_shard: Texture2D
@export var icon_round: Texture2D

@export_group("StyleBoxes (Opcionales)")
## Si se asignan en el inspector, sustituyen directamente el StyleBox generado de las texturas.
@export var combat_plate_style: StyleBox
@export var ability_dock_style: StyleBox
@export var ability_slot_style: StyleBox

@export_group("Habilidades (barra de poderes)")
@export var powers_anchor: PowersAnchor = PowersAnchor.BOTTOM_CENTER
@export_range(0.4, 1.5, 0.05) var powers_scale: float = 1.0
## Separación extra sobre el borde inferior, en píxeles.
@export var powers_extra_bottom: float = 0.0
## Fichas claras heredadas (desactivado en el HUD gótico de hierro y cadenas).
@export var powers_tiles: bool = false

@export_group("Colores")
@export var color_main: Color = Color(1.0, 0.69, 0.0)
@export var color_low: Color = Color(1.0, 0.2, 0.1)
@export var color_faith: Color = Color(0.35, 0.6, 1.0)
@export var color_dim: Color = Color(1.0, 1.0, 1.0, 0.18)
@export var color_bg: Color = Color(0.0, 0.0, 0.0, 0.45)
@export var color_outline: Color = Color(0.0, 0.0, 0.0, 0.8)
## Dorado / acento de marcos y emblemas.
@export var color_accent: Color = Color(0.85, 0.65, 0.3)
@export var bar_slant: float = 6.0

@export_group("Tipografía")
## Fuente de todos los textos del HUD (vacío = fuente del proyecto + `font_numbers`).
@export var font_text: Font
## Escala de tamaño para `font_text` (cada fuente pixel tiene distinto tamaño óptico).
@export var font_text_scale: float = 1.0
## Fuente de los números grandes (vacío = la fuente por defecto del proyecto).
@export var font_numbers: Font
@export var font_big: int = 40
@export var font_small: int = 14
@export var outline_size: int = 3

## Fracción de vida por debajo de la cual el número de vida usa `color_low`.
@export_range(0.0, 1.0) var low_health_ratio: float = 0.25
@export var margin: int = 8

@export_group("Textos")
@export var label_round: String = "RONDA"
@export var label_shards: String = "ALMAS"
@export var label_score: String = "SCORE"

@export_group("Mira")
@export var show_dot: bool = true
@export var show_cross: bool = true
@export var dot_radius: float = 1.0
@export var cross_gap: float = 1.0
@export var cross_arm: float = 2.0
@export var cross_thickness: float = 2.0
@export var crosshair_color: Color = Color(1.0, 0.95, 0.80, 0.96)
@export var crosshair_cardinal_color: Color = Color(0.68, 0.10, 0.10, 0.84)
@export var crosshair_outline_color: Color = Color(0.02, 0.01, 0.01, 0.92)


## Devuelve la textura personalizada del recurso o el respaldo procedural PSX de HudPixelArt.
func resolve_texture(key: StringName) -> Texture2D:
	var result: Texture2D = null
	match key:
		&"orb_under":
			result = orb_under_texture if orb_under_texture != null else HudPixelArt.get_orb_under()
		&"orb_progress":
			result = (
				orb_progress_texture
				if orb_progress_texture != null
				else HudPixelArt.get_orb_progress()
			)
		&"orb_over":
			result = orb_over_texture if orb_over_texture != null else HudPixelArt.get_orb_over()
		&"faith_under":
			result = (
				faith_under_texture
				if faith_under_texture != null
				else HudPixelArt.get_faith_under()
			)
		&"faith_progress":
			result = (
				faith_progress_texture
				if faith_progress_texture != null
				else HudPixelArt.get_faith_progress()
			)
		&"faith_over":
			result = (
				faith_over_texture if faith_over_texture != null else HudPixelArt.get_faith_over()
			)
		&"stamina_under":
			result = (
				stamina_under_texture
				if stamina_under_texture != null
				else HudPixelArt.get_stamina_under()
			)
		&"stamina_progress":
			result = (
				stamina_progress_texture
				if stamina_progress_texture != null
				else HudPixelArt.get_stamina_progress()
			)
		&"stamina_over":
			result = (
				stamina_over_texture
				if stamina_over_texture != null
				else HudPixelArt.get_stamina_over()
			)
		&"iron_plate":
			result = iron_plate_texture if iron_plate_texture != null else DEFAULT_PANEL_IRON
		&"ability_slot":
			result = (
				ability_slot_texture
				if ability_slot_texture != null
				else HudPixelArt.get_slot_frame_texture()
			)
		&"ability_chain":
			result = (
				ability_chain_texture
				if ability_chain_texture != null
				else HudPixelArt.get_chain_divider_texture()
			)
		&"score_watermark":
			result = (
				score_watermark_texture if score_watermark_texture != null else DEFAULT_PENTAGRAM
			)
		&"faith_cross":
			result = (
				icon_faith_cross if icon_faith_cross != null else HudPixelArt.get_faith_cross_icon()
			)
		&"stamina_chevron":
			result = (
				icon_stamina_chevron
				if icon_stamina_chevron != null
				else HudPixelArt.get_stamina_chevron_icon()
			)
		&"gun":
			result = icon_weapon_gun if icon_weapon_gun != null else DEFAULT_ICON_GUN
		&"melee":
			result = icon_weapon_sword if icon_weapon_sword != null else DEFAULT_ICON_MELEE
		&"scythe":
			result = (
				icon_weapon_scythe if icon_weapon_scythe != null else HudPixelArt.get_scythe_icon()
			)
		&"ammo":
			result = icon_ammo if icon_ammo != null else DEFAULT_ICON_AMMO
		&"shard":
			result = icon_shard if icon_shard != null else DEFAULT_ICON_SHARD
		&"round":
			result = icon_round if icon_round != null else DEFAULT_ICON_ROUND
	return result


## StyleBox 9-slice de hierro y madera para la placa inferior derecha (arma, munición y Esquirlas).
func make_combat_plate_style() -> StyleBox:
	if combat_plate_style != null:
		return combat_plate_style
	var tex: Texture2D = _get_compact_panel_texture(resolve_texture(&"iron_plate"))
	return _make_nine_slice_asym(
		tex,
		Color(0.88, 0.82, 0.80, 0.96),
		32.0,
		10.0,
		32.0,
		10.0,
		14.0,
		14.0,
		10.0,
		10.0,
	)


## StyleBox 9-slice de hierro y madera para el marco centro-inferior de habilidades.
func make_ability_dock_style() -> StyleBox:
	if ability_dock_style != null:
		return ability_dock_style
	var tex: Texture2D = _get_compact_panel_texture(resolve_texture(&"iron_plate"))
	return _make_nine_slice_asym(
		tex,
		Color(0.88, 0.82, 0.82, 0.96),
		32.0,
		10.0,
		32.0,
		10.0,
		12.0,
		12.0,
		9.0,
		9.0,
	)


## StyleBox 9-slice para cada ranura de habilidad (admite tinte según estado).
func make_ability_slot_style(tint: Color) -> StyleBox:
	if ability_slot_style != null:
		var dup: StyleBox = ability_slot_style.duplicate() as StyleBox
		if dup is StyleBoxTexture:
			(dup as StyleBoxTexture).modulate_color = tint
		return dup
	return _make_nine_slice(resolve_texture(&"ability_slot"), tint, 4.0, 0.0, 0.0)


## StyleBox 9-slice con btn_iron.png para las etiquetas de tecla de las habilidades.
func make_key_badge_style(tint: Color) -> StyleBoxTexture:
	var tex: Texture2D = _get_compact_btn_texture(DEFAULT_BTN_IRON)
	return _make_nine_slice_asym(tex, tint, 7.0, 2.0, 7.0, 2.0, 2.0, 2.0, 0.0, 0.0)


## StyleBox 9-slice con btn_iron.png para el recuadro del ícono de arma equipada.
func make_weapon_badge_style() -> StyleBoxTexture:
	var tex: Texture2D = _get_compact_btn_texture(DEFAULT_BTN_IRON)
	return _make_nine_slice_asym(
		tex, Color(0.56, 0.50, 0.50, 0.96), 7.0, 2.0, 7.0, 2.0, 3.0, 3.0, 2.0, 2.0
	)


static func _get_compact_panel_texture(src: Texture2D) -> Texture2D:
	if src == null:
		return DEFAULT_PANEL_IRON
	var key: int = src.get_instance_id()
	if not _compact_panel_cache.has(key):
		_compact_panel_cache[key] = _scale_texture_nearest(src, COMPACT_PANEL_SCALE)
	return _compact_panel_cache[key] as Texture2D


static func _get_compact_btn_texture(src: Texture2D) -> Texture2D:
	if src == null:
		return DEFAULT_BTN_IRON
	var key: int = src.get_instance_id()
	if not _compact_btn_cache.has(key):
		_compact_btn_cache[key] = _scale_texture_nearest(src, COMPACT_BTN_SCALE)
	return _compact_btn_cache[key] as Texture2D


static func _scale_texture_nearest(src: Texture2D, scale_factor: float) -> Texture2D:
	var img: Image = src.get_image()
	if img == null:
		return src
	var copy: Image = img.duplicate() as Image
	if copy.is_compressed() and copy.decompress() != OK:
		return src
	var w: int = maxi(roundi(float(copy.get_width()) * scale_factor), 16)
	var h: int = maxi(roundi(float(copy.get_height()) * scale_factor), 12)
	copy.resize(w, h, Image.INTERPOLATE_NEAREST)
	return ImageTexture.create_from_image(copy)


static func _make_nine_slice(
	tex: Texture2D, mod: Color, margin_px: float, pad_x: float, pad_y: float
) -> StyleBoxTexture:
	var box := StyleBoxTexture.new()
	box.texture = tex
	box.modulate_color = mod
	box.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_TILE
	box.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_TILE
	box.texture_margin_left = margin_px
	box.texture_margin_top = margin_px
	box.texture_margin_right = margin_px
	box.texture_margin_bottom = margin_px
	box.content_margin_left = pad_x
	box.content_margin_right = pad_x
	box.content_margin_top = pad_y
	box.content_margin_bottom = pad_y
	return box


static func _make_nine_slice_asym(
	tex: Texture2D,
	mod: Color,
	tex_l: float,
	tex_t: float,
	tex_r: float,
	tex_b: float,
	pad_l: float,
	pad_r: float,
	pad_t: float,
	pad_b: float,
) -> StyleBoxTexture:
	var box := StyleBoxTexture.new()
	box.texture = tex
	box.modulate_color = mod
	box.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_TILE
	box.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_TILE
	box.texture_margin_left = tex_l
	box.texture_margin_top = tex_t
	box.texture_margin_right = tex_r
	box.texture_margin_bottom = tex_b
	box.content_margin_left = pad_l
	box.content_margin_right = pad_r
	box.content_margin_top = pad_t
	box.content_margin_bottom = pad_b
	return box
