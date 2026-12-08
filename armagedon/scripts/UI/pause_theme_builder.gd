class_name PauseThemeBuilder
extends RefCounted
## Estética PSX gótica de sangre seca, madera oscura y hierro remachado para Pausa y Opciones (#91).

const TEX_STONE: Texture2D = preload("res://assets/textures/coliseo/tex_wall_03.png")
const TEX_METAL: Texture2D = preload("res://assets/textures/coliseo/tex_metal_01.png")
const TEX_PANEL_IRON: Texture2D = preload("res://assets/ui/shop/panel_wood_iron.png")
const TEX_BTN_IRON: Texture2D = preload("res://assets/ui/shop/btn_iron.png")
const TEX_DIVIDER_SKULLS: Texture2D = preload("res://assets/ui/shop/divider_grate_skulls.png")
const TEX_BLOOD_PENTAGRAM: Texture2D = preload("res://assets/ui/pause/blood_pentagram.png")

const COLOR_BLOOD_BRIGHT := Color(0.92, 0.16, 0.16, 1.0)
const COLOR_BLOOD_ACTIVE := Color(0.75, 0.10, 0.10, 1.0)
const COLOR_BLOOD_DARK := Color(0.38, 0.05, 0.06, 0.98)
const COLOR_BLOOD_WATERMARK := Color(0.65, 0.09, 0.09, 0.18)
const COLOR_IRON_PLATE := Color(0.11, 0.08, 0.09, 0.96)
const COLOR_IRON_HOVER := Color(0.24, 0.06, 0.07, 0.98)
const COLOR_IRON_RIM := Color(0.34, 0.26, 0.27, 1.0)
const COLOR_RAIL_BG := Color(0.07, 0.05, 0.06, 1.0)
const COLOR_BACKDROP_TINT := Color(0.04, 0.015, 0.02, 0.82)

const DIVIDER_HEIGHT: int = 16

static var _grabber_normal: ImageTexture
static var _grabber_highlight: ImageTexture
static var _grabber_disabled: ImageTexture
static var _check_on: ImageTexture
static var _check_off: ImageTexture
static var _divider_small: Texture2D

var panel_frame: StyleBoxTexture
var tab_body: StyleBoxTexture
var tab_selected: StyleBoxFlat
var tab_unselected: StyleBoxFlat
var tab_hovered: StyleBoxFlat
var btn_normal: StyleBoxTexture
var btn_hover: StyleBoxTexture
var btn_pressed: StyleBoxTexture
var btn_disabled: StyleBoxTexture
var combo_normal: StyleBoxFlat
var combo_hover: StyleBoxFlat
var combo_pressed: StyleBoxFlat
var combo_disabled: StyleBoxFlat
var popup_panel: StyleBoxFlat
var popup_hover: StyleBoxFlat
var slider_rail: StyleBoxFlat
var slider_fill: StyleBoxFlat
var slider_fill_hot: StyleBoxFlat
var check_transparent: StyleBoxEmpty


func _init() -> void:
	_ensure_pixel_textures()
	_build_styles()


## Aplica la estética PSX Blood & Iron completa al árbol de PauseMenu.
func apply_to_pause_menu(
	root: Control,
	backdrop: ColorRect,
	panel: PanelContainer,
	main_panel: VBoxContainer,
	settings_panel: VBoxContainer = null,
	unsaved_panel: VBoxContainer = null,
	tabs: TabContainer = null,
) -> void:
	root.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	backdrop.color = COLOR_BACKDROP_TINT
	_attach_stone_and_pentagram_backdrop(root, backdrop)

	panel.custom_minimum_size = Vector2(0.0, 0.0)
	panel.add_theme_stylebox_override("panel", panel_frame)

	var margin := panel.get_node_or_null("Margin") as MarginContainer
	if margin != null:
		margin.add_theme_constant_override("margin_left", 6)
		margin.add_theme_constant_override("margin_right", 6)
		margin.add_theme_constant_override("margin_top", 4)
		margin.add_theme_constant_override("margin_bottom", 4)

	main_panel.custom_minimum_size = Vector2(268.0, 0.0)
	main_panel.add_theme_constant_override("separation", 6)
	_style_title_and_divider(main_panel, 16, "PauseSkullsDivider")
	_style_controls_recursive(main_panel)

	if settings_panel != null and unsaved_panel != null and tabs != null:
		var settings_root: Control = settings_panel.get_parent() as Control
		var bindings_list := (
			tabs.get_node_or_null("ControlsTab/BindingsScroll/BindingsList") as VBoxContainer
		)
		apply_to_settings_panel(
			settings_root if settings_root != null else settings_panel,
			settings_panel,
			unsaved_panel,
			tabs,
			bindings_list,
		)


