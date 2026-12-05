class_name FaithPowerBar
extends Control
## Barra inferior PSX/gótica: 3 slots de Poderes de Fe [1-3] + slot de arma [E] (#80).

const SLOT_COUNT: int = 3
const SLOT_SIZE: float = 50.0
const ICON_SIZE: float = 34.0
const DIVIDER_HEIGHT: float = 38.0
const MAX_LEVEL_PIPS: int = 5
const ICON_FLAME_SWORD: Texture2D = preload("res://assets/icons/shop/icon_flame_sword.png")
const ICON_FLAME_SWORD_GRAY: Texture2D = preload(
	"res://assets/icons/shop/icon_flame_sword_gray.png"
)
const COLOR_DIMMED_MODULATE := Color(1.0, 1.0, 1.0, 0.55)
const COLOR_LOCKED_ICON_MODULATE := Color(1.0, 1.0, 1.0, 0.35)

var _manager: FaithPowerManager
var _player: Player
var _weapon_manager: WeaponManager
var _sword: Sword
var _current_faith: float = 0.0
var _sword_unlocked: bool = false
var _sword_charging: bool = false
var _sword_cooldown: float = 0.0
var _sword_equipped: bool = false
var _slot_states: Array[Dictionary] = []
var _slot_widgets: Array[Dictionary] = []
var _sword_widgets: Dictionary = {}

var _style_empty: StyleBoxFlat
var _style_ready: StyleBoxFlat
var _style_low_faith: StyleBoxFlat
var _style_cooldown: StyleBoxFlat
var _style_active: StyleBoxFlat
var _style_sword_ready: StyleBoxFlat
var _style_key_active: StyleBoxFlat
var _style_key_empty: StyleBoxFlat
var _style_key_sword: StyleBoxFlat

@onready var _slots_container: HBoxContainer = $SlotsContainer


func _ready() -> void:
	_init_styles()
	_build_slot_cards()
	_build_sword_divider_and_slot()
	_refresh_key_badges()
	if not DisplayConfig.changed.is_connected(_refresh_key_badges):
		DisplayConfig.changed.connect(_refresh_key_badges)
	_connect_sources.call_deferred()


func _exit_tree() -> void:
	if DisplayConfig.changed.is_connected(_refresh_key_badges):
		DisplayConfig.changed.disconnect(_refresh_key_badges)
	if is_instance_valid(_manager):
		if _manager.slots_updated.is_connected(_on_slots_updated):
			_manager.slots_updated.disconnect(_on_slots_updated)
		if _manager.cooldown_updated.is_connected(_on_cooldown_updated):
			_manager.cooldown_updated.disconnect(_on_cooldown_updated)
	if is_instance_valid(_player) and _player.faith_changed.is_connected(_on_faith_changed):
		_player.faith_changed.disconnect(_on_faith_changed)
	if (
		is_instance_valid(_weapon_manager)
		and _weapon_manager.weapon_changed.is_connected(_on_weapon_changed)
	):
		_weapon_manager.weapon_changed.disconnect(_on_weapon_changed)
	if (
		is_instance_valid(_sword)
		and _sword.ability_state_changed.is_connected(_on_sword_ability_state_changed)
	):
		_sword.ability_state_changed.disconnect(_on_sword_ability_state_changed)


func _init_styles() -> void:
	_style_empty = ShopTheme.make_box(
		ShopTheme.COLOR_OBSIDIAN_EMPTY, ShopTheme.COLOR_IRON_DIM, 2, 0.0, 0.0, false
	)
	_style_ready = ShopTheme.make_box(
		ShopTheme.COLOR_OBSIDIAN_HUD, ShopTheme.COLOR_SPECTRAL_CYAN, 2, 0.0, 0.0, true
	)
	_style_low_faith = ShopTheme.make_box(
		ShopTheme.COLOR_OBSIDIAN_HUD, ShopTheme.COLOR_IRON_BORDER, 2, 0.0, 0.0, true
	)
	_style_cooldown = ShopTheme.make_box(
		ShopTheme.COLOR_OBSIDIAN_HUD, ShopTheme.COLOR_MUTED_TEXT, 2, 0.0, 0.0, true
	)
	_style_active = ShopTheme.make_box(
		ShopTheme.COLOR_OBSIDIAN_HUD, ShopTheme.COLOR_AMBER, 2, 0.0, 0.0, true
	)
	_style_sword_ready = ShopTheme.make_box(
		ShopTheme.COLOR_OBSIDIAN_HUD, ShopTheme.COLOR_CRIMSON, 2, 0.0, 0.0, true
	)
	_style_key_active = ShopTheme.make_box(
		ShopTheme.COLOR_OBSIDIAN_SHOP, ShopTheme.COLOR_GOLD, 1, 2.0, 0.0, false
	)
	_style_key_empty = ShopTheme.make_box(
		ShopTheme.COLOR_OBSIDIAN_EMPTY, ShopTheme.COLOR_IRON_DIM, 1, 2.0, 0.0, false
	)
	_style_key_sword = ShopTheme.make_box(
		ShopTheme.COLOR_CRIMSON_BG, ShopTheme.COLOR_GOLD, 1, 2.0, 0.0, false
	)


