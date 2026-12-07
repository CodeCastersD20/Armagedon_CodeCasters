class_name ScoreScreen
extends CanvasLayer
## Pantalla de Score al escapar (GDD §3, §16.3). Diseñada para el viewport de 640×360:
## título arriba, emblema con el rango (E..SSS) a la izquierda y desglose a la derecha.
## Se anima por pasos (filas, conteo del total y "sello" del rango); aceptar salta la animación
## y una segunda pulsación continúa. `GameFlow` espera `closed` para volver al menú.

signal closed

const STYLE: HudStyleData = preload("res://data/ui/hud/gothic.tres")
const STAMP_SFX: AudioStream = preload("res://assets/audio/sfx/ui/SFX_Fall_Impact.wav")
const RECORD_SFX: AudioStream = preload("res://assets/audio/sfx/ui/SFX_Divine_Restore.wav")
const ROW_COUNT_SECONDS: float = 0.35
const ROW_GAP_SECONDS: float = 0.12
const TOTAL_COUNT_SECONDS: float = 0.9
const HEADER_LINE_Y: float = 78.0
const COLUMN_SPLIT: float = 0.37

var _root: Control
var _backdrop: ScoreBackdrop
var _flash: ColorRect
var _title: Label
var _subtitle: Label
var _emblem: ScoreRankEmblem
var _letter: Label
var _rank_caption: Label
var _rank_title: Label
var _rows: Array[Control] = []
var _kills_name: Label
var _row_values: Array[Label] = []
var _row_targets: PackedInt32Array = PackedInt32Array()
var _total_row: Control
var _total_label: Label
var _best_label: Label
var _record_label: Label
var _prompt: Button
var _sequence: Tween
var _loops: Array[Tween] = []
var _open: bool = false
var _revealed: bool = false
var _total: int = 0
var _new_best: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_to_group("score_screen")
	layer = 30
	_build()
	_root.visible = false


## Muestra el resultado de `manager`; `await screen.closed` para seguir.
func show_result(manager: ScoreManager) -> void:
	var config: ScoreConfig = manager.get_config()
	_total = manager.get_score()
	_new_best = manager.was_new_best()
	var rank: int = manager.get_rank_index()
	_letter.text = config.rank_names[rank]
	_letter.add_theme_font_size_override("font_size", 120 if _letter.text.length() < 3 else 80)
	var color: Color = config.rank_colors[rank] if rank < config.rank_colors.size() else Color.WHITE
	_letter.add_theme_color_override("font_color", color)
	_emblem.set_rank_color(color)
	_rank_title.text = (
		tr(config.rank_title_keys[rank]) if rank < config.rank_title_keys.size() else ""
	)
	_rank_title.add_theme_color_override("font_color", color)
	_subtitle.text = LocalizationManager.tf(
		"score.subtitle", [manager.get_final_round(), _format_time(manager.get_played_seconds())]
	)
	_fill_rows(manager)
	_best_label.text = LocalizationManager.tf(
		"score.best", [HudStyleMeter.group_digits(maxi(manager.get_previous_best(), _total))]
	)
	_reset_reveal()
	_root.visible = true
	_backdrop.set_process(true)
	_emblem.set_process(true)
	_open = true
	_play_sequence()


func _unhandled_input(event: InputEvent) -> void:
	if not _open or not event.is_action_pressed("ui_accept"):
		return
	get_viewport().set_input_as_handled()
	_advance()


func _advance() -> void:
	if not _revealed:
		_finish_reveal()
		return
	_open = false
	_backdrop.set_process(false)
	_emblem.set_process(false)
	for loop in _loops:
		loop.kill()
	closed.emit()


# ---------------------------------------------------------------- construcción


func _build() -> void:
	_root = Control.new()
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_root)
	_backdrop = ScoreBackdrop.new()
	_backdrop.accent = STYLE.color_accent
	_backdrop.header_line_y = HEADER_LINE_Y
	_backdrop.column_split = COLUMN_SPLIT
	_backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.add_child(_backdrop)

	_title = _label(_root, tr("score.title"), 40, STYLE.color_accent, true)
	_span_width(_title, 14.0)
	_title.pivot_offset = Vector2(320.0, 20.0)
	_subtitle = _label(_root, "", 10, Color(1.0, 0.92, 0.8), false)
	_span_width(_subtitle, 55.0)

	_build_rank_column()
	_build_breakdown_column()

	_prompt = Button.new()
	_prompt.flat = true
	_prompt.focus_mode = Control.FOCUS_NONE
	_prompt.text = tr("score.continue")
	if STYLE.font_text != null:
		_prompt.add_theme_font_override("font", STYLE.font_text)
	_prompt.add_theme_font_size_override("font_size", roundi(11.0 * STYLE.font_text_scale))
	for state in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		_prompt.add_theme_color_override(state, STYLE.color_accent)
	_prompt.add_theme_color_override("font_outline_color", STYLE.color_outline)
	_prompt.add_theme_constant_override("outline_size", STYLE.outline_size)
	_prompt.anchor_left = 0.3
	_prompt.anchor_right = 0.7
	_prompt.anchor_top = 1.0
	_prompt.anchor_bottom = 1.0
	_prompt.offset_top = -44.0
	_prompt.offset_bottom = -22.0
	_prompt.pressed.connect(_advance)
	_root.add_child(_prompt)

	_flash = ColorRect.new()
	_flash.color = Color(1.0, 1.0, 1.0, 0.0)
	_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_flash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.add_child(_flash)


