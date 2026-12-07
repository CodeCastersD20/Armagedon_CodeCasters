class_name ShopTheme
extends RefCounted
## Paleta y fábricas de estilos PSX / Dark Gothic Infernal compartidas por la Épica #9.

const COLOR_OBSIDIAN_SHOP := Color(0.051, 0.039, 0.051, 0.92)
const COLOR_OBSIDIAN_HUD := Color(0.051, 0.039, 0.051, 0.80)
const COLOR_OBSIDIAN_EMPTY := Color(0.051, 0.039, 0.051, 0.45)
const COLOR_PANEL_SECONDARY := Color(0.090, 0.067, 0.086, 0.96)
const COLOR_PANEL_HOVER := Color(0.155, 0.102, 0.122, 0.98)
const COLOR_PANEL_PRESSED := Color(0.210, 0.118, 0.130, 1.0)
const COLOR_PANEL_DISABLED := Color(0.059, 0.043, 0.059, 0.84)
const COLOR_IRON_BORDER := Color(0.227, 0.165, 0.196, 1.0)
const COLOR_IRON_DIM := Color(0.175, 0.128, 0.152, 0.72)
const COLOR_IRON_DARK := Color(0.118, 0.094, 0.106, 1.0)
const COLOR_IRON_RIVET := Color(0.325, 0.259, 0.278, 1.0)
const COLOR_GOLD := Color(0.831, 0.635, 0.298, 1.0)
const COLOR_GOLD_BRIGHT := Color(0.953, 0.784, 0.365, 1.0)
const COLOR_CRIMSON := Color(0.769, 0.169, 0.192, 1.0)
const COLOR_CRIMSON_BG := Color(0.275, 0.068, 0.086, 0.96)
const COLOR_CRIMSON_HOVER := Color(0.390, 0.095, 0.115, 0.98)
const COLOR_AMBER := Color(0.902, 0.545, 0.188, 1.0)
const COLOR_FIRE_GLOW := Color(1.0, 0.486, 0.141, 1.0)
const COLOR_FIRE_EMBER := Color(0.957, 0.620, 0.196, 1.0)
const COLOR_EMBER_CORE := Color(1.0, 0.855, 0.392, 1.0)
const COLOR_EMBER_SHADOW := Color(1.0, 0.349, 0.055, 0.85)
const COLOR_EMBER_DIM := Color(0.561, 0.369, 0.184, 0.88)
const COLOR_CHARCOAL := Color(0.094, 0.078, 0.094, 0.96)
const COLOR_PARCHMENT := Color(0.945, 0.875, 0.745, 1.0)
const COLOR_ICON_UNAFFORDABLE := Color(0.66, 0.58, 0.56, 0.92)
const COLOR_ICON_CONSUMED := Color(0.54, 0.49, 0.49, 0.86)
const COLOR_SPECTRAL_CYAN := Color(0.306, 0.804, 0.769, 1.0)
const COLOR_CYAN_BG := Color(0.065, 0.165, 0.180, 0.92)
const COLOR_BONE_TEXT := Color(0.937, 0.902, 0.847, 1.0)
const COLOR_MUTED_TEXT := Color(0.549, 0.490, 0.522, 1.0)
const COLOR_SUCCESS := Color(0.455, 0.835, 0.515, 1.0)
const COLOR_BACKDROP := Color(0.03, 0.01, 0.02, 0.72)
const COLOR_SHADOW := Color(0.0, 0.0, 0.0, 0.75)
const COLOR_OUTLINE := Color(0.0, 0.0, 0.0, 0.90)
const COLOR_COOLDOWN_OVERLAY := Color(0.03, 0.02, 0.04, 0.64)


## Crea un StyleBoxFlat retro PSX sin esquinas redondeadas y con sombra dura opcional.
static func make_box(
	bg: Color,
	border: Color,
	border_width: int = 2,
	pad_x: float = 6.0,
	pad_y: float = 4.0,
	with_shadow: bool = true
) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = bg
	box.border_color = border
	box.set_border_width_all(border_width)
	box.set_corner_radius_all(0)
	box.anti_aliasing = false
	box.content_margin_left = pad_x
	box.content_margin_right = pad_x
	box.content_margin_top = pad_y
	box.content_margin_bottom = pad_y
	if with_shadow:
		box.shadow_color = COLOR_SHADOW
		box.shadow_size = 3
		box.shadow_offset = Vector2(2.0, 2.0)
	return box


## Crea un StyleBoxFlat con grosores de borde independientes (bisel/acento direccional).
static func make_asym_box(
	bg: Color,
	border: Color,
	left_w: int,
	top_w: int,
	right_w: int,
	bottom_w: int,
	pad_x: float = 6.0,
	pad_y: float = 4.0,
	with_shadow: bool = true
) -> StyleBoxFlat:
	var box := make_box(bg, border, 0, pad_x, pad_y, with_shadow)
	box.border_width_left = left_w
	box.border_width_top = top_w
	box.border_width_right = right_w
	box.border_width_bottom = bottom_w
	return box


