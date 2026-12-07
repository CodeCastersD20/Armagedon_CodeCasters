class_name FaithPowerBar
extends Control
## Barra centro-inferior de hierro y cadenas: 3 Poderes de Fe + habilidad de arma (#88).
## Centrada horizontalmente, nivelada con los bloques laterales y con estilos desde HudStyleData.

const SLOT_COUNT: int = 3
const SLOT_SIZE: float = 36.0
const ICON_SIZE: float = 20.0
const DOCK_WIDTH: float = 194.0
const DOCK_HEIGHT: float = 52.0
const MAX_LEVEL_PIPS: int = 5
const DEFAULT_STYLE: HudStyleData = preload("res://data/ui/hud/gothic.tres")
const ICON_FLAME_SWORD: Texture2D = preload("res://assets/icons/shop/icon_flame_sword.png")
const ICON_FLAME_SWORD_GRAY: Texture2D = preload(
	"res://assets/icons/shop/icon_flame_sword_gray.png"
)
const COLOR_READY_ICON_MODULATE := Color(1.16, 1.14, 1.10, 1.0)
const COLOR_DIMMED_MODULATE := Color(1.0, 1.0, 1.0, 0.55)
const COLOR_LOCKED_ICON_MODULATE := Color(0.85, 0.82, 0.84, 0.34)
const COLOR_COOLDOWN_SHROUD := Color(0.03, 0.02, 0.04, 0.72)
const COLOR_KEY_READY := Color(0.97, 0.90, 0.72, 1.0)
const COLOR_KEY_EMPTY := Color(0.76, 0.72, 0.68, 0.90)

var _style: HudStyleData = DEFAULT_STYLE
var _manager: FaithPowerManager
var _player: Player
var _weapon_manager: WeaponManager
var _sword: Sword
var _active_weapon: Weapon
var _weapon_ability: WeaponAbility
var _chain_divider: TextureRect
var _current_faith: float = 0.0
var _ability_unlocked: bool = false
var _ability_active: bool = false
var _ability_cooldown: float = 0.0
var _ability_cooldown_max: float = 1.0
var _ability_equipped: bool = false
var _slot_states: Array[Dictionary] = []
var _slot_widgets: Array[Dictionary] = []
var _weapon_widgets: Dictionary = {}

var _style_dock: StyleBox
var _style_empty: StyleBox
var _style_ready: StyleBox
var _style_low_faith: StyleBox
var _style_cooldown: StyleBox
var _style_active: StyleBox
var _style_weapon_ready: StyleBox
var _style_key_active: StyleBoxFlat
var _style_key_empty: StyleBoxFlat
var _style_key_weapon: StyleBoxFlat

@onready var _dock_frame: PanelContainer = $DockFrame
@onready var _slots_container: HBoxContainer = $DockFrame/SlotsContainer


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_init_styles()
	_dock_frame.add_theme_stylebox_override("panel", _style_dock)
	_build_slot_cards()
	_build_weapon_divider_and_slot()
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
	_disconnect_weapon_signals()


## Aplica el HudStyleData (texturas, StyleBoxes, margen inferior igual a los bloques laterales).
func apply_hud_style(style: HudStyleData) -> void:
	if style == null:
		return
	_style = style
	_init_styles()
	if _dock_frame != null:
		_dock_frame.add_theme_stylebox_override("panel", _style_dock)
	if _chain_divider != null:
		_chain_divider.texture = _style.resolve_texture(&"ability_chain")

	var margin: float = float(style.margin)
	var extra: float = style.powers_extra_bottom
	var anchor_x: float = 0.5
	var left_edge: float = -DOCK_WIDTH * 0.5
	var grow_h: Control.GrowDirection = Control.GROW_DIRECTION_BOTH
	if style.powers_anchor == HudStyleData.PowersAnchor.BOTTOM_LEFT:
		anchor_x = 0.0
		left_edge = margin
		grow_h = Control.GROW_DIRECTION_END
	elif style.powers_anchor == HudStyleData.PowersAnchor.BOTTOM_RIGHT:
		anchor_x = 1.0
		left_edge = -margin - DOCK_WIDTH
		grow_h = Control.GROW_DIRECTION_BEGIN
	anchor_left = anchor_x
	anchor_right = anchor_x
	anchor_top = 1.0
	anchor_bottom = 1.0
	grow_horizontal = grow_h
	grow_vertical = Control.GROW_DIRECTION_BEGIN
	offset_left = left_edge
	offset_right = left_edge + DOCK_WIDTH
	offset_bottom = -(margin + extra)
	offset_top = offset_bottom - DOCK_HEIGHT
	scale = Vector2.ONE
	if not _slot_widgets.is_empty():
		_refresh_all_slots()
		_refresh_weapon_slot()
		_refresh_key_badges()


