class_name DebugUpgradesTab
extends VBoxContainer
## Pestaña "Mejoras" del menú de depuración (F1, solo builds de desarrollo): sube, baja o quita
## mejoras por nivel y poderes de Fe sin pasar por la tienda, y aplica consumibles.

signal changed

var _upgrade_entries: Array[Dictionary] = []
var _exclusive_entries: Array[Dictionary] = []


func _add_action_button(parent: Control, label_text: String, handler: Callable) -> Button:
	var btn := Button.new()
	btn.text = label_text
	btn.pressed.connect(handler)
	parent.add_child(btn)
	return btn


func _ready() -> void:
	var vbox: VBoxContainer = self
	var reset_btn := _add_action_button(
		vbox, "Reiniciar tienda, mejoras y poderes", _on_reset_upgrades_pressed
	)
	reset_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL


func _populate() -> void:
	var vbox: VBoxContainer = self
	_upgrade_entries.clear()
	_exclusive_entries.clear()
	var upgrades: Array[Resource] = []
	var exclusive_groups: Dictionary = {}
	var consumables: Array[Resource] = []
	var powers: Array[Resource] = []
	for item: UpgradeData in ShopManager.always_pool:
		(consumables if item.nivel_maximo <= 0 else upgrades).append(item)
	for item: Resource in ShopManager.random_pool:
		if item is FaithPowerData:
			powers.append(item)
		elif item is UpgradeData:
			var up := item as UpgradeData
			if up.nivel_maximo <= 0:
				consumables.append(item)
			elif up.exclusive_group != &"":
				var group_list: Array = exclusive_groups.get(up.exclusive_group, [])
				group_list.append(up)
				exclusive_groups[up.exclusive_group] = group_list
			else:
				upgrades.append(item)
	_add_level_section(vbox, "Poderes de Fe (%d huecos)" % FaithPowerManager.SLOT_COUNT, powers)
	for group_id: StringName in exclusive_groups:
		var group_items: Array[UpgradeData] = []
		for raw_item: Variant in exclusive_groups[group_id]:
			group_items.append(raw_item as UpgradeData)
		var group_title: String = (
			"Slam especial (solo 1 activa)"
			if group_id == &"slam_special"
			else "Exclusivas: %s (solo 1)" % String(group_id)
		)
		_add_exclusive_section(vbox, group_title, group_items)
	_add_level_section(vbox, "Mejoras por nivel", upgrades)
	if consumables.is_empty():
		return
	var header := Label.new()
	header.text = "Consumibles (efecto inmediato)"
	vbox.add_child(header)
	var grid := GridContainer.new()
	grid.columns = 2
	vbox.add_child(grid)
	for item: Resource in consumables:
		var up := item as UpgradeData
		var btn := _add_action_button(grid, up.nombre, _on_consumable_pressed.bind(up))
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.clip_text = true


## Sección de mejoras mutuamente excluyentes (p. ej. 1 de 3 del Slam): 1 clic alterna la activa.
func _add_exclusive_section(vbox: VBoxContainer, title: String, items: Array[UpgradeData]) -> void:
	if items.is_empty():
		return
	var head := HBoxContainer.new()
	vbox.add_child(head)
	var label := Label.new()
	label.text = title
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(label)
	var clear_btn := _add_action_button(head, "Ninguna", _on_select_exclusive.bind(items, null))
	var grid := GridContainer.new()
	grid.columns = 3
	vbox.add_child(grid)
	var buttons: Array[Dictionary] = []
	for up: UpgradeData in items:
		var btn := _add_action_button(grid, up.nombre, _on_select_exclusive.bind(items, up))
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.clip_text = true
		btn.tooltip_text = up.efecto
		buttons.append({"item": up, "button": btn})
	_exclusive_entries.append({"clear": clear_btn, "buttons": buttons})


## Encabezado con "Quitar todo" / "Todo al máximo" y una fila por ítem: nombre (nivel), −, +, Máx.
func _add_level_section(vbox: VBoxContainer, title: String, items: Array[Resource]) -> void:
	if items.is_empty():
		return
	var head := HBoxContainer.new()
	vbox.add_child(head)
	var label := Label.new()
	label.text = title
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(label)
	_add_action_button(head, "Quitar todo", _on_set_all_levels.bind(items, false))
	_add_action_button(head, "Todo al máximo", _on_set_all_levels.bind(items, true))
	for item: Resource in items:
		var row := HBoxContainer.new()
		vbox.add_child(row)
		var name_label := Label.new()
		name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		name_label.clip_text = true
		row.add_child(name_label)
		var minus := _add_action_button(row, " − ", _on_level_step.bind(item, -1))
		var plus := _add_action_button(row, " + ", _on_level_step.bind(item, 1))
		var max_btn := _add_action_button(row, "Máx", _on_level_step.bind(item, 99))
		_upgrade_entries.append(
			{"item": item, "label": name_label, "minus": minus, "plus": plus, "max": max_btn}
		)


