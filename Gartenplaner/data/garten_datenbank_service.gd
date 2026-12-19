class_name GartenDatenbankService
extends RefCounted
## Pflanzen-Datenbank: laden, speichern, Standard-Einträge und Pflanzenbilder.
##
## Die Datenbank liegt über den SaveManager in  user://garten_datenbank/pflanzen.tres
## (eigener Ordner, damit sie nicht in der Liste der Gartenpläne auftaucht).

const DB_APP_NAME: String = "garten_datenbank"
const DB_DATEI_NAME: String = "pflanzen"
const BILDER_DIR: String = "user://garten_bilder/"
const EIGENE_SVG_ORDNER: String = "res://Gartenplaner/assets/pflanzen/"

static var _bild_cache: Dictionary = {}
static var _runde_bilder_cache: Dictionary = {}


# --- Laden & Speichern ---

static func lade_datenbank() -> PflanzenDatenbank:
	var pfad: String = SaveManager.pfad_von(DB_APP_NAME, DB_DATEI_NAME)
	if FileAccess.file_exists(pfad):
		var db: PflanzenDatenbank = SaveManager.laden(pfad) as PflanzenDatenbank
		if db != null and not db.eintraege.is_empty():
			if _ergaenze_standardwerte(db):
				Loggie.info("Pflanzen-Datenbank um Standardwerte ergänzt")
				speichere_datenbank(db)
			return db
		Loggie.warn("Pflanzen-Datenbank leer oder unlesbar – Standard-Datenbank wird angelegt")

	var neue_db: PflanzenDatenbank = erstelle_standard_datenbank()
	speichere_datenbank(neue_db)
	return neue_db


static func speichere_datenbank(db: PflanzenDatenbank) -> Error:
	return SaveManager.speichern(db, DB_APP_NAME, DB_DATEI_NAME)


## Fehlende Standard-Pflanzen und leere Felder aus der Standard-Datenbank nachtragen.
## Gibt true zurück, wenn etwas geändert wurde.
static func _ergaenze_standardwerte(db: PflanzenDatenbank) -> bool:
	var geaendert: bool = false
	for std_e: PflanzeEintrag in erstelle_standard_datenbank().eintraege:
		var vorh: PflanzeEintrag = db.finde_nach_id(std_e.id)
		if vorh == null:
			db.eintraege.append(std_e)
			geaendert = true
			continue
		if vorh.sonne.is_empty():
			vorh.sonne = std_e.sonne
			geaendert = true
		if vorh.wasser.is_empty():
			vorh.wasser = std_e.wasser
			geaendert = true
		if vorh.temperatur.is_empty():
			vorh.temperatur = std_e.temperatur
			geaendert = true
		if vorh.gute_nachbarn.is_empty() and not std_e.gute_nachbarn.is_empty():
			vorh.gute_nachbarn = std_e.gute_nachbarn.duplicate(true)
			geaendert = true
		if vorh.schlechte_nachbarn.is_empty() and not std_e.schlechte_nachbarn.is_empty():
			vorh.schlechte_nachbarn = std_e.schlechte_nachbarn.duplicate(true)
			geaendert = true
	return geaendert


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

static func _n(p_id: String, p_name: String, p_grund: String) -> Dictionary:
	return {"id": p_id, "name": p_name, "grund": p_grund}


