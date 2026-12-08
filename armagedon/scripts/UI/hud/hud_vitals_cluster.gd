class_name HudVitalsCluster
extends Control
## Multirrecurso compacto con sprites pixel-art PSX (esquina inferior izquierda, #88):
## - Orbe de Vida (TextureProgressBar FILL_BOTTOM_TO_TOP) con número de HP en rojo con contorno.
## - Fe (arriba): cruz gótica + TextureProgressBar (FILL_LEFT_TO_RIGHT) + número azul claro.
## - Estamina (abajo): ícono alado + barra única con cadena y divisiones + contador `actual/máx`.

const ORB_SIDE: float = 58.0
const BARS_OFFSET_X: float = 61.0
const CROSS_SIZE := Vector2(18.0, 20.0)
const STAMINA_ICON_SIZE := Vector2(20.0, 14.0)
const ICON_GAP: int = 3
const STAMINA_ROW_GAP: int = 4
const FAITH_BAR_SIZE := Vector2(104.0, 18.0)
const STAMINA_BAR_SIZE := Vector2(104.0, 16.0)
const FAITH_NUM_WIDTH: float = 24.0
const STAMINA_NUM_WIDTH: float = 26.0
const STAMINA_MARGIN_X: int = 8
const STAMINA_MARGIN_Y: int = 3
const BARS_SEPARATION: int = 4
const BARS_TOTAL_WIDTH: float = (
	CROSS_SIZE.x + float(ICON_GAP) + FAITH_BAR_SIZE.x + float(STAMINA_ROW_GAP) + STAMINA_NUM_WIDTH
)
const TOTAL_SIZE := Vector2(BARS_OFFSET_X + BARS_TOTAL_WIDTH, ORB_SIDE)

const COLOR_HP_NUMBER := Color(1.0, 0.24, 0.20, 1.0)
const COLOR_HP_LOW := Color(1.0, 0.58, 0.18, 1.0)
const LOW_HP_TINT := Color(1.0, 0.45, 0.18, 1.0)
const COLOR_FAITH_TEXT := Color(0.46, 0.88, 1.0, 1.0)
const COLOR_STAMINA_TEXT := Color(1.0, 0.78, 0.30, 1.0)

var _style: HudStyleData
var _hp_orb: TextureProgressBar
var _hp_label: Label
var _bars_column: VBoxContainer
var _faith_bar: TextureProgressBar
var _faith_value: Label
var _stamina_bar: TextureProgressBar
var _stamina_dividers: HudStaminaDividers
var _stamina_value: Label
var _hp_pulse_tween: Tween
var _is_low_hp: bool = false


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	custom_minimum_size = TOTAL_SIZE


func _exit_tree() -> void:
	_kill_hp_pulse()


func setup(style: HudStyleData, override_font: Font = null, override_scale: float = 1.0) -> void:
	_style = style
	for child: Node in get_children():
		remove_child(child)
		child.queue_free()
	_stamina_bar = null
	_stamina_dividers = null
	_stamina_value = null
	_kill_hp_pulse()
	_is_low_hp = false

	_build_bars(override_font, override_scale)
	_build_hp_orb(override_font, override_scale)


func set_health(current: float, maximum: float) -> void:
	var max_val: float = maxf(maximum, 0.01)
	var ratio: float = clampf(current / max_val, 0.0, 1.0)
	if _hp_orb != null:
		_hp_orb.max_value = max_val
		_hp_orb.value = clampf(current, 0.0, max_val)
	var text: String = str(ceili(maxf(current, 0.0)))
	if _hp_label != null and _hp_label.text != text:
		_hp_label.text = text
	var low_ratio: float = _style.low_health_ratio if _style != null else 0.25
	var low: bool = ratio <= low_ratio and current > 0.0
	if low != _is_low_hp:
		_is_low_hp = low
		_update_low_hp_state()


func set_faith(current: float, maximum: float) -> void:
	var max_val: float = maxf(maximum, 0.01)
	if _faith_bar != null:
		_faith_bar.max_value = max_val
		_faith_bar.value = clampf(current, 0.0, max_val)
	var text: String = str(floori(maxf(current, 0.0)))
	if _faith_value != null and _faith_value.text != text:
		_faith_value.text = text


func set_stamina(current: float, maximum: float) -> void:
	var max_charges: int = maxi(int(round(maximum)), 1)
	var max_val: float = float(max_charges)
	var cur_val: float = clampf(current, 0.0, max_val)
	if _stamina_bar != null:
		if not is_equal_approx(_stamina_bar.max_value, max_val):
			_stamina_bar.max_value = max_val
		_stamina_bar.value = cur_val
	if _stamina_dividers != null:
		_stamina_dividers.set_max_charges(max_charges)
	var ready_charges: int = mini(floori(cur_val + 0.0001), max_charges)
	var text: String = "%d/%d" % [ready_charges, max_charges]
	if _stamina_value != null and _stamina_value.text != text:
		_stamina_value.text = text


