class_name SubtitleOverlay
extends CanvasLayer
## Subtítulos en pantalla para las líneas de voz de Lucifer y el Mercader.

const SUBTITLE_LAYER: int = 18
const BOTTOM_MARGIN: float = 64.0
const FADE_IN_SECONDS: float = 0.12
const FADE_OUT_SECONDS: float = 0.25
const EXTRA_HOLD_SECONDS: float = 0.35
const MIN_DURATION_SECONDS: float = 1.6

const SPEAKER_LUCIFER: String = "LUCIFER"
const SPEAKER_MERCHANT: String = "MERCADER"
const COLOR_LUCIFER: Color = Color(0.95, 0.32, 0.24)
const COLOR_MERCHANT: Color = Color(0.45, 0.85, 0.95)
const COLOR_TEXT: Color = Color(0.96, 0.94, 0.88)
const COLOR_BG: Color = Color(0.04, 0.03, 0.05, 0.82)
const COLOR_BORDER: Color = Color(0.55, 0.42, 0.24, 0.7)

const SUBTITLES: Dictionary = {
	"lucifer_intro_01.ogg": "Bienvenido al fondo.",
	"lucifer_intro_02.ogg": "Aquí nadie escuchará tus plegarias.",
	"lucifer_intro_03.ogg": "Hermano... tan lejos de Padre, tan cerca de mí.",
	"lucifer_round_01.ogg": "¡Otra más! ¡Diviérteme!",
	"lucifer_round_02.ogg": "¿Cuántas van? Lo siento, no puse atención.",
	"lucifer_round_03.ogg": "Tic tac, hermanito... tic tac.",
	"lucifer_boss_announce_01.ogg": "Veamos cuánto duras contra mi primer varón.",
	"lucifer_boss_announce_02.ogg": "Ante ti se alza... uno entre un millón.",
	"lucifer_low_hp_01.ogg": "Qué frágil eres...",
	"lucifer_low_hp_02.ogg": "Puedo ver que tu final se acerca.",
	"lucifer_low_hp_03.ogg": "Duele... ¿verdad?",
	"lucifer_low_hp_04.ogg": "Les enviaré tus alas a Padre.",
	"lucifer_damage_01.ogg": "Duele, ¿verdad?",
	"lucifer_damage_02.ogg": "Ese será el último.",
	"lucifer_damage_03.ogg": "Así se siente la realidad.",
	"lucifer_spawn_01.ogg": "Ya no soy una voz en la oscuridad. Mírame bien.",
	"lucifer_spawn_02.ogg": "¡Que comience, y que el infierno entero escuche!",
	"lucifer_spawn_03.ogg": "¡No eres Miguel! ¡Tú no eres mi rival!",
	"lucifer_spawn_04.ogg": "Dejé que llegaras... ¿de verdad creíste que fue mérito tuyo?",
	"lucifer_attack_01.ogg": "¡Esquiva esto!",
	"lucifer_attack_02.ogg": "Corre... diviérteme.",
	"lucifer_attack_03.ogg": "¿Eso es todo lo que tienes?",
	"lucifer_hit_01.ogg": "Ja... un rasguño.",
	"lucifer_hit_02.ogg": "Sigue... gasta tus fuerzas.",
	"lucifer_hit_03.ogg": "¿Tantas mejoras... para nada?",
	"lucifer_hit_04.ogg": "Inténtalo otra vez.",
	"merchant_emerge_01.ogg": "Ja, mírate. He visto cadáveres más presentables.",
	"merchant_emerge_02.ogg": "¿Te divertiste? Porque yo sí.",
	"merchant_emerge_03.ogg": "Vaya espectáculo... casi me haces llorar.",
	"merchant_emerge_04.ogg": "¿Eso es sangre? Espero que no sea mía.",
	"merchant_emerge_05.ogg": "¡Sigues entero! Qué decepción para las apuestas.",
	"merchant_emerge_06.ogg": "Qué día tan infernal... ¿lo entiendes?",
	"merchant_emerge_07.ogg": "¿Siempre tienes esa cara, o es por mí?",
	"merchant_emerge_08.ogg": "Sonríe un poco, estás en el infierno.",
	"merchant_emerge_09.ogg": "Yo vendo, tú matas... un negocio precioso.",
	"merchant_emerge_10.ogg": "Ay, la violencia... el verdadero lenguaje universal.",
	"merchant_greet_01.ogg": "¡Oh, mi cliente favorito!",
	"merchant_greet_02.ogg": "Vaya, vaya... ¿otra vez de visita?",
	"merchant_greet_03.ogg": "Pasa, pasa, no muerdo... casi nunca.",
	"merchant_greet_04.ogg": "¡Qué alegría, más dinero!",
	"merchant_greet_05.ogg": "¿Listo para otra carnicería, celestial?",
	"merchant_buy_01.ogg": "Excelente elección... probablemente.",
	"merchant_buy_02.ogg": "¡Una ganga! Para mí, claro.",
	"merchant_buy_03.ogg": "Toca pagar, plumas.",
	"merchant_buy_04.ogg": "Calidad infernal, garantía inexistente.",
	"merchant_buy_05.ogg": "Llévate dos, así mueres mejor equipado.",
	"merchant_bye_01.ogg": "Que no te maten.",
	"merchant_bye_02.ogg": "Vuelve pronto... alitas.",
	"merchant_bye_03.ogg": "Que tengas una matanza maravillosa.",
	"merchant_bye_04.ogg": "Y recuerda: nada de devoluciones.",
}