static func erstelle_standard_datenbank() -> PflanzenDatenbank:
	var db: PflanzenDatenbank = PflanzenDatenbank.new()

	db.eintraege.append(_erstelle_eintrag(
		"tomate", "Tomate", "res://Gartenplaner/assets/pflanzen/tomate.svg",
		"Sonniger Starkzehrer mit rankendem Wuchs. Regelmäßig ausgeizen, von unten gießen und die Blätter möglichst trocken halten.",
		"Februar – März", "Mai (nach Eisheiligen)", "Juli – Oktober",
		Color("#e04b3e"), 50.0,
		"Vollsonnig (6–8 Std.)", "Hoch & regelmäßig", "20–25 °C (frostempfindlich)",
		[
			_n("basilikum", "Basilikum", "Klassiker: Der Duft hält Weiße Fliegen fern und soll das Aroma verbessern."),
			_n("karotte", "Karotte", "Nutzt andere Wurzeltiefen als Tomaten – keine direkte Konkurrenz im Boden."),
			_n("salat", "Kopfsalat", "Flachwurzler bedeckt den Boden und hält ihn feucht & kühl."),
			_n("ringelblume", "Ringelblume", "Vertreibt schädliche Nematoden und lockt Nützlinge gegen Blattläuse an."),
			_n("spinat", "Spinat", "Schnelle Unter-/Zwischenkultur, lockert den Boden ohne Nährstoffdruck."),
			_n("knoblauch", "Knoblauch", "Ätherische Öle wirken vorbeugend gegen Pilzkrankheiten."),
			_n("zwiebel", "Zwiebel", "Hilft durch ihren Duft Schädlinge zu verwirren."),
			_n("paprika", "Paprika", "Teilt ähnliche Wärme- & Sonnenansprüche (auf ausreichend Luftzug achten)."),
		],
		[
			_n("gurke", "Gurke", "Ähnliche Krankheitsanfälligkeit und hoher Nährstoffbedarf – besser getrennt pflanzen."),
			_n("zucchini", "Zucchini", "Große Blätter nehmen Licht und konkurrieren stark um Wasser & Nährstoffe."),
			_n("", "Kartoffel", "Beide sind Nachtschattengewächse: extrem hohe Gefahr von Kraut- und Braunfäule."),
			_n("", "Fenchel", "Wurzelausscheidungen des Fenchels hemmen Tomaten deutlich."),
		]
	))

	db.eintraege.append(_erstelle_eintrag(
		"basilikum", "Basilikum", "res://Gartenplaner/assets/pflanzen/basilikum.svg",
		"Aromatisches Küchenkraut für warme, windgeschützte Plätze. Triebspitzen regelmäßig ernten fördert buschigen Wuchs.",
		"März – April", "Mai – Juni", "Juni – September",
		Color("#59be64"), 25.0,
		"Sonnig (windgeschützt)", "Mittel (nicht austrocknen)", "18–26 °C (frostempfindlich)",
		[
			_n("tomate", "Tomate", "Schützt die Tomate mit Duftstoffen vor Schädlingen und passt ideal vom Klima."),
			_n("paprika", "Paprika", "Liebt denselben warmen, sonnigen Standort und hält Schädlinge auf Abstand."),
			_n("zucchini", "Zucchini", "Fördert die Bestäubung durch Bienen und schützt vor Mehltau-Anfälligkeit."),
			_n("gurke", "Gurke", "Guter aromatischer Begleiter an warmen, feuchten Tagen."),
			_n("ringelblume", "Ringelblume", "Lockt Bestäuber an und schützt den Boden rundherum."),
		],
		[
			_n("", "Salbei", "Starkes Aroma und sehr unterschiedliche Wasserbedürfnisse (Salbei mag es trocken)."),
			_n("", "Melisse", "Wuchert stark und verdrängt das zartere Basilikum."),
		]
	))

	db.eintraege.append(_erstelle_eintrag(
		"karotte", "Karotte", "res://Gartenplaner/assets/pflanzen/karotte.svg",
		"Mag lockere, steinfreie Erde ohne frischen Mist. Saatbett bis zur Keimung konstant feucht halten.",
		"Keine Vorzucht", "März – Juli", "Juni – Oktober",
		Color("#f08529"), 15.0,
		"Sonnig", "Mittel (gleichmäßig feucht)", "15–20 °C (keimt ab 7 °C)",
		[
			_n("zwiebel", "Zwiebel", "Traumpaar: Zwiebeln vertreiben die Möhrenfliege, Möhren die Zwiebelfliege."),
			_n("knoblauch", "Knoblauch", "Starker Duft schützt zuverlässig vor Wurzel- und Fliegenschädlingen."),
			_n("radieschen", "Radieschen", "Markiert die Reihe früh und lockert den Boden für die langsamere Karotte."),
			_n("salat", "Kopfsalat", "Flachwurzler nutzt die obere Schicht, Karotte wächst tief darunter."),
			_n("tomate", "Tomate", "Harmonische Wurzelschichtung und unproblematische Mischkultur."),
			_n("ringelblume", "Ringelblume", "Wurzeln vertreiben Bodennematoden, ideal für gesundes Wurzelgemüse."),
			_n("buschbohne", "Buschbohne", "Lockert den Boden und liefert wertvollen Stickstoff."),
		],
		[
			_n("", "Petersilie", "Gleiche Pflanzenfamilie (Doldenblütler) – Konkurrenz & gemeinsame Krankheiten."),
			_n("", "Sellerie", "Doldenblütler ziehen dieselben Schädlinge (z. B. Möhrenfliege) an."),
		]
	))

	db.eintraege.append(_erstelle_eintrag(
		"salat", "Kopfsalat", "res://Gartenplaner/assets/pflanzen/salat.svg",
		"Schnellwachsender Klassiker für Frühbeet und Hochbeet. Nicht zu tief setzen, damit das Herz frei bleibt.",
		"Februar – März", "März – August", "Mai – Oktober",
		Color("#84d45b"), 30.0,
		"Sonnig bis halbschattig", "Mittel – hoch (regelmäßig)", "12–18 °C (leicht frostfest)",
		[
			_n("radieschen", "Radieschen", "Beide wachsen schnell und nutzen den Platz optimal ohne Konkurrenz."),
			_n("karotte", "Karotte", "Unterschiedliche Wurzeltiefen sorgen für sehr gute Platzausnutzung."),
			_n("erdbeere", "Erdbeere", "Hält die Erde unter den Erdbeeren schattig und feucht."),
			_n("tomate", "Tomate", "Salat bedeckt den Boden rund um hohe Tomaten als natürlicher Lebendmulch."),
			_n("zwiebel", "Zwiebel", "Schützt vor Blattläusen und nutzt wenig Schattenfläche."),
			_n("knoblauch", "Knoblauch", "Hilft Pilzbefall und Schädlinge am Salat zu reduzieren."),
			_n("buschbohne", "Buschbohne", "Spendet im Hochsommer leichten Schatten gegen schnelles Schießen."),
			_n("gurke", "Gurke", "Ideale schnelle Vorkultur oder Unterpflanzung."),
			_n("ringelblume", "Ringelblume", "Hält Bodenlebewesen gesund und lockt Nützlinge an."),
		],
		[
			_n("", "Petersilie", "Kann das Wachstum von Salat im selben Beet leicht hemmen."),
			_n("", "Sellerie", "Ungünstige Nährstoff- und Duftkonkurrenz."),
		]
	))

	db.eintraege.append(_erstelle_eintrag(
		"erdbeere", "Erdbeere", "res://Gartenplaner/assets/pflanzen/erdbeere.svg",
		"Mehrjährige Naschfrucht für sonnige Beete oder den Hochbeet-Rand. Strohmulch schützt die reifen Früchte vor Schmutz & Fäulnis.",
		"Januar – Februar", "März – April", "Juni – August",
		Color("#e63d5f"), 30.0,
		"Vollsonnig (für Süße)", "Mittel – hoch (Fruchtphase)", "15–22 °C (robust, Blüte schützen)",
		[
			_n("knoblauch", "Knoblauch", "Bester Schutzpartner gegen Grauschimmel und Pilzkrankheiten."),
			_n("zwiebel", "Zwiebel", "Ätherische Öle halten Pilzsporen und Schädlinge zuverlässig fern."),
			_n("salat", "Kopfsalat", "Weiche Lückenfüller, die Unkraut unterdrücken und den Boden feucht halten."),
			_n("radieschen", "Radieschen", "Schnelle Nebenkultur vor dem dichten Erdbeerwachstum."),
			_n("spinat", "Spinat", "Guter Bodendecker, gibt im Herbst/Frühjahr gute Bodenstruktur."),
			_n("ringelblume", "Ringelblume", "Lockt Bestäuber für reichen Fruchtansatz an."),
			_n("buschbohne", "Buschbohne", "Lockert den Boden und liefert dezent Stickstoff."),
		],
		[
			_n("", "Kohlarten", "Starke Nährstoffkonkurrenz – Erdbeeren bleiben kleiner und tragen weniger."),
		]
	))

	db.eintraege.append(_erstelle_eintrag(
		"zucchini", "Zucchini", "res://Gartenplaner/assets/pflanzen/zucchini.svg",
		"Ertragreicher Starkzehrer mit großem Platzbedarf. Früchte am besten jung bei 15–20 cm Länge laufend abernten.",
		"April", "Mai – Juni", "Juli – September",
		Color("#409c5a"), 80.0,
		"Sonnig bis halbschattig", "Sehr hoch (große Blätter)", "18–24 °C (frostempfindlich)",
		[
			_n("buschbohne", "Buschbohne", "Bindet Stickstoff im Boden, den der Starkzehrer Zucchini direkt nutzt."),
			_n("zwiebel", "Zwiebel", "Wehrt Schädlinge durch ihren Duft ab und beansprucht wenig Fläche."),
			_n("knoblauch", "Knoblauch", "Hilft gegen Mehltau und andere Pilzerkrankungen."),
			_n("basilikum", "Basilikum", "Stärkt die Pflanze gegen Pilze und lockt Bestäuber an."),
			_n("karotte", "Karotte", "Niedrige Randkultur, die kaum Platz wegnimmt."),
			_n("ringelblume", "Ringelblume", "Fördert Insektenbestäubung für deutlich mehr Zucchini-Früchte."),
			_n("spinat", "Spinat", "Perfekte schnelle Vor- oder Randkultur im Frühjahr."),
		],
		[
			_n("gurke", "Gurke", "Gleiche Familie (Kürbisgewächse): starke Krankheits- und Nährstoffkonkurrenz."),
			_n("tomate", "Tomate", "Beide sind starke Nährstoff- & Platzverbraucher – besser trennen."),
			_n("", "Kartoffel", "Sehr starke Konkurrenz um Raum und Bodennährstoffe."),
		]
	))

	db.eintraege.append(_erstelle_eintrag(
		"radieschen", "Radieschen", "res://Gartenplaner/assets/pflanzen/radieschen.svg",
		"Ideal als schnelle Lückenfüller zwischen langsamer wachsenden Kulturen. Gleichmäßig gießen, sonst werden sie scharf oder holzig.",
		"Keine Vorzucht", "März – September", "April – Oktober",
		Color("#e04a7d"), 12.0,
		"Sonnig bis halbschattig", "Mittel – hoch (konstant)", "10–20 °C (mag kühle Monate)",
		[
			_n("karotte", "Karotte", "Klassiker: Radieschen sind längst geerntet, wenn die Karotte Platz braucht."),
			_n("salat", "Kopfsalat", "Schnelle Mischkultur, lockert den Boden und nutzt jede Lücke."),
			_n("erdbeere", "Erdbeere", "Unkomplizierte Nebenkultur am Beetrand."),
			_n("spinat", "Spinat", "Ähnliches kühles Klima – super für Frühjahrs- und Herbstbeete."),
			_n("buschbohne", "Buschbohne", "Harmonische Nutzung ohne Wurzelkonkurrenz."),
			_n("tomate", "Tomate", "Schnelle Vorkultur am Fuß der Tomatenpflanzen."),
			_n("ringelblume", "Ringelblume", "Hält Erdflöhe und Bodenschädlinge in Schach."),
		],
		[
			_n("gurke", "Gurke", "Gurken vertragen die Konkurrenz im Wurzelbereich schlecht."),
			_n("", "Kohlarten", "Ziehen gemeinsame Schädlinge wie den Erdfloh an."),
		]
	))

	db.eintraege.append(_erstelle_eintrag(
		"paprika", "Paprika", "res://Gartenplaner/assets/pflanzen/paprika.svg",
		"Wärmeliebendes Fruchtgemüse für sonnige, geschützte Lagen oder das Gewächshaus. Die erste Blüte (Königsblüte) kann ausgebrochen werden.",
		"Februar – März", "Mai", "August – Oktober",
		Color("#f0b526"), 45.0,
		"Vollsonnig & sehr warm", "Mittel – hoch (keine Staunässe)", "22–28 °C (sehr frostempfindlich)",
		[
			_n("basilikum", "Basilikum", "Hält Schädlinge fern und teilt die Vorliebe für viel Wärme."),
			_n("tomate", "Tomate", "Ähnliche Standortansprüche an Wärme, Licht und Pflege."),
			_n("karotte", "Karotte", "Flachere/tiefere Bewurzelung ergänzt sich sehr gut im Beet."),
			_n("zwiebel", "Zwiebel", "Schützt die Paprika vorbeugend vor Pilzbefall."),
			_n("ringelblume", "Ringelblume", "Lockt Nützlinge gegen Blattläuse an."),
			_n("spinat", "Spinat", "Guter Bodendecker, solange die Paprika noch klein ist."),
		],
		[
			_n("gurke", "Gurke", "Unterschiedlicher Luftfeuchtebedarf & starke Nährstoffkonkurrenz."),
			_n("", "Fenchel", "Wurzelausscheidungen hemmen das Wachstum deutlich."),
			_n("", "Kartoffel", "Gleiche Familie (Nachtschattengewächse) – Risiko für Pilzkrankheiten."),
		]
	))

	db.eintraege.append(_erstelle_eintrag(
		"zwiebel", "Zwiebel", "res://Gartenplaner/assets/pflanzen/zwiebel.svg",
		"Luftiger, sonniger Platz sorgt dafür, dass das Laub rasch abtrocknet. Gegen Ende der Reifezeit nicht mehr gießen.",
		"Februar (bei Aussaat)", "März – April", "Juli – September",
		Color("#d99443"), 15.0,
		"Sonnig & luftig", "Gering – mittel", "12–22 °C (keimt ab 7 °C)",
		[
			_n("karotte", "Karotte", "Schützen sich gegenseitig vor Möhren- und Zwiebelfliege!"),
			_n("erdbeere", "Erdbeere", "Wehrt Grauschimmel ab und hält das Beet gesund."),
			_n("salat", "Kopfsalat", "Kaum Konkurrenz, hält Schädlinge fern."),
			_n("gurke", "Gurke", "Duft verwirrt Schädlinge und beugt Pilzbefall vor."),
			_n("tomate", "Tomate", "Hält Schädlinge fern und braucht wenig Platz."),
			_n("spinat", "Spinat", "Unkomplizierte Zwischenfrucht mit kurzer Kulturdauer."),
			_n("ringelblume", "Ringelblume", "Schützt den Boden vor schädlichen Nematoden."),
			_n("zucchini", "Zucchini", "Platzsparender Schutzpartner am Rand."),
		],
		[
			_n("buschbohne", "Buschbohne", "Wurzelausscheidungen der Zwiebel hemmen Bohnen stark!"),
			_n("", "Erbsen", "Wie bei Bohnen: starke Unverträglichkeit mit Hülsenfrüchten."),
		]
	))

	db.eintraege.append(_erstelle_eintrag(
		"knoblauch", "Knoblauch", "res://Gartenplaner/assets/pflanzen/knoblauch.svg",
		"Sehr guter Gesundheitsschutz fürs ganze Beet. Staunässe unbedingt vermeiden – mag lockere, gut durchlässige Erde.",
		"Keine Vorzucht", "Okt – Nov oder März", "Juni – August",
		Color("#c9b4cf"), 15.0,
		"Vollsonnig & offen", "Gering (keine Staunässe)", "12–22 °C (braucht Kältereiz)",
		[
			_n("erdbeere", "Erdbeere", "Natürlicher Schutz vor Grauschimmel & Pilzkrankheiten."),
			_n("karotte", "Karotte", "Hält die Möhrenfliege zuverlässig durch Duftstoffe fern."),
			_n("tomate", "Tomate", "Schwefelverbindungen beugen Pilzbefall vor."),
			_n("gurke", "Gurke", "Schützt vor Mehltau und verwirrt Blattläuse."),
			_n("spinat", "Spinat", "Kurze Kulturzeit, verträgt sich hervorragend."),
			_n("ringelblume", "Ringelblume", "Perfektes Gesundheits-Duo im Mischkultur-Beet."),
			_n("zucchini", "Zucchini", "Stärkt die Zucchini gegen Pilzbefall."),
			_n("salat", "Kopfsalat", "Schützt vor Blattläusen und nutzt den Boden optimal."),
		],
		[
			_n("buschbohne", "Buschbohne", "Starke Unverträglichkeit: Knoblauch hemmt das Bohnenwachstum!"),
			_n("", "Erbsen", "Hülsenfrüchte vertragen keine Lauchgewächse in der Nähe."),
		]
	))

	db.eintraege.append(_erstelle_eintrag(
		"buschbohne", "Buschbohne", "res://Gartenplaner/assets/pflanzen/buschbohne.svg",
		"Wertvolle Leguminose: Bindet Stickstoff im Boden und düngt damit ihre Nachbarn. Erst in warmen Boden säen.",
		"April (selten nötig)", "Mai – Juli", "Juli – September",
		Color("#50b059"), 35.0,
		"Sonnig bis halbschattig", "Mittel (Blüte etwas mehr)", "18–25 °C (keimt ab 12 °C)",
		[
			_n("gurke", "Gurke", "Buschbohne liefert Stickstoff, den der Starkzehrer Gurke dringend braucht."),
			_n("zucchini", "Zucchini", "Natürlicher Stickstoff-Lieferant für reiche Zucchini-Ernte."),
			_n("salat", "Kopfsalat", "Gegenseitiger Nutzen: Salat deckt den Boden, Bohne beschattet leicht."),
			_n("radieschen", "Radieschen", "Schnelle Lückenfüller zwischen den Bohnenreihen."),
			_n("spinat", "Spinat", "Gute Bodenbedeckung ohne Nährstoffkonkurrenz."),
			_n("karotte", "Karotte", "Profitiert vom Stickstoff und der lockeren Bodenstruktur."),
			_n("ringelblume", "Ringelblume", "Lockt Nützlinge gegen die Schwarze Bohnenlaus an."),
		],
		[
			_n("zwiebel", "Zwiebel", "Wurzelausscheidungen der Zwiebel hemmen Buschbohnen deutlich!"),
			_n("knoblauch", "Knoblauch", "Lauchgewächse und Hülsenfrüchte unbedingt räumlich trennen!"),
			_n("", "Fenchel", "Hemmt das Wachstum der Bohnen im Wurzelbereich."),
		]
	))

	db.eintraege.append(_erstelle_eintrag(
		"gurke", "Gurke", "res://Gartenplaner/assets/pflanzen/gurke.svg",
		"Wärmeliebendes Fruchtgemüse mit hohem Wasserbedarf. Ideal mit lauwarmem Wasser direkt an der Wurzel gießen.",
		"April", "Mai (nach Eisheiligen)", "Juli – September",
		Color("#3da65d"), 60.0,
		"Sonnig bis halbschattig", "Sehr hoch (konstant feucht)", "20–28 °C (frostempfindlich)",
		[
			_n("buschbohne", "Buschbohne", "Fixiert Stickstoff im Boden – ideal für den Starkzehrer Gurke."),
			_n("zwiebel", "Zwiebel", "Vertreibt Schädlinge wie Blattläuse und Weiße Fliege."),
			_n("knoblauch", "Knoblauch", "Stärkt die Abwehr gegen Mehltau."),
			_n("basilikum", "Basilikum", "Angenehmer Duftpartner für warme Standorte."),
			_n("salat", "Kopfsalat", "Bedeckt den Boden kühl und hält die Feuchtigkeit."),
			_n("spinat", "Spinat", "Schützt die Erde früh im Jahr als Vorkultur."),
			_n("ringelblume", "Ringelblume", "Lockt Bestäuber und natürliche Blattlaus-Fressfeinde an."),
		],
		[
			_n("tomate", "Tomate", "Starke Nährstoff- & Krankheitskonkurrenz – besser in getrennten Beeten."),
			_n("zucchini", "Zucchini", "Gleiche Familie (Kürbisgewächse) – Risiko für Mehltau & Konkurrenz."),
			_n("radieschen", "Radieschen", "Können sich im flachen Wurzelbereich gegenseitig behindern."),
		]
	))

	db.eintraege.append(_erstelle_eintrag(
		"ringelblume", "Ringelblume", "res://Gartenplaner/assets/pflanzen/ringelblume.svg",
		"Die universelle Gesundheits- & Schutzpflanze für jedes Mischkultur-Beet. Lockt Schwebfliegen, Marienkäfer & Bienen an.",
		"März – April", "April – Juni", "Juni – Oktober",
		Color("#f59c24"), 25.0,
		"Sonnig bis halbschattig", "Gering – mittel (robust)", "10–26 °C (sehr robust)",
		[
			_n("tomate", "Tomate", "Vertreibt Nematoden und schützt vor Blattlausbefall."),
			_n("karotte", "Karotte", "Schützt Wurzelgemüse zuverlässig vor Bodenälchen."),
			_n("erdbeere", "Erdbeere", "Lockt Bestäuber für reiche Ernte an."),
			_n("zucchini", "Zucchini", "Verbessert Bestäubung und schützt das Beet."),
			_n("gurke", "Gurke", "Zieht Nützlinge gegen Blattläuse an."),
			_n("buschbohne", "Buschbohne", "Natürlicher Schutz vor Schwarzen Bohnenläusen."),
			_n("salat", "Kopfsalat", "Hält die Erde vital und lockt Nützlinge an."),
			_n("paprika", "Paprika", "Wehrt Schädlinge ab und verschönert den Beetrand."),
			_n("zwiebel", "Zwiebel", "Stärkt die Bodengesundheit rund um Zwiebelgewächse."),
			_n("knoblauch", "Knoblauch", "Hervorragender Randpartner für gesunde Böden."),
			_n("radieschen", "Radieschen", "Hält Erdflöhe fern und lockt Nützlinge an."),
			_n("spinat", "Spinat", "Ergänzt sich ohne jede Konkurrenz."),
			_n("basilikum", "Basilikum", "Bunte, blühfreudige Duftkombination am Beetrand."),
		],
		[]
	))

	db.eintraege.append(_erstelle_eintrag(
		"spinat", "Spinat", "res://Gartenplaner/assets/pflanzen/spinat.svg",
		"Unkomplizierter Bodendecker mit kurzer Kulturdauer. Hinterlässt eine lockere, krümelige Bodenstruktur für Nachfolgekulturen.",
		"Keine Vorzucht", "März – Mai / Aug – Sep", "April – Juni / Sep – Nov",
		Color("#3da35d"), 20.0,
		"Sonnig bis halbschattig", "Mittel (feucht halten)", "8–18 °C (frosthart)",
		[
			_n("erdbeere", "Erdbeere", "Lockerer Bodendecker, stört die Erdbeeren nicht."),
			_n("tomate", "Tomate", "Schnelle Vor-/Unterkultur am Beetrand."),
			_n("radieschen", "Radieschen", "Teilt den kühlen Saisonzeitraum im Frühjahr und Herbst."),
			_n("salat", "Kopfsalat", "Harmonisches Blattgemüse-Team für kühle Wochen."),
			_n("karotte", "Karotte", "Geringe Konkurrenz und gute Bodenpflege."),
			_n("buschbohne", "Buschbohne", "Optimaler Platzfüller vor dem großen Bohnenwachstum."),
			_n("gurke", "Gurke", "Perfekte frühe Vorkultur vor wärmeliebenden Gurken."),
			_n("zucchini", "Zucchini", "Beschattet früh den Boden, bevor die Zucchini Raum braucht."),
			_n("zwiebel", "Zwiebel", "Unkomplizierter Nachbar für eine gesunde Fruchtfolge."),
			_n("knoblauch", "Knoblauch", "Starke Kombination für den Herbst-/Frühjahrsanbau."),
			_n("ringelblume", "Ringelblume", "Hält Schädlinge fern und lockert das Beet optisch auf."),
		],
		[
			_n("", "Mangold", "Gleiche Familie (Gänsefußgewächse) – gemeinsame Krankheiten & Nährstoffe."),
			_n("", "Rote Bete", "Gleiche Familie (Gänsefußgewächse) – besser nicht direkt kombinieren."),
		]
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
	p_abstand: float,
	p_sonne: String,
	p_wasser: String,
	p_temperatur: String,
	p_gute: Array,
	p_schlechte: Array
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
	e.sonne = p_sonne
	e.wasser = p_wasser
	e.temperatur = p_temperatur
	for g: Variant in p_gute:
		if g is Dictionary:
			e.gute_nachbarn.append(g as Dictionary)
	for s: Variant in p_schlechte:
		if s is Dictionary:
			e.schlechte_nachbarn.append(s as Dictionary)
	return e