func _init_styles() -> void:
	var s: HudStyleData = _style if _style != null else DEFAULT_STYLE
	_style_dock = s.make_ability_dock_style()
	_style_empty = s.make_ability_slot_style(Color(0.68, 0.64, 0.66, 0.84))
	_style_ready = s.make_ability_slot_style(Color(0.88, 1.02, 1.10, 0.98))
	_style_low_faith = s.make_ability_slot_style(Color(0.76, 0.58, 0.58, 0.90))
	_style_cooldown = s.make_ability_slot_style(Color(0.58, 0.56, 0.60, 0.92))
	_style_active = s.make_ability_slot_style(Color(1.16, 0.96, 0.66, 1.0))
	_style_weapon_ready = s.make_ability_slot_style(Color(1.12, 0.76, 0.66, 0.98))

	var key_bg := Color(0.05, 0.03, 0.04, 0.88)
	_style_key_active = s.make_key_badge_style(key_bg, ShopTheme.COLOR_GOLD)
	_style_key_empty = s.make_key_badge_style(key_bg, ShopTheme.COLOR_IRON_DIM)
	_style_key_weapon = s.make_key_badge_style(Color(0.20, 0.05, 0.06, 0.92), ShopTheme.COLOR_GOLD)


func _build_slot_cards() -> void:
	_slot_states.clear()
	_slot_widgets.clear()
	for i: int in SLOT_COUNT:
		var slot: Dictionary = _create_square_slot("FaithSlot%d" % (i + 1), "%d" % (i + 1))
		var canvas := slot["canvas"] as Control

		var level_label := Label.new()
		level_label.name = "LevelLabel"
		level_label.text = ""
		level_label.set_anchors_preset(Control.PRESET_TOP_RIGHT)
		level_label.offset_left = -22.0
		level_label.offset_right = -2.0
		level_label.offset_top = 0.0
		level_label.offset_bottom = 10.0
		level_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		level_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		level_label.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		ShopTheme.style_hud_label(level_label, 8, ShopTheme.COLOR_GOLD_BRIGHT, 1)
		canvas.add_child(level_label)

		slot["level_label"] = level_label
		_slot_widgets.append(slot)
		(
			_slot_states
			. append(
				{
					"slot_index": i,
					"power": null,
					"level": 0,
					"cooldown": 0.0,
					"cooldown_max": 0.0,
					"active_remaining": 0.0,
				}
			)
		)


func _build_weapon_divider_and_slot() -> void:
	_chain_divider = TextureRect.new()
	_chain_divider.name = "ChainDivider"
	_chain_divider.texture = _style.resolve_texture(&"ability_chain")
	_chain_divider.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_chain_divider.custom_minimum_size = Vector2(8.0, 26.0)
	_chain_divider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_chain_divider.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	_chain_divider.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_slots_container.add_child(_chain_divider)

	_weapon_widgets = _create_square_slot("WeaponAbilitySlot", "E")