## Crea un StyleBoxTexture 9-slice PSX con márgenes independientes de textura y contenido.
static func make_nine_slice_box(
	tex: Texture2D,
	modulate: Color,
	tex_l: float,
	tex_t: float,
	tex_r: float,
	tex_b: float,
	pad_l: float,
	pad_t: float,
	pad_r: float,
	pad_b: float
) -> StyleBoxTexture:
	var box := StyleBoxTexture.new()
	box.texture = tex
	box.modulate_color = modulate
	box.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_TILE
	box.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_TILE
	box.texture_margin_left = tex_l
	box.texture_margin_top = tex_t
	box.texture_margin_right = tex_r
	box.texture_margin_bottom = tex_b
	box.content_margin_left = pad_l
	box.content_margin_top = pad_t
	box.content_margin_right = pad_r
	box.content_margin_bottom = pad_b
	return box


## Crea un StyleBoxTexture PSX en modo TILE con modulación y márgenes de 9-slice opcionales.
static func make_textured_box(
	tex: Texture2D, modulate: Color, tex_margin: float = 0.0, pad_x: float = 6.0, pad_y: float = 4.0
) -> StyleBoxTexture:
	var box := StyleBoxTexture.new()
	box.texture = tex
	box.modulate_color = modulate
	box.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_TILE
	box.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_TILE
	box.texture_margin_left = tex_margin
	box.texture_margin_right = tex_margin
	box.texture_margin_top = tex_margin
	box.texture_margin_bottom = tex_margin
	box.content_margin_left = pad_x
	box.content_margin_right = pad_x
	box.content_margin_top = pad_y
	box.content_margin_bottom = pad_y
	return box


## Aplica fuente, color y contorno negro grueso a un texto de HUD sobre escena 3D.
static func style_hud_label(
	label: Label, font_size: int, color: Color, outline_size: int = 2
) -> void:
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_constant_override("outline_size", outline_size)
	label.add_theme_color_override("font_outline_color", COLOR_OUTLINE)


## Construye una cinta compacta de aviso con recuadro keycap a la izquierda y acción a la derecha.
static func make_prompt_ribbon(
	key_text: String,
	action_text: String,
	key_bg: Color,
	key_border: Color,
	key_color: Color,
	ribbon_border: Color,
	font_size: int = 10
) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var panel_box: StyleBoxFlat = make_box(COLOR_OBSIDIAN_HUD, ribbon_border, 2, 7.0, 4.0, true)
	panel.add_theme_stylebox_override("panel", panel_box)

	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 7)
	panel.add_child(row)

	var keycap := PanelContainer.new()
	keycap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	keycap.custom_minimum_size = Vector2(18.0, 18.0)
	keycap.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var key_box: StyleBoxFlat = make_box(key_bg, key_border, 2, 4.0, 1.0, false)
	keycap.add_theme_stylebox_override("panel", key_box)
	row.add_child(keycap)

	var key_label := Label.new()
	key_label.text = key_text
	key_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	key_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	key_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	style_hud_label(key_label, font_size, key_color, 2)
	keycap.add_child(key_label)

	var action_label := Label.new()
	action_label.name = "ActionLabel"
	action_label.text = action_text
	action_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	action_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	style_hud_label(action_label, font_size, COLOR_BONE_TEXT, 2)
	row.add_child(action_label)
	return panel


## Aplica `font_theme` a cada `Control` hijo directo de `layer` (p. ej. un `CanvasLayer`).
static func apply_font_to_layer(layer: Node, font_theme: Theme, size_scale: float) -> void:
	for child: Node in layer.get_children():
		var ctrl := child as Control
		if ctrl != null:
			apply_font_theme(ctrl, font_theme, size_scale)


## Asigna `font_theme` a `root` y escala los tamaños de fuente de todo su subárbol.
## Guarda el tamaño base en metadatos para poder re-escalar sin acumular.
static func apply_font_theme(root: Control, font_theme: Theme, size_scale: float) -> void:
	root.theme = font_theme
	_scale_font_sizes(root, maxf(size_scale, 0.5))


static func _scale_font_sizes(node: Node, size_scale: float) -> void:
	if node is RichTextLabel:
		var rtl := node as RichTextLabel
		if rtl.has_theme_font_size_override("normal_font_size") or rtl.has_meta("_base_normal_fs"):
			if not rtl.has_meta("_base_normal_fs"):
				rtl.set_meta("_base_normal_fs", rtl.get_theme_font_size("normal_font_size"))
			var base_ns: int = int(rtl.get_meta("_base_normal_fs"))
			rtl.add_theme_font_size_override(
				"normal_font_size", roundi(float(base_ns) * size_scale)
			)
	elif node is Control:
		var ctrl := node as Control
		if ctrl.has_theme_font_size_override("font_size") or ctrl.has_meta("_base_fs"):
			if not ctrl.has_meta("_base_fs"):
				ctrl.set_meta("_base_fs", ctrl.get_theme_font_size("font_size"))
			var base_fs: int = int(ctrl.get_meta("_base_fs"))
			ctrl.add_theme_font_size_override("font_size", roundi(float(base_fs) * size_scale))
	for child: Node in node.get_children():
		_scale_font_sizes(child, size_scale)
