class_name ShopCardBuilder
extends RefCounted
## Construye y actualiza los widgets visuales del Altar del Mercante Anónimo (#78).

const PANEL_WIDTH: float = 608.0
const ICON_SIZE: float = 48.0
const ALWAYS_CARD_HEIGHT: float = 54.0
const RANDOM_CARD_HEIGHT: float = 82.0
const BUY_BTN_HEIGHT: float = 18.0
const CATEGORY_BAR_HEIGHT: float = 3.0

const HEX_GOLD: String = "#f3c85d"
const HEX_CYAN: String = "#4ecdc4"
const HEX_CRIMSON: String = "#e85a5e"
const HEX_BONE: String = "#efe6d8"
const HEX_MUTED: String = "#8c7d85"

var _style_altar_outer: StyleBoxFlat
var _style_altar_inner: StyleBoxFlat
var _style_vitals_hp: StyleBoxFlat
var _style_vitals_faith: StyleBoxFlat
var _style_shards_badge: StyleBoxFlat
var _style_card_normal: StyleBoxFlat
var _style_card_disabled: StyleBoxFlat
var _style_icon_frame: StyleBoxFlat
var _style_icon_frame_disabled: StyleBoxFlat
var _style_relic_normal: StyleBoxFlat
var _style_relic_hover: StyleBoxFlat
var _style_relic_pressed: StyleBoxFlat
var _style_relic_focus: StyleBoxFlat
var _style_relic_disabled: StyleBoxFlat
var _style_buy_normal: StyleBoxFlat
var _style_buy_hover: StyleBoxFlat
var _style_buy_pressed: StyleBoxFlat
var _style_buy_focus: StyleBoxFlat
var _style_buy_disabled: StyleBoxFlat
var _style_close_normal: StyleBoxFlat
var _style_close_hover: StyleBoxFlat
var _style_next_normal: StyleBoxFlat
var _style_next_hover: StyleBoxFlat
var _style_next_pressed: StyleBoxFlat


func _init() -> void:
	_init_styles()


## Construye el contenedor del altar, encabezado, contenedores de oferta y pie.
func build_altar_shell(parent: Node, on_close: Callable, on_next_round: Callable) -> Dictionary:
	var backdrop := ColorRect.new()
	backdrop.name = "Backdrop"
	backdrop.color = ShopTheme.COLOR_BACKDROP
	backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	parent.add_child(backdrop)

	var center := CenterContainer.new()
	center.name = "Center"
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_PASS
	backdrop.add_child(center)

	var panel := PanelContainer.new()
	panel.name = "ShopPanel"
	panel.custom_minimum_size = Vector2(PANEL_WIDTH, 0.0)
	panel.add_theme_stylebox_override("panel", _style_altar_outer)
	center.add_child(panel)

	var outer_vbox := VBoxContainer.new()
	outer_vbox.add_theme_constant_override("separation", 0)
	panel.add_child(outer_vbox)

	var top_crimson := ColorRect.new()
	top_crimson.color = ShopTheme.COLOR_CRIMSON
	top_crimson.custom_minimum_size = Vector2(0.0, 3.0)
	top_crimson.mouse_filter = Control.MOUSE_FILTER_IGNORE
	outer_vbox.add_child(top_crimson)

	var top_gold := ColorRect.new()
	top_gold.color = ShopTheme.COLOR_GOLD
	top_gold.custom_minimum_size = Vector2(0.0, 1.0)
	top_gold.mouse_filter = Control.MOUSE_FILTER_IGNORE
	outer_vbox.add_child(top_gold)

	var inner_frame := PanelContainer.new()
	inner_frame.add_theme_stylebox_override("panel", _style_altar_inner)
	outer_vbox.add_child(inner_frame)

	var root_vbox := VBoxContainer.new()
	root_vbox.add_theme_constant_override("separation", 3)
	inner_frame.add_child(root_vbox)

	var header_refs: Dictionary = _build_header(root_vbox)
	root_vbox.add_child(_create_divider())
	root_vbox.add_child(_create_section_label("CONSUMIBLES DE DESCANSO", ShopTheme.COLOR_GOLD))

	var always_container := HBoxContainer.new()
	always_container.name = "AlwaysContainer"
	always_container.add_theme_constant_override("separation", 8)
	root_vbox.add_child(always_container)

	root_vbox.add_child(_create_section_label("OFERTAS DEL ALTAR", ShopTheme.COLOR_CRIMSON))

	var random_grid := GridContainer.new()
	random_grid.name = "RandomGrid"
	random_grid.columns = 2
	random_grid.add_theme_constant_override("h_separation", 8)
	random_grid.add_theme_constant_override("v_separation", 5)
	root_vbox.add_child(random_grid)

	var footer_refs: Dictionary = _build_footer(root_vbox, on_close, on_next_round)
	var refs: Dictionary = {
		"subtitle_label": header_refs["subtitle_label"],
		"health_label": header_refs["health_label"],
		"faith_label": header_refs["faith_label"],
		"balance_label": header_refs["balance_label"],
		"always_container": always_container,
		"random_grid": random_grid,
		"close_button": footer_refs["close_button"],
		"next_round_button": footer_refs["next_round_button"],
	}
	return refs