## Aplica la estética PSX Blood & Iron a SettingsPanel (compartido por Pausa y Menú principal).
func apply_to_settings_panel(
	settings_root: Control,
	main_panel: VBoxContainer,
	unsaved_panel: VBoxContainer,
	tabs: TabContainer,
	bindings_list: VBoxContainer = null,
) -> void:
	settings_root.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	main_panel.custom_minimum_size = Vector2(436.0, 0.0)
	main_panel.add_theme_constant_override("separation", 5)
	unsaved_panel.custom_minimum_size = Vector2(310.0, 0.0)
	unsaved_panel.add_theme_constant_override("separation", 6)

	_style_title_and_divider(main_panel, 14, "SettingsSkullsDivider")
	_style_title_and_divider(unsaved_panel, 13, "UnsavedSkullsDivider")

	_style_tabs(tabs)
	_style_controls_recursive(main_panel)
	_style_controls_recursive(unsaved_panel)
	style_bindings_list(bindings_list)


## Estiliza todas las filas dinámicas de rebinding de controles.
func style_bindings_list(bindings_list: VBoxContainer) -> void:
	if bindings_list == null:
		return
	for row: Node in bindings_list.get_children():
		if row.is_queued_for_deletion() or row.get_child_count() < 2:
			continue
		var lbl := row.get_child(0) as Label
		var btn := row.get_child(1) as Button
		if lbl != null and btn != null:
			style_binding_row(lbl, btn)


## Estiliza los botones dinámicos creados en la lista de rebinding de controles.
func style_binding_row(action_label: Label, key_button: Button) -> void:
	ShopTheme.style_hud_label(action_label, 9, ShopTheme.COLOR_PARCHMENT, 1)
	key_button.custom_minimum_size = Vector2(108.0, 22.0)
	style_iron_button(key_button, 9)


## Estiliza cualquier botón con btn_iron.png en 9-slice y brillo rojo sangre al interactuar.
func style_iron_button(btn: Button, font_size: int = 10) -> void:
	btn.add_theme_stylebox_override("normal", btn_normal)
	btn.add_theme_stylebox_override("hover", btn_hover)
	btn.add_theme_stylebox_override("pressed", btn_pressed)
	btn.add_theme_stylebox_override("focus", btn_hover)
	btn.add_theme_stylebox_override("disabled", btn_disabled)
	btn.add_theme_font_size_override("font_size", font_size)
	btn.add_theme_color_override("font_color", ShopTheme.COLOR_PARCHMENT)
	btn.add_theme_color_override("font_hover_color", Color(1.0, 0.94, 0.86, 1.0))
	btn.add_theme_color_override("font_focus_color", Color(1.0, 0.94, 0.86, 1.0))
	btn.add_theme_color_override("font_pressed_color", ShopTheme.COLOR_FIRE_EMBER)
	btn.add_theme_color_override("font_disabled_color", ShopTheme.COLOR_MUTED_TEXT)
	btn.add_theme_constant_override("outline_size", 2)
	btn.add_theme_color_override("font_outline_color", ShopTheme.COLOR_OUTLINE)


