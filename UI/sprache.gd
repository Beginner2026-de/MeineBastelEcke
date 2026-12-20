class_name Sprache
extends RefCounted
## Sprache der Oberfläche (wird vom ThemeManager beim Start eingerichtet).
##
## So funktioniert die Übersetzung in diesem Projekt (Skill lokalisierung):
##   - Alle Texte stehen in locale/texte.csv. Spalte "keys" ist der deutsche Originaltext, wie er im Code
##     oder in der Szene steht; dann eine Spalte je Sprache. Godot macht daraus beim Import
##     texte.de.translation, texte.en.translation …
##   - Label, Button, Tabs, Menüeinträge und Platzhalter übersetzen sich selbst, wenn ihr Text ein Schlüssel ist.
##   - Zusammengesetzte Texte im Code: tr("Neue Version {version} ist verfügbar.").format({"version": v})
##   - Gewählte Sprache steht in user://einstellungen.cfg; "" = automatisch (Systemsprache).
## Neue Sprache: Spalte in der CSV ergänzen, Eintrag in SPRACHEN und Datei in UEBERSETZUNGEN,
## Eintrag in der Sprachauswahl der Einstellungen (settings_scren.tscn, OptionButton_sprache).

const DATEI: String = "user://einstellungen.cfg"
const AUTOMATISCH: String = ""
## Sprachcode und Name in der jeweiligen Sprache (so findet jeder seine Sprache, auch wenn er die
## gerade eingestellte nicht versteht – Sprachnamen werden darum nie übersetzt)
const SPRACHEN: Array[Array] = [["de", "Deutsch"], ["en", "English"]]
const UEBERSETZUNGEN: Array[String] = [
	"res://locale/texte.de.translation",
	"res://locale/texte.en.translation",
]

static var gewaehlt: String = AUTOMATISCH
## Sprache beim Start: Systemsprache oder die per "godot --language xx" vorgegebene (zum Testen)
static var _start_sprache: String = ""


static func einrichten() -> void:
	_start_sprache = TranslationServer.get_locale()
	# Die Übersetzungen werden hier geladen statt in den Projekteinstellungen eingetragen –
	# so reicht es, eine Datei in UEBERSETZUNGEN zu ergänzen.
	for pfad: String in UEBERSETZUNGEN:
		if ResourceLoader.exists(pfad):
			TranslationServer.add_translation(load(pfad) as Translation)
		else:
			Loggie.warn("Übersetzung fehlt (CSV im Editor importieren): ", pfad)
	var cfg: ConfigFile = ConfigFile.new()
	if cfg.load(DATEI) == OK:
		gewaehlt = String(cfg.get_value("sprache", "code", AUTOMATISCH))
	_wende_an()


## code: "de", "en" … oder AUTOMATISCH. Wird sofort angewendet und gemerkt.
static func setze(code: String) -> void:
	gewaehlt = code
	_wende_an()
	var cfg: ConfigFile = ConfigFile.new()
	cfg.load(DATEI)
	cfg.set_value("sprache", "code", code)
	var fehler: Error = cfg.save(DATEI)
	if fehler != OK:
		Loggie.warn("Sprache nicht gespeichert: ", error_string(fehler))


## Die Sprache, die gerade wirklich angezeigt wird ("de", "en"); unbekannte Systemsprachen zeigen Englisch.
static func aktuell() -> String:
	var sprache: String = TranslationServer.get_locale().get_slice("_", 0)
	for eintrag: Array in SPRACHEN:
		if String(eintrag[0]) == sprache:
			return sprache
	return "en"


static func _wende_an() -> void:
	# Bei unbekannter Systemsprache greift die Rückfallsprache der Projekteinstellungen (Standard: en)
	TranslationServer.set_locale(_start_sprache if gewaehlt == AUTOMATISCH else gewaehlt)
	Loggie.info("Sprache: ", "automatisch → " if gewaehlt == AUTOMATISCH else "", TranslationServer.get_locale())
