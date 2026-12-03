extends Node
## Contador de Esquirlas de Alma en el HUD conectado directamente a CurrencyManager.

var _plaque: PanelContainer
var _caption_label: Label
var _amount_label: Label

@onready var _legacy_label: Label = $Esquirlas


func _ready() -> void:
	if _legacy_label != null:
		_legacy_label.visible = false
	_build_plaque()
	if not CurrencyManager.balance_changed.is_connected(_on_balance_changed):
		CurrencyManager.balance_changed.connect(_on_balance_changed)
	if not LocalizationManager.language_changed.is_connected(_on_language_changed):
		LocalizationManager.language_changed.connect(_on_language_changed)
	_on_balance_changed(CurrencyManager.balance, 0)


func _exit_tree() -> void:
	if CurrencyManager.balance_changed.is_connected(_on_balance_changed):
		CurrencyManager.balance_changed.disconnect(_on_balance_changed)
	if LocalizationManager.language_changed.is_connected(_on_language_changed):
		LocalizationManager.language_changed.disconnect(_on_language_changed)


func _build_plaque() -> void:
	_plaque = PanelContainer.new()
	_plaque.name = "ShardPlaque"
	_plaque.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_plaque.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_plaque.custom_minimum_size = Vector2(0.0, 50.0)
	_plaque.offset_left = -94.0
	_plaque.offset_top = -62.0
	_plaque.offset_right = -12.0
	_plaque.offset_bottom = -12.0
	_plaque.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_plaque.grow_vertical = Control.GROW_DIRECTION_BEGIN
	var outer_box: StyleBoxFlat = ShopTheme.make_box(
		ShopTheme.COLOR_OBSIDIAN_HUD, ShopTheme.COLOR_IRON_BORDER, 1, 0.0, 0.0, true
	)
	_plaque.add_theme_stylebox_override("panel", outer_box)
	add_child(_plaque)

	var accent_frame := PanelContainer.new()
	accent_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var accent_box: StyleBoxFlat = ShopTheme.make_asym_box(
		Color(0.0, 0.0, 0.0, 0.0), ShopTheme.COLOR_GOLD, 3, 0, 0, 2, 8.0, 4.0, false
	)
	accent_frame.add_theme_stylebox_override("panel", accent_box)
	_plaque.add_child(accent_frame)

	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 6)
	accent_frame.add_child(row)

	var glyph := Label.new()
	glyph.name = "ShardGlyph"
	glyph.text = "◆"
	glyph.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	glyph.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ShopTheme.style_hud_label(glyph, 16, ShopTheme.COLOR_GOLD_BRIGHT, 2)
	row.add_child(glyph)

	var text_col := VBoxContainer.new()
	text_col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	text_col.add_theme_constant_override("separation", -3)
	text_col.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(text_col)

	_caption_label = Label.new()
	_caption_label.name = "ShardCaption"
	_caption_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ShopTheme.style_hud_label(_caption_label, 7, ShopTheme.COLOR_MUTED_TEXT, 1)
	text_col.add_child(_caption_label)

	_amount_label = Label.new()
	_amount_label.name = "ShardAmount"
	_amount_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ShopTheme.style_hud_label(_amount_label, 15, ShopTheme.COLOR_BONE_TEXT, 2)
	text_col.add_child(_amount_label)


func _on_language_changed(_locale: String) -> void:
	_on_balance_changed(CurrencyManager.balance, 0)


func _on_balance_changed(new_balance: int, _delta: int) -> void:
	var localized: String = LocalizationManager.tf("shards.label", [new_balance])
	if _legacy_label != null and _legacy_label.text != localized:
		_legacy_label.text = localized
	var caption: String = _extract_caption(localized)
	if _caption_label != null and _caption_label.text != caption:
		_caption_label.text = caption
	var amount_text: String = "%d" % new_balance
	if _amount_label != null and _amount_label.text != amount_text:
		_amount_label.text = amount_text


func _extract_caption(localized: String) -> String:
	var colon_idx: int = localized.find(":")
	if colon_idx > 0:
		return localized.substr(0, colon_idx).strip_edges().to_upper()
	return CurrencyManager.get_currency_name().to_upper()
