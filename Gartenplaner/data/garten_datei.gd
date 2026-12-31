class_name GartenDatei
extends RefCounted
## Gartenpläne als Datei irgendwo auf dem Rechner speichern und wieder laden, plus Merker,
## welcher Garten zuletzt bearbeitet wurde (wird beim nächsten Start wieder geöffnet).
##
## Format: lesbarer Text (JSON) mit Endung .garten – absichtlich KEIN .tres: Godot-Ressourcen können
## Skripte enthalten, die beim Laden ausgeführt würden. Hier gibt es nur Zahlen, Texte und Listen:
## Positionen/Größen als [x, y] in cm, Farben als "#rrggbbaa". Beim Laden wird jedes Feld geprüft,
## Unbekanntes verworfen.

const ENDUNG: String = "garten"
const FORMAT: String = "gartenplaner"
const VERSION: int = 1
## Merker: welcher Garten zuletzt gespeichert oder geöffnet wurde
const MERKER_PFAD: String = "user://garten_zuletzt.cfg"
const ART_INTERN: String = "intern"
const ART_DATEI: String = "datei"


# ---------------------------------------------------------------------
#  Speichern / Laden
# ---------------------------------------------------------------------

## Speichert den Plan als .garten-Datei unter einem beliebigen Pfad.
static func speichere(plan: GartenPlan, pfad: String) -> Error:
	var inhalt: Dictionary = {
		"format": FORMAT,
		"version": VERSION,
		"plan": {
			"plan_name": plan.plan_name,
			"breite_cm": plan.breite_cm,
			"laenge_cm": plan.laenge_cm,
			"objekte": plan.objekte.map(_objekt_zu_json),
		},
	}
	var datei: FileAccess = FileAccess.open(pfad, FileAccess.WRITE)
	if datei == null:
		var fehler: Error = FileAccess.get_open_error()
		Loggie.error("Gartendatei konnte nicht geschrieben werden: ", pfad, " – ", error_string(fehler))
		return fehler
	datei.store_string(JSON.stringify(inhalt, "\t"))
	datei.close()
	Loggie.info("Garten als Datei gespeichert: ", pfad)
	return OK


## Lädt eine .garten-Datei. Gibt null zurück, wenn sie fehlt, kaputt oder kein Gartenplan ist.
static func lade(pfad: String) -> GartenPlan:
	if not FileAccess.file_exists(pfad):
		Loggie.warn("Gartendatei nicht gefunden: ", pfad)
		return null
	var text: String = FileAccess.get_file_as_string(pfad)
	var json: JSON = JSON.new()
	if json.parse(text) != OK:
		Loggie.error("Gartendatei ist kein gültiges JSON: ", pfad, " – Zeile %d: %s" % [json.get_error_line(), json.get_error_message()])
		return null
	var inhalt: Dictionary = json.data as Dictionary if json.data is Dictionary else {}
	if String(inhalt.get("format", "")) != FORMAT:
		Loggie.error("Keine Gartenplaner-Datei: ", pfad)
		return null
	if int(inhalt.get("version", 0)) > VERSION:
		Loggie.warn("Gartendatei aus einer neueren Version (%s), lade, was bekannt ist: " % str(inhalt.get("version")), pfad)
	# JSON.parse liefert nur Zahlen, Texte, Listen und Wörterbücher – nie Objekte oder Skripte
	var roh: Variant = inhalt.get("plan", null)
	if not roh is Dictionary:
		Loggie.error("Gartendatei ohne Plan: ", pfad)
		return null
	return _plan_aus(roh as Dictionary)


## Objekt für die Datei: Vector2 -> [x, y], Color -> "#rrggbbaa", Pflanzen ebenso.
static func _objekt_zu_json(obj: Dictionary) -> Dictionary:
	var aus: Dictionary = {}
	for schluessel: Variant in obj:
		var wert: Variant = obj[schluessel]
		if wert is Vector2:
			aus[schluessel] = [(wert as Vector2).x, (wert as Vector2).y]
		elif wert is Color:
			aus[schluessel] = "#" + (wert as Color).to_html(true)
		elif wert is bool or wert is int or wert is float or wert is String:
			aus[schluessel] = wert
	# Freie Form: Liste von [x, y]
	if GartenGeometrie.hat_form(obj):
		var form: Array = []
		for p: Vector2 in GartenGeometrie.umriss_lokal(obj):
			form.append([p.x, p.y])
		aus["form"] = form
	var pflanzen: Array = []
	for p: Variant in obj.get("pflanzen", []):
		if p is Dictionary:
			var pd: Dictionary = p as Dictionary
			var pos: Vector2 = pd.get("pos", Vector2.ZERO) as Vector2 if pd.get("pos") is Vector2 else Vector2.ZERO
			pflanzen.append({"instanz_id": String(pd.get("instanz_id", "")), "pflanze_id": String(pd.get("pflanze_id", "")),
				"pos": [pos.x, pos.y], "notiz": String(pd.get("notiz", ""))})
	aus["pflanzen"] = pflanzen
	return aus


