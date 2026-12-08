class_name CreditsScreen
extends Control
## Pantalla de créditos del juego (#168): equipo CodeCasters, tecnología, audio y agradecimientos.
## Reutiliza la estética PSX gótica de sangre y hierro (PauseThemeBuilder / ShopTheme).

signal closed

const TEX_PANEL_IRON: Texture2D = preload("res://assets/ui/shop/panel_wood_iron.png")
const TEX_DIVIDER_SKULLS: Texture2D = preload("res://assets/ui/shop/divider_grate_skulls.png")
const TEX_AVATAR_SADRACH: Texture2D = preload("res://assets/ui/credits/Sadrash.PNG")
const TEX_AVATAR_ERICK: Texture2D = preload("res://assets/ui/credits/Erick.PNG")
const TEX_AVATAR_ADRIAN: Texture2D = preload("res://assets/ui/credits/adrian.PNG")
const TEX_AVATAR_ADRIANA: Texture2D = preload("res://assets/ui/credits/Adriana.PNG")
const TEX_LOGO_CODECASTERS: Texture2D = preload("res://assets/ui/credits/Codecasters.PNG")

const COLOR_BACKDROP := Color(0.035, 0.014, 0.018, 0.90)
const COLOR_STONE_TINT := Color(0.16, 0.10, 0.11, 0.42)
const COLOR_PENTAGRAM_WATERMARK := Color(0.88, 0.14, 0.14, 0.20)
const COLOR_CARD_BG := Color(0.072, 0.044, 0.056, 0.86)
const COLOR_CARD_BORDER := Color(0.46, 0.15, 0.16, 0.92)
const COLOR_AVATAR_BG := Color(0.035, 0.022, 0.028, 1.0)
const COLOR_ROLE_TEXT := Color(0.84, 0.78, 0.72, 1.0)
const COLOR_SEPARATOR := Color(0.52, 0.16, 0.16, 0.78)

const DIVIDER_HEIGHT: int = 12
const AVATAR_FRAME_SIZE: float = 38.0
const LOGO_FRAME_SIZE := Vector2(48.0, 58.0)
const BACK_BUTTON_MIN_SIZE := Vector2(168.0, 26.0)

static var _scaled_divider: Texture2D

var _theme_builder: PauseThemeBuilder
var _panel_style: StyleBoxTexture
var _member_card_style: StyleBoxFlat
var _info_card_style: StyleBoxFlat
var _avatar_frame_style: StyleBoxFlat
var _logo_frame_style: StyleBoxFlat
var _translatable_labels: Array[Dictionary] = []

@onready var _backdrop: ColorRect = $Backdrop
@onready var _stone_backdrop: TextureRect = $StoneBackdrop
@onready var _pentagram_watermark: TextureRect = $BloodPentagramWatermark
@onready var _title_label: Label = $Margin/Layout/Header/Title
@onready var _subtitle_label: Label = $Margin/Layout/Header/Subtitle
@onready var _skulls_divider: TextureRect = $Margin/Layout/Header/SkullsDivider
@onready var _main_panel: PanelContainer = $Margin/Layout/MainPanel
@onready var _scroll: ScrollContainer = $Margin/Layout/MainPanel/Scroll
@onready var _team_column: VBoxContainer = $Margin/Layout/MainPanel/Scroll/Columns/TeamColumn
@onready var _column_divider: ColorRect = $Margin/Layout/MainPanel/Scroll/Columns/ColumnDivider
@onready var _info_column: VBoxContainer = $Margin/Layout/MainPanel/Scroll/Columns/InfoColumn
@onready var _back_button: Button = $Margin/Layout/Footer/BackButton


func _ready() -> void:
	_theme_builder = PauseThemeBuilder.new()
	_build_styles()
	_apply_base_chrome()
	_populate_team_column()
	_populate_info_column()
	_apply_nearest_recursive(self)
	_back_button.pressed.connect(close)
	if not LocalizationManager.language_changed.is_connected(_on_language_changed):
		LocalizationManager.language_changed.connect(_on_language_changed)
	_refresh_texts()


