class_name GartenDatenbankService
extends RefCounted
## Pflanzen-Datenbank: laden, speichern, Standard-Einträge und Pflanzenbilder.
## Die 60 ersten Pflanzen stehen unten, alle weiteren Pflanzen und der Deko-Katalog
## in PflanzenKatalog und DekoKatalog.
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
	PflanzenKatalog.fuege_neue_pflanzen_hinzu(db, EIGENE_SVG_ORDNER)
	_fuege_standard_beziehungen_hinzu(db)
	PflanzenKatalog.fuege_beziehungen_hinzu(db)
	db.deko_eintraege = DekoKatalog.erstelle_standard()
	PflanzenMigration.ergaenze_winterhaerte(db)
	PflanzenInvasiv.ergaenze(db)
	PflanzenWiki.ergaenze(db)
	return db


static func _fuege_standard_pflanzen_hinzu(db: PflanzenDatenbank) -> void:
	_p(db, "tomate", "Tomate", "Nachtschattengewächse", "Sonniger Starkzehrer mit rankendem Wuchs. Regelmäßig ausgeizen, von unten gießen und die Blätter möglichst trocken halten.")
	_standort(db, PflanzeEintrag.Licht.VOLLSONNE, PflanzeEintrag.Wasser.HOCH, PflanzeEintrag.Naehrstoff.STARK, 20, 25, true)
	_zeiten(db, [2, 3], [5], [7, 8, 9, 10], Color("#e04b3e"))

	_p(db, "basilikum", "Basilikum", "Lippenblütler", "Aromatisches Küchenkraut für warme, windgeschützte Plätze. Triebspitzen regelmäßig ernten fördert buschigen Wuchs.")
	_standort(db, PflanzeEintrag.Licht.SONNIG, PflanzeEintrag.Wasser.MITTEL, PflanzeEintrag.Naehrstoff.MITTEL, 18, 26, true)
	_zeiten(db, [3, 4], [5, 6], [6, 7, 8, 9], Color("#59be64"))

	_p(db, "karotte", "Karotte", "Doldenblütler", "Mag lockere, steinfreie Erde ohne frischen Mist. Saatbett bis zur Keimung konstant feucht halten.")
	_standort(db, PflanzeEintrag.Licht.SONNIG, PflanzeEintrag.Wasser.MITTEL, PflanzeEintrag.Naehrstoff.MITTEL, 15, 20, false)
	_zeiten(db, [], [3, 4, 5, 6, 7], [6, 7, 8, 9, 10], Color("#f08529"))

	_p(db, "salat", "Kopfsalat", "Korbblütler", "Schnellwachsender Klassiker für Frühbeet und Hochbeet. Nicht zu tief setzen, damit das Herz frei bleibt.")
	_standort(db, PflanzeEintrag.Licht.HALBSCHATTEN, PflanzeEintrag.Wasser.MITTEL, PflanzeEintrag.Naehrstoff.SCHWACH, 12, 18, false)
	_zeiten(db, [2, 3], [3, 4, 5, 6, 7, 8], [5, 6, 7, 8, 9, 10], Color("#84d45b"))

	_p(db, "erdbeere", "Erdbeere", "Rosengewächse", "Mehrjährige Naschfrucht für sonnige Beete oder den Hochbeet-Rand. Strohmulch schützt die reifen Früchte vor Schmutz und Fäulnis.", true)
	_standort(db, PflanzeEintrag.Licht.VOLLSONNE, PflanzeEintrag.Wasser.MITTEL, PflanzeEintrag.Naehrstoff.MITTEL, 15, 22, false)
	_zeiten(db, [1, 2], [3, 4, 7, 8], [6, 7, 8], Color("#e63d5f"))

	_p(db, "zucchini", "Zucchini", "Kürbisgewächse", "Ertragreicher Starkzehrer mit großem Platzbedarf. Früchte am besten jung bei 15–20 cm Länge laufend abernten.")
	_standort(db, PflanzeEintrag.Licht.SONNIG, PflanzeEintrag.Wasser.HOCH, PflanzeEintrag.Naehrstoff.STARK, 18, 24, true)
	_zeiten(db, [4], [5, 6], [7, 8, 9], Color("#409c5a"))

	_p(db, "radieschen", "Radieschen", "Kreuzblütler", "Ideal als schnelle Lückenfüller zwischen langsamer wachsenden Kulturen. Gleichmäßig gießen, sonst werden sie scharf oder holzig.")
	_standort(db, PflanzeEintrag.Licht.HALBSCHATTEN, PflanzeEintrag.Wasser.MITTEL, PflanzeEintrag.Naehrstoff.SCHWACH, 10, 20, false)
	_zeiten(db, [], [3, 4, 5, 6, 7, 8, 9], [4, 5, 6, 7, 8, 9, 10], Color("#e04a7d"))

	_p(db, "paprika", "Paprika", "Nachtschattengewächse", "Wärmeliebendes Fruchtgemüse für sonnige, geschützte Lagen oder das Gewächshaus. Die erste Blüte (Königsblüte) kann ausgebrochen werden.")
	_standort(db, PflanzeEintrag.Licht.VOLLSONNE, PflanzeEintrag.Wasser.MITTEL, PflanzeEintrag.Naehrstoff.STARK, 22, 28, true)
	_zeiten(db, [2, 3], [5], [8, 9, 10], Color("#f0b526"))

	_p(db, "zwiebel", "Zwiebel", "Lauchgewächse", "Luftiger, sonniger Platz sorgt dafür, dass das Laub rasch abtrocknet. Gegen Ende der Reifezeit nicht mehr gießen.")
	_standort(db, PflanzeEintrag.Licht.SONNIG, PflanzeEintrag.Wasser.GERING, PflanzeEintrag.Naehrstoff.MITTEL, 12, 22, false)
	_zeiten(db, [2], [3, 4], [7, 8, 9], Color("#d99443"))

	_p(db, "knoblauch", "Knoblauch", "Lauchgewächse", "Soll nach alter Gärtnerregel Pilzkrankheiten bei den Nachbarn vorbeugen. Staunässe unbedingt vermeiden, mag lockere, gut durchlässige Erde.")
	_standort(db, PflanzeEintrag.Licht.VOLLSONNE, PflanzeEintrag.Wasser.GERING, PflanzeEintrag.Naehrstoff.MITTEL, 12, 22, false)
	_zeiten(db, [], [3, 10, 11], [6, 7, 8], Color("#c9b4cf"))

	_p(db, "buschbohne", "Buschbohne", "Hülsenfrüchtler", "Wertvolle Leguminose: Bindet Stickstoff im Boden und düngt damit ihre Nachbarn. Erst in warmen Boden säen.")
	_standort(db, PflanzeEintrag.Licht.SONNIG, PflanzeEintrag.Wasser.MITTEL, PflanzeEintrag.Naehrstoff.SCHWACH, 18, 25, true)
	_zeiten(db, [4], [5, 6, 7], [7, 8, 9], Color("#50b059"))

	_p(db, "gurke", "Gurke", "Kürbisgewächse", "Wärmeliebendes Fruchtgemüse mit hohem Wasserbedarf. Ideal mit lauwarmem Wasser direkt an der Wurzel gießen.")
	_standort(db, PflanzeEintrag.Licht.SONNIG, PflanzeEintrag.Wasser.HOCH, PflanzeEintrag.Naehrstoff.STARK, 20, 28, true)
	_zeiten(db, [4], [5], [7, 8, 9], Color("#3da65d"))

	_p(db, "ringelblume", "Ringelblume", "Korbblütler", "Beliebte Begleitpflanze für jedes Mischkultur-Beet. Lockt Schwebfliegen, Marienkäfer und Bienen an.")
	_standort(db, PflanzeEintrag.Licht.HALBSCHATTEN, PflanzeEintrag.Wasser.GERING, PflanzeEintrag.Naehrstoff.SCHWACH, 10, 26, false)
	_zeiten(db, [3, 4], [4, 5, 6], [6, 7, 8, 9, 10], Color("#f59c24"))

	_p(db, "spinat", "Spinat", "Fuchsschwanzgewächse", "Unkomplizierter Bodendecker mit kurzer Kulturdauer. Hinterlässt eine lockere, krümelige Bodenstruktur für Nachfolgekulturen.")
	_standort(db, PflanzeEintrag.Licht.HALBSCHATTEN, PflanzeEintrag.Wasser.MITTEL, PflanzeEintrag.Naehrstoff.MITTEL, 8, 18, false)
	_zeiten(db, [], [3, 4, 5, 8, 9], [4, 5, 6, 9, 10, 11], Color("#3da35d"))

	_p(db, "kartoffel", "Kartoffel", "Nachtschattengewächse", "Starkzehrer für lockeren, tiefgründigen Boden. Im März vorkeimen, nach dem Austrieb regelmäßig anhäufeln.")
	_standort(db, PflanzeEintrag.Licht.SONNIG, PflanzeEintrag.Wasser.MITTEL, PflanzeEintrag.Naehrstoff.STARK, 15, 20, true)
	_zeiten(db, [3], [4, 5], [6, 7, 8, 9], Color("#c9a15a"))

	_p(db, "fenchel", "Fenchel", "Doldenblütler", "Knollenfenchel braucht gleichmäßige Feuchte, sonst schießt er. Hemmt viele Nachbarn, steht am besten etwas abseits.")
	_standort(db, PflanzeEintrag.Licht.SONNIG, PflanzeEintrag.Wasser.HOCH, PflanzeEintrag.Naehrstoff.MITTEL, 15, 22, true)
	_zeiten(db, [3, 4], [5, 6, 7], [7, 8, 9, 10], Color("#b8d98a"))

	_p(db, "petersilie", "Petersilie", "Doldenblütler", "Zweijähriges Küchenkraut, keimt langsam (bis 4 Wochen). Jedes Jahr an einen neuen Platz säen.")
	_standort(db, PflanzeEintrag.Licht.HALBSCHATTEN, PflanzeEintrag.Wasser.MITTEL, PflanzeEintrag.Naehrstoff.MITTEL, 10, 22, false)
	_zeiten(db, [2, 3], [3, 4, 5, 6, 7, 8], [5, 6, 7, 8, 9, 10, 11], Color("#3fae4f"))

	_p(db, "sellerie", "Sellerie", "Doldenblütler", "Knollensellerie braucht nährstoffreichen, feuchten Boden und eine lange Kulturzeit. Flach pflanzen, die Knolle soll herausschauen.")
	_standort(db, PflanzeEintrag.Licht.SONNIG, PflanzeEintrag.Wasser.HOCH, PflanzeEintrag.Naehrstoff.STARK, 15, 22, true)
	_zeiten(db, [2, 3], [5], [9, 10, 11], Color("#a7c96b"))

	_p(db, "kohl", "Kohl", "Kreuzblütler", "Steht für Weißkohl, Rotkohl und Wirsing. Starkzehrer, mag kalkhaltigen Boden und gleichmäßige Feuchte.")
	_standort(db, PflanzeEintrag.Licht.SONNIG, PflanzeEintrag.Wasser.HOCH, PflanzeEintrag.Naehrstoff.STARK, 12, 20, false)
	_zeiten(db, [3, 4], [4, 5, 6], [7, 8, 9, 10, 11], Color("#8fbf9f"))

	_p(db, "erbse", "Erbse", "Hülsenfrüchtler", "Frühe Kultur für kühle Wochen. Bindet Stickstoff und braucht eine Rankhilfe. Nicht jedes Jahr am selben Platz anbauen.")
	_standort(db, PflanzeEintrag.Licht.SONNIG, PflanzeEintrag.Wasser.MITTEL, PflanzeEintrag.Naehrstoff.SCHWACH, 10, 18, false)
	_zeiten(db, [], [3, 4, 5], [6, 7, 8], Color("#7cc45a"))

	_p(db, "salbei", "Salbei", "Lippenblütler", "Mehrjähriges Kraut für trockene, sonnige Plätze. Im Frühjahr zurückschneiden, Staunässe vermeiden.", true)
	_standort(db, PflanzeEintrag.Licht.VOLLSONNE, PflanzeEintrag.Wasser.GERING, PflanzeEintrag.Naehrstoff.SCHWACH, 15, 25, false)
	_zeiten(db, [3, 4], [4, 5], [5, 6, 7, 8, 9, 10], Color("#8fa89a"))

	_p(db, "melisse", "Melisse", "Lippenblütler", "Mehrjährige Zitronenmelisse. Breitet sich stark aus und sät sich selbst aus, daher mit Abstand pflanzen.", true)
	_standort(db, PflanzeEintrag.Licht.HALBSCHATTEN, PflanzeEintrag.Wasser.MITTEL, PflanzeEintrag.Naehrstoff.SCHWACH, 12, 24, false)
	_zeiten(db, [3, 4], [4, 5], [5, 6, 7, 8, 9], Color("#9ad06a"))

	_p(db, "mangold", "Mangold", "Fuchsschwanzgewächse", "Robustes Blattgemüse. Die äußeren Blätter laufend ernten, dann wächst er bis in den Herbst nach.")
	_standort(db, PflanzeEintrag.Licht.HALBSCHATTEN, PflanzeEintrag.Wasser.MITTEL, PflanzeEintrag.Naehrstoff.MITTEL, 10, 22, false)
	_zeiten(db, [3], [4, 5, 6, 7], [6, 7, 8, 9, 10, 11], Color("#d94c6a"))

	_p(db, "rote_bete", "Rote Bete", "Fuchsschwanzgewächse", "Anspruchslose Knolle für lockeren Boden. Nach dem Auflaufen auf 10 cm vereinzeln.")
	_standort(db, PflanzeEintrag.Licht.SONNIG, PflanzeEintrag.Wasser.MITTEL, PflanzeEintrag.Naehrstoff.MITTEL, 12, 22, false)
	_zeiten(db, [], [4, 5, 6, 7], [7, 8, 9, 10], Color("#9c2a4f"))


	# --- Ab Version 3 ---

	_p(db, "stangenbohne", "Stangenbohne", "Hülsenfrüchtler", "Rankt an Stangen bis 3 m hoch und trägt lange. Erst in warmen Boden säen, bei Trockenheit während der Blüte gießen.")
	_standort(db, PflanzeEintrag.Licht.SONNIG, PflanzeEintrag.Wasser.MITTEL, PflanzeEintrag.Naehrstoff.SCHWACH, 18, 25, true)
	_zeiten(db, [4], [5, 6], [7, 8, 9], Color("#3f9c47"))

	_p(db, "dicke_bohne", "Dicke Bohne", "Hülsenfrüchtler", "Robuste Puffbohne für kühle Wochen, verträgt leichten Frost. Triebspitzen nach der Blüte ausbrechen, das hält Blattläuse fern.")
	_standort(db, PflanzeEintrag.Licht.SONNIG, PflanzeEintrag.Wasser.MITTEL, PflanzeEintrag.Naehrstoff.SCHWACH, 10, 18, false)
	_zeiten(db, [], [2, 3, 4], [6, 7], Color("#6fa35a"))

	_p(db, "porree", "Porree", "Lauchgewächse", "Lauch tief in Pflanzlöcher setzen und anhäufeln, dann bleibt der Schaft lang und weiß. Winterporree kann bis ins Frühjahr stehen.")
	_standort(db, PflanzeEintrag.Licht.SONNIG, PflanzeEintrag.Wasser.MITTEL, PflanzeEintrag.Naehrstoff.STARK, 12, 22, false)
	_zeiten(db, [2, 3, 4], [5, 6, 7], [1, 2, 3, 8, 9, 10, 11, 12], Color("#7cbf6a"))

	_p(db, "kohlrabi", "Kohlrabi", "Kreuzblütler", "Schnelles Kohlgemüse. Gleichmäßig feucht halten, sonst platzen die Knollen. Nicht zu tief pflanzen.")
	_standort(db, PflanzeEintrag.Licht.SONNIG, PflanzeEintrag.Wasser.MITTEL, PflanzeEintrag.Naehrstoff.MITTEL, 12, 20, false)
	_zeiten(db, [2, 3, 4], [4, 5, 6, 7, 8], [5, 6, 7, 8, 9, 10], Color("#a8d08d"))

	_p(db, "brokkoli", "Brokkoli", "Kreuzblütler", "Den Hauptkopf ernten, solange die Knospen geschlossen sind. Danach wachsen kleinere Seitentriebe nach.")
	_standort(db, PflanzeEintrag.Licht.SONNIG, PflanzeEintrag.Wasser.HOCH, PflanzeEintrag.Naehrstoff.STARK, 12, 20, false)
	_zeiten(db, [3, 4, 5], [4, 5, 6, 7], [6, 7, 8, 9, 10], Color("#3f8f5a"))

	_p(db, "blumenkohl", "Blumenkohl", "Kreuzblütler", "Anspruchsvoller Starkzehrer. Die Blume mit eingeknickten Blättern vor Sonne schützen, dann bleibt sie weiß.")
	_standort(db, PflanzeEintrag.Licht.SONNIG, PflanzeEintrag.Wasser.HOCH, PflanzeEintrag.Naehrstoff.STARK, 12, 20, false)
	_zeiten(db, [2, 3, 4], [4, 5, 6, 7], [6, 7, 8, 9, 10], Color("#e9e4cc"))

	_p(db, "rosenkohl", "Rosenkohl", "Kreuzblütler", "Lange Kulturzeit. Die Röschen werden nach dem ersten Frost milder und süßer. Ernte von unten nach oben.")
	_standort(db, PflanzeEintrag.Licht.SONNIG, PflanzeEintrag.Wasser.MITTEL, PflanzeEintrag.Naehrstoff.STARK, 10, 18, false)
	_zeiten(db, [3, 4], [5, 6], [1, 2, 10, 11, 12], Color("#6f9e5a"))

	_p(db, "gruenkohl", "Grünkohl", "Kreuzblütler", "Winterhartes Blattgemüse. Erst nach Frost ernten, dann schmeckt er süßer. Die Blätter von unten nach oben pflücken.")
	_standort(db, PflanzeEintrag.Licht.SONNIG, PflanzeEintrag.Wasser.MITTEL, PflanzeEintrag.Naehrstoff.STARK, 8, 18, false)
	_zeiten(db, [4, 5], [5, 6, 7], [1, 2, 3, 11, 12], Color("#2f6e4a"))

	_p(db, "chinakohl", "Chinakohl", "Kreuzblütler", "Herbstkultur: erst ab Juli säen, sonst schießt er. Gleichmäßig feucht halten.")
	_standort(db, PflanzeEintrag.Licht.HALBSCHATTEN, PflanzeEintrag.Wasser.HOCH, PflanzeEintrag.Naehrstoff.MITTEL, 12, 20, false)
	_zeiten(db, [6, 7], [7, 8], [9, 10, 11], Color("#cfe3a6"))

	_p(db, "kuerbis", "Kürbis", "Kürbisgewächse", "Starkzehrer mit sehr großem Platzbedarf, gern auf dem Kompost. Reife Kürbisse klingen hohl und haben einen verholzten Stiel.")
	_standort(db, PflanzeEintrag.Licht.VOLLSONNE, PflanzeEintrag.Wasser.HOCH, PflanzeEintrag.Naehrstoff.STARK, 18, 28, true)
	_zeiten(db, [4, 5], [5, 6], [8, 9, 10], Color("#e8822a"))

	_p(db, "feldsalat", "Feldsalat", "Baldriangewächse", "Winterharter Salat für die kalte Jahreszeit. Ideal als Nachkultur auf abgeernteten Beeten.")
	_standort(db, PflanzeEintrag.Licht.HALBSCHATTEN, PflanzeEintrag.Wasser.MITTEL, PflanzeEintrag.Naehrstoff.SCHWACH, 5, 15, false)
	_zeiten(db, [], [8, 9, 10], [1, 2, 3, 10, 11, 12], Color("#5fae45"))

	_p(db, "rucola", "Rucola", "Kreuzblütler", "Würzige Rauke, wächst sehr schnell. Im Hochsommer schießt sie leicht, dann im Halbschatten säen.")
	_standort(db, PflanzeEintrag.Licht.HALBSCHATTEN, PflanzeEintrag.Wasser.MITTEL, PflanzeEintrag.Naehrstoff.SCHWACH, 10, 20, false)
	_zeiten(db, [], [3, 4, 5, 6, 7, 8, 9], [4, 5, 6, 7, 8, 9, 10], Color("#6ba84a"))

	_p(db, "pastinake", "Pastinake", "Doldenblütler", "Wurzelgemüse mit langer Kulturzeit, keimt langsam. Kann den Winter über im Boden bleiben und nach Bedarf geerntet werden.")
	_standort(db, PflanzeEintrag.Licht.SONNIG, PflanzeEintrag.Wasser.MITTEL, PflanzeEintrag.Naehrstoff.MITTEL, 10, 20, false)
	_zeiten(db, [], [3, 4, 5], [1, 2, 3, 9, 10, 11, 12], Color("#eadfb4"))

	_p(db, "rettich", "Rettich", "Kreuzblütler", "Gleichmäßig gießen, sonst wird er holzig und scharf. Sommerrettich schnell, Winterrettich ab Juli säen.")
	_standort(db, PflanzeEintrag.Licht.SONNIG, PflanzeEintrag.Wasser.MITTEL, PflanzeEintrag.Naehrstoff.MITTEL, 10, 20, false)
	_zeiten(db, [], [3, 4, 5, 6, 7, 8], [5, 6, 7, 8, 9, 10, 11], Color("#f0f0f0"))

	_p(db, "mais", "Zuckermais", "Süßgräser", "Im Block statt in einer Reihe pflanzen, damit der Wind die Kolben gut bestäubt. Erntereif, wenn die Fäden braun sind.")
	_standort(db, PflanzeEintrag.Licht.VOLLSONNE, PflanzeEintrag.Wasser.MITTEL, PflanzeEintrag.Naehrstoff.STARK, 18, 28, true)
	_zeiten(db, [4, 5], [5, 6], [8, 9, 10], Color("#f2c83a"))

	_p(db, "aubergine", "Aubergine", "Nachtschattengewächse", "Sehr wärmebedürftig, am besten im Gewächshaus oder an einer warmen Südwand. Früchte ernten, solange die Schale glänzt.")
	_standort(db, PflanzeEintrag.Licht.VOLLSONNE, PflanzeEintrag.Wasser.MITTEL, PflanzeEintrag.Naehrstoff.STARK, 22, 30, true)
	_zeiten(db, [2, 3], [5, 6], [7, 8, 9, 10], Color("#6a3c8a"))

	_p(db, "endivie", "Endivie", "Korbblütler", "Herbstsalat mit leicht bitterem Geschmack. Verträgt leichten Frost, die Herzen kurz vor der Ernte zusammenbinden.")
	_standort(db, PflanzeEintrag.Licht.SONNIG, PflanzeEintrag.Wasser.MITTEL, PflanzeEintrag.Naehrstoff.MITTEL, 10, 20, false)
	_zeiten(db, [6, 7], [7, 8], [9, 10, 11], Color("#b9d66a"))

	_p(db, "schwarzwurzel", "Schwarzwurzel", "Korbblütler", "„Winterspargel“: tiefe, lange Wurzeln, braucht tiefgründigen, steinfreien Boden. Ernte ab Oktober über den Winter.")
	_standort(db, PflanzeEintrag.Licht.SONNIG, PflanzeEintrag.Wasser.MITTEL, PflanzeEintrag.Naehrstoff.MITTEL, 10, 20, false)
	_zeiten(db, [], [3, 4], [1, 2, 3, 10, 11, 12], Color("#3a3030"))

	_p(db, "meerrettich", "Meerrettich", "Kreuzblütler", "Mehrjährig und sehr wuchsfreudig. Am besten in einen eigenen Bereich oder einen eingegrabenen Eimer setzen, sonst wuchert er.", true)
	_standort(db, PflanzeEintrag.Licht.SONNIG, PflanzeEintrag.Wasser.MITTEL, PflanzeEintrag.Naehrstoff.STARK, 10, 22, false)
	_zeiten(db, [], [3, 4], [10, 11, 12], Color("#d9c79a"))

	_p(db, "rhabarber", "Rhabarber", "Knöterichgewächse", "Mehrjährige Staude, bleibt rund 10 Jahre am Platz. Im ersten Jahr nicht ernten und nach dem Johannistag (24. Juni) nicht mehr.", true)
	_standort(db, PflanzeEintrag.Licht.HALBSCHATTEN, PflanzeEintrag.Wasser.HOCH, PflanzeEintrag.Naehrstoff.STARK, 10, 22, false)
	_zeiten(db, [], [3, 4, 9, 10], [4, 5, 6], Color("#c8364a"))

	_p(db, "spargel", "Spargel", "Spargelgewächse", "Mehrjährige Dauerkultur, Ernte erst ab dem dritten Jahr. Grünspargel ist einfacher als Bleichspargel, der angehäufelt wird.", true)
	_standort(db, PflanzeEintrag.Licht.VOLLSONNE, PflanzeEintrag.Wasser.MITTEL, PflanzeEintrag.Naehrstoff.STARK, 15, 25, false)
	_zeiten(db, [], [4, 5], [4, 5, 6], Color("#a6c46a"))

	_p(db, "schnittlauch", "Schnittlauch", "Lauchgewächse", "Mehrjähriges Kraut, treibt jedes Frühjahr neu aus. Regelmäßig schneiden, alle paar Jahre teilen.", true)
	_standort(db, PflanzeEintrag.Licht.HALBSCHATTEN, PflanzeEintrag.Wasser.MITTEL, PflanzeEintrag.Naehrstoff.MITTEL, 10, 22, false)
	_zeiten(db, [2, 3], [3, 4, 5], [3, 4, 5, 6, 7, 8, 9, 10], Color("#6db85c"))

	_p(db, "dill", "Dill", "Doldenblütler", "Direkt ins Beet säen, er verträgt das Umpflanzen schlecht. Mehrmals im Abstand von einigen Wochen nachsäen.")
	_standort(db, PflanzeEintrag.Licht.SONNIG, PflanzeEintrag.Wasser.MITTEL, PflanzeEintrag.Naehrstoff.SCHWACH, 12, 24, false)
	_zeiten(db, [], [4, 5, 6, 7], [6, 7, 8, 9], Color("#c8c94a"))

	_p(db, "thymian", "Thymian", "Lippenblütler", "Mehrjähriger Halbstrauch für sonnige, trockene und magere Plätze. Nach der Blüte zurückschneiden.", true)
	_standort(db, PflanzeEintrag.Licht.VOLLSONNE, PflanzeEintrag.Wasser.GERING, PflanzeEintrag.Naehrstoff.SCHWACH, 15, 28, false)
	_zeiten(db, [3, 4], [5], [5, 6, 7, 8, 9, 10], Color("#8aa06a"))

	_p(db, "rosmarin", "Rosmarin", "Lippenblütler", "Mediterraner Strauch, in rauen Lagen nicht sicher winterhart. Im Topf hell und kühl überwintern.", true)
	_standort(db, PflanzeEintrag.Licht.VOLLSONNE, PflanzeEintrag.Wasser.GERING, PflanzeEintrag.Naehrstoff.SCHWACH, 15, 30, false)
	_zeiten(db, [3], [5], [4, 5, 6, 7, 8, 9, 10], Color("#6e8c7a"))

	_p(db, "oregano", "Oregano", "Lippenblütler", "Mehrjähriges Kraut (Dost), am aromatischsten auf magerem, trockenem Boden. Zur Blüte ernten.", true)
	_standort(db, PflanzeEintrag.Licht.VOLLSONNE, PflanzeEintrag.Wasser.GERING, PflanzeEintrag.Naehrstoff.SCHWACH, 15, 28, false)
	_zeiten(db, [3, 4], [5], [6, 7, 8, 9], Color("#7fa65a"))

	_p(db, "minze", "Minze", "Lippenblütler", "Mehrjährig und stark wuchernd. Mit einer Wurzelsperre oder im Topf pflanzen.", true)
	_standort(db, PflanzeEintrag.Licht.HALBSCHATTEN, PflanzeEintrag.Wasser.HOCH, PflanzeEintrag.Naehrstoff.MITTEL, 12, 25, false)
	_zeiten(db, [3], [4, 5], [5, 6, 7, 8, 9], Color("#4cbf7a"))

	_p(db, "koriander", "Koriander", "Doldenblütler", "Blätter und Samen sind essbar. Schießt bei Hitze schnell, daher alle paar Wochen nachsäen.")
	_standort(db, PflanzeEintrag.Licht.SONNIG, PflanzeEintrag.Wasser.MITTEL, PflanzeEintrag.Naehrstoff.SCHWACH, 12, 22, false)
	_zeiten(db, [], [4, 5, 6, 7, 8], [5, 6, 7, 8, 9], Color("#7ec85a"))

	_p(db, "bohnenkraut", "Bohnenkraut", "Lippenblütler", "Einjähriges Sommerbohnenkraut, der klassische Partner der Bohnen im Beet und im Kochtopf.")
	_standort(db, PflanzeEintrag.Licht.VOLLSONNE, PflanzeEintrag.Wasser.GERING, PflanzeEintrag.Naehrstoff.SCHWACH, 15, 25, true)
	_zeiten(db, [3, 4], [5], [6, 7, 8, 9], Color("#8fae6a"))

	_p(db, "kerbel", "Kerbel", "Doldenblütler", "Zartes Frühjahrs- und Herbstkraut mit Anisaroma. Im Sommer schießt er schnell, dann im Halbschatten säen.")
	_standort(db, PflanzeEintrag.Licht.HALBSCHATTEN, PflanzeEintrag.Wasser.MITTEL, PflanzeEintrag.Naehrstoff.SCHWACH, 8, 18, false)
	_zeiten(db, [], [3, 4, 5, 8, 9], [4, 5, 6, 9, 10], Color("#9ad48a"))

	_p(db, "liebstoeckel", "Liebstöckel", "Doldenblütler", "„Maggikraut“: mehrjährig und bis 2 m hoch. Eine Pflanze reicht für die ganze Familie, am besten am Beetrand.", true)
	_standort(db, PflanzeEintrag.Licht.HALBSCHATTEN, PflanzeEintrag.Wasser.HOCH, PflanzeEintrag.Naehrstoff.STARK, 10, 22, false)
	_zeiten(db, [3, 4], [5], [5, 6, 7, 8, 9, 10], Color("#5c9e4a"))

	_p(db, "borretsch", "Borretsch", "Raublattgewächse", "Gurkenkraut mit blauen, essbaren Blüten. Bienenmagnet, sät sich gern selbst aus.")
	_standort(db, PflanzeEintrag.Licht.SONNIG, PflanzeEintrag.Wasser.MITTEL, PflanzeEintrag.Naehrstoff.MITTEL, 12, 25, false)
	_zeiten(db, [], [4, 5, 6], [6, 7, 8, 9], Color("#4f7fd9"))

	_p(db, "lavendel", "Lavendel", "Lippenblütler", "Mehrjähriger Halbstrauch für sonnige, trockene Plätze. Nach der Blüte und im Frühjahr zurückschneiden, nicht ins alte Holz.", true)
	_standort(db, PflanzeEintrag.Licht.VOLLSONNE, PflanzeEintrag.Wasser.GERING, PflanzeEintrag.Naehrstoff.SCHWACH, 15, 30, false)
	_zeiten(db, [2, 3], [5], [6, 7, 8], Color("#9b7fd1"))

	_p(db, "tagetes", "Tagetes", "Korbblütler", "Studentenblume: Ihre Wurzeln vertreiben Nematoden. Achtung, Schnecken lieben junge Pflanzen.")
	_standort(db, PflanzeEintrag.Licht.VOLLSONNE, PflanzeEintrag.Wasser.MITTEL, PflanzeEintrag.Naehrstoff.SCHWACH, 15, 28, true)
	_zeiten(db, [3, 4], [5], [6, 7, 8, 9, 10], Color("#f28a1e"))

	_p(db, "kapuzinerkresse", "Kapuzinerkresse", "Kapuzinerkressengewächse", "Blüten und Blätter sind essbar. Zieht Blattläuse auf sich und lenkt sie so vom Gemüse ab.")
	_standort(db, PflanzeEintrag.Licht.SONNIG, PflanzeEintrag.Wasser.MITTEL, PflanzeEintrag.Naehrstoff.SCHWACH, 15, 25, true)
	_zeiten(db, [4], [5, 6], [6, 7, 8, 9, 10], Color("#f2701e"))

	_p(db, "sonnenblume", "Sonnenblume", "Korbblütler", "Starkzehrer mit hohem Wasserbedarf. Spendet Schatten und Windschutz, die Kerne sind Vogelfutter.")
	_standort(db, PflanzeEintrag.Licht.VOLLSONNE, PflanzeEintrag.Wasser.MITTEL, PflanzeEintrag.Naehrstoff.STARK, 15, 28, true)
	_zeiten(db, [4], [4, 5], [8, 9], Color("#f5c518"))


