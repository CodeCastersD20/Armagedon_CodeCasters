class_name HudView
extends Control
## HUD minimalista con varios estilos intercambiables (menú debug > pestaña HUD).
## Escucha señales (vida, Fe, dash, munición, ronda, Esquirlas) y solo reasigna texto al cambiar.
## El estilo "Clásico" devuelve los contadores originales (Labels) y oculta este HUD.

signal style_changed(index: int)

const STYLES: Array = [
	preload("res://data/ui/hud/classic.tres"),
	preload("res://data/ui/hud/half_life.tres"),
	preload("res://data/ui/hud/boomer.tres"),
	preload("res://data/ui/hud/minimal.tres"),
	preload("res://data/ui/hud/barras.tres"),
	preload("res://data/ui/hud/halo.tres"),
	preload("res://data/ui/hud/volt.tres"),
]
const ICONS: Dictionary = {
	"health": preload("res://assets/icons/hud/icon_health.png"),
	"faith": preload("res://assets/icons/hud/icon_faith.png"),
	"ammo": preload("res://assets/icons/hud/icon_ammo.png"),
	"dash": preload("res://assets/icons/hud/icon_dash.png"),
	"shard": preload("res://assets/icons/hud/icon_shard.png"),
	"round": preload("res://assets/icons/hud/icon_round.png"),
	"gun": preload("res://assets/icons/hud/icon_gun.png"),
	"melee": preload("res://assets/icons/hud/icon_melee.png"),
}
const DEFAULT_STYLE: int = 5
const BAR_HEIGHT: float = 4.0

## Nodos de los contadores originales (sus Labels se ocultan salvo en el estilo Clásico).
@export var legacy_counters: Array[NodePath] = []
## Mira del juego; este HUD le aplica los parámetros del estilo.
@export var crosshair_path: NodePath = NodePath("")
## Barra de poderes de Fe (habilidades); sigue el estilo elegido.
@export var powers_path: NodePath = NodePath("")

var _style: HudStyleData
var _style_index: int = -1
var _holder: Control
var _slots: Dictionary = {}
var _hidden_legacy: Array[CanvasItem] = []
var _player: Player
var _manager: WeaponManager
var _round_manager: RoundManager
var _last_round_text: String = ""
var _override_font: Font
var _override_font_scale: float = 1.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_to_group("hud_view")
	if not CurrencyManager.balance_changed.is_connected(_on_balance_changed):
		CurrencyManager.balance_changed.connect(_on_balance_changed)
	_connect_sources.call_deferred()


func _exit_tree() -> void:
	if CurrencyManager.balance_changed.is_connected(_on_balance_changed):
		CurrencyManager.balance_changed.disconnect(_on_balance_changed)


func get_style_names() -> Array[String]:
	var names: Array[String] = []
	for raw: Variant in STYLES:
		names.append((raw as HudStyleData).display_name)
	return names


func get_style_index() -> int:
	return _style_index


func set_style(index: int) -> void:
	if index < 0 or index >= STYLES.size() or index == _style_index:
		return
	var data := STYLES[index] as HudStyleData
	if data == null:
		push_error("HudView: estilo %d inválido" % index)
		return
	_style = data
	_style_index = index
	_rebuild()
	_apply_legacy_visibility()
	_apply_crosshair()
	_apply_powers()
	_refresh_all()
	style_changed.emit(index)


## Sobrescribe la fuente de todos los Labels del HUD (usado por DebugControls).
func set_font(font: Font, size_scale: float = 1.0) -> void:
	_override_font = font
	_override_font_scale = maxf(size_scale, 0.5)
	if _style != null:
		_rebuild()
		_refresh_all()


func _connect_sources() -> void:
	_player = get_tree().get_first_node_in_group("player") as Player
	_manager = get_tree().get_first_node_in_group("weapon_manager") as WeaponManager
	_round_manager = get_tree().get_first_node_in_group("round_manager") as RoundManager
	if _player != null:
		_player.health_changed.connect(_on_health_changed)
		_player.faith_changed.connect(_on_faith_changed)
		_player.stamina_changed.connect(_on_stamina_changed)
	if _manager != null:
		_manager.weapon_changed.connect(_on_weapon_changed)
		_manager.ammo_changed.connect(_on_ammo_changed)
		_manager.reload_started.connect(_on_reload_started)
		_manager.reload_finished.connect(_refresh_ammo)
	if _round_manager != null:
		_round_manager.state_changed.connect(_on_round_state_changed)
		_round_manager.round_started.connect(_on_round_started)
		_round_manager.round_time_changed.connect(_on_time_changed)
		_round_manager.rest_time_changed.connect(_on_time_changed)
	set_style(DEFAULT_STYLE)


