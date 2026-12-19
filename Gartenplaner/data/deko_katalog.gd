class_name DekoKatalog
extends RefCounted
## Standard-Einträge des Deko-Katalogs (ab Datenbank-Version 5).
##
## Zeile: [id, Name, Kategorie (DekoEintrag.Kategorie), Zeichenstil, Farbe,
##         Breite, Tiefe, Höhe (cm), Merkmale, Beschreibung]

const STANDARD: Array = [
	# --- Sitzen & Liegen ---
	["gartenstuhl", "Gartenstuhl", 0, "stuhl", "#9b6f47", 55, 60, 90, "", "Klassischer Holzstuhl für Terrasse und Sitzplatz."],
	["klappstuhl", "Klappstuhl (Metall)", 0, "stuhl", "#5a7080", 45, 50, 85, "", "Platzsparend, schnell weggeräumt."],
	["sonnenliege", "Sonnenliege", 0, "liegestuhl", "#d8d0c0", 70, 195, 40, "", "Liege mit verstellbarer Rückenlehne. Plane etwas Platz zum Aufstehen daneben ein."],
	["liegestuhl", "Liegestuhl (Holz)", 0, "liegestuhl", "#c08a50", 60, 120, 90, "", "Klappbarer Strandkorb-Klassiker mit Stoffbespannung."],
	["gartenbank", "Gartenbank", 0, "bank", "#8a5a35", 150, 60, 85, "", "Bank für zwei bis drei Personen. Unter einem Baum entsteht ein schattiger Lieblingsplatz."],
	["loungesessel", "Loungesessel", 0, "sessel", "#6a6a6a", 80, 80, 75, "", "Gepolsterter Sessel aus wetterfestem Geflecht."],
	["loungesofa", "Lounge-Sofa", 0, "sofa", "#707070", 200, 85, 70, "", "Bequemes Sofa für den Abend auf der Terrasse."],
	["haengematte", "Hängematte mit Gestell", 0, "haengematte", "#d0a050", 320, 120, 110, "", "Freistehendes Gestell, keine Bäume nötig."],
	# --- Essen & Grillen ---
	["tisch_eckig", "Gartentisch (eckig)", 1, "tisch_eckig", "#a0784a", 160, 90, 75, "", "Tisch für vier bis sechs Personen. Rechne rundherum 70 cm für Stühle."],
	["tisch_rund", "Gartentisch (rund)", 1, "tisch_rund", "#a0784a", 110, 110, 75, "", "Runder Tisch für vier Personen."],
	["bistrotisch", "Bistrotisch", 1, "tisch_rund", "#4a5a50", 60, 60, 72, "", "Kleiner Tisch für Balkon oder Frühstücksecke."],
	["bierzeltgarnitur", "Bierzeltgarnitur", 1, "bierzeltgarnitur", "#b88a50", 220, 170, 77, "", "Tisch mit zwei Bänken für Feste, klappbar."],
	["kugelgrill", "Kugelgrill", 1, "grill_kugel", "#2a2a2a", 60, 60, 100, "", "Holzkohlegrill mit Deckel. Mindestens 1 m Abstand zu Hecken und Holz halten."],
	["gasgrill", "Gasgrill", 1, "grill_gas", "#3a3f45", 140, 60, 115, "", "Gasgrill mit Seitenablagen."],
	["feuerschale", "Feuerschale", 1, "feuerschale", "#5a3a2a", 80, 80, 40, "", "Für Lagerfeuer-Abende. Auf nicht brennbarem Untergrund aufstellen."],
	["pizzaofen", "Pizzaofen", 1, "pizzaofen", "#b0704a", 100, 110, 120, "", "Gemauerter oder fertiger Holzofen."],
	# --- Spielen ---
	["sandkasten", "Sandkasten", 2, "sandkasten", "#a0784a", 150, 150, 30, "", "Mit Deckel abdecken, damit keine Katzen hineingehen. Halbschattig aufstellen."],
	["rutsche", "Kinderrutsche", 2, "rutsche", "#e0503a", 70, 300, 180, "", "Freistehende Rutsche. Im Auslauf 2 m Platz frei lassen."],
	["schaukel", "Doppelschaukel", 2, "schaukel", "#8a5a35", 300, 150, 220, "", "Schaukelgestell mit zwei Sitzen. Vor und hinter der Schaukel je 2 m freihalten."],
	["trampolin", "Trampolin", 2, "trampolin", "#2a5a9a", 366, 366, 90, "", "Trampolin mit Sicherheitsnetz, 3,66 m Durchmesser."],
	["spielhaus", "Spielhaus", 2, "spielhaus", "#c08a50", 150, 150, 170, "", "Kleines Holzhaus zum Verstecken und Spielen."],
	["klettergeruest", "Klettergerüst", 2, "klettergeruest", "#8a5a35", 250, 200, 220, "", "Kletterturm mit Plattform."],
	["wippe", "Wippe", 2, "wippe", "#3a8ad0", 200, 40, 60, "", "Wippe für zwei Kinder."],
	["fussballtor", "Fußballtor", 2, "fussballtor", "#f0f0f0", 180, 80, 120, "", "Kleines Tor für den Rasen."],
	# --- Wasser ---
	["gartenteich", "Gartenteich", 3, "teich", "#3a7ab0", 300, 200, 0, "insekten voegel igel", "Ein Teich mit flachem Ufer ist Tränke für Vögel, Insekten und Igel und Lebensraum für Libellen und Molche."],
	["pool", "Pool", 3, "pool", "#4ab0e0", 400, 200, 120, "", "Aufstellpool oder eingelassenes Becken."],
	["vogeltraenke", "Vogeltränke", 3, "vogeltraenke", "#a0a8b0", 45, 45, 60, "voegel insekten", "Flache Schale mit Steinen als Landeplatz. Täglich frisches Wasser einfüllen."],
	["regentonne", "Regentonne", 3, "regentonne", "#3a6a3a", 70, 70, 100, "", "Regenwasser ist kalkarm und ideal zum Gießen. Mit Deckel sichern."],
	["zierbrunnen", "Zierbrunnen", 3, "brunnen", "#a0a8b0", 120, 120, 80, "voegel", "Plätschernder Brunnen, an dem auch Vögel trinken."],
	# --- Schatten ---
	["sonnenschirm", "Sonnenschirm", 4, "sonnenschirm", "#e8d8b0", 300, 300, 250, "", "Großer Schirm mit Ständer, 3 m Durchmesser."],
	["pavillon", "Pavillon", 4, "pavillon", "#f0f0f0", 300, 300, 260, "", "Überdachter Sitzplatz, auch bei Regen nutzbar."],
	["pergola", "Pergola", 4, "pergola", "#8a5a35", 400, 300, 250, "", "Mit Wein, Clematis oder Geißblatt beranken für natürlichen Schatten."],
	# --- Tierhilfen ---
	["insektenhotel", "Insektenhotel", 5, "insektenhotel", "#a0784a", 60, 30, 120, "insekten nuetzlinge", "Nisthilfe für Wildbienen: Hartholz mit sauberen Bohrlöchern (3–9 mm) und Schilfröhrchen. Sonnig nach Südosten aufstellen."],
	["sandarium", "Sandarium", 5, "sandflaeche", "#e0c890", 120, 100, 40, "insekten", "Offene, sonnige Fläche aus ungewaschenem Sand. Rund drei Viertel der Wildbienen nisten im Boden."],
	["nistkasten", "Nistkasten", 5, "nistkasten", "#8a6a45", 30, 30, 40, "voegel", "Für Meisen und Spatzen. In 2–3 m Höhe nach Osten oder Südosten aufhängen, im Herbst reinigen."],
	["fledermauskasten", "Fledermauskasten", 5, "nistkasten", "#5a4a40", 30, 15, 50, "fledermaeuse", "Tagesversteck für Fledermäuse. In 3–5 m Höhe an einer sonnigen Hauswand anbringen."],
	["igelhaus", "Igelhaus", 5, "igelhaus", "#8a6a45", 50, 40, 35, "igel", "Winterquartier für Igel. An einer ruhigen, schattigen Stelle aufstellen und mit Laub abdecken."],
	["totholzhecke", "Totholzhecke (Benjeshecke)", 5, "totholz", "#6a4a30", 300, 80, 100, "igel voegel insekten", "Locker aufgeschichtete Äste zwischen Pfählen. Unterschlupf für Igel, Zaunkönig und viele Insekten."],
	["laubhaufen", "Laub- und Reisighaufen", 5, "laubhaufen", "#a0703a", 150, 120, 60, "igel insekten", "Im Herbst einfach liegen lassen: Igel überwintern darin, im Frühling finden sie Futter."],
	["steinhaufen", "Lesesteinhaufen", 5, "steinhaufen", "#9a9a90", 150, 100, 60, "insekten", "Sonnige Steine speichern Wärme: ein Zuhause für Eidechsen, Wildbienen und Käfer."],
	# --- Nutzen & Arbeit ---
	["komposter", "Komposter", 6, "kompost", "#3a3a3a", 100, 100, 90, "", "Halbschattig und auf offenem Boden aufstellen, damit Regenwürmer hineinkommen."],
	["gewaechshaus", "Gewächshaus", 6, "gewaechshaus", "#c8e0e8", 250, 300, 230, "", "Verlängert die Saison für Tomaten, Paprika und Gurken. Mit der Längsseite nach Süden ausrichten."],
	["fruehbeet", "Frühbeet", 6, "fruehbeet", "#c8e0e8", 120, 80, 40, "", "Kasten mit Glas- oder Kunststoffdeckel für frühe Aussaaten."],
	["waeschespinne", "Wäschespinne", 6, "waescheleine", "#c0c0c0", 300, 300, 180, "", "Platz rundherum zum Aufhängen einplanen."],
	["muelltonnen", "Mülltonnen-Box", 6, "muelltonnen", "#4a4a4a", 150, 70, 120, "", "Verkleidung für zwei Tonnen. Mit Dachbegrünung wird sie zur Mini-Wiese."],
	["fahrradstaender", "Fahrradständer", 6, "fahrradstaender", "#8a9098", 200, 80, 80, "", "Für vier Fahrräder."],
	# --- Deko & Licht ---
	["pflanzkuebel", "Pflanzkübel", 7, "kuebel", "#b06a4a", 60, 60, 60, "", "Großer Topf für Kräuter, Säulenobst oder Sommerblumen."],
	["gartenlaterne", "Gartenlaterne", 7, "laterne", "#3a3a3a", 30, 30, 80, "", "Warmweißes Licht stört Insekten am wenigsten. Nur bei Bedarf einschalten."],
	["gartenzwerg", "Gartenzwerg", 7, "figur", "#d04a3a", 20, 20, 35, "", "Der Wächter des Gartens."],
	["skulptur", "Skulptur", 7, "figur", "#9a9a9a", 50, 50, 150, "", "Stein- oder Metallfigur als Blickfang."],
	["rosenbogen", "Rosenbogen", 7, "rankbogen", "#3a3a3a", 140, 50, 230, "", "Für Kletterrosen, Clematis oder Bohnen. Am Weg ein schöner Durchgang."],
]


static func erstelle_standard() -> Array[DekoEintrag]:
	var liste: Array[DekoEintrag] = []
	for z: Array in STANDARD:
		liste.append(erstelle_eintrag(z))
	return liste


static func erstelle_eintrag(z: Array) -> DekoEintrag:
	var d: DekoEintrag = DekoEintrag.new()
	d.id = String(z[0])
	d.deko_name = String(z[1])
	d.kategorie = int(z[2]) as DekoEintrag.Kategorie
	d.stil = String(z[3])
	d.farbe = Color(String(z[4]))
	d.breite_cm = float(z[5])
	d.tiefe_cm = float(z[6])
	d.hoehe_cm = float(z[7])
	d.merkmale = PflanzenMerkmale.aus_text(String(z[8]))
	d.beschreibung = String(z[9])
	return d
