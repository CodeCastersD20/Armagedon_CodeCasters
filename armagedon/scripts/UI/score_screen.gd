class_name ScoreScreen
extends CanvasLayer
## Pantalla de Score al escapar (GDD §3, §16.3): Score final, rango, ronda y mejor Score.
## `GameFlow` la muestra tras el destello blanco del escape y espera `closed` para ir al menú.

signal closed

const STYLE: HudStyleData = preload("res://data/ui/hud/gothic.tres")
const FADE_SECONDS: float = 0.6

var _root: Control
var _rank_label: Label
var _score_label: Label
var _round_label: Label
var _best_label: Label
var _new_best_label: Label
var _continue_button: Button
var _open: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_to_group("score_screen")
	layer = 30
	_build()
	_root.visible = false


## Muestra el resultado; `await screen.closed` para seguir cuando el jugador continúe.
func show_result(score: int, rank: String, round_reached: int, best: int, new_best: bool) -> void:
	_score_label.text = str(score)
	_rank_label.text = rank
	_round_label.text = LocalizationManager.tf("score.round", [round_reached])
	_best_label.text = LocalizationManager.tf("score.best", [maxi(best, score)])
	_new_best_label.visible = new_best
	_root.modulate.a = 0.0
	_root.visible = true
	_open = true
	create_tween().set_ignore_time_scale(true).tween_property(
		_root, "modulate:a", 1.0, FADE_SECONDS
	)
	_continue_button.grab_focus()


func _unhandled_input(event: InputEvent) -> void:
	if _open and event.is_action_pressed("ui_accept"):
		get_viewport().set_input_as_handled()
		_close()


func _close() -> void:
	if not _open:
		return
	_open = false
	closed.emit()


func _build() -> void:
	_root = Control.new()
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_root)
	var back := ColorRect.new()
	back.color = Color(0.02, 0.01, 0.01, 0.92)
	back.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.add_child(back)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.add_child(center)
	var plate := HudPlate.new()
	plate.fill_color = STYLE.color_bg
	plate.border_color = STYLE.color_accent
	plate.padding = 24.0
	plate.chamfer = 10.0
	center.add_child(plate)
	var col := VBoxContainer.new()
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override("separation", 10)
	plate.add_child(col)
	_label(col, tr("score.title"), STYLE.font_big, STYLE.color_accent)
	_label(col, tr("score.rank"), STYLE.font_small, STYLE.color_main)
	_rank_label = _label(col, "", STYLE.font_big * 3, STYLE.color_accent)
	_label(col, tr("score.final"), STYLE.font_small, STYLE.color_main)
	_score_label = _label(col, "", STYLE.font_big + 10, Color.WHITE)
	_round_label = _label(col, "", STYLE.font_small + 2, Color.WHITE)
	_best_label = _label(col, "", STYLE.font_small + 2, STYLE.color_accent)
	_new_best_label = _label(col, tr("score.new_best"), STYLE.font_small + 4, STYLE.color_main)
	_continue_button = Button.new()
	_continue_button.text = tr("score.continue")
	_continue_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	if STYLE.font_text != null:
		_continue_button.add_theme_font_override("font", STYLE.font_text)
	_continue_button.add_theme_font_size_override("font_size", STYLE.font_small + 4)
	_continue_button.pressed.connect(_close)
	col.add_child(_continue_button)


func _label(parent: Node, text: String, size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var font: Font = STYLE.font_numbers if STYLE.font_numbers != null else STYLE.font_text
	if font != null:
		label.add_theme_font_override("font", font)
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_outline_color", STYLE.color_outline)
	label.add_theme_constant_override("outline_size", STYLE.outline_size)
	parent.add_child(label)
	return label