# ---------------------------------------------------------------- construcción


func _rebuild() -> void:
	if _holder != null:
		remove_child(_holder)
		_holder.queue_free()
	_slots.clear()
	_last_round_text = ""
	_holder = Control.new()
	_holder.name = "Holder"
	_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_holder.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_holder)
	match _style.layout:
		HudStyleData.Layout.CORNER_BOXES:
			_build_corner_boxes()
		HudStyleData.Layout.FLOATING:
			_build_floating()
		HudStyleData.Layout.THIN_BARS:
			_build_thin_bars()
		HudStyleData.Layout.HALO:
			_build_halo()
		HudStyleData.Layout.VOLT:
			_build_volt()
		_:
			pass


## Half-Life / Boomer shooter: placas en las esquinas (planas o con marco biselado).
func _build_corner_boxes() -> void:
	var left: Container = _anchored(Control.PRESET_BOTTOM_LEFT, _panel_box())
	var left_row := _hbox(left, 14)
	_stat(left_row, "hp", _style.label_health, "health")
	_stat(left_row, "faith", _style.label_faith, "faith", "", _style.color_faith)
	_pips_block(left_row)
	var right: Container = _anchored(Control.PRESET_BOTTOM_RIGHT, _panel_box())
	_stat(_hbox(right, 14), "ammo", _style.label_ammo, "ammo", "ammo_max")
	var top: Container = _anchored(Control.PRESET_TOP_RIGHT, _panel_box())
	var top_row := _hbox(top, 14)
	_caption_value(top_row, "round", _style.label_round, "round")
	_caption_value(top_row, "shards", _style.label_shards, "shard")


## Minimal: sin cajas ni rótulos, solo números con contorno en las esquinas.
func _build_floating() -> void:
	var left: Container = _anchored(Control.PRESET_BOTTOM_LEFT, MarginContainer.new())
	var left_col := _vbox(left, 0)
	_label(left_col, "hp", "100", _style.font_big, _style.color_main)
	_label(left_col, "faith", "0", _style.font_small + 4, _style.color_faith)
	var right: Container = _anchored(Control.PRESET_BOTTOM_RIGHT, MarginContainer.new())
	var right_col := _vbox(right, 0)
	var ammo_row := _hbox(right_col, 6)
	ammo_row.alignment = BoxContainer.ALIGNMENT_END
	_label(ammo_row, "ammo", "0", _style.font_big, _style.color_main)
	_label(ammo_row, "ammo_max", "", _style.font_small + 4, _style.color_dim)
	_pips_block(right_col)
	var top: Container = _anchored(Control.PRESET_CENTER_TOP, MarginContainer.new())
	var top_row := _hbox(top, 10)
	_label(top_row, "round", "", _style.font_small, _style.color_dim)
	_label(top_row, "shards", "", _style.font_small, _style.color_dim)


## Barras finas: vida y Fe como líneas con ícono, munición discreta, ronda arriba a la izquierda.
func _build_thin_bars() -> void:
	var left: Container = _anchored(Control.PRESET_BOTTOM_LEFT, MarginContainer.new())
	var col := _vbox(left, 6)
	_bar_row(col, "hp", _style.color_main, "health")
	_bar_row(col, "faith", _style.color_faith, "faith")
	_pips_block(col)
	var right: Container = _anchored(Control.PRESET_BOTTOM_RIGHT, MarginContainer.new())
	var ammo_row := _hbox(right, 6)
	_icon(ammo_row, "ammo", _style.color_main)
	_label(ammo_row, "ammo", "0", _style.font_big, _style.color_main)
	_label(ammo_row, "ammo_max", "", _style.font_small, _style.color_dim)
	var top: Container = _anchored(Control.PRESET_TOP_LEFT, MarginContainer.new())
	var top_row := _hbox(top, 12)
	_caption_value(top_row, "round", _style.label_round, "round")
	_caption_value(top_row, "shards", _style.label_shards, "shard")


