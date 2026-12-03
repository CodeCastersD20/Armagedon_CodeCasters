class_name ShopUI
extends CanvasLayer
## Altar del Mercante Anónimo: interfaz PSX / Dark Gothic de compras en descanso (GDD §8, #78).

signal shop_opened
signal shop_closed
signal purchase_completed(item: Resource, new_level: int)

const RANDOM_OFFER_COUNT: int = 4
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

# TODO(GDD §12): asignar SFX_Upgrade_Buy
@export var sfx_upgrade_buy: AudioStream

var _is_open: bool = false
var _purchased_random_ids: Dictionary = {}
var _always_entries: Array[Dictionary] = []
var _random_entries: Array[Dictionary] = []
var _subtitle_label: Label
var _health_label: Label
var _faith_label: Label
var _balance_label: Label
var _always_container: HBoxContainer
var _random_grid: GridContainer
var _next_round_button: Button
var _close_button: Button
var _round_manager: RoundManager
var _player: Player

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


func _ready() -> void:
	add_to_group("shop_ui")
	layer = 10
	visible = false
	_init_styles()
	_build_ui()
	if not CurrencyManager.balance_changed.is_connected(_on_balance_changed):
		CurrencyManager.balance_changed.connect(_on_balance_changed)
	if not ShopManager.offer_generated.is_connected(_on_offer_generated):
		ShopManager.offer_generated.connect(_on_offer_generated)
	_update_balance_label()
	_connect_scene_refs.call_deferred()


func _exit_tree() -> void:
	if CurrencyManager.balance_changed.is_connected(_on_balance_changed):
		CurrencyManager.balance_changed.disconnect(_on_balance_changed)
	if ShopManager.offer_generated.is_connected(_on_offer_generated):
		ShopManager.offer_generated.disconnect(_on_offer_generated)
	if is_instance_valid(_round_manager) and _round_manager.rest_ended.is_connected(on_rest_ended):
		_round_manager.rest_ended.disconnect(on_rest_ended)
	if is_instance_valid(_player):
		if _player.health_changed.is_connected(_on_player_health_changed):
			_player.health_changed.disconnect(_on_player_health_changed)
		if _player.faith_changed.is_connected(_on_player_faith_changed):
			_player.faith_changed.disconnect(_on_player_faith_changed)


func _input(event: InputEvent) -> void:
	if not _is_open:
		return
	if event is InputEventKey:
		var key_event := event as InputEventKey
		if key_event.pressed and not key_event.echo:
			if key_event.keycode == KEY_ESCAPE:
				close_shop()
				get_viewport().set_input_as_handled()
				return
			if key_event.keycode == KEY_N and _can_start_next_round():
				_on_start_next_round_pressed()
				get_viewport().set_input_as_handled()
				return
	if event.is_action_pressed("ui_cancel"):
		close_shop()
		get_viewport().set_input_as_handled()


func open_shop(roll_new: bool = true) -> void:
	if _is_open:
		return
	var no_offers: bool = (
		ShopManager.current_always_offers.is_empty()
		and ShopManager.current_random_offers.is_empty()
	)
	if roll_new or no_offers:
		ShopManager.roll_offers(RANDOM_OFFER_COUNT)
		_purchased_random_ids.clear()
	_is_open = true
	visible = true
	# TODO(#85): reproducir SFX/voz del Mercante al abrir la tienda
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_connect_scene_refs()
	_update_header_state()
	_update_next_round_button()
	_populate_offers()
	_update_balance_label()
	_focus_initial_button.call_deferred()
	shop_opened.emit()


func close_shop() -> void:
	if not _is_open:
		return
	_is_open = false
	visible = false
	var focused: Control = get_viewport().gui_get_focus_owner()
	if focused != null:
		focused.release_focus()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	shop_closed.emit()


func on_rest_ended(_round_number: int = 0) -> void:
	_purchased_random_ids.clear()
	if _is_open:
		close_shop()


func is_open() -> bool:
	return _is_open


