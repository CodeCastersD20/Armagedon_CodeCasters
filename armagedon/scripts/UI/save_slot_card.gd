class_name SaveSlotCard
extends Button
## Tarjeta "lápida" de un slot de guardado en la selección de partida (PlayMenu): número romano,
## emblema, mejor Score y mejor ronda, o "Nueva cruzada" / "Archivo dañado". Pulsarla juega el
## slot; el botón Borrar pide la confirmación a PlayMenu (no borra por sí mismo).

signal play_requested(slot: int)
signal delete_requested(slot: int)
signal slot_focused(slot: int)

const NUMERALS: Array[String] = ["I", "II", "III"]
const FOCUS_SCALE: float = 1.06
const FOCUS_SECONDS: float = 0.12
const PENTAGRAM_COLOR: Color = Color(1.0, 0.18, 0.06)
const CORRUPT_COLOR: Color = Color(1.0, 0.25, 0.2)

## Textura del emblema compartida por las tres tarjetas (se genera una sola vez).
static var _pentagram: Texture2D

var slot: int = 1
var _scale_tween: Tween

@onready var _numeral: Label = $Content/Numeral
@onready var _emblem: TextureRect = $Content/Emblem
@onready var _warning: Label = $Content/Warning
@onready var _status: Label = $Content/Status
@onready var _score: Label = $Content/Score
@onready var _round: Label = $Content/Round
@onready var _delete_button: Button = $DeleteButton


func _ready() -> void:
	if _pentagram == null:
		_pentagram = IntroMesh.pentagram_texture(PENTAGRAM_COLOR)
	pressed.connect(func() -> void: play_requested.emit(slot))
	_delete_button.pressed.connect(func() -> void: delete_requested.emit(slot))
	focus_entered.connect(_on_focus_entered)
	focus_exited.connect(_set_highlight.bind(false))
	mouse_entered.connect(grab_focus)
	resized.connect(func() -> void: pivot_offset = size * 0.5)
	pivot_offset = size * 0.5


## Rellena la tarjeta con el resumen de `SaveManager.get_slot_summary(slot)`.
func setup(slot_number: int, summary: Dictionary) -> void:
	slot = slot_number
	var exists: bool = bool(summary.get("exists", false))
	var corrupted: bool = bool(summary.get("corrupted", false))
	_numeral.text = NUMERALS[clampi(slot - 1, 0, NUMERALS.size() - 1)]
	_emblem.texture = _pentagram
	_emblem.visible = exists and not corrupted
	_warning.visible = corrupted
	_status.visible = not exists or corrupted
	_score.visible = exists and not corrupted
	_round.visible = exists and not corrupted
	if corrupted:
		_status.text = tr("menu.slot_corrupted_short")
		_status.add_theme_color_override("font_color", CORRUPT_COLOR)
	elif not exists:
		_status.text = tr("menu.slot_new")
		_status.remove_theme_color_override("font_color")
	else:
		var best_score: int = int(summary.get("best_score", 0))
		var best_round: int = int(summary.get("best_round", 0))
		var formatted_score: String = HudStyleMeter.group_digits(best_score)
		_score.text = LocalizationManager.tf("menu.slot_score", [formatted_score])
		_round.text = LocalizationManager.tf("menu.slot_round", [best_round])
	disabled = corrupted
	focus_mode = Control.FOCUS_ALL
	_delete_button.visible = exists


## Botón Borrar de la tarjeta (para encadenar el foco desde PlayMenu).
func get_delete_button() -> Button:
	return _delete_button


func _on_focus_entered() -> void:
	_set_highlight(true)
	slot_focused.emit(slot)


func _set_highlight(active: bool) -> void:
	if _scale_tween != null and _scale_tween.is_valid():
		_scale_tween.kill()
	var target: Vector2 = Vector2.ONE * (FOCUS_SCALE if active else 1.0)
	_scale_tween = create_tween().set_trans(Tween.TRANS_SINE)
	_scale_tween.tween_property(self, "scale", target, FOCUS_SECONDS)
