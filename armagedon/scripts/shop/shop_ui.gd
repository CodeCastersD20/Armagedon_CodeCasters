class_name ShopUI
extends CanvasLayer
## Altar del Mercante Anónimo: flujo de compras, señales y foco en descanso (GDD §8, #78).

signal shop_opened
signal shop_closed
signal purchase_completed(item: Resource, new_level: int)

const RANDOM_OFFER_COUNT: int = 4

# TODO(GDD §12): asignar SFX_Upgrade_Buy
@export var sfx_upgrade_buy: AudioStream

var _is_open: bool = false
var _purchased_ids: Dictionary = {}
var _always_entries: Array[Dictionary] = []
var _random_entries: Array[Dictionary] = []
var _builder: ShopCardBuilder
var _subtitle_label: Label
var _health_label: Label
var _faith_label: Label
var _balance_label: Label
var _always_container: HBoxContainer
var _random_grid: GridContainer
var _next_round_button: Button
var _close_button: Button
var _round_manager: RoundManager
var _player: Player
var _shop_theme: Theme
var _font_scale: float = 1.0


func _ready() -> void:
	add_to_group("shop_ui")
	layer = 10
	visible = false
	_builder = ShopCardBuilder.new()
	var refs: Dictionary = _builder.build_altar_shell(
		self, close_shop, _on_start_next_round_pressed
	)
	_subtitle_label = refs["subtitle_label"] as Label
	_health_label = refs["health_label"] as Label
	_faith_label = refs["faith_label"] as Label
	_balance_label = refs["balance_label"] as Label
	_always_container = refs["always_container"] as HBoxContainer
	_random_grid = refs["random_grid"] as GridContainer
	_close_button = refs["close_button"] as Button
	_next_round_button = refs["next_round_button"] as Button
	if not CurrencyManager.balance_changed.is_connected(_on_balance_changed):
		CurrencyManager.balance_changed.connect(_on_balance_changed)
	if not ShopManager.offer_generated.is_connected(_on_offer_generated):
		ShopManager.offer_generated.connect(_on_offer_generated)
	_update_balance_label()
	_connect_scene_refs.call_deferred()


func _exit_tree() -> void:
	if CurrencyManager.balance_changed.is_connected(_on_balance_changed):
		CurrencyManager.balance_changed.disconnect(_on_balance_changed)
	if ShopManager.offer_generated.is_connected(_on_offer_generated):
		ShopManager.offer_generated.disconnect(_on_offer_generated)
	if is_instance_valid(_round_manager) and _round_manager.rest_ended.is_connected(on_rest_ended):
		_round_manager.rest_ended.disconnect(on_rest_ended)
	if is_instance_valid(_player):
		if _player.health_changed.is_connected(_on_player_health_changed):
			_player.health_changed.disconnect(_on_player_health_changed)
		if _player.faith_changed.is_connected(_on_player_faith_changed):
			_player.faith_changed.disconnect(_on_player_faith_changed)


func _input(event: InputEvent) -> void:
	if not _is_open:
		return
	if event is InputEventMouseMotion:
		var focused: Control = get_viewport().gui_get_focus_owner()
		if focused != null and not focused.is_hovered():
			focused.release_focus()
		return
	if event is InputEventKey:
		var key_event := event as InputEventKey
		if key_event.pressed and not key_event.echo:
			if key_event.keycode == KEY_ESCAPE:
				close_shop()
				get_viewport().set_input_as_handled()
				return
	if (
		(event.is_action_pressed("next_round") or event.is_action_pressed("interact"))
		and _can_start_next_round()
	):
		_on_start_next_round_pressed()
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("ui_cancel"):
		close_shop()
		get_viewport().set_input_as_handled()
		return
	if get_viewport().gui_get_focus_owner() == null and _is_focus_nav_event(event):
		_focus_initial_button()
		get_viewport().set_input_as_handled()


func open_shop(roll_new: bool = true) -> void:
	if _is_open:
		return
	var no_offers: bool = (
		ShopManager.current_always_offers.is_empty()
		and ShopManager.current_random_offers.is_empty()
		and ShopManager.current_weapon_offers.is_empty()
	)
	if roll_new or no_offers:
		ShopManager.roll_offers(RANDOM_OFFER_COUNT)
		_purchased_ids.clear()
	_is_open = true
	visible = true
	# TODO(#85): reproducir SFX/voz del Mercante al abrir la tienda
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_connect_scene_refs()
	_update_header_state()
	_update_next_round_button()
	_populate_offers()
	_update_balance_label()
	shop_opened.emit()


func close_shop() -> void:
	if not _is_open:
		return
	_is_open = false
	visible = false
	var focused: Control = get_viewport().gui_get_focus_owner()
	if focused != null:
		focused.release_focus()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	shop_closed.emit()


func on_rest_ended(_round_number: int = 0) -> void:
	_purchased_ids.clear()
	if _is_open:
		close_shop()


func is_open() -> bool:
	return _is_open