func _build_bars(override_font: Font, override_scale: float) -> void:
	_bars_column = VBoxContainer.new()
	_bars_column.name = "BarsColumn"
	_bars_column.z_index = 0
	_bars_column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bars_column.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_bars_column.position = Vector2(BARS_OFFSET_X, 0.0)
	_bars_column.custom_minimum_size = Vector2(BARS_TOTAL_WIDTH, ORB_SIDE)
	_bars_column.size = Vector2(BARS_TOTAL_WIDTH, ORB_SIDE)
	_bars_column.alignment = BoxContainer.ALIGNMENT_CENTER
	_bars_column.add_theme_constant_override("separation", BARS_SEPARATION)
	add_child(_bars_column)

	# Fila superior: cruz celeste + barra de Fe con sprites + número azul claro a la derecha.
	var faith_row := HBoxContainer.new()
	faith_row.name = "FaithRow"
	faith_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	faith_row.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	faith_row.add_theme_constant_override("separation", ICON_GAP)
	_bars_column.add_child(faith_row)

	var faith_cross := TextureRect.new()
	faith_cross.name = "FaithCrossIcon"
	faith_cross.texture = _tex(&"faith_cross")
	faith_cross.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	faith_cross.custom_minimum_size = CROSS_SIZE
	faith_cross.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	faith_cross.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	faith_cross.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	faith_cross.mouse_filter = Control.MOUSE_FILTER_IGNORE
	faith_row.add_child(faith_cross)

	_faith_bar = TextureProgressBar.new()
	_faith_bar.name = "FaithBar"
	_faith_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_faith_bar.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_faith_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_faith_bar.nine_patch_stretch = false
	_faith_bar.fill_mode = TextureProgressBar.FILL_LEFT_TO_RIGHT
	_faith_bar.step = 0.01
	_faith_bar.min_value = 0.0
	_faith_bar.max_value = 100.0
	_faith_bar.value = 0.0
	_faith_bar.texture_under = _tex(&"faith_under")
	_faith_bar.texture_progress = _tex(&"faith_progress")
	_faith_bar.texture_over = _tex(&"faith_over")
	faith_row.add_child(_faith_bar)

	_faith_value = _make_label(
		faith_row, "0", 14, COLOR_FAITH_TEXT, true, override_font, override_scale, 2
	)
	_faith_value.name = "FaithValue"
	_faith_value.custom_minimum_size = Vector2(FAITH_NUM_WIDTH, 0.0)
	_faith_value.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_faith_value.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_faith_value.vertical_alignment = VERTICAL_ALIGNMENT_CENTER

	# Fila inferior: ícono alado >> + barra continua de Estamina con cadena + contador `3/9`.
	_build_stamina_row(override_font, override_scale)


func _build_stamina_row(override_font: Font, override_scale: float) -> void:
	var stamina_row := HBoxContainer.new()
	stamina_row.name = "StaminaRow"
	stamina_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stamina_row.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	stamina_row.add_theme_constant_override("separation", STAMINA_ROW_GAP)
	_bars_column.add_child(stamina_row)

	var icon_box := Control.new()
	icon_box.name = "StaminaIconBox"
	icon_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon_box.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	# Ancho = CROSS_SIZE.x - 1 para compensar separation 4 vs 3 y alinear exactamente la barra.
	icon_box.custom_minimum_size = Vector2(CROSS_SIZE.x - 1.0, STAMINA_BAR_SIZE.y)
	icon_box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	stamina_row.add_child(icon_box)

	var dash_icon := TextureRect.new()
	dash_icon.name = "StaminaDashIcon"
	dash_icon.texture = _tex(&"stamina_chevron")
	dash_icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	dash_icon.position = Vector2(
		(CROSS_SIZE.x - STAMINA_ICON_SIZE.x) * 0.5,
		(STAMINA_BAR_SIZE.y - STAMINA_ICON_SIZE.y) * 0.5,
	)
	dash_icon.size = STAMINA_ICON_SIZE
	dash_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	dash_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	dash_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon_box.add_child(dash_icon)

	_stamina_bar = TextureProgressBar.new()
	_stamina_bar.name = "StaminaBar"
	_stamina_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stamina_bar.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_stamina_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_stamina_bar.nine_patch_stretch = true
	_stamina_bar.stretch_margin_left = STAMINA_MARGIN_X
	_stamina_bar.stretch_margin_right = STAMINA_MARGIN_X
	_stamina_bar.stretch_margin_top = STAMINA_MARGIN_Y
	_stamina_bar.stretch_margin_bottom = STAMINA_MARGIN_Y
	_stamina_bar.custom_minimum_size = STAMINA_BAR_SIZE
	_stamina_bar.fill_mode = TextureProgressBar.FILL_LEFT_TO_RIGHT
	_stamina_bar.min_value = 0.0
	_stamina_bar.max_value = 3.0
	_stamina_bar.step = 0.01
	_stamina_bar.value = 3.0
	_stamina_bar.texture_under = _tex(&"stamina_under")
	_stamina_bar.texture_progress = _tex(&"stamina_progress")
	_stamina_bar.texture_over = _tex(&"stamina_over")
	stamina_row.add_child(_stamina_bar)

	_stamina_dividers = HudStaminaDividers.new()
	_stamina_dividers.name = "StaminaDividers"
	_stamina_dividers.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_stamina_bar.add_child(_stamina_dividers)

	_stamina_value = _make_label(
		stamina_row, "3/3", 14, COLOR_STAMINA_TEXT, true, override_font, override_scale, 2
	)
	_stamina_value.name = "StaminaValue"
	_stamina_value.add_theme_color_override("font_outline_color", Color.BLACK)
	_stamina_value.custom_minimum_size = Vector2(STAMINA_NUM_WIDTH, 0.0)
	_stamina_value.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_stamina_value.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_stamina_value.vertical_alignment = VERTICAL_ALIGNMENT_CENTER


