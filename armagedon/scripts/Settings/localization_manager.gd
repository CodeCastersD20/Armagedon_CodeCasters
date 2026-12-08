extends Node
## Coordina el idioma activo usando el TranslationServer nativo de Godot (.po).
## Autoload "LocalizationManager" (sin class_name para no colisionar con el singleton).

signal language_changed(locale: String)

const LOCALE_ES: String = "es"
const LOCALE_EN: String = "en"
const DEFAULT_LOCALE: String = LOCALE_ES
const SUPPORTED_LOCALES: PackedStringArray = [LOCALE_ES, LOCALE_EN]

var _current_locale: String = DEFAULT_LOCALE


func _ready() -> void:
	TranslationServer.set_locale(_current_locale)


## Cambia el idioma activo en TranslationServer ("es" o "en") y notifica a la UI dinámica.
func set_language(locale: String) -> void:
	var target: String = locale if SUPPORTED_LOCALES.has(locale) else DEFAULT_LOCALE
	if target == _current_locale and TranslationServer.get_locale() == target:
		return
	_current_locale = target
	TranslationServer.set_locale(_current_locale)
	language_changed.emit(_current_locale)


## Devuelve el código de idioma activo ("es" o "en").
func get_language() -> String:
	return _current_locale


## Traduce `key` vía TranslationServer (`tr()`) con `fallback` si la clave no existe.
func t(key: String, fallback: String = "") -> String:
	var translated: String = tr(key)
	if translated == key and fallback != "":
		return fallback
	return translated


## Traduce `key` y formatea con `% args` de forma segura ante desajustes de placeholders.
func tf(key: String, args: Array) -> String:
	var template: String = tr(key)
	var expected: int = _count_format_specifiers(template)
	if expected == 0:
		return template.replace("%%", "%")
	if expected != args.size():
		push_warning(
			(
				"LocalizationManager.tf: clave '%s' espera %d args, recibió %d"
				% [key, expected, args.size()]
			)
		)
		return template
	return template % args


func _count_format_specifiers(template: String) -> int:
	var count: int = 0
	var i: int = 0
	var length: int = template.length()
	while i < length:
		if template[i] == "%":
			if i + 1 < length and template[i + 1] == "%":
				i += 2
				continue
			count += 1
		i += 1
	return count
