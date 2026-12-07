class_name HudVitalsCluster
extends Control
## Multirrecurso gótico unificado (esquina inferior izquierda, #88):
## Orbe de Vida (z_index = 1) delante del bloque de barras (z_index = 0) centrado verticalmente:
## barra de Fe (azul brillante, padding izquierdo limpio) arriba y 3 cargas de Estamina del mismo
## ancho exacto abajo. Todas las texturas se resuelven desde `HudStyleData`.

const ORB_SIDE: float = 50.0
const BARS_OFFSET_X: float = 41.0
const BARS_WIDTH: float = 92.0
const FAITH_HEIGHT: float = 16.0
const STAMINA_HEIGHT: float = 10.0
const BARS_SEPARATION: int = 4
const STAMINA_GAP: int = 5
const FAITH_CONTENT_PAD_LEFT: float = 14.0
const FAITH_CONTENT_PAD_RIGHT: float = 5.0
const TOTAL_SIZE := Vector2(BARS_OFFSET_X + BARS_WIDTH, ORB_SIDE)
const LOW_HP_TINT := Color(1.0, 0.45, 0.18, 1.0)
const STAMINA_FULL_TINT := Color(1.0, 1.0, 1.0, 1.0)
const STAMINA_RECHARGE_TINT := Color(0.78, 0.54, 0.36, 0.92)

var _style: HudStyleData
var _hp_orb: TextureProgressBar
var _hp_label: Label
var _bars_column: VBoxContainer
var _faith_bar: TextureProgressBar
var _faith_tag: Label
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

	_build_fused_bars(override_font, override_scale)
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


func _build_fused_bars(override_font: Font, override_scale: float) -> void:
	# Contenedor vertical centrado respecto al orbe con z_index inferior (sale "desde atrás").
	_bars_column = VBoxContainer.new()
	_bars_column.name = "BarsColumn"
	_bars_column.z_index = 0
	_bars_column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bars_column.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_bars_column.position = Vector2(BARS_OFFSET_X, 0.0)
	_bars_column.custom_minimum_size = Vector2(BARS_WIDTH, ORB_SIDE)
	_bars_column.size = Vector2(BARS_WIDTH, ORB_SIDE)
	_bars_column.alignment = BoxContainer.ALIGNMENT_CENTER
	_bars_column.add_theme_constant_override("separation", BARS_SEPARATION)
	add_child(_bars_column)

	# Barra de Fe (arriba, azul brillante) con padding izquierdo para evitar recortes del orbe.
	_faith_bar = TextureProgressBar.new()
	_faith_bar.name = "FaithBar"
	_faith_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_faith_bar.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_faith_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_faith_bar.custom_minimum_size = Vector2(BARS_WIDTH, FAITH_HEIGHT)
	_faith_bar.nine_patch_stretch = true
	_faith_bar.stretch_margin_left = 3
	_faith_bar.stretch_margin_right = 3
	_faith_bar.stretch_margin_top = 3
	_faith_bar.stretch_margin_bottom = 3
	_faith_bar.fill_mode = TextureProgressBar.FILL_LEFT_TO_RIGHT
	_faith_bar.step = 0.01
	_faith_bar.min_value = 0.0
	_faith_bar.max_value = 100.0
	_faith_bar.value = 0.0
	_faith_bar.texture_under = _tex(&"faith_under")
	_faith_bar.texture_progress = _tex(&"faith_progress")
	_faith_bar.texture_over = _tex(&"faith_over")
	_bars_column.add_child(_faith_bar)

	var faith_row := HBoxContainer.new()
	faith_row.name = "FaithContent"
	faith_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	faith_row.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	faith_row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	faith_row.offset_left = FAITH_CONTENT_PAD_LEFT
	faith_row.offset_right = -FAITH_CONTENT_PAD_RIGHT
	faith_row.offset_top = 0.0
	faith_row.offset_bottom = 0.0
	faith_row.add_theme_constant_override("separation", 2)
	_faith_bar.add_child(faith_row)

	_faith_tag = _make_compact_label(
		faith_row, "Fe", 9, Color(0.90, 0.98, 1.0, 1.0), override_font, override_scale
	)
	_faith_tag.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	faith_row.add_child(spacer)

	_faith_value = _make_compact_label(
		faith_row, "0", 10, Color(0.98, 0.99, 1.0, 1.0), override_font, override_scale
	)
	_faith_value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_faith_value.vertical_alignment = VERTICAL_ALIGNMENT_CENTER

	# Barra de Estamina (abajo): mismo ancho total exacto que Fe con 3 cargas en SIZE_EXPAND_FILL.
	_stamina_row = HBoxContainer.new()
	_stamina_row.name = "StaminaPips"
	_stamina_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stamina_row.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_stamina_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_stamina_row.custom_minimum_size = Vector2(BARS_WIDTH, STAMINA_HEIGHT)
	_stamina_row.add_theme_constant_override("separation", STAMINA_GAP)
	_bars_column.add_child(_stamina_row)
	_rebuild_stamina_pips(3)


