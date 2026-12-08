class_name HudVitalsCluster
extends Control
## Multirrecurso compacto con sprites pixel-art PSX (esquina inferior izquierda, #88):
## - Orbe de Vida (TextureProgressBar FILL_BOTTOM_TO_TOP) con número de HP en rojo con contorno.
## - Fe (arriba): cruz gótica + TextureProgressBar (FILL_LEFT_TO_RIGHT) + número azul claro.
## - Estamina (abajo): 3 cargas TextureProgressBar (FILL_LEFT_TO_RIGHT) alineadas bajo la barra.

const ORB_SIDE: float = 58.0
const BARS_OFFSET_X: float = 61.0
const CROSS_SIZE := Vector2(18.0, 20.0)
const ICON_GAP: int = 3
const FAITH_BAR_SIZE := Vector2(104.0, 18.0)
const FAITH_NUM_WIDTH: float = 24.0
const STAMINA_INDENT_X: int = 21
const STAMINA_GAP: int = 4
const BARS_SEPARATION: int = 4
const BARS_TOTAL_WIDTH: float = (
	CROSS_SIZE.x + float(ICON_GAP) + FAITH_BAR_SIZE.x + float(ICON_GAP) + FAITH_NUM_WIDTH
)
const TOTAL_SIZE := Vector2(BARS_OFFSET_X + BARS_TOTAL_WIDTH, ORB_SIDE)

const COLOR_HP_NUMBER := Color(1.0, 0.24, 0.20, 1.0)
const COLOR_HP_LOW := Color(1.0, 0.58, 0.18, 1.0)
const LOW_HP_TINT := Color(1.0, 0.45, 0.18, 1.0)
const COLOR_FAITH_TEXT := Color(0.46, 0.88, 1.0, 1.0)
const STAMINA_FULL_TINT := Color(1.0, 1.0, 1.0, 1.0)
const STAMINA_RECHARGE_TINT := Color(0.84, 0.62, 0.38, 0.94)

var _style: HudStyleData
var _hp_orb: TextureProgressBar
var _hp_label: Label
var _bars_column: VBoxContainer
var _faith_bar: TextureProgressBar
var _faith_value: Label
var _stamina_row: HBoxContainer
var _stamina_pips: Array[TextureProgressBar] = []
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
	_stamina_pips.clear()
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
	var count: int = maxi(int(round(maximum)), 1)
	if count != _stamina_pips.size():
		_rebuild_stamina_pips(count)
	for i: int in _stamina_pips.size():
		var pip: TextureProgressBar = _stamina_pips[i]
		var fill: float = clampf(current - float(i), 0.0, 1.0)
		pip.value = fill
		pip.tint_progress = STAMINA_FULL_TINT if fill >= 0.999 else STAMINA_RECHARGE_TINT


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

	# Fila inferior: 3 cargas de Estamina con sprites, alineadas al ancho de la barra de Fe.
	var stamina_holder := MarginContainer.new()
	stamina_holder.name = "StaminaRow"
	stamina_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stamina_holder.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	stamina_holder.add_theme_constant_override("margin_left", STAMINA_INDENT_X)
	_bars_column.add_child(stamina_holder)

	_stamina_row = HBoxContainer.new()
	_stamina_row.name = "StaminaPips"
	_stamina_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stamina_row.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_stamina_row.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_stamina_row.add_theme_constant_override("separation", STAMINA_GAP)
	stamina_holder.add_child(_stamina_row)
	_rebuild_stamina_pips(3)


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


func _rebuild_stamina_pips(count: int) -> void:
	for child: Node in _stamina_row.get_children():
		_stamina_row.remove_child(child)
		child.queue_free()
	_stamina_pips.clear()
	for i: int in count:
		var pip := TextureProgressBar.new()
		pip.name = "StaminaPip%d" % (i + 1)
		pip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pip.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		pip.nine_patch_stretch = false
		pip.fill_mode = TextureProgressBar.FILL_LEFT_TO_RIGHT
		pip.min_value = 0.0
		pip.max_value = 1.0
		pip.step = 0.01
		pip.value = 1.0
		pip.texture_under = _tex(&"stamina_under")
		pip.texture_progress = _tex(&"stamina_progress")
		pip.texture_over = _tex(&"stamina_over")
		_stamina_row.add_child(pip)
		_stamina_pips.append(pip)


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