func _build_hp_orb(override_font: Font, override_scale: float) -> void:
	_hp_orb = TextureProgressBar.new()
	_hp_orb.name = "HpOrb"
	_hp_orb.z_index = 1
	_hp_orb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hp_orb.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_hp_orb.position = Vector2.ZERO
	_hp_orb.nine_patch_stretch = false
	_hp_orb.fill_mode = TextureProgressBar.FILL_BOTTOM_TO_TOP
	_hp_orb.step = 0.01
	_hp_orb.min_value = 0.0
	_hp_orb.max_value = 100.0
	_hp_orb.value = 100.0
	_hp_orb.texture_under = _tex(&"orb_under")
	_hp_orb.texture_progress = _tex(&"orb_progress")
	_hp_orb.texture_over = _tex(&"orb_over")
	add_child(_hp_orb)

	_hp_label = _make_label(
		_hp_orb, "100", 22, COLOR_HP_NUMBER, true, override_font, override_scale, 2
	)
	_hp_label.name = "HpValue"
	_hp_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_hp_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hp_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER


func _tex(key: StringName) -> Texture2D:
	if _style != null:
		return _style.resolve_texture(key)
	return null


func _update_low_hp_state() -> void:
	_kill_hp_pulse()
	if _hp_orb == null or _hp_label == null:
		return
	if not _is_low_hp:
		_hp_orb.tint_progress = Color.WHITE
		_hp_label.add_theme_color_override("font_color", COLOR_HP_NUMBER)
		return
	_hp_orb.tint_progress = LOW_HP_TINT
	_hp_label.add_theme_color_override("font_color", COLOR_HP_LOW)
	if is_inside_tree():
		_hp_pulse_tween = create_tween().set_ignore_time_scale(true).set_loops()
		_hp_pulse_tween.tween_property(_hp_orb, "tint_progress", Color(1.25, 0.65, 0.35, 1.0), 0.35)
		_hp_pulse_tween.tween_property(_hp_orb, "tint_progress", Color(0.85, 0.25, 0.16, 1.0), 0.35)


func _kill_hp_pulse() -> void:
	if _hp_pulse_tween != null and _hp_pulse_tween.is_valid():
		_hp_pulse_tween.kill()
	_hp_pulse_tween = null


func _make_label(
	parent: Node,
	text: String,
	font_size: int,
	color: Color,
	use_numbers: bool,
	override_font: Font,
	override_scale: float,
	outline_px: int = 2,
) -> Label:
	var label := Label.new()
	label.text = text
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var final_size: int = font_size
	if override_font != null:
		label.add_theme_font_override("font", override_font)
		final_size = roundi(float(font_size) * maxf(override_scale, 0.5))
	elif _style != null:
		var font: Font = _style.font_numbers if use_numbers else _style.font_text
		if font != null:
			label.add_theme_font_override("font", font)
		if not use_numbers:
			final_size = roundi(float(font_size) * maxf(_style.font_text_scale, 0.5))
	label.add_theme_font_size_override("font_size", final_size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_outline_color", Color(0.02, 0.01, 0.01, 0.98))
	label.add_theme_constant_override("outline_size", outline_px)
	parent.add_child(label)
	return label