## Construye una tarjeta compacta estilo reliquia para consumibles (Vida / Fe).
func create_relic_card(item: Resource, on_pressed: Callable) -> Dictionary:
	var btn := Button.new()
	btn.focus_mode = Control.FOCUS_ALL
	btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn.custom_minimum_size = Vector2(0.0, ALWAYS_CARD_HEIGHT)
	btn.text = ""
	_apply_relic_styles(btn)
	btn.pressed.connect(on_pressed)

	var inner := MarginContainer.new()
	inner.set_anchors_preset(Control.PRESET_FULL_RECT)
	inner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	inner.add_theme_constant_override("margin_left", 6)
	inner.add_theme_constant_override("margin_right", 8)
	inner.add_theme_constant_override("margin_top", 2)
	inner.add_theme_constant_override("margin_bottom", 2)
	btn.add_child(inner)

	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 7)
	inner.add_child(row)

	var icon_frame := _create_framed_icon()
	var icon_rect := icon_frame.get_node("IconRect") as TextureRect
	row.add_child(icon_frame)

	var info_col := VBoxContainer.new()
	info_col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	info_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info_col.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	info_col.add_theme_constant_override("separation", 1)
	row.add_child(info_col)

	var name_label := Label.new()
	name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	name_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	ShopTheme.style_hud_label(name_label, 9, ShopTheme.COLOR_BONE_TEXT, 1)
	info_col.add_child(name_label)

	var stat_label := Label.new()
	stat_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ShopTheme.style_hud_label(stat_label, 10, ShopTheme.COLOR_GOLD_BRIGHT, 1)
	info_col.add_child(stat_label)

	var price_label := Label.new()
	price_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	price_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	price_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	ShopTheme.style_hud_label(price_label, 11, ShopTheme.COLOR_GOLD_BRIGHT, 2)
	row.add_child(price_label)

	var entry: Dictionary = {
		"root": btn,
		"item": item,
		"is_always": true,
		"button": btn,
		"icon_frame": icon_frame,
		"icon_rect": icon_rect,
		"name_label": name_label,
		"stat_label": stat_label,
		"price_label": price_label,
	}
	return entry


## Construye una tarjeta de oferta sorteada con franja de categoría, pips y botón de compra.
func create_random_card(item: Resource, on_pressed: Callable) -> Dictionary:
	var card := PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.custom_minimum_size = Vector2(0.0, RANDOM_CARD_HEIGHT)
	card.add_theme_stylebox_override("panel", _style_card_normal)

	var card_vbox := VBoxContainer.new()
	card_vbox.add_theme_constant_override("separation", 0)
	card.add_child(card_vbox)

	var stripe := ColorRect.new()
	stripe.color = _get_category_color(item)
	stripe.custom_minimum_size = Vector2(0.0, CATEGORY_BAR_HEIGHT)
	stripe.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card_vbox.add_child(stripe)

	var body_margin := MarginContainer.new()
	body_margin.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body_margin.add_theme_constant_override("margin_left", 6)
	body_margin.add_theme_constant_override("margin_right", 6)
	body_margin.add_theme_constant_override("margin_top", 3)
	body_margin.add_theme_constant_override("margin_bottom", 4)
	card_vbox.add_child(body_margin)

	var body_vbox := VBoxContainer.new()
	body_vbox.add_theme_constant_override("separation", 3)
	body_margin.add_child(body_vbox)

	var top_row := HBoxContainer.new()
	top_row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	top_row.add_theme_constant_override("separation", 6)
	body_vbox.add_child(top_row)

	var icon_frame := _create_framed_icon()
	var icon_rect := icon_frame.get_node("IconRect") as TextureRect
	top_row.add_child(icon_frame)

	var text_col := VBoxContainer.new()
	text_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text_col.size_flags_vertical = Control.SIZE_EXPAND_FILL
	text_col.add_theme_constant_override("separation", 1)
	top_row.add_child(text_col)

	var head_row := HBoxContainer.new()
	head_row.add_theme_constant_override("separation", 4)
	text_col.add_child(head_row)

	var name_label := Label.new()
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	ShopTheme.style_hud_label(name_label, 9, ShopTheme.COLOR_BONE_TEXT, 1)
	head_row.add_child(name_label)

	var pips_label := Label.new()
	pips_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	ShopTheme.style_hud_label(pips_label, 8, ShopTheme.COLOR_GOLD_BRIGHT, 1)
	head_row.add_child(pips_label)

	var desc_label := RichTextLabel.new()
	desc_label.bbcode_enabled = true
	desc_label.fit_content = false
	desc_label.scroll_active = false
	desc_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	desc_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	desc_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	desc_label.add_theme_font_size_override("normal_font_size", 8)
	desc_label.add_theme_color_override("default_color", ShopTheme.COLOR_BONE_TEXT)
	text_col.add_child(desc_label)

	var buy_btn := Button.new()
	buy_btn.focus_mode = Control.FOCUS_ALL
	buy_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	buy_btn.custom_minimum_size = Vector2(0.0, BUY_BTN_HEIGHT)
	buy_btn.add_theme_font_size_override("font_size", 9)
	buy_btn.add_theme_constant_override("outline_size", 1)
	buy_btn.add_theme_color_override("font_outline_color", ShopTheme.COLOR_OUTLINE)
	_apply_buy_styles(buy_btn)
	buy_btn.pressed.connect(on_pressed)
	body_vbox.add_child(buy_btn)

	var entry: Dictionary = {
		"root": card,
		"card": card,
		"stripe": stripe,
		"item": item,
		"is_always": false,
		"button": buy_btn,
		"icon_frame": icon_frame,
		"icon_rect": icon_rect,
		"name_label": name_label,
		"pips_label": pips_label,
		"desc_label": desc_label,
	}
	return entry


