class_name HudStyleMeter
extends Control
## Medidor de estilo transparente (esquina superior izquierda, #88):
## Score, multiplicador/combo ("x1.2 (2)", "Alma Errante"), barra fina y feed sobre un emblema
## de runas góticas con opacidad muy baja (0.24) para no restar visibilidad al Coliseo.
## Mantiene `setup()` y `group_digits()` compatibles con ScoreScreen y ScorePreview.

const WIDTH: float = 152.0
const BAR_WIDTH: float = 114.0
const BAR_HEIGHT: float = 3.0
const FEED_SIZE: int = 3
const FEED_LIFE: float = 2.0
const FEED_FADE: float = 0.5
const FEED_MERGE_TIME: float = 0.6
const BIG_REASON_POINTS: int = 1000
const WATERMARK_SIZE := Vector2(106.0, 106.0)
const COLOR_PTS_GOLD := Color(0.95, 0.78, 0.34, 1.0)
const SCIENTIFIC_SCORE_THRESHOLD: int = 10000000000

var _manager: ScoreManager
var _config: ScoreConfig
var _style: HudStyleData
var _content: VBoxContainer
var _watermark: TextureRect
var _score_label: Label
var _rank_row: HBoxContainer
var _letter: Label
var _title: Label
var _mult: Label
var _bar: Control
var _bar_ratio: float = 0.0
var _bar_color: Color = Color.WHITE
var _rank_index: int = -1
var _letter_tween: Tween
var _last_usec: int = 0
var _title_base: String = ""
var _feed_labels: Array[Label] = []
var _feed_points: PackedInt32Array = PackedInt32Array()
var _feed_reasons: Array[StringName] = []
var _feed_counts: PackedInt32Array = PackedInt32Array()
var _feed_life: PackedFloat32Array = PackedFloat32Array()


func _exit_tree() -> void:
	if _letter_tween != null and _letter_tween.is_valid():
		_letter_tween.kill()
	if is_instance_valid(_manager):
		if _manager.score_changed.is_connected(_on_score_changed):
			_manager.score_changed.disconnect(_on_score_changed)
		if _manager.combo_changed.is_connected(_on_combo_changed):
			_manager.combo_changed.disconnect(_on_combo_changed)
		if _manager.points_awarded.is_connected(_on_points_awarded):
			_manager.points_awarded.disconnect(_on_points_awarded)


func setup(manager: ScoreManager, style: HudStyleData, with_watermark: bool = true) -> void:
	_manager = manager
	_style = style
	_config = manager.get_config() if manager != null else null
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	custom_minimum_size = Vector2(WIDTH, 54.0)
	_build(with_watermark)
	set_process(false)
	if _manager == null or _config == null:
		return
	_manager.score_changed.connect(_on_score_changed)
	_manager.combo_changed.connect(_on_combo_changed)
	_manager.points_awarded.connect(_on_points_awarded)
	_on_score_changed(_manager.get_score())
	_apply_rank(_manager.get_combo_rank_index(), false)
	_refresh_mult()


func _build(with_watermark: bool) -> void:
	if with_watermark:
		_watermark = TextureRect.new()
		_watermark.name = "GothicRunesWatermark"
		_watermark.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_watermark.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		_watermark.texture = _style.resolve_texture(&"score_watermark")
		_watermark.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_watermark.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_watermark.position = Vector2(-6.0, -6.0)
		_watermark.custom_minimum_size = WATERMARK_SIZE
		_watermark.size = WATERMARK_SIZE
		_watermark.self_modulate = Color(0.85, 0.85, 0.85, _style.score_watermark_alpha)
		add_child(_watermark)

	_content = VBoxContainer.new()
	_content.name = "ScoreContent"
	_content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_content.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_content.position = Vector2(0.0, 0.0)
	_content.custom_minimum_size = Vector2(WIDTH, 0.0)
	_content.add_theme_constant_override("separation", 0)
	add_child(_content)

	var score_row := HBoxContainer.new()
	score_row.alignment = BoxContainer.ALIGNMENT_BEGIN
	score_row.add_theme_constant_override("separation", 4)
	score_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_content.add_child(score_row)
	_score_label = _make_label(score_row, "0", 24, Color(0.98, 0.92, 0.78, 1.0), true)
	var pts := _make_label(score_row, "PTS", 9, COLOR_PTS_GOLD, false)
	pts.size_flags_vertical = Control.SIZE_SHRINK_END

	_rank_row = HBoxContainer.new()
	_rank_row.add_theme_constant_override("separation", 5)
	_rank_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_content.add_child(_rank_row)
	_letter = _make_label(_rank_row, "", 32, Color.WHITE, true)
	_letter.custom_minimum_size = Vector2(26.0, 0.0)
	_letter.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_letter.resized.connect(_center_letter_pivot)

	var info := VBoxContainer.new()
	info.alignment = BoxContainer.ALIGNMENT_CENTER
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.add_theme_constant_override("separation", -1)
	info.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rank_row.add_child(info)
	_title = _make_label(info, "", 10, Color(0.96, 0.90, 0.78, 0.96), false)
	_mult = _make_label(info, "", 16, Color.WHITE, true)

	_bar = Control.new()
	_bar.custom_minimum_size = Vector2(BAR_WIDTH, BAR_HEIGHT)
	_bar.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bar.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_bar.draw.connect(_draw_bar)
	_content.add_child(_bar)

	var feed := VBoxContainer.new()
	feed.add_theme_constant_override("separation", -1)
	feed.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_content.add_child(feed)
	for _i: int in FEED_SIZE:
		var line := _make_label(feed, "", 8, Color.WHITE, false)
		line.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		line.visible = false
		_feed_labels.append(line)