func _exit_tree() -> void:
	if LocalizationManager.language_changed.is_connected(_on_language_changed):
		LocalizationManager.language_changed.disconnect(_on_language_changed)


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		close()


## Muestra la pantalla de créditos, reinicia el desplazamiento y enfoca el botón Volver.
func open() -> void:
	_refresh_texts()
	_scroll.scroll_vertical = 0
	visible = true
	_back_button.grab_focus.call_deferred()


## Cierra la pantalla de créditos y avisa al contenedor padre para devolver el foco.
func close() -> void:
	if not visible:
		return
	visible = false
	closed.emit()


func _build_styles() -> void:
	_panel_style = ShopTheme.make_nine_slice_box(
		TEX_PANEL_IRON,
		Color(0.76, 0.64, 0.62, 0.86),
		52.0,
		16.0,
		52.0,
		16.0,
		18.0,
		17.0,
		18.0,
		15.0
	)
	_member_card_style = ShopTheme.make_asym_box(
		COLOR_CARD_BG, COLOR_CARD_BORDER, 2, 1, 1, 1, 6.0, 3.0, false
	)
	_info_card_style = ShopTheme.make_asym_box(
		COLOR_CARD_BG, ShopTheme.COLOR_IRON_RIVET, 2, 1, 1, 1, 8.0, 5.0, false
	)
	_avatar_frame_style = ShopTheme.make_box(
		COLOR_AVATAR_BG, ShopTheme.COLOR_IRON_RIVET, 2, 0.0, 0.0, false
	)
	_logo_frame_style = ShopTheme.make_box(
		COLOR_AVATAR_BG, ShopTheme.COLOR_GOLD, 2, 2.0, 2.0, false
	)
	if _scaled_divider == null:
		_scaled_divider = _build_scaled_divider()


func _apply_base_chrome() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_backdrop.color = COLOR_BACKDROP
	_stone_backdrop.self_modulate = COLOR_STONE_TINT
	_pentagram_watermark.self_modulate = COLOR_PENTAGRAM_WATERMARK

	ShopTheme.style_hud_label(_title_label, 16, ShopTheme.COLOR_GOLD_BRIGHT, 2)
	ShopTheme.style_hud_label(_subtitle_label, 9, ShopTheme.COLOR_FIRE_EMBER, 2)
	_register_label(_title_label, "credits.game_title", "ARMAGEDON")
	_register_label(_subtitle_label, "credits.title", "CRÉDITOS")

	_skulls_divider.texture = _scaled_divider
	_skulls_divider.custom_minimum_size = Vector2(0.0, float(DIVIDER_HEIGHT))
	_skulls_divider.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_skulls_divider.stretch_mode = TextureRect.STRETCH_TILE

	_main_panel.add_theme_stylebox_override("panel", _panel_style)
	_column_divider.color = COLOR_SEPARATOR

	_back_button.custom_minimum_size = BACK_BUTTON_MIN_SIZE
	_theme_builder.style_iron_button(_back_button, 9)


func _populate_team_column() -> void:
	_clear_children(_team_column)
	_team_column.add_child(
		_make_section_header("credits.section_team", "EQUIPO PRINCIPAL · CODECASTERS")
	)
	for entry: Dictionary in _get_team_entries():
		_team_column.add_child(_make_member_card(entry))


func _populate_info_column() -> void:
	_clear_children(_info_column)
	_info_column.add_child(
		_make_section_header("credits.section_production", "PRODUCCIÓN, TECNOLOGÍA Y RECURSOS")
	)
	_info_column.add_child(_make_studio_card())
	_info_column.add_child(
		_make_info_card(
			"credits.engine_label",
			"MOTOR Y HERRAMIENTAS",
			"credits.engine_body",
			"Godot Engine 4.7, Blender, Aseprite y herramientas de audio."
		)
	)
	_info_column.add_child(
		_make_info_card(
			"credits.audio_label",
			"AUDIO Y BANDA SONORA",
			"credits.audio_body",
			"Música original y SFX del proyecto."
		)
	)
	_info_column.add_child(
		_make_info_card(
			"credits.thanks_label",
			"AGRADECIMIENTOS ESPECIALES",
			"credits.thanks_body",
			"Playtesters, mentores y Universidad Tecnológica de Hermosillo."
		)
	)


