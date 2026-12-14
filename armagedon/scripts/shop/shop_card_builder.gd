class_name ShopCardBuilder
extends RefCounted
## Construye y actualiza los widgets visuales del Altar del Mercante Anónimo (#78).

const PANEL_WIDTH: float = 604.0
const RELIC_ICON_SIZE: float = 24.0
const OFFER_ICON_SIZE: float = 28.0
const PORTRAIT_FRAME_SIZE: float = 74.0
const ALWAYS_CARD_HEIGHT: float = 42.0
const RANDOM_CARD_HEIGHT: float = 62.0
const BUY_BTN_HEIGHT: float = 16.0
const FOOTER_BTN_HEIGHT: float = 20.0
const CATEGORY_BAR_HEIGHT: float = 2.0

const HEX_GOLD: String = "#f3c85d"
const HEX_CYAN: String = "#4ecdc4"
const HEX_CRIMSON: String = "#e85a5e"
const HEX_BONE: String = "#f1dfbe"
const HEX_MUTED: String = "#b5a69d"

var _styles: ShopAltarStyles


func _init() -> void:
	_styles = ShopAltarStyles.new()


## Construye el contenedor del altar, encabezado, contenedores de oferta y pie.
func build_altar_shell(parent: Node, on_close: Callable, on_next_round: Callable) -> Dictionary:
	var backdrop := ColorRect.new()
	backdrop.name = "Backdrop"
	backdrop.color = ShopTheme.COLOR_BACKDROP
	backdrop.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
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
	panel.add_theme_stylebox_override("panel", _styles.altar_outer)
	center.add_child(panel)

	var outer_vbox := VBoxContainer.new()
	outer_vbox.add_theme_constant_override("separation", 0)
	panel.add_child(outer_vbox)

	var top_crimson := ColorRect.new()
	top_crimson.color = ShopTheme.COLOR_CRIMSON
	top_crimson.custom_minimum_size = Vector2(0.0, 2.0)
	top_crimson.mouse_filter = Control.MOUSE_FILTER_IGNORE
	outer_vbox.add_child(top_crimson)

	var top_ember := ColorRect.new()
	top_ember.color = ShopTheme.COLOR_FIRE_EMBER
	top_ember.custom_minimum_size = Vector2(0.0, 1.0)
	top_ember.mouse_filter = Control.MOUSE_FILTER_IGNORE
	outer_vbox.add_child(top_ember)

	var inner_frame := PanelContainer.new()
	inner_frame.name = "AltarStoneFrame"
	inner_frame.add_theme_stylebox_override("panel", _styles.altar_stone_bg)
	outer_vbox.add_child(inner_frame)

	var root_vbox := VBoxContainer.new()
	root_vbox.add_theme_constant_override("separation", 2)
	inner_frame.add_child(root_vbox)

	var header_refs: Dictionary = _build_header(root_vbox)
	root_vbox.add_child(_create_section_label("CONSUMIBLES DE DESCANSO", ShopTheme.COLOR_GOLD))

	var always_container := HBoxContainer.new()
	always_container.name = "AlwaysContainer"
	always_container.add_theme_constant_override("separation", 8)
	root_vbox.add_child(always_container)

	root_vbox.add_child(_styles.create_skulls_grate_divider())
	root_vbox.add_child(_create_section_label("OFERTAS DEL ALTAR", ShopTheme.COLOR_FIRE_EMBER))

	var random_grid := GridContainer.new()
	random_grid.name = "RandomGrid"
	random_grid.columns = 2
	random_grid.add_theme_constant_override("h_separation", 8)
	random_grid.add_theme_constant_override("v_separation", 3)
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


