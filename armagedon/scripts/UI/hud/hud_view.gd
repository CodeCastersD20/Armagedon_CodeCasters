class_name HudView
extends Control
## HUD gótico compacto y transparente (estilo PSX 32-bit, #88):
## - Inferior izquierda: multirrecurso unificado (orbe HP + barra Fe + 3 cargas de Estamina).
## - Centro inferior: barra de habilidades compacta (FaithPowerBar).
## - Inferior derecha: placa de hierro y cadenas (arma equipada, munición y Esquirlas).
## - Superior izquierda: Score y multiplicador/combo transparentes sobre runas tenues.
## - Superior derecha: ronda y cronómetro en texto directo (deja libre el centro para el jefe).

const STYLE: HudStyleData = preload("res://data/ui/hud/gothic.tres")
const COMBAT_PLATE_MIN_SIZE := Vector2(102.0, 50.0)
const WEAPON_ICON_SIDE: float = 26.0
const STAT_ICON_SIDE: float = 12.0

## Mira del juego; este HUD le aplica los parámetros del estilo.
@export var crosshair_path: NodePath = NodePath("")
## Barra de poderes de Fe y habilidad de arma.
@export var powers_path: NodePath = NodePath("")

var _style: HudStyleData
var _holder: Control
var _vitals: HudVitalsCluster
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
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_to_group("hud_view")
	if not CurrencyManager.balance_changed.is_connected(_on_balance_changed):
		CurrencyManager.balance_changed.connect(_on_balance_changed)
	_connect_sources.call_deferred()


func _exit_tree() -> void:
	if CurrencyManager.balance_changed.is_connected(_on_balance_changed):
		CurrencyManager.balance_changed.disconnect(_on_balance_changed)
	_disconnect_scene_sources()


## Sobrescribe la fuente de todos los Labels del HUD (usado por DebugControls).
func set_font(font: Font, size_scale: float = 1.0) -> void:
	_override_font = font
	_override_font_scale = maxf(size_scale, 0.5)
	if _style != null:
		_rebuild()
		_refresh_all()


func _apply_style() -> void:
	_style = STYLE
	if _style == null:
		push_error("HudView: falta el estilo gothic.tres")
		return
	_rebuild()
	_apply_crosshair()
	_apply_powers()
	_refresh_all()


func _connect_sources() -> void:
	_player = get_tree().get_first_node_in_group("player") as Player
	_manager = get_tree().get_first_node_in_group("weapon_manager") as WeaponManager
	_round_manager = get_tree().get_first_node_in_group("round_manager") as RoundManager
	_score_manager = get_tree().get_first_node_in_group("score_manager") as ScoreManager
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
	_apply_style()


func _disconnect_scene_sources() -> void:
	if is_instance_valid(_player):
		if _player.health_changed.is_connected(_on_health_changed):
			_player.health_changed.disconnect(_on_health_changed)
		if _player.faith_changed.is_connected(_on_faith_changed):
			_player.faith_changed.disconnect(_on_faith_changed)
		if _player.stamina_changed.is_connected(_on_stamina_changed):
			_player.stamina_changed.disconnect(_on_stamina_changed)
	if is_instance_valid(_manager):
		if _manager.weapon_changed.is_connected(_on_weapon_changed):
			_manager.weapon_changed.disconnect(_on_weapon_changed)
		if _manager.ammo_changed.is_connected(_on_ammo_changed):
			_manager.ammo_changed.disconnect(_on_ammo_changed)
		if _manager.reload_started.is_connected(_on_reload_started):
			_manager.reload_started.disconnect(_on_reload_started)
		if _manager.reload_finished.is_connected(_refresh_ammo):
			_manager.reload_finished.disconnect(_refresh_ammo)
	if is_instance_valid(_round_manager):
		if _round_manager.state_changed.is_connected(_on_round_state_changed):
			_round_manager.state_changed.disconnect(_on_round_state_changed)
		if _round_manager.round_started.is_connected(_on_round_started):
			_round_manager.round_started.disconnect(_on_round_started)
		if _round_manager.round_time_changed.is_connected(_on_time_changed):
			_round_manager.round_time_changed.disconnect(_on_time_changed)
		if _round_manager.rest_time_changed.is_connected(_on_time_changed):
			_round_manager.rest_time_changed.disconnect(_on_time_changed)


# ---------------------------------------------------------------- construcción


