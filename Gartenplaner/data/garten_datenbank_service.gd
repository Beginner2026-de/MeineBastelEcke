class_name GartenDatenbankService
extends RefCounted

const DB_APP_NAME: String = "garten_datenbank"
const DB_DATEI_NAME: String = "pflanzen"
const DB_PFAD: String = "user://garten_datenbank/pflanzen.tres"
const BILDER_DIR: String = "user://garten_bilder/"

static var _bild_cache: Dictionary = {}


static func lade_datenbank() -> PflanzenDatenbank:
	if FileAccess.file_exists(DB_PFAD):
		var geladen: Resource = ResourceLoader.load(DB_PFAD, "", ResourceLoader.CACHE_MODE_IGNORE)
		if geladen is PflanzenDatenbank:
			var db: PflanzenDatenbank = geladen as PflanzenDatenbank
			if not db.eintraege.is_empty():
				return db
	var neue_db: PflanzenDatenbank = erstelle_standard_datenbank()
	speichere_datenbank(neue_db)
	return neue_db


static func speichere_datenbank(db: PflanzenDatenbank) -> String:
	var ergebnis: String = SaveManager.save_resource(db, DB_APP_NAME, DB_DATEI_NAME)
	if ergebnis.begins_with("Spielstand"):
		return "Pflanzen-Datenbank gespeichert"
	return ergebnis


static func generiere_id(praefix: String = "pflanze") -> String:
	var zeit_ms: int = int(Time.get_unix_time_from_system() * 1000.0)
	var zufall: int = randi() % 99999
	return "%s_%d_%d" % [praefix, zeit_ms, zufall]


static func importiere_bild(quell_pfad: String) -> String:
	if quell_pfad.is_empty():
		return ""
	if quell_pfad.begins_with("res://") or quell_pfad.begins_with("user://"):
		return quell_pfad
	var dir_err: Error = DirAccess.make_dir_recursive_absolute(BILDER_DIR)
	if dir_err != OK:
		Loggie.warn("Konnte Bilder-Ordner nicht erstellen: ", dir_err)
		return quell_pfad
	var ext: String = quell_pfad.get_extension().to_lower()
	if ext.is_empty():
		ext = "png"
	var datei_name: String = generiere_id("bild") + "." + ext
	var ziel_pfad: String = BILDER_DIR + datei_name
	var copy_err: Error = DirAccess.copy_absolute(quell_pfad, ziel_pfad)
	if copy_err == OK:
		_bild_cache.erase(ziel_pfad)
		return ziel_pfad
	Loggie.warn("Konnte Bild nicht kopieren: ", copy_err)
	return quell_pfad


static func lade_textur(bild_pfad: String) -> Texture2D:
	if bild_pfad.is_empty():
		return null
	if _bild_cache.has(bild_pfad):
		var cached: Variant = _bild_cache[bild_pfad]
		if cached is Texture2D:
			return cached as Texture2D
		return null

	var tex: Texture2D = null
	if bild_pfad.begins_with("res://"):
		if ResourceLoader.exists(bild_pfad):
			var res: Resource = ResourceLoader.load(bild_pfad)
			if res is Texture2D:
				tex = res as Texture2D
		if tex == null:
			var abs_res_path: String = ProjectSettings.globalize_path(bild_pfad)
			tex = _lade_image_texture(abs_res_path)
	else:
		var abs_path: String = bild_pfad
		if bild_pfad.begins_with("user://"):
			abs_path = ProjectSettings.globalize_path(bild_pfad)
		tex = _lade_image_texture(abs_path)

	if tex != null:
		_bild_cache[bild_pfad] = tex
	return tex


static func _lade_image_texture(abs_path: String) -> Texture2D:
	if not FileAccess.file_exists(abs_path):
		return null
	var img: Image = Image.new()
	var err: Error = img.load(abs_path)
	if err != OK or img.is_empty():
		return null
	return ImageTexture.create_from_image(img)


static func cache_leeren(bild_pfad: String = "") -> void:
	if bild_pfad.is_empty():
		_bild_cache.clear()
	else:
		_bild_cache.erase(bild_pfad)