## Re-viste la barra con el estilo de HUD elegido (colores, tamaño y posición).
func apply_hud_style(style: HudStyleData) -> void:
	if style == null:
		return
	var classic: bool = style.layout == HudStyleData.Layout.CLASSIC
	var tiles: bool = not classic and style.powers_tiles
	if classic:
		_init_styles()
	elif tiles:
		_init_tile_styles(style)
	else:
		_init_hud_styles(style)
	_place_for_style(style, classic)
	if _slot_widgets.is_empty():
		return
	_place_key_badges(tiles)
	_refresh_all_slots()
	_refresh_sword_slot()
	_refresh_key_badges()


func _init_hud_styles(style: HudStyleData) -> void:
	var bg: Color = style.color_bg
	var width: int = 2
	var dim_border: Color = style.color_main.darkened(0.65)
	_style_empty = ShopTheme.make_box(
		Color(bg, bg.a * 0.6), style.color_dim, width, 0.0, 0.0, false
	)
	_style_ready = ShopTheme.make_box(bg, style.color_main, width, 0.0, 0.0, false)
	_style_low_faith = ShopTheme.make_box(bg, dim_border, width, 0.0, 0.0, false)
	_style_cooldown = ShopTheme.make_box(bg, Color(0.5, 0.5, 0.55), width, 0.0, 0.0, false)
	_style_active = ShopTheme.make_box(bg, style.color_faith, width, 0.0, 0.0, false)
	_style_sword_ready = ShopTheme.make_box(bg, style.color_low, width, 0.0, 0.0, false)
	_style_key_active = ShopTheme.make_box(bg, style.color_main, 1, 2.0, 0.0, false)
	_style_key_empty = ShopTheme.make_box(bg, style.color_dim, 1, 2.0, 0.0, false)
	_style_key_sword = ShopTheme.make_box(
		style.color_low.darkened(0.6), style.color_main, 1, 2.0, 0.0, false
	)


## Fichas claras (estilo Overwatch): fondo hueso, línea de color abajo y la tecla debajo.
func _init_tile_styles(style: HudStyleData) -> void:
	var light := Color(0.9, 0.87, 0.82, 0.95)
	_style_empty = ShopTheme.make_box(
		Color(0.06, 0.03, 0.04, 0.55), style.color_dim, 1, 0.0, 0.0, false
	)
	_style_ready = _tile_box(light, style.color_accent, 3)
	_style_low_faith = _tile_box(Color(0.6, 0.57, 0.54, 0.9), style.color_accent.darkened(0.6), 3)
	_style_cooldown = _tile_box(Color(0.38, 0.36, 0.36, 0.9), Color(0.5, 0.5, 0.55), 3)
	_style_active = ShopTheme.make_box(
		Color(0.95, 0.92, 0.86), style.color_faith, 3, 0.0, 0.0, false
	)
	_style_sword_ready = _tile_box(light, style.color_low, 3)
	var key_bg := Color(0.0, 0.0, 0.0, 0.65)
	_style_key_active = ShopTheme.make_box(key_bg, style.color_accent, 1, 3.0, 0.0, false)
	_style_key_empty = ShopTheme.make_box(key_bg, style.color_dim, 1, 3.0, 0.0, false)
	_style_key_sword = ShopTheme.make_box(key_bg, style.color_low, 1, 3.0, 0.0, false)


