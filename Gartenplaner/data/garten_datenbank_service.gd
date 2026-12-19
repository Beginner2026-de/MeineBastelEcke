class_name GartenDatenbankService
extends RefCounted
## Pflanzen-Datenbank: laden, speichern, Standard-Einträge und Pflanzenbilder.
##
## Die Datenbank liegt über den SaveManager in  user://garten_datenbank/pflanzen.tres
## (eigener Ordner, damit sie nicht in der Liste der Gartenpläne auftaucht).
## Sie ist die einzige Quelle für Pflanzen und Beziehungen: hier wird nichts nachgetragen.

const DB_APP_NAME: String = "garten_datenbank"
const DB_DATEI_NAME: String = "pflanzen"
const BILDER_DIR: String = "user://garten_bilder/"
const EIGENE_SVG_ORDNER: String = "res://Gartenplaner/assets/pflanzen/"

static var _bild_cache: Dictionary = {}
static var _runde_bilder_cache: Dictionary = {}


# --- Laden & Speichern ---

static func lade_datenbank() -> PflanzenDatenbank:
	var pfad: String = SaveManager.pfad_von(DB_APP_NAME, DB_DATEI_NAME)
	if not FileAccess.file_exists(pfad):
		Loggie.info("Keine Pflanzen-Datenbank gefunden – Standard-Datenbank wird angelegt")
		return _lege_standard_an()

	var db: PflanzenDatenbank = SaveManager.laden(pfad) as PflanzenDatenbank
	if db == null:
		# Defekte Datei nicht überschreiben, sondern zur Seite legen
		_sichere_datei(pfad, "pflanzen_defekt")
		Loggie.error("Pflanzen-Datenbank unlesbar, gesichert als pflanzen_defekt.tres")
		return _lege_standard_an()

	if db.version < PflanzenDatenbank.AKTUELLE_VERSION:
		_sichere_datei(pfad, "pflanzen_backup_v%d" % db.version)
		var bericht: String = PflanzenMigration.migriere(db, erstelle_standard_datenbank())
		Loggie.notice("Pflanzen-Datenbank migriert: ", bericht)
		speichere_datenbank(db)
	return db


static func speichere_datenbank(db: PflanzenDatenbank) -> Error:
	return SaveManager.speichern(db, DB_APP_NAME, DB_DATEI_NAME)


static func _lege_standard_an() -> PflanzenDatenbank:
	var db: PflanzenDatenbank = erstelle_standard_datenbank()
	speichere_datenbank(db)
	return db


static func _sichere_datei(pfad: String, neuer_name: String) -> void:
	var ziel: String = SaveManager.pfad_von(DB_APP_NAME, neuer_name)
	var err: Error = DirAccess.copy_absolute(ProjectSettings.globalize_path(pfad), ProjectSettings.globalize_path(ziel))
	if err != OK:
		Loggie.warn("Sicherungskopie fehlgeschlagen: ", ziel, " – ", error_string(err))


static func generiere_id(praefix: String = "pflanze") -> String:
	var zeit_ms: int = int(Time.get_unix_time_from_system() * 1000.0)
	var zufall: int = randi() % 99999
	return "%s_%d_%d" % [praefix, zeit_ms, zufall]


# --- Bilder ---

## Kopiert ein Bild von der Festplatte nach user://garten_bilder/ und gibt den neuen Pfad zurück.
static func importiere_bild(quell_pfad: String) -> String:
	if quell_pfad.is_empty():
		return ""
	if quell_pfad.begins_with("res://") or quell_pfad.begins_with("user://"):
		return quell_pfad
	var dir_err: Error = DirAccess.make_dir_recursive_absolute(BILDER_DIR)
	if dir_err != OK:
		Loggie.warn("Konnte Bilder-Ordner nicht erstellen: ", error_string(dir_err))
		return quell_pfad
	var ext: String = quell_pfad.get_extension().to_lower()
	if ext.is_empty():
		ext = "png"
	var ziel_pfad: String = BILDER_DIR + generiere_id("bild") + "." + ext
	var copy_err: Error = DirAccess.copy_absolute(quell_pfad, ziel_pfad)
	if copy_err != OK:
		Loggie.warn("Konnte Bild nicht kopieren: ", quell_pfad, " – ", error_string(copy_err))
		return quell_pfad
	Loggie.info("Bild importiert: ", ziel_pfad)
	cache_leeren(ziel_pfad)
	return ziel_pfad


static func lade_textur(bild_pfad: String) -> Texture2D:
	if bild_pfad.is_empty():
		return null
	if _bild_cache.has(bild_pfad):
		return _bild_cache[bild_pfad] as Texture2D

	var tex: Texture2D = null
	if bild_pfad.begins_with("res://") and ResourceLoader.exists(bild_pfad):
		tex = ResourceLoader.load(bild_pfad) as Texture2D
	if tex == null:
		tex = _lade_image_texture(ProjectSettings.globalize_path(bild_pfad))
	if tex == null:
		Loggie.warn("Bild nicht gefunden: ", bild_pfad)
	# Auch "nicht gefunden" merken, damit nicht bei jedem Zeichnen neu gesucht wird
	_bild_cache[bild_pfad] = tex
	return tex


## Wie lade_textur(), aber kreisrund zugeschnitten (für die Pflanzen-Symbole im Beet).
static func lade_runde_textur(bild_pfad: String) -> Texture2D:
	if bild_pfad.is_empty():
		return null
	if _runde_bilder_cache.has(bild_pfad):
		return _runde_bilder_cache[bild_pfad] as Texture2D
	var basis: Texture2D = lade_textur(bild_pfad)
	if basis == null:
		return null
	var rund: Texture2D = basis
	# Die mitgelieferten SVGs sind bereits rund
	if not bild_pfad.begins_with(EIGENE_SVG_ORDNER):
		rund = _schneide_rund(basis)
	_runde_bilder_cache[bild_pfad] = rund
	return rund