static func _fuege_standard_beziehungen_hinzu(db: PflanzenDatenbank) -> void:
	_b(db, "basilikum", "gurke", PflanzenBeziehung.Art.GUT, "Guter aromatischer Begleiter an warmen, feuchten Tagen.")
	_b(db, "basilikum", "melisse", PflanzenBeziehung.Art.SCHLECHT, "Wuchert stark und verdrängt das zartere Basilikum.")
	_b(db, "basilikum", "paprika", PflanzenBeziehung.Art.GUT, "Liebt denselben warmen, sonnigen Standort und hält Schädlinge auf Abstand.")
	_b(db, "basilikum", "ringelblume", PflanzenBeziehung.Art.GUT, "Lockt Bestäuber an und schützt den Boden rundherum.")
	_b(db, "basilikum", "salbei", PflanzenBeziehung.Art.SCHLECHT, "Starkes Aroma und sehr unterschiedliche Wasserbedürfnisse (Salbei mag es trocken).")
	_b(db, "basilikum", "tomate", PflanzenBeziehung.Art.GUT, "Klassiker: Der Duft hält Weiße Fliegen fern und soll das Aroma verbessern.")
	_b(db, "basilikum", "zucchini", PflanzenBeziehung.Art.GUT, "Lockt Bienen zur Bestäubung an; soll nach Gärtnerüberlieferung Mehltau vorbeugen.")
	_b(db, "buschbohne", "erdbeere", PflanzenBeziehung.Art.GUT, "Lockert den Boden und liefert dezent Stickstoff.")
	_b(db, "buschbohne", "fenchel", PflanzenBeziehung.Art.SCHLECHT, "Fenchel hemmt das Wachstum der Bohnen im Wurzelbereich.")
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
	_b(db, "erdbeere", "knoblauch", PflanzenBeziehung.Art.GUT, "Alte Gärtnerregel: Knoblauch soll Grauschimmel und Pilzkrankheiten an Erdbeeren vorbeugen.")
	_b(db, "erdbeere", "kohl", PflanzenBeziehung.Art.SCHLECHT, "Starke Nährstoffkonkurrenz – Erdbeeren bleiben kleiner und tragen weniger.")
	_b(db, "erdbeere", "radieschen", PflanzenBeziehung.Art.GUT, "Schnelle Nebenkultur vor dem dichten Erdbeerwachstum.")
	_b(db, "erdbeere", "ringelblume", PflanzenBeziehung.Art.GUT, "Lockt Bestäuber für reichen Fruchtansatz an.")
	_b(db, "erdbeere", "salat", PflanzenBeziehung.Art.GUT, "Hält die Erde unter den Erdbeeren schattig und feucht.")
	_b(db, "erdbeere", "spinat", PflanzenBeziehung.Art.GUT, "Guter Bodendecker, gibt im Herbst/Frühjahr gute Bodenstruktur.")
	_b(db, "erdbeere", "zwiebel", PflanzenBeziehung.Art.GUT, "Ätherische Öle der Zwiebel sollen Pilzkrankheiten und Schädlinge fernhalten.")
	_b(db, "fenchel", "paprika", PflanzenBeziehung.Art.SCHLECHT, "Wurzelausscheidungen hemmen das Wachstum deutlich.")
	_b(db, "fenchel", "tomate", PflanzenBeziehung.Art.SCHLECHT, "Wurzelausscheidungen des Fenchels hemmen Tomaten deutlich.")
	_b(db, "gurke", "knoblauch", PflanzenBeziehung.Art.GUT, "Schützt vor Mehltau und verwirrt Blattläuse.")
	_b(db, "gurke", "paprika", PflanzenBeziehung.Art.NEUTRAL, "Quellen widersprechen sich: ähnlicher Wärmebedarf, aber die Gurke braucht deutlich mehr Feuchte.")
	_b(db, "gurke", "radieschen", PflanzenBeziehung.Art.SCHLECHT, "Können sich im flachen Wurzelbereich gegenseitig behindern.")
	_b(db, "gurke", "ringelblume", PflanzenBeziehung.Art.GUT, "Lockt Bestäuber und natürliche Blattlaus-Fressfeinde an.")
	_b(db, "gurke", "salat", PflanzenBeziehung.Art.GUT, "Ideale schnelle Vorkultur oder Unterpflanzung.")
	_b(db, "gurke", "spinat", PflanzenBeziehung.Art.GUT, "Schützt die Erde früh im Jahr als Vorkultur.")
	_b(db, "gurke", "tomate", PflanzenBeziehung.Art.SCHLECHT, "Starke Nährstoff- & Krankheitskonkurrenz – besser in getrennten Beeten.")
	_b(db, "gurke", "zucchini", PflanzenBeziehung.Art.SCHLECHT, "Gleiche Familie (Kürbisgewächse) – Risiko für Mehltau & Konkurrenz.")
	_b(db, "gurke", "zwiebel", PflanzenBeziehung.Art.GUT, "Duft verwirrt Schädlinge und beugt Pilzbefall vor.")
	_b(db, "karotte", "knoblauch", PflanzenBeziehung.Art.GUT, "Der starke Duft soll die Möhrenfliege und andere Schädlinge fernhalten.")
	_b(db, "karotte", "paprika", PflanzenBeziehung.Art.GUT, "Flachere/tiefere Bewurzelung ergänzt sich sehr gut im Beet.")
	_b(db, "karotte", "petersilie", PflanzenBeziehung.Art.SCHLECHT, "Gleiche Pflanzenfamilie (Doldenblütler) – Konkurrenz & gemeinsame Krankheiten.")
	_b(db, "karotte", "radieschen", PflanzenBeziehung.Art.GUT, "Markiert die Reihe früh und lockert den Boden für die langsamere Karotte.")
	_b(db, "karotte", "ringelblume", PflanzenBeziehung.Art.GUT, "Soll Nematoden im Boden mindern und lockt Nützlinge an.")
	_b(db, "karotte", "salat", PflanzenBeziehung.Art.GUT, "Flachwurzler nutzt die obere Schicht, Karotte wächst tief darunter.")
	_b(db, "karotte", "sellerie", PflanzenBeziehung.Art.SCHLECHT, "Doldenblütler ziehen dieselben Schädlinge (z. B. Möhrenfliege) an.")
	_b(db, "karotte", "spinat", PflanzenBeziehung.Art.GUT, "Geringe Konkurrenz und gute Bodenpflege.")
	_b(db, "karotte", "tomate", PflanzenBeziehung.Art.GUT, "Nutzt andere Wurzeltiefen als Tomaten – keine direkte Konkurrenz im Boden.")
	_b(db, "karotte", "zucchini", PflanzenBeziehung.Art.GUT, "Niedrige Randkultur, die kaum Platz wegnimmt.")
	_b(db, "karotte", "zwiebel", PflanzenBeziehung.Art.GUT, "Traumpaar: Zwiebeln vertreiben die Möhrenfliege, Möhren die Zwiebelfliege.")
	_b(db, "kartoffel", "paprika", PflanzenBeziehung.Art.SCHLECHT, "Gleiche Familie (Nachtschattengewächse) – Risiko für Pilzkrankheiten.")
	_b(db, "kartoffel", "tomate", PflanzenBeziehung.Art.SCHLECHT, "Beide sind Nachtschattengewächse: extrem hohe Gefahr von Kraut- und Braunfäule.")
	_b(db, "kartoffel", "zucchini", PflanzenBeziehung.Art.SCHLECHT, "Sehr starke Konkurrenz um Raum und Bodennährstoffe.")
	_b(db, "knoblauch", "ringelblume", PflanzenBeziehung.Art.GUT, "Bewährte Begleiter im Mischkultur-Beet: Knoblauch soll Pilzkrankheiten mindern, die Ringelblume lockt Nützlinge an.")
	_b(db, "knoblauch", "salat", PflanzenBeziehung.Art.GUT, "Hilft Pilzbefall und Schädlinge am Salat zu reduzieren.")
	_b(db, "knoblauch", "spinat", PflanzenBeziehung.Art.GUT, "Kurze Kulturzeit, verträgt sich hervorragend.")
	_b(db, "knoblauch", "tomate", PflanzenBeziehung.Art.GUT, "Ätherische Öle wirken vorbeugend gegen Pilzkrankheiten.")
	_b(db, "knoblauch", "zucchini", PflanzenBeziehung.Art.GUT, "Hilft gegen Mehltau und andere Pilzerkrankungen.")
	_b(db, "kohl", "radieschen", PflanzenBeziehung.Art.SCHLECHT, "Ziehen gemeinsame Schädlinge wie den Erdfloh an.")
	_b(db, "mangold", "spinat", PflanzenBeziehung.Art.SCHLECHT, "Gleiche Familie (Fuchsschwanzgewächse) – gemeinsame Krankheiten & Nährstoffe.")
	_b(db, "paprika", "ringelblume", PflanzenBeziehung.Art.GUT, "Lockt Nützlinge gegen Blattläuse an.")
	_b(db, "paprika", "spinat", PflanzenBeziehung.Art.GUT, "Guter Bodendecker, solange die Paprika noch klein ist.")
	_b(db, "paprika", "tomate", PflanzenBeziehung.Art.GUT, "Teilt ähnliche Wärme- & Sonnenansprüche (auf ausreichend Luftzug achten).")
	_b(db, "paprika", "zwiebel", PflanzenBeziehung.Art.GUT, "Schützt die Paprika vorbeugend vor Pilzbefall.")
	_b(db, "petersilie", "salat", PflanzenBeziehung.Art.SCHLECHT, "Kann das Wachstum von Salat im selben Beet leicht hemmen.")
	_b(db, "radieschen", "ringelblume", PflanzenBeziehung.Art.GUT, "Lockt Nützlinge an und soll Bodenschädlinge mindern.")
	_b(db, "radieschen", "salat", PflanzenBeziehung.Art.GUT, "Beide wachsen schnell und nutzen den Platz optimal ohne Konkurrenz.")
	_b(db, "radieschen", "spinat", PflanzenBeziehung.Art.GUT, "Ähnliches kühles Klima – super für Frühjahrs- und Herbstbeete.")
	_b(db, "radieschen", "tomate", PflanzenBeziehung.Art.GUT, "Schnelle Vorkultur am Fuß der Tomatenpflanzen.")
	_b(db, "ringelblume", "salat", PflanzenBeziehung.Art.GUT, "Hält Bodenlebewesen gesund und lockt Nützlinge an.")
	_b(db, "ringelblume", "spinat", PflanzenBeziehung.Art.GUT, "Ergänzt sich ohne jede Konkurrenz.")
	_b(db, "ringelblume", "tomate", PflanzenBeziehung.Art.GUT, "Lockt Nützlinge gegen Blattläuse an und soll Nematoden im Boden mindern.")
	_b(db, "ringelblume", "zucchini", PflanzenBeziehung.Art.GUT, "Fördert Insektenbestäubung für deutlich mehr Zucchini-Früchte.")
	_b(db, "ringelblume", "zwiebel", PflanzenBeziehung.Art.GUT, "Soll Nematoden im Boden mindern.")
	_b(db, "rote_bete", "spinat", PflanzenBeziehung.Art.SCHLECHT, "Gleiche Familie (Fuchsschwanzgewächse) – besser nicht direkt kombinieren.")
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
	_b(db, "gurke", "kartoffel", PflanzenBeziehung.Art.SCHLECHT, "Alte Gärtnerregel: Gurken sollen bei Kartoffeln die Kraut- und Knollenfäule fördern.")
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

	# --- Ab Version 3 ---
	_b(db, "aubergine", "basilikum", PflanzenBeziehung.Art.GUT, "Gleiche Wärmeansprüche, Basilikum hält Schädlinge fern.")
	_b(db, "aubergine", "buschbohne", PflanzenBeziehung.Art.GUT, "Bohnen liefern Stickstoff für den Starkzehrer Aubergine.")
	_b(db, "aubergine", "fenchel", PflanzenBeziehung.Art.SCHLECHT, "Fenchel hemmt das Wachstum.")
	_b(db, "aubergine", "kartoffel", PflanzenBeziehung.Art.SCHLECHT, "Gleiche Familie: Kartoffelkäfer und Krautfäule.")
	_b(db, "aubergine", "salat", PflanzenBeziehung.Art.GUT, "Salat nutzt die Zwischenräume.")
	_b(db, "aubergine", "spinat", PflanzenBeziehung.Art.GUT, "Spinat als Unterkultur hält den Boden feucht.")
	_b(db, "aubergine", "tagetes", PflanzenBeziehung.Art.GUT, "Tagetes hält Nematoden und Weiße Fliegen fern.")
	_b(db, "aubergine", "thymian", PflanzenBeziehung.Art.GUT, "Thymian hält Schädlinge fern.")
	_b(db, "basilikum", "lavendel", PflanzenBeziehung.Art.SCHLECHT, "Lavendel mag es trocken, Basilikum braucht Feuchte.")
	_b(db, "basilikum", "rosmarin", PflanzenBeziehung.Art.SCHLECHT, "Rosmarin mag es trocken, Basilikum braucht Feuchte.")
	_b(db, "blumenkohl", "buschbohne", PflanzenBeziehung.Art.GUT, "Bohnen liefern Stickstoff für den Starkzehrer Blumenkohl.")
	_b(db, "blumenkohl", "dill", PflanzenBeziehung.Art.GUT, "Dill lockt Nützlinge gegen Kohlschädlinge an.")
	_b(db, "blumenkohl", "erbse", PflanzenBeziehung.Art.GUT, "Erbsen liefern Stickstoff für den Blumenkohl.")
	_b(db, "blumenkohl", "erdbeere", PflanzenBeziehung.Art.SCHLECHT, "Kohlgewächse und Erdbeeren konkurrieren stark um Nährstoffe.")
	_b(db, "blumenkohl", "salat", PflanzenBeziehung.Art.GUT, "Salat hält Erdflöhe fern.")
	_b(db, "blumenkohl", "sellerie", PflanzenBeziehung.Art.GUT, "Sellerie vertreibt den Kohlweißling.")
	_b(db, "blumenkohl", "spinat", PflanzenBeziehung.Art.GUT, "Spinat hält den Boden feucht und locker.")
	_b(db, "blumenkohl", "tomate", PflanzenBeziehung.Art.GUT, "Der Tomatenduft hält den Kohlweißling fern.")
	_b(db, "blumenkohl", "zwiebel", PflanzenBeziehung.Art.SCHLECHT, "Zwiebeln hemmen das Wachstum der Kohlgewächse.")
	_b(db, "bohnenkraut", "buschbohne", PflanzenBeziehung.Art.GUT, "Klassisches Paar: Bohnenkraut hält die Schwarze Bohnenlaus fern und verbessert das Aroma.")
	_b(db, "bohnenkraut", "dicke_bohne", PflanzenBeziehung.Art.GUT, "Bohnenkraut hält die Schwarze Bohnenlaus fern.")
	_b(db, "bohnenkraut", "rote_bete", PflanzenBeziehung.Art.GUT, "Bohnenkraut fördert das Wachstum der Roten Bete.")
	_b(db, "bohnenkraut", "salat", PflanzenBeziehung.Art.GUT, "Bohnenkraut hält Blattläuse fern.")
	_b(db, "bohnenkraut", "stangenbohne", PflanzenBeziehung.Art.GUT, "Bohnenkraut hält die Schwarze Bohnenlaus fern.")
	_b(db, "bohnenkraut", "zwiebel", PflanzenBeziehung.Art.GUT, "Gute Nachbarn ohne Konkurrenz.")
	_b(db, "borretsch", "erdbeere", PflanzenBeziehung.Art.GUT, "Klassiker: Borretsch lockt Bienen an und fördert den Fruchtansatz.")
	_b(db, "borretsch", "gurke", PflanzenBeziehung.Art.GUT, "Lockt Bienen für die Bestäubung an.")
	_b(db, "borretsch", "kohl", PflanzenBeziehung.Art.GUT, "Lockt Nützlinge an und lockert den Boden.")
	_b(db, "borretsch", "kuerbis", PflanzenBeziehung.Art.GUT, "Borretsch lockt Bienen für die Bestäubung an.")
	_b(db, "borretsch", "tomate", PflanzenBeziehung.Art.GUT, "Lockt Bestäuber und Nützlinge an.")
	_b(db, "borretsch", "zucchini", PflanzenBeziehung.Art.GUT, "Lockt Bienen für die Bestäubung an.")
	_b(db, "brokkoli", "buschbohne", PflanzenBeziehung.Art.GUT, "Bohnen liefern Stickstoff für den Starkzehrer Brokkoli.")
	_b(db, "brokkoli", "dill", PflanzenBeziehung.Art.GUT, "Dill lockt Nützlinge gegen Kohlschädlinge an.")
	_b(db, "brokkoli", "erbse", PflanzenBeziehung.Art.GUT, "Erbsen liefern Stickstoff für den Brokkoli.")
	_b(db, "brokkoli", "erdbeere", PflanzenBeziehung.Art.SCHLECHT, "Kohlgewächse und Erdbeeren konkurrieren stark um Nährstoffe.")
	_b(db, "brokkoli", "salat", PflanzenBeziehung.Art.GUT, "Salat hält Erdflöhe fern und nutzt die Zwischenräume.")
	_b(db, "brokkoli", "sellerie", PflanzenBeziehung.Art.GUT, "Sellerie vertreibt den Kohlweißling.")
	_b(db, "brokkoli", "tomate", PflanzenBeziehung.Art.GUT, "Der Tomatenduft hält den Kohlweißling fern.")
	_b(db, "brokkoli", "zwiebel", PflanzenBeziehung.Art.SCHLECHT, "Zwiebeln hemmen das Wachstum der Kohlgewächse.")
	_b(db, "buschbohne", "chinakohl", PflanzenBeziehung.Art.GUT, "Bohnen liefern Stickstoff.")
	_b(db, "buschbohne", "endivie", PflanzenBeziehung.Art.GUT, "Bohnen liefern Stickstoff.")
	_b(db, "buschbohne", "kohlrabi", PflanzenBeziehung.Art.GUT, "Bohnen liefern Stickstoff, Kohlrabi nutzt ihn.")
	_b(db, "buschbohne", "kuerbis", PflanzenBeziehung.Art.GUT, "Bohnen liefern Stickstoff für den Starkzehrer Kürbis.")
	_b(db, "buschbohne", "mais", PflanzenBeziehung.Art.GUT, "Bohnen liefern Stickstoff für den Starkzehrer Mais.")
	_b(db, "buschbohne", "porree", PflanzenBeziehung.Art.SCHLECHT, "Lauchgewächse hemmen das Wachstum der Bohnen.")
	_b(db, "buschbohne", "rettich", PflanzenBeziehung.Art.GUT, "Bohnen liefern Stickstoff.")
	_b(db, "buschbohne", "rhabarber", PflanzenBeziehung.Art.GUT, "Rhabarber soll Bohnen vor der Schwarzen Bohnenlaus schützen.")
	_b(db, "buschbohne", "rosmarin", PflanzenBeziehung.Art.GUT, "Rosmarin hält Schädlinge von den Bohnen fern.")
	_b(db, "buschbohne", "rucola", PflanzenBeziehung.Art.GUT, "Bohnen liefern Stickstoff, Rucola nutzt die Lücken.")
	_b(db, "buschbohne", "schnittlauch", PflanzenBeziehung.Art.SCHLECHT, "Lauchgewächse hemmen das Wachstum der Bohnen.")
	_b(db, "buschbohne", "stangenbohne", PflanzenBeziehung.Art.NEUTRAL, "Gleiche Art, verträgt sich, aber nicht jedes Jahr am selben Platz anbauen.")
	_b(db, "buschbohne", "tagetes", PflanzenBeziehung.Art.GUT, "Tagetes hält Nematoden und Weiße Fliegen fern.")
	_b(db, "chinakohl", "erbse", PflanzenBeziehung.Art.GUT, "Erbsen liefern Stickstoff.")
	_b(db, "chinakohl", "erdbeere", PflanzenBeziehung.Art.SCHLECHT, "Kohlgewächse und Erdbeeren konkurrieren stark um Nährstoffe.")
	_b(db, "chinakohl", "radieschen", PflanzenBeziehung.Art.SCHLECHT, "Beide ziehen Erdflöhe an.")
	_b(db, "chinakohl", "rettich", PflanzenBeziehung.Art.SCHLECHT, "Beide ziehen Erdflöhe an.")
	_b(db, "chinakohl", "salat", PflanzenBeziehung.Art.GUT, "Salat hält Erdflöhe fern.")
	_b(db, "chinakohl", "spinat", PflanzenBeziehung.Art.GUT, "Spinat bedeckt den Boden zwischen den Köpfen.")
	_b(db, "dicke_bohne", "erbse", PflanzenBeziehung.Art.SCHLECHT, "Beide sind Hülsenfrüchte: gleiche Schädlinge und Bodenmüdigkeit.")
	_b(db, "dicke_bohne", "fenchel", PflanzenBeziehung.Art.SCHLECHT, "Fenchel hemmt Bohnen im Wurzelbereich.")
	_b(db, "dicke_bohne", "kartoffel", PflanzenBeziehung.Art.GUT, "Dicke Bohnen lockern den Boden und liefern Stickstoff für die Kartoffeln.")
	_b(db, "dicke_bohne", "knoblauch", PflanzenBeziehung.Art.SCHLECHT, "Lauchgewächse hemmen das Wachstum der Bohnen.")
	_b(db, "dicke_bohne", "kohlrabi", PflanzenBeziehung.Art.GUT, "Bohnen liefern Stickstoff, kaum Konkurrenz.")
	_b(db, "dicke_bohne", "porree", PflanzenBeziehung.Art.SCHLECHT, "Lauchgewächse hemmen das Wachstum der Bohnen.")
	_b(db, "dicke_bohne", "salat", PflanzenBeziehung.Art.GUT, "Salat nutzt den Platz zwischen den hohen Bohnen.")
	_b(db, "dicke_bohne", "schnittlauch", PflanzenBeziehung.Art.SCHLECHT, "Lauchgewächse hemmen Hülsenfrüchte.")
	_b(db, "dicke_bohne", "spinat", PflanzenBeziehung.Art.GUT, "Spinat bedeckt den Boden zwischen den Bohnenreihen.")
	_b(db, "dicke_bohne", "zwiebel", PflanzenBeziehung.Art.SCHLECHT, "Lauchgewächse hemmen das Wachstum der Bohnen.")
	_b(db, "dill", "fenchel", PflanzenBeziehung.Art.SCHLECHT, "Kreuzen sich leicht und hemmen sich gegenseitig.")
	_b(db, "dill", "gurke", PflanzenBeziehung.Art.GUT, "Klassiker: Dill fördert die Keimung und lockt Nützlinge an.")
	_b(db, "dill", "karotte", PflanzenBeziehung.Art.GUT, "Dill fördert die Keimung und das Aroma der Karotten.")
	_b(db, "dill", "kohl", PflanzenBeziehung.Art.GUT, "Dill lockt Nützlinge gegen Kohlschädlinge an.")
	_b(db, "dill", "kohlrabi", PflanzenBeziehung.Art.GUT, "Dill lockt Nützlinge gegen Kohlschädlinge an.")
	_b(db, "dill", "rote_bete", PflanzenBeziehung.Art.GUT, "Dill fördert die Keimung der Roten Bete.")
	_b(db, "dill", "salat", PflanzenBeziehung.Art.GUT, "Dill hält Blattläuse fern.")
	_b(db, "dill", "tomate", PflanzenBeziehung.Art.NEUTRAL, "Junger Dill ist unproblematisch, blühender Dill kann Tomaten hemmen.")
	_b(db, "dill", "zwiebel", PflanzenBeziehung.Art.GUT, "Gute Nachbarn ohne Konkurrenz.")
	_b(db, "endivie", "fenchel", PflanzenBeziehung.Art.GUT, "Ähnliche Pflanzzeit im Sommer, keine Konkurrenz.")
	_b(db, "endivie", "kohl", PflanzenBeziehung.Art.GUT, "Endivie nutzt den Platz zwischen den Kohlköpfen.")
	_b(db, "endivie", "porree", PflanzenBeziehung.Art.GUT, "Endivie wächst gut zwischen Porree im Herbst.")
	_b(db, "endivie", "stangenbohne", PflanzenBeziehung.Art.GUT, "Endivie wächst gut im Halbschatten der Stangenbohnen.")
	_b(db, "endivie", "tomate", PflanzenBeziehung.Art.GUT, "Unterschiedlicher Wuchs, kaum Konkurrenz.")
	_b(db, "erbse", "kohlrabi", PflanzenBeziehung.Art.GUT, "Erbsen liefern Stickstoff für den Kohlrabi.")
	_b(db, "erbse", "mais", PflanzenBeziehung.Art.GUT, "Erbsen liefern Stickstoff.")
	_b(db, "erbse", "porree", PflanzenBeziehung.Art.SCHLECHT, "Lauchgewächse hemmen Hülsenfrüchte.")
	_b(db, "erbse", "rettich", PflanzenBeziehung.Art.GUT, "Erbsen liefern Stickstoff, Rettich lockert den Boden.")
	_b(db, "erbse", "rucola", PflanzenBeziehung.Art.GUT, "Rucola wächst schnell zwischen den Erbsen.")
	_b(db, "erbse", "schnittlauch", PflanzenBeziehung.Art.SCHLECHT, "Lauchgewächse hemmen Hülsenfrüchte.")
	_b(db, "erbse", "stangenbohne", PflanzenBeziehung.Art.SCHLECHT, "Beide sind Hülsenfrüchte: gleiche Schädlinge und Bodenmüdigkeit.")
	_b(db, "erdbeere", "feldsalat", PflanzenBeziehung.Art.GUT, "Feldsalat bedeckt den Boden zwischen den Erdbeeren im Winter.")
	_b(db, "erdbeere", "gruenkohl", PflanzenBeziehung.Art.SCHLECHT, "Kohlgewächse und Erdbeeren konkurrieren stark um Nährstoffe.")
	_b(db, "erdbeere", "kohlrabi", PflanzenBeziehung.Art.SCHLECHT, "Kohlgewächse und Erdbeeren konkurrieren stark um Nährstoffe.")
	_b(db, "erdbeere", "porree", PflanzenBeziehung.Art.GUT, "Porree beugt Pilzkrankheiten an den Erdbeeren vor.")
	_b(db, "erdbeere", "rosenkohl", PflanzenBeziehung.Art.SCHLECHT, "Kohlgewächse und Erdbeeren konkurrieren stark um Nährstoffe.")
	_b(db, "erdbeere", "schnittlauch", PflanzenBeziehung.Art.GUT, "Schnittlauch beugt Grauschimmel vor.")
	_b(db, "erdbeere", "tagetes", PflanzenBeziehung.Art.GUT, "Tagetes vertreibt Nematoden aus dem Boden.")
	_b(db, "erdbeere", "thymian", PflanzenBeziehung.Art.GUT, "Thymian soll Schnecken fernhalten.")
	_b(db, "feldsalat", "kohl", PflanzenBeziehung.Art.GUT, "Feldsalat folgt gut auf abgeerntete Kohlbeete.")
	_b(db, "feldsalat", "kohlrabi", PflanzenBeziehung.Art.GUT, "Gute Nachkultur, keine Konkurrenz.")
	_b(db, "feldsalat", "porree", PflanzenBeziehung.Art.GUT, "Feldsalat als Nachkultur zwischen Winterporree.")
	_b(db, "feldsalat", "radieschen", PflanzenBeziehung.Art.GUT, "Beide mögen die kühle Jahreszeit.")
	_b(db, "feldsalat", "zwiebel", PflanzenBeziehung.Art.GUT, "Kaum Konkurrenz, Zwiebeln halten Schädlinge fern.")
	_b(db, "fenchel", "koriander", PflanzenBeziehung.Art.SCHLECHT, "Koriander hemmt die Samenbildung des Fenchels.")
	_b(db, "fenchel", "stangenbohne", PflanzenBeziehung.Art.SCHLECHT, "Fenchel hemmt Bohnen im Wurzelbereich.")
	_b(db, "gruenkohl", "kartoffel", PflanzenBeziehung.Art.GUT, "Grünkohl kann nach Frühkartoffeln folgen und verträgt sich mit ihnen.")
	_b(db, "gruenkohl", "porree", PflanzenBeziehung.Art.GUT, "Beide stehen bis in den Winter, kaum Konkurrenz.")
	_b(db, "gruenkohl", "salat", PflanzenBeziehung.Art.GUT, "Salat nutzt die Zwischenräume im Sommer.")
	_b(db, "gruenkohl", "sellerie", PflanzenBeziehung.Art.GUT, "Sellerie vertreibt den Kohlweißling.")
	_b(db, "gruenkohl", "spinat", PflanzenBeziehung.Art.GUT, "Spinat als Vor- und Unterkultur.")
	_b(db, "gruenkohl", "zwiebel", PflanzenBeziehung.Art.SCHLECHT, "Zwiebeln hemmen das Wachstum der Kohlgewächse.")
	_b(db, "gurke", "kapuzinerkresse", PflanzenBeziehung.Art.GUT, "Lenkt Blattläuse ab und lockt Bestäuber an.")
	_b(db, "gurke", "kuerbis", PflanzenBeziehung.Art.SCHLECHT, "Gleiche Familie: Mehltau und Nährstoffkonkurrenz.")
	_b(db, "gurke", "mais", PflanzenBeziehung.Art.GUT, "Mais spendet Schatten und Windschutz für die Gurken.")
	_b(db, "gurke", "rettich", PflanzenBeziehung.Art.SCHLECHT, "Gurken vertragen die Wurzelkonkurrenz schlecht.")
	_b(db, "gurke", "schnittlauch", PflanzenBeziehung.Art.GUT, "Schnittlauch beugt Mehltau vor.")
	_b(db, "gurke", "sonnenblume", PflanzenBeziehung.Art.GUT, "Spendet Schatten und Windschutz für die Gurken.")
	_b(db, "gurke", "spargel", PflanzenBeziehung.Art.GUT, "Gurken nutzen den Platz zwischen den Spargelreihen im Sommer.")
	_b(db, "gurke", "stangenbohne", PflanzenBeziehung.Art.GUT, "Die Bohne liefert Stickstoff für den Starkzehrer Gurke.")
	_b(db, "kapuzinerkresse", "kartoffel", PflanzenBeziehung.Art.GUT, "Soll Kartoffelkäfer fernhalten.")
	_b(db, "kapuzinerkresse", "kohl", PflanzenBeziehung.Art.GUT, "Lenkt Kohlweißlinge und Blattläuse vom Kohl ab.")
	_b(db, "kapuzinerkresse", "kuerbis", PflanzenBeziehung.Art.GUT, "Kapuzinerkresse lockt Blattläuse vom Kürbis weg.")
	_b(db, "kapuzinerkresse", "rettich", PflanzenBeziehung.Art.GUT, "Kapuzinerkresse lenkt Schädlinge ab.")
	_b(db, "kapuzinerkresse", "tomate", PflanzenBeziehung.Art.GUT, "Lenkt Blattläuse von den Tomaten ab.")
	_b(db, "kapuzinerkresse", "zucchini", PflanzenBeziehung.Art.GUT, "Lenkt Blattläuse ab und lockt Bestäuber an.")
	_b(db, "karotte", "koriander", PflanzenBeziehung.Art.GUT, "Koriander lockt Nützlinge gegen die Möhrenfliege an.")
	_b(db, "karotte", "pastinake", PflanzenBeziehung.Art.SCHLECHT, "Gleiche Familie: Möhrenfliege und gemeinsame Krankheiten.")
	_b(db, "karotte", "porree", PflanzenBeziehung.Art.GUT, "Klassiker: Porree vertreibt die Möhrenfliege, die Karotte die Lauchmotte.")
	_b(db, "karotte", "rettich", PflanzenBeziehung.Art.GUT, "Unterschiedliche Erntezeiten, gute Platzausnutzung.")
	_b(db, "karotte", "rosmarin", PflanzenBeziehung.Art.GUT, "Rosmarin hält die Möhrenfliege fern.")
	_b(db, "karotte", "rucola", PflanzenBeziehung.Art.GUT, "Unterschiedliche Wurzeltiefen.")
	_b(db, "karotte", "schnittlauch", PflanzenBeziehung.Art.GUT, "Schnittlauch hält die Möhrenfliege fern.")
	_b(db, "karotte", "tagetes", PflanzenBeziehung.Art.GUT, "Tagetes vertreibt Nematoden aus dem Boden.")
	_b(db, "kartoffel", "kuerbis", PflanzenBeziehung.Art.SCHLECHT, "Starke Konkurrenz und gemeinsame Pilzkrankheiten.")
	_b(db, "kartoffel", "mais", PflanzenBeziehung.Art.GUT, "Unterschiedliche Wuchsformen, kaum Konkurrenz.")
	_b(db, "kartoffel", "meerrettich", PflanzenBeziehung.Art.GUT, "Am Beetrand soll Meerrettich Kartoffelkäfer und Krankheiten abhalten.")
	_b(db, "kartoffel", "sonnenblume", PflanzenBeziehung.Art.SCHLECHT, "Starke Konkurrenz um Wasser und Nährstoffe.")
	_b(db, "kartoffel", "spargel", PflanzenBeziehung.Art.SCHLECHT, "Konkurrenz um Platz und Nährstoffe.")
	_b(db, "kartoffel", "tagetes", PflanzenBeziehung.Art.GUT, "Tagetes vertreibt Nematoden aus dem Boden.")
	_b(db, "kerbel", "radieschen", PflanzenBeziehung.Art.GUT, "Kerbel soll Radieschen milder machen.")
	_b(db, "kerbel", "rettich", PflanzenBeziehung.Art.GUT, "Kerbel soll den Rettich milder machen und hält Erdflöhe fern.")
	_b(db, "kerbel", "salat", PflanzenBeziehung.Art.GUT, "Kerbel hält Blattläuse und Schnecken fern.")
	_b(db, "knoblauch", "spargel", PflanzenBeziehung.Art.SCHLECHT, "Lauchgewächse hemmen das Spargelwachstum.")
	_b(db, "knoblauch", "stangenbohne", PflanzenBeziehung.Art.SCHLECHT, "Lauchgewächse hemmen das Wachstum der Bohnen.")
	_b(db, "kohl", "koriander", PflanzenBeziehung.Art.GUT, "Koriander lockt Nützlinge an.")
	_b(db, "kohl", "lavendel", PflanzenBeziehung.Art.GUT, "Der Lavendelduft hält den Kohlweißling fern.")
	_b(db, "kohl", "minze", PflanzenBeziehung.Art.GUT, "Der Minzduft hält den Kohlweißling fern.")
	_b(db, "kohl", "oregano", PflanzenBeziehung.Art.GUT, "Oregano hält den Kohlweißling fern.")
	_b(db, "kohl", "rettich", PflanzenBeziehung.Art.SCHLECHT, "Gleiche Familie: Erdflöhe und Kohlhernie.")
	_b(db, "kohl", "rhabarber", PflanzenBeziehung.Art.GUT, "Rhabarber soll die Kohlhernie mindern.")
	_b(db, "kohl", "rosmarin", PflanzenBeziehung.Art.GUT, "Rosmarin hält den Kohlweißling fern.")
	_b(db, "kohl", "rucola", PflanzenBeziehung.Art.SCHLECHT, "Gleiche Familie: Erdflöhe und Kohlhernie.")
	_b(db, "kohl", "stangenbohne", PflanzenBeziehung.Art.GUT, "Bohnen liefern Stickstoff für den Kohl.")
	_b(db, "kohl", "tagetes", PflanzenBeziehung.Art.GUT, "Tagetes hält Kohlweißlinge fern.")
	_b(db, "kohl", "thymian", PflanzenBeziehung.Art.GUT, "Thymian hält den Kohlweißling fern.")
	_b(db, "kohlrabi", "porree", PflanzenBeziehung.Art.GUT, "Gute Platzausnutzung ohne Konkurrenz.")
	_b(db, "kohlrabi", "rote_bete", PflanzenBeziehung.Art.GUT, "Unterschiedliche Wuchsformen, gute Platzausnutzung.")
	_b(db, "kohlrabi", "salat", PflanzenBeziehung.Art.GUT, "Salat hält Erdflöhe vom Kohlrabi fern.")
	_b(db, "kohlrabi", "schwarzwurzel", PflanzenBeziehung.Art.GUT, "Unterschiedliche Wurzeltiefen.")
	_b(db, "kohlrabi", "sellerie", PflanzenBeziehung.Art.GUT, "Sellerie vertreibt den Kohlweißling.")
	_b(db, "kohlrabi", "spinat", PflanzenBeziehung.Art.GUT, "Spinat hält den Boden locker und feucht.")
	_b(db, "kohlrabi", "tomate", PflanzenBeziehung.Art.GUT, "Der Tomatenduft hält den Kohlweißling fern.")
	_b(db, "koriander", "spinat", PflanzenBeziehung.Art.GUT, "Koriander hält Blattläuse fern.")
	_b(db, "kuerbis", "mais", PflanzenBeziehung.Art.GUT, "Drei Schwestern: Der Kürbis beschattet den Boden unter dem Mais.")
	_b(db, "kuerbis", "ringelblume", PflanzenBeziehung.Art.GUT, "Lockt Bestäuber an und hält den Boden gesund.")
	_b(db, "kuerbis", "sonnenblume", PflanzenBeziehung.Art.GUT, "Lockt Bestäuber an.")
	_b(db, "kuerbis", "stangenbohne", PflanzenBeziehung.Art.GUT, "Drei Schwestern: Der Kürbis beschattet den Boden, die Bohne liefert Stickstoff.")
	_b(db, "kuerbis", "zucchini", PflanzenBeziehung.Art.SCHLECHT, "Gleiche Familie: Mehltau, Schädlinge und viel Platzbedarf.")
	_b(db, "lavendel", "rosmarin", PflanzenBeziehung.Art.GUT, "Gleiche Ansprüche: sonnig, trocken, mager.")
	_b(db, "lavendel", "salbei", PflanzenBeziehung.Art.GUT, "Gleiche Ansprüche: sonnig, trocken, mager.")
	_b(db, "lavendel", "thymian", PflanzenBeziehung.Art.GUT, "Gleiche Ansprüche: sonnig, trocken, mager.")
	_b(db, "liebstoeckel", "salat", PflanzenBeziehung.Art.NEUTRAL, "Verträgt sich, steht wegen seiner Größe aber am besten am Beetrand.")
	_b(db, "liebstoeckel", "sellerie", PflanzenBeziehung.Art.SCHLECHT, "Liebstöckel wird sehr groß und konkurriert mit dem verwandten Sellerie.")
	_b(db, "mais", "rote_bete", PflanzenBeziehung.Art.SCHLECHT, "Mais beschattet die Rote Bete zu stark.")
	_b(db, "mais", "salat", PflanzenBeziehung.Art.GUT, "Salat nutzt den Platz zwischen den Maispflanzen.")
	_b(db, "mais", "sellerie", PflanzenBeziehung.Art.SCHLECHT, "Mais nimmt dem Sellerie Licht und Nährstoffe.")
	_b(db, "mais", "sonnenblume", PflanzenBeziehung.Art.GUT, "Beide sind hohe Sommerkulturen mit ähnlichen Ansprüchen.")
	_b(db, "mais", "stangenbohne", PflanzenBeziehung.Art.GUT, "Klassiker der „Drei Schwestern“: Der Mais dient der Bohne als Rankhilfe.")
	_b(db, "mais", "zucchini", PflanzenBeziehung.Art.GUT, "Zucchini beschattet den Boden unter dem Mais.")
	_b(db, "meerrettich", "rhabarber", PflanzenBeziehung.Art.NEUTRAL, "Beide sind mehrjährig und groß, verträgt sich am Beetrand.")
	_b(db, "melisse", "minze", PflanzenBeziehung.Art.NEUTRAL, "Beide wuchern, am besten getrennt oder in Töpfen halten.")
	_b(db, "minze", "petersilie", PflanzenBeziehung.Art.SCHLECHT, "Minze wuchert und verdrängt die Petersilie.")
	_b(db, "minze", "tomate", PflanzenBeziehung.Art.GUT, "Minze hält Blattläuse fern.")
	_b(db, "oregano", "paprika", PflanzenBeziehung.Art.GUT, "Mediterrane Nachbarn, Oregano lockt Nützlinge an.")
	_b(db, "oregano", "thymian", PflanzenBeziehung.Art.GUT, "Gleiche Ansprüche: sonnig, trocken, mager.")
	_b(db, "oregano", "tomate", PflanzenBeziehung.Art.GUT, "Mediterrane Nachbarn, Oregano lockt Nützlinge an.")
	_b(db, "paprika", "tagetes", PflanzenBeziehung.Art.GUT, "Tagetes hält Weiße Fliegen fern.")
	_b(db, "pastinake", "porree", PflanzenBeziehung.Art.GUT, "Porree hält die Möhrenfliege fern.")
	_b(db, "pastinake", "radieschen", PflanzenBeziehung.Art.GUT, "Radieschen markieren die Reihen der langsam keimenden Pastinake.")
	_b(db, "pastinake", "salat", PflanzenBeziehung.Art.GUT, "Salat nutzt die obere Bodenschicht.")
	_b(db, "pastinake", "sellerie", PflanzenBeziehung.Art.SCHLECHT, "Gleiche Familie: gemeinsame Schädlinge.")
	_b(db, "pastinake", "zwiebel", PflanzenBeziehung.Art.GUT, "Zwiebeln halten die Möhrenfliege fern.")
	_b(db, "petersilie", "spargel", PflanzenBeziehung.Art.GUT, "Petersilie fördert den Spargel und lockt Nützlinge an.")
	_b(db, "porree", "rosenkohl", PflanzenBeziehung.Art.GUT, "Beide stehen bis in den Winter, kaum Konkurrenz.")
	_b(db, "porree", "rote_bete", PflanzenBeziehung.Art.SCHLECHT, "Konkurrenz um Platz und Nährstoffe, Wachstum wird gehemmt.")
	_b(db, "porree", "salat", PflanzenBeziehung.Art.GUT, "Salat nutzt den Platz zwischen den Porree-Reihen.")
	_b(db, "porree", "schwarzwurzel", PflanzenBeziehung.Art.GUT, "Porree hält Schädlinge fern.")
	_b(db, "porree", "sellerie", PflanzenBeziehung.Art.GUT, "Sellerie und Porree schützen sich gegenseitig vor Schädlingen.")
	_b(db, "porree", "spargel", PflanzenBeziehung.Art.SCHLECHT, "Lauchgewächse hemmen das Spargelwachstum.")
	_b(db, "porree", "stangenbohne", PflanzenBeziehung.Art.SCHLECHT, "Lauchgewächse hemmen das Wachstum der Bohnen.")
	_b(db, "porree", "tomate", PflanzenBeziehung.Art.GUT, "Unterschiedlicher Wuchs, kaum Konkurrenz.")
	_b(db, "radieschen", "rucola", PflanzenBeziehung.Art.SCHLECHT, "Beide ziehen Erdflöhe an.")
	_b(db, "radieschen", "stangenbohne", PflanzenBeziehung.Art.GUT, "Schnelle Radieschen nutzen den Platz zwischen den Stangen.")
	_b(db, "rettich", "salat", PflanzenBeziehung.Art.GUT, "Schnelle Mischkultur ohne Konkurrenz.")
	_b(db, "rettich", "spinat", PflanzenBeziehung.Art.GUT, "Ähnliche, kühle Saison.")
	_b(db, "rettich", "tomate", PflanzenBeziehung.Art.GUT, "Rettich wächst gut im Schatten der Tomaten.")
	_b(db, "rhabarber", "salat", PflanzenBeziehung.Art.GUT, "Salat nutzt den Platz unter den großen Blättern.")
	_b(db, "rhabarber", "spinat", PflanzenBeziehung.Art.GUT, "Spinat als Frühjahrskultur neben dem Rhabarber.")
	_b(db, "rosenkohl", "salat", PflanzenBeziehung.Art.GUT, "Salat nutzt den Platz unter dem hohen Rosenkohl.")
	_b(db, "rosenkohl", "sellerie", PflanzenBeziehung.Art.GUT, "Sellerie vertreibt den Kohlweißling.")
	_b(db, "rosenkohl", "spinat", PflanzenBeziehung.Art.GUT, "Spinat als Vor- und Unterkultur.")
	_b(db, "rosenkohl", "tomate", PflanzenBeziehung.Art.GUT, "Der Tomatenduft hält den Kohlweißling fern.")
	_b(db, "rosenkohl", "zwiebel", PflanzenBeziehung.Art.SCHLECHT, "Zwiebeln hemmen das Wachstum der Kohlgewächse.")
	_b(db, "rosmarin", "salbei", PflanzenBeziehung.Art.GUT, "Gleiche Ansprüche: sonnig, trocken, mager.")
	_b(db, "rosmarin", "thymian", PflanzenBeziehung.Art.GUT, "Gleiche Ansprüche: sonnig, trocken, mager.")
	_b(db, "rote_bete", "spargel", PflanzenBeziehung.Art.SCHLECHT, "Konkurrenz im Wurzelbereich.")
	_b(db, "rote_bete", "stangenbohne", PflanzenBeziehung.Art.SCHLECHT, "Die hohen Bohnen beschatten die Rote Bete zu stark.")
	_b(db, "rucola", "salat", PflanzenBeziehung.Art.GUT, "Ähnliche Ansprüche, unkomplizierte Nachbarn.")
	_b(db, "salat", "schnittlauch", PflanzenBeziehung.Art.GUT, "Schnittlauch hält Blattläuse fern.")
	_b(db, "salat", "schwarzwurzel", PflanzenBeziehung.Art.GUT, "Salat nutzt die obere Bodenschicht.")
	_b(db, "salat", "spargel", PflanzenBeziehung.Art.GUT, "Salat wächst gut zwischen den Spargelreihen.")
	_b(db, "salat", "stangenbohne", PflanzenBeziehung.Art.GUT, "Salat nutzt den Platz am Fuß der Bohnenstangen.")
	_b(db, "salbei", "thymian", PflanzenBeziehung.Art.GUT, "Gleiche Ansprüche: sonnig, trocken, mager.")
	_b(db, "schnittlauch", "sellerie", PflanzenBeziehung.Art.GUT, "Gute Nachbarn ohne Konkurrenz.")
	_b(db, "schnittlauch", "stangenbohne", PflanzenBeziehung.Art.SCHLECHT, "Lauchgewächse hemmen das Wachstum der Bohnen.")
	_b(db, "schnittlauch", "tomate", PflanzenBeziehung.Art.GUT, "Schnittlauch beugt Pilzkrankheiten vor.")
	_b(db, "schwarzwurzel", "zwiebel", PflanzenBeziehung.Art.GUT, "Kaum Konkurrenz, Zwiebeln halten Schädlinge fern.")
	_b(db, "sellerie", "stangenbohne", PflanzenBeziehung.Art.GUT, "Sellerie und Bohnen fördern sich gegenseitig.")
	_b(db, "spargel", "tomate", PflanzenBeziehung.Art.GUT, "Tomaten halten das Spargelhähnchen fern.")
	_b(db, "spargel", "zwiebel", PflanzenBeziehung.Art.SCHLECHT, "Lauchgewächse hemmen das Spargelwachstum.")
	_b(db, "stangenbohne", "zwiebel", PflanzenBeziehung.Art.SCHLECHT, "Lauchgewächse hemmen das Wachstum der Bohnen.")
	_b(db, "tagetes", "tomate", PflanzenBeziehung.Art.GUT, "Tagetes hält Nematoden und Weiße Fliegen fern.")
	_b(db, "thymian", "tomate", PflanzenBeziehung.Art.GUT, "Thymian hält Schädlinge fern.")