## Actualiza niveles y botones (la primera vez construye las filas: ShopManager carga sus pools
## después que DebugControls).
func refresh() -> void:
	if _upgrade_entries.is_empty():
		_populate()
	for entry: Dictionary in _upgrade_entries:
		var item := entry["item"] as Resource
		var cur: int = ShopManager.get_item_level(item)
		var max_lvl: int = _item_max_level(item)
		var locked: bool = ShopManager.is_locked_by_exclusion(item)
		var label := entry["label"] as Label
		var suffix: String = " [BLOQ]" if locked else ""
		label.text = "%s  %d/%d%s" % [_item_name(item), cur, max_lvl, suffix]
		label.tooltip_text = label.text
		(entry["minus"] as Button).disabled = cur <= 0
		(entry["plus"] as Button).disabled = cur >= max_lvl or locked
		(entry["max"] as Button).disabled = cur >= max_lvl or locked
	for group_entry: Dictionary in _exclusive_entries:
		var any_active: bool = false
		var buttons: Array = group_entry["buttons"] as Array
		for raw_btn_entry: Variant in buttons:
			var btn_entry: Dictionary = raw_btn_entry as Dictionary
			var up := btn_entry["item"] as UpgradeData
			var btn := btn_entry["button"] as Button
			var active: bool = ShopManager.get_item_level(up) > 0
			any_active = any_active or active
			btn.text = ("✓ " + up.nombre) if active else up.nombre
			btn.disabled = active
		(group_entry["clear"] as Button).disabled = not any_active


func _item_name(item: Resource) -> String:
	if item is UpgradeData:
		return (item as UpgradeData).nombre
	if item is FaithPowerData:
		return (item as FaithPowerData).nombre
	return "?"


func _item_max_level(item: Resource) -> int:
	if item is UpgradeData:
		return maxi((item as UpgradeData).nivel_maximo, 0)
	if item is FaithPowerData:
		return maxi((item as FaithPowerData).nivel_maximo, 1)
	return 0


func _on_select_exclusive(items: Array[UpgradeData], chosen: UpgradeData) -> void:
	var targets: Dictionary = {}
	for up: UpgradeData in items:
		targets[up] = _item_max_level(up) if up == chosen else 0
	_set_item_levels(targets)


func _on_level_step(item: Resource, step: int) -> void:
	var target: int = clampi(ShopManager.get_item_level(item) + step, 0, _item_max_level(item))
	_set_item_levels({item: target})


func _on_set_all_levels(items: Array[Resource], to_max: bool) -> void:
	var targets: Dictionary = {}
	var seen_groups: Dictionary = {}
	if to_max:
		for item: Resource in items:
			var up := item as UpgradeData
			if up != null and up.exclusive_group != &"" and ShopManager.get_item_level(up) > 0:
				seen_groups[up.exclusive_group] = true
	for item: Resource in items:
		if not to_max:
			targets[item] = 0
			continue
		var up := item as UpgradeData
		if up != null and up.exclusive_group != &"":
			if seen_groups.has(up.exclusive_group) and ShopManager.get_item_level(up) <= 0:
				continue
			seen_groups[up.exclusive_group] = true
		targets[item] = _item_max_level(item)
	_set_item_levels(targets)


## Cambia el nivel de mejoras/poderes sin pasar por la tienda (ni voz del Mercader). Subir aplica
## solo la diferencia; bajar reinicia el sistema afectado y reaplica todos los niveles guardados.
func _set_item_levels(targets: Dictionary) -> void:
	var applier := get_tree().get_first_node_in_group("upgrade_applier") as UpgradeApplier
	var faith := get_tree().get_first_node_in_group("faith_power_manager") as FaithPowerManager
	var lowered_upgrade: bool = false
	var lowered_power: bool = false
	for item: Resource in targets:
		var target: int = int(targets[item])
		var item_id: StringName = ShopManager.get_item_id(item)
		var current: int = ShopManager.get_item_level(item)
		if target == current or item_id == &"":
			continue
		if target <= 0:
			ShopManager.purchased_levels.erase(item_id)
		else:
			ShopManager.purchased_levels[item_id] = target
		if target < current:
			lowered_upgrade = lowered_upgrade or item is UpgradeData
			lowered_power = lowered_power or item is FaithPowerData
		elif item is UpgradeData and applier != null:
			applier.apply_upgrade_level(item as UpgradeData, target)
		elif item is FaithPowerData and faith != null:
			faith.set_power_level(item as FaithPowerData, target)
	if lowered_upgrade and applier != null:
		applier.reset_upgrades()
		for item: Resource in _leveled_items(UpgradeData):
			applier.apply_upgrade_level(item as UpgradeData, ShopManager.get_item_level(item))
	if lowered_power and faith != null:
		var player := get_tree().get_first_node_in_group("player") as Player
		var kept_faith: float = player.get_faith() if player != null else 0.0
		faith.reset_powers()
		for item: Resource in _leveled_items(FaithPowerData):
			faith.set_power_level(item as FaithPowerData, ShopManager.get_item_level(item))
		if applier != null:
			faith.set_efficiency_reduction(applier.faith_efficiency_reduction)
		if player != null:
			player.add_faith(kept_faith - player.get_faith())
	changed.emit()


## Ítems de la tienda (sin armas ni consumibles) de un tipo con nivel > 0.
func _leveled_items(kind: Variant) -> Array[Resource]:
	var out: Array[Resource] = []
	var pool: Array[Resource] = []
	pool.append_array(ShopManager.always_pool)
	pool.append_array(ShopManager.random_pool)
	for item: Resource in pool:
		if is_instance_of(item, kind) and _item_max_level(item) > 0:
			if ShopManager.get_item_level(item) > 0:
				out.append(item)
	return out


func _on_consumable_pressed(item: UpgradeData) -> void:
	var applier := get_tree().get_first_node_in_group("upgrade_applier") as UpgradeApplier
	if applier != null:
		applier.apply_upgrade_level(item, 1)
	changed.emit()


func _on_reset_upgrades_pressed() -> void:
	ShopManager.reset_shop_state()
	var faith := get_tree().get_first_node_in_group("faith_power_manager") as FaithPowerManager
	if faith != null:
		faith.reset_powers()
	changed.emit()