## Construye una tarjeta de consumible con sprite 9-slice panel_wood_iron / panel_wood_fire.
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
	inner.add_theme_constant_override("margin_left", 18)
	inner.add_theme_constant_override("margin_right", 18)
	inner.add_theme_constant_override("margin_top", 8)
	inner.add_theme_constant_override("margin_bottom", 8)
	btn.add_child(inner)

	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 6)
	inner.add_child(row)

	var icon_frame := _create_framed_icon(RELIC_ICON_SIZE)
	var icon_rect := icon_frame.get_node("IconRect") as TextureRect
	row.add_child(icon_frame)

	var info_col := VBoxContainer.new()
	info_col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	info_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info_col.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	info_col.add_theme_constant_override("separation", -1)
	row.add_child(info_col)

	var name_label := Label.new()
	name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	name_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	ShopTheme.style_hud_label(name_label, 9, ShopTheme.COLOR_PARCHMENT, 2)
	info_col.add_child(name_label)

	var stat_label := Label.new()
	stat_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ShopTheme.style_hud_label(stat_label, 9, ShopTheme.COLOR_GOLD_BRIGHT, 2)
	info_col.add_child(stat_label)

	var price_label := Label.new()
	price_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	price_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	price_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	ShopTheme.style_hud_label(price_label, 10, ShopTheme.COLOR_GOLD_BRIGHT, 2)
	row.add_child(price_label)

	var entry: Dictionary = {
		"root": btn,
		"card": btn,
		"item": item,
		"is_always": true,
		"button": btn,
		"icon_frame": icon_frame,
		"icon_rect": icon_rect,
		"name_label": name_label,
		"stat_label": stat_label,
		"price_label": price_label,
		"can_buy": true,
		"hovered": false,
		"focused": false,
	}
	_bind_relic_hover(entry)
	return entry


## Construye una tarjeta de oferta con 9-slice madera/hierro, fuego en hover, pips y btn_iron.
func create_random_card(item: Resource, on_pressed: Callable) -> Dictionary:
	var card := PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.custom_minimum_size = Vector2(0.0, RANDOM_CARD_HEIGHT)
	card.add_theme_stylebox_override("panel", _styles.offer_normal)

	var body_vbox := VBoxContainer.new()
	body_vbox.mouse_filter = Control.MOUSE_FILTER_PASS
	body_vbox.add_theme_constant_override("separation", 1)
	card.add_child(body_vbox)

	var stripe := ColorRect.new()
	stripe.color = _get_category_color(item)
	stripe.custom_minimum_size = Vector2(0.0, CATEGORY_BAR_HEIGHT)
	stripe.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body_vbox.add_child(stripe)

	var top_row := HBoxContainer.new()
	top_row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	top_row.mouse_filter = Control.MOUSE_FILTER_PASS
	top_row.add_theme_constant_override("separation", 5)
	body_vbox.add_child(top_row)

	var icon_frame := _create_framed_icon(OFFER_ICON_SIZE)
	var icon_rect := icon_frame.get_node("IconRect") as TextureRect
	top_row.add_child(icon_frame)

	var text_col := VBoxContainer.new()
	text_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text_col.size_flags_vertical = Control.SIZE_EXPAND_FILL
	text_col.mouse_filter = Control.MOUSE_FILTER_PASS
	text_col.add_theme_constant_override("separation", 0)
	top_row.add_child(text_col)

	var head_row := HBoxContainer.new()
	head_row.mouse_filter = Control.MOUSE_FILTER_PASS
	head_row.add_theme_constant_override("separation", 4)
	text_col.add_child(head_row)

	var name_label := Label.new()
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ShopTheme.style_hud_label(name_label, 8, ShopTheme.COLOR_PARCHMENT, 2)
	head_row.add_child(name_label)

	var pips_row := HBoxContainer.new()
	pips_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pips_row.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	pips_row.add_theme_constant_override("separation", 2)
	head_row.add_child(pips_row)

	var pip_nodes: Array[PanelContainer] = []
	var max_lvl: int = _get_item_max_level(item)
	for _i: int in max_lvl:
		var pip: PanelContainer = _styles.create_level_pip()
		pips_row.add_child(pip)
		pip_nodes.append(pip)
	pips_row.visible = not pip_nodes.is_empty()

	var weapon_tag := Label.new()
	weapon_tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	weapon_tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ShopTheme.style_hud_label(weapon_tag, 8, ShopTheme.COLOR_GOLD_BRIGHT, 1)
	weapon_tag.visible = item is ShopWeaponData
	head_row.add_child(weapon_tag)

	var desc_label := RichTextLabel.new()
	desc_label.bbcode_enabled = true
	desc_label.fit_content = false
	desc_label.scroll_active = false
	desc_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	desc_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	desc_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	desc_label.add_theme_font_size_override("normal_font_size", 8)
	desc_label.add_theme_color_override("default_color", ShopTheme.COLOR_PARCHMENT)
	text_col.add_child(desc_label)

	var buy_btn := Button.new()
	buy_btn.focus_mode = Control.FOCUS_ALL
	buy_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	buy_btn.custom_minimum_size = Vector2(0.0, BUY_BTN_HEIGHT)
	buy_btn.add_theme_font_size_override("font_size", 8)
	buy_btn.add_theme_constant_override("outline_size", 2)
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
		"pips_row": pips_row,
		"pip_nodes": pip_nodes,
		"weapon_tag": weapon_tag,
		"desc_label": desc_label,
		"can_buy": true,
		"card_hovered": false,
		"btn_hovered": false,
		"btn_focused": false,
	}
	_bind_random_hover(entry)
	return entry