## Aplica una fuente personalizada y escala solo a la UI de la tienda (DebugControls).
func set_font(font: Font, size_scale: float = 1.0) -> void:
	if _shop_theme == null:
		_shop_theme = Theme.new()
	_shop_theme.default_font = font
	_font_scale = maxf(size_scale, 0.5)
	_apply_shop_font()


func _apply_shop_font() -> void:
	if _shop_theme == null:
		return
	for child: Node in get_children():
		var ctrl := child as Control
		if ctrl != null:
			ctrl.theme = _shop_theme
			_apply_font_scale_recursive(ctrl)


func _apply_font_scale_recursive(node: Node) -> void:
	if node is RichTextLabel:
		var rtl := node as RichTextLabel
		if rtl.has_theme_font_size_override("normal_font_size") or rtl.has_meta("_base_normal_fs"):
			if not rtl.has_meta("_base_normal_fs"):
				rtl.set_meta("_base_normal_fs", rtl.get_theme_font_size("normal_font_size"))
			var base_ns: int = int(rtl.get_meta("_base_normal_fs"))
			rtl.add_theme_font_size_override(
				"normal_font_size", roundi(float(base_ns) * _font_scale)
			)
	elif node is Control:
		var ctrl := node as Control
		if ctrl.has_theme_font_size_override("font_size") or ctrl.has_meta("_base_fs"):
			if not ctrl.has_meta("_base_fs"):
				ctrl.set_meta("_base_fs", ctrl.get_theme_font_size("font_size"))
			var base_fs: int = int(ctrl.get_meta("_base_fs"))
			ctrl.add_theme_font_size_override("font_size", roundi(float(base_fs) * _font_scale))
	for child: Node in node.get_children():
		_apply_font_scale_recursive(child)


func _connect_scene_refs() -> void:
	if _round_manager == null or not is_instance_valid(_round_manager):
		_round_manager = get_tree().get_first_node_in_group("round_manager") as RoundManager
	if _round_manager != null and not _round_manager.rest_ended.is_connected(on_rest_ended):
		_round_manager.rest_ended.connect(on_rest_ended)
	if _player == null or not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group("player") as Player
	if _player != null:
		if not _player.health_changed.is_connected(_on_player_health_changed):
			_player.health_changed.connect(_on_player_health_changed)
		if not _player.faith_changed.is_connected(_on_player_faith_changed):
			_player.faith_changed.connect(_on_player_faith_changed)


func _populate_offers() -> void:
	_clear_offer_container(_always_container)
	_clear_offer_container(_random_grid)
	_always_entries.clear()
	_random_entries.clear()

	for item: Resource in ShopManager.current_always_offers:
		var handler: Callable = _on_offer_pressed.bind(item, true)
		var entry: Dictionary = _builder.create_relic_card(item, handler)
		_always_container.add_child(entry["root"] as Control)
		_always_entries.append(entry)

	_random_grid.columns = 3 if ShopManager.current_random_offers.size() > 4 else 2
	for item: Resource in ShopManager.current_random_offers:
		var handler: Callable = _on_offer_pressed.bind(item, false)
		var entry: Dictionary = _builder.create_random_card(item, handler)
		_random_grid.add_child(entry["root"] as Control)
		_random_entries.append(entry)

	_refresh_all_cards()
	_wire_focus_navigation()
	_apply_shop_font()


func _clear_offer_container(container: Control) -> void:
	for child: Node in container.get_children():
		container.remove_child(child)
		child.queue_free()


func _refresh_all_cards() -> void:
	for entry: Dictionary in _always_entries:
		var item := entry["item"] as Resource
		var price: int = _builder.get_item_price(item)
		_builder.refresh_relic_card(entry, price, CurrencyManager.can_afford(price))
	for entry: Dictionary in _random_entries:
		var item := entry["item"] as Resource
		var item_id: StringName = ShopManager.get_item_id(item)
		var price: int = _builder.get_item_price(item)
		var affordable: bool = CurrencyManager.can_afford(price)
		var already_bought: bool = _purchased_ids.has(item_id)
		var maxed: bool = ShopManager.is_max_level(item)
		_builder.refresh_random_card(entry, price, affordable, already_bought, maxed)


func _on_offer_pressed(item: Resource, is_always: bool) -> void:
	if not _is_open or item == null:
		return
	var item_id: StringName = ShopManager.get_item_id(item)
	if not is_always and _purchased_ids.has(item_id):
		return
	if ShopManager.is_max_level(item):
		return
	var price: int = _builder.get_item_price(item)
	if not CurrencyManager.spend(price):
		return
	var new_level: int = ShopManager.register_purchase(item)
	if not is_always and item_id != &"":
		_purchased_ids[item_id] = true
	if sfx_upgrade_buy != null:
		AudioManager.play_sfx(sfx_upgrade_buy)
	purchase_completed.emit(item, new_level)
	_update_balance_label()
	_update_header_state()
	_refresh_all_cards()
	_ensure_valid_focus()


func _on_balance_changed(_new_balance: int, _delta: int) -> void:
	_update_balance_label()
	if _is_open:
		_refresh_all_cards()


func _on_player_health_changed(current: float, maximum: float) -> void:
	if _health_label != null:
		_health_label.text = "VIDA %d/%d" % [int(round(current)), int(round(maximum))]