var _panel: PanelContainer
var _speaker_label: Label
var _text_label: Label
var _fade_tween: Tween
var _remaining: float = 0.0
var _active: bool = false
var _font_theme: Theme


func _ready() -> void:
	add_to_group("subtitle_overlay")
	layer = SUBTITLE_LAYER
	process_mode = Node.PROCESS_MODE_PAUSABLE
	_build_ui()
	_panel.visible = false
	_panel.modulate.a = 0.0
	set_process(false)


func _process(delta: float) -> void:
	if not _active:
		return
	_remaining -= delta
	if _remaining <= 0.0:
		hide_subtitle()


## Aplica la fuente de la tienda a los diálogos (DebugControls).
func set_font(font: Font, size_scale: float = 1.0) -> void:
	if _font_theme == null:
		_font_theme = Theme.new()
	_font_theme.default_font = font
	ShopTheme.apply_font_to_layer(self, _font_theme, size_scale)


func show_for_stream(stream: AudioStream) -> void:
	if stream == null:
		return
	var file_name: String = stream.resource_path.get_file()
	if not SUBTITLES.has(file_name):
		return

	var is_lucifer: bool = file_name.begins_with("lucifer_")
	var speaker: String = SPEAKER_LUCIFER if is_lucifer else SPEAKER_MERCHANT
	var speaker_color: Color = COLOR_LUCIFER if is_lucifer else COLOR_MERCHANT
	var line: String = str(SUBTITLES[file_name])

	_speaker_label.text = "%s:" % speaker
	_speaker_label.add_theme_color_override("font_color", speaker_color)
	_text_label.text = line

	var duration: float = stream.get_length()
	_remaining = maxf(duration + EXTRA_HOLD_SECONDS, MIN_DURATION_SECONDS)
	_active = true
	set_process(true)

	_kill_tween()
	_panel.visible = true
	_fade_tween = create_tween()
	_fade_tween.tween_property(_panel, "modulate:a", 1.0, FADE_IN_SECONDS)


func hide_subtitle() -> void:
	if not _active and not _panel.visible:
		return
	_active = false
	set_process(false)
	_kill_tween()
	_fade_tween = create_tween()
	_fade_tween.tween_property(_panel, "modulate:a", 0.0, FADE_OUT_SECONDS)
	_fade_tween.tween_callback(_on_fade_out_done)


func _on_fade_out_done() -> void:
	if not _active:
		_panel.visible = false


func _kill_tween() -> void:
	if _fade_tween != null and _fade_tween.is_valid():
		_fade_tween.kill()
	_fade_tween = null


func _build_ui() -> void:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	var anchor := HBoxContainer.new()
	anchor.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	anchor.offset_top = -BOTTOM_MARGIN - 40.0
	anchor.offset_bottom = -BOTTOM_MARGIN
	anchor.alignment = BoxContainer.ALIGNMENT_CENTER
	anchor.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(anchor)

	_panel = PanelContainer.new()
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.custom_minimum_size = Vector2(0.0, 22.0)

	var style := StyleBoxFlat.new()
	style.bg_color = COLOR_BG
	style.border_color = COLOR_BORDER
	style.set_border_width_all(1)
	style.set_corner_radius_all(3)
	style.content_margin_left = 10.0
	style.content_margin_right = 10.0
	style.content_margin_top = 4.0
	style.content_margin_bottom = 4.0
	_panel.add_theme_stylebox_override("panel", style)
	anchor.add_child(_panel)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.add_child(row)

	_speaker_label = Label.new()
	_speaker_label.add_theme_font_size_override("font_size", 11)
	_speaker_label.add_theme_constant_override("outline_size", 2)
	_speaker_label.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 0.95))
	_speaker_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_speaker_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(_speaker_label)

	_text_label = Label.new()
	_text_label.add_theme_font_size_override("font_size", 11)
	_text_label.add_theme_color_override("font_color", COLOR_TEXT)
	_text_label.add_theme_constant_override("outline_size", 2)
	_text_label.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 0.95))
	_text_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_text_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(_text_label)