## Refresca estado visual, precio e ícono color/gris de un botón de consumible.
func refresh_relic_card(entry: Dictionary, price: int, affordable: bool) -> void:
	var item := entry["item"] as Resource
	var btn := entry["button"] as Button
	var icon_frame := entry["icon_frame"] as PanelContainer
	var icon_rect := entry["icon_rect"] as TextureRect
	var name_label := entry["name_label"] as Label
	var stat_label := entry["stat_label"] as Label
	var price_label := entry["price_label"] as Label

	btn.disabled = not affordable
	name_label.text = get_item_name(item).to_upper()
	var title_color: Color = ShopTheme.COLOR_BONE_TEXT if affordable else ShopTheme.COLOR_MUTED_TEXT
	name_label.add_theme_color_override("font_color", title_color)

	stat_label.text = _format_consumable_delta(item)
	var stat_color: Color = _get_consumable_accent(item)
	if not affordable:
		stat_color = ShopTheme.COLOR_MUTED_TEXT
	stat_label.add_theme_color_override("font_color", stat_color)

	price_label.text = "◆ %d" % price
	var price_color: Color = ShopTheme.COLOR_GOLD_BRIGHT if affordable else ShopTheme.COLOR_CRIMSON
	price_label.add_theme_color_override("font_color", price_color)

	var icon_tex: Texture2D = get_item_icon(item, affordable)
	icon_rect.texture = icon_tex
	icon_frame.visible = icon_tex != null
	var frame_style: StyleBoxFlat = _style_icon_frame if affordable else _style_icon_frame_disabled
	icon_frame.add_theme_stylebox_override("panel", frame_style)