func _build_rank_column() -> void:
	var column := VBoxContainer.new()
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_theme_constant_override("separation", 2)
	column.anchor_left = 0.0
	column.anchor_right = COLUMN_SPLIT
	column.anchor_top = 0.0
	column.anchor_bottom = 1.0
	column.offset_left = 14.0
	column.offset_right = -6.0
	column.offset_top = HEADER_LINE_Y + 8.0
	column.offset_bottom = -40.0
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(column)
	_rank_caption = _label(column, tr("score.rank"), 10, STYLE.color_dim, false)
	_emblem = ScoreRankEmblem.new()
	_emblem.accent = STYLE.color_accent
	_emblem.custom_minimum_size = Vector2(150.0, 150.0)
	_emblem.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	column.add_child(_emblem)
	_letter = _label(_emblem, "", 64, Color.WHITE, true)
	_letter.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_letter.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_letter.add_theme_constant_override("outline_size", STYLE.outline_size + 3)
	_rank_title = _label(column, "", 13, Color.WHITE, false)


func _build_breakdown_column() -> void:
	var column := VBoxContainer.new()
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_theme_constant_override("separation", 3)
	column.anchor_left = COLUMN_SPLIT
	column.anchor_right = 1.0
	column.anchor_top = 0.0
	column.anchor_bottom = 1.0
	column.offset_left = 14.0
	column.offset_right = -22.0
	column.offset_top = HEADER_LINE_Y + 10.0
	column.offset_bottom = -40.0
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(column)
	_kills_name = _add_row(column, "")
	for key in ["score.best_combo", "score.rounds", "score.time_bonus", "score.faith"]:
		_add_row(column, tr(key))
	var line := ColorRect.new()
	line.color = Color(STYLE.color_accent, 0.7)
	line.custom_minimum_size = Vector2(0.0, 1.0)
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(line)
	var total_row := HBoxContainer.new()
	total_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(total_row)
	var total_name := _label(total_row, tr("score.total"), 16, STYLE.color_accent, false)
	total_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	total_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	total_name.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_total_label = _label(total_row, "0", 40, Color.WHITE, true)
	_total_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_total_row = total_row
	var footer := HBoxContainer.new()
	footer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(footer)
	_best_label = _label(footer, "", 10, Color(1.0, 0.92, 0.8, 0.75), false)
	_best_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_best_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_record_label = _label(footer, tr("score.new_best"), 12, STYLE.color_main, false)


## Fila del desglose; devuelve el Label del nombre.
func _add_row(parent: Node, row_name: String) -> Label:
	var panel := PanelContainer.new()
	var box := StyleBoxFlat.new()
	box.bg_color = Color(1.0, 0.85, 0.6, 0.07 if _rows.size() % 2 == 0 else 0.03)
	box.border_color = Color(STYLE.color_accent, 0.5)
	box.border_width_left = 2
	box.set_content_margin_all(2.0)
	box.content_margin_left = 6.0
	box.content_margin_right = 6.0
	panel.add_theme_stylebox_override("panel", box)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(panel)
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(row)
	var name_label := _label(row, row_name, 11, Color(1.0, 0.92, 0.8), false)
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	name_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var value := _label(row, "0", 20, Color.WHITE, true)
	value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_rows.append(panel)
	_row_values.append(value)
	return name_label


## Label a lo ancho de la pantalla, centrado, a `top` píxeles del borde superior.
func _span_width(label: Label, top: float) -> void:
	label.anchor_left = 0.0
	label.anchor_right = 1.0
	label.offset_left = 0.0
	label.offset_right = 0.0
	label.offset_top = top
	label.offset_bottom = top


func _label(parent: Node, text: String, size: int, color: Color, numbers: bool) -> Label:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var font: Font = STYLE.font_numbers if numbers else STYLE.font_text
	if font != null:
		label.add_theme_font_override("font", font)
	var scale_factor: float = 1.0 if numbers else maxf(STYLE.font_text_scale, 0.5)
	label.add_theme_font_size_override("font_size", roundi(float(size) * scale_factor))
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_outline_color", STYLE.color_outline)
	label.add_theme_constant_override("outline_size", STYLE.outline_size + 1)
	parent.add_child(label)
	return label


# ----------------------------------------------------------------- contenido