## Refresca estado visual, precio e ícono (atenuado cálido si faltan esquirlas) de consumible.
func refresh_relic_card(entry: Dictionary, price: int, affordable: bool) -> void:
	var item := entry["item"] as Resource
	var btn := entry["button"] as Button
	var icon_frame := entry["icon_frame"] as PanelContainer
	var icon_rect := entry["icon_rect"] as TextureRect
	var name_label := entry["name_label"] as Label
	var stat_label := entry["stat_label"] as Label
	var price_label := entry["price_label"] as Label

	entry["can_buy"] = affordable
	btn.disabled = not affordable
	name_label.text = get_item_name(item).to_upper()
	var title_color: Color = ShopTheme.COLOR_PARCHMENT if affordable else Color(0.76, 0.69, 0.66)
	name_label.add_theme_color_override("font_color", title_color)

	stat_label.text = _format_consumable_delta(item)
	var stat_color: Color = _get_consumable_accent(item)
	if not affordable:
		stat_color = stat_color.lerp(ShopTheme.COLOR_MUTED_TEXT, 0.45)
	stat_label.add_theme_color_override("font_color", stat_color)

	price_label.text = "◆ %d" % price
	var price_color: Color = ShopTheme.COLOR_GOLD_BRIGHT if affordable else ShopTheme.COLOR_CRIMSON
	price_label.add_theme_color_override("font_color", price_color)

	var icon_tex: Texture2D = get_item_icon(item, true)
	icon_rect.texture = icon_tex
	icon_rect.modulate = Color.WHITE if affordable else ShopTheme.COLOR_ICON_UNAFFORDABLE
	icon_frame.visible = icon_tex != null
	var frame_style: StyleBoxFlat = _styles.icon_frame if affordable else _styles.icon_frame_dim
	icon_frame.add_theme_stylebox_override("panel", frame_style)
	_sync_relic_visual_state(entry)