func _build_styles() -> void:
	panel_frame = ShopTheme.make_nine_slice_box(
		TEX_PANEL_IRON,
		Color(0.68, 0.56, 0.56, 0.98),
		52.0,
		16.0,
		52.0,
		16.0,
		16.0,
		12.0,
		16.0,
		12.0
	)
	tab_body = ShopTheme.make_textured_box(TEX_STONE, Color(0.18, 0.12, 0.13, 0.96), 0.0, 8.0, 6.0)

	tab_selected = ShopTheme.make_asym_box(
		COLOR_BLOOD_ACTIVE, COLOR_BLOOD_BRIGHT, 1, 3, 1, 0, 10.0, 3.0, false
	)
	tab_unselected = ShopTheme.make_asym_box(
		COLOR_IRON_PLATE, COLOR_IRON_RIM, 1, 1, 1, 0, 10.0, 3.0, false
	)
	tab_hovered = ShopTheme.make_asym_box(
		COLOR_IRON_HOVER, COLOR_BLOOD_ACTIVE, 1, 2, 1, 0, 10.0, 3.0, false
	)

	btn_normal = ShopTheme.make_nine_slice_box(
		TEX_BTN_IRON, Color(0.84, 0.80, 0.80, 1.0), 13.0, 4.0, 13.0, 4.0, 14.0, 2.0, 14.0, 2.0
	)
	btn_hover = ShopTheme.make_nine_slice_box(
		TEX_BTN_IRON, Color(1.32, 0.44, 0.38, 1.0), 13.0, 4.0, 13.0, 4.0, 14.0, 2.0, 14.0, 2.0
	)
	btn_pressed = ShopTheme.make_nine_slice_box(
		TEX_BTN_IRON, Color(1.05, 0.24, 0.20, 1.0), 13.0, 4.0, 13.0, 4.0, 14.0, 2.0, 14.0, 2.0
	)
	btn_disabled = ShopTheme.make_nine_slice_box(
		TEX_BTN_IRON, Color(0.48, 0.44, 0.45, 0.90), 13.0, 4.0, 13.0, 4.0, 14.0, 2.0, 14.0, 2.0
	)

	combo_normal = ShopTheme.make_box(COLOR_IRON_PLATE, COLOR_IRON_RIM, 2, 6.0, 2.0, false)
	combo_hover = ShopTheme.make_box(COLOR_IRON_HOVER, COLOR_BLOOD_ACTIVE, 2, 6.0, 2.0, false)
	combo_pressed = ShopTheme.make_box(COLOR_BLOOD_DARK, COLOR_BLOOD_BRIGHT, 2, 6.0, 2.0, false)
	combo_disabled = ShopTheme.make_box(
		ShopTheme.COLOR_CHARCOAL, ShopTheme.COLOR_IRON_DIM, 1, 6.0, 2.0, false
	)

	popup_panel = ShopTheme.make_box(
		Color(0.08, 0.05, 0.06, 0.98), COLOR_BLOOD_ACTIVE, 2, 4.0, 4.0, true
	)
	popup_hover = ShopTheme.make_box(COLOR_BLOOD_DARK, COLOR_BLOOD_BRIGHT, 1, 4.0, 2.0, false)

	slider_rail = ShopTheme.make_box(COLOR_RAIL_BG, COLOR_IRON_RIM, 1, 0.0, 3.0, false)
	slider_fill = ShopTheme.make_box(COLOR_BLOOD_ACTIVE, COLOR_BLOOD_DARK, 1, 0.0, 3.0, false)
	slider_fill_hot = ShopTheme.make_box(COLOR_BLOOD_BRIGHT, COLOR_BLOOD_ACTIVE, 1, 0.0, 3.0, false)
	check_transparent = StyleBoxEmpty.new()