static func cache_leeren(bild_pfad: String = "") -> void:
	if bild_pfad.is_empty():
		_bild_cache.clear()
		_runde_bilder_cache.clear()
	else:
		_bild_cache.erase(bild_pfad)
		_runde_bilder_cache.erase(bild_pfad)


static func _lade_image_texture(abs_path: String) -> Texture2D:
	if not FileAccess.file_exists(abs_path):
		return null
	var img: Image = Image.new()
	if img.load(abs_path) != OK or img.is_empty():
		return null
	return ImageTexture.create_from_image(img)


static func _schneide_rund(basis: Texture2D) -> Texture2D:
	var img: Image = basis.get_image()
	if img == null or img.is_empty():
		return basis
	var groesse: int = 128
	var kopie: Image = img.duplicate() as Image
	kopie.convert(Image.FORMAT_RGBA8)
	var seite: int = mini(kopie.get_width(), kopie.get_height())
	var start: Vector2i = Vector2i(Vector2(kopie.get_width() - seite, kopie.get_height() - seite) * 0.5)
	var quadrat: Image = kopie.get_region(Rect2i(start, Vector2i(seite, seite)))
	quadrat.resize(groesse, groesse, Image.INTERPOLATE_BILINEAR)

	var radius: float = float(groesse) * 0.5
	for py: int in range(groesse):
		for px: int in range(groesse):
			var abstand: float = Vector2(float(px) + 0.5 - radius, float(py) + 0.5 - radius).length()
			if abstand <= radius - 2.0:
				continue
			var farbe: Color = quadrat.get_pixel(px, py)
			# Außen transparent, am Rand weich ausblenden
			farbe.a *= clampf((radius - 0.5 - abstand) / 1.5, 0.0, 1.0)
			quadrat.set_pixel(px, py, farbe)
	return ImageTexture.create_from_image(quadrat)


# --- Standard-Datenbank ---
# Wird nur beim allerersten Start angelegt. Danach ist allein die gespeicherte Datei maßgeblich.

static func erstelle_standard_datenbank() -> PflanzenDatenbank:
	var db: PflanzenDatenbank = PflanzenDatenbank.new()
	db.version = PflanzenDatenbank.AKTUELLE_VERSION
	_fuege_standard_pflanzen_hinzu(db)
	_fuege_standard_beziehungen_hinzu(db)
	return db