func _make_section_header(key: String, fallback: String) -> VBoxContainer:
	var wrapper := VBoxContainer.new()
	wrapper.add_theme_constant_override("separation", 2)
	wrapper.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var label := Label.new()
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ShopTheme.style_hud_label(label, 8, ShopTheme.COLOR_GOLD, 1)
	_register_label(label, key, fallback)
	wrapper.add_child(label)

	var line := ColorRect.new()
	line.custom_minimum_size = Vector2(0.0, 1.0)
	line.color = COLOR_SEPARATOR
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wrapper.add_child(line)
	return wrapper


func _make_member_card(entry: Dictionary) -> PanelContainer:
	var card := PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	card.add_theme_stylebox_override("panel", _member_card_style)
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 7)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(row)

	var avatar_frame := PanelContainer.new()
	avatar_frame.custom_minimum_size = Vector2(AVATAR_FRAME_SIZE, AVATAR_FRAME_SIZE)
	avatar_frame.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	avatar_frame.add_theme_stylebox_override("panel", _avatar_frame_style)
	avatar_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(avatar_frame)

	var avatar := TextureRect.new()
	avatar.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	avatar.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	avatar.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	avatar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	avatar.size_flags_vertical = Control.SIZE_EXPAND_FILL
	avatar.texture = entry["avatar"] as Texture2D
	avatar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	avatar_frame.add_child(avatar)

	var text_col := VBoxContainer.new()
	text_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text_col.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	text_col.add_theme_constant_override("separation", 1)
	text_col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(text_col)

	var name_label := Label.new()
	name_label.text = String(entry["name"])
	name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ShopTheme.style_hud_label(name_label, 8, ShopTheme.COLOR_PARCHMENT, 1)
	text_col.add_child(name_label)

	var handle_label := Label.new()
	handle_label.text = String(entry["handle"])
	handle_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ShopTheme.style_hud_label(handle_label, 7, ShopTheme.COLOR_GOLD_BRIGHT, 1)
	text_col.add_child(handle_label)

	var role_label := Label.new()
	role_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	role_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ShopTheme.style_hud_label(role_label, 7, COLOR_ROLE_TEXT, 1)
	_register_label(role_label, String(entry["role_key"]), String(entry["role_fallback"]))
	text_col.add_child(role_label)

	return card


func _make_studio_card() -> PanelContainer:
	var card := PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	card.size_flags_stretch_ratio = 1.45
	card.add_theme_stylebox_override("panel", _info_card_style)
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(row)

	var logo_frame := PanelContainer.new()
	logo_frame.custom_minimum_size = LOGO_FRAME_SIZE
	logo_frame.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	logo_frame.add_theme_stylebox_override("panel", _logo_frame_style)
	logo_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(logo_frame)

	var logo := TextureRect.new()
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	logo.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	logo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	logo.size_flags_vertical = Control.SIZE_EXPAND_FILL
	logo.texture = TEX_LOGO_CODECASTERS
	logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	logo_frame.add_child(logo)

	var text_col := VBoxContainer.new()
	text_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text_col.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	text_col.add_theme_constant_override("separation", 2)
	text_col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(text_col)

	var heading := Label.new()
	heading.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ShopTheme.style_hud_label(heading, 7, ShopTheme.COLOR_FIRE_EMBER, 1)
	_register_label(heading, "credits.studio_label", "ESTUDIO")
	text_col.add_child(heading)

	var studio_name := Label.new()
	studio_name.text = "CodeCasters"
	studio_name.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ShopTheme.style_hud_label(studio_name, 11, ShopTheme.COLOR_GOLD_BRIGHT, 2)
	text_col.add_child(studio_name)

	var subtitle := Label.new()
	subtitle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	subtitle.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ShopTheme.style_hud_label(subtitle, 7, COLOR_ROLE_TEXT, 1)
	_register_label(subtitle, "credits.studio_subtitle", "Equipo de Desarrollo Independiente")
	text_col.add_child(subtitle)

	return card