func _rebuild() -> void:
	if _holder != null:
		remove_child(_holder)
		_holder.queue_free()
	_slots.clear()
	_vitals = null
	_last_round_text = ""
	_holder = Control.new()
	_holder.name = "Holder"
	_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_holder.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_holder.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_holder)
	_build_vitals_cluster()
	_build_combat_plate()
	_build_score_block()
	_build_round_header()


## Esquina inferior izquierda: multirrecurso compacto unificado (HP + Fe + Estamina).
func _build_vitals_cluster() -> void:
	_vitals = HudVitalsCluster.new()
	_vitals.name = "VitalsCluster"
	_anchor_control(_vitals, Control.PRESET_BOTTOM_LEFT, _style.margin)
	_vitals.setup(_style, _override_font, _override_font_scale)


## Esquina inferior derecha: placa de hierro y cadenas nivelada con el bloque izquierdo.
func _build_combat_plate() -> void:
	var plate := PanelContainer.new()
	plate.name = "CombatPlate"
	plate.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	plate.custom_minimum_size = COMBAT_PLATE_MIN_SIZE
	plate.add_theme_stylebox_override("panel", _style.make_combat_plate_style())
	_anchor_control(plate, Control.PRESET_BOTTOM_RIGHT, _style.margin)

	var row := _hbox(plate, 7)
	row.alignment = BoxContainer.ALIGNMENT_CENTER

	var weapon_icon := TextureRect.new()
	weapon_icon.name = "WeaponIcon"
	weapon_icon.texture = _style.resolve_texture(&"melee")
	weapon_icon.modulate = _style.color_accent
	weapon_icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	weapon_icon.custom_minimum_size = Vector2(WEAPON_ICON_SIDE, WEAPON_ICON_SIDE)
	weapon_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	weapon_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	weapon_icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	weapon_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(weapon_icon)
	_slots["weapon_icon"] = weapon_icon

	var sep := ColorRect.new()
	sep.custom_minimum_size = Vector2(1.0, 30.0)
	sep.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	sep.color = Color(0.42, 0.34, 0.30, 0.65)
	sep.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(sep)

	var stats_col := _vbox(row, 1)
	stats_col.alignment = BoxContainer.ALIGNMENT_CENTER

	var ammo_row := _hbox(stats_col, 3)
	ammo_row.alignment = BoxContainer.ALIGNMENT_END
	_icon(ammo_row, &"ammo", Color(0.92, 0.80, 0.56, 1.0), STAT_ICON_SIDE, "ammo_icon")
	var ammo_label := _label(ammo_row, "ammo", "∞", 19, Color(0.98, 0.94, 0.86, 1.0), true)
	ammo_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	var max_label := _label(ammo_row, "ammo_max", "", 13, Color(0.76, 0.68, 0.58, 0.92), true)
	max_label.size_flags_vertical = Control.SIZE_SHRINK_END

	var shards_row := _hbox(stats_col, 3)
	shards_row.alignment = BoxContainer.ALIGNMENT_END
	_icon(shards_row, &"shard", _style.color_accent, STAT_ICON_SIDE)
	var shard_label := _label(shards_row, "shards", "0", 17, _style.color_accent, true)
	shard_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT


## Esquina superior izquierda: Score y combo transparentes sobre emblema de runas tenue.
func _build_score_block() -> void:
	var meter := HudStyleMeter.new()
	meter.name = "ScoreMeter"
	_anchor_control(meter, Control.PRESET_TOP_LEFT, _style.margin)
	meter.setup(_score_manager, _style)


## Esquina superior derecha: ronda y cronómetro en texto pixelado directo (sin caja opaca).
func _build_round_header() -> void:
	var box := HBoxContainer.new()
	box.name = "RoundHeader"
	box.add_theme_constant_override("separation", 4)
	box.alignment = BoxContainer.ALIGNMENT_END
	_anchor_control(box, Control.PRESET_TOP_RIGHT, _style.margin)
	_icon(box, &"round", _style.color_accent, 11.0)
	var round_lbl := _label(box, "round", "1  00:00", 14, Color(0.96, 0.91, 0.82, 0.94), true)
	round_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT


# ------------------------------------------------------------------- helpers UI