static func _fuege_standard_pflanzen_hinzu(db: PflanzenDatenbank) -> void:
	_p(db, "tomate", "Tomate", "Nachtschattengewächse", "Sonniger Starkzehrer mit rankendem Wuchs. Regelmäßig ausgeizen, von unten gießen und die Blätter möglichst trocken halten.")
	_standort(db, PflanzeEintrag.Licht.VOLLSONNE, PflanzeEintrag.Wasser.HOCH, PflanzeEintrag.Naehrstoff.STARK, 20, 25, true)
	_zeiten(db, [2, 3], [5], [7, 8, 9, 10], Color("#e04b3e"), 50.0)

	_p(db, "basilikum", "Basilikum", "Lippenblütler", "Aromatisches Küchenkraut für warme, windgeschützte Plätze. Triebspitzen regelmäßig ernten fördert buschigen Wuchs.")
	_standort(db, PflanzeEintrag.Licht.SONNIG, PflanzeEintrag.Wasser.MITTEL, PflanzeEintrag.Naehrstoff.MITTEL, 18, 26, true)
	_zeiten(db, [3, 4], [5, 6], [6, 7, 8, 9], Color("#59be64"), 25.0)

	_p(db, "karotte", "Karotte", "Doldenblütler", "Mag lockere, steinfreie Erde ohne frischen Mist. Saatbett bis zur Keimung konstant feucht halten.")
	_standort(db, PflanzeEintrag.Licht.SONNIG, PflanzeEintrag.Wasser.MITTEL, PflanzeEintrag.Naehrstoff.MITTEL, 15, 20, false)
	_zeiten(db, [], [3, 4, 5, 6, 7], [6, 7, 8, 9, 10], Color("#f08529"), 15.0)

	_p(db, "salat", "Kopfsalat", "Korbblütler", "Schnellwachsender Klassiker für Frühbeet und Hochbeet. Nicht zu tief setzen, damit das Herz frei bleibt.")
	_standort(db, PflanzeEintrag.Licht.HALBSCHATTEN, PflanzeEintrag.Wasser.MITTEL, PflanzeEintrag.Naehrstoff.SCHWACH, 12, 18, false)
	_zeiten(db, [2, 3], [3, 4, 5, 6, 7, 8], [5, 6, 7, 8, 9, 10], Color("#84d45b"), 30.0)

	_p(db, "erdbeere", "Erdbeere", "Rosengewächse", "Mehrjährige Naschfrucht für sonnige Beete oder den Hochbeet-Rand. Strohmulch schützt die reifen Früchte vor Schmutz und Fäulnis.")
	_standort(db, PflanzeEintrag.Licht.VOLLSONNE, PflanzeEintrag.Wasser.MITTEL, PflanzeEintrag.Naehrstoff.MITTEL, 15, 22, false)
	_zeiten(db, [1, 2], [3, 4], [6, 7, 8], Color("#e63d5f"), 30.0)

	_p(db, "zucchini", "Zucchini", "Kürbisgewächse", "Ertragreicher Starkzehrer mit großem Platzbedarf. Früchte am besten jung bei 15–20 cm Länge laufend abernten.")
	_standort(db, PflanzeEintrag.Licht.HALBSCHATTEN, PflanzeEintrag.Wasser.HOCH, PflanzeEintrag.Naehrstoff.STARK, 18, 24, true)
	_zeiten(db, [4], [5, 6], [7, 8, 9], Color("#409c5a"), 80.0)

	_p(db, "radieschen", "Radieschen", "Kreuzblütler", "Ideal als schnelle Lückenfüller zwischen langsamer wachsenden Kulturen. Gleichmäßig gießen, sonst werden sie scharf oder holzig.")
	_standort(db, PflanzeEintrag.Licht.HALBSCHATTEN, PflanzeEintrag.Wasser.MITTEL, PflanzeEintrag.Naehrstoff.SCHWACH, 10, 20, false)
	_zeiten(db, [], [3, 4, 5, 6, 7, 8, 9], [4, 5, 6, 7, 8, 9, 10], Color("#e04a7d"), 12.0)

	_p(db, "paprika", "Paprika", "Nachtschattengewächse", "Wärmeliebendes Fruchtgemüse für sonnige, geschützte Lagen oder das Gewächshaus. Die erste Blüte (Königsblüte) kann ausgebrochen werden.")
	_standort(db, PflanzeEintrag.Licht.VOLLSONNE, PflanzeEintrag.Wasser.MITTEL, PflanzeEintrag.Naehrstoff.STARK, 22, 28, true)
	_zeiten(db, [2, 3], [5], [8, 9, 10], Color("#f0b526"), 45.0)

	_p(db, "zwiebel", "Zwiebel", "Lauchgewächse", "Luftiger, sonniger Platz sorgt dafür, dass das Laub rasch abtrocknet. Gegen Ende der Reifezeit nicht mehr gießen.")
	_standort(db, PflanzeEintrag.Licht.SONNIG, PflanzeEintrag.Wasser.GERING, PflanzeEintrag.Naehrstoff.MITTEL, 12, 22, false)
	_zeiten(db, [2], [3, 4], [7, 8, 9], Color("#d99443"), 15.0)

	_p(db, "knoblauch", "Knoblauch", "Lauchgewächse", "Sehr guter Gesundheitsschutz fürs ganze Beet. Staunässe unbedingt vermeiden, mag lockere, gut durchlässige Erde.")
	_standort(db, PflanzeEintrag.Licht.VOLLSONNE, PflanzeEintrag.Wasser.GERING, PflanzeEintrag.Naehrstoff.MITTEL, 12, 22, false)
	_zeiten(db, [], [3, 10, 11], [6, 7, 8], Color("#c9b4cf"), 15.0)

	_p(db, "buschbohne", "Buschbohne", "Hülsenfrüchtler", "Wertvolle Leguminose: Bindet Stickstoff im Boden und düngt damit ihre Nachbarn. Erst in warmen Boden säen.")
	_standort(db, PflanzeEintrag.Licht.HALBSCHATTEN, PflanzeEintrag.Wasser.MITTEL, PflanzeEintrag.Naehrstoff.SCHWACH, 18, 25, true)
	_zeiten(db, [4], [5, 6, 7], [7, 8, 9], Color("#50b059"), 35.0)

	_p(db, "gurke", "Gurke", "Kürbisgewächse", "Wärmeliebendes Fruchtgemüse mit hohem Wasserbedarf. Ideal mit lauwarmem Wasser direkt an der Wurzel gießen.")
	_standort(db, PflanzeEintrag.Licht.HALBSCHATTEN, PflanzeEintrag.Wasser.HOCH, PflanzeEintrag.Naehrstoff.STARK, 20, 28, true)
	_zeiten(db, [4], [5], [7, 8, 9], Color("#3da65d"), 60.0)

	_p(db, "ringelblume", "Ringelblume", "Korbblütler", "Die universelle Gesundheits- und Schutzpflanze für jedes Mischkultur-Beet. Lockt Schwebfliegen, Marienkäfer und Bienen an.")
	_standort(db, PflanzeEintrag.Licht.HALBSCHATTEN, PflanzeEintrag.Wasser.GERING, PflanzeEintrag.Naehrstoff.SCHWACH, 10, 26, false)
	_zeiten(db, [3, 4], [4, 5, 6], [6, 7, 8, 9, 10], Color("#f59c24"), 25.0)

	_p(db, "spinat", "Spinat", "Fuchsschwanzgewächse", "Unkomplizierter Bodendecker mit kurzer Kulturdauer. Hinterlässt eine lockere, krümelige Bodenstruktur für Nachfolgekulturen.")
	_standort(db, PflanzeEintrag.Licht.HALBSCHATTEN, PflanzeEintrag.Wasser.MITTEL, PflanzeEintrag.Naehrstoff.MITTEL, 8, 18, false)
	_zeiten(db, [], [3, 4, 5, 8, 9], [4, 5, 6, 9, 10, 11], Color("#3da35d"), 20.0)

	_p(db, "kartoffel", "Kartoffel", "Nachtschattengewächse", "Starkzehrer für lockeren, tiefgründigen Boden. Im März vorkeimen, nach dem Austrieb regelmäßig anhäufeln.")
	_standort(db, PflanzeEintrag.Licht.SONNIG, PflanzeEintrag.Wasser.MITTEL, PflanzeEintrag.Naehrstoff.STARK, 15, 20, true)
	_zeiten(db, [3], [4, 5], [6, 7, 8, 9], Color("#c9a15a"), 35.0)

	_p(db, "fenchel", "Fenchel", "Doldenblütler", "Knollenfenchel braucht gleichmäßige Feuchte, sonst schießt er. Hemmt viele Nachbarn, steht am besten etwas abseits.")
	_standort(db, PflanzeEintrag.Licht.SONNIG, PflanzeEintrag.Wasser.HOCH, PflanzeEintrag.Naehrstoff.MITTEL, 15, 22, true)
	_zeiten(db, [3, 4], [5, 6, 7], [7, 8, 9, 10], Color("#b8d98a"), 30.0)

	_p(db, "petersilie", "Petersilie", "Doldenblütler", "Zweijähriges Küchenkraut, keimt langsam (bis 4 Wochen). Jedes Jahr an einen neuen Platz säen.")
	_standort(db, PflanzeEintrag.Licht.HALBSCHATTEN, PflanzeEintrag.Wasser.MITTEL, PflanzeEintrag.Naehrstoff.MITTEL, 10, 22, false)
	_zeiten(db, [2, 3], [3, 4, 5, 6, 7, 8], [5, 6, 7, 8, 9, 10, 11], Color("#3fae4f"), 20.0)

	_p(db, "sellerie", "Sellerie", "Doldenblütler", "Knollensellerie braucht nährstoffreichen, feuchten Boden und eine lange Kulturzeit. Flach pflanzen, die Knolle soll herausschauen.")
	_standort(db, PflanzeEintrag.Licht.SONNIG, PflanzeEintrag.Wasser.HOCH, PflanzeEintrag.Naehrstoff.STARK, 15, 22, true)
	_zeiten(db, [2, 3], [5], [9, 10, 11], Color("#a7c96b"), 40.0)

	_p(db, "kohl", "Kohl", "Kreuzblütler", "Steht für Weißkohl, Rotkohl, Wirsing und Brokkoli. Starkzehrer, mag kalkhaltigen Boden und gleichmäßige Feuchte.")
	_standort(db, PflanzeEintrag.Licht.SONNIG, PflanzeEintrag.Wasser.HOCH, PflanzeEintrag.Naehrstoff.STARK, 12, 20, false)
	_zeiten(db, [3, 4], [4, 5, 6], [7, 8, 9, 10, 11], Color("#8fbf9f"), 50.0)

	_p(db, "erbse", "Erbse", "Hülsenfrüchtler", "Frühe Kultur für kühle Wochen. Bindet Stickstoff und braucht eine Rankhilfe. Nicht jedes Jahr am selben Platz anbauen.")
	_standort(db, PflanzeEintrag.Licht.SONNIG, PflanzeEintrag.Wasser.MITTEL, PflanzeEintrag.Naehrstoff.SCHWACH, 10, 18, false)
	_zeiten(db, [], [3, 4, 5], [6, 7, 8], Color("#7cc45a"), 10.0)

	_p(db, "salbei", "Salbei", "Lippenblütler", "Mehrjähriges Kraut für trockene, sonnige Plätze. Im Frühjahr zurückschneiden, Staunässe vermeiden.")
	_standort(db, PflanzeEintrag.Licht.VOLLSONNE, PflanzeEintrag.Wasser.GERING, PflanzeEintrag.Naehrstoff.SCHWACH, 15, 25, false)
	_zeiten(db, [3, 4], [4, 5], [5, 6, 7, 8, 9, 10], Color("#8fa89a"), 40.0)

	_p(db, "melisse", "Melisse", "Lippenblütler", "Mehrjährige Zitronenmelisse. Breitet sich stark aus und sät sich selbst aus, daher mit Abstand pflanzen.")
	_standort(db, PflanzeEintrag.Licht.HALBSCHATTEN, PflanzeEintrag.Wasser.MITTEL, PflanzeEintrag.Naehrstoff.SCHWACH, 12, 24, false)
	_zeiten(db, [3, 4], [4, 5], [5, 6, 7, 8, 9], Color("#9ad06a"), 40.0)

	_p(db, "mangold", "Mangold", "Fuchsschwanzgewächse", "Robustes Blattgemüse. Die äußeren Blätter laufend ernten, dann wächst er bis in den Herbst nach.")
	_standort(db, PflanzeEintrag.Licht.HALBSCHATTEN, PflanzeEintrag.Wasser.MITTEL, PflanzeEintrag.Naehrstoff.MITTEL, 10, 22, false)
	_zeiten(db, [3], [4, 5, 6, 7], [6, 7, 8, 9, 10, 11], Color("#d94c6a"), 30.0)

	_p(db, "rote_bete", "Rote Bete", "Fuchsschwanzgewächse", "Anspruchslose Knolle für lockeren Boden. Nach dem Auflaufen auf 10 cm vereinzeln.")
	_standort(db, PflanzeEintrag.Licht.SONNIG, PflanzeEintrag.Wasser.MITTEL, PflanzeEintrag.Naehrstoff.MITTEL, 12, 22, false)
	_zeiten(db, [], [4, 5, 6, 7], [7, 8, 9, 10], Color("#9c2a4f"), 15.0)


