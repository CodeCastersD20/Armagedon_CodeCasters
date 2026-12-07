class_name FaithHud
extends Control
## Barra/contador de Fe y ranuras de poderes 1-4 en el HUD (GDD §12, #80).
## Se actualiza por señales y solo sondea en _process mientras haya cooldown o buff activo.

const SLOT_COUNT: int = 4
const SLOT_WIDTH: float = 104.0
const SLOT_HEIGHT: float = 34.0

const COLOR_FAITH_TEXT := Color(0.55, 0.85, 1.0, 1.0)
const COLOR_FAITH_BAR_BG := Color(0.06, 0.10, 0.18, 0.85)
const COLOR_FAITH_BAR_FILL := Color(0.20, 0.62, 1.0, 1.0)
const COLOR_SLOT_READY_BG := Color(0.07, 0.10, 0.18, 0.88)
const COLOR_SLOT_READY_BORDER := Color(0.32, 0.72, 1.0, 0.95)
const COLOR_SLOT_ACTIVE_BORDER := Color(0.95, 0.78, 0.35, 1.0)
const COLOR_SLOT_DIM_BG := Color(0.06, 0.05, 0.07, 0.72)
const COLOR_SLOT_DIM_BORDER := Color(0.28, 0.26, 0.32, 0.70)
const COLOR_TEXT_READY := Color(0.92, 0.95, 1.0, 1.0)
const COLOR_TEXT_MUTED := Color(0.56, 0.56, 0.62, 1.0)
const COLOR_TEXT_CD := Color(0.95, 0.72, 0.30, 1.0)
const COLOR_TEXT_NO_FAITH := Color(0.85, 0.36, 0.36, 1.0)
const COLOR_TEXT_BUFF := Color(0.45, 0.92, 0.55, 1.0)

var _faith_system: FaithSystem
var _faith_label: Label
var _faith_bar: ProgressBar
var _slot_panels: Array[PanelContainer] = []
var _slot_title_labels: Array[Label] = []
var _slot_status_labels: Array[Label] = []
var _style_ready: StyleBoxFlat
var _style_active: StyleBoxFlat
var _style_dim: StyleBoxFlat


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_process(false)
	_init_styles()
	_build_ui()
	_connect_faith_system.call_deferred()


func _exit_tree() -> void:
	if is_instance_valid(_faith_system):
		if _faith_system.faith_changed.is_connected(_on_faith_changed):
			_faith_system.faith_changed.disconnect(_on_faith_changed)
		if _faith_system.slots_changed.is_connected(_on_slots_changed):
			_faith_system.slots_changed.disconnect(_on_slots_changed)


func _process(_delta: float) -> void:
	if not is_instance_valid(_faith_system):
		set_process(false)
		return
	_refresh_slots()
	if not _has_active_timers():
		set_process(false)


func _connect_faith_system() -> void:
	_faith_system = get_tree().get_first_node_in_group("faith_system") as FaithSystem
	if _faith_system == null:
		return
	if not _faith_system.faith_changed.is_connected(_on_faith_changed):
		_faith_system.faith_changed.connect(_on_faith_changed)
	if not _faith_system.slots_changed.is_connected(_on_slots_changed):
		_faith_system.slots_changed.connect(_on_slots_changed)
	_on_faith_changed(_faith_system.current_faith, _faith_system.max_faith)
	_on_slots_changed()


func _init_styles() -> void:
	_style_ready = _make_slot_box(COLOR_SLOT_READY_BG, COLOR_SLOT_READY_BORDER)
	_style_active = _make_slot_box(COLOR_SLOT_READY_BG, COLOR_SLOT_ACTIVE_BORDER)
	_style_dim = _make_slot_box(COLOR_SLOT_DIM_BG, COLOR_SLOT_DIM_BORDER)


func _make_slot_box(bg: Color, border: Color) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = bg
	box.border_color = border
	box.set_border_width_all(1)
	box.set_corner_radius_all(3)
	box.content_margin_left = 5.0
	box.content_margin_right = 5.0
	box.content_margin_top = 3.0
	box.content_margin_bottom = 3.0
	return box