func _create_square_slot(node_name: String, default_key: String) -> Dictionary:
	var panel := PanelContainer.new()
	panel.name = node_name
	panel.custom_minimum_size = Vector2(SLOT_SIZE, SLOT_SIZE)
	panel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	panel.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	panel.add_theme_stylebox_override("panel", _style_empty)
	_slots_container.add_child(panel)

	var canvas := Control.new()
	canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	canvas.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	canvas.clip_contents = true
	panel.add_child(canvas)

	var icon_rect := TextureRect.new()
	icon_rect.name = "IconRect"
	icon_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon_rect.set_anchors_preset(Control.PRESET_CENTER)
	icon_rect.offset_left = -ICON_SIZE * 0.5
	icon_rect.offset_right = ICON_SIZE * 0.5
	icon_rect.offset_top = -ICON_SIZE * 0.5 - 5.0
	icon_rect.offset_bottom = ICON_SIZE * 0.5 - 5.0
	icon_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	icon_rect.visible = false
	canvas.add_child(icon_rect)

	var cooldown_overlay := ColorRect.new()
	cooldown_overlay.name = "CooldownOverlay"
	cooldown_overlay.anchor_left = 0.0
	cooldown_overlay.anchor_right = 1.0
	cooldown_overlay.anchor_top = 0.0
	cooldown_overlay.anchor_bottom = 1.0
	cooldown_overlay.color = COLOR_COOLDOWN_SHROUD
	cooldown_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cooldown_overlay.visible = false
	canvas.add_child(cooldown_overlay)

	var timer_label := Label.new()
	timer_label.name = "TimerLabel"
	timer_label.text = ""
	timer_label.set_anchors_preset(Control.PRESET_FULL_RECT)
	timer_label.offset_bottom = -11.0
	timer_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	timer_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	timer_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	timer_label.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	ShopTheme.style_hud_label(timer_label, 11, ShopTheme.COLOR_BONE_TEXT, 2)
	timer_label.visible = false
	canvas.add_child(timer_label)

	var key_badge := PanelContainer.new()
	key_badge.name = "KeyBadge"
	key_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	key_badge.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	key_badge.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	key_badge.offset_top = -13.0
	key_badge.offset_bottom = 0.0
	key_badge.add_theme_stylebox_override("panel", _style_key_empty)
	canvas.add_child(key_badge)

	var key_label := Label.new()
	key_label.text = default_key
	key_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	key_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	key_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	key_label.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	ShopTheme.style_hud_label(key_label, 11, COLOR_KEY_EMPTY, 1)
	key_badge.add_child(key_label)

	return {
		"panel": panel,
		"canvas": canvas,
		"icon_rect": icon_rect,
		"cooldown_overlay": cooldown_overlay,
		"timer_label": timer_label,
		"key_badge": key_badge,
		"key_label": key_label,
	}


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
		_bind_weapon_ability(_weapon_manager.get_current_weapon())
	_refresh_weapon_slot()


func _disconnect_weapon_signals() -> void:
	if (
		is_instance_valid(_sword)
		and _sword.ability_state_changed.is_connected(_on_sword_ability_state_changed)
	):
		_sword.ability_state_changed.disconnect(_on_sword_ability_state_changed)
	if (
		is_instance_valid(_weapon_ability)
		and _weapon_ability.state_changed.is_connected(_on_weapon_ability_state_changed)
	):
		_weapon_ability.state_changed.disconnect(_on_weapon_ability_state_changed)
	if is_instance_valid(_active_weapon) and _active_weapon is Scythe:
		var scythe := _active_weapon as Scythe
		if scythe.ability_state_changed.is_connected(_on_scythe_ability_state_changed):
			scythe.ability_state_changed.disconnect(_on_scythe_ability_state_changed)
	_sword = null
	_weapon_ability = null


func _bind_weapon_ability(current_weapon: Weapon) -> void:
	_disconnect_weapon_signals()
	_active_weapon = current_weapon
	_ability_equipped = current_weapon != null
	_ability_unlocked = false
	_ability_active = false
	_ability_cooldown = 0.0
	_ability_cooldown_max = 1.0

	if current_weapon is Sword:
		_sword = current_weapon as Sword
		_sword.ability_state_changed.connect(_on_sword_ability_state_changed)
		_ability_unlocked = _sword.is_flame_slash_unlocked()
		_ability_active = _sword.is_charging_ability()
		_ability_cooldown = _sword.get_ability_cooldown_left()
		if _sword.slash_wave != null:
			_ability_cooldown_max = maxf(_sword.slash_wave.cooldown_seconds, 0.1)
		return

	if current_weapon != null and current_weapon.get_ability() != null:
		_weapon_ability = current_weapon.get_ability()
		_weapon_ability.state_changed.connect(_on_weapon_ability_state_changed)
		_ability_unlocked = _weapon_ability.is_unlocked()
		_ability_active = _weapon_ability.is_active()
		_ability_cooldown = _weapon_ability.get_cooldown_left()
		if _weapon_ability.data != null:
			_ability_cooldown_max = maxf(_weapon_ability.data.cooldown_seconds, 0.1)
		return

	if current_weapon is Scythe:
		var scythe := current_weapon as Scythe
		scythe.ability_state_changed.connect(_on_scythe_ability_state_changed)
		_ability_unlocked = scythe.has_ability()
		_ability_active = scythe.is_charging_ability()
		_ability_cooldown = scythe.get_ability_cooldown_left()
		if scythe.ability != null:
			_ability_cooldown_max = maxf(scythe.ability.cooldown_seconds, 0.1)
		return

	if _weapon_manager != null and is_instance_valid(_weapon_manager):
		for w: Weapon in _weapon_manager.get_weapons():
			if w is Sword:
				_sword = w as Sword
				_sword.ability_state_changed.connect(_on_sword_ability_state_changed)
				_ability_equipped = false
				_ability_unlocked = _sword.is_flame_slash_unlocked()
				_ability_active = _sword.is_charging_ability()
				_ability_cooldown = _sword.get_ability_cooldown_left()
				if _sword.slash_wave != null:
					_ability_cooldown_max = maxf(_sword.slash_wave.cooldown_seconds, 0.1)
				break