func _make_label(parent: Node, text: String, font_size: int, color: Color, numbers: bool) -> Label:
	var label := Label.new()
	label.text = text
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var font: Font = _style.font_numbers if numbers else _style.font_text
	if font != null:
		label.add_theme_font_override("font", font)
	var scale_factor: float = 1.0 if numbers else maxf(_style.font_text_scale, 0.5)
	label.add_theme_font_size_override("font_size", roundi(float(font_size) * scale_factor))
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_outline_color", _style.color_outline)
	label.add_theme_constant_override("outline_size", _style.outline_size)
	parent.add_child(label)
	return label


func _center_letter_pivot() -> void:
	_letter.pivot_offset = _letter.size * 0.5


func _on_score_changed(total: int) -> void:
	var text: String = group_digits(total)
	if _score_label.text != text:
		_score_label.text = text


func _on_combo_changed(kills: int, _multiplier: float) -> void:
	var index: int = _manager.get_combo_rank_index()
	if index != _rank_index:
		_apply_rank(index, index > _rank_index)
	elif kills > 0:
		_punch(1.18, 0.12)
	_refresh_mult()
	_wake()


func _on_points_awarded(points: int, reason: StringName) -> void:
	if (
		not _feed_points.is_empty()
		and _feed_reasons[0] == reason
		and _feed_life[0] > FEED_LIFE - FEED_MERGE_TIME
	):
		_feed_points[0] += points
		_feed_counts[0] += 1
		_feed_life[0] = FEED_LIFE
	else:
		_feed_points.insert(0, points)
		_feed_reasons.insert(0, reason)
		_feed_counts.insert(0, 1)
		_feed_life.insert(0, FEED_LIFE)
		if _feed_points.size() > FEED_SIZE:
			_feed_points.resize(FEED_SIZE)
			_feed_reasons.resize(FEED_SIZE)
			_feed_counts.resize(FEED_SIZE)
			_feed_life.resize(FEED_SIZE)
	_refresh_feed_text()
	_wake()


func _apply_rank(index: int, rank_up: bool) -> void:
	_rank_index = index
	var active: bool = index >= 0 and index < _config.combo_rank_names.size()
	_rank_row.visible = active
	_bar.visible = active
	if not active:
		return
	var color: Color = _rank_color(index)
	_bar_color = color
	_letter.text = _config.combo_rank_names[index]
	_letter.add_theme_color_override("font_color", color)
	_title.add_theme_color_override("font_color", color.lightened(0.2))
	var keys: PackedStringArray = _config.combo_rank_title_keys
	_title_base = tr(keys[index]) if index < keys.size() else ""
	if rank_up:
		_punch(1.55, 0.22)


func _rank_color(index: int) -> Color:
	if index >= 0 and index < _config.combo_rank_colors.size():
		return _config.combo_rank_colors[index]
	return _style.color_accent


func _refresh_mult() -> void:
	var kills: int = _manager.get_combo_kills()
	var text: String = "x%.1f (%d)" % [_manager.get_multiplier(), kills] if kills > 0 else ""
	if _mult.text != text:
		_mult.text = text
	if _title.text != _title_base:
		_title.text = _title_base