func _attach_stone_and_pentagram_backdrop(root: Control, backdrop: ColorRect) -> void:
	if root.get_node_or_null("StoneBackdrop") == null:
		var stone := TextureRect.new()
		stone.name = "StoneBackdrop"
		stone.texture = TEX_STONE
		stone.set_anchors_preset(Control.PRESET_FULL_RECT)
		stone.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		stone.stretch_mode = TextureRect.STRETCH_TILE
		stone.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		stone.self_modulate = Color(0.16, 0.10, 0.11, 0.45)
		stone.mouse_filter = Control.MOUSE_FILTER_IGNORE
		root.add_child(stone)
		root.move_child(stone, backdrop.get_index() + 1)

	if root.get_node_or_null("BloodPentagramWatermark") == null:
		var pentagram := TextureRect.new()
		pentagram.name = "BloodPentagramWatermark"
		pentagram.texture = TEX_BLOOD_PENTAGRAM
		pentagram.set_anchors_preset(Control.PRESET_FULL_RECT)
		pentagram.offset_top = 12.0
		pentagram.offset_bottom = -12.0
		pentagram.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pentagram.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		pentagram.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		pentagram.self_modulate = COLOR_BLOOD_WATERMARK
		pentagram.mouse_filter = Control.MOUSE_FILTER_IGNORE
		root.add_child(pentagram)
		var center_node: Node = root.get_node_or_null("Center")
		if center_node != null:
			root.move_child(pentagram, center_node.get_index())


func _style_title_and_divider(
	container: VBoxContainer, font_size: int, divider_name: String
) -> void:
	var title := container.get_node_or_null("Title") as Label
	if title != null:
		ShopTheme.style_hud_label(title, font_size, ShopTheme.COLOR_PARCHMENT, 2)
		if container.get_node_or_null(divider_name) == null:
			var divider := TextureRect.new()
			divider.name = divider_name
			divider.texture = _divider_small
			divider.custom_minimum_size = Vector2(0.0, float(DIVIDER_HEIGHT))
			divider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			divider.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			divider.stretch_mode = TextureRect.STRETCH_TILE
			divider.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			divider.mouse_filter = Control.MOUSE_FILTER_IGNORE
			container.add_child(divider)
			container.move_child(divider, title.get_index() + 1)


func _style_tabs(tabs: TabContainer) -> void:
	tabs.add_theme_stylebox_override("panel", tab_body)
	tabs.add_theme_stylebox_override("tab_selected", tab_selected)
	tabs.add_theme_stylebox_override("tab_unselected", tab_unselected)
	tabs.add_theme_stylebox_override("tab_hovered", tab_hovered)
	tabs.add_theme_stylebox_override("tab_focus", tab_selected)
	tabs.add_theme_font_size_override("font_size", 9)
	tabs.add_theme_color_override("font_selected_color", ShopTheme.COLOR_PARCHMENT)
	tabs.add_theme_color_override("font_unselected_color", ShopTheme.COLOR_MUTED_TEXT)
	tabs.add_theme_color_override("font_hovered_color", ShopTheme.COLOR_PARCHMENT)
	tabs.add_theme_constant_override("outline_size", 1)
	tabs.add_theme_color_override("font_outline_color", ShopTheme.COLOR_OUTLINE)

	for child: Node in tabs.get_children():
		var vbox := child as VBoxContainer
		if vbox != null:
			vbox.add_theme_constant_override("separation", 5)
	var scroll := tabs.get_node_or_null("ControlsTab/BindingsScroll") as ScrollContainer
	if scroll != null:
		scroll.custom_minimum_size = Vector2(0.0, 96.0)


func _style_controls_recursive(node: Node) -> void:
	if node is HSlider:
		_style_slider(node as HSlider)
	elif node is OptionButton:
		_style_option_button(node as OptionButton)
	elif node is CheckButton:
		_style_rustic_checkbox(node as CheckButton)
	elif node is Button:
		var btn := node as Button
		btn.custom_minimum_size.y = minf(maxf(btn.custom_minimum_size.y, 24.0), 28.0)
		style_iron_button(btn, 10)
	elif node is Label and node.name != "Title":
		var lbl := node as Label
		var is_val: bool = lbl.name == "Value"
		var color: Color = ShopTheme.COLOR_GOLD_BRIGHT if is_val else ShopTheme.COLOR_PARCHMENT
		ShopTheme.style_hud_label(lbl, 9, color, 1)
		if lbl.custom_minimum_size.x >= 120.0:
			lbl.custom_minimum_size.x = 122.0
	for child: Node in node.get_children():
		_style_controls_recursive(child)