## Refresca estado visual, pips, descripción BBCode, botón e ícono de una oferta sorteada.
func refresh_random_card(
	entry: Dictionary, price: int, affordable: bool, already_bought: bool, maxed: bool
) -> void:
	var item := entry["item"] as Resource
	var card := entry["card"] as PanelContainer
	var stripe := entry["stripe"] as ColorRect
	var btn := entry["button"] as Button
	var icon_frame := entry["icon_frame"] as PanelContainer
	var icon_rect := entry["icon_rect"] as TextureRect
	var name_label := entry["name_label"] as Label
	var pips_label := entry["pips_label"] as Label
	var desc_label := entry["desc_label"] as RichTextLabel

	var can_buy: bool = not already_bought and not maxed and affordable
	btn.disabled = not can_buy
	var card_style: StyleBoxFlat = _style_card_normal if can_buy else _style_card_disabled
	card.add_theme_stylebox_override("panel", card_style)
	var cat_color: Color = _get_category_color(item)
	stripe.color = cat_color if can_buy else ShopTheme.COLOR_IRON_DIM

	name_label.text = get_item_name(item).to_upper()
	var title_color: Color = ShopTheme.COLOR_BONE_TEXT if can_buy else ShopTheme.COLOR_MUTED_TEXT
	name_label.add_theme_color_override("font_color", title_color)

	pips_label.text = _format_level_pips(item)
	pips_label.visible = not pips_label.text.is_empty()
	var pips_color: Color = ShopTheme.COLOR_GOLD_BRIGHT if can_buy else ShopTheme.COLOR_MUTED_TEXT
	pips_label.add_theme_color_override("font_color", pips_color)

	desc_label.text = _format_effect_bbcode(item, can_buy)

	if already_bought:
		btn.text = "COMPRADO"
		btn.add_theme_color_override("font_disabled_color", ShopTheme.COLOR_SUCCESS)
	elif maxed:
		btn.text = "NIVEL MÁXIMO"
		btn.add_theme_color_override("font_disabled_color", ShopTheme.COLOR_MUTED_TEXT)
	elif not affordable:
		btn.text = "◆ %d · SIN ESQUIRLAS" % price
		btn.add_theme_color_override("font_disabled_color", ShopTheme.COLOR_CRIMSON)
	else:
		btn.text = "COMPRAR · ◆ %d" % price
		btn.add_theme_color_override("font_color", ShopTheme.COLOR_GOLD_BRIGHT)
		btn.add_theme_color_override("font_hover_color", ShopTheme.COLOR_BONE_TEXT)

	var icon_tex: Texture2D = get_item_icon(item, can_buy)
	icon_rect.texture = icon_tex
	icon_frame.visible = icon_tex != null
	var frame_style: StyleBoxFlat = _style_icon_frame if can_buy else _style_icon_frame_disabled
	icon_frame.add_theme_stylebox_override("panel", frame_style)


func get_item_name(item: Resource) -> String:
	if item is UpgradeData:
		return (item as UpgradeData).nombre
	if item is FaithPowerData:
		return (item as FaithPowerData).nombre
	if item is ShopWeaponData:
		return (item as ShopWeaponData).nombre
	return ""


func get_item_price(item: Resource) -> int:
	if item is UpgradeData:
		return maxi((item as UpgradeData).precio, 0)
	if item is FaithPowerData:
		return maxi((item as FaithPowerData).precio_tienda, 0)
	if item is ShopWeaponData:
		return maxi((item as ShopWeaponData).precio_tienda, 0)
	return 0


func get_item_icon(item: Resource, enabled: bool) -> Texture2D:
	var color_tex: Texture2D = null
	var gray_tex: Texture2D = null
	if item is UpgradeData:
		var upgrade := item as UpgradeData
		color_tex = upgrade.icon
		gray_tex = upgrade.icon_disabled
	elif item is FaithPowerData:
		var power := item as FaithPowerData
		color_tex = power.icon
		gray_tex = power.icon_disabled
	elif item is ShopWeaponData:
		var weapon := item as ShopWeaponData
		color_tex = weapon.icon
		gray_tex = weapon.icon_disabled
	if enabled:
		return color_tex if color_tex != null else gray_tex
	return gray_tex if gray_tex != null else color_tex