func _tile_box(bg: Color, line: Color, line_width: int) -> StyleBoxFlat:
	return ShopTheme.make_asym_box(bg, line, 0, 0, 0, line_width, 0.0, 0.0, false)


## Tecla debajo de la ficha (`below`) o en la esquina superior izquierda (original).
func _place_key_badges(below: bool) -> void:
	var all_widgets: Array[Dictionary] = _slot_widgets.duplicate()
	if not _sword_widgets.is_empty():
		all_widgets.append(_sword_widgets)
	for widgets: Dictionary in all_widgets:
		var badge := widgets["key_badge"] as PanelContainer
		var min_size: Vector2 = badge.get_combined_minimum_size()
		if below:
			badge.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
			badge.grow_horizontal = Control.GROW_DIRECTION_BOTH
			badge.grow_vertical = Control.GROW_DIRECTION_END
			badge.offset_left = -min_size.x * 0.5
			badge.offset_right = min_size.x * 0.5
			badge.offset_top = 4.0
			badge.offset_bottom = 4.0 + min_size.y
		else:
			badge.set_anchors_preset(Control.PRESET_TOP_LEFT)
			badge.grow_horizontal = Control.GROW_DIRECTION_END
			badge.grow_vertical = Control.GROW_DIRECTION_END
			badge.offset_left = 1.0
			badge.offset_top = 1.0
			badge.offset_right = 1.0 + min_size.x
			badge.offset_bottom = 1.0 + min_size.y


func _place_for_style(style: HudStyleData, classic: bool) -> void:
	var width: float = 226.0
	var height: float = 50.0
	var margin: float = 12.0 if classic else float(style.margin)
	var extra: float = 0.0 if classic else style.powers_extra_bottom
	var anchor_x: float = 0.5
	var pivot_x: float = width * 0.5
	if not classic and style.powers_anchor == HudStyleData.PowersAnchor.BOTTOM_LEFT:
		anchor_x = 0.0
		pivot_x = 0.0
	elif not classic and style.powers_anchor == HudStyleData.PowersAnchor.BOTTOM_RIGHT:
		anchor_x = 1.0
		pivot_x = width
	anchor_left = anchor_x
	anchor_right = anchor_x
	anchor_top = 1.0
	anchor_bottom = 1.0
	var left_edge: float = -width * 0.5
	if anchor_x == 0.0:
		left_edge = margin
	elif anchor_x == 1.0:
		left_edge = -margin - width
	offset_left = left_edge
	offset_right = left_edge + width
	offset_bottom = -(margin + extra)
	offset_top = offset_bottom - height
	pivot_offset = Vector2(pivot_x, height)
	scale = Vector2.ONE * (1.0 if classic else style.powers_scale)


func _build_slot_cards() -> void:
	_slot_states.clear()
	_slot_widgets.clear()
	for i: int in SLOT_COUNT:
		var panel := PanelContainer.new()
		panel.name = "FaithSlot%d" % (i + 1)
		panel.custom_minimum_size = Vector2(SLOT_SIZE, SLOT_SIZE)
		panel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		panel.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
		panel.add_theme_stylebox_override("panel", _style_empty)
		_slots_container.add_child(panel)

		var canvas := Control.new()
		canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
		canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
		panel.add_child(canvas)

		var icon_rect := _create_slot_icon(canvas)

		var empty_dash := Label.new()
		empty_dash.name = "EmptyDash"
		empty_dash.text = "—"
		empty_dash.set_anchors_preset(Control.PRESET_FULL_RECT)
		empty_dash.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		empty_dash.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		empty_dash.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ShopTheme.style_hud_label(empty_dash, 11, ShopTheme.COLOR_MUTED_TEXT, 2)
		canvas.add_child(empty_dash)

		var cooldown_overlay := _create_cooldown_overlay(canvas)
		var timer_label := _create_timer_label(canvas)
		var key_pair: Dictionary = _create_key_badge(canvas, "%d" % (i + 1))

		var level_label := Label.new()
		level_label.name = "LevelLabel"
		level_label.text = ""
		level_label.set_anchors_preset(Control.PRESET_TOP_RIGHT)
		level_label.offset_left = -28.0
		level_label.offset_right = -2.0
		level_label.offset_top = 0.0
		level_label.offset_bottom = 13.0
		level_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		level_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ShopTheme.style_hud_label(level_label, 9, ShopTheme.COLOR_GOLD_BRIGHT, 2)
		canvas.add_child(level_label)

		var cost_label := _create_bottom_label(canvas, "CostLabel", 9)

		var state_entry: Dictionary = {
			"slot_index": i,
			"power": null,
			"level": 0,
			"cooldown": 0.0,
			"cooldown_max": 0.0,
			"active_remaining": 0.0,
		}
		_slot_states.append(state_entry)

		var widget_entry: Dictionary = {
			"panel": panel,
			"icon_rect": icon_rect,
			"empty_dash": empty_dash,
			"cooldown_overlay": cooldown_overlay,
			"timer_label": timer_label,
			"key_badge": key_pair["badge"],
			"key_label": key_pair["label"],
			"level_label": level_label,
			"cost_label": cost_label,
		}
		_slot_widgets.append(widget_entry)