func _on_player_faith_changed(current: float, maximum: float) -> void:
	if _faith_label != null:
		_faith_label.text = "FE %d/%d" % [int(round(current)), int(round(maximum))]


func _on_offer_generated(_always: Array[Resource], _random: Array[Resource]) -> void:
	_purchased_ids.clear()


func _on_start_next_round_pressed() -> void:
	if _round_manager == null or not is_instance_valid(_round_manager):
		_round_manager = get_tree().get_first_node_in_group("round_manager") as RoundManager
	close_shop()
	if _round_manager != null and _round_manager.get_state() == RoundManager.State.REST:
		_round_manager.start_next_round()


func _can_start_next_round() -> bool:
	if _round_manager == null or not is_instance_valid(_round_manager):
		_round_manager = get_tree().get_first_node_in_group("round_manager") as RoundManager
	if _round_manager == null:
		return false
	return _round_manager.get_state() == RoundManager.State.REST


func _update_next_round_button() -> void:
	if _next_round_button == null:
		return
	_next_round_button.disabled = not _can_start_next_round()


func _update_header_state() -> void:
	if _subtitle_label != null:
		var round_num: int = 0
		if _round_manager != null and is_instance_valid(_round_manager):
			round_num = _round_manager.get_current_round()
		if round_num > 0:
			_subtitle_label.text = "ALTAR DEL DESCANSO · RONDA %d" % round_num
		else:
			_subtitle_label.text = "ALTAR DEL DESCANSO"
	if _player != null and is_instance_valid(_player) and _player.stats != null:
		_on_player_health_changed(_player.get_health(), _player.stats.max_health)
		_on_player_faith_changed(_player.get_faith(), _player.stats.max_faith)


func _update_balance_label() -> void:
	if _balance_label == null:
		return
	_balance_label.text = "%d" % CurrencyManager.balance


func _wire_focus_navigation() -> void:
	var rows: Array[Array] = []
	var all_buttons: Array[Button] = []

	var always_row: Array[Button] = []
	for entry: Dictionary in _always_entries:
		var btn := entry["button"] as Button
		always_row.append(btn)
		all_buttons.append(btn)
	if not always_row.is_empty():
		rows.append(always_row)

	var current_row: Array[Button] = []
	for entry: Dictionary in _random_entries:
		var btn := entry["button"] as Button
		current_row.append(btn)
		all_buttons.append(btn)
		if current_row.size() == 2:
			rows.append(current_row)
			current_row = []
	if not current_row.is_empty():
		rows.append(current_row)

	var footer_row: Array[Button] = []
	if _close_button != null:
		footer_row.append(_close_button)
		all_buttons.append(_close_button)
	if _next_round_button != null:
		footer_row.append(_next_round_button)
		all_buttons.append(_next_round_button)
	if not footer_row.is_empty():
		rows.append(footer_row)

	var row_count: int = rows.size()
	for r: int in row_count:
		var row: Array = rows[r]
		var prev_row: Array = rows[(r - 1 + row_count) % row_count]
		var next_row: Array = rows[(r + 1) % row_count]
		var col_count: int = row.size()
		for c: int in col_count:
			var btn := row[c] as Button
			var left_btn := row[(c - 1 + col_count) % col_count] as Button
			var right_btn := row[(c + 1) % col_count] as Button
			var top_btn := prev_row[mini(c, prev_row.size() - 1)] as Button
			var bottom_btn := next_row[mini(c, next_row.size() - 1)] as Button
			btn.focus_neighbor_left = left_btn.get_path()
			btn.focus_neighbor_right = right_btn.get_path()
			btn.focus_neighbor_top = top_btn.get_path()
			btn.focus_neighbor_bottom = bottom_btn.get_path()

	var total: int = all_buttons.size()
	for i: int in total:
		var btn: Button = all_buttons[i]
		btn.focus_next = all_buttons[(i + 1) % total].get_path()
		btn.focus_previous = all_buttons[(i - 1 + total) % total].get_path()


func _focus_initial_button() -> void:
	if not _is_open:
		return
	var target: Button = _find_first_enabled_button()
	if target != null:
		target.grab_focus()


func _is_focus_nav_event(event: InputEvent) -> bool:
	return (
		event.is_action_pressed("ui_up")
		or event.is_action_pressed("ui_down")
		or event.is_action_pressed("ui_left")
		or event.is_action_pressed("ui_right")
		or event.is_action_pressed("ui_focus_next")
		or event.is_action_pressed("ui_focus_prev")
	)


func _ensure_valid_focus() -> void:
	if not _is_open:
		return
	var focused := get_viewport().gui_get_focus_owner() as Button
	if focused == null or not focused.disabled:
		return
	var target: Button = _find_first_enabled_button()
	if target != null:
		target.grab_focus()


func _find_first_enabled_button() -> Button:
	for entry: Dictionary in _always_entries:
		var btn := entry["button"] as Button
		if not btn.disabled:
			return btn
	for entry: Dictionary in _random_entries:
		var btn := entry["button"] as Button
		if not btn.disabled:
			return btn
	return _close_button
