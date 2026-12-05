extends Node
## Gestor de los 3 archivos de guardado independientes (user://save_slot_1..3.cfg).
## Autoload "SaveManager". Guarda progreso básico (mejor Score/ronda) y volúmenes de audio por slot
## con escritura atómica (.tmp -> .bak -> .cfg) y verificación de integridad SHA-256.

signal slot_changed(slot: int)

const SLOT_COUNT: int = 3
const SCHEMA_VERSION: int = 1
const MAX_SCORE: int = 999999999
const MAX_ROUND: int = 9999

const SAVE_FILE_TEMPLATE: String = "save_slot_%d.cfg"
const SAVE_PATH_TEMPLATE: String = "user://save_slot_%d.cfg"
const BACKUP_PATH_TEMPLATE: String = "user://save_slot_%d.cfg.bak"
const TEMP_PATH_TEMPLATE: String = "user://save_slot_%d.cfg.tmp"

const SECTION_META: String = "meta"
const SECTION_PROGRESS: String = "progress"
const SECTION_AUDIO: String = "audio"
const SECTION_SETTINGS: String = "settings"

const DEFAULT_VOLUME: float = 1.0
const DEFAULT_LANGUAGE: String = "es"
const INTEGRITY_SALT: String = "armagedon-save-v1"

var active_slot: int = 1
var best_score: int = 0
var best_round: int = 0
## La cinemática de introducción (storyboard "Descenso al abismo") ya se vio en esta partida.
## No entra en el checksum para no invalidar guardados anteriores.
var intro_seen: bool = false
var _applying_volumes: bool = false
var _applying_settings: bool = false


func _ready() -> void:
	AudioManager.bus_volume_changed.connect(_on_bus_volume_changed)
	LocalizationManager.language_changed.connect(_on_language_changed)
	if slot_exists(active_slot):
		_load_slot(active_slot)


## Selecciona un slot (1..3), carga su archivo (o lo crea) y aplica sus volúmenes.
func select_slot(slot: int) -> void:
	if slot < 1 or slot > SLOT_COUNT:
		push_warning("SaveManager.select_slot: slot inválido %d" % slot)
		return
	active_slot = slot
	if slot_exists(slot):
		_load_slot(slot)
	else:
		best_score = 0
		best_round = 0
		intro_seen = false
		_apply_volumes_to_audio_manager(
			DEFAULT_VOLUME, DEFAULT_VOLUME, DEFAULT_VOLUME, DEFAULT_VOLUME
		)
		_apply_language_to_manager(DEFAULT_LANGUAGE)
		save_active_slot()
	slot_changed.emit(active_slot)


## Comprueba si existe el archivo principal o el respaldo del slot.
func slot_exists(slot: int) -> bool:
	if slot < 1 or slot > SLOT_COUNT:
		return false
	return (
		FileAccess.file_exists(SAVE_PATH_TEMPLATE % slot)
		or FileAccess.file_exists(BACKUP_PATH_TEMPLATE % slot)
	)


## Devuelve un resumen del slot sin cambiar el slot activo.
func get_slot_summary(slot: int) -> Dictionary:
	if not slot_exists(slot):
		return {"exists": false, "corrupted": false, "best_score": 0, "best_round": 0}
	var config: ConfigFile = _load_verified_config(slot, false)
	if config == null:
		return {"exists": true, "corrupted": true, "best_score": 0, "best_round": 0}
	return {
		"exists": true,
		"corrupted": false,
		"best_score": _read_non_neg_int(config, SECTION_PROGRESS, "best_score", 0, MAX_SCORE),
		"best_round": _read_non_neg_int(config, SECTION_PROGRESS, "best_round", 0, MAX_ROUND),
	}


## Borra el archivo de guardado, su respaldo (.bak) y temporal (.tmp) del slot indicado.
func delete_slot(slot: int) -> void:
	if slot < 1 or slot > SLOT_COUNT:
		return
	var dir := DirAccess.open("user://")
	if dir != null:
		for suffix: String in ["", ".bak", ".tmp"]:
			var filename: String = (SAVE_FILE_TEMPLATE % slot) + suffix
			if dir.file_exists(filename):
				var err: Error = dir.remove(filename)
				if err != OK:
					push_warning("SaveManager: no se pudo borrar %s (err=%d)" % [filename, err])
	if slot == active_slot:
		best_score = 0
		best_round = 0


## Actualiza mejor Score/ronda del slot activo y guarda.
func record_run_result(score: int, round_reached: int) -> void:
	var clamped_score: int = clampi(score, 0, MAX_SCORE)
	var clamped_round: int = clampi(round_reached, 0, MAX_ROUND)
	var changed: bool = false
	if clamped_score > best_score:
		best_score = clamped_score
		changed = true
	if clamped_round > best_round:
		best_round = clamped_round
		changed = true
	if changed:
		save_active_slot()