func _build_sword_divider_and_slot() -> void:
	var divider_wrap := CenterContainer.new()
	divider_wrap.name = "AbilityDivider"
	divider_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	divider_wrap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_slots_container.add_child(divider_wrap)

	var divider := ColorRect.new()
	divider.custom_minimum_size = Vector2(2.0, DIVIDER_HEIGHT)
	divider.color = ShopTheme.COLOR_IRON_BORDER
	divider.mouse_filter = Control.MOUSE_FILTER_IGNORE
	divider_wrap.add_child(divider)

	var panel := PanelContainer.new()
	panel.name = "FlameSwordSlot"
	panel.custom_minimum_size = Vector2(SLOT_SIZE, SLOT_SIZE)
	panel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	panel.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_theme_stylebox_override("panel", _style_empty)
	_slots_container.add_child(panel)

	var canvas := Control.new()
	canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(canvas)

	var icon_rect := _create_slot_icon(canvas)
	var cooldown_overlay := _create_cooldown_overlay(canvas)
	var timer_label := _create_timer_label(canvas)
	var key_pair: Dictionary = _create_key_badge(canvas, "E")
	var status_label := _create_bottom_label(canvas, "SwordStatusLabel", 9)

	_sword_widgets = {
		"panel": panel,
		"icon_rect": icon_rect,
		"cooldown_overlay": cooldown_overlay,
		"timer_label": timer_label,
		"key_badge": key_pair["badge"],
		"key_label": key_pair["label"],
		"status_label": status_label,
	}


func _create_slot_icon(parent: Control) -> TextureRect:
	var icon_rect := TextureRect.new()
	icon_rect.name = "IconRect"
	icon_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon_rect.set_anchors_preset(Control.PRESET_CENTER)
	icon_rect.offset_left = -ICON_SIZE * 0.5
	icon_rect.offset_right = ICON_SIZE * 0.5
	icon_rect.offset_top = -ICON_SIZE * 0.5 - 3.0
	icon_rect.offset_bottom = ICON_SIZE * 0.5 - 3.0
	icon_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	icon_rect.visible = false
	parent.add_child(icon_rect)
	return icon_rect


func _create_cooldown_overlay(parent: Control) -> ColorRect:
	var overlay := ColorRect.new()
	overlay.name = "CooldownOverlay"
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.color = ShopTheme.COLOR_COOLDOWN_OVERLAY
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.visible = false
	parent.add_child(overlay)
	return overlay


func _create_timer_label(parent: Control) -> Label:
	var label := Label.new()
	label.name = "TimerLabel"
	label.text = ""
	label.set_anchors_preset(Control.PRESET_FULL_RECT)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ShopTheme.style_hud_label(label, 11, ShopTheme.COLOR_BONE_TEXT, 2)
	label.visible = false
	parent.add_child(label)
	return label


func _create_key_badge(parent: Control, key_text: String) -> Dictionary:
	var badge := PanelContainer.new()
	badge.name = "KeyBadge"
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	badge.position = Vector2(1.0, 1.0)
	badge.custom_minimum_size = Vector2(12.0, 12.0)
	badge.add_theme_stylebox_override("panel", _style_key_empty)
	parent.add_child(badge)

	var label := Label.new()
	label.text = key_text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ShopTheme.style_hud_label(label, 9, ShopTheme.COLOR_MUTED_TEXT, 2)
	badge.add_child(label)
	return {"badge": badge, "label": label}