func _init_styles() -> void:
	_style_altar_outer = ShopTheme.make_box(
		ShopTheme.COLOR_OBSIDIAN_SHOP, ShopTheme.COLOR_IRON_BORDER, 2, 0.0, 0.0, true
	)
	_style_altar_outer.shadow_size = 4
	_style_altar_outer.shadow_offset = Vector2(3.0, 3.0)
	_style_altar_inner = ShopTheme.make_box(
		Color(0.0, 0.0, 0.0, 0.0), ShopTheme.COLOR_IRON_DIM, 1, 10.0, 6.0, false
	)
	_style_vitals_hp = ShopTheme.make_asym_box(
		ShopTheme.COLOR_PANEL_SECONDARY, ShopTheme.COLOR_CRIMSON, 3, 1, 1, 1, 6.0, 2.0, false
	)
	_style_vitals_faith = ShopTheme.make_asym_box(
		ShopTheme.COLOR_PANEL_SECONDARY, ShopTheme.COLOR_SPECTRAL_CYAN, 3, 1, 1, 1, 6.0, 2.0, false
	)
	_style_shards_badge = ShopTheme.make_box(
		ShopTheme.COLOR_PANEL_SECONDARY, ShopTheme.COLOR_GOLD, 2, 8.0, 2.0, true
	)
	_style_card_normal = ShopTheme.make_box(
		ShopTheme.COLOR_PANEL_SECONDARY, ShopTheme.COLOR_IRON_BORDER, 2, 0.0, 0.0, true
	)
	_style_card_disabled = ShopTheme.make_box(
		ShopTheme.COLOR_PANEL_DISABLED, ShopTheme.COLOR_IRON_DIM, 2, 0.0, 0.0, false
	)
	_style_icon_frame = ShopTheme.make_box(
		ShopTheme.COLOR_OBSIDIAN_SHOP, ShopTheme.COLOR_GOLD, 1, 0.0, 0.0, false
	)
	_style_icon_frame_disabled = ShopTheme.make_box(
		ShopTheme.COLOR_OBSIDIAN_SHOP, ShopTheme.COLOR_IRON_DIM, 1, 0.0, 0.0, false
	)
	_style_relic_normal = ShopTheme.make_box(
		ShopTheme.COLOR_PANEL_SECONDARY, ShopTheme.COLOR_IRON_BORDER, 2, 0.0, 0.0, true
	)
	_style_relic_hover = ShopTheme.make_box(
		ShopTheme.COLOR_PANEL_HOVER, ShopTheme.COLOR_GOLD, 2, 0.0, 0.0, true
	)
	_style_relic_pressed = ShopTheme.make_box(
		ShopTheme.COLOR_PANEL_PRESSED, ShopTheme.COLOR_GOLD_BRIGHT, 2, 0.0, 0.0, false
	)
	_style_relic_focus = ShopTheme.make_box(
		ShopTheme.COLOR_PANEL_HOVER, ShopTheme.COLOR_GOLD_BRIGHT, 2, 0.0, 0.0, true
	)
	_style_relic_disabled = ShopTheme.make_box(
		ShopTheme.COLOR_PANEL_DISABLED, ShopTheme.COLOR_IRON_DIM, 2, 0.0, 0.0, false
	)
	_style_buy_normal = ShopTheme.make_box(
		ShopTheme.COLOR_OBSIDIAN_SHOP, ShopTheme.COLOR_GOLD, 1, 6.0, 1.0, false
	)
	_style_buy_hover = ShopTheme.make_box(
		ShopTheme.COLOR_PANEL_HOVER, ShopTheme.COLOR_GOLD_BRIGHT, 2, 6.0, 1.0, false
	)
	_style_buy_pressed = ShopTheme.make_box(
		ShopTheme.COLOR_CRIMSON_BG, ShopTheme.COLOR_GOLD_BRIGHT, 2, 6.0, 1.0, false
	)
	_style_buy_focus = ShopTheme.make_box(
		ShopTheme.COLOR_PANEL_HOVER, ShopTheme.COLOR_GOLD_BRIGHT, 2, 6.0, 1.0, false
	)
	_style_buy_disabled = ShopTheme.make_box(
		ShopTheme.COLOR_OBSIDIAN_EMPTY, ShopTheme.COLOR_IRON_DIM, 1, 6.0, 1.0, false
	)
	_style_close_normal = ShopTheme.make_box(
		ShopTheme.COLOR_PANEL_SECONDARY, ShopTheme.COLOR_IRON_BORDER, 2, 8.0, 2.0, true
	)
	_style_close_hover = ShopTheme.make_box(
		ShopTheme.COLOR_PANEL_HOVER, ShopTheme.COLOR_GOLD, 2, 8.0, 2.0, true
	)
	_style_next_normal = ShopTheme.make_box(
		ShopTheme.COLOR_CRIMSON_BG, ShopTheme.COLOR_GOLD, 2, 10.0, 2.0, true
	)
	_style_next_hover = ShopTheme.make_box(
		ShopTheme.COLOR_CRIMSON_HOVER, ShopTheme.COLOR_GOLD_BRIGHT, 2, 10.0, 2.0, true
	)
	_style_next_pressed = ShopTheme.make_box(
		ShopTheme.COLOR_CRIMSON, ShopTheme.COLOR_GOLD_BRIGHT, 2, 10.0, 2.0, false
	)