## Halo gótico: emblema dorado con la vida, barras inclinadas y placas de esquinas cortadas.
func _build_halo() -> void:
	var left: Container = _anchored(Control.PRESET_BOTTOM_LEFT, MarginContainer.new())
	var row := _hbox(left, 8)
	var emblem := HudEmblem.new()
	emblem.custom_minimum_size = Vector2(64.0, 64.0)
	emblem.ring_color = _style.color_accent
	emblem.fill_color = _style.color_main
	row.add_child(emblem)
	_slots["hp_emblem"] = emblem
	var hp_label := _label(emblem, "hp", "100", _style.font_big, Color.WHITE)
	hp_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hp_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hp_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var col := _vbox(row, 5)
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	var faith_row := _hbox(col, 6)
	_icon(faith_row, "faith", _style.color_faith)
	_hud_bar(faith_row, "faith_bar", Vector2(80.0, 9.0), _style.color_faith, 0)
	_label(faith_row, "faith", "0", _style.font_small, _style.color_faith)
	_pips_block(col, false)
	var right: Container = _anchored(Control.PRESET_BOTTOM_RIGHT, _arch())
	var ammo_col := _vbox(right, 0)
	ammo_col.alignment = BoxContainer.ALIGNMENT_CENTER
	var icon_row := _hbox(ammo_col, 0)
	icon_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_weapon_icon(icon_row)
	var ammo_label := _label(ammo_col, "ammo", "0", _style.font_big - 10, _style.color_main)
	ammo_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var max_label := _label(ammo_col, "ammo_max", "", _style.font_small - 4, _style.color_accent)
	max_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var top: Container = _anchored(Control.PRESET_TOP_RIGHT, _plate())
	var top_row := _hbox(top, 12)
	_caption_value(top_row, "round", _style.label_round, "round")
	_caption_value(top_row, "shards", _style.label_shards, "shard")


## Voltaje: barras inclinadas de neón apiladas, sin paneles; la munición es una barra más.
func _build_volt() -> void:
	var left: Container = _anchored(Control.PRESET_BOTTOM_LEFT, MarginContainer.new())
	var col := _vbox(left, 3)
	var hp_row := _hbox(col, 6)
	var hp_label := _label(hp_row, "hp", "100", _style.font_big, _style.color_main)
	hp_label.custom_minimum_size = Vector2(52.0, 0.0)
	hp_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_hud_bar(hp_row, "hp_bar", Vector2(150.0, 14.0), _style.color_main, 0)
	var faith_row := _hbox(col, 6)
	var faith_label := _label(faith_row, "faith", "0", _style.font_small, _style.color_faith)
	faith_label.custom_minimum_size = Vector2(52.0, 0.0)
	faith_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_hud_bar(faith_row, "faith_bar", Vector2(110.0, 7.0), _style.color_faith, 0)
	_pips_block(col)
	var right: Container = _anchored(Control.PRESET_BOTTOM_RIGHT, MarginContainer.new())
	var ammo_col := _vbox(right, 2)
	var ammo_row := _hbox(ammo_col, 6)
	ammo_row.alignment = BoxContainer.ALIGNMENT_END
	_label(ammo_row, "ammo", "0", _style.font_big, _style.color_main)
	_label(ammo_row, "ammo_max", "", _style.font_small, _style.color_dim)
	_hud_bar(ammo_col, "ammo_bar", Vector2(130.0, 7.0), _style.color_main, 0)
	var top: Container = _anchored(Control.PRESET_CENTER_TOP, MarginContainer.new())
	_label(top, "round", "", _style.font_small, _style.color_main)
	var top_right: Container = _anchored(Control.PRESET_TOP_RIGHT, MarginContainer.new())
	_caption_value(_hbox(top_right, 6), "shards", _style.label_shards, "shard")


# ------------------------------------------------------------------- helpers UI


func _panel_box() -> PanelContainer:
	var panel := PanelContainer.new()
	if _style.panel_texture != null:
		var tex := StyleBoxTexture.new()
		tex.texture = _style.panel_texture
		tex.set_texture_margin_all(float(_style.panel_texture_margin))
		tex.set_content_margin_all(float(_style.panel_texture_margin) + 2.0)
		panel.add_theme_stylebox_override("panel", tex)
		return panel
	var box := StyleBoxFlat.new()
	box.bg_color = _style.color_bg
	box.border_color = _style.color_border
	box.set_border_width_all(1 if _style.color_border.a > 0.0 else 0)
	box.set_corner_radius_all(2)
	box.content_margin_left = 12.0
	box.content_margin_right = 12.0
	box.content_margin_top = 5.0
	box.content_margin_bottom = 5.0
	panel.add_theme_stylebox_override("panel", box)
	return panel