func _punch(amount: float, seconds: float) -> void:
	if _letter_tween != null and _letter_tween.is_valid():
		_letter_tween.kill()
	_letter.scale = Vector2.ONE * amount
	_letter.modulate = Color(1.8, 1.8, 1.8)
	_letter_tween = create_tween().set_ignore_time_scale(true).set_parallel(true)
	(
		_letter_tween
		. tween_property(_letter, "scale", Vector2.ONE, seconds)
		. set_trans(Tween.TRANS_BACK)
		. set_ease(Tween.EASE_OUT)
	)
	_letter_tween.tween_property(_letter, "modulate", Color.WHITE, seconds)


func _refresh_feed_text() -> void:
	for i: int in FEED_SIZE:
		var line: Label = _feed_labels[i]
		if i >= _feed_points.size():
			line.visible = false
			continue
		var reason: StringName = _feed_reasons[i]
		var text: String = (
			"+%s %s" % [group_digits(_feed_points[i]), tr("score.reason.%s" % reason)]
		)
		if _feed_counts[i] > 1:
			text += " x%d" % _feed_counts[i]
		line.text = text
		var is_kill: bool = _config.points_by_enemy_type.has(reason)
		var color: Color = Color(0.95, 0.92, 0.86, 0.9) if is_kill else _style.color_accent
		if _feed_points[i] >= BIG_REASON_POINTS:
			color = _style.color_main
		line.add_theme_color_override("font_color", color)
		line.visible = true


func _wake() -> void:
	if not is_processing():
		_last_usec = Time.get_ticks_usec()
		set_process(true)


func _process(_delta: float) -> void:
	var now: int = Time.get_ticks_usec()
	var real_delta: float = clampf(float(now - _last_usec) / 1000000.0, 0.0, 0.1)
	_last_usec = now
	var busy: bool = false
	var ratio: float = _manager.get_combo_time_ratio() if _manager != null else 0.0
	if not is_equal_approx(ratio, _bar_ratio):
		_bar_ratio = ratio
		_bar.queue_redraw()
	busy = busy or ratio > 0.0
	var removed: bool = false
	for i: int in range(_feed_life.size() - 1, -1, -1):
		_feed_life[i] -= real_delta
		if _feed_life[i] <= 0.0:
			_feed_points.remove_at(i)
			_feed_reasons.remove_at(i)
			_feed_counts.remove_at(i)
			_feed_life.remove_at(i)
			removed = true
	if removed:
		_refresh_feed_text()
	for i: int in _feed_life.size():
		_feed_labels[i].modulate.a = clampf(_feed_life[i] / FEED_FADE, 0.0, 1.0)
	busy = busy or not _feed_life.is_empty()
	if not busy:
		set_process(false)


func _draw_bar() -> void:
	var w: float = _bar.size.x
	var h: float = _bar.size.y
	_bar.draw_rect(Rect2(0.0, 0.0, w, h), Color(0.04, 0.02, 0.03, 0.42))
	var fill_w: float = floorf(w * _bar_ratio)
	if fill_w > 0.0:
		var color: Color = _bar_color
		if _bar_ratio < 0.25:
			color.a = 0.45 + 0.55 * absf(sin(float(Time.get_ticks_msec()) * 0.02))
		_bar.draw_rect(Rect2(0.0, 0.0, fill_w, h), color)


## Número con separador de miles (12,450) o notación científica desde 1E10 (1.00E10).
static func group_digits(value: int) -> String:
	var abs_val: int = absi(value)
	if abs_val >= SCIENTIFIC_SCORE_THRESHOLD:
		var exp_val: int = 0
		var temp: int = abs_val
		while temp >= 10:
			temp /= 10
			exp_val += 1
		var mantissa: float = float(abs_val) / pow(10.0, float(exp_val))
		var mantissa_text: String = "%.2f" % mantissa
		if mantissa_text == "10.00":
			mantissa_text = "1.00"
			exp_val += 1
		var prefix: String = "-" if value < 0 else ""
		return "%s%sE%d" % [prefix, mantissa_text, exp_val]
	var digits: String = str(abs_val)
	var out: String = ""
	var count: int = 0
	for i: int in range(digits.length() - 1, -1, -1):
		out = digits[i] + out
		count += 1
		if count % 3 == 0 and i > 0:
			out = "," + out
	return out