# Kleine Bausteine, damit die Liste oben lesbar bleibt. _standort und _zeiten
# ergänzen immer die zuletzt mit _p angelegte Pflanze.

static func _p(db: PflanzenDatenbank, p_id: String, p_name: String, p_familie: String, p_text: String, p_mehrjaehrig: bool = false) -> void:
	var e: PflanzeEintrag = PflanzeEintrag.new()
	e.id = p_id
	e.pflanzen_name = p_name
	e.familie = p_familie
	e.beschreibung = p_text
	e.mehrjaehrig = p_mehrjaehrig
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


static func _zeiten(db: PflanzenDatenbank, vorzucht: Array[int], aussaat: Array[int], ernte: Array[int], p_farbe: Color) -> void:
	var e: PflanzeEintrag = db.eintraege.back()
	e.vorzucht_monate = vorzucht
	e.aussaat_monate = aussaat
	e.ernte_monate = ernte
	e.farbe = p_farbe
	# Wuchs, Wurzeln und Keimrate stehen gesammelt in PflanzenWuchsDaten
	if not PflanzenWuchsDaten.wende_an(e):
		Loggie.warn("Keine Wuchsdaten für Standard-Pflanze: ", e.id)
	# Art, Blütezeit und Merkmale stehen in PflanzenKatalog.BESTAND
	if not PflanzenKatalog.wende_bestand_an(e):
		Loggie.warn("Keine Art und Merkmale für Standard-Pflanze: ", e.id)


static func _b(db: PflanzenDatenbank, id_1: String, id_2: String, art: PflanzenBeziehung.Art, grund: String) -> void:
	db.setze_beziehung(id_1, id_2, art, grund)