## Filas: bajas, mejor combo (texto fijo), rondas, bono de tiempo, Fe.
func _fill_rows(manager: ScoreManager) -> void:
	_row_targets = PackedInt32Array(
		[
			manager.get_breakdown(ScoreManager.BREAKDOWN_KILLS),
			-1,
			manager.get_breakdown(ScoreManager.BREAKDOWN_ROUNDS),
			manager.get_breakdown(ScoreManager.BREAKDOWN_TIME),
			manager.get_breakdown(ScoreManager.BREAKDOWN_FAITH),
		]
	)
	var combo_text: String = (
		"x%.1f  (%d)" % [manager.get_best_multiplier(), manager.get_best_combo()]
		if manager.get_best_combo() > 0
		else "-"
	)
	_row_values[1].text = combo_text
	_row_values[1].add_theme_color_override("font_color", STYLE.color_accent)
	_kills_name.text = LocalizationManager.tf("score.kills", [manager.get_kill_count()])


static func _format_time(seconds: float) -> String:
	var total: int = maxi(floori(seconds), 0)
	return "%02d:%02d" % [floori(float(total) / 60.0), total % 60]


# ---------------------------------------------------------------- animación


func _reset_reveal() -> void:
	_revealed = false
	_root.modulate.a = 0.0
	_title.modulate.a = 0.0
	_subtitle.modulate.a = 0.0
	for i in _rows.size():
		_rows[i].modulate.a = 0.0
		if _row_targets[i] >= 0:
			_row_values[i].text = "0"
	_total_row.modulate.a = 0.0
	_total_label.text = "0"
	_emblem.modulate.a = 0.0
	_rank_title.modulate.a = 0.0
	_rank_caption.modulate.a = 0.0
	_best_label.modulate.a = 0.0
	_record_label.visible = false
	_prompt.modulate.a = 0.0


func _play_sequence() -> void:
	if _sequence != null:
		_sequence.kill()
	_sequence = create_tween().set_ignore_time_scale(true)
	_sequence.tween_property(_root, "modulate:a", 1.0, 0.35)
	_sequence.tween_property(_title, "modulate:a", 1.0, 0.25)
	_sequence.tween_property(_subtitle, "modulate:a", 1.0, 0.2)
	for i in _rows.size():
		_sequence.tween_property(_rows[i], "modulate:a", 1.0, ROW_GAP_SECONDS)
		if _row_targets[i] > 0:
			var value_label: Label = _row_values[i]
			_sequence.tween_method(
				func(v: float) -> void: value_label.text = HudStyleMeter.group_digits(roundi(v)),
				0.0,
				float(_row_targets[i]),
				ROW_COUNT_SECONDS
			)
	_sequence.tween_property(_total_row, "modulate:a", 1.0, 0.15)
	_sequence.tween_method(_set_total_text, 0.0, float(_total), TOTAL_COUNT_SECONDS)
	_sequence.tween_interval(0.25)
	_sequence.tween_callback(_stamp_rank)
	_sequence.tween_interval(0.5)
	_sequence.tween_callback(_finish_reveal)


func _set_total_text(value: float) -> void:
	_total_label.text = HudStyleMeter.group_digits(roundi(value))


func _stamp_rank() -> void:
	AudioManager.play_sfx(STAMP_SFX)
	_rank_caption.modulate.a = 1.0
	_emblem.modulate.a = 1.0
	_emblem.scale = Vector2.ONE * 2.4
	_flash.color.a = 0.55
	var stamp := create_tween().set_ignore_time_scale(true).set_parallel(true)
	stamp.tween_property(_emblem, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(
		Tween.EASE_OUT
	)
	stamp.tween_property(_flash, "color:a", 0.0, 0.45)
	stamp.tween_property(_rank_title, "modulate:a", 1.0, 0.4).set_delay(0.15)


## Deja todo en su estado final (salto con aceptar o fin de la secuencia).
func _finish_reveal() -> void:
	if _revealed:
		return
	_revealed = true
	if _sequence != null:
		_sequence.kill()
	if _emblem.modulate.a < 1.0:
		_stamp_rank()
	_root.modulate.a = 1.0
	_title.modulate.a = 1.0
	_subtitle.modulate.a = 1.0
	for i in _rows.size():
		_rows[i].modulate.a = 1.0
		if _row_targets[i] >= 0:
			_row_values[i].text = HudStyleMeter.group_digits(_row_targets[i])
	_total_row.modulate.a = 1.0
	_set_total_text(float(_total))
	_best_label.modulate.a = 1.0
	_record_label.visible = _new_best
	if _new_best:
		AudioManager.play_sfx(RECORD_SFX)
		_loop_pulse(_record_label, 0.4)
	_loop_pulse(_prompt, 0.6)


func _loop_pulse(node: CanvasItem, seconds: float) -> void:
	node.modulate.a = 1.0
	var loop := create_tween().set_ignore_time_scale(true).set_loops()
	loop.tween_property(node, "modulate:a", 0.35, seconds)
	loop.tween_property(node, "modulate:a", 1.0, seconds)
	_loops.append(loop)