## Refresca estado visual, pips de brasa, descripción BBCode, botón e ícono de una oferta.
func refresh_random_card(
	entry: Dictionary,
	price: int,
	affordable: bool,
	already_bought: bool,
	maxed: bool,
	locked: bool = false
) -> void:
	var item := entry["item"] as Resource
	var stripe := entry["stripe"] as ColorRect
	var btn := entry["button"] as Button
	var icon_frame := entry["icon_frame"] as PanelContainer
	var icon_rect := entry["icon_rect"] as TextureRect
	var name_label := entry["name_label"] as Label
	var pip_nodes: Array = entry["pip_nodes"] as Array
	var weapon_tag := entry["weapon_tag"] as Label
	var desc_label := entry["desc_label"] as RichTextLabel

	var can_buy: bool = not already_bought and not maxed and not locked and affordable
	var is_consumed: bool = already_bought or maxed or locked
	entry["can_buy"] = can_buy
	btn.disabled = not can_buy

	var cat_color: Color = _get_category_color(item)
	stripe.color = cat_color if can_buy else cat_color.lerp(ShopTheme.COLOR_IRON_DIM, 0.55)

	name_label.text = get_item_name(item).to_upper()
	var title_color: Color = ShopTheme.COLOR_PARCHMENT if can_buy else Color(0.76, 0.69, 0.66)
	name_label.add_theme_color_override("font_color", title_color)

	var max_lvl: int = _get_item_max_level(item)
	if max_lvl > 0:
		var cur_lvl: int = clampi(ShopManager.get_item_level(item), 0, max_lvl)
		var typed_pips: Array[PanelContainer] = []
		for raw_pip: Variant in pip_nodes:
			typed_pips.append(raw_pip as PanelContainer)
		_styles.refresh_level_pips(typed_pips, cur_lvl, can_buy or is_consumed)

	if item is ShopWeaponData:
		var weapon := item as ShopWeaponData
		weapon_tag.text = "[MELEE]" if weapon.slot == ShopWeaponData.WeaponSlot.MELEE else "[FUEGO]"
		var tag_color: Color = (
			ShopTheme.COLOR_GOLD_BRIGHT if can_buy else ShopTheme.COLOR_MUTED_TEXT
		)
		weapon_tag.add_theme_color_override("font_color", tag_color)

	desc_label.text = _format_effect_bbcode(item, can_buy)

	if already_bought:
		btn.text = "COMPRADO"
		btn.add_theme_color_override("font_disabled_color", ShopTheme.COLOR_SUCCESS)
	elif maxed:
		btn.text = "NIVEL MÁXIMO"
		btn.add_theme_color_override("font_disabled_color", ShopTheme.COLOR_MUTED_TEXT)
	elif locked:
		btn.text = "BLOQUEADA · EXCLUSIVA"
		btn.add_theme_color_override("font_disabled_color", ShopTheme.COLOR_CRIMSON)
	elif not affordable:
		btn.text = "◆ %d · SIN ESQUIRLAS" % price
		btn.add_theme_color_override("font_disabled_color", ShopTheme.COLOR_CRIMSON)
	else:
		btn.text = "COMPRAR · ◆ %d" % price
		btn.add_theme_color_override("font_color", ShopTheme.COLOR_GOLD_BRIGHT)
		btn.add_theme_color_override("font_hover_color", ShopTheme.COLOR_PARCHMENT)
		btn.add_theme_color_override("font_focus_color", ShopTheme.COLOR_PARCHMENT)
		btn.add_theme_color_override("font_pressed_color", ShopTheme.COLOR_EMBER_CORE)

	var icon_tex: Texture2D = get_item_icon(item, not locked)
	icon_rect.texture = icon_tex
	if can_buy:
		icon_rect.modulate = Color.WHITE
	elif is_consumed:
		icon_rect.modulate = ShopTheme.COLOR_ICON_CONSUMED
	else:
		icon_rect.modulate = ShopTheme.COLOR_ICON_UNAFFORDABLE
	icon_frame.visible = icon_tex != null
	var frame_style: StyleBoxFlat = _styles.icon_frame if can_buy else _styles.icon_frame_dim
	icon_frame.add_theme_stylebox_override("panel", frame_style)
	_sync_random_visual_state(entry)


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


func _build_header(parent: VBoxContainer) -> Dictionary:
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 8)
	parent.add_child(header)

	var portrait_frame := _build_merchant_portrait()
	header.add_child(portrait_frame)

	var title_col := VBoxContainer.new()
	title_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_col.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	title_col.add_theme_constant_override("separation", 2)
	header.add_child(title_col)

	var plaque := PanelContainer.new()
	plaque.name = "MerchantPlaque"
	plaque.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	plaque.add_theme_stylebox_override("panel", _styles.portrait_plaque)
	title_col.add_child(plaque)

	var caption := Label.new()
	caption.name = "MerchantCaption"
	caption.text = "MERCADER DEL INFIERNO"
	caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ShopTheme.style_hud_label(caption, 8, ShopTheme.COLOR_FIRE_EMBER, 2)
	plaque.add_child(caption)

	var title := Label.new()
	title.text = "MERCANTE ANÓNIMO"
	ShopTheme.style_hud_label(title, 13, ShopTheme.COLOR_GOLD_BRIGHT, 2)
	title_col.add_child(title)

	var subtitle_label := Label.new()
	subtitle_label.text = "ALTAR DEL DESCANSO"
	ShopTheme.style_hud_label(subtitle_label, 8, ShopTheme.COLOR_SPECTRAL_CYAN, 1)
	title_col.add_child(subtitle_label)

	var stats_row := HBoxContainer.new()
	stats_row.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	stats_row.alignment = BoxContainer.ALIGNMENT_END
	stats_row.add_theme_constant_override("separation", 6)
	header.add_child(stats_row)

	var vitals_col := VBoxContainer.new()
	vitals_col.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	vitals_col.add_theme_constant_override("separation", 3)
	stats_row.add_child(vitals_col)

	var health_label: Label = _create_stat_plate(
		vitals_col, _styles.plate_hp_frame, "VIDA --/--", ShopTheme.COLOR_PARCHMENT
	)
	var faith_label: Label = _create_stat_plate(
		vitals_col, _styles.plate_faith_frame, "FE --/--", ShopTheme.COLOR_SPECTRAL_CYAN
	)
	var balance_label: Label = _create_shards_plate(stats_row)

	return {
		"subtitle_label": subtitle_label,
		"health_label": health_label,
		"faith_label": faith_label,
		"balance_label": balance_label,
	}