static func _fuege_standard_beziehungen_hinzu(db: PflanzenDatenbank) -> void:
	_b(db, "basilikum", "gurke", PflanzenBeziehung.Art.GUT, "Guter aromatischer Begleiter an warmen, feuchten Tagen.")
	_b(db, "basilikum", "melisse", PflanzenBeziehung.Art.SCHLECHT, "Wuchert stark und verdrängt das zartere Basilikum.")
	_b(db, "basilikum", "paprika", PflanzenBeziehung.Art.GUT, "Liebt denselben warmen, sonnigen Standort und hält Schädlinge auf Abstand.")
	_b(db, "basilikum", "ringelblume", PflanzenBeziehung.Art.GUT, "Lockt Bestäuber an und schützt den Boden rundherum.")
	_b(db, "basilikum", "salbei", PflanzenBeziehung.Art.SCHLECHT, "Starkes Aroma und sehr unterschiedliche Wasserbedürfnisse (Salbei mag es trocken).")
	_b(db, "basilikum", "tomate", PflanzenBeziehung.Art.GUT, "Klassiker: Der Duft hält Weiße Fliegen fern und soll das Aroma verbessern.")
	_b(db, "basilikum", "zucchini", PflanzenBeziehung.Art.GUT, "Fördert die Bestäubung durch Bienen und schützt vor Mehltau-Anfälligkeit.")
	_b(db, "buschbohne", "erdbeere", PflanzenBeziehung.Art.GUT, "Lockert den Boden und liefert dezent Stickstoff.")
	_b(db, "buschbohne", "fenchel", PflanzenBeziehung.Art.SCHLECHT, "Hemmt das Wachstum der Bohnen im Wurzelbereich.")
	_b(db, "buschbohne", "gurke", PflanzenBeziehung.Art.GUT, "Buschbohne liefert Stickstoff, den der Starkzehrer Gurke dringend braucht.")
	_b(db, "buschbohne", "karotte", PflanzenBeziehung.Art.GUT, "Lockert den Boden und liefert wertvollen Stickstoff.")
	_b(db, "buschbohne", "knoblauch", PflanzenBeziehung.Art.SCHLECHT, "Lauchgewächse und Hülsenfrüchte unbedingt räumlich trennen!")
	_b(db, "buschbohne", "radieschen", PflanzenBeziehung.Art.GUT, "Harmonische Nutzung ohne Wurzelkonkurrenz.")
	_b(db, "buschbohne", "ringelblume", PflanzenBeziehung.Art.GUT, "Lockt Nützlinge gegen die Schwarze Bohnenlaus an.")
	_b(db, "buschbohne", "salat", PflanzenBeziehung.Art.GUT, "Spendet im Hochsommer leichten Schatten gegen schnelles Schießen.")
	_b(db, "buschbohne", "spinat", PflanzenBeziehung.Art.GUT, "Gute Bodenbedeckung ohne Nährstoffkonkurrenz.")
	_b(db, "buschbohne", "zucchini", PflanzenBeziehung.Art.GUT, "Bindet Stickstoff im Boden, den der Starkzehrer Zucchini direkt nutzt.")
	_b(db, "buschbohne", "zwiebel", PflanzenBeziehung.Art.SCHLECHT, "Wurzelausscheidungen der Zwiebel hemmen Buschbohnen deutlich!")
	_b(db, "erbse", "knoblauch", PflanzenBeziehung.Art.SCHLECHT, "Hülsenfrüchte vertragen keine Lauchgewächse in der Nähe.")
	_b(db, "erbse", "zwiebel", PflanzenBeziehung.Art.SCHLECHT, "Wie bei Bohnen: starke Unverträglichkeit mit Hülsenfrüchten.")
	_b(db, "erdbeere", "knoblauch", PflanzenBeziehung.Art.GUT, "Bester Schutzpartner gegen Grauschimmel und Pilzkrankheiten.")
	_b(db, "erdbeere", "kohl", PflanzenBeziehung.Art.SCHLECHT, "Starke Nährstoffkonkurrenz – Erdbeeren bleiben kleiner und tragen weniger.")
	_b(db, "erdbeere", "radieschen", PflanzenBeziehung.Art.GUT, "Schnelle Nebenkultur vor dem dichten Erdbeerwachstum.")
	_b(db, "erdbeere", "ringelblume", PflanzenBeziehung.Art.GUT, "Lockt Bestäuber für reichen Fruchtansatz an.")
	_b(db, "erdbeere", "salat", PflanzenBeziehung.Art.GUT, "Hält die Erde unter den Erdbeeren schattig und feucht.")
	_b(db, "erdbeere", "spinat", PflanzenBeziehung.Art.GUT, "Guter Bodendecker, gibt im Herbst/Frühjahr gute Bodenstruktur.")
	_b(db, "erdbeere", "zwiebel", PflanzenBeziehung.Art.GUT, "Ätherische Öle halten Pilzsporen und Schädlinge zuverlässig fern.")
	_b(db, "fenchel", "paprika", PflanzenBeziehung.Art.SCHLECHT, "Wurzelausscheidungen hemmen das Wachstum deutlich.")
	_b(db, "fenchel", "tomate", PflanzenBeziehung.Art.SCHLECHT, "Wurzelausscheidungen des Fenchels hemmen Tomaten deutlich.")
	_b(db, "gurke", "knoblauch", PflanzenBeziehung.Art.GUT, "Schützt vor Mehltau und verwirrt Blattläuse.")
	_b(db, "gurke", "paprika", PflanzenBeziehung.Art.SCHLECHT, "Unterschiedlicher Luftfeuchtebedarf & starke Nährstoffkonkurrenz.")
	_b(db, "gurke", "radieschen", PflanzenBeziehung.Art.SCHLECHT, "Können sich im flachen Wurzelbereich gegenseitig behindern.")
	_b(db, "gurke", "ringelblume", PflanzenBeziehung.Art.GUT, "Lockt Bestäuber und natürliche Blattlaus-Fressfeinde an.")
	_b(db, "gurke", "salat", PflanzenBeziehung.Art.GUT, "Ideale schnelle Vorkultur oder Unterpflanzung.")
	_b(db, "gurke", "spinat", PflanzenBeziehung.Art.GUT, "Schützt die Erde früh im Jahr als Vorkultur.")
	_b(db, "gurke", "tomate", PflanzenBeziehung.Art.SCHLECHT, "Starke Nährstoff- & Krankheitskonkurrenz – besser in getrennten Beeten.")
	_b(db, "gurke", "zucchini", PflanzenBeziehung.Art.SCHLECHT, "Gleiche Familie (Kürbisgewächse) – Risiko für Mehltau & Konkurrenz.")
	_b(db, "gurke", "zwiebel", PflanzenBeziehung.Art.GUT, "Duft verwirrt Schädlinge und beugt Pilzbefall vor.")
	_b(db, "karotte", "knoblauch", PflanzenBeziehung.Art.GUT, "Starker Duft schützt zuverlässig vor Wurzel- und Fliegenschädlingen.")
	_b(db, "karotte", "paprika", PflanzenBeziehung.Art.GUT, "Flachere/tiefere Bewurzelung ergänzt sich sehr gut im Beet.")
	_b(db, "karotte", "petersilie", PflanzenBeziehung.Art.SCHLECHT, "Gleiche Pflanzenfamilie (Doldenblütler) – Konkurrenz & gemeinsame Krankheiten.")
	_b(db, "karotte", "radieschen", PflanzenBeziehung.Art.GUT, "Markiert die Reihe früh und lockert den Boden für die langsamere Karotte.")
	_b(db, "karotte", "ringelblume", PflanzenBeziehung.Art.GUT, "Wurzeln vertreiben Bodennematoden, ideal für gesundes Wurzelgemüse.")
	_b(db, "karotte", "salat", PflanzenBeziehung.Art.GUT, "Flachwurzler nutzt die obere Schicht, Karotte wächst tief darunter.")
	_b(db, "karotte", "sellerie", PflanzenBeziehung.Art.SCHLECHT, "Doldenblütler ziehen dieselben Schädlinge (z. B. Möhrenfliege) an.")
	_b(db, "karotte", "spinat", PflanzenBeziehung.Art.GUT, "Geringe Konkurrenz und gute Bodenpflege.")
	_b(db, "karotte", "tomate", PflanzenBeziehung.Art.GUT, "Nutzt andere Wurzeltiefen als Tomaten – keine direkte Konkurrenz im Boden.")
	_b(db, "karotte", "zucchini", PflanzenBeziehung.Art.GUT, "Niedrige Randkultur, die kaum Platz wegnimmt.")
	_b(db, "karotte", "zwiebel", PflanzenBeziehung.Art.GUT, "Traumpaar: Zwiebeln vertreiben die Möhrenfliege, Möhren die Zwiebelfliege.")
	_b(db, "kartoffel", "paprika", PflanzenBeziehung.Art.SCHLECHT, "Gleiche Familie (Nachtschattengewächse) – Risiko für Pilzkrankheiten.")
	_b(db, "kartoffel", "tomate", PflanzenBeziehung.Art.SCHLECHT, "Beide sind Nachtschattengewächse: extrem hohe Gefahr von Kraut- und Braunfäule.")
	_b(db, "kartoffel", "zucchini", PflanzenBeziehung.Art.SCHLECHT, "Sehr starke Konkurrenz um Raum und Bodennährstoffe.")
	_b(db, "knoblauch", "ringelblume", PflanzenBeziehung.Art.GUT, "Perfektes Gesundheits-Duo im Mischkultur-Beet.")
	_b(db, "knoblauch", "salat", PflanzenBeziehung.Art.GUT, "Hilft Pilzbefall und Schädlinge am Salat zu reduzieren.")
	_b(db, "knoblauch", "spinat", PflanzenBeziehung.Art.GUT, "Kurze Kulturzeit, verträgt sich hervorragend.")
	_b(db, "knoblauch", "tomate", PflanzenBeziehung.Art.GUT, "Ätherische Öle wirken vorbeugend gegen Pilzkrankheiten.")
	_b(db, "knoblauch", "zucchini", PflanzenBeziehung.Art.GUT, "Hilft gegen Mehltau und andere Pilzerkrankungen.")
	_b(db, "kohl", "radieschen", PflanzenBeziehung.Art.SCHLECHT, "Ziehen gemeinsame Schädlinge wie den Erdfloh an.")
	_b(db, "mangold", "spinat", PflanzenBeziehung.Art.SCHLECHT, "Gleiche Familie (Gänsefußgewächse) – gemeinsame Krankheiten & Nährstoffe.")
	_b(db, "paprika", "ringelblume", PflanzenBeziehung.Art.GUT, "Lockt Nützlinge gegen Blattläuse an.")
	_b(db, "paprika", "spinat", PflanzenBeziehung.Art.GUT, "Guter Bodendecker, solange die Paprika noch klein ist.")
	_b(db, "paprika", "tomate", PflanzenBeziehung.Art.GUT, "Teilt ähnliche Wärme- & Sonnenansprüche (auf ausreichend Luftzug achten).")
	_b(db, "paprika", "zwiebel", PflanzenBeziehung.Art.GUT, "Schützt die Paprika vorbeugend vor Pilzbefall.")
	_b(db, "petersilie", "salat", PflanzenBeziehung.Art.SCHLECHT, "Kann das Wachstum von Salat im selben Beet leicht hemmen.")
	_b(db, "radieschen", "ringelblume", PflanzenBeziehung.Art.GUT, "Hält Erdflöhe und Bodenschädlinge in Schach.")
	_b(db, "radieschen", "salat", PflanzenBeziehung.Art.GUT, "Beide wachsen schnell und nutzen den Platz optimal ohne Konkurrenz.")
	_b(db, "radieschen", "spinat", PflanzenBeziehung.Art.GUT, "Ähnliches kühles Klima – super für Frühjahrs- und Herbstbeete.")
	_b(db, "radieschen", "tomate", PflanzenBeziehung.Art.GUT, "Schnelle Vorkultur am Fuß der Tomatenpflanzen.")
	_b(db, "ringelblume", "salat", PflanzenBeziehung.Art.GUT, "Hält Bodenlebewesen gesund und lockt Nützlinge an.")
	_b(db, "ringelblume", "spinat", PflanzenBeziehung.Art.GUT, "Ergänzt sich ohne jede Konkurrenz.")
	_b(db, "ringelblume", "tomate", PflanzenBeziehung.Art.GUT, "Vertreibt schädliche Nematoden und lockt Nützlinge gegen Blattläuse an.")
	_b(db, "ringelblume", "zucchini", PflanzenBeziehung.Art.GUT, "Fördert Insektenbestäubung für deutlich mehr Zucchini-Früchte.")
	_b(db, "ringelblume", "zwiebel", PflanzenBeziehung.Art.GUT, "Schützt den Boden vor schädlichen Nematoden.")
	_b(db, "rote_bete", "spinat", PflanzenBeziehung.Art.SCHLECHT, "Gleiche Familie (Gänsefußgewächse) – besser nicht direkt kombinieren.")
	_b(db, "salat", "sellerie", PflanzenBeziehung.Art.SCHLECHT, "Ungünstige Nährstoff- und Duftkonkurrenz.")
	_b(db, "salat", "spinat", PflanzenBeziehung.Art.GUT, "Harmonisches Blattgemüse-Team für kühle Wochen.")
	_b(db, "salat", "tomate", PflanzenBeziehung.Art.GUT, "Flachwurzler bedeckt den Boden und hält ihn feucht & kühl.")
	_b(db, "salat", "zwiebel", PflanzenBeziehung.Art.GUT, "Schützt vor Blattläusen und nutzt wenig Schattenfläche.")
	_b(db, "spinat", "tomate", PflanzenBeziehung.Art.GUT, "Schnelle Unter-/Zwischenkultur, lockert den Boden ohne Nährstoffdruck.")
	_b(db, "spinat", "zucchini", PflanzenBeziehung.Art.GUT, "Perfekte schnelle Vor- oder Randkultur im Frühjahr.")
	_b(db, "spinat", "zwiebel", PflanzenBeziehung.Art.GUT, "Unkomplizierte Zwischenfrucht mit kurzer Kulturdauer.")
	_b(db, "tomate", "zucchini", PflanzenBeziehung.Art.SCHLECHT, "Beide sind starke Nährstoff- & Platzverbraucher – besser trennen.")
	_b(db, "tomate", "zwiebel", PflanzenBeziehung.Art.GUT, "Hilft durch ihren Duft Schädlinge zu verwirren.")
	_b(db, "zucchini", "zwiebel", PflanzenBeziehung.Art.GUT, "Wehrt Schädlinge durch ihren Duft ab und beansprucht wenig Fläche.")
	_b(db, "buschbohne", "erbse", PflanzenBeziehung.Art.SCHLECHT, "Beide sind Hülsenfrüchte: gleiche Schädlinge und Bodenmüdigkeit.")
	_b(db, "buschbohne", "kartoffel", PflanzenBeziehung.Art.GUT, "Bohnen liefern Stickstoff, die Kartoffel lockert den Boden für die Bohnen.")
	_b(db, "buschbohne", "kohl", PflanzenBeziehung.Art.GUT, "Bohnen liefern Stickstoff für den Starkzehrer Kohl.")
	_b(db, "buschbohne", "mangold", PflanzenBeziehung.Art.GUT, "Bohnen liefern Stickstoff für den Mangold.")
	_b(db, "buschbohne", "rote_bete", PflanzenBeziehung.Art.GUT, "Bohnen liefern Stickstoff und lockern den Boden.")
	_b(db, "buschbohne", "sellerie", PflanzenBeziehung.Art.GUT, "Bohnen liefern Stickstoff für den Starkzehrer Sellerie.")
	_b(db, "erbse", "fenchel", PflanzenBeziehung.Art.GUT, "Erbsen liefern Stickstoff, Fenchel lockert den Boden.")
	_b(db, "erbse", "gurke", PflanzenBeziehung.Art.GUT, "Erbsen liefern Stickstoff für den Starkzehrer Gurke.")
	_b(db, "erbse", "karotte", PflanzenBeziehung.Art.GUT, "Erbsen liefern Stickstoff, Karotten lockern den Boden.")
	_b(db, "erbse", "kartoffel", PflanzenBeziehung.Art.NEUTRAL, "Verträgt sich, aber die Erbse wird vom dichten Kartoffelkraut leicht beschattet.")
	_b(db, "erbse", "radieschen", PflanzenBeziehung.Art.GUT, "Schnelle Radieschen nutzen den Platz, bevor die Erbsen ranken.")
	_b(db, "erbse", "salat", PflanzenBeziehung.Art.GUT, "Salat beschattet den Boden am Fuß der Erbsen.")
	_b(db, "erdbeere", "karotte", PflanzenBeziehung.Art.NEUTRAL, "Unproblematisch, keine besondere Wirkung aufeinander.")
	_b(db, "fenchel", "gurke", PflanzenBeziehung.Art.GUT, "Fenchel hält Blattläuse von den Gurken fern.")
	_b(db, "fenchel", "salat", PflanzenBeziehung.Art.GUT, "Flachwurzelnder Salat nutzt die Lücken zwischen den Fenchelknollen.")
	_b(db, "fenchel", "salbei", PflanzenBeziehung.Art.GUT, "Salbei hält Schädlinge fern, beide mögen sonnige Plätze.")
	_b(db, "gurke", "kartoffel", PflanzenBeziehung.Art.SCHLECHT, "Gurken fördern bei Kartoffeln die Kraut- und Knollenfäule.")
	_b(db, "gurke", "salbei", PflanzenBeziehung.Art.SCHLECHT, "Salbei mag es trocken, Gurken brauchen viel Wasser.")
	_b(db, "karotte", "mangold", PflanzenBeziehung.Art.GUT, "Unterschiedliche Wurzeltiefen, kaum Konkurrenz.")
	_b(db, "karotte", "salbei", PflanzenBeziehung.Art.GUT, "Salbei vertreibt mit seinem Duft die Möhrenfliege.")
	_b(db, "kartoffel", "kohl", PflanzenBeziehung.Art.GUT, "Unterschiedliche Wurzelzonen, die Kartoffel lockert schwere Böden für den Kohl.")
	_b(db, "kartoffel", "ringelblume", PflanzenBeziehung.Art.GUT, "Ringelblumen halten Nematoden von den Knollen fern.")
	_b(db, "kartoffel", "sellerie", PflanzenBeziehung.Art.SCHLECHT, "Beide sind Starkzehrer und konkurrieren stark um Nährstoffe.")
	_b(db, "kartoffel", "spinat", PflanzenBeziehung.Art.GUT, "Spinat als Vorkultur bedeckt den Boden, bevor das Kartoffelkraut wächst.")
	_b(db, "knoblauch", "rote_bete", PflanzenBeziehung.Art.GUT, "Knoblauch beugt Pilzkrankheiten vor.")
	_b(db, "kohl", "mangold", PflanzenBeziehung.Art.GUT, "Unterschiedliche Wuchsform, keine Konkurrenz um Licht.")
	_b(db, "kohl", "rote_bete", PflanzenBeziehung.Art.GUT, "Gute Platzausnutzung ohne Nährstoffstreit.")
	_b(db, "kohl", "salat", PflanzenBeziehung.Art.GUT, "Salat hält Erdflöhe vom Kohl fern und nutzt die Fläche zwischen den Köpfen.")
	_b(db, "kohl", "salbei", PflanzenBeziehung.Art.GUT, "Salbei hält den Kohlweißling fern.")
	_b(db, "kohl", "sellerie", PflanzenBeziehung.Art.GUT, "Sellerie vertreibt mit seinem Duft den Kohlweißling.")
	_b(db, "kohl", "spinat", PflanzenBeziehung.Art.GUT, "Spinat als Vorkultur hält den Boden locker und schattig.")
	_b(db, "kohl", "tomate", PflanzenBeziehung.Art.GUT, "Der Tomatenduft hält den Kohlweißling fern.")
	_b(db, "kohl", "zwiebel", PflanzenBeziehung.Art.SCHLECHT, "Zwiebeln hemmen das Wachstum des Kohls.")
	_b(db, "mangold", "radieschen", PflanzenBeziehung.Art.GUT, "Radieschen sind geerntet, bevor der Mangold Platz braucht.")
	_b(db, "mangold", "rote_bete", PflanzenBeziehung.Art.SCHLECHT, "Gleiche Familie (Fuchsschwanzgewächse): gemeinsame Krankheiten.")
	_b(db, "mangold", "salat", PflanzenBeziehung.Art.GUT, "Salat bedeckt den Boden zwischen den Mangoldstauden.")
	_b(db, "melisse", "salbei", PflanzenBeziehung.Art.NEUTRAL, "Beide sind Kräuter für sonnige Plätze. Melisse wuchert, daher Abstand halten.")
	_b(db, "petersilie", "radieschen", PflanzenBeziehung.Art.GUT, "Petersilie soll Radieschen zarter machen und hält Erdflöhe fern.")
	_b(db, "petersilie", "tomate", PflanzenBeziehung.Art.GUT, "Petersilie gedeiht im Halbschatten der Tomaten und lockt Nützlinge an.")
	_b(db, "petersilie", "zwiebel", PflanzenBeziehung.Art.GUT, "Zwiebeln halten Schädlinge von der Petersilie fern.")
	_b(db, "rote_bete", "salat", PflanzenBeziehung.Art.GUT, "Salat nutzt die Lücken, bis die Knollen groß werden.")
	_b(db, "rote_bete", "zwiebel", PflanzenBeziehung.Art.GUT, "Zwiebeln halten Schädlinge von der Roten Bete fern.")
	_b(db, "sellerie", "tomate", PflanzenBeziehung.Art.GUT, "Tomaten halten Schädlinge vom Sellerie fern.")