## Ícono del arma (16 px, 1x): pistola para armas de fuego, espada y escudo para melee.
func _weapon_icon(parent: Node) -> void:
	var rect := TextureRect.new()
	rect.texture = ICONS["gun"] as Texture2D
	rect.modulate = _style.color_accent
	rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	rect.custom_minimum_size = Vector2(16.0, 16.0)
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	rect.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(rect)
	_slots["weapon_icon"] = rect


func _set_weapon_icon(icon_name: String) -> void:
	var rect := _slots.get("weapon_icon") as TextureRect
	if rect != null:
		rect.texture = ICONS[icon_name] as Texture2D
		var side: float = 32.0 if icon_name == "melee" else 16.0
		rect.custom_minimum_size = Vector2(side, side)


func _arch() -> HudArch:
	var arch := HudArch.new()
	arch.fill_color = _style.color_bg
	arch.border_color = _style.color_accent
	arch.custom_minimum_size = Vector2(42.0, 0.0)
	return arch


func _plate() -> HudPlate:
	var plate := HudPlate.new()
	plate.fill_color = _style.color_bg
	plate.border_color = _style.color_accent
	plate.padding = 3.0
	plate.chamfer = 4.0
	return plate


func _hud_bar(parent: Node, slot: String, bar_size: Vector2, color: Color, segs: int) -> HudBar:
	var bar := HudBar.new()
	bar.custom_minimum_size = bar_size
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.fill_color = color
	bar.slant = _style.bar_slant
	bar.segments = segs
	parent.add_child(bar)
	_slots[slot] = bar
	return bar


func _anchored(preset: Control.LayoutPreset, container: Container) -> Container:
	container.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_holder.add_child(container)
	container.set_anchors_and_offsets_preset(preset, Control.PRESET_MODE_MINSIZE, _style.margin)
	var grow_h: Control.GrowDirection = Control.GROW_DIRECTION_END
	var grow_v: Control.GrowDirection = Control.GROW_DIRECTION_END
	if preset in [Control.PRESET_BOTTOM_RIGHT, Control.PRESET_TOP_RIGHT]:
		grow_h = Control.GROW_DIRECTION_BEGIN
	if preset == Control.PRESET_CENTER_TOP:
		grow_h = Control.GROW_DIRECTION_BOTH
	if preset in [Control.PRESET_BOTTOM_LEFT, Control.PRESET_BOTTOM_RIGHT]:
		grow_v = Control.GROW_DIRECTION_BEGIN
	container.grow_horizontal = grow_h
	container.grow_vertical = grow_v
	return container


func _hbox(parent: Node, separation: int) -> HBoxContainer:
	var box := HBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_constant_override("separation", separation)
	parent.add_child(box)
	return box


func _vbox(parent: Node, separation: int) -> VBoxContainer:
	var box := VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_constant_override("separation", separation)
	parent.add_child(box)
	return box


