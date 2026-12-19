extends Node
## SaveManager (Autoload) – die einzige Stelle, die Speicherstände schreibt, liest und verwaltet.
##
## Ablage:  user://<app_name>/<datei_name>.tres
##   z. B.  user://garten/Mein Garten.tres
##          user://welle/Test.tres
##
## Alle schreibenden Funktionen geben einen Error zurück (OK = hat geklappt).
## Für eine Meldung an den Nutzer gibt es meldung().

const ENDUNG: String = ".tres"


func _ready() -> void:
	DateiBus.speicherstand_loeschen_gedrückt.connect(loeschen)
	DateiBus.speicherstand_umbenennen_gedrückt.connect(umbenennen)


# --- Pfade ---

func ordner_von(app_name: String) -> String:
	return "user://" + app_name + "/"


func pfad_von(app_name: String, datei_name: String) -> String:
	return ordner_von(app_name) + datei_name + ENDUNG


## "user://garten/Mein Garten.tres" -> "Mein Garten"
func name_aus_pfad(voller_pfad: String) -> String:
	return voller_pfad.get_file().get_basename()


## "user://garten/Mein Garten.tres" -> "garten"
func app_aus_pfad(voller_pfad: String) -> String:
	return voller_pfad.get_base_dir().get_file()


# --- Speichern & Laden ---

func speichern(daten: Resource, app_name: String, datei_name: String) -> Error:
	var ordner: String = ordner_von(app_name)
	var ordner_fehler: Error = DirAccess.make_dir_recursive_absolute(ordner)
	if ordner_fehler != OK:
		Loggie.error("Ordner konnte nicht erstellt werden: ", ordner, " – ", error_string(ordner_fehler))
		return ordner_fehler

	var pfad: String = pfad_von(app_name, datei_name)
	var fehler: Error = ResourceSaver.save(daten, pfad)
	if fehler == OK:
		Loggie.info("Gespeichert: ", pfad)
	else:
		Loggie.error("Speichern fehlgeschlagen: ", pfad, " – ", error_string(fehler))
	return fehler


## Gibt null zurück, wenn die Datei fehlt oder nicht gelesen werden kann.
func laden(voller_pfad: String) -> Resource:
	if not FileAccess.file_exists(voller_pfad):
		Loggie.warn("Speicherstand nicht gefunden: ", voller_pfad)
		return null
	var daten: Resource = ResourceLoader.load(voller_pfad, "", ResourceLoader.CACHE_MODE_IGNORE)
	if daten == null:
		Loggie.error("Speicherstand konnte nicht gelesen werden: ", voller_pfad)
	else:
		Loggie.info("Geladen: ", voller_pfad)
	return daten


## Alle Speicherstände einer App als volle Pfade.
func liste(app_name: String) -> PackedStringArray:
	var ordner: String = ordner_von(app_name)
	var pfade: PackedStringArray = PackedStringArray()
	if not DirAccess.dir_exists_absolute(ordner):
		return pfade
	for datei: String in DirAccess.get_files_at(ordner):
		if datei.ends_with(ENDUNG):
			pfade.append(ordner + datei)
	return pfade


# --- Verwalten ---

func loeschen(voller_pfad: String) -> Error:
	var fehler: Error = DirAccess.remove_absolute(voller_pfad)
	if fehler == OK:
		Loggie.info("Gelöscht: ", voller_pfad)
		DateiBus.speicherstand_geloescht.emit()
	else:
		Loggie.warn("Löschen fehlgeschlagen: ", voller_pfad, " – ", error_string(fehler))
	return fehler


func umbenennen(voller_pfad: String, neuer_name: String) -> Error:
	var sauberer_name: String = neuer_name.strip_edges().validate_filename()
	if sauberer_name.is_empty():
		Loggie.warn("Umbenennen abgebrochen: leerer Name für ", voller_pfad)
		return ERR_INVALID_PARAMETER

	var neuer_pfad: String = voller_pfad.get_base_dir().path_join(sauberer_name + ENDUNG)
	if FileAccess.file_exists(neuer_pfad):
		Loggie.warn("Umbenennen abgebrochen: ", neuer_pfad, " gibt es schon")
		return ERR_ALREADY_EXISTS

	var fehler: Error = DirAccess.rename_absolute(voller_pfad, neuer_pfad)
	if fehler == OK:
		Loggie.info("Umbenannt: ", voller_pfad, " -> ", neuer_pfad)
		DateiBus.speicherstand_umbenannt.emit()
	else:
		Loggie.warn("Umbenennen fehlgeschlagen: ", voller_pfad, " – ", error_string(fehler))
	return fehler


## Kurze Meldung für die Oberfläche, passend zu einem Error.
func meldung(fehler: Error) -> String:
	if fehler == OK:
		return "Erfolgreich gespeichert"
	return "Fehler beim Speichern (" + error_string(fehler) + ")"