func _connect_scene_refs() -> void:
	if _round_manager == null or not is_instance_valid(_round_manager):
		_round_manager = get_tree().get_first_node_in_group("round_manager") as RoundManager
	if _round_manager != null and not _round_manager.rest_ended.is_connected(on_rest_ended):
		_round_manager.rest_ended.connect(on_rest_ended)
	if _player == null or not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group("player") as Player
	if _player != null:
		if not _player.health_changed.is_connected(_on_player_health_changed):
			_player.health_changed.connect(_on_player_health_changed)
		if not _player.faith_changed.is_connected(_on_player_faith_changed):
			_player.faith_changed.connect(_on_player_faith_changed)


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


func _build_ui() -> void:
	var backdrop := ColorRect.new()
	backdrop.name = "Backdrop"
	backdrop.color = ShopTheme.COLOR_BACKDROP
	backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(backdrop)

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

	_build_header(root_vbox)
	root_vbox.add_child(_create_divider())
	root_vbox.add_child(_create_section_label("CONSUMIBLES DE DESCANSO", ShopTheme.COLOR_GOLD))

	_always_container = HBoxContainer.new()
	_always_container.name = "AlwaysContainer"
	_always_container.add_theme_constant_override("separation", 8)
	root_vbox.add_child(_always_container)

	root_vbox.add_child(_create_section_label("OFERTAS DEL ALTAR", ShopTheme.COLOR_CRIMSON))

	_random_grid = GridContainer.new()
	_random_grid.name = "RandomGrid"
	_random_grid.columns = 2
	_random_grid.add_theme_constant_override("h_separation", 8)
	_random_grid.add_theme_constant_override("v_separation", 5)
	root_vbox.add_child(_random_grid)

	_build_footer(root_vbox)


func _build_header(parent: VBoxContainer) -> void:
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

	_subtitle_label = Label.new()
	_subtitle_label.text = "ALTAR DEL DESCANSO"
	ShopTheme.style_hud_label(_subtitle_label, 8, ShopTheme.COLOR_SPECTRAL_CYAN, 1)
	title_col.add_child(_subtitle_label)

	var vitals_row := HBoxContainer.new()
	vitals_row.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	vitals_row.add_theme_constant_override("separation", 5)
	header.add_child(vitals_row)

	var hp_pill := PanelContainer.new()
	hp_pill.add_theme_stylebox_override("panel", _style_vitals_hp)
	vitals_row.add_child(hp_pill)

	_health_label = Label.new()
	_health_label.text = "VIDA --/--"
	ShopTheme.style_hud_label(_health_label, 9, ShopTheme.COLOR_BONE_TEXT, 1)
	hp_pill.add_child(_health_label)

	var faith_pill := PanelContainer.new()
	faith_pill.add_theme_stylebox_override("panel", _style_vitals_faith)
	vitals_row.add_child(faith_pill)

	_faith_label = Label.new()
	_faith_label.text = "FE --/--"
	ShopTheme.style_hud_label(_faith_label, 9, ShopTheme.COLOR_SPECTRAL_CYAN, 1)
	faith_pill.add_child(_faith_label)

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

	_balance_label = Label.new()
	_balance_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	ShopTheme.style_hud_label(_balance_label, 12, ShopTheme.COLOR_BONE_TEXT, 2)
	shards_row.add_child(_balance_label)