func _create_bottom_label(parent: Control, node_name: String, font_size: int) -> Label:
	var label := Label.new()
	label.name = node_name
	label.text = ""
	label.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	label.offset_top = -13.0
	label.offset_bottom = 0.0
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ShopTheme.style_hud_label(label, font_size, ShopTheme.COLOR_SPECTRAL_CYAN, 2)
	parent.add_child(label)
	return label


func _connect_sources() -> void:
	_player = get_tree().get_first_node_in_group("player") as Player
	if _player != null:
		if not _player.faith_changed.is_connected(_on_faith_changed):
			_player.faith_changed.connect(_on_faith_changed)
		_current_faith = _player.get_faith()

	_manager = get_tree().get_first_node_in_group("faith_power_manager") as FaithPowerManager
	if _manager != null:
		if not _manager.slots_updated.is_connected(_on_slots_updated):
			_manager.slots_updated.connect(_on_slots_updated)
		if not _manager.cooldown_updated.is_connected(_on_cooldown_updated):
			_manager.cooldown_updated.connect(_on_cooldown_updated)
		_on_slots_updated(_manager.get_slots_snapshot())
	else:
		_refresh_all_slots()

	_weapon_manager = get_tree().get_first_node_in_group("weapon_manager") as WeaponManager
	if _weapon_manager != null:
		if not _weapon_manager.weapon_changed.is_connected(_on_weapon_changed):
			_weapon_manager.weapon_changed.connect(_on_weapon_changed)
		_bind_sword()
	_refresh_sword_slot()


func _bind_sword() -> void:
	var found_sword: Sword = null
	if _weapon_manager != null and is_instance_valid(_weapon_manager):
		_sword_equipped = _weapon_manager.get_current_weapon() is Sword
		for weapon: Weapon in _weapon_manager.get_weapons():
			if weapon is Sword:
				found_sword = weapon as Sword
				break
	else:
		_sword_equipped = false

	if _sword != found_sword:
		if (
			is_instance_valid(_sword)
			and _sword.ability_state_changed.is_connected(_on_sword_ability_state_changed)
		):
			_sword.ability_state_changed.disconnect(_on_sword_ability_state_changed)
		_sword = found_sword
		if (
			_sword != null
			and not _sword.ability_state_changed.is_connected(_on_sword_ability_state_changed)
		):
			_sword.ability_state_changed.connect(_on_sword_ability_state_changed)

	if _sword != null and is_instance_valid(_sword):
		_sword_unlocked = _sword.is_flame_slash_unlocked()
		_sword_charging = _sword.is_charging_ability()
		_sword_cooldown = _sword.get_ability_cooldown_left()
	else:
		_sword_unlocked = false
		_sword_charging = false
		_sword_cooldown = 0.0


func _on_weapon_changed(weapon: Weapon) -> void:
	_sword_equipped = weapon is Sword
	_bind_sword()
	_refresh_sword_slot()


func _on_sword_ability_state_changed(unlocked: bool, charging: bool, cooldown_left: float) -> void:
	_sword_unlocked = unlocked
	_sword_charging = charging
	_sword_cooldown = cooldown_left
	_refresh_sword_slot()


func _on_slots_updated(slots: Array[Dictionary]) -> void:
	for i: int in mini(slots.size(), SLOT_COUNT):
		_slot_states[i] = slots[i].duplicate()
	_refresh_all_slots()


func _on_cooldown_updated(
	slot_index: int, remaining: float, duration: float, active_remaining: float
) -> void:
	if slot_index < 0 or slot_index >= SLOT_COUNT:
		return
	var state: Dictionary = _slot_states[slot_index]
	state["cooldown"] = remaining
	state["cooldown_max"] = duration
	state["active_remaining"] = active_remaining
	_refresh_slot(slot_index)


func _on_faith_changed(current: float, _maximum: float) -> void:
	if is_equal_approx(_current_faith, current):
		return
	_current_faith = current
	_refresh_all_slots()


func _refresh_all_slots() -> void:
	for i: int in SLOT_COUNT:
		_refresh_slot(i)