func _anchor_control(ctrl: Control, preset: Control.LayoutPreset, pad: int) -> void:
	ctrl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ctrl.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_holder.add_child(ctrl)
	ctrl.set_anchors_and_offsets_preset(preset, Control.PRESET_MODE_MINSIZE, pad)
	var grow_h: Control.GrowDirection = Control.GROW_DIRECTION_END
	var grow_v: Control.GrowDirection = Control.GROW_DIRECTION_END
	if preset in [Control.PRESET_BOTTOM_RIGHT, Control.PRESET_TOP_RIGHT]:
		grow_h = Control.GROW_DIRECTION_BEGIN
	if preset == Control.PRESET_CENTER_TOP:
		grow_h = Control.GROW_DIRECTION_BOTH
	if preset in [Control.PRESET_BOTTOM_LEFT, Control.PRESET_BOTTOM_RIGHT]:
		grow_v = Control.GROW_DIRECTION_BEGIN
	ctrl.grow_horizontal = grow_h
	ctrl.grow_vertical = grow_v


func _hbox(parent: Node, separation: int) -> HBoxContainer:
	var box := HBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	box.add_theme_constant_override("separation", separation)
	parent.add_child(box)
	return box


func _vbox(parent: Node, separation: int) -> VBoxContainer:
	var box := VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	box.add_theme_constant_override("separation", separation)
	parent.add_child(box)
	return box


func _label(
	parent: Node, slot: String, text: String, size: int, color: Color, use_numbers: bool = false
) -> Label:
	var label := Label.new()
	label.text = text
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var final_size: int = size
	if _override_font != null:
		label.add_theme_font_override("font", _override_font)
		final_size = roundi(float(size) * _override_font_scale)
	elif use_numbers and _style.font_numbers != null:
		label.add_theme_font_override("font", _style.font_numbers)
	elif _style.font_text != null:
		label.add_theme_font_override("font", _style.font_text)
		final_size = roundi(float(size) * maxf(_style.font_text_scale, 0.5))
	label.add_theme_font_size_override("font_size", final_size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_outline_color", _style.color_outline)
	label.add_theme_constant_override("outline_size", _style.outline_size)
	parent.add_child(label)
	if slot != "":
		_slots[slot] = label
	return label


func _icon(
	parent: Node, icon_key: StringName, color: Color, side: float, slot: String = ""
) -> TextureRect:
	var tex: Texture2D = _style.resolve_texture(icon_key)
	if tex == null:
		return null
	var rect := TextureRect.new()
	rect.texture = tex
	rect.modulate = color
	rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	rect.custom_minimum_size = Vector2(side, side)
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	rect.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(rect)
	if slot != "":
		_slots[slot] = rect
	return rect


func _set_weapon_texture(tex: Texture2D) -> void:
	var rect := _slots.get("weapon_icon") as TextureRect
	if rect != null and rect.texture != tex:
		rect.texture = tex


# --------------------------------------------------------------- actualización


func _refresh_all() -> void:
	if _player != null and _player.stats != null:
		_on_health_changed(_player.get_health(), _player.stats.max_health)
		_on_faith_changed(_player.get_faith(), _player.stats.max_faith)
		_on_stamina_changed(_player.get_charges(), _player.stats.stamina)
	_refresh_ammo()
	_refresh_round()
	_on_balance_changed(CurrencyManager.balance, 0)


func _set_text(slot: String, text: String) -> void:
	var label := _slots.get(slot) as Label
	if label != null and label.text != text:
		label.text = text


func _set_visible(slot: String, shown: bool) -> void:
	var node := _slots.get(slot) as CanvasItem
	if node != null and node.visible != shown:
		node.visible = shown


func _on_health_changed(current: float, maximum: float) -> void:
	if _vitals != null:
		_vitals.set_health(current, maximum)


func _on_faith_changed(current: float, maximum: float) -> void:
	if _vitals != null:
		_vitals.set_faith(current, maximum)


func _on_stamina_changed(current: float, maximum: float) -> void:
	if _vitals != null:
		_vitals.set_stamina(current, maximum)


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
		var melee_tex: Texture2D = _style.resolve_texture(
			&"scythe" if weapon is Scythe else &"melee"
		)
		_set_weapon_texture(melee_tex)
		_set_visible("ammo_icon", false)
		_set_visible("ammo", true)
		_set_visible("ammo_max", false)
		_set_text("ammo", "∞")
		return
	_set_weapon_texture(_style.resolve_texture(&"gun"))
	_set_visible("ammo_icon", true)
	_set_visible("ammo", true)
	_set_visible("ammo_max", true)
	if weapon.is_reloading():
		_set_text("ammo", "--")
	else:
		_set_text("ammo", str(weapon.get_ammo()))
	_set_text("ammo_max", "/%d" % weapon.data.magazine_size)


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


# ------------------------------------------------------------ mira y poderes


func _apply_crosshair() -> void:
	var crosshair := get_node_or_null(crosshair_path) as Crosshair
	if crosshair == null:
		return
	crosshair.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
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