func _build_footer(parent: VBoxContainer) -> void:
	var footer := HBoxContainer.new()
	footer.add_theme_constant_override("separation", 8)
	parent.add_child(footer)

	_close_button = Button.new()
	_close_button.name = "CloseButton"
	_close_button.text = "[ESC] SALIR"
	_close_button.focus_mode = Control.FOCUS_ALL
	_close_button.custom_minimum_size = Vector2(96.0, 22.0)
	_close_button.add_theme_font_size_override("font_size", 9)
	_close_button.add_theme_color_override("font_color", ShopTheme.COLOR_BONE_TEXT)
	_close_button.add_theme_color_override("font_hover_color", ShopTheme.COLOR_GOLD_BRIGHT)
	_close_button.add_theme_constant_override("outline_size", 1)
	_close_button.add_theme_color_override("font_outline_color", ShopTheme.COLOR_OUTLINE)
	_apply_close_button_styles(_close_button)
	_close_button.pressed.connect(close_shop)
	footer.add_child(_close_button)

	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	footer.add_child(spacer)

	_next_round_button = Button.new()
	_next_round_button.name = "StartNextRoundButton"
	_next_round_button.text = "[N] INICIAR SIGUIENTE RONDA"
	_next_round_button.focus_mode = Control.FOCUS_ALL
	_next_round_button.custom_minimum_size = Vector2(182.0, 22.0)
	_next_round_button.add_theme_font_size_override("font_size", 9)
	_next_round_button.add_theme_color_override("font_color", ShopTheme.COLOR_GOLD_BRIGHT)
	_next_round_button.add_theme_color_override("font_hover_color", ShopTheme.COLOR_BONE_TEXT)
	_next_round_button.add_theme_color_override("font_disabled_color", ShopTheme.COLOR_MUTED_TEXT)
	_next_round_button.add_theme_constant_override("outline_size", 2)
	_next_round_button.add_theme_color_override("font_outline_color", ShopTheme.COLOR_OUTLINE)
	_apply_next_button_styles(_next_round_button)
	_next_round_button.pressed.connect(_on_start_next_round_pressed)
	footer.add_child(_next_round_button)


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


func _populate_offers() -> void:
	_clear_offer_container(_always_container)
	_clear_offer_container(_random_grid)
	_always_entries.clear()
	_random_entries.clear()

	for item: Resource in ShopManager.current_always_offers:
		var entry: Dictionary = _create_relic_card(item)
		_always_container.add_child(entry["root"] as Control)
		_always_entries.append(entry)

	for item: Resource in ShopManager.current_random_offers:
		var entry: Dictionary = _create_random_card(item)
		_random_grid.add_child(entry["root"] as Control)
		_random_entries.append(entry)

	_refresh_all_cards()
	_wire_focus_navigation()


func _clear_offer_container(container: Control) -> void:
	for child: Node in container.get_children():
		container.remove_child(child)
		child.queue_free()


func _create_relic_card(item: Resource) -> Dictionary:
	var btn := Button.new()
	btn.focus_mode = Control.FOCUS_ALL
	btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn.custom_minimum_size = Vector2(0.0, ALWAYS_CARD_HEIGHT)
	btn.text = ""
	_apply_relic_styles(btn)
	btn.pressed.connect(_on_offer_pressed.bind(item, true))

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


func _create_random_card(item: Resource) -> Dictionary:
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
	buy_btn.pressed.connect(_on_offer_pressed.bind(item, false))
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


func _refresh_all_cards() -> void:
	for entry: Dictionary in _always_entries:
		_refresh_relic_card(entry)
	for entry: Dictionary in _random_entries:
		_refresh_random_card(entry)


func _refresh_relic_card(entry: Dictionary) -> void:
	var item := entry["item"] as Resource
	var btn := entry["button"] as Button
	var icon_frame := entry["icon_frame"] as PanelContainer
	var icon_rect := entry["icon_rect"] as TextureRect
	var name_label := entry["name_label"] as Label
	var stat_label := entry["stat_label"] as Label
	var price_label := entry["price_label"] as Label

	var price: int = _get_item_price(item)
	var affordable: bool = CurrencyManager.can_afford(price)
	btn.disabled = not affordable

	name_label.text = _get_item_name(item).to_upper()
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

	var icon_tex: Texture2D = _get_item_icon(item, affordable)
	icon_rect.texture = icon_tex
	icon_frame.visible = icon_tex != null
	icon_frame.add_theme_stylebox_override(
		"panel", _style_icon_frame if affordable else _style_icon_frame_disabled
	)