## Guarda el estado y volúmenes actuales de forma atómica con respaldo .bak y SHA-256.
func save_active_slot() -> void:
	var config := ConfigFile.new()
	var safe_score: int = clampi(best_score, 0, MAX_SCORE)
	var safe_round: int = clampi(best_round, 0, MAX_ROUND)
	var master_v: float = clampf(AudioManager.get_bus_volume("Master"), 0.0, 1.0)
	var music_v: float = clampf(AudioManager.get_bus_volume(AudioManager.BUS_MUSIC), 0.0, 1.0)
	var sfx_v: float = clampf(AudioManager.get_bus_volume(AudioManager.BUS_SFX), 0.0, 1.0)
	var voice_v: float = clampf(AudioManager.get_bus_volume(AudioManager.BUS_VOICE), 0.0, 1.0)
	var lang: String = LocalizationManager.get_language()

	config.set_value(SECTION_META, "schema_version", SCHEMA_VERSION)
	config.set_value(SECTION_PROGRESS, "best_score", safe_score)
	config.set_value(SECTION_PROGRESS, "best_round", safe_round)
	config.set_value(SECTION_PROGRESS, "intro_seen", intro_seen)
	config.set_value(SECTION_AUDIO, "master", master_v)
	config.set_value(SECTION_AUDIO, "music", music_v)
	config.set_value(SECTION_AUDIO, "sfx", sfx_v)
	config.set_value(SECTION_AUDIO, "voice", voice_v)
	config.set_value(SECTION_SETTINGS, "language", lang)
	var digest: String = _compute_checksum(
		SCHEMA_VERSION, safe_score, safe_round, master_v, music_v, sfx_v, voice_v, lang
	)
	config.set_value(SECTION_META, "sha256", digest)

	var tmp_path: String = TEMP_PATH_TEMPLATE % active_slot
	var save_err: Error = config.save(tmp_path)
	if save_err != OK:
		push_warning(
			(
				"SaveManager: no se pudo escribir temporal del slot %d (err=%d)"
				% [active_slot, save_err]
			)
		)
		return

	var save_path: String = SAVE_PATH_TEMPLATE % active_slot
	var bak_path: String = BACKUP_PATH_TEMPLATE % active_slot
	var save_abs: String = ProjectSettings.globalize_path(save_path)
	var bak_abs: String = ProjectSettings.globalize_path(bak_path)
	var tmp_abs: String = ProjectSettings.globalize_path(tmp_path)

	if FileAccess.file_exists(save_path) and _verify_file_integrity(save_path):
		var bak_err: Error = DirAccess.copy_absolute(save_abs, bak_abs)
		if bak_err != OK:
			push_warning(
				(
					"SaveManager: no se pudo actualizar respaldo .bak en slot %d (err=%d)"
					% [active_slot, bak_err]
				)
			)

	var rename_err: Error = DirAccess.rename_absolute(tmp_abs, save_abs)
	if rename_err != OK:
		push_warning(
			(
				"SaveManager: no se pudo reemplazar guardado en slot %d (err=%d)"
				% [active_slot, rename_err]
			)
		)


## Marca la intro como vista y guarda el slot activo.
func mark_intro_seen() -> void:
	if intro_seen:
		return
	intro_seen = true
	save_active_slot()


func _load_slot(slot: int) -> void:
	var config: ConfigFile = _load_verified_config(slot, true)
	if config == null:
		push_warning("SaveManager: no se pudo leer slot %d; usando valores por defecto" % slot)
		best_score = 0
		best_round = 0
		intro_seen = false
		_apply_volumes_to_audio_manager(
			DEFAULT_VOLUME, DEFAULT_VOLUME, DEFAULT_VOLUME, DEFAULT_VOLUME
		)
		_apply_language_to_manager(DEFAULT_LANGUAGE)
		return
	best_score = _read_non_neg_int(config, SECTION_PROGRESS, "best_score", 0, MAX_SCORE)
	best_round = _read_non_neg_int(config, SECTION_PROGRESS, "best_round", 0, MAX_ROUND)
	var raw_intro: Variant = config.get_value(SECTION_PROGRESS, "intro_seen", false)
	intro_seen = typeof(raw_intro) == TYPE_BOOL and bool(raw_intro)
	var master_v: float = _read_volume(config, SECTION_AUDIO, "master", DEFAULT_VOLUME)
	var music_v: float = _read_volume(config, SECTION_AUDIO, "music", DEFAULT_VOLUME)
	var sfx_v: float = _read_volume(config, SECTION_AUDIO, "sfx", DEFAULT_VOLUME)
	var voice_v: float = _read_volume(config, SECTION_AUDIO, "voice", DEFAULT_VOLUME)
	_apply_volumes_to_audio_manager(master_v, music_v, sfx_v, voice_v)
	var raw_lang: Variant = config.get_value(SECTION_SETTINGS, "language", DEFAULT_LANGUAGE)
	var lang: String = raw_lang if typeof(raw_lang) == TYPE_STRING else DEFAULT_LANGUAGE
	_apply_language_to_manager(lang)