func _build_hp_orb(override_font: Font, override_scale: float) -> void:
	# Orbe de Vida con z_index superior para enmarcar limpiamente el nacimiento de las barras.
	_hp_orb = TextureProgressBar.new()
	_hp_orb.name = "HpOrb"
	_hp_orb.z_index = 1
	_hp_orb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hp_orb.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_hp_orb.position = Vector2.ZERO
	_hp_orb.custom_minimum_size = Vector2(ORB_SIDE, ORB_SIDE)
	_hp_orb.size = Vector2(ORB_SIDE, ORB_SIDE)
	_hp_orb.nine_patch_stretch = true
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
		_hp_orb, "100", 22, Color(0.98, 0.94, 0.88, 1.0), true, override_font, override_scale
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
		pip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		pip.custom_minimum_size = Vector2(0.0, STAMINA_HEIGHT)
		pip.nine_patch_stretch = true
		pip.stretch_margin_left = 2
		pip.stretch_margin_right = 2
		pip.stretch_margin_top = 2
		pip.stretch_margin_bottom = 2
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
		_hp_label.add_theme_color_override("font_color", Color(0.98, 0.94, 0.88, 1.0))
		return
	var low_col: Color = _style.color_low if _style != null else LOW_HP_TINT
	_hp_orb.tint_progress = LOW_HP_TINT
	_hp_label.add_theme_color_override("font_color", low_col)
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
	size: int,
	color: Color,
	use_numbers: bool,
	override_font: Font,
	override_scale: float,
) -> Label:
	var label := Label.new()
	label.text = text
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var final_size: int = size
	if override_font != null:
		label.add_theme_font_override("font", override_font)
		final_size = roundi(float(size) * maxf(override_scale, 0.5))
	elif _style != null:
		var font: Font = _style.font_numbers if use_numbers else _style.font_text
		if font != null:
			label.add_theme_font_override("font", font)
		if not use_numbers:
			final_size = roundi(float(size) * maxf(_style.font_text_scale, 0.5))
	label.add_theme_font_size_override("font_size", final_size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override(
		"font_outline_color", _style.color_outline if _style != null else Color(0.0, 0.0, 0.0, 0.9)
	)
	label.add_theme_constant_override("outline_size", 2)
	parent.add_child(label)
	return label


func _make_compact_label(
	parent: Node,
	text: String,
	size: int,
	color: Color,
	override_font: Font,
	override_scale: float,
) -> Label:
	var label := Label.new()
	label.text = text
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var final_size: int = size
	if override_font != null:
		label.add_theme_font_override("font", override_font)
		final_size = roundi(float(size) * maxf(override_scale, 0.5))
	label.add_theme_font_size_override("font_size", final_size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override(
		"font_outline_color", _style.color_outline if _style != null else Color(0.0, 0.0, 0.0, 0.9)
	)
	label.add_theme_constant_override("outline_size", 1)
	parent.add_child(label)
	return label