func _style_slider(slider: HSlider) -> void:
	slider.custom_minimum_size = Vector2(0.0, 16.0)
	slider.add_theme_stylebox_override("slider", slider_rail)
	slider.add_theme_stylebox_override("grabber_area", slider_fill)
	slider.add_theme_stylebox_override("grabber_area_highlight", slider_fill_hot)
	slider.add_theme_icon_override("grabber", _grabber_normal)
	slider.add_theme_icon_override("grabber_highlight", _grabber_highlight)
	slider.add_theme_icon_override("grabber_disabled", _grabber_disabled)


func _style_option_button(opt: OptionButton) -> void:
	opt.custom_minimum_size = Vector2(0.0, 22.0)
	opt.add_theme_stylebox_override("normal", combo_normal)
	opt.add_theme_stylebox_override("hover", combo_hover)
	opt.add_theme_stylebox_override("pressed", combo_pressed)
	opt.add_theme_stylebox_override("focus", combo_hover)
	opt.add_theme_stylebox_override("disabled", combo_disabled)
	opt.add_theme_font_size_override("font_size", 9)
	opt.add_theme_color_override("font_color", ShopTheme.COLOR_PARCHMENT)
	opt.add_theme_color_override("font_hover_color", Color(1.0, 0.94, 0.86, 1.0))
	opt.add_theme_color_override("font_focus_color", Color(1.0, 0.94, 0.86, 1.0))
	opt.add_theme_color_override("font_disabled_color", ShopTheme.COLOR_MUTED_TEXT)
	opt.add_theme_constant_override("outline_size", 1)
	opt.add_theme_color_override("font_outline_color", ShopTheme.COLOR_OUTLINE)
	var popup: PopupMenu = opt.get_popup()
	if popup != null:
		popup.add_theme_stylebox_override("panel", popup_panel)
		popup.add_theme_stylebox_override("hover", popup_hover)
		popup.add_theme_font_size_override("font_size", 9)
		popup.add_theme_color_override("font_color", ShopTheme.COLOR_PARCHMENT)
		popup.add_theme_color_override("font_hover_color", Color(1.0, 0.94, 0.86, 1.0))


func _style_rustic_checkbox(chk: CheckButton) -> void:
	chk.custom_minimum_size = Vector2(0.0, 22.0)
	chk.alignment = HORIZONTAL_ALIGNMENT_LEFT
	chk.add_theme_stylebox_override("normal", check_transparent)
	chk.add_theme_stylebox_override("hover", check_transparent)
	chk.add_theme_stylebox_override("pressed", check_transparent)
	chk.add_theme_stylebox_override("focus", combo_hover)
	chk.add_theme_stylebox_override("disabled", check_transparent)
	chk.add_theme_icon_override("checked", _check_on)
	chk.add_theme_icon_override("unchecked", _check_off)
	chk.add_theme_icon_override("checked_disabled", _check_on)
	chk.add_theme_icon_override("unchecked_disabled", _check_off)
	chk.add_theme_icon_override("checked_mirrored", _check_on)
	chk.add_theme_icon_override("unchecked_mirrored", _check_off)
	chk.add_theme_font_size_override("font_size", 9)
	chk.add_theme_color_override("font_color", ShopTheme.COLOR_PARCHMENT)