func _load_verified_config(slot: int, restore_backup: bool) -> ConfigFile:
	var save_path: String = SAVE_PATH_TEMPLATE % slot
	var primary: ConfigFile = _try_load_valid_file(save_path)
	if primary != null:
		return primary
	var bak_path: String = BACKUP_PATH_TEMPLATE % slot
	var backup: ConfigFile = _try_load_valid_file(bak_path)
	if backup != null:
		if restore_backup:
			push_warning("SaveManager: slot %d dañado; restaurando desde respaldo .bak" % slot)
			(
				DirAccess
				. copy_absolute(
					ProjectSettings.globalize_path(bak_path),
					ProjectSettings.globalize_path(save_path),
				)
			)
		return backup
	return null


func _verify_file_integrity(path: String) -> bool:
	return _try_load_valid_file(path) != null


func _try_load_valid_file(path: String) -> ConfigFile:
	if not FileAccess.file_exists(path):
		return null
	var config := ConfigFile.new()
	if config.load(path) != OK:
		return null
	if not config.has_section_key(SECTION_META, "sha256"):
		# Compatibilidad con guardados previos sin [meta]; se migran al guardar.
		return config
	var raw_hash: Variant = config.get_value(SECTION_META, "sha256", "")
	if typeof(raw_hash) != TYPE_STRING:
		return null
	if not _integrity_ok(config, String(raw_hash)):
		return null
	return config


## Comprueba versión de esquema y checksum SHA-256 del guardado.
func _integrity_ok(config: ConfigFile, raw_hash: String) -> bool:
	var version: int = _read_non_neg_int(config, SECTION_META, "schema_version", 0, 999)
	if version != SCHEMA_VERSION:
		return false
	var score: int = _read_non_neg_int(config, SECTION_PROGRESS, "best_score", 0, MAX_SCORE)
	var round_v: int = _read_non_neg_int(config, SECTION_PROGRESS, "best_round", 0, MAX_ROUND)
	var master_v: float = _read_volume(config, SECTION_AUDIO, "master", DEFAULT_VOLUME)
	var music_v: float = _read_volume(config, SECTION_AUDIO, "music", DEFAULT_VOLUME)
	var sfx_v: float = _read_volume(config, SECTION_AUDIO, "sfx", DEFAULT_VOLUME)
	var voice_v: float = _read_volume(config, SECTION_AUDIO, "voice", DEFAULT_VOLUME)
	var raw_lang: Variant = config.get_value(SECTION_SETTINGS, "language", DEFAULT_LANGUAGE)
	var lang: String = raw_lang if typeof(raw_lang) == TYPE_STRING else DEFAULT_LANGUAGE
	var expected: String = _compute_checksum(
		version, score, round_v, master_v, music_v, sfx_v, voice_v, lang
	)
	return raw_hash == expected


func _compute_checksum(
	version: int,
	score: int,
	round_v: int,
	master_v: float,
	music_v: float,
	sfx_v: float,
	voice_v: float,
	lang: String,
) -> String:
	var payload: String = (
		"%s|v=%d|s=%d|r=%d|m=%.4f|mu=%.4f|sx=%.4f|vo=%.4f|l=%s"
		% [INTEGRITY_SALT, version, score, round_v, master_v, music_v, sfx_v, voice_v, lang]
	)
	var ctx := HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256)
	ctx.update(payload.to_utf8_buffer())
	return ctx.finish().hex_encode()


func _read_non_neg_int(
	config: ConfigFile, section: String, key: String, fallback: int, max_value: int
) -> int:
	var raw: Variant = config.get_value(section, key, fallback)
	if typeof(raw) == TYPE_INT:
		return clampi(int(raw), 0, max_value)
	if typeof(raw) == TYPE_FLOAT:
		var fval: float = float(raw)
		if not is_nan(fval) and not is_inf(fval):
			return clampi(int(clampf(fval, 0.0, float(max_value))), 0, max_value)
	return fallback


func _read_volume(config: ConfigFile, section: String, key: String, fallback: float) -> float:
	var raw: Variant = config.get_value(section, key, fallback)
	if typeof(raw) == TYPE_FLOAT or typeof(raw) == TYPE_INT:
		var val: float = float(raw)
		if not is_nan(val) and not is_inf(val):
			return clampf(val, 0.0, 1.0)
	return fallback


func _apply_volumes_to_audio_manager(
	master_v: float, music_v: float, sfx_v: float, voice_v: float
) -> void:
	_applying_volumes = true
	AudioManager.set_bus_volume("Master", master_v)
	AudioManager.set_bus_volume(AudioManager.BUS_MUSIC, music_v)
	AudioManager.set_bus_volume(AudioManager.BUS_SFX, sfx_v)
	AudioManager.set_bus_volume(AudioManager.BUS_VOICE, voice_v)
	_applying_volumes = false


func _apply_language_to_manager(lang: String) -> void:
	_applying_settings = true
	LocalizationManager.set_language(lang)
	_applying_settings = false


func _on_bus_volume_changed(_bus_name: String, _linear: float) -> void:
	if _applying_volumes:
		return
	save_active_slot()


func _on_language_changed(_locale: String) -> void:
	if _applying_settings:
		return
	save_active_slot()
