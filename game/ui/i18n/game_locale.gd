class_name OdLocale
extends Node
## Local device presentation preference; separate from saved campaign and economy.
const ShopCatalog := preload("res://ui/i18n/catalog_shop.gd")
const Catalog := preload("res://ui/i18n/catalog.gd")
const CatalogYard := preload("res://ui/i18n/catalog_yard.gd")
const DEFAULT := "vi"
const SUPPORTED := ["vi", "en"]
static var preference_path := "user://locale.cfg"
static var language := DEFAULT
static var _english: Translation
static var _vietnamese: Translation

func _enter_tree() -> void:
	load_preference()

static func _install() -> void:
	if _english != null:
		return
	_english = Translation.new()
	_english.locale = "en"
	_vietnamese = Translation.new()
	_vietnamese.locale = "vi"
	var messages: Dictionary = Catalog.EN.duplicate()
	# Base catalog owns common keys; extensions supplement missing display templates.
	messages.merge(CatalogYard.EN, false)
	messages.merge(ShopCatalog.EN, false)
	for message: String in messages:
		_english.add_message(message, messages[message])
		_vietnamese.add_message(message, message)
	TranslationServer.add_translation(_english)
	TranslationServer.add_translation(_vietnamese)
	TranslationServer.set_locale(language)

static func load_preference() -> void:
	_install()
	var config := ConfigFile.new()
	var selected := DEFAULT
	if config.load(preference_path) == OK:
		var value: Variant = config.get_value("display", "language", DEFAULT)
		if value is String and value in SUPPORTED:
			selected = value
	language = selected
	TranslationServer.set_locale(selected)

static func change(value: String) -> Error:
	_install()
	if value not in SUPPORTED:
		return ERR_INVALID_PARAMETER
	var config := ConfigFile.new()
	config.set_value("display", "language", value)
	var result := config.save(preference_path)
	if result != OK:
		return result
	language = value
	TranslationServer.set_locale(value)
	return OK

## Format a translated template, never translate user-supplied names or inserted values.
static func text(source: String, values: Variant = null) -> String:
	_install()
	var translated := String(TranslationServer.translate(source))
	return translated if values == null else translated % values

## Presentation-only name; never alter the canonical stage dictionary or receipt identity.
static func encounter_title(stage: Dictionary, source: String = "Trận") -> String:
	match stage.get("mode", ""):
		"expedition":
			return text("Viễn chinh · Đợt %d", int(stage.get("wave", 1)))
		"tower":
			return text("Tháp đèn · Tầng %d", int(stage.get("floor", 1)))
		"weekly":
			var foes: Array = stage.get("foes", [])
			if not foes.is_empty():
				return text("Trùm tuần · %s", text(String(foes[0].name)))
	return text(source)