func _on_weapon_changed(weapon: Weapon) -> void:
	_bind_weapon_ability(weapon)
	_refresh_weapon_slot()


func _on_sword_ability_state_changed(unlocked: bool, charging: bool, cooldown_left: float) -> void:
	_ability_unlocked = unlocked
	_ability_active = charging
	_ability_cooldown = cooldown_left
	_refresh_weapon_slot()


func _on_weapon_ability_state_changed(unlocked: bool, active: bool, cooldown_left: float) -> void:
	_ability_unlocked = unlocked
	_ability_active = active
	_ability_cooldown = cooldown_left
	_refresh_weapon_slot()


func _on_scythe_ability_state_changed(charging: bool, cooldown_left: float) -> void:
	var scythe := _active_weapon as Scythe
	_ability_unlocked = scythe != null and scythe.has_ability()
	_ability_active = charging
	_ability_cooldown = cooldown_left
	_refresh_weapon_slot()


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
	var cooldown_overlay := widgets["cooldown_overlay"] as ColorRect
	var timer_label := widgets["timer_label"] as Label
	var key_badge := widgets["key_badge"] as PanelContainer
	var key_label := widgets["key_label"] as Label
	var level_label := widgets["level_label"] as Label

	var power := state.get("power") as FaithPowerData
	var level: int = int(state.get("level", 0))
	var cooldown: float = float(state.get("cooldown", 0.0))
	var cooldown_max: float = maxf(float(state.get("cooldown_max", 0.0)), 0.01)
	var active_left: float = float(state.get("active_remaining", 0.0))

	if power == null or level <= 0:
		# Slot vacío o bloqueado: fondo oscuro uniforme y limpio sin puntos sueltos.
		_set_slot_icon(icon_rect, null)
		icon_rect.modulate = COLOR_LOCKED_ICON_MODULATE
		_set_cooldown_mask(cooldown_overlay, 0.0)
		timer_label.visible = false
		_set_label_text(timer_label, "")
		_set_label_text(level_label, "")
		key_badge.add_theme_stylebox_override("panel", _style_key_empty)
		key_label.add_theme_color_override("font_color", COLOR_KEY_EMPTY)
		panel.add_theme_stylebox_override("panel", _style_empty)
		return

	key_badge.add_theme_stylebox_override("panel", _style_key_active)
	key_label.add_theme_color_override("font_color", COLOR_KEY_READY)
	_set_label_text(level_label, "•".repeat(clampi(level, 1, MAX_LEVEL_PIPS)))

	var affordable: bool = _current_faith >= power.costo_fe
	var is_active: bool = active_left > 0.0
	var is_cooling: bool = cooldown > 0.0
	var is_ready: bool = not is_active and not is_cooling and affordable
	var target_icon: Texture2D = power.icon if is_ready else power.icon_disabled
	if target_icon == null:
		target_icon = power.icon if power.icon != null else power.icon_disabled
	_set_slot_icon(icon_rect, target_icon)
	icon_rect.modulate = COLOR_READY_ICON_MODULATE if is_ready else Color.WHITE

	if is_active:
		_set_cooldown_mask(cooldown_overlay, 0.45)
		timer_label.visible = true
		_set_label_text(timer_label, "%.1f" % active_left)
		timer_label.add_theme_color_override("font_color", ShopTheme.COLOR_AMBER)
		panel.add_theme_stylebox_override("panel", _style_active)
	elif is_cooling:
		_set_cooldown_mask(cooldown_overlay, clampf(cooldown / cooldown_max, 0.15, 1.0))
		timer_label.visible = true
		_set_label_text(timer_label, "%.1f" % cooldown)
		timer_label.add_theme_color_override("font_color", ShopTheme.COLOR_BONE_TEXT)
		panel.add_theme_stylebox_override("panel", _style_cooldown)
	else:
		_set_cooldown_mask(cooldown_overlay, 0.0 if affordable else 0.55)
		timer_label.visible = false
		_set_label_text(timer_label, "")
		panel.add_theme_stylebox_override("panel", _style_ready if affordable else _style_low_faith)