static func _plan_aus(roh: Dictionary) -> GartenPlan:
	var plan: GartenPlan = GartenPlan.new()
	plan.plan_name = _text(roh.get("plan_name"), "Mein Garten")
	plan.breite_cm = clampf(_zahl(roh.get("breite_cm"), 800.0), 50.0, 100000.0)
	plan.laenge_cm = clampf(_zahl(roh.get("laenge_cm"), 600.0), 50.0, 100000.0)
	var objekte: Array[Dictionary] = []
	var verworfen: int = 0
	var liste: Array = roh.get("objekte", []) as Array if roh.get("objekte", []) is Array else []
	for eintrag: Variant in liste:
		var obj: Dictionary = _objekt_aus(eintrag)
		if obj.is_empty():
			verworfen += 1
		else:
			objekte.append(obj)
	plan.objekte = objekte
	if verworfen > 0:
		Loggie.warn("Gartendatei: ", verworfen, " ungültige Objekte übersprungen")
	return plan


## Ein Objekt mit geprüften Feldern; leer = ungültig (unbekannter Typ, keine Position …).
static func _objekt_aus(eintrag: Variant) -> Dictionary:
	if not eintrag is Dictionary:
		return {}
	var roh: Dictionary = eintrag as Dictionary
	var typ: String = _text(roh.get("typ"), "")
	if typ != GartenObjektFactory.TYP_DEKO and not GartenObjektFactory.ALLE_OBJEKT_TYPEN.has(typ):
		return {}
	var pos: Variant = _vektor(roh.get("pos"))
	var groesse_roh: Variant = _vektor(roh.get("groesse"))
	if pos == null or groesse_roh == null:
		return {}
	var obj: Dictionary = {}
	# Weitere einfache Angaben (z. B. gesperrt) übernehmen, alles andere verwerfen
	for schluessel: Variant in roh:
		var wert: Variant = roh[schluessel]
		if schluessel is String and (wert is bool or wert is float or wert is String):
			obj[schluessel] = wert
	obj["id"] = _text(roh.get("id"), "")
	if String(obj["id"]).is_empty():
		obj["id"] = GartenDatenbankService.generiere_id(typ)
	obj["typ"] = typ
	obj["name"] = _text(roh.get("name"), GartenObjektFactory.typ_kurzname(typ))
	obj["pos"] = pos
	var groesse: Vector2 = groesse_roh
	obj["groesse"] = Vector2(maxf(groesse.x, 1.0), maxf(groesse.y, 1.0))
	obj["rotation_deg"] = _zahl(roh.get("rotation_deg"), 0.0)
	var farbe: String = _text(roh.get("farbe"), "")
	obj["farbe"] = Color.html(farbe) if Color.html_is_valid(farbe) else GartenObjektFactory.standard_farbe(typ)
	obj["stil"] = _text(roh.get("stil"), GartenObjektFactory.standard_stil(typ))
	var form: Array = _form_aus(roh.get("form"))
	if not form.is_empty() and GartenObjektFactory.kann_form(typ):
		obj["form"] = form
	var pflanzen: Array = []
	var roh_pflanzen: Array = roh.get("pflanzen", []) as Array if roh.get("pflanzen", []) is Array else []
	for p: Variant in roh_pflanzen:
		if not p is Dictionary:
			continue
		var pd: Dictionary = p as Dictionary
		var ppos: Variant = _vektor(pd.get("pos"))
		if ppos == null or _text(pd.get("pflanze_id"), "").is_empty():
			continue
		pflanzen.append({
			"instanz_id": _text(pd.get("instanz_id"), "%s_%d" % [obj["id"], pflanzen.size()]),
			"pflanze_id": _text(pd.get("pflanze_id"), ""),
			"pos": ppos,
			"notiz": _text(pd.get("notiz"), ""),
		})
	obj["pflanzen"] = pflanzen
	return obj


## Freie Form: 3 bis GartenGeometrie.MAX_ECKEN Punkte [x, y], gültiges Vieleck; sonst leer (= Rechteck).
static func _form_aus(wert: Variant) -> Array:
	if not wert is Array:
		return []
	var punkte: PackedVector2Array = PackedVector2Array()
	for p: Variant in wert as Array:
		var v: Variant = _vektor(p)
		if v == null:
			return []
		punkte.append(v as Vector2)
	if not GartenGeometrie.ist_gueltige_form(punkte):
		return []
	var form: Array = []
	for p: Vector2 in punkte:
		form.append(p)
	return form