# Kleine Bausteine, damit die Liste oben lesbar bleibt. _standort und _zeiten
# ergänzen immer die zuletzt mit _p angelegte Pflanze.

static func _p(db: PflanzenDatenbank, p_id: String, p_name: String, p_familie: String, p_text: String) -> void:
	var e: PflanzeEintrag = PflanzeEintrag.new()
	e.id = p_id
	e.pflanzen_name = p_name
	e.familie = p_familie
	e.beschreibung = p_text
	e.bild_pfad = EIGENE_SVG_ORDNER + p_id + ".svg"
	db.eintraege.append(e)


static func _standort(
	db: PflanzenDatenbank,
	p_licht: PflanzeEintrag.Licht,
	p_wasser: PflanzeEintrag.Wasser,
	p_naehrstoff: PflanzeEintrag.Naehrstoff,
	t_min: int,
	t_max: int,
	frost: bool
) -> void:
	var e: PflanzeEintrag = db.eintraege.back()
	e.licht = p_licht
	e.wasserbedarf = p_wasser
	e.naehrstoffbedarf = p_naehrstoff
	e.temperatur_min = t_min
	e.temperatur_max = t_max
	e.frostempfindlich = frost


static func _zeiten(db: PflanzenDatenbank, vorzucht: Array[int], aussaat: Array[int], ernte: Array[int], p_farbe: Color, abstand: float) -> void:
	var e: PflanzeEintrag = db.eintraege.back()
	e.vorzucht_monate = vorzucht
	e.aussaat_monate = aussaat
	e.ernte_monate = ernte
	e.farbe = p_farbe
	e.abstand_cm = abstand


static func _b(db: PflanzenDatenbank, id_1: String, id_2: String, art: PflanzenBeziehung.Art, grund: String) -> void:
	db.setze_beziehung(id_1, id_2, art, grund)