## Crea un Label y lo registra en `_slots` bajo `slot` (si no está vacío).
func _label(parent: Node, slot: String, text: String, size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if _override_font != null:
		label.add_theme_font_override("font", _override_font)
		size = roundi(float(size) * _override_font_scale)
	elif _style.font_numbers != null and size >= _style.font_big:
		label.add_theme_font_override("font", _style.font_numbers)
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_outline_color", _style.color_outline)
	label.add_theme_constant_override("outline_size", _style.outline_size)
	parent.add_child(label)
	if slot != "":
		_slots[slot] = label
	return label


## Ícono (si el estilo los usa) + rótulo opcional encima + número grande. `max_slot` añade "/ N".
func _stat(
	parent: Node,
	slot: String,
	caption: String,
	icon_name: String,
	max_slot: String = "",
	color: Color = Color(0.0, 0.0, 0.0, 0.0)
) -> void:
	var main_color: Color = _style.color_main if color.a == 0.0 else color
	var row := _hbox(parent, 6)
	_icon(row, icon_name, main_color)
	var col := _vbox(row, -4)
	if _style.show_captions:
		_label(col, "", caption, _style.font_small, main_color)
	var number_row := _hbox(col, 6)
	_label(number_row, slot, "0", _style.font_big, main_color)
	if max_slot != "":
		var max_label := _label(number_row, max_slot, "", _style.font_small + 2, _style.color_dim)
		max_label.size_flags_vertical = Control.SIZE_SHRINK_END


func _caption_value(parent: Node, slot: String, caption: String, icon_name: String) -> void:
	var row := _hbox(parent, 5)
	if _style.show_icons:
		_icon(row, icon_name, _style.color_main)
	elif _style.show_captions:
		_label(row, "", caption, _style.font_small, _style.color_dim)
	_label(row, slot, "", _style.font_small + 2, _style.color_main)


## TextureRect con el ícono teñido; no hace nada si el estilo no usa íconos.
func _icon(parent: Node, icon_name: String, color: Color) -> void:
	if not _style.show_icons or not ICONS.has(icon_name):
		return
	var rect := TextureRect.new()
	rect.texture = ICONS[icon_name] as Texture2D
	rect.modulate = color
	rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	rect.custom_minimum_size = Vector2(float(_style.icon_size), float(_style.icon_size))
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	rect.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(rect)


func _bar_row(parent: Node, slot: String, color: Color, icon_name: String) -> void:
	var row := _hbox(parent, 6)
	_icon(row, icon_name, color)
	var bar := Control.new()
	bar.custom_minimum_size = Vector2(110.0, BAR_HEIGHT)
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(bar)
	var back := ColorRect.new()
	back.color = _style.color_bg
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.add_child(back)
	back.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var fill := ColorRect.new()
	fill.color = color
	fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.add_child(fill)
	fill.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_slots[slot + "_bar"] = fill
	_label(row, slot, "0", _style.font_small + 2, color)


func _pips_block(parent: Node, with_icon: bool = true) -> void:
	var col := _vbox(parent, 2)
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	if with_icon and _style.show_icons:
		_icon(col, "dash", _style.color_main)
	elif with_icon and _style.show_captions:
		_label(col, "", _style.label_dash, _style.font_small, _style.color_dim)
	var pips := HudPips.new()
	pips.fill_color = (
		_style.color_accent if _style.layout == HudStyleData.Layout.HALO else _style.color_main
	)
	pips.back_color = _style.color_bg
	pips.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(pips)
	_slots["pips"] = pips


# --------------------------------------------------------------- actualización


func _refresh_all() -> void:
	if _player != null:
		_on_health_changed(_player.get_health(), _player.stats.max_health)
		_on_faith_changed(_player.get_faith(), _player.stats.max_faith)
		_on_stamina_changed(_player.get_charges(), _player.stats.stamina)
	_refresh_ammo()
	_refresh_round()
	_on_balance_changed(CurrencyManager.balance, 0)
	for node: Variant in _slots.values():
		if node is HudBar:
			(node as HudBar).snap()


func _set_text(slot: String, text: String) -> void:
	var label := _slots.get(slot) as Label
	if label != null and label.text != text:
		label.text = text


func _set_visible(slot: String, shown: bool) -> void:
	var node := _slots.get(slot) as CanvasItem
	if node != null and node.visible != shown:
		node.visible = shown


func _set_color(slot: String, color: Color) -> void:
	var label := _slots.get(slot) as Label
	if label != null:
		label.add_theme_color_override("font_color", color)


func _set_bar(slot: String, ratio: float) -> void:
	var node: Control = _slots.get(slot) as Control
	if node is HudBar:
		(node as HudBar).set_ratio(ratio)
	elif node != null:
		node.anchor_right = clampf(ratio, 0.0, 1.0)


func _on_health_changed(current: float, maximum: float) -> void:
	var ratio: float = current / maxf(maximum, 0.01)
	_set_text("hp", str(ceili(current)))
	_set_bar("hp_bar", ratio)
	var low: bool = ratio <= _style.low_health_ratio
	var hp_color: Color = _style.color_low if low else _style.color_main
	_set_color("hp", hp_color)
	var emblem := _slots.get("hp_emblem") as HudEmblem
	if emblem != null:
		emblem.set_ratio(ratio)
		emblem.set_fill_color(hp_color)
	var hp_bar := _slots.get("hp_bar") as HudBar
	if hp_bar != null:
		hp_bar.set_fill_color(hp_color)


func _on_faith_changed(current: float, maximum: float) -> void:
	_set_text("faith", str(floori(current)))
	_set_bar("faith_bar", current / maxf(maximum, 0.01))


func _on_stamina_changed(current: float, maximum: float) -> void:
	var pips := _slots.get("pips") as HudPips
	if pips != null:
		pips.set_values(int(maximum), current)


func _on_weapon_changed(_weapon: Weapon) -> void:
	_refresh_ammo()


func _on_ammo_changed(_current: int, _magazine: int) -> void:
	_refresh_ammo()


func _on_reload_started(_seconds: float) -> void:
	_set_text("ammo", "--")


func _refresh_ammo() -> void:
	if _manager == null:
		return
	var weapon: Weapon = _manager.get_current_weapon()
	if weapon == null or weapon.data == null:
		_set_text("ammo", "--")
		_set_text("ammo_max", "")
		return
	if not weapon.uses_magazine():
		# Melee: sin munición; la placa solo muestra la espada y el escudo cruzados.
		_set_weapon_icon("melee")
		_set_visible("ammo", false)
		_set_visible("ammo_max", false)
		_set_bar("ammo_bar", 1.0)
		return
	_set_weapon_icon("gun")
	_set_visible("ammo", true)
	_set_visible("ammo_max", true)
	if weapon.is_reloading():
		_set_text("ammo", "--")
		_set_bar("ammo_bar", 0.0)
	else:
		_set_text("ammo", str(weapon.get_ammo()))
		_set_bar("ammo_bar", float(weapon.get_ammo()) / maxf(float(weapon.data.magazine_size), 1.0))
	_set_text("ammo_max", "/ %d" % weapon.data.magazine_size)


func _on_round_state_changed(_new_state: RoundManager.State, _old: RoundManager.State) -> void:
	_refresh_round()


func _on_round_started(_round_number: int, _is_boss: bool) -> void:
	_refresh_round()


func _on_time_changed(_seconds: float) -> void:
	_refresh_round()


func _refresh_round() -> void:
	if _round_manager == null:
		return
	var is_rest: bool = _round_manager.get_state() == RoundManager.State.REST
	var total: int = (
		maxi(ceili(_round_manager.get_rest_time_left()), 0)
		if is_rest
		else maxi(floori(_round_manager.get_round_elapsed_time()), 0)
	)
	var time_text: String = "%02d:%02d" % [floori(float(total) / 60.0), total % 60]
	var round_number: int = _round_manager.get_current_round()
	var key: String = "%d|%s" % [round_number, time_text]
	if key == _last_round_text:
		return
	_last_round_text = key
	if _style.layout == HudStyleData.Layout.FLOATING:
		_set_text("round", "%s %d  %s" % [_style.label_round, round_number, time_text])
	else:
		_set_text("round", "%d  %s" % [round_number, time_text])


func _on_balance_changed(new_balance: int, _delta: int) -> void:
	if _style == null:
		return
	if _style.layout == HudStyleData.Layout.FLOATING:
		_set_text("shards", "%s %d" % [_style.label_shards, new_balance])
	else:
		_set_text("shards", str(new_balance))


# --------------------------------------------------------- mira y HUD original


func _apply_crosshair() -> void:
	var crosshair := get_node_or_null(crosshair_path) as Crosshair
	if crosshair == null:
		return
	crosshair.show_dot = _style.show_dot
	crosshair.show_cross = _style.show_cross
	crosshair.dot_radius = _style.dot_radius
	crosshair.gap = _style.cross_gap
	crosshair.arm_length = _style.cross_arm
	crosshair.thickness = _style.cross_thickness
	crosshair.color = _style.crosshair_color
	crosshair.queue_redraw()


func _apply_powers() -> void:
	var powers := get_node_or_null(powers_path) as FaithPowerBar
	if powers != null:
		powers.apply_hud_style(_style)


## Estilo Clásico: devuelve los Labels originales; el resto los oculta (y recuerda cuáles).
func _apply_legacy_visibility() -> void:
	var classic: bool = _style.layout == HudStyleData.Layout.CLASSIC
	if _holder != null:
		_holder.visible = not classic
	if classic:
		for item in _hidden_legacy:
			if is_instance_valid(item):
				item.visible = true
		_hidden_legacy.clear()
		return
	for path in legacy_counters:
		var counter := get_node_or_null(path)
		if counter == null:
			continue
		for child in counter.get_children():
			var item := child as CanvasItem
			if item != null and item.visible:
				item.visible = false
				_hidden_legacy.append(item)