## [x, y] mit zwei Zahlen -> Vector2, sonst null.
static func _vektor(wert: Variant) -> Variant:
	if not wert is Array or (wert as Array).size() != 2:
		return null
	var a: Array = wert as Array
	if not (a[0] is float or a[0] is int) or not (a[1] is float or a[1] is int):
		return null
	return Vector2(float(a[0]), float(a[1]))


static func _text(wert: Variant, standard: String) -> String:
	return wert as String if wert is String else standard


static func _zahl(wert: Variant, standard: float) -> float:
	if wert is float or wert is int:
		return float(wert)
	return standard


# ---------------------------------------------------------------------
#  Merker: zuletzt bearbeiteter Garten
# ---------------------------------------------------------------------

## art: ART_INTERN (pfad = Speicherstand-Name) oder ART_DATEI (pfad = Dateipfad auf dem Rechner).
static func merke(art: String, pfad: String) -> void:
	var cfg: ConfigFile = ConfigFile.new()
	cfg.set_value("zuletzt", "art", art)
	cfg.set_value("zuletzt", "pfad", pfad)
	if art == ART_DATEI and not ist_uri(pfad):
		cfg.set_value("zuletzt", "ordner", pfad.get_base_dir())
	else:
		var alt: ConfigFile = ConfigFile.new()
		if alt.load(MERKER_PFAD) == OK:
			cfg.set_value("zuletzt", "ordner", alt.get_value("zuletzt", "ordner", ""))
	var fehler: Error = cfg.save(MERKER_PFAD)
	if fehler != OK:
		Loggie.warn("Merker für den letzten Garten nicht gespeichert: ", error_string(fehler))


## {"art": …, "pfad": …} oder leer, wenn nichts gemerkt ist.
static func zuletzt() -> Dictionary:
	var cfg: ConfigFile = ConfigFile.new()
	if cfg.load(MERKER_PFAD) != OK:
		return {}
	var art: String = String(cfg.get_value("zuletzt", "art", ""))
	var pfad: String = String(cfg.get_value("zuletzt", "pfad", ""))
	if art.is_empty() or pfad.is_empty():
		return {}
	return {"art": art, "pfad": pfad}


## Ordner, in dem zuletzt eine Gartendatei gespeichert oder geöffnet wurde (sonst „Dokumente“).
static func letzter_ordner() -> String:
	var cfg: ConfigFile = ConfigFile.new()
	if cfg.load(MERKER_PFAD) == OK:
		var ordner: String = String(cfg.get_value("zuletzt", "ordner", ""))
		if not ordner.is_empty() and DirAccess.dir_exists_absolute(ordner):
			return ordner
	return OS.get_system_dir(OS.SYSTEM_DIR_DOCUMENTS)


## Gibt es Dateidialoge auf diesem Gerät? PC ja, Android ja (Dateiauswahl des Systems, ab Godot 4.6 mit
## content://-Adressen), iOS und Web nicht.
static func verfuegbar() -> bool:
	if OS.has_feature("web"):
		return false
	return OS.has_feature("android") or not OS.has_feature("mobile")


## Android liefert statt eines Pfads eine Adresse wie content://…/document/primary%3ADownload%2FGarten.garten
static func ist_uri(pfad: String) -> bool:
	return pfad.begins_with("content://")


## Pfad mit Endung .garten. Android-Adressen bleiben, wie sie sind (dort legt die Dateiauswahl den Namen fest).
static func mit_endung(pfad: String) -> String:
	if ist_uri(pfad) or pfad.get_extension() == ENDUNG:
		return pfad
	return pfad + "." + ENDUNG


## Dateiname zum Anzeigen, auch für Android-Adressen ("Garten.garten" statt "primary%3A…").
static func anzeige_name(pfad: String) -> String:
	if not ist_uri(pfad):
		return pfad.get_file()
	var name: String = pfad.uri_decode().get_file()
	return name.get_slice(":", name.get_slice_count(":") - 1)


## Android: Zugriff auf die gewählte Datei über einen Neustart hinaus behalten (an = false gibt ihn frei).
## Ohne das dürfte die App die gemerkte Datei beim nächsten Start nicht mehr öffnen.
static func behalte_zugriff(uri: String, an: bool = true) -> void:
	if not ist_uri(uri) or not Engine.has_singleton("AndroidRuntime"):
		return
	Engine.get_singleton("AndroidRuntime").call("updatePersistableUriPermission", uri, an)