static func erstelle_standard_datenbank() -> PflanzenDatenbank:
	var db: PflanzenDatenbank = PflanzenDatenbank.new()
	db.eintraege.append(_erstelle_eintrag(
		"tomate",
		"Tomate",
		"res://Gartenplaner/assets/pflanzen/tomate.svg",
		"Sonniger Starkzehrer mit rankendem Wuchs. Regelmäßig ausgeizen und gleichmäßig von unten gießen. Perfekt zusammen mit Basilikum.",
		"Februar – März",
		"Mai (nach Eisheiligen)",
		"Juli – Oktober",
		Color("#e04b3e"),
		50.0
	))
	db.eintraege.append(_erstelle_eintrag(
		"basilikum",
		"Basilikum",
		"res://Gartenplaner/assets/pflanzen/basilikum.svg",
		"Aromatisches Küchenkraut, liebt Wärme und geschützte, sonnige Plätze. Guter Nachbar für Tomaten und Paprika.",
		"März – April",
		"Mai – Juni",
		"Juni – September",
		Color("#59be64"),
		25.0
	))
	db.eintraege.append(_erstelle_eintrag(
		"karotte",
		"Karotte",
		"res://Gartenplaner/assets/pflanzen/karotte.svg",
		"Mag lockere, steinfreie Erde ohne frischen Mist. Reihe regelmäßig feucht halten bis die Keimlinge sichtbar sind.",
		"Keine Vorzucht",
		"März – Juli",
		"Juni – Oktober",
		Color("#f08529"),
		15.0
	))
	db.eintraege.append(_erstelle_eintrag(
		"salat",
		"Kopfsalat",
		"res://Gartenplaner/assets/pflanzen/salat.svg",
		"Schnellwachsender Klassiker für Frühbeet und Hochbeet. Nicht zu tief pflanzen, damit das Herz frei bleibt.",
		"Februar – März",
		"März – August",
		"Mai – Oktober",
		Color("#84d45b"),
		30.0
	))
	db.eintraege.append(_erstelle_eintrag(
		"erdbeere",
		"Erdbeere",
		"res://Gartenplaner/assets/pflanzen/erdbeere.svg",
		"Mehrjährige Naschfrucht für sonnige Beete oder den Hochbeet-Rand. Mit Stroh mulchen schützt die Früchte vor Feuchtigkeit.",
		"Januar – Februar",
		"März – April",
		"Juni – August",
		Color("#e63d5f"),
		30.0
	))
	db.eintraege.append(_erstelle_eintrag(
		"zucchini",
		"Zucchini",
		"res://Gartenplaner/assets/pflanzen/zucchini.svg",
		"Sehr ertragreiche Kürbispflanze mit großem Platzbedarf. Früchte am besten jung bei 15–20 cm Länge ernten.",
		"April",
		"Mai – Juni",
		"Juli – September",
		Color("#409c5a"),
		80.0
	))
	db.eintraege.append(_erstelle_eintrag(
		"radieschen",
		"Radieschen",
		"res://Gartenplaner/assets/pflanzen/radieschen.svg",
		"Ideal als schnelle Lückenfüller zwischen langsamer wachsenden Kulturen. Gleichmäßig gießen, damit sie nicht scharf oder holzig werden.",
		"Keine Vorzucht",
		"März – September",
		"April – Oktober",
		Color("#e04a7d"),
		12.0
	))
	db.eintraege.append(_erstelle_eintrag(
		"paprika",
		"Paprika",
		"res://Gartenplaner/assets/pflanzen/paprika.svg",
		"Wärmeliebendes Fruchtgemüse für sonnige, windgeschützte Lagen oder das Gewächshaus. Die erste Blüte (Königsblüte) kann ausgebrochen werden.",
		"Februar – März",
		"Mai",
		"August – Oktober",
		Color("#f0b526"),
		45.0
	))
	return db


static func _erstelle_eintrag(
	p_id: String,
	p_name: String,
	p_bild: String,
	p_beschreibung: String,
	p_vorzucht: String,
	p_aussaat: String,
	p_ernte: String,
	p_farbe: Color,
	p_abstand: float
) -> PflanzeEintrag:
	var e: PflanzeEintrag = PflanzeEintrag.new()
	e.id = p_id
	e.pflanzen_name = p_name
	e.bild_pfad = p_bild
	e.beschreibung = p_beschreibung
	e.vorzucht_zeitpunkt = p_vorzucht
	e.aussaat_zeitpunkt = p_aussaat
	e.ernte_zeitpunkt = p_ernte
	e.farbe = p_farbe
	e.abstand_cm = p_abstand
	return e