func _refresh_weapon_slot() -> void:
	if _weapon_widgets.is_empty():
		return
	var panel := _weapon_widgets["panel"] as PanelContainer
	var icon_rect := _weapon_widgets["icon_rect"] as TextureRect
	var cooldown_overlay := _weapon_widgets["cooldown_overlay"] as ColorRect
	var timer_label := _weapon_widgets["timer_label"] as Label
	var key_badge := _weapon_widgets["key_badge"] as PanelContainer
	var key_label := _weapon_widgets["key_label"] as Label

	var active_tex: Texture2D = _weapon_ability_icon(true)
	var gray_tex: Texture2D = _weapon_ability_icon(false)

	if not _ability_unlocked:
		panel.modulate = Color.WHITE
		panel.add_theme_stylebox_override("panel", _style_empty)
		key_badge.add_theme_stylebox_override("panel", _style_key_empty)
		key_label.add_theme_color_override("font_color", COLOR_KEY_EMPTY)
		_set_slot_icon(icon_rect, null)
		_set_cooldown_mask(cooldown_overlay, 0.0)
		timer_label.visible = false
		_set_label_text(timer_label, "")
		return

	if _ability_active:
		panel.modulate = Color.WHITE
		panel.add_theme_stylebox_override("panel", _style_active)
		key_badge.add_theme_stylebox_override("panel", _style_key_weapon)
		key_label.add_theme_color_override("font_color", COLOR_KEY_READY)
		_set_slot_icon(icon_rect, active_tex)
		icon_rect.modulate = COLOR_READY_ICON_MODULATE
		_set_cooldown_mask(cooldown_overlay, 0.0)
		timer_label.visible = false
		_set_label_text(timer_label, "")
	elif _ability_cooldown > 0.0:
		panel.modulate = Color.WHITE if _ability_equipped else COLOR_DIMMED_MODULATE
		panel.add_theme_stylebox_override("panel", _style_cooldown)
		key_badge.add_theme_stylebox_override("panel", _style_key_weapon)
		key_label.add_theme_color_override("font_color", COLOR_KEY_READY)
		_set_slot_icon(icon_rect, gray_tex)
		icon_rect.modulate = Color.WHITE
		var cd_ratio: float = clampf(
			_ability_cooldown / maxf(_ability_cooldown_max, 0.1), 0.15, 1.0
		)
		_set_cooldown_mask(cooldown_overlay, cd_ratio)
		timer_label.visible = true
		_set_label_text(timer_label, "%.1f" % _ability_cooldown)
		timer_label.add_theme_color_override("font_color", ShopTheme.COLOR_BONE_TEXT)
	elif _ability_equipped:
		panel.modulate = Color.WHITE
		panel.add_theme_stylebox_override("panel", _style_weapon_ready)
		key_badge.add_theme_stylebox_override("panel", _style_key_weapon)
		key_label.add_theme_color_override("font_color", COLOR_KEY_READY)
		_set_slot_icon(icon_rect, active_tex)
		icon_rect.modulate = COLOR_READY_ICON_MODULATE
		_set_cooldown_mask(cooldown_overlay, 0.0)
		timer_label.visible = false
		_set_label_text(timer_label, "")
	else:
		panel.modulate = COLOR_DIMMED_MODULATE
		panel.add_theme_stylebox_override("panel", _style_low_faith)
		key_badge.add_theme_stylebox_override("panel", _style_key_active)
		key_label.add_theme_color_override("font_color", COLOR_KEY_READY)
		_set_slot_icon(icon_rect, gray_tex)
		icon_rect.modulate = Color.WHITE
		_set_cooldown_mask(cooldown_overlay, 0.0)
		timer_label.visible = false
		_set_label_text(timer_label, "")


func _weapon_ability_icon(ready: bool) -> Texture2D:
	if _active_weapon is Scythe:
		return _style.resolve_texture(&"scythe")
	if _active_weapon != null and _active_weapon.uses_magazine() and _weapon_ability != null:
		return _style.resolve_texture(&"gun")
	return ICON_FLAME_SWORD if ready else ICON_FLAME_SWORD_GRAY


func _set_cooldown_mask(overlay: ColorRect, ratio: float) -> void:
	var clamped: float = clampf(ratio, 0.0, 1.0)
	overlay.visible = clamped > 0.0
	if overlay.visible:
		overlay.anchor_top = 1.0 - clamped
		overlay.anchor_bottom = 1.0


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
	var weapon_lbl := _weapon_widgets.get("key_label") as Label
	if weapon_lbl != null:
		_set_label_text(weapon_lbl, _short_key_label(&"ability"))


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
	return text.substr(0, 3) if text.length() > 3 else text