func _build_header(parent: VBoxContainer) -> Dictionary:
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 8)
	parent.add_child(header)

	var title_col := VBoxContainer.new()
	title_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_col.add_theme_constant_override("separation", -1)
	header.add_child(title_col)

	var title := Label.new()
	title.text = "MERCANTE ANÓNIMO"
	ShopTheme.style_hud_label(title, 13, ShopTheme.COLOR_GOLD_BRIGHT, 2)
	title_col.add_child(title)

	var subtitle_label := Label.new()
	subtitle_label.text = "ALTAR DEL DESCANSO"
	ShopTheme.style_hud_label(subtitle_label, 8, ShopTheme.COLOR_SPECTRAL_CYAN, 1)
	title_col.add_child(subtitle_label)

	var vitals_row := HBoxContainer.new()
	vitals_row.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	vitals_row.add_theme_constant_override("separation", 5)
	header.add_child(vitals_row)

	var hp_pill := PanelContainer.new()
	hp_pill.add_theme_stylebox_override("panel", _style_vitals_hp)
	vitals_row.add_child(hp_pill)

	var health_label := Label.new()
	health_label.text = "VIDA --/--"
	ShopTheme.style_hud_label(health_label, 9, ShopTheme.COLOR_BONE_TEXT, 1)
	hp_pill.add_child(health_label)

	var faith_pill := PanelContainer.new()
	faith_pill.add_theme_stylebox_override("panel", _style_vitals_faith)
	vitals_row.add_child(faith_pill)

	var faith_label := Label.new()
	faith_label.text = "FE --/--"
	ShopTheme.style_hud_label(faith_label, 9, ShopTheme.COLOR_SPECTRAL_CYAN, 1)
	faith_pill.add_child(faith_label)

	var shards_badge := PanelContainer.new()
	shards_badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	shards_badge.add_theme_stylebox_override("panel", _style_shards_badge)
	header.add_child(shards_badge)

	var shards_row := HBoxContainer.new()
	shards_row.add_theme_constant_override("separation", 4)
	shards_badge.add_child(shards_row)

	var glyph := Label.new()
	glyph.text = "◆"
	ShopTheme.style_hud_label(glyph, 12, ShopTheme.COLOR_GOLD_BRIGHT, 2)
	shards_row.add_child(glyph)

	var balance_label := Label.new()
	balance_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	ShopTheme.style_hud_label(balance_label, 12, ShopTheme.COLOR_BONE_TEXT, 2)
	shards_row.add_child(balance_label)

	return {
		"subtitle_label": subtitle_label,
		"health_label": health_label,
		"faith_label": faith_label,
		"balance_label": balance_label,
	}


func _build_footer(
	parent: VBoxContainer, on_close: Callable, on_next_round: Callable
) -> Dictionary:
	var footer := HBoxContainer.new()
	footer.add_theme_constant_override("separation", 8)
	parent.add_child(footer)

	var close_button := Button.new()
	close_button.name = "CloseButton"
	close_button.text = "[ESC] SALIR"
	close_button.focus_mode = Control.FOCUS_ALL
	close_button.custom_minimum_size = Vector2(96.0, 22.0)
	close_button.add_theme_font_size_override("font_size", 9)
	close_button.add_theme_color_override("font_color", ShopTheme.COLOR_BONE_TEXT)
	close_button.add_theme_color_override("font_hover_color", ShopTheme.COLOR_GOLD_BRIGHT)
	close_button.add_theme_constant_override("outline_size", 1)
	close_button.add_theme_color_override("font_outline_color", ShopTheme.COLOR_OUTLINE)
	_apply_close_button_styles(close_button)
	close_button.pressed.connect(on_close)
	footer.add_child(close_button)

	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	footer.add_child(spacer)

	var next_button := Button.new()
	next_button.name = "StartNextRoundButton"
	next_button.text = "[F] INICIAR SIGUIENTE RONDA"
	next_button.focus_mode = Control.FOCUS_ALL
	next_button.custom_minimum_size = Vector2(182.0, 22.0)
	next_button.add_theme_font_size_override("font_size", 9)
	next_button.add_theme_color_override("font_color", ShopTheme.COLOR_GOLD_BRIGHT)
	next_button.add_theme_color_override("font_hover_color", ShopTheme.COLOR_BONE_TEXT)
	next_button.add_theme_color_override("font_disabled_color", ShopTheme.COLOR_MUTED_TEXT)
	next_button.add_theme_constant_override("outline_size", 2)
	next_button.add_theme_color_override("font_outline_color", ShopTheme.COLOR_OUTLINE)
	_apply_next_button_styles(next_button)
	next_button.pressed.connect(on_next_round)
	footer.add_child(next_button)

	return {"close_button": close_button, "next_round_button": next_button}


func _create_divider() -> ColorRect:
	var line := ColorRect.new()
	line.color = ShopTheme.COLOR_IRON_BORDER
	line.custom_minimum_size = Vector2(0.0, 1.0)
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return line


func _create_section_label(heading: String, color: Color) -> Label:
	var label := Label.new()
	label.text = heading
	ShopTheme.style_hud_label(label, 8, color, 1)
	return label


func _create_framed_icon() -> PanelContainer:
	var frame := PanelContainer.new()
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	frame.add_theme_stylebox_override("panel", _style_icon_frame)

	var icon_rect := TextureRect.new()
	icon_rect.name = "IconRect"
	icon_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon_rect.custom_minimum_size = Vector2(ICON_SIZE, ICON_SIZE)
	icon_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	frame.add_child(icon_rect)
	return frame


func _apply_relic_styles(btn: Button) -> void:
	btn.add_theme_stylebox_override("normal", _style_relic_normal)
	btn.add_theme_stylebox_override("hover", _style_relic_hover)
	btn.add_theme_stylebox_override("pressed", _style_relic_pressed)
	btn.add_theme_stylebox_override("focus", _style_relic_focus)
	btn.add_theme_stylebox_override("disabled", _style_relic_disabled)