func _refresh_slot(index: int) -> void:
	var state: Dictionary = _slot_states[index]
	var widgets: Dictionary = _slot_widgets[index]
	var panel := widgets["panel"] as PanelContainer
	var icon_rect := widgets["icon_rect"] as TextureRect
	var empty_dash := widgets["empty_dash"] as Label
	var cooldown_overlay := widgets["cooldown_overlay"] as ColorRect
	var timer_label := widgets["timer_label"] as Label
	var key_badge := widgets["key_badge"] as PanelContainer
	var key_label := widgets["key_label"] as Label
	var level_label := widgets["level_label"] as Label
	var cost_label := widgets["cost_label"] as Label

	var power := state.get("power") as FaithPowerData
	var level: int = int(state.get("level", 0))
	var cooldown: float = float(state.get("cooldown", 0.0))
	var active_left: float = float(state.get("active_remaining", 0.0))

	if power == null or level <= 0:
		var locked_icon: Texture2D = null
		if power != null:
			locked_icon = power.icon_disabled if power.icon_disabled != null else power.icon
		_set_slot_icon(icon_rect, locked_icon)
		empty_dash.visible = power == null
		cooldown_overlay.visible = power != null
		timer_label.visible = false
		_set_label_text(timer_label, "")
		_set_label_text(level_label, "")
		_set_label_text(cost_label, "")
		key_badge.add_theme_stylebox_override("panel", _style_key_empty)
		key_label.add_theme_color_override("font_color", ShopTheme.COLOR_MUTED_TEXT)
		panel.add_theme_stylebox_override("panel", _style_empty)
		return

	empty_dash.visible = false
	key_badge.add_theme_stylebox_override("panel", _style_key_active)
	key_label.add_theme_color_override("font_color", ShopTheme.COLOR_GOLD)
	_set_label_text(level_label, "•".repeat(clampi(level, 1, MAX_LEVEL_PIPS)))

	var affordable: bool = _current_faith >= power.costo_fe
	var is_active: bool = active_left > 0.0
	var is_cooling: bool = cooldown > 0.0
	var is_ready: bool = not is_active and not is_cooling and affordable
	var target_icon: Texture2D = power.icon if is_ready else power.icon_disabled
	if target_icon == null:
		target_icon = power.icon if power.icon != null else power.icon_disabled
	_set_slot_icon(icon_rect, target_icon)

	if is_active:
		cooldown_overlay.visible = true
		timer_label.visible = true
		_set_label_text(timer_label, "%.1fs" % active_left)
		timer_label.add_theme_color_override("font_color", ShopTheme.COLOR_AMBER)
		_set_label_text(cost_label, "")
		panel.add_theme_stylebox_override("panel", _style_active)
	elif is_cooling:
		cooldown_overlay.visible = true
		timer_label.visible = true
		_set_label_text(timer_label, "%.1fs" % cooldown)
		timer_label.add_theme_color_override("font_color", ShopTheme.COLOR_BONE_TEXT)
		_set_label_text(cost_label, "")
		panel.add_theme_stylebox_override("panel", _style_cooldown)
	else:
		cooldown_overlay.visible = false
		timer_label.visible = false
		_set_label_text(timer_label, "")
		var cost: int = int(round(power.costo_fe))
		_set_label_text(cost_label, "%d Fe" % cost)
		var cost_color: Color = ShopTheme.COLOR_SPECTRAL_CYAN
		if not affordable:
			cost_color = ShopTheme.COLOR_CRIMSON
		cost_label.add_theme_color_override("font_color", cost_color)
		panel.add_theme_stylebox_override("panel", _style_ready if affordable else _style_low_faith)