func _build_merchant_portrait() -> PanelContainer:
	var frame := PanelContainer.new()
	frame.name = "MerchantPortraitFrame"
	frame.custom_minimum_size = Vector2(PORTRAIT_FRAME_SIZE, PORTRAIT_FRAME_SIZE)
	frame.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	frame.add_theme_stylebox_override("panel", _styles.portrait_outer)

	var portrait_rect := TextureRect.new()
	portrait_rect.name = "MerchantPortrait"
	portrait_rect.texture = ShopAltarStyles.TEX_MERCHANT_PORTRAIT
	portrait_rect.custom_minimum_size = Vector2(
		PORTRAIT_FRAME_SIZE - 4.0, PORTRAIT_FRAME_SIZE - 4.0
	)
	portrait_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	portrait_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	portrait_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_child(portrait_rect)
	return frame


func _create_stat_plate(
	parent: Control, frame_style: StyleBoxFlat, default_text: String, text_color: Color
) -> Label:
	var plate_outer := PanelContainer.new()
	plate_outer.add_theme_stylebox_override("panel", frame_style)
	parent.add_child(plate_outer)

	var plate_inner := PanelContainer.new()
	plate_inner.add_theme_stylebox_override("panel", _styles.plate_iron_bg)
	plate_outer.add_child(plate_inner)

	var label := Label.new()
	label.text = default_text
	ShopTheme.style_hud_label(label, 9, text_color, 2)
	plate_inner.add_child(label)
	return label


func _create_shards_plate(parent: Control) -> Label:
	var outer := PanelContainer.new()
	outer.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	outer.add_theme_stylebox_override("panel", _styles.plate_shards_frame)
	parent.add_child(outer)

	var inner := PanelContainer.new()
	inner.add_theme_stylebox_override("panel", _styles.plate_shards_bg)
	outer.add_child(inner)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 0)
	inner.add_child(vbox)

	var caption := Label.new()
	caption.text = "ESQUIRLAS"
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	ShopTheme.style_hud_label(caption, 7, ShopTheme.COLOR_GOLD_BRIGHT, 1)
	vbox.add_child(caption)

	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_END
	row.add_theme_constant_override("separation", 3)
	vbox.add_child(row)

	var glyph := Label.new()
	glyph.text = "◆"
	ShopTheme.style_hud_label(glyph, 12, ShopTheme.COLOR_GOLD_BRIGHT, 2)
	row.add_child(glyph)

	var balance_label := Label.new()
	balance_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	ShopTheme.style_hud_label(balance_label, 12, ShopTheme.COLOR_PARCHMENT, 2)
	row.add_child(balance_label)
	return balance_label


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
	close_button.custom_minimum_size = Vector2(106.0, FOOTER_BTN_HEIGHT)
	close_button.add_theme_font_size_override("font_size", 9)
	close_button.add_theme_color_override("font_color", ShopTheme.COLOR_PARCHMENT)
	close_button.add_theme_color_override("font_hover_color", ShopTheme.COLOR_GOLD_BRIGHT)
	close_button.add_theme_color_override("font_focus_color", ShopTheme.COLOR_GOLD_BRIGHT)
	close_button.add_theme_color_override("font_pressed_color", ShopTheme.COLOR_FIRE_EMBER)
	close_button.add_theme_color_override("font_disabled_color", ShopTheme.COLOR_MUTED_TEXT)
	close_button.add_theme_constant_override("outline_size", 2)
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
	next_button.custom_minimum_size = Vector2(194.0, FOOTER_BTN_HEIGHT)
	next_button.add_theme_font_size_override("font_size", 9)
	next_button.add_theme_color_override("font_color", ShopTheme.COLOR_GOLD_BRIGHT)
	next_button.add_theme_color_override("font_hover_color", ShopTheme.COLOR_PARCHMENT)
	next_button.add_theme_color_override("font_focus_color", ShopTheme.COLOR_PARCHMENT)
	next_button.add_theme_color_override("font_pressed_color", ShopTheme.COLOR_EMBER_CORE)
	next_button.add_theme_color_override("font_disabled_color", ShopTheme.COLOR_MUTED_TEXT)
	next_button.add_theme_constant_override("outline_size", 2)
	next_button.add_theme_color_override("font_outline_color", ShopTheme.COLOR_OUTLINE)
	_apply_next_button_styles(next_button)
	next_button.pressed.connect(on_next_round)
	footer.add_child(next_button)

	return {"close_button": close_button, "next_round_button": next_button}