static func _ensure_pixel_textures() -> void:
	if _grabber_normal == null:
		_grabber_normal = _build_diamond_grabber(
			Color(0.36, 0.30, 0.31, 1.0), Color(0.82, 0.14, 0.14, 1.0)
		)
	if _grabber_highlight == null:
		_grabber_highlight = _build_diamond_grabber(
			Color(0.62, 0.48, 0.44, 1.0), Color(1.0, 0.26, 0.18, 1.0)
		)
	if _grabber_disabled == null:
		_grabber_disabled = _build_diamond_grabber(
			Color(0.24, 0.21, 0.22, 1.0), Color(0.36, 0.22, 0.22, 1.0)
		)
	if _check_on == null:
		_check_on = _build_rustic_checkbox_icon(true)
	if _check_off == null:
		_check_off = _build_rustic_checkbox_icon(false)
	if _divider_small == null:
		_divider_small = _build_scaled_divider()


## Genera un remache/rombo pixel-art de hierro con núcleo rojo sangre (11x13 px).
static func _build_diamond_grabber(rim_color: Color, core_color: Color) -> ImageTexture:
	var w: int = 11
	var h: int = 13
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.0, 0.0, 0.0, 0.0))
	var cx: float = 5.0
	var cy: float = 6.0
	for y: int in h:
		for x: int in w:
			var d: float = absf(float(x) - cx) / 5.0 + absf(float(y) - cy) / 6.0
			if d <= 0.45:
				img.set_pixel(x, y, core_color)
			elif d <= 0.78:
				img.set_pixel(x, y, rim_color)
			elif d <= 1.0:
				img.set_pixel(x, y, Color(0.06, 0.04, 0.05, 1.0))
	return ImageTexture.create_from_image(img)


## Genera un check rústico de hierro remachado (14x14 px) con cruz roja/fuego al activarse.
static func _build_rustic_checkbox_icon(checked: bool) -> ImageTexture:
	var s: int = 14
	var img := Image.create(s, s, false, Image.FORMAT_RGBA8)
	var border_dark := Color(0.05, 0.03, 0.04, 1.0)
	var iron := Color(0.36, 0.28, 0.29, 1.0)
	var recess := Color(0.09, 0.06, 0.07, 1.0)
	var crimson := Color(0.88, 0.14, 0.14, 1.0)
	var ember := Color(1.0, 0.48, 0.16, 1.0)
	for y: int in s:
		for x: int in s:
			var edge: int = mini(mini(x, y), mini(s - 1 - x, s - 1 - y))
			if edge == 0:
				img.set_pixel(x, y, border_dark)
			elif edge == 1:
				img.set_pixel(x, y, iron)
			elif edge == 2:
				img.set_pixel(x, y, border_dark)
			else:
				img.set_pixel(x, y, recess)
	if checked:
		for i: int in range(3, s - 3):
			img.set_pixel(i, i, crimson)
			img.set_pixel(i, s - 1 - i, crimson)
			if i > 3:
				img.set_pixel(i - 1, i, crimson)
				img.set_pixel(i, s - i, crimson)
		img.set_pixel(6, 6, ember)
		img.set_pixel(7, 7, ember)
		img.set_pixel(6, 7, ember)
		img.set_pixel(7, 6, ember)
	return ImageTexture.create_from_image(img)


## Escala divider_grate_skulls a 16 px de alto en modo Nearest para encabezados compactos.
static func _build_scaled_divider() -> Texture2D:
	var src_img: Image = TEX_DIVIDER_SKULLS.get_image()
	if src_img == null:
		return TEX_DIVIDER_SKULLS
	var copy: Image = src_img.duplicate() as Image
	if copy.is_compressed() and copy.decompress() != OK:
		return TEX_DIVIDER_SKULLS
	var ratio: float = float(DIVIDER_HEIGHT) / maxf(float(copy.get_height()), 1.0)
	var target_w: int = maxi(roundi(float(copy.get_width()) * ratio), 16)
	copy.resize(target_w, DIVIDER_HEIGHT, Image.INTERPOLATE_NEAREST)
	return ImageTexture.create_from_image(copy)
