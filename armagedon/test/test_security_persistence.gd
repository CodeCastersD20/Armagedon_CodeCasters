extends SceneTree
## Batería headless de pruebas de seguridad, persistencia e higiene (Punto 1).
## Ejecutar: godot --headless --path armagedon -s res://test/test_security_persistence.gd

const TEST_SLOT: int = 3

var _failures: Array[String] = []
var _saved_backups: Dictionary = {}


func _init() -> void:
	call_deferred("_run_all")


func _run_all() -> void:
	_backup_user_files()
	_test_save_manager_atomic_and_clamps()
	_test_save_manager_backup_recovery()
	_test_save_manager_double_corruption_and_bounds()
	_test_display_config_validation()
	_test_localization_safety()
	_restore_user_files()

	if _failures.is_empty():
		print("[PASS] Todas las pruebas de seguridad y persistencia pasaron.")
		quit(0)
	else:
		for msg: String in _failures:
			push_error("[FAIL] " + msg)
		quit(1)


func _assert_true(cond: bool, label: String) -> void:
	if not cond:
		_failures.append(label)


func _test_save_manager_atomic_and_clamps() -> void:
	var sm: Node = root.get_node_or_null("SaveManager")
	_assert_true(sm != null, "SaveManager autoload existe")
	if sm == null:
		return

	sm.call("delete_slot", TEST_SLOT)
	sm.call("select_slot", TEST_SLOT)
	sm.call("record_run_result", 12500, 14)

	var summary: Dictionary = sm.call("get_slot_summary", TEST_SLOT)
	_assert_true(bool(summary.get("exists", false)), "Slot 3 existe tras guardar")
	_assert_true(not bool(summary.get("corrupted", true)), "Slot 3 no está corrupto")
	_assert_true(int(summary.get("best_score", -1)) == 12500, "Score guardado exacto")
	_assert_true(int(summary.get("best_round", -1)) == 14, "Ronda guardada exacta")

	# Clamps de negativos y desbordamiento
	sm.call("record_run_result", -500, -10)
	var after_neg: Dictionary = sm.call("get_slot_summary", TEST_SLOT)
	_assert_true(int(after_neg.get("best_score", -1)) == 12500, "Negativos no alteran best_score")

	sm.call("record_run_result", 15000000000, 99999)
	var after_big: Dictionary = sm.call("get_slot_summary", TEST_SLOT)
	_assert_true(
		int(after_big.get("best_score", -1)) == 15000000000,
		"Score >= 1E10 guardado sin tope de 999,999,999",
	)
	_assert_true(int(after_big.get("best_round", -1)) == 9999, "Ronda clampeada a MAX_ROUND")
	_assert_true(
		FileAccess.file_exists("user://save_slot_%d.cfg.bak" % TEST_SLOT),
		"Segundo guardado crea respaldo .bak",
	)


func _test_save_manager_backup_recovery() -> void:
	var sm: Node = root.get_node_or_null("SaveManager")
	if sm == null:
		return

	sm.call("delete_slot", TEST_SLOT)
	sm.call("select_slot", TEST_SLOT)
	sm.call("record_run_result", 4200, 7)
	# Segundo guardado válido para asegurar que .bak tenga 4200 / 7
	sm.call("save_active_slot")

	# Alterar archivo principal sin actualizar SHA-256 (simula manipulación o truncado)
	var path: String = "user://save_slot_%d.cfg" % TEST_SLOT
	var cfg := ConfigFile.new()
	_assert_true(cfg.load(path) == OK, "Carga directa del slot 3 para prueba de manipulación")
	cfg.set_value("progress", "best_score", 999999)
	cfg.save(path)

	var summary: Dictionary = sm.call("get_slot_summary", TEST_SLOT)
	_assert_true(not bool(summary.get("corrupted", true)), "Recuperación automática desde .bak")
	_assert_true(
		int(summary.get("best_score", -1)) == 4200,
		"Score recuperado desde .bak coincide con valor íntegro",
	)