func _refresh_random_card(entry: Dictionary) -> void:
	var item := entry["item"] as Resource
	var card := entry["card"] as PanelContainer
	var stripe := entry["stripe"] as ColorRect
	var btn := entry["button"] as Button
	var icon_frame := entry["icon_frame"] as PanelContainer
	var icon_rect := entry["icon_rect"] as TextureRect
	var name_label := entry["name_label"] as Label
	var pips_label := entry["pips_label"] as Label
	var desc_label := entry["desc_label"] as RichTextLabel

	var item_id: StringName = ShopManager.get_item_id(item)
	var price: int = _get_item_price(item)
	var already_bought: bool = _purchased_random_ids.has(item_id)
	var maxed: bool = ShopManager.is_max_level(item)
	var affordable: bool = CurrencyManager.can_afford(price)
	var can_buy: bool = not already_bought and not maxed and affordable

	btn.disabled = not can_buy
	card.add_theme_stylebox_override("panel", _style_card_normal if can_buy else _style_card_disabled)
	var cat_color: Color = _get_category_color(item)
	stripe.color = cat_color if can_buy else ShopTheme.COLOR_IRON_DIM

	name_label.text = _get_item_name(item).to_upper()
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

	var icon_tex: Texture2D = _get_item_icon(item, can_buy)
	icon_rect.texture = icon_tex
	icon_frame.visible = icon_tex != null
	icon_frame.add_theme_stylebox_override(
		"panel", _style_icon_frame if can_buy else _style_icon_frame_disabled
	)


func _on_offer_pressed(item: Resource, is_always: bool) -> void:
	if not _is_open or item == null:
		return
	var item_id: StringName = ShopManager.get_item_id(item)
	if not is_always and _purchased_random_ids.has(item_id):
		return
	if ShopManager.is_max_level(item):
		return
	var price: int = _get_item_price(item)
	if not CurrencyManager.spend(price):
		return
	var new_level: int = ShopManager.register_purchase(item)
	if not is_always and item_id != &"":
		_purchased_random_ids[item_id] = true
	if sfx_upgrade_buy != null:
		AudioManager.play_sfx(sfx_upgrade_buy)
	purchase_completed.emit(item, new_level)
	_update_balance_label()
	_update_header_state()
	_refresh_all_cards()
	_ensure_valid_focus()


func _on_balance_changed(_new_balance: int, _delta: int) -> void:
	_update_balance_label()
	if _is_open:
		_refresh_all_cards()


func _on_player_health_changed(current: float, maximum: float) -> void:
	if _health_label != null:
		_health_label.text = "VIDA %d/%d" % [int(round(current)), int(round(maximum))]


func _on_player_faith_changed(current: float, maximum: float) -> void:
	if _faith_label != null:
		_faith_label.text = "FE %d/%d" % [int(round(current)), int(round(maximum))]


func _on_offer_generated(_always: Array[Resource], _random: Array[Resource]) -> void:
	_purchased_random_ids.clear()


func _on_start_next_round_pressed() -> void:
	if _round_manager == null or not is_instance_valid(_round_manager):
		_round_manager = get_tree().get_first_node_in_group("round_manager") as RoundManager
	close_shop()
	if _round_manager != null and _round_manager.get_state() == RoundManager.State.REST:
		_round_manager.start_next_round()


func _can_start_next_round() -> bool:
	if _round_manager == null or not is_instance_valid(_round_manager):
		_round_manager = get_tree().get_first_node_in_group("round_manager") as RoundManager
	if _round_manager == null:
		return false
	return _round_manager.get_state() == RoundManager.State.REST


func _update_next_round_button() -> void:
	if _next_round_button == null:
		return
	_next_round_button.disabled = not _can_start_next_round()


func _update_header_state() -> void:
	if _subtitle_label != null:
		var round_num: int = 0
		if _round_manager != null and is_instance_valid(_round_manager):
			round_num = _round_manager.get_current_round()
		if round_num > 0:
			_subtitle_label.text = "ALTAR DEL DESCANSO · RONDA %d" % round_num
		else:
			_subtitle_label.text = "ALTAR DEL DESCANSO"
	if _player != null and is_instance_valid(_player) and _player.stats != null:
		_on_player_health_changed(_player.get_health(), _player.stats.max_health)
		_on_player_faith_changed(_player.get_faith(), _player.stats.max_faith)


func _update_balance_label() -> void:
	if _balance_label == null:
		return
	_balance_label.text = "%d" % CurrencyManager.balance