func _build_ui() -> void:
	var faith_box := VBoxContainer.new()
	faith_box.name = "FaithCounterBox"
	faith_box.position = Vector2(16.0, 83.0)
	faith_box.custom_minimum_size = Vector2(150.0, 0.0)
	faith_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	faith_box.add_theme_constant_override("separation", 2)
	add_child(faith_box)

	_faith_label = Label.new()
	_faith_label.name = "FaithLabel"
	_faith_label.text = "Fe: 0 / 100"
	_faith_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_faith_label.add_theme_font_size_override("font_size", 14)
	_faith_label.add_theme_color_override("font_color", COLOR_FAITH_TEXT)
	faith_box.add_child(_faith_label)

	_faith_bar = ProgressBar.new()
	_faith_bar.name = "FaithBar"
	_faith_bar.show_percentage = false
	_faith_bar.custom_minimum_size = Vector2(140.0, 6.0)
	_faith_bar.max_value = 100.0
	_faith_bar.value = 0.0
	_faith_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var bar_bg := StyleBoxFlat.new()
	bar_bg.bg_color = COLOR_FAITH_BAR_BG
	bar_bg.set_corner_radius_all(2)
	var bar_fill := StyleBoxFlat.new()
	bar_fill.bg_color = COLOR_FAITH_BAR_FILL
	bar_fill.set_corner_radius_all(2)
	_faith_bar.add_theme_stylebox_override("background", bar_bg)
	_faith_bar.add_theme_stylebox_override("fill", bar_fill)
	faith_box.add_child(_faith_bar)

	var bottom_center := CenterContainer.new()
	bottom_center.name = "FaithSlotsCenter"
	bottom_center.anchor_left = 0.0
	bottom_center.anchor_right = 1.0
	bottom_center.anchor_top = 1.0
	bottom_center.anchor_bottom = 1.0
	bottom_center.offset_top = -42.0
	bottom_center.offset_bottom = -6.0
	bottom_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bottom_center)

	var slots_row := HBoxContainer.new()
	slots_row.name = "FaithSlotsRow"
	slots_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	slots_row.add_theme_constant_override("separation", 6)
	bottom_center.add_child(slots_row)

	for i: int in SLOT_COUNT:
		var panel := PanelContainer.new()
		panel.name = "Slot%d" % (i + 1)
		panel.custom_minimum_size = Vector2(SLOT_WIDTH, SLOT_HEIGHT)
		panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
		panel.add_theme_stylebox_override("panel", _style_dim)
		slots_row.add_child(panel)

		var vbox := VBoxContainer.new()
		vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vbox.add_theme_constant_override("separation", 1)
		panel.add_child(vbox)

		var title := Label.new()
		title.text = "[%d] ---" % (i + 1)
		title.mouse_filter = Control.MOUSE_FILTER_IGNORE
		title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		title.add_theme_font_size_override("font_size", 9)
		title.add_theme_color_override("font_color", COLOR_TEXT_MUTED)
		vbox.add_child(title)

		var status := Label.new()
		status.text = "Bloqueado"
		status.mouse_filter = Control.MOUSE_FILTER_IGNORE
		status.add_theme_font_size_override("font_size", 8)
		status.add_theme_color_override("font_color", COLOR_TEXT_MUTED)
		vbox.add_child(status)

		_slot_panels.append(panel)
		_slot_title_labels.append(title)
		_slot_status_labels.append(status)


func _on_faith_changed(current: float, max_val: float) -> void:
	var cap: float = maxf(max_val, 1.0)
	_faith_bar.max_value = cap
	_faith_bar.value = clampf(current, 0.0, cap)
	var next_text: String = "Fe: %d / %d" % [floori(current), int(cap)]
	if _faith_label.text != next_text:
		_faith_label.text = next_text
	_refresh_slots()


func _on_slots_changed() -> void:
	_refresh_slots()
	if _has_active_timers():
		set_process(true)


func _refresh_slots() -> void:
	if _faith_system == null:
		return
	for i: int in SLOT_COUNT:
		var power: FaithPowerData = _faith_system.get_slot_power(i)
		var level: int = _faith_system.get_slot_level(i)
		var cd: float = _faith_system.get_slot_cooldown(i)
		var panel: PanelContainer = _slot_panels[i]
		var title: Label = _slot_title_labels[i]
		var status: Label = _slot_status_labels[i]

		if power == null or level <= 0:
			_set_label(title, "[%d] ---" % (i + 1), COLOR_TEXT_MUTED)
			_set_label(status, "Vacío", COLOR_TEXT_MUTED)
			panel.add_theme_stylebox_override("panel", _style_dim)
			continue

		var title_text: String = "[%d] %s" % [i + 1, power.nombre]
		var buff_time: float = _get_power_buff_time(power.id)
		var has_faith: bool = _faith_system.current_faith >= power.costo_fe

		if buff_time > 0.0:
			_set_label(title, title_text, COLOR_TEXT_READY)
			var status_text: String = "Activo %.1fs" % buff_time
			if cd > 0.0:
				status_text += " | CD %.1fs" % cd
			_set_label(status, status_text, COLOR_TEXT_BUFF)
			panel.add_theme_stylebox_override("panel", _style_active)
		elif cd > 0.0:
			_set_label(title, title_text, COLOR_TEXT_MUTED)
			_set_label(status, "CD: %.1fs (Nv.%d)" % [cd, level], COLOR_TEXT_CD)
			panel.add_theme_stylebox_override("panel", _style_dim)
		elif not has_faith:
			_set_label(title, title_text, COLOR_TEXT_MUTED)
			_set_label(status, "Nv.%d · %d Fe" % [level, int(power.costo_fe)], COLOR_TEXT_NO_FAITH)
			panel.add_theme_stylebox_override("panel", _style_dim)
		else:
			_set_label(title, title_text, COLOR_TEXT_READY)
			_set_label(status, "Nv.%d · %d Fe" % [level, int(power.costo_fe)], COLOR_FAITH_TEXT)
			panel.add_theme_stylebox_override("panel", _style_ready)


func _set_label(label: Label, text_val: String, color: Color) -> void:
	if label.text != text_val:
		label.text = text_val
	label.add_theme_color_override("font_color", color)


func _get_power_buff_time(power_id: StringName) -> float:
	if _faith_system == null:
		return 0.0
	if power_id == FaithSystem.ID_CURACION_PASIVA:
		return _faith_system.get_heal_buff_time_left()
	if power_id == FaithSystem.ID_DANO_EXTRA_ARMA:
		return _faith_system.get_damage_buff_time_left()
	return 0.0


func _has_active_timers() -> bool:
	if _faith_system == null:
		return false
	if _faith_system.get_heal_buff_time_left() > 0.0:
		return true
	if _faith_system.get_damage_buff_time_left() > 0.0:
		return true
	for i: int in SLOT_COUNT:
		if _faith_system.get_slot_cooldown(i) > 0.0:
			return true
	return false