func _test_save_manager_double_corruption_and_bounds() -> void:
	var sm: Node = root.get_node_or_null("SaveManager")
	if sm == null:
		return

	var path: String = "user://save_slot_%d.cfg" % TEST_SLOT
	var bak_path: String = "user://save_slot_%d.cfg.bak" % TEST_SLOT
	var f1: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	if f1 != null:
		f1.store_string("[[[CORRUPTED")
		f1.close()
	var f2: FileAccess = FileAccess.open(bak_path, FileAccess.WRITE)
	if f2 != null:
		f2.store_string("[[[CORRUPTED_BAK")
		f2.close()

	var summary: Dictionary = sm.call("get_slot_summary", TEST_SLOT)
	_assert_true(bool(summary.get("exists", false)), "Slot doblemente corrupto reporta exists=true")
	_assert_true(
		bool(summary.get("corrupted", false)), "Slot doblemente corrupto reporta corrupted=true"
	)

	for bad_slot: int in [-1, 0, 4, 99]:
		var bad: Dictionary = sm.call("get_slot_summary", bad_slot)
		_assert_true(
			not bool(bad.get("exists", true)), "Slot fuera de rango %d rechazado" % bad_slot
		)

	sm.call("delete_slot", TEST_SLOT)
	_assert_true(not FileAccess.file_exists(path), "delete_slot elimina .cfg")
	_assert_true(not FileAccess.file_exists(bak_path), "delete_slot elimina .bak")


func _test_display_config_validation() -> void:
	var dc: Node = root.get_node_or_null("DisplayConfig")
	_assert_true(dc != null, "DisplayConfig autoload existe")
	if dc == null:
		return

	dc.call("set_fps_limit", 60)
	dc.call("set_fps_limit", 999)
	_assert_true(int(dc.get("fps_limit")) == 60, "DisplayConfig rechaza FPS no permitidos")

	# Escribir valores maliciosos/corruptos en settings.cfg y recargar
	var cfg := ConfigFile.new()
	cfg.set_value("display", "fps_limit", NAN)
	cfg.set_value("display", "vsync", "not_a_bool")
	cfg.save("user://settings.cfg")
	dc.call("_load")
	_assert_true(int(dc.get("fps_limit")) == 60, "DisplayConfig ignora NaN en fps_limit")
	_assert_true(bool(dc.get("vsync_enabled")), "DisplayConfig ignora tipo inválido en vsync")


func _test_localization_safety() -> void:
	var lm: Node = root.get_node_or_null("LocalizationManager")
	_assert_true(lm != null, "LocalizationManager autoload existe")
	if lm == null:
		return

	lm.call("set_language", "zz_invalid")
	_assert_true(String(lm.call("get_language")) == "es", "Locale inválido cae a 'es'")

	var formatted: String = String(lm.call("tf", "menu.slot_round", [TEST_SLOT]))
	_assert_true(formatted.contains("3"), "menu.slot_round formatea el número de ronda")

	var safe_mismatch: String = String(lm.call("tf", "menu.slot_filled", [1]))
	_assert_true(not safe_mismatch.is_empty(), "tf() con args faltantes no crashea")


func _backup_user_files() -> void:
	var paths: PackedStringArray = [
		"user://save_slot_%d.cfg" % TEST_SLOT,
		"user://save_slot_%d.cfg.bak" % TEST_SLOT,
		"user://save_slot_%d.cfg.tmp" % TEST_SLOT,
		"user://settings.cfg",
	]
	for p: String in paths:
		if FileAccess.file_exists(p):
			_saved_backups[p] = FileAccess.get_file_as_bytes(p)


func _restore_user_files() -> void:
	var paths: PackedStringArray = [
		"user://save_slot_%d.cfg" % TEST_SLOT,
		"user://save_slot_%d.cfg.bak" % TEST_SLOT,
		"user://save_slot_%d.cfg.tmp" % TEST_SLOT,
		"user://settings.cfg",
	]
	var dir := DirAccess.open("user://")
	for p: String in paths:
		if _saved_backups.has(p):
			var f: FileAccess = FileAccess.open(p, FileAccess.WRITE)
			if f != null:
				f.store_buffer(_saved_backups[p])
				f.close()
		elif dir != null:
			var fname: String = p.get_file()
			if dir.file_exists(fname):
				dir.remove(fname)