func _wire_focus_navigation() -> void:
	var rows: Array[Array] = []
	var all_buttons: Array[Button] = []

	var always_row: Array[Button] = []
	for entry: Dictionary in _always_entries:
		var btn := entry["button"] as Button
		always_row.append(btn)
		all_buttons.append(btn)
	if not always_row.is_empty():
		rows.append(always_row)

	var current_row: Array[Button] = []
	for entry: Dictionary in _random_entries:
		var btn := entry["button"] as Button
		current_row.append(btn)
		all_buttons.append(btn)
		if current_row.size() == 2:
			rows.append(current_row)
			current_row = []
	if not current_row.is_empty():
		rows.append(current_row)

	var footer_row: Array[Button] = []
	if _close_button != null:
		footer_row.append(_close_button)
		all_buttons.append(_close_button)
	if _next_round_button != null:
		footer_row.append(_next_round_button)
		all_buttons.append(_next_round_button)
	if not footer_row.is_empty():
		rows.append(footer_row)

	var row_count: int = rows.size()
	for r: int in row_count:
		var row: Array = rows[r]
		var prev_row: Array = rows[(r - 1 + row_count) % row_count]
		var next_row: Array = rows[(r + 1) % row_count]
		var col_count: int = row.size()
		for c: int in col_count:
			var btn := row[c] as Button
			var left_btn := row[(c - 1 + col_count) % col_count] as Button
			var right_btn := row[(c + 1) % col_count] as Button
			var top_btn := prev_row[mini(c, prev_row.size() - 1)] as Button
			var bottom_btn := next_row[mini(c, next_row.size() - 1)] as Button
			btn.focus_neighbor_left = left_btn.get_path()
			btn.focus_neighbor_right = right_btn.get_path()
			btn.focus_neighbor_top = top_btn.get_path()
			btn.focus_neighbor_bottom = bottom_btn.get_path()

	var total: int = all_buttons.size()
	for i: int in total:
		var btn: Button = all_buttons[i]
		btn.focus_next = all_buttons[(i + 1) % total].get_path()
		btn.focus_previous = all_buttons[(i - 1 + total) % total].get_path()


func _focus_initial_button() -> void:
	if not _is_open:
		return
	var target: Button = _find_first_enabled_button()
	if target != null:
		target.grab_focus()


func _ensure_valid_focus() -> void:
	if not _is_open:
		return
	var focused := get_viewport().gui_get_focus_owner() as Button
	if focused != null and not focused.disabled:
		return
	var target: Button = _find_first_enabled_button()
	if target != null:
		target.grab_focus()


func _find_first_enabled_button() -> Button:
	for entry: Dictionary in _always_entries:
		var btn := entry["button"] as Button
		if not btn.disabled:
			return btn
	for entry: Dictionary in _random_entries:
		var btn := entry["button"] as Button
		if not btn.disabled:
			return btn
	return _close_button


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
		&"personaje_vida_max":
			text = "[color=%s]+%d HP[/color] a la vida máxima" % [num_hex, flat]
		&"personaje_dash":
			text = "[color=%s]+%d[/color] carga máxima de dash" % [num_hex, flat]
		&"personaje_velocidad":
			text = "[color=%s]+%d%%[/color] velocidad de movimiento" % [num_hex, pct]
		&"personaje_doble_salto":
			text = "Desbloquea [color=%s]+%d[/color] salto en el aire" % [num_hex, flat]
		&"personaje_dash_aire":
			text = "Permite usar el [color=%s]dash en el aire[/color]" % num_hex
		&"habilidad_tajo_distancia":
			text = "Desbloquea [color=%s]tajo ígneo[/color] a distancia" % accent_hex
	return text


func _get_item_name(item: Resource) -> String:
	if item is UpgradeData:
		return (item as UpgradeData).nombre
	if item is FaithPowerData:
		return (item as FaithPowerData).nombre
	if item is ShopWeaponData:
		return (item as ShopWeaponData).nombre
	return ""


func _get_item_price(item: Resource) -> int:
	if item is UpgradeData:
		return maxi((item as UpgradeData).precio, 0)
	if item is FaithPowerData:
		return maxi((item as FaithPowerData).precio_tienda, 0)
	if item is ShopWeaponData:
		return maxi((item as ShopWeaponData).precio_tienda, 0)
	return 0


func _get_item_icon(item: Resource, enabled: bool) -> Texture2D:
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