func _make_info_card(
	title_key: String, title_fallback: String, body_key: String, body_fallback: String
) -> PanelContainer:
	var card := PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	card.add_theme_stylebox_override("panel", _info_card_style)
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var col := VBoxContainer.new()
	col.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	col.add_theme_constant_override("separation", 2)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(col)

	var heading := Label.new()
	heading.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ShopTheme.style_hud_label(heading, 7, ShopTheme.COLOR_FIRE_EMBER, 1)
	_register_label(heading, title_key, title_fallback)
	col.add_child(heading)

	var body := Label.new()
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ShopTheme.style_hud_label(body, 8, ShopTheme.COLOR_PARCHMENT, 1)
	_register_label(body, body_key, body_fallback)
	col.add_child(body)

	return card


func _get_team_entries() -> Array[Dictionary]:
	return [
		{
			"name": "Sadrach Juan Diego García Flores.",
			"handle": "(Sadrach34)",
			"role_key": "credits.role_sadrach",
			"role_fallback": "Arquitectura, Jefes, Audio y Sistemas",
			"avatar": TEX_AVATAR_SADRACH,
		},
		{
			"name": "Erick Daniel Arvayo Aviles.",
			"handle": "(Ddarielz)",
			"role_key": "credits.role_erick",
			"role_fallback": "Arena del Coliseo, Tienda, HUD y UI PSX",
			"avatar": TEX_AVATAR_ERICK,
		},
		{
			"name": "Adrian Eduardo Santos Rosales.",
			"handle": "(AdrianS-127)",
			"role_key": "credits.role_adrian",
			"role_fallback": "Combate, Armas, Enemigos y Rondas",
			"avatar": TEX_AVATAR_ADRIAN,
		},
		{
			"name": "Jesus Adriana Martinez Trillas.",
			"handle": "(Alfion72)",
			"role_key": "credits.role_adriana",
			"role_fallback": "Audio SFX, Diseño, Documentación y QA",
			"avatar": TEX_AVATAR_ADRIANA,
		},
	]


func _register_label(label: Label, key: String, fallback: String) -> void:
	_translatable_labels.append({"label": label, "key": key, "fallback": fallback})


func _refresh_texts() -> void:
	for item: Dictionary in _translatable_labels:
		var lbl := item["label"] as Label
		if is_instance_valid(lbl):
			lbl.text = LocalizationManager.t(String(item["key"]), String(item["fallback"]))
	_back_button.text = LocalizationManager.t("credits.back", "[ ESC ] VOLVER")


func _on_language_changed(_locale: String) -> void:
	_refresh_texts()


func _clear_children(container: Node) -> void:
	for child: Node in container.get_children():
		child.queue_free()


func _apply_nearest_recursive(node: Node) -> void:
	if node is CanvasItem:
		(node as CanvasItem).texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	for child: Node in node.get_children():
		_apply_nearest_recursive(child)


static func _build_scaled_divider() -> Texture2D:
	var src_img: Image = TEX_DIVIDER_SKULLS.get_image()
	if src_img == null:
		return TEX_DIVIDER_SKULLS
	var copy: Image = src_img.duplicate() as Image
	if copy.is_compressed() and copy.decompress() != OK:
		return TEX_DIVIDER_SKULLS
	var ratio: float = float(DIVIDER_HEIGHT) / maxf(float(copy.get_height()), 1.0)
	var target_w: int = maxi(roundi(float(copy.get_width()) * ratio), 16)
	copy.resize(target_w, DIVIDER_HEIGHT, Image.INTERPOLATE_NEAREST)
	return ImageTexture.create_from_image(copy)
