extends Node
## Vorlage für einen Headless-Test. Wird von lader.gd angehängt; Autoloads sind hier verfügbar.

var _fehler: int = 0


func _ready() -> void:
	_los.call_deferred()


func _warte(frames: int = 3) -> void:
	for i: int in frames:
		await get_tree().process_frame


func _pruefe(bedingung: bool, text: String) -> void:
	print("OK    " if bedingung else "FEHLER", "  ", text)
	if not bedingung:
		_fehler += 1


## Alle Skripte eines Ordners laden: findet Parse-Fehler, die erst beim Laden auffallen.
func _pruefe_skripte(ordner: String) -> void:
	var d: DirAccess = DirAccess.open(ordner)
	for f: String in d.get_files():
		if f.ends_with(".gd"):
			var s: GDScript = load(ordner.path_join(f)) as GDScript
			_pruefe(s != null and s.can_instantiate(), "Skript " + ordner.path_join(f))
	for u: String in d.get_directories():
		_pruefe_skripte(ordner.path_join(u))


func _los() -> void:
	_pruefe_skripte("res://Gartenplaner")

	# Beispiel: Datenbank laden (liegt dank XDG_DATA_HOME im Testordner)
	var db: PflanzenDatenbank = GartenDatenbankService.lade_datenbank()
	_pruefe(db.version == PflanzenDatenbank.AKTUELLE_VERSION, "Datenbank-Version %d" % db.version)

	# Beispiel: App-Szene starten und private Funktionen aufrufen
	var gp: Control = (load("res://Gartenplaner/gartenplaner.tscn") as PackedScene).instantiate()
	add_child(gp)
	await _warte(5)
	var plan: GartenPlan = gp.get("_plan")
	_pruefe(plan != null and not plan.objekte.is_empty(), "Beispielgarten geladen")

	print("FERTIG, Fehler: ", _fehler)
	get_tree().quit(1 if _fehler > 0 else 0)