func _create_section_label(heading: String, color: Color) -> Label:
	var label := Label.new()
	label.text = heading
	ShopTheme.style_hud_label(label, 8, color, 2)
	return label


func _create_framed_icon(icon_px: float) -> PanelContainer:
	var frame := PanelContainer.new()
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	frame.add_theme_stylebox_override("panel", _styles.icon_frame)

	var icon_rect := TextureRect.new()
	icon_rect.name = "IconRect"
	icon_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon_rect.custom_minimum_size = Vector2(icon_px, icon_px)
	icon_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	frame.add_child(icon_rect)
	return frame


func _bind_relic_hover(entry: Dictionary) -> void:
	var btn := entry["button"] as Button
	btn.mouse_entered.connect(
		func() -> void:
			_release_other_focus(btn)
			entry["hovered"] = true
			_sync_relic_visual_state(entry)
	)
	btn.mouse_exited.connect(
		func() -> void:
			entry["hovered"] = false
			if btn.has_focus():
				btn.release_focus()
			_sync_relic_visual_state(entry)
	)
	btn.focus_entered.connect(
		func() -> void:
			entry["focused"] = true
			_sync_relic_visual_state(entry)
	)
	btn.focus_exited.connect(
		func() -> void:
			entry["focused"] = false
			_sync_relic_visual_state(entry)
	)


func _sync_relic_visual_state(entry: Dictionary) -> void:
	var card := entry["card"] as Control
	var can_buy: bool = bool(entry["can_buy"])
	var active: bool = can_buy and (bool(entry["hovered"]) or bool(entry["focused"]))
	ShopAltarStyles.animate_card_scale(card, active)


func _bind_random_hover(entry: Dictionary) -> void:
	var card := entry["card"] as PanelContainer
	var btn := entry["button"] as Button
	card.mouse_entered.connect(
		func() -> void:
			_release_other_focus(btn)
			entry["card_hovered"] = true
			_sync_random_visual_state(entry)
	)
	card.mouse_exited.connect(
		func() -> void:
			entry["card_hovered"] = false
			if btn.has_focus() and not bool(entry["btn_hovered"]):
				btn.release_focus()
			_sync_random_visual_state(entry)
	)
	btn.mouse_entered.connect(
		func() -> void:
			_release_other_focus(btn)
			entry["btn_hovered"] = true
			_sync_random_visual_state(entry)
	)
	btn.mouse_exited.connect(
		func() -> void:
			entry["btn_hovered"] = false
			if btn.has_focus():
				btn.release_focus()
			_sync_random_visual_state(entry)
	)
	btn.focus_entered.connect(
		func() -> void:
			entry["btn_focused"] = true
			_sync_random_visual_state(entry)
	)
	btn.focus_exited.connect(
		func() -> void:
			entry["btn_focused"] = false
			_sync_random_visual_state(entry)
	)


func _release_other_focus(keep: Control) -> void:
	if not keep.is_inside_tree():
		return
	var vp: Viewport = keep.get_viewport()
	if vp == null:
		return
	var owner: Control = vp.gui_get_focus_owner()
	if owner != null and owner != keep:
		owner.release_focus()


