class_name HudView
extends Control
## HUD gótico: ronda/cronómetro arriba a la izquierda, Score/combo arriba a la derecha, vida, Fe y
## dash abajo a la izquierda, Esquirlas y munición (arco) abajo a la derecha.
## Colores, tamaños y mira salen de `data/ui/hud/gothic.tres`.
## Escucha señales (vida, Fe, dash, munición, ronda, Esquirlas, Score) y solo reasigna
## texto al cambiar.

const STYLE: HudStyleData = preload("res://data/ui/hud/gothic.tres")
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
## Mira del juego; este HUD le aplica los parámetros del estilo.
@export var crosshair_path: NodePath = NodePath("")
## Barra de poderes de Fe (habilidades); sigue el estilo elegido.
@export var powers_path: NodePath = NodePath("")

var _style: HudStyleData
var _holder: Control
var _slots: Dictionary = {}
var _player: Player
var _manager: WeaponManager
var _round_manager: RoundManager
var _score_manager: ScoreManager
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


func _apply_style() -> void:
	_style = STYLE
	if _style == null:
		push_error("HudView: falta el estilo gothic.tres")
		return
	_rebuild()
	_apply_crosshair()
	_apply_powers()
	_refresh_all()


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
	_score_manager = get_tree().get_first_node_in_group("score_manager") as ScoreManager
	if _score_manager != null:
		_score_manager.score_changed.connect(_on_score_changed)
		_score_manager.combo_changed.connect(_on_combo_changed)
	_apply_style()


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
	_build_gothic()


## Emblema dorado con la vida, barras inclinadas y placas de esquinas cortadas.
func _build_gothic() -> void:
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
	_pips_block(col)
	var bottom_right: Container = _anchored(Control.PRESET_BOTTOM_RIGHT, HBoxContainer.new())
	bottom_right.add_theme_constant_override("separation", 8)
	var shard_plate := _plate()
	shard_plate.size_flags_vertical = Control.SIZE_SHRINK_END
	shard_plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bottom_right.add_child(shard_plate)
	_caption_value(shard_plate, "shards", _style.label_shards, "shard")
	var right := _arch()
	right.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bottom_right.add_child(right)
	var ammo_col := _vbox(right, 0)
	ammo_col.alignment = BoxContainer.ALIGNMENT_CENTER
	var icon_row := _hbox(ammo_col, 0)
	icon_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_weapon_icon(icon_row)
	var ammo_label := _label(ammo_col, "ammo", "0", _style.font_big - 10, _style.color_main)
	ammo_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var max_label := _label(ammo_col, "ammo_max", "", _style.font_small - 4, _style.color_accent)
	max_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var top_left: Container = _anchored(Control.PRESET_TOP_LEFT, _plate())
	_caption_value(top_left, "round", _style.label_round, "round")
	_score_block()


## Placa arriba a la derecha: Score grande y, debajo, el combo (solo visible si hay combo).
func _score_block() -> void:
	var top_right: Container = _anchored(Control.PRESET_TOP_RIGHT, _plate())
	var col := _vbox(top_right, 0)
	var score_row := _hbox(col, 6)
	score_row.alignment = BoxContainer.ALIGNMENT_END
	if _style.show_captions:
		_label(score_row, "", _style.label_score, _style.font_small, _style.color_dim)
	var score_label := _label(score_row, "score", "0", _style.font_big - 10, _style.color_accent)
	score_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	var combo_label := _label(col, "combo", "", _style.font_small, _style.color_main)
	combo_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	combo_label.visible = false


# ------------------------------------------------------------------- helpers UI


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
	elif _style.font_text != null:
		label.add_theme_font_override("font", _style.font_text)
		size = roundi(float(size) * maxf(_style.font_text_scale, 0.5))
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


func _pips_block(parent: Node) -> void:
	var col := _vbox(parent, 2)
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	var pips := HudPips.new()
	pips.fill_color = _style.color_accent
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
	if _score_manager != null:
		_on_score_changed(_score_manager.get_score())
		_on_combo_changed(_score_manager.get_combo_kills(), _score_manager.get_multiplier())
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
	_set_text("round", "%d  %s" % [round_number, time_text])


func _on_balance_changed(new_balance: int, _delta: int) -> void:
	if _style == null:
		return
	_set_text("shards", str(new_balance))


func _on_score_changed(total: int) -> void:
	_set_text("score", str(total))


func _on_combo_changed(kills: int, multiplier: float) -> void:
	var active: bool = kills > 0
	_set_visible("combo", active)
	if active:
		_set_text("combo", "COMBO x%.1f  %d" % [multiplier, kills])


# ------------------------------------------------------------ mira y poderes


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