func _apply_buy_styles(btn: Button) -> void:
	btn.add_theme_stylebox_override("normal", _style_buy_normal)
	btn.add_theme_stylebox_override("hover", _style_buy_hover)
	btn.add_theme_stylebox_override("pressed", _style_buy_pressed)
	btn.add_theme_stylebox_override("focus", _style_buy_focus)
	btn.add_theme_stylebox_override("disabled", _style_buy_disabled)


func _apply_close_button_styles(btn: Button) -> void:
	btn.add_theme_stylebox_override("normal", _style_close_normal)
	btn.add_theme_stylebox_override("hover", _style_close_hover)
	btn.add_theme_stylebox_override("pressed", _style_relic_pressed)
	btn.add_theme_stylebox_override("focus", _style_close_hover)
	btn.add_theme_stylebox_override("disabled", _style_relic_disabled)


func _apply_next_button_styles(btn: Button) -> void:
	btn.add_theme_stylebox_override("normal", _style_next_normal)
	btn.add_theme_stylebox_override("hover", _style_next_hover)
	btn.add_theme_stylebox_override("pressed", _style_next_pressed)
	btn.add_theme_stylebox_override("focus", _style_next_hover)
	btn.add_theme_stylebox_override("disabled", _style_relic_disabled)


func _get_category_color(item: Resource) -> Color:
	var color: Color = ShopTheme.COLOR_GOLD
	if item is ShopWeaponData:
		color = ShopTheme.COLOR_GOLD_BRIGHT
	elif item is FaithPowerData:
		color = ShopTheme.COLOR_SPECTRAL_CYAN
	elif item is UpgradeData:
		var cat: UpgradeData.Category = (item as UpgradeData).categoria
		match cat:
			UpgradeData.Category.MELEE, UpgradeData.Category.HABILIDAD_ARMA:
				color = ShopTheme.COLOR_CRIMSON
			UpgradeData.Category.FUEGO:
				color = ShopTheme.COLOR_AMBER
			UpgradeData.Category.FE:
				color = ShopTheme.COLOR_SPECTRAL_CYAN
			UpgradeData.Category.ARMA_FUEGO:
				color = ShopTheme.COLOR_GOLD_BRIGHT
	return color


func _get_consumable_accent(item: Resource) -> Color:
	if item is UpgradeData and (item as UpgradeData).id == &"fe_recarga":
		return ShopTheme.COLOR_SPECTRAL_CYAN
	return ShopTheme.COLOR_CRIMSON


func _format_consumable_delta(item: Resource) -> String:
	var upgrade := item as UpgradeData
	if upgrade == null:
		return ""
	var amount: int = int(round(upgrade.valor_por_nivel))
	if upgrade.id == &"fe_recarga":
		return "+%d FE" % amount
	if upgrade.id == &"vida_curacion":
		return "+%d HP" % amount
	return "+%d" % amount


func _format_level_pips(item: Resource) -> String:
	if item is ShopWeaponData:
		var weapon := item as ShopWeaponData
		return "[MELEE]" if weapon.slot == ShopWeaponData.WeaponSlot.MELEE else "[FUEGO]"
	var max_lvl: int = 0
	if item is UpgradeData:
		max_lvl = (item as UpgradeData).nivel_maximo
	elif item is FaithPowerData:
		max_lvl = (item as FaithPowerData).nivel_maximo
	if max_lvl <= 0:
		return ""
	var cur: int = clampi(ShopManager.get_item_level(item), 0, max_lvl)
	var parts: PackedStringArray = []
	for i: int in max_lvl:
		parts.append("■" if i < cur else "□")
	return " ".join(parts)


func _format_effect_bbcode(item: Resource, enabled: bool) -> String:
	var base_hex: String = HEX_BONE if enabled else HEX_MUTED
	var num_hex: String = HEX_GOLD if enabled else HEX_MUTED
	var cyan_hex: String = HEX_CYAN if enabled else HEX_MUTED
	if item is FaithPowerData:
		var power := item as FaithPowerData
		var fe_cost: int = int(round(power.costo_fe))
		var cd_sec: int = int(round(power.cooldown))
		var detail: String = _faith_power_summary(power, num_hex)
		return (
			"[color=%s]%s · [color=%s]%d Fe[/color] · [color=%s]%ds CD[/color][/color]"
			% [base_hex, detail, cyan_hex, fe_cost, num_hex, cd_sec]
		)
	if item is UpgradeData:
		var upgrade := item as UpgradeData
		var accent_hex: String = HEX_CRIMSON if enabled else HEX_MUTED
		var body: String = _upgrade_summary(upgrade, num_hex, accent_hex)
		return "[color=%s]%s[/color]" % [base_hex, body]
	if item is ShopWeaponData:
		var weapon := item as ShopWeaponData
		return "[color=%s]%s[/color]" % [base_hex, weapon.efecto]
	return ""