func _refresh_sword_slot() -> void:
	if _sword_widgets.is_empty():
		return
	var panel := _sword_widgets["panel"] as PanelContainer
	var icon_rect := _sword_widgets["icon_rect"] as TextureRect
	var cooldown_overlay := _sword_widgets["cooldown_overlay"] as ColorRect
	var timer_label := _sword_widgets["timer_label"] as Label
	var key_badge := _sword_widgets["key_badge"] as PanelContainer
	var key_label := _sword_widgets["key_label"] as Label
	var status_label := _sword_widgets["status_label"] as Label

	if not _sword_unlocked:
		panel.modulate = Color.WHITE
		panel.add_theme_stylebox_override("panel", _style_empty)
		key_badge.add_theme_stylebox_override("panel", _style_key_empty)
		key_label.add_theme_color_override("font_color", ShopTheme.COLOR_MUTED_TEXT)
		_set_slot_icon(icon_rect, ICON_FLAME_SWORD_GRAY)
		icon_rect.modulate = COLOR_LOCKED_ICON_MODULATE
		cooldown_overlay.visible = false
		timer_label.visible = false
		_set_label_text(timer_label, "")
		_set_label_text(status_label, "")
		return

	icon_rect.modulate = Color.WHITE
	if _sword_charging:
		panel.modulate = Color.WHITE
		panel.add_theme_stylebox_override("panel", _style_active)
		key_badge.add_theme_stylebox_override("panel", _style_key_sword)
		key_label.add_theme_color_override("font_color", ShopTheme.COLOR_GOLD_BRIGHT)
		_set_slot_icon(icon_rect, ICON_FLAME_SWORD)
		cooldown_overlay.visible = false
		timer_label.visible = false
		_set_label_text(timer_label, "")
		_set_label_text(status_label, "CARGA")
		status_label.add_theme_color_override("font_color", ShopTheme.COLOR_AMBER)
	elif _sword_cooldown > 0.0:
		panel.modulate = Color.WHITE if _sword_equipped else COLOR_DIMMED_MODULATE
		panel.add_theme_stylebox_override("panel", _style_cooldown)
		key_badge.add_theme_stylebox_override("panel", _style_key_sword)
		key_label.add_theme_color_override("font_color", ShopTheme.COLOR_GOLD_BRIGHT)
		_set_slot_icon(icon_rect, ICON_FLAME_SWORD_GRAY)
		cooldown_overlay.visible = true
		timer_label.visible = true
		_set_label_text(timer_label, "%.1fs" % _sword_cooldown)
		timer_label.add_theme_color_override("font_color", ShopTheme.COLOR_BONE_TEXT)
		_set_label_text(status_label, "")
	elif _sword_equipped:
		panel.modulate = Color.WHITE
		panel.add_theme_stylebox_override("panel", _style_sword_ready)
		key_badge.add_theme_stylebox_override("panel", _style_key_sword)
		key_label.add_theme_color_override("font_color", ShopTheme.COLOR_GOLD_BRIGHT)
		_set_slot_icon(icon_rect, ICON_FLAME_SWORD)
		cooldown_overlay.visible = false
		timer_label.visible = false
		_set_label_text(timer_label, "")
		_set_label_text(status_label, "")
	else:
		panel.modulate = COLOR_DIMMED_MODULATE
		panel.add_theme_stylebox_override("panel", _style_low_faith)
		key_badge.add_theme_stylebox_override("panel", _style_key_active)
		key_label.add_theme_color_override("font_color", ShopTheme.COLOR_GOLD)
		_set_slot_icon(icon_rect, ICON_FLAME_SWORD_GRAY)
		cooldown_overlay.visible = false
		timer_label.visible = false
		_set_label_text(timer_label, "")
		_set_label_text(status_label, "")


func _set_slot_icon(icon_rect: TextureRect, tex: Texture2D) -> void:
	if icon_rect.texture != tex:
		icon_rect.texture = tex
	var should_show: bool = tex != null
	if icon_rect.visible != should_show:
		icon_rect.visible = should_show


func _set_label_text(label: Label, value: String) -> void:
	if label.text != value:
		label.text = value


func _refresh_key_badges() -> void:
	var power_actions: Array[StringName] = [
		&"faith_power_1",
		&"faith_power_2",
		&"faith_power_3",
	]
	for i: int in mini(_slot_widgets.size(), power_actions.size()):
		var widgets: Dictionary = _slot_widgets[i]
		var lbl := widgets.get("key_label") as Label
		if lbl != null:
			_set_label_text(lbl, _short_key_label(power_actions[i]))
	var sword_lbl := _sword_widgets.get("key_label") as Label
	if sword_lbl != null:
		_set_label_text(sword_lbl, _short_key_label(&"ability"))


func _short_key_label(action: StringName) -> String:
	var ev: InputEvent = DisplayConfig.get_action_event(action)
	if ev is InputEventMouseButton:
		var btn: MouseButton = (ev as InputEventMouseButton).button_index
		if btn == MOUSE_BUTTON_LEFT:
			return "LMB"
		if btn == MOUSE_BUTTON_RIGHT:
			return "RMB"
		if btn == MOUSE_BUTTON_MIDDLE:
			return "MMB"
		return "M%d" % int(btn)
	var text: String = DisplayConfig.format_event_label(ev)
	return text.substr(0, 4) if text.length() > 4 else text