func _sync_random_visual_state(entry: Dictionary) -> void:
	var card := entry["card"] as PanelContainer
	var can_buy: bool = bool(entry["can_buy"])
	var is_hot: bool = (
		bool(entry["card_hovered"]) or bool(entry["btn_hovered"]) or bool(entry["btn_focused"])
	)
	var active: bool = can_buy and is_hot
	if not can_buy:
		card.add_theme_stylebox_override("panel", _styles.offer_disabled)
	elif active:
		card.add_theme_stylebox_override("panel", _styles.offer_hover)
	else:
		card.add_theme_stylebox_override("panel", _styles.offer_normal)
	ShopAltarStyles.animate_card_scale(card, active)


func _apply_relic_styles(btn: Button) -> void:
	btn.add_theme_stylebox_override("normal", _styles.relic_normal)
	btn.add_theme_stylebox_override("hover", _styles.relic_hover)
	btn.add_theme_stylebox_override("pressed", _styles.relic_pressed)
	btn.add_theme_stylebox_override("focus", _styles.relic_hover)
	btn.add_theme_stylebox_override("disabled", _styles.relic_disabled)


func _apply_buy_styles(btn: Button) -> void:
	btn.add_theme_stylebox_override("normal", _styles.buy_normal)
	btn.add_theme_stylebox_override("hover", _styles.buy_hover)
	btn.add_theme_stylebox_override("pressed", _styles.buy_pressed)
	btn.add_theme_stylebox_override("focus", _styles.buy_hover)
	btn.add_theme_stylebox_override("disabled", _styles.buy_disabled)


func _apply_close_button_styles(btn: Button) -> void:
	btn.add_theme_stylebox_override("normal", _styles.close_normal)
	btn.add_theme_stylebox_override("hover", _styles.close_hover)
	btn.add_theme_stylebox_override("pressed", _styles.close_pressed)
	btn.add_theme_stylebox_override("focus", _styles.close_hover)
	btn.add_theme_stylebox_override("disabled", _styles.close_disabled)


func _apply_next_button_styles(btn: Button) -> void:
	btn.add_theme_stylebox_override("normal", _styles.next_normal)
	btn.add_theme_stylebox_override("hover", _styles.next_hover)
	btn.add_theme_stylebox_override("pressed", _styles.next_pressed)
	btn.add_theme_stylebox_override("focus", _styles.next_hover)
	btn.add_theme_stylebox_override("disabled", _styles.next_disabled)


func _get_item_max_level(item: Resource) -> int:
	if item is UpgradeData:
		return maxi((item as UpgradeData).nivel_maximo, 0)
	if item is FaithPowerData:
		return maxi((item as FaithPowerData).nivel_maximo, 0)
	return 0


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
			text = "Permite usar el [color=%s]dash en el aire[/color]" % [num_hex]
		&"personaje_tienda_slots":
			text = "[color=%s]+%d[/color] oferta extra en la tienda" % [num_hex, flat]
		&"personaje_iman":
			text = "[color=%s]+%dm[/color] alcance de imán" % [num_hex, flat]
		&"personaje_slam_dano":
			text = "[color=%s]+%d[/color] daño al Ground Slam" % [num_hex, flat]
		&"personaje_slam_radio":
			text = "[color=%s]+%.1fm[/color] radio del Ground Slam" % [num_hex, raw]
		&"personaje_slam_cooldown":
			text = "[color=%s]-%.1fs[/color] enfriamiento del Slam" % [num_hex, raw]
		&"personaje_slam_empuje":
			text = "El Slam [color=%s]lanza y empuja[/color] enemigos" % [num_hex]
		&"personaje_slam_fe":
			text = "Recupera [color=%s]+%.1f Fe[/color] por enemigo golpeado" % [num_hex, raw]
		&"personaje_slam_altura":
			text = "[color=%s]Daño y radio[/color] escalan con la altura caída" % [num_hex]
		&"fe_eficiencia":
			text = "[color=%s]-%d%%[/color] costo y cooldown de Fe" % [num_hex, pct]
		&"personaje_defensa_pct":
			text = "[color=%s]-%d%%[/color] daño recibido" % [num_hex, pct]
		&"personaje_vida_pct":
			text = "[color=%s]+%d%%[/color] HP máximos" % [num_hex, pct]
		&"personaje_oblea":
			text = "[color=%s]-%d%%[/color] todo el daño recibido" % [num_hex, pct]
		&"habilidad_tajo_distancia":
			text = "Espada: desbloquea [color=%s]tajo ígneo[/color] a distancia" % accent_hex
	return text