func _faith_power_summary(power: FaithPowerData, num_hex: String) -> String:
	var val: int = int(round(power.valor_por_nivel))
	var dur: int = int(round(power.duracion))
	match power.id:
		&"bola_de_fuego":
			return "Bola de fuego ([color=%s]%d daño/nv.[/color])" % [num_hex, val]
		&"curacion_pasiva":
			var fmt_heal: String = "Regenera [color=%s]+%d HP/s[/color] por [color=%s]%ds[/color]"
			return fmt_heal % [num_hex, val, num_hex, dur]
		&"dano_extra_arma":
			var fmt_dmg: String = "[color=%s]+%d daño[/color] al arma por [color=%s]%ds[/color]"
			return fmt_dmg % [num_hex, val, num_hex, dur]
	return power.efecto


func _upgrade_summary(upgrade: UpgradeData, num_hex: String, accent_hex: String) -> String:
	var raw: float = upgrade.valor_por_nivel
	var pct: int = int(round(raw * 100.0))
	var flat: int = int(round(raw))
	var text: String = upgrade.efecto
	match upgrade.id:
		&"melee_flat_damage":
			text = "[color=%s]+%d[/color] daño fijo por golpe de espada" % [num_hex, flat]
		&"melee_pct_damage":
			text = "[color=%s]+%d%%[/color] daño total de espada" % [num_hex, pct]
		&"melee_crit_chance":
			text = "[color=%s]+%d%%[/color] probabilidad de crítico melee" % [num_hex, pct]
		&"melee_crit_damage":
			text = "[color=%s]+%d%%[/color] multiplicador crítico melee" % [num_hex, pct]
		&"fuego_flat_damage":
			text = "[color=%s]+%d[/color] daño fijo por disparo" % [num_hex, flat]
		&"fuego_pct_damage":
			text = "[color=%s]+%d%%[/color] daño total de arma de fuego" % [num_hex, pct]
		&"fuego_crit_chance":
			text = "[color=%s]+%d%%[/color] probabilidad de crítico fuego" % [num_hex, pct]
		&"fuego_crit_damage":
			text = "[color=%s]+%d%%[/color] multiplicador crítico fuego" % [num_hex, pct]
		&"fuego_cadencia":
			text = "[color=%s]+%d%%[/color] cadencia de disparo" % [num_hex, pct]
		&"fuego_cargador":
			text = "[color=%s]+%d[/color] balas por cargador" % [num_hex, flat]
		&"fuego_multishot":
			text = "[color=%s]+%d[/color] proyectil extra por disparo" % [num_hex, flat]
		&"fuego_recarga":
			text = "[color=%s]-%d%%[/color] tiempo de recarga" % [num_hex, pct]
		&"fuego_perforacion":
			text = "Atraviesa [color=%s]+%d[/color] enemigo adicional" % [num_hex, flat]
		&"personaje_vida_max":
			text = "[color=%s]+%d HP[/color] a la vida máxima" % [num_hex, flat]
		&"personaje_fe_max":
			text = "[color=%s]+%d Fe[/color] a la Fe máxima" % [num_hex, flat]
		&"personaje_dash":
			text = "[color=%s]+%d[/color] carga máxima de dash" % [num_hex, flat]
		&"personaje_dash_recarga":
			text = "[color=%s]-%d%%[/color] recarga de dash" % [num_hex, pct]
		&"personaje_velocidad":
			text = "[color=%s]+%d%%[/color] velocidad de movimiento" % [num_hex, pct]
		&"personaje_doble_salto":
			text = "Desbloquea [color=%s]+%d[/color] salto en el aire" % [num_hex, flat]
		&"personaje_dash_aire":
			text = "Permite usar el [color=%s]dash en el aire[/color]" % num_hex
		&"personaje_tienda_slots":
			text = "[color=%s]+%d[/color] oferta extra en la tienda" % [num_hex, flat]
		&"personaje_iman":
			text = "[color=%s]+%dm[/color] alcance de imán" % [num_hex, flat]
		&"fe_eficiencia":
			text = "[color=%s]-%d%%[/color] costo y cooldown de Fe" % [num_hex, pct]
		&"habilidad_tajo_distancia":
			text = "Desbloquea [color=%s]tajo ígneo[/color] a distancia" % accent_hex
	return text
