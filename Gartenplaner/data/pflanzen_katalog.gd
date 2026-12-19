class_name PflanzenKatalog
extends RefCounted
## Standard-Daten ab Datenbank-Version 5:
##   BESTAND:      Art, Blütezeit und Merkmale der 60 Pflanzen, die es schon vorher gab
##   NEUE_PFLANZEN: Kräuter, Blumen, Stauden, Zwiebelblumen, Sträucher und Bäume aus Europa
##   BEZIEHUNGEN:  Mischkultur-Beziehungen der neuen Pflanzen
##
## Wuchs der alten Pflanzen steht in PflanzenWuchsDaten, die neuen bringen ihn hier selbst mit.
## Werte gelten für eine ausgewachsene Pflanze im Garten, Obstbäume als Halbstamm auf
## mittelstark wachsender Unterlage. Gehölze, Stauden und Zwiebeln kauft man meist als Pflanze:
## Sie haben Keimrate 1.0 (= keine Reserve nötig) und "Aussaat" bedeutet dort Pflanzzeit.
##
## Jede Zeile von NEUE_PFLANZEN steht auf einer Zeile, damit sie leicht zu lesen ist
## (das Skript tools/pflanzen_icons.py liest sie für die Symbole):
##   0 id, 1 Name, 2 Familie, 3 Art (PflanzenMerkmale.Art), 4 mehrjährig,
##   5 Licht (0 vollsonnig … 3 Schatten), 6 Wasser (0 gering … 2 hoch), 7 Nährstoff (0 schwach … 2 stark),
##   8 Temperatur min, 9 Temperatur max, 10 frostempfindlich,
##   11 Vorzucht, 12 Aussaat/Pflanzung, 13 Ernte, 14 Blüte (Monate 1–12),
##   15 Farbe, 16 Höhe, 17 Breite, 18 Wurzelbreite, 19 Wurzeltiefe (cm), 20 Keimrate,
##   21 Merkmale (durch Leerzeichen getrennt), 22 Beschreibung

## id -> [Art, Blütemonate, Merkmale]
const BESTAND: Dictionary = {
	"tomate": [0, [6, 7, 8], ""],
	"basilikum": [1, [7, 8, 9], "bienenweide"],
	"karotte": [0, [], "schmetterlinge"],
	"salat": [0, [], ""],
	"erdbeere": [0, [4, 5, 6], "bienenweide"],
	"zucchini": [0, [6, 7, 8, 9], "bienenweide"],
	"radieschen": [0, [], ""],
	"paprika": [0, [6, 7, 8], ""],
	"zwiebel": [0, [], ""],
	"knoblauch": [0, [], "pflegeleicht"],
	"buschbohne": [0, [6, 7, 8], ""],
	"gurke": [0, [6, 7, 8], "insekten"],
	"ringelblume": [2, [6, 7, 8, 9, 10], "bienenweide schmetterlinge nuetzlinge pflegeleicht"],
	"spinat": [0, [], ""],
	"kartoffel": [0, [6, 7], ""],
	"fenchel": [0, [7, 8], "nuetzlinge schmetterlinge"],
	"petersilie": [1, [], "schmetterlinge"],
	"sellerie": [0, [], ""],
	"kohl": [0, [], ""],
	"erbse": [0, [5, 6], ""],
	"salbei": [1, [5, 6, 7], "bienenweide trocken pflegeleicht"],
	"melisse": [1, [6, 7, 8], "bienenweide pflegeleicht"],
	"mangold": [0, [], ""],
	"rote_bete": [0, [], ""],
	"stangenbohne": [0, [7, 8], ""],
	"dicke_bohne": [0, [5, 6], "bienenweide"],
	"porree": [0, [], ""],
	"kohlrabi": [0, [], ""],
	"brokkoli": [0, [], ""],
	"blumenkohl": [0, [], ""],
	"rosenkohl": [0, [], ""],
	"gruenkohl": [0, [], ""],
	"chinakohl": [0, [], ""],
	"kuerbis": [0, [6, 7, 8], "bienenweide"],
	"feldsalat": [0, [], "pflegeleicht"],
	"rucola": [0, [6, 7], "pflegeleicht"],
	"pastinake": [0, [], ""],
	"rettich": [0, [], ""],
	"mais": [0, [7, 8], ""],
	"aubergine": [0, [6, 7, 8], ""],
	"endivie": [0, [], ""],
	"schwarzwurzel": [0, [], ""],
	"meerrettich": [0, [6], "pflegeleicht"],
	"rhabarber": [0, [5, 6], "pflegeleicht"],
	"spargel": [0, [], ""],
	"schnittlauch": [1, [5, 6, 7], "bienenweide pflegeleicht"],
	"dill": [1, [7, 8], "nuetzlinge schmetterlinge"],
	"thymian": [1, [5, 6, 7], "bienenweide schmetterlinge trocken pflegeleicht"],
	"rosmarin": [1, [3, 4, 5], "bienenweide trocken"],
	"oregano": [1, [7, 8, 9], "heimisch bienenweide schmetterlinge trocken pflegeleicht"],
	"minze": [1, [7, 8, 9], "bienenweide schmetterlinge pflegeleicht"],
	"koriander": [1, [6, 7], "nuetzlinge"],
	"bohnenkraut": [1, [7, 8, 9], "bienenweide trocken"],
	"kerbel": [1, [5, 6], ""],
	"liebstoeckel": [1, [7, 8], "nuetzlinge pflegeleicht"],
	"borretsch": [1, [6, 7, 8, 9], "bienenweide pflegeleicht"],
	"lavendel": [1, [6, 7, 8], "bienenweide schmetterlinge trocken"],
	"tagetes": [2, [6, 7, 8, 9, 10], "nuetzlinge pflegeleicht"],
	"kapuzinerkresse": [2, [6, 7, 8, 9, 10], "nuetzlinge schmetterlinge pflegeleicht"],
	"sonnenblume": [2, [7, 8, 9], "bienenweide voegel nuetzlinge pflegeleicht"],
}

const NEUE_PFLANZEN: Array = [
	# --- Kräuter ---
	["majoran", "Majoran", "Lippenblütler", 1, false, 0, 0, 0, 15, 25, true, [3, 4], [5], [6, 7, 8, 9], [7, 8], "#9cc46a", 30, 25, 15, 20, 0.6, "bienenweide schmetterlinge trocken", "Wärmeliebendes Würzkraut für Kartoffel- und Fleischgerichte. Kurz vor der Blüte ernten, dann ist das Aroma am stärksten."],
	["estragon", "Estragon", "Korbblütler", 1, true, 1, 1, 1, 10, 25, false, [], [4, 5], [5, 6, 7, 8, 9], [8, 9], "#6aa84f", 100, 50, 35, 40, 1.0, "pflegeleicht", "Mehrjähriges Würzkraut. Französischer Estragon wird nur über Stecklinge vermehrt und schmeckt feiner als der russische."],
	["ysop", "Ysop", "Lippenblütler", 1, true, 0, 0, 0, 10, 25, false, [3], [4, 5], [6, 7, 8, 9], [7, 8, 9], "#5a6fd6", 50, 40, 25, 40, 0.7, "bienenweide schmetterlinge trocken pflegeleicht", "Halbstrauch mit blauen Lippenblüten, die von Bienen und Hummeln umschwärmt werden. Passt in Kräuterspirale und Kiesbeet."],
	["currykraut", "Currykraut", "Korbblütler", 1, true, 0, 0, 0, 5, 30, true, [], [5], [5, 6, 7, 8, 9], [7, 8], "#c8c470", 40, 40, 25, 30, 1.0, "trocken", "Silbriger Halbstrauch mit Curryduft. Braucht einen trockenen, sonnigen Platz und im Winter Schutz vor Nässe."],
	["pimpinelle", "Kleiner Wiesenknopf", "Rosengewächse", 1, true, 1, 1, 0, 5, 25, false, [], [3, 4, 5], [4, 5, 6, 7, 8, 9, 10], [5, 6, 7], "#8bbd6b", 40, 30, 20, 40, 0.7, "heimisch trocken pflegeleicht", "Auch Pimpinelle genannt. Gurkenartig schmeckende Blätter für die Frankfurter Grüne Soße, heimische Wildpflanze."],
	["sauerampfer", "Sauerampfer", "Knöterichgewächse", 1, true, 2, 1, 1, 5, 22, false, [], [3, 4, 8], [4, 5, 6, 7, 8, 9], [5, 6], "#4d9a45", 60, 30, 20, 40, 0.75, "heimisch schmetterlinge pflegeleicht", "Säuerliche Blätter für Suppen und Salate. Blütenstände früh entfernen, dann bleiben die Blätter zart. Raupenfutter des Dukatenfalters."],
	["baerlauch", "Bärlauch", "Lauchgewächse", 1, true, 3, 1, 1, 5, 20, false, [], [9, 10], [3, 4], [4, 5], "#3b8f3e", 30, 15, 10, 20, 1.0, "heimisch bienenweide pflegeleicht", "Waldpflanze für feuchten, humusreichen Schatten unter Bäumen. Breitet sich von selbst aus. Nicht mit Maiglöckchen verwechseln!"],
	["waldmeister", "Waldmeister", "Rötegewächse", 1, true, 3, 1, 0, 5, 20, false, [], [3, 4, 9], [4, 5], [4, 5], "#5fae5a", 20, 30, 15, 15, 1.0, "heimisch igel pflegeleicht", "Duftender Bodendecker für den Schatten unter Gehölzen. Vor der Blüte für Maibowle ernten."],
	["kamille", "Echte Kamille", "Korbblütler", 1, false, 0, 0, 0, 10, 25, false, [], [3, 4, 5, 9], [6, 7, 8], [5, 6, 7, 8], "#f2e8a0", 40, 20, 10, 20, 0.7, "heimisch bienenweide nuetzlinge pflegeleicht", "Klassische Heilpflanze. Lichtkeimer: Samen nur andrücken. Die Blütenköpfchen werden für Tee gesammelt."],
	["gartenkresse", "Gartenkresse", "Kreuzblütler", 1, false, 2, 1, 0, 10, 22, false, [], [3, 4, 5, 6, 7, 8, 9], [3, 4, 5, 6, 7, 8, 9, 10], [], "#7cc35c", 20, 8, 5, 10, 0.9, "pflegeleicht", "Wächst so schnell wie kaum etwas anderes: nach 7 bis 10 Tagen erntereif. Ideal als Lückenfüller."],
	["beinwell", "Beinwell", "Raublattgewächse", 1, true, 2, 2, 2, 5, 25, false, [], [4, 5, 9], [5, 6, 7, 8, 9], [5, 6, 7, 8], "#7a5aa0", 100, 60, 45, 100, 1.0, "heimisch bienenweide pflegeleicht", "Wertvoller Dünger: Die Blätter ergeben eine kaliumreiche Jauche. Hummeln lieben die Glockenblüten. Breitet sich gern aus."],
	["brennnessel", "Große Brennnessel", "Brennnesselgewächse", 1, true, 2, 1, 2, 5, 25, false, [], [4, 5], [4, 5, 6, 7, 8, 9], [6, 7, 8, 9], "#3e7d3a", 150, 60, 40, 50, 0.6, "heimisch schmetterlinge nuetzlinge pflegeleicht", "Futterpflanze für die Raupen von Tagpfauenauge, Kleinem Fuchs und Admiral. Junge Triebe als Spinat oder Tee, Blätter als Jauche."],
	["schnittknoblauch", "Schnittknoblauch", "Lauchgewächse", 1, true, 1, 1, 1, 5, 25, false, [3], [4, 5], [5, 6, 7, 8, 9], [8, 9], "#e8e8e0", 40, 20, 15, 25, 0.7, "bienenweide pflegeleicht", "Wie Schnittlauch, aber mit mildem Knoblaucharoma. Die weißen Blütendolden im Spätsommer sind bei Bienen beliebt."],
	["zitronenverbene", "Zitronenverbene", "Eisenkrautgewächse", 1, true, 0, 1, 1, 10, 30, true, [], [5], [6, 7, 8, 9], [7, 8], "#a8d070", 120, 80, 40, 40, 1.0, "", "Intensiver Zitronenduft für Tee und Desserts. Nicht winterhart: im Kübel kühl und hell überwintern."],
	["kuemmel", "Kümmel", "Doldenblütler", 1, false, 1, 1, 1, 10, 22, false, [], [4, 5, 8], [7, 8], [5, 6], "#d8d0b0", 70, 30, 15, 60, 0.7, "heimisch nuetzlinge", "Zweijährig: Im ersten Jahr wachsen die Blätter, im zweiten die Samen. Die Dolden locken Schwebfliegen und Schlupfwespen an."],
	# --- Sommerblumen (ein- und zweijährig) ---
	["phacelia", "Phacelia (Bienenfreund)", "Raublattgewächse", 2, false, 1, 0, 0, 8, 25, false, [], [4, 5, 6, 7, 8], [], [6, 7, 8, 9], "#8a7ad8", 60, 25, 15, 30, 0.85, "bienenweide nuetzlinge pflegeleicht", "Eine der besten Bienenweiden überhaupt und eine schnelle Gründüngung. Mit keinem Gemüse verwandt, passt daher in jede Fruchtfolge."],
	["kornblume", "Kornblume", "Korbblütler", 2, false, 0, 0, 0, 5, 25, false, [], [3, 4, 5, 9], [], [6, 7, 8, 9], "#3d6fd8", 70, 25, 15, 30, 0.8, "heimisch bienenweide schmetterlinge nuetzlinge ungefuellt trocken pflegeleicht", "Heimische Ackerwildblume mit leuchtend blauen Blüten. Sät sich selbst aus und liebt magere Böden."],
	["klatschmohn", "Klatschmohn", "Mohngewächse", 2, false, 0, 0, 0, 5, 25, false, [], [3, 4, 9, 10], [], [5, 6, 7], "#e0302a", 60, 20, 10, 40, 0.7, "heimisch bienenweide ungefuellt trocken pflegeleicht", "Kurzlebige Ackerwildblume mit viel Pollen. Direkt säen: Mohn verträgt kein Umpflanzen."],
	["kornrade", "Kornrade", "Nelkengewächse", 2, false, 0, 0, 0, 5, 25, false, [], [3, 4, 9], [], [6, 7, 8], "#b0508a", 80, 20, 10, 30, 0.75, "heimisch schmetterlinge fledermaeuse ungefuellt trocken", "Selten gewordene Ackerwildblume. Wird von Tag- und Nachtfaltern besucht. Die Samen sind giftig."],
	["zinnie", "Zinnie", "Korbblütler", 2, false, 0, 1, 1, 15, 30, true, [3, 4], [5], [], [7, 8, 9, 10], "#f06a3c", 60, 30, 20, 30, 0.8, "schmetterlinge bienenweide", "Leuchtende Sommer- und Schnittblume. Ungefüllte Sorten sind ein Magnet für Schmetterlinge."],
	["cosmea", "Cosmea (Schmuckkörbchen)", "Korbblütler", 2, false, 0, 0, 0, 12, 30, true, [3, 4], [5], [], [7, 8, 9, 10], "#e06ab0", 120, 50, 30, 40, 0.85, "bienenweide schmetterlinge nuetzlinge ungefuellt pflegeleicht", "Luftige, hohe Sommerblume mit offenen Schalenblüten. Blüht bis zum Frost, wenn Verblühtes entfernt wird."],
	["jungfer_im_gruenen", "Jungfer im Grünen", "Hahnenfußgewächse", 2, false, 1, 0, 0, 8, 25, false, [], [3, 4, 9], [], [6, 7, 8], "#7ea6e0", 45, 20, 10, 25, 0.75, "bienenweide ungefuellt trocken pflegeleicht", "Zarte blaue Blüten in feinem Laub, danach dekorative Samenkapseln. Sät sich selbst aus."],
	["loewenmaeulchen", "Löwenmäulchen", "Wegerichgewächse", 2, false, 1, 1, 1, 10, 25, false, [2, 3], [5], [], [6, 7, 8, 9, 10], "#e8607a", 60, 25, 15, 25, 0.7, "bienenweide", "Hummeln öffnen die Blüten mit ihrem Gewicht. Gute Schnittblume für Beet und Balkon."],
	["duftwicke", "Duftwicke", "Hülsenfrüchtler", 2, false, 1, 1, 1, 10, 22, false, [2, 3], [4, 5], [], [6, 7, 8], "#c890e0", 180, 30, 20, 40, 0.75, "bienenweide fledermaeuse", "Kletternde Sommerblume mit starkem Duft. Braucht eine Rankhilfe, regelmäßiges Abschneiden der Blüten verlängert die Blüte."],
	["strohblume", "Strohblume", "Korbblütler", 2, false, 0, 0, 0, 12, 30, true, [3, 4], [5], [], [7, 8, 9], "#f0b040", 80, 30, 20, 30, 0.75, "schmetterlinge trocken", "Papierartige Blüten, die getrocknet jahrelang halten. Liebt Sonne und Trockenheit."],
	["geranie", "Geranie (Pelargonie)", "Storchschnabelgewächse", 2, false, 0, 1, 2, 12, 30, true, [], [5], [], [5, 6, 7, 8, 9, 10], "#e0303a", 40, 35, 20, 25, 1.0, "trocken", "Beliebteste Balkonblume. Wird als Jungpflanze gekauft, verträgt kurze Trockenheit und blüht den ganzen Sommer. Für Insekten kaum nützlich."],
	["petunie", "Petunie", "Nachtschattengewächse", 2, false, 0, 2, 2, 15, 30, true, [2, 3], [5], [], [5, 6, 7, 8, 9, 10], "#9b40c0", 30, 40, 20, 20, 0.7, "fledermaeuse", "Üppiger Blütenteppich für Balkonkästen und Ampeln. Starkzehrer: wöchentlich düngen. Duftet abends und lockt Nachtfalter."],
	["fuchsie", "Fuchsie", "Nachtkerzengewächse", 2, false, 2, 2, 1, 12, 25, true, [], [5], [], [6, 7, 8, 9, 10], "#c0306a", 60, 50, 25, 30, 1.0, "", "Hängende Glöckchenblüten für den Halbschatten. Hell und kühl überwintert blüht sie viele Jahre."],
	["begonie", "Begonie", "Schiefblattgewächse", 2, false, 2, 1, 1, 15, 28, true, [1, 2], [5], [], [5, 6, 7, 8, 9, 10], "#f05a50", 30, 30, 15, 20, 1.0, "pflegeleicht", "Robuste Beet- und Balkonpflanze für den Halbschatten. Knollenbegonien kann man frostfrei überwintern."],
	["fleissiges_lieschen", "Fleißiges Lieschen", "Balsaminengewächse", 2, false, 3, 2, 1, 15, 28, true, [2, 3], [5], [], [5, 6, 7, 8, 9, 10], "#f07aa8", 30, 30, 15, 15, 0.75, "", "Blüht unermüdlich auch im Schatten. Braucht gleichmäßige Feuchte und verträgt keinen Frost."],
	["lobelie", "Männertreu (Lobelie)", "Glockenblumengewächse", 2, false, 1, 2, 1, 12, 25, true, [2, 3], [5], [], [5, 6, 7, 8, 9], "#3a4fd0", 15, 20, 10, 15, 0.7, "", "Kleine blaue Blüten für Kastenränder und Ampeln. Nach der ersten Blüte zurückschneiden, dann blüht sie erneut."],
	["verbene", "Patagonisches Eisenkraut", "Eisenkrautgewächse", 2, false, 0, 0, 1, 12, 30, true, [2, 3], [5], [], [7, 8, 9, 10], "#8a5ad0", 150, 40, 20, 40, 0.6, "bienenweide schmetterlinge trocken pflegeleicht", "Hohe, luftige Stiele mit violetten Blütenköpfchen, ein Schmetterlingsmagnet. Sät sich in milden Gegenden selbst aus."],
	["vergissmeinnicht", "Vergissmeinnicht", "Raublattgewächse", 2, false, 2, 1, 1, 5, 20, false, [], [5, 6, 7], [], [4, 5, 6], "#5aa0f0", 25, 20, 10, 15, 0.7, "heimisch bienenweide pflegeleicht", "Zweijährig: im Sommer säen, im nächsten Frühling blüht ein blauer Teppich. Sät sich selbst aus."],
	["hornveilchen", "Hornveilchen", "Veilchengewächse", 2, true, 2, 1, 1, 0, 20, false, [6, 7], [3, 9, 10], [], [3, 4, 5, 6, 9, 10], "#8060c0", 15, 20, 10, 15, 0.75, "pflegeleicht", "Kleinblütiger Verwandter des Stiefmütterchens. Blüht im Frühling und im Herbst, viele Sorten sind ausdauernd."],
	["bartnelke", "Bartnelke", "Nelkengewächse", 2, false, 1, 1, 1, 5, 25, false, [], [5, 6], [], [6, 7], "#d03a60", 50, 25, 15, 25, 0.75, "schmetterlinge", "Zweijährige Bauerngartenblume mit duftenden Blütenbüscheln. Wird von Tagfaltern gern besucht."],
	["goldlack", "Goldlack", "Kreuzblütler", 2, false, 0, 0, 1, 5, 22, false, [], [5, 6], [], [4, 5], "#e09020", 50, 25, 15, 30, 0.7, "bienenweide trocken", "Zweijährig mit stark duftenden Blüten im Frühjahr, frühe Nahrung für Bienen. Mag Kalk."],
	["ziertabak", "Ziertabak", "Nachtschattengewächse", 2, false, 1, 1, 1, 15, 28, true, [3], [5], [], [6, 7, 8, 9], "#f0f0d8", 100, 40, 20, 30, 0.7, "fledermaeuse", "Öffnet seine weißen Blüten abends und duftet dann stark. Lockt Nachtfalter und damit Fledermäuse an."],
	["wunderblume", "Wunderblume", "Wunderblumengewächse", 2, false, 1, 1, 1, 15, 30, true, [3, 4], [5], [], [7, 8, 9, 10], "#e8409a", 80, 60, 30, 40, 0.75, "fledermaeuse pflegeleicht", "Die Blüten öffnen sich erst am späten Nachmittag und duften bis zum Morgen. Die Knollen lassen sich wie Dahlien überwintern."],
	["nachtviole", "Nachtviole", "Kreuzblütler", 2, true, 2, 1, 1, 5, 22, false, [], [5, 6], [], [5, 6, 7], "#c8a0e0", 80, 40, 20, 30, 0.75, "fledermaeuse schmetterlinge", "Duftet besonders abends. Futter für die Raupen des Aurorafalters. Kurzlebig, sät sich aber selbst aus."],
	["portulakroeschen", "Portulakröschen", "Portulakgewächse", 2, false, 0, 0, 0, 18, 35, true, [3, 4], [5], [], [6, 7, 8, 9], "#f04a8a", 15, 25, 10, 15, 0.75, "trocken", "Sukkulenter Sommerblüher für die heißesten Ecken. Öffnet seine Blüten nur bei Sonne."],
	["dahlie", "Dahlie", "Korbblütler", 2, false, 0, 1, 2, 15, 28, true, [3, 4], [5], [], [7, 8, 9, 10], "#e0402a", 100, 60, 40, 40, 1.0, "schmetterlinge", "Prächtige Knollenblume. Ungefüllte Sorten wie 'Bishop of Llandaff' sind wertvoll für Bienen. Die Knollen frostfrei überwintern."],
	["gladiole", "Gladiole", "Schwertliliengewächse", 2, false, 0, 1, 1, 15, 28, true, [], [4, 5], [], [7, 8, 9], "#f06a8a", 120, 20, 15, 20, 1.0, "", "Hohe Schnittblume aus Knollen. Gestaffelt gepflanzt blüht es den ganzen Sommer. Im Herbst ausgraben."],
	# --- Stauden ---
	["sonnenhut", "Purpur-Sonnenhut", "Korbblütler", 2, true, 0, 0, 1, 5, 30, false, [], [4, 5, 9], [], [7, 8, 9], "#c04a8a", 100, 50, 30, 40, 1.0, "bienenweide schmetterlinge voegel ungefuellt trocken pflegeleicht", "Robuste Präriestaude mit großen Blüten. Samenstände über den Winter stehen lassen: Futter für Distelfinken."],
	["rudbeckia", "Gelber Sonnenhut", "Korbblütler", 2, true, 1, 1, 1, 5, 28, false, [], [4, 5, 9], [], [7, 8, 9, 10], "#f0b020", 70, 50, 30, 30, 1.0, "bienenweide schmetterlinge voegel ungefuellt pflegeleicht", "Leuchtend gelbe Blüten bis in den Herbst. Unverwüstlich und lange blühend."],
	["katzenminze", "Katzenminze", "Lippenblütler", 2, true, 0, 0, 0, 5, 30, false, [], [4, 5, 9], [], [5, 6, 7, 8, 9], "#8a8ae0", 40, 50, 30, 30, 1.0, "bienenweide schmetterlinge trocken pflegeleicht", "Dauerblüher für Beetränder. Nach der ersten Blüte zurückschneiden, dann blüht sie erneut. Katzen lieben den Duft."],
	["steppensalbei", "Steppensalbei", "Lippenblütler", 2, true, 0, 0, 0, 5, 30, false, [], [4, 5, 9], [], [6, 7, 8, 9], "#5a3ab0", 50, 40, 25, 40, 1.0, "bienenweide schmetterlinge trocken pflegeleicht", "Dunkelviolette Blütenkerzen. Nach dem Verblühen bodennah abschneiden für eine zweite Blüte."],
	["wiesensalbei", "Wiesensalbei", "Lippenblütler", 2, true, 0, 0, 0, 5, 28, false, [], [4, 5, 9], [], [5, 6, 7, 8], "#4a5ad0", 60, 40, 20, 60, 0.7, "heimisch bienenweide schmetterlinge trocken pflegeleicht", "Heimische Wiesenpflanze mit Pfahlwurzel, wichtig für Hummeln und Wildbienen. Mag magere, kalkhaltige Böden."],
	["fetthenne", "Fetthenne", "Dickblattgewächse", 2, true, 0, 0, 0, 0, 35, false, [], [4, 5, 9], [], [8, 9, 10], "#d0607a", 50, 50, 30, 25, 1.0, "bienenweide schmetterlinge trocken pflegeleicht", "Spätblüher mit fleischigen Blättern: im Herbst eine der letzten Tankstellen für Falter und Bienen. Braucht kaum Wasser."],
	["schafgarbe", "Schafgarbe", "Korbblütler", 2, true, 0, 0, 0, 0, 30, false, [], [4, 5, 9], [], [6, 7, 8, 9], "#f0e8d8", 60, 40, 25, 40, 1.0, "heimisch nuetzlinge schmetterlinge trocken pflegeleicht", "Heimische Heilpflanze, deren flache Dolden Schwebfliegen, Marienkäfer und Schlupfwespen anlocken."],
	["margerite", "Wiesen-Margerite", "Korbblütler", 2, true, 1, 1, 0, 0, 28, false, [], [4, 5, 9], [], [5, 6, 7], "#f8f8f0", 60, 30, 20, 30, 0.75, "heimisch bienenweide schmetterlinge ungefuellt pflegeleicht", "Heimische Wiesenblume mit weißen Strahlenblüten. Ideal für eine Blumenwiese."],
	["rittersporn", "Rittersporn", "Hahnenfußgewächse", 2, true, 1, 1, 2, 5, 25, false, [], [4, 5], [], [6, 7, 9], "#3a5ae0", 160, 60, 40, 50, 1.0, "bienenweide", "Prachtstaude für den Bauerngarten. Hummeln holen den Nektar aus dem Sporn. Giftig! Windgeschützt pflanzen und stützen."],
	["lupine", "Lupine", "Hülsenfrüchtler", 2, true, 1, 1, 0, 5, 25, false, [], [4, 5], [], [5, 6, 7], "#a050c0", 100, 50, 30, 100, 1.0, "bienenweide pflegeleicht", "Bindet Stickstoff und lockert den Boden mit tiefen Wurzeln. Hummeln lieben die Blütenkerzen."],
	["fingerhut", "Fingerhut", "Wegerichgewächse", 2, false, 2, 1, 1, 5, 25, false, [], [5, 6, 7], [], [6, 7], "#c860a0", 150, 40, 25, 30, 0.7, "heimisch bienenweide", "Zweijährige Waldrandpflanze, sehr giftig. Hummeln kriechen tief in die Glocken. Sät sich im Halbschatten selbst aus."],
	["glockenblume", "Pfirsichblättrige Glockenblume", "Glockenblumengewächse", 2, true, 2, 1, 1, 0, 25, false, [], [4, 5, 9], [], [6, 7, 8], "#8a9ae8", 80, 30, 20, 30, 1.0, "heimisch bienenweide pflegeleicht", "Heimische Staude, von der spezialisierte Wildbienen wie die Glockenblumen-Scherenbiene abhängen."],
	["akelei", "Akelei", "Hahnenfußgewächse", 2, true, 2, 1, 1, 0, 22, false, [], [4, 5, 9], [], [5, 6], "#7a5ad0", 60, 30, 20, 30, 0.7, "heimisch bienenweide pflegeleicht", "Anmutige Staude für den Halbschatten, sät sich selbst aus. Hummeln erreichen den Nektar in den Spornen."],
	["storchschnabel", "Wiesen-Storchschnabel", "Storchschnabelgewächse", 2, true, 1, 1, 1, 0, 25, false, [], [4, 5, 9], [], [6, 7, 8], "#7a7ae0", 60, 50, 30, 30, 1.0, "heimisch bienenweide igel pflegeleicht", "Dichter, robuster Bodendecker mit vielen Blüten. Unterdrückt Unkraut und bietet Kleintieren Deckung."],
	["phlox", "Hoher Phlox", "Sperrkrautgewächse", 2, true, 1, 2, 2, 5, 25, false, [], [4, 5, 9], [], [7, 8, 9], "#e070b0", 100, 50, 30, 40, 1.0, "schmetterlinge fledermaeuse", "Duftende Bauerngartenstaude. Die langen Blütenröhren sind wie für Schmetterlinge gemacht, abends kommen Nachtfalter."],
	["pfingstrose", "Pfingstrose", "Pfingstrosengewächse", 2, true, 1, 1, 1, 0, 25, false, [], [9, 10], [], [5, 6], "#e8708a", 90, 80, 50, 60, 1.0, "pflegeleicht", "Langlebige Prachtstaude, die Jahrzehnte am selben Platz blüht. Nicht zu tief pflanzen, sonst blüht sie nicht. Ungefüllte Sorten bieten Bienen Pollen."],
	["funkie", "Funkie (Hosta)", "Spargelgewächse", 2, true, 3, 2, 1, 0, 25, false, [], [4, 5, 9], [], [7, 8], "#6aa0a0", 50, 70, 40, 30, 1.0, "bienenweide pflegeleicht", "Blattschmuckstaude für den Schatten, leider beliebt bei Schnecken. Die Blütenglocken besuchen Hummeln."],
	["herbstaster", "Raublatt-Aster", "Korbblütler", 2, true, 1, 1, 1, 0, 25, false, [], [4, 5], [], [9, 10], "#9a5ad0", 130, 60, 40, 40, 1.0, "bienenweide schmetterlinge pflegeleicht", "Wichtige Spätblüherin im Herbst, wenn sonst kaum noch etwas blüht. Viele Falter tanken hier für den Winter."],
	["taglilie", "Taglilie", "Grasbaumgewächse", 2, true, 1, 1, 1, 0, 30, false, [], [4, 5, 9], [], [6, 7, 8], "#f08a30", 80, 70, 40, 40, 1.0, "trocken pflegeleicht", "Jede Blüte hält nur einen Tag, es öffnen sich aber ständig neue. Nahezu unverwüstlich."],
	["iris", "Schwertlilie (Iris)", "Schwertliliengewächse", 2, true, 0, 0, 1, 0, 28, false, [], [7, 8, 9], [], [5, 6], "#5a5ad0", 80, 40, 30, 20, 1.0, "bienenweide trocken pflegeleicht", "Rhizome flach pflanzen, die Oberseite soll in der Sonne liegen. Hummeln besuchen die großen Blüten."],
	["maedchenauge", "Mädchenauge", "Korbblütler", 2, true, 0, 0, 0, 5, 30, false, [], [4, 5], [], [6, 7, 8, 9], "#f0d040", 50, 40, 25, 30, 1.0, "bienenweide schmetterlinge trocken pflegeleicht", "Unermüdlicher Dauerblüher mit gelben Sternblüten. Sehr trockenheitsfest."],
	["kugeldistel", "Kugeldistel", "Korbblütler", 2, true, 0, 0, 0, 0, 30, false, [], [4, 5], [], [7, 8, 9], "#5a7ae0", 120, 60, 40, 80, 1.0, "bienenweide schmetterlinge voegel trocken pflegeleicht", "Stahlblaue Blütenkugeln, an denen Bienen und Hummeln dicht an dicht sitzen. Die Samen sind Winterfutter für Stieglitze."],
	["blutweiderich", "Blutweiderich", "Weiderichgewächse", 2, true, 1, 2, 1, 0, 28, false, [], [4, 5], [], [7, 8, 9], "#c03a8a", 120, 50, 30, 40, 1.0, "heimisch bienenweide schmetterlinge", "Heimische Pflanze für Teichränder und feuchte Stellen. Eine der besten Bienenweiden am Wasser."],
	["wasserdost", "Wasserdost", "Korbblütler", 2, true, 2, 2, 1, 0, 25, false, [], [4, 5], [], [7, 8, 9], "#d890b0", 150, 60, 40, 50, 1.0, "heimisch schmetterlinge bienenweide", "Heimische Staude für feuchte Plätze. Ihre Blütendolden ziehen Schmetterlinge wie ein Magnet an."],
	["koenigskerze", "Königskerze", "Braunwurzgewächse", 2, false, 0, 0, 0, 0, 30, false, [], [5, 6], [], [6, 7, 8], "#f0d040", 180, 50, 30, 60, 0.75, "heimisch bienenweide fledermaeuse trocken pflegeleicht", "Zweijährig: im ersten Jahr eine Blattrosette, im zweiten eine bis zu 2 m hohe Blütenkerze. Lockt nachts Falter an."],
	["natternkopf", "Natternkopf", "Raublattgewächse", 2, false, 0, 0, 0, 0, 30, false, [], [4, 5, 6], [], [6, 7, 8, 9], "#4a6ae0", 80, 40, 20, 80, 0.7, "heimisch bienenweide schmetterlinge fledermaeuse trocken pflegeleicht", "Zweijährige Wildpflanze für Kiesbeete. Eine der wertvollsten Bienenpflanzen, die Natternkopf-Mauerbiene ist auf sie angewiesen."],
	["wilde_moehre", "Wilde Möhre", "Doldenblütler", 2, false, 0, 0, 0, 0, 30, false, [], [4, 5, 9], [], [6, 7, 8, 9], "#f0f0e8", 80, 30, 15, 60, 0.7, "heimisch nuetzlinge schmetterlinge trocken pflegeleicht", "Weiße Dolden mit einer dunklen Mittelblüte. Futter für die Raupen des Schwalbenschwanzes, die Dolden locken Nützlinge."],
	["wilde_malve", "Wilde Malve", "Malvengewächse", 2, true, 0, 0, 1, 0, 30, false, [], [4, 5], [], [6, 7, 8, 9], "#b05ac0", 100, 50, 30, 60, 0.75, "heimisch bienenweide schmetterlinge ungefuellt trocken pflegeleicht", "Kurzlebige Staude mit langer Blütezeit. Die Blüten sind essbar, Wildbienen sammeln ihren Pollen."],
	["stockrose", "Stockrose", "Malvengewächse", 2, false, 0, 1, 1, 0, 30, false, [], [5, 6], [], [7, 8, 9], "#e05a90", 220, 60, 35, 80, 0.75, "bienenweide ungefuellt", "Typische Bauerngartenblume vor Hauswänden, zweijährig. Ungefüllte Sorten sind bei Hummeln beliebt."],
	["nachtkerze", "Gewöhnliche Nachtkerze", "Nachtkerzengewächse", 2, false, 0, 0, 0, 0, 30, false, [], [4, 5, 6], [], [6, 7, 8, 9], "#f8e060", 120, 40, 20, 60, 0.7, "fledermaeuse schmetterlinge trocken pflegeleicht", "Öffnet ihre gelben Blüten in der Dämmerung sichtbar schnell. Nachtfalter kommen zum Nektar, Fledermäuse zu den Nachtfaltern."],
	["seifenkraut", "Echtes Seifenkraut", "Nelkengewächse", 2, true, 0, 0, 0, 0, 30, false, [], [4, 5], [], [6, 7, 8, 9], "#f0c8d8", 60, 50, 30, 40, 1.0, "heimisch fledermaeuse schmetterlinge trocken pflegeleicht", "Duftet abends und lockt Nachtfalter an. Breitet sich mit Ausläufern aus."],
	["flockenblume", "Wiesen-Flockenblume", "Korbblütler", 2, true, 0, 0, 0, 0, 30, false, [], [4, 5, 9], [], [6, 7, 8, 9], "#c050a0", 70, 40, 25, 50, 0.75, "heimisch bienenweide schmetterlinge ungefuellt trocken pflegeleicht", "Heimische Wiesenblume, an der sich viele Falterarten satt trinken. Gut für Blumenwiesen."],
	["skabiose", "Tauben-Skabiose", "Kardengewächse", 2, true, 0, 0, 0, 0, 30, false, [], [4, 5, 9], [], [6, 7, 8, 9, 10], "#a0a0e8", 50, 30, 20, 40, 0.75, "heimisch bienenweide schmetterlinge trocken pflegeleicht", "Heimische Staude für magere, sonnige Plätze mit sehr langer Blütezeit. Bei Faltern und Wildbienen beliebt."],
	["kartaeusernelke", "Kartäusernelke", "Nelkengewächse", 2, true, 0, 0, 0, 0, 32, false, [], [4, 5], [], [6, 7, 8, 9], "#d0306a", 40, 25, 15, 30, 0.75, "heimisch schmetterlinge trocken pflegeleicht", "Heimische Nelke für Steingarten und Trockenmauer. Die tiefen Blütenröhren erreichen nur Schmetterlinge."],
	["hornklee", "Gewöhnlicher Hornklee", "Hülsenfrüchtler", 2, true, 0, 0, 0, 0, 30, false, [], [4, 5, 9], [], [5, 6, 7, 8, 9], "#f0c020", 25, 40, 20, 60, 0.75, "heimisch bienenweide schmetterlinge trocken pflegeleicht", "Unscheinbar, aber wertvoll: Futter für die Raupen der Bläulinge und Pollenquelle für viele Wildbienen. Bindet Stickstoff."],
	["karde", "Wilde Karde", "Kardengewächse", 2, false, 0, 1, 1, 0, 30, false, [], [4, 5, 6], [], [7, 8], "#b090d0", 180, 60, 30, 80, 0.7, "heimisch bienenweide schmetterlinge voegel pflegeleicht", "Zweijährig, bis 2 m hoch. Die Blütenköpfe werden von Hummeln umschwärmt, im Winter holen Stieglitze die Samen."],
	["grasnelke", "Grasnelke", "Bleiwurzgewächse", 2, true, 0, 0, 0, 0, 32, false, [], [4, 5], [], [5, 6, 7, 8], "#e890b0", 25, 20, 15, 20, 1.0, "heimisch bienenweide schmetterlinge trocken pflegeleicht", "Polsterbildende Staude für Steingarten und Pflasterfugen, verträgt sogar Salz und Hitze."],
	["blaukissen", "Blaukissen", "Kreuzblütler", 2, true, 0, 0, 0, 0, 30, false, [], [4, 5, 9], [], [3, 4, 5], "#8050c0", 10, 40, 20, 20, 1.0, "bienenweide schmetterlinge trocken pflegeleicht", "Hängt wie ein Teppich über Mauerkanten. Früh im Jahr eine wichtige Nektarquelle für Bienen und Zitronenfalter."],
	["schleifenblume", "Immergrüne Schleifenblume", "Kreuzblütler", 2, true, 0, 0, 0, 0, 30, false, [], [4, 5, 9], [], [4, 5], "#f0f0f0", 25, 40, 20, 20, 1.0, "bienenweide trocken pflegeleicht", "Immergrünes, weiß blühendes Polster für Steingärten und Mauerkronen."],
	["hauswurz", "Hauswurz", "Dickblattgewächse", 2, true, 0, 0, 0, -20, 40, false, [], [4, 5, 6, 7, 8, 9], [], [6, 7, 8], "#b0607a", 10, 15, 10, 10, 1.0, "bienenweide trocken pflegeleicht", "Rosetten für Mauerritzen, Dächer und Schalen. Braucht praktisch keine Pflege und keinen Dünger."],
	["christrose", "Christrose", "Hahnenfußgewächse", 2, true, 2, 1, 1, -15, 20, false, [], [9, 10], [], [1, 2, 3, 12], "#f4f0e8", 30, 40, 25, 40, 1.0, "bienenweide pflegeleicht", "Blüht mitten im Winter und ist damit Futter für die ersten Hummelköniginnen. Giftig und sehr langlebig."],
	["herbstanemone", "Herbst-Anemone", "Hahnenfußgewächse", 2, true, 2, 1, 1, 0, 25, false, [], [4, 5], [], [8, 9, 10], "#f0b0c8", 100, 60, 40, 40, 1.0, "bienenweide pflegeleicht", "Elegante Spätblüherin für den Halbschatten. Breitet sich langsam über Ausläufer aus."],
	["bergenie", "Bergenie", "Steinbrechgewächse", 2, true, 2, 1, 1, -15, 25, false, [], [4, 5, 9], [], [3, 4, 5], "#d0508a", 40, 50, 30, 20, 1.0, "bienenweide pflegeleicht", "Immergrüne, ledrige Blätter und frühe Blüten. Kaum kaputtzukriegen, auch im Schatten."],
	["schluesselblume", "Echte Schlüsselblume", "Primelgewächse", 2, true, 2, 1, 0, 0, 22, false, [], [3, 9, 10], [], [3, 4, 5], "#f0d050", 20, 20, 15, 20, 0.6, "heimisch bienenweide schmetterlinge pflegeleicht", "Heimischer Frühlingsbote für Wiesen und Gehölzränder. Kaltkeimer: im Herbst säen. Steht unter Naturschutz, darum nur gekaufte Pflanzen setzen."],
	["lichtnelke", "Weiße Lichtnelke", "Nelkengewächse", 2, true, 1, 1, 0, 0, 28, false, [], [4, 5, 9], [], [5, 6, 7, 8, 9], "#f8f8f0", 80, 30, 20, 40, 0.75, "heimisch fledermaeuse schmetterlinge pflegeleicht", "Öffnet sich und duftet abends. Nachtfalter bestäuben sie, darum gehört sie in einen Nachtgarten."],
	["kokardenblume", "Kokardenblume", "Korbblütler", 2, true, 0, 0, 0, 0, 32, false, [], [4, 5], [], [6, 7, 8, 9, 10], "#e0502a", 50, 40, 25, 30, 1.0, "bienenweide schmetterlinge trocken", "Rot-gelbe Dauerblüherin für heiße, trockene Plätze. Kurzlebig, ein Rückschnitt im Spätsommer verlängert ihr Leben."],
	["madonnenlilie", "Madonnenlilie", "Liliengewächse", 2, true, 0, 1, 1, 0, 28, false, [], [8, 9], [], [6, 7], "#f8f8f0", 120, 30, 20, 30, 1.0, "fledermaeuse", "Duftet abends stark und zieht Nachtfalter an. Die Zwiebel nur flach pflanzen."],
	# --- Zwiebel- und Knollenblumen ---
	["tulpe", "Tulpe", "Liliengewächse", 2, true, 1, 0, 1, -15, 25, false, [], [9, 10, 11], [], [4, 5], "#e03a4a", 40, 15, 10, 20, 1.0, "pflegeleicht", "Zwiebeln im Herbst etwa dreimal so tief setzen, wie sie hoch sind. Wildtulpen kommen jedes Jahr wieder und bieten Bienen Pollen."],
	["narzisse", "Narzisse", "Amaryllisgewächse", 2, true, 1, 1, 1, -15, 22, false, [], [8, 9, 10], [], [3, 4], "#f8d020", 35, 15, 10, 25, 1.0, "pflegeleicht", "Wird von Wühlmäusen verschmäht und verwildert über die Jahre. Das Laub nach der Blüte einziehen lassen."],
	["krokus", "Krokus", "Schwertliliengewächse", 2, true, 1, 1, 0, -20, 20, false, [], [9, 10], [], [2, 3], "#a070e0", 10, 8, 5, 10, 1.0, "bienenweide pflegeleicht", "Eine der ersten Nahrungsquellen für Hummeln und Honigbienen. Verwildert schön im Rasen, dort erst nach dem Einziehen der Blätter mähen."],
	["schneegloeckchen", "Schneeglöckchen", "Amaryllisgewächse", 2, true, 2, 1, 0, -20, 18, false, [], [9, 10], [], [1, 2, 3], "#f4f8f0", 15, 8, 5, 10, 1.0, "bienenweide pflegeleicht", "Blüht oft schon im Januar durch den Schnee. Verwildert unter Gehölzen und im Rasen."],
	["winterling", "Winterling", "Hahnenfußgewächse", 2, true, 2, 1, 0, -20, 18, false, [], [9, 10], [], [2, 3], "#f0d020", 10, 8, 5, 10, 1.0, "bienenweide pflegeleicht", "Gelbe Schalenblüten im Februar, sehr früher Pollen für Bienen. Verwildert unter Laubgehölzen."],
	["traubenhyazinthe", "Traubenhyazinthe", "Spargelgewächse", 2, true, 1, 1, 0, -20, 22, false, [], [9, 10], [], [3, 4, 5], "#4a5ad0", 15, 8, 5, 10, 1.0, "bienenweide pflegeleicht", "Kleine blaue Blütentrauben, die sich von selbst ausbreiten. Wertvoll für frühe Wildbienen."],
	["blaustern", "Blaustern", "Spargelgewächse", 2, true, 2, 1, 0, -20, 20, false, [], [9, 10], [], [3, 4], "#3a6ae0", 15, 8, 5, 10, 1.0, "bienenweide pflegeleicht", "Bildet unter Sträuchern blaue Teppiche und liefert früh Pollen."],
	["zierlauch", "Zierlauch", "Lauchgewächse", 2, true, 0, 0, 1, -15, 28, false, [], [9, 10], [], [5, 6, 7], "#9a5ad0", 90, 25, 15, 20, 1.0, "bienenweide schmetterlinge trocken pflegeleicht", "Große violette Blütenkugeln auf hohen Stielen. Bienen und Hummeln lieben sie, die Samenstände bleiben dekorativ."],
	["hyazinthe", "Hyazinthe", "Spargelgewächse", 2, true, 1, 1, 1, -15, 22, false, [], [9, 10], [], [4], "#6a7ae0", 25, 12, 8, 15, 1.0, "bienenweide", "Stark duftende Frühlingszwiebel für Beet und Topf."],
	# --- Sträucher, Beerenobst und Kletterpflanzen ---
	["johannisbeere", "Rote Johannisbeere", "Stachelbeergewächse", 3, true, 1, 1, 1, -25, 25, false, [], [3, 4, 10, 11], [6, 7], [4, 5], "#d02a3a", 150, 120, 90, 40, 1.0, "bienenweide voegel pflegeleicht", "Robuster Beerenstrauch, der auch im Halbschatten trägt. Alte Triebe nach vier Jahren bodennah herausschneiden."],
	["schwarze_johannisbeere", "Schwarze Johannisbeere", "Stachelbeergewächse", 3, true, 1, 2, 2, -25, 25, false, [], [3, 4, 10, 11], [7], [4, 5], "#3a2a4a", 160, 150, 100, 40, 1.0, "bienenweide voegel pflegeleicht", "Vitamin-C-reiche Beeren mit kräftigem Aroma. Braucht mehr Wasser und Nährstoffe als die rote."],
	["stachelbeere", "Stachelbeere", "Stachelbeergewächse", 3, true, 1, 1, 1, -25, 25, false, [], [3, 4, 10, 11], [6, 7], [4, 5], "#8ab040", 120, 120, 90, 40, 1.0, "bienenweide voegel", "Gegen Mehltau resistente Sorten wählen. Luftig schneiden, damit die Triebe gut abtrocknen."],
	["jostabeere", "Jostabeere", "Stachelbeergewächse", 3, true, 1, 1, 1, -25, 25, false, [], [3, 4, 10, 11], [7], [4, 5], "#4a2a3a", 180, 180, 120, 40, 1.0, "bienenweide voegel pflegeleicht", "Kreuzung aus Johannis- und Stachelbeere: ohne Stacheln, robust und sehr ertragreich."],
	["himbeere", "Himbeere", "Rosengewächse", 3, true, 1, 1, 1, -25, 25, false, [], [3, 4, 10, 11], [6, 7, 8, 9], [5, 6, 7, 8], "#e03a5a", 170, 50, 40, 30, 1.0, "bienenweide voegel", "Flachwurzler für humosen, nicht zu trockenen Boden, am Spalier ziehen. Herbsthimbeeren nach der Ernte bodennah abschneiden."],
	["brombeere", "Brombeere", "Rosengewächse", 3, true, 1, 1, 1, -20, 28, false, [], [3, 4, 10, 11], [7, 8, 9], [6, 7], "#3a2a5a", 200, 250, 150, 60, 1.0, "heimisch bienenweide schmetterlinge voegel igel", "Wuchert stark, darum dornenlose Sorten am Spalier ziehen. Wild wachsend ein wertvolles Gebüsch für Igel und Vögel."],
	["heidelbeere", "Kulturheidelbeere", "Heidekrautgewächse", 3, true, 1, 2, 0, -25, 25, false, [], [3, 4, 10], [7, 8], [4, 5], "#3a4ab0", 150, 120, 80, 30, 1.0, "bienenweide voegel", "Braucht saure Moorbeeterde (pH 4–5) und kalkarmes Gießwasser, am besten Regenwasser."],
	["aronia", "Aronia (Apfelbeere)", "Rosengewächse", 3, true, 1, 1, 0, -30, 30, false, [], [3, 4, 10, 11], [8, 9], [5], "#2a2a3a", 200, 180, 120, 50, 1.0, "bienenweide voegel pflegeleicht", "Sehr robuster, frostharter Strauch mit leuchtend rotem Herbstlaub. Die herben Beeren schmecken als Saft oder Marmelade."],
	["holunder", "Schwarzer Holunder", "Moschuskrautgewächse", 3, true, 2, 1, 2, -25, 28, false, [], [3, 4, 10, 11], [8, 9], [5, 6], "#2a2a2a", 500, 400, 250, 80, 1.0, "heimisch bienenweide nuetzlinge voegel igel pflegeleicht", "Heimischer Großstrauch: Blüten für Sirup im Juni, Beeren (nur gekocht) im September. Über 60 Vogelarten fressen die Beeren."],
	["haselnuss", "Haselnuss", "Birkengewächse", 3, true, 2, 1, 1, -25, 28, false, [], [3, 4, 10, 11], [9, 10], [2, 3], "#a07040", 500, 400, 300, 80, 1.0, "heimisch bienenweide voegel igel pflegeleicht", "Heimischer Strauch, dessen Kätzchen im Februar der erste Pollen für Bienen sind. Zwei Sorten pflanzen für eine sichere Ernte."],
	["weissdorn", "Eingriffeliger Weißdorn", "Rosengewächse", 3, true, 1, 0, 0, -25, 30, false, [], [3, 4, 10, 11], [], [5, 6], "#f4f4ec", 500, 400, 250, 100, 1.0, "heimisch bienenweide schmetterlinge voegel igel trocken pflegeleicht", "Eines der wertvollsten heimischen Gehölze: über 100 Insektenarten leben an ihm, die roten Früchte sind Vogelfutter. Als Hecke undurchdringlich."],
	["schlehe", "Schlehe (Schwarzdorn)", "Rosengewächse", 3, true, 0, 0, 0, -25, 30, false, [], [3, 4, 10, 11], [10, 11], [3, 4], "#3a3a6a", 300, 300, 250, 80, 1.0, "heimisch bienenweide schmetterlinge voegel igel trocken pflegeleicht", "Frühe weiße Blüten vor dem Laubaustrieb, Raupenfutter für den Segelfalter. Bildet Ausläufer und dichte, dornige Hecken."],
	["hundsrose", "Hundsrose", "Rosengewächse", 3, true, 1, 0, 0, -25, 30, false, [], [3, 4, 10, 11], [9, 10], [6], "#f0a0b8", 300, 250, 150, 80, 1.0, "heimisch bienenweide voegel igel ungefuellt trocken pflegeleicht", "Heimische Wildrose mit einfachen, offenen Blüten. Die Hagebutten bleiben bis in den Winter als Vogelfutter."],
	["kornelkirsche", "Kornelkirsche", "Hartriegelgewächse", 3, true, 1, 0, 1, -25, 30, false, [], [3, 4, 10, 11], [8, 9], [2, 3], "#f0c020", 500, 400, 250, 80, 1.0, "heimisch bienenweide voegel trocken pflegeleicht", "Blüht schon im Februar gelb und ist dann eine der ersten Bienenweiden. Die roten Früchte schmecken als Marmelade."],
	["felsenbirne", "Felsenbirne", "Rosengewächse", 3, true, 1, 0, 0, -25, 30, false, [], [3, 4, 10, 11], [6, 7], [4, 5], "#f8f8f0", 400, 350, 200, 60, 1.0, "bienenweide voegel trocken pflegeleicht", "Ganzjährig schön: weiße Blüten im April, süße Beeren im Juni, orangerotes Herbstlaub. Vögel lieben die Früchte."],
	["sanddorn", "Sanddorn", "Ölweidengewächse", 3, true, 0, 0, 0, -25, 35, false, [], [3, 4, 10, 11], [9, 10], [3, 4], "#f08020", 300, 250, 200, 100, 1.0, "heimisch voegel trocken", "Sehr Vitamin-C-reiche Beeren. Zweihäusig: Für Früchte braucht es eine männliche und eine weibliche Pflanze. Bildet Ausläufer."],
	["salweide", "Salweide", "Weidengewächse", 3, true, 1, 2, 1, -30, 28, false, [], [3, 4, 10, 11], [], [3, 4], "#d8d870", 600, 400, 300, 80, 1.0, "heimisch bienenweide schmetterlinge voegel", "Eine der wichtigsten Bienenpflanzen: Ihre Kätzchen sind im März oft die erste große Pollenquelle. Futter für die Raupen von über 100 Falterarten."],
	["sommerflieder", "Sommerflieder (Schmetterlingsstrauch)", "Braunwurzgewächse", 3, true, 0, 0, 1, -20, 30, false, [], [3, 4, 5], [], [7, 8, 9, 10], "#9a5ad0", 250, 200, 120, 50, 1.0, "schmetterlinge bienenweide trocken pflegeleicht", "Magnet für Schmetterlinge. Kann sich stark aussäen: Verblühtes abschneiden oder sterile Sorten wählen. Im Frühjahr kräftig zurückschneiden."],
	["flieder", "Flieder", "Ölbaumgewächse", 3, true, 1, 1, 1, -25, 30, false, [], [3, 4, 10, 11], [], [5], "#b090d8", 400, 300, 200, 60, 1.0, "schmetterlinge bienenweide pflegeleicht", "Duftender Frühsommerblüher. Bildet Ausläufer, die man regelmäßig abstechen sollte."],
	["forsythie", "Forsythie", "Ölbaumgewächse", 3, true, 1, 1, 1, -25, 30, false, [], [3, 4, 10, 11], [], [3, 4], "#f8d020", 250, 200, 150, 50, 1.0, "pflegeleicht", "Leuchtend gelber Frühlingsbote, für Insekten aber fast wertlos. Besser ist die heimische Kornelkirsche."],
	["hortensie", "Bauernhortensie", "Hortensiengewächse", 3, true, 2, 2, 1, -15, 25, false, [], [3, 4, 9, 10], [], [6, 7, 8, 9], "#6a8ae0", 150, 150, 80, 40, 1.0, "", "Liebt Halbschatten und feuchten, sauren Boden. In saurer Erde blühen manche Sorten blau. Rispenhortensien bieten Insekten mehr."],
	["rhododendron", "Rhododendron", "Heidekrautgewächse", 3, true, 2, 2, 1, -20, 25, false, [], [3, 4, 9, 10], [], [5, 6], "#d0408a", 200, 200, 120, 30, 1.0, "", "Flachwurzler für sauren, humosen Boden im Halbschatten. Nur mit kalkfreiem Wasser gießen."],
	["buchsbaum", "Buchsbaum", "Buchsbaumgewächse", 3, true, 2, 1, 1, -20, 30, false, [], [3, 4, 9, 10], [], [3, 4], "#2a6a3a", 100, 80, 50, 40, 1.0, "bienenweide", "Klassische Beeteinfassung, leider oft vom Buchsbaumzünsler befallen. Robuste Alternativen sind Eibe oder Berberitze."],
	["liguster", "Gewöhnlicher Liguster", "Ölbaumgewächse", 3, true, 1, 1, 1, -25, 30, false, [], [3, 4, 10, 11], [], [6, 7], "#f0f0e0", 300, 150, 100, 60, 1.0, "heimisch bienenweide schmetterlinge voegel igel pflegeleicht", "Heimische, schnittverträgliche Heckenpflanze. Die Blüten duften und locken Falter an, die schwarzen Beeren fressen Vögel."],
	["pfaffenhuetchen", "Pfaffenhütchen", "Spindelbaumgewächse", 3, true, 2, 1, 1, -25, 28, false, [], [3, 4, 10, 11], [], [5, 6], "#e04a8a", 400, 300, 200, 60, 1.0, "heimisch bienenweide voegel", "Auffällige pinke Früchte im Herbst, die Rotkehlchen lieben. Alle Pflanzenteile sind für Menschen giftig."],
	["schneeball", "Gewöhnlicher Schneeball", "Moschuskrautgewächse", 3, true, 2, 2, 1, -25, 28, false, [], [3, 4, 10, 11], [], [5, 6], "#f4f4ec", 400, 350, 200, 60, 1.0, "heimisch bienenweide nuetzlinge voegel", "Heimischer Strauch für feuchte Böden. Weiße Blütenteller locken Schwebfliegen, die roten Beeren bleiben lange für Vögel."],
	["berberitze", "Gewöhnliche Berberitze", "Berberitzengewächse", 3, true, 1, 0, 0, -25, 30, false, [], [3, 4, 10, 11], [9, 10], [5, 6], "#f0c020", 250, 200, 150, 60, 1.0, "heimisch bienenweide voegel igel trocken pflegeleicht", "Dornige, heimische Hecke mit gelben Blüten und roten Beeren, ein sicherer Nistplatz für Vögel."],
	["efeu", "Efeu", "Araliengewächse", 3, true, 3, 1, 1, -20, 28, false, [], [3, 4, 9, 10], [], [9, 10], "#2a5a2a", 1000, 200, 100, 60, 1.0, "heimisch bienenweide schmetterlinge voegel igel pflegeleicht", "Immergrüner Kletterer: blüht als eine der letzten Pflanzen im Herbst, die Beeren reifen im Spätwinter als Vogelfutter. Bodendecker im Schatten."],
	["geissblatt", "Wald-Geißblatt", "Geißblattgewächse", 3, true, 2, 1, 1, -25, 28, false, [], [3, 4, 10, 11], [], [6, 7, 8], "#f0d890", 500, 150, 80, 50, 1.0, "heimisch fledermaeuse schmetterlinge voegel", "Heimischer Kletterer, der abends stark duftet. Nachtfalter wie der Ligusterschwärmer besuchen ihn, Fledermäuse jagen sie."],
	["weinrebe", "Weinrebe", "Weinrebengewächse", 3, true, 0, 0, 1, -20, 32, false, [], [3, 4, 5], [9, 10], [6], "#6a2a5a", 300, 150, 150, 150, 1.0, "voegel trocken", "Für sonnige Hauswände und Pergolen. Pilzresistente Sorten (PIWI) brauchen kaum Pflanzenschutz."],
	["wildrose_strauch", "Strauchrose (ungefüllt)", "Rosengewächse", 3, true, 1, 1, 2, -20, 28, false, [], [3, 4, 10, 11], [9, 10], [6, 7, 8, 9], "#e86a8a", 150, 120, 60, 60, 1.0, "bienenweide voegel ungefuellt", "Rosen mit einfachen Blüten bieten Bienen Pollen und Vögeln Hagebutten. Sorten mit ADR-Prädikat sind besonders robust."],
	["edelrose", "Edelrose", "Rosengewächse", 3, true, 0, 1, 2, -15, 28, false, [], [3, 4, 10, 11], [], [6, 7, 8, 9], "#c0203a", 100, 60, 40, 60, 1.0, "", "Klassische Rose mit großen, gefüllten Blüten, für Insekten kaum nutzbar. Die Veredelungsstelle 5 cm tief pflanzen."],
	# --- Obst-, Nuss- und andere Bäume ---
	["apfel", "Apfelbaum", "Rosengewächse", 4, true, 1, 1, 1, -25, 28, false, [], [3, 4, 10, 11], [8, 9, 10], [4, 5], "#c83a3a", 450, 450, 350, 120, 1.0, "bienenweide voegel igel", "Als Halbstamm auf mittelstark wachsender Unterlage. Braucht eine andere Apfelsorte in der Nähe als Befruchter. Fallobst ist Futter für Igel und Vögel."],
	["saeulenapfel", "Säulenapfel", "Rosengewächse", 4, true, 1, 1, 1, -25, 28, false, [], [3, 4, 10, 11], [9, 10], [4, 5], "#d84a3a", 250, 50, 50, 60, 1.0, "bienenweide", "Wächst schlank nach oben, ideal für kleine Gärten und große Kübel. Kaum Schnitt nötig."],
	["birne", "Birnbaum", "Rosengewächse", 4, true, 1, 1, 1, -25, 28, false, [], [3, 4, 10, 11], [8, 9, 10], [4], "#c8b040", 600, 450, 350, 150, 1.0, "bienenweide voegel", "Tiefwurzler, der warme Lagen liebt, braucht eine Befruchtersorte. Spalierbirnen an Hauswänden tragen besonders gut."],
	["suesskirsche", "Süßkirsche", "Rosengewächse", 4, true, 1, 1, 1, -25, 30, false, [], [3, 4, 10, 11], [6, 7], [4], "#a01a2a", 700, 600, 450, 120, 1.0, "bienenweide voegel", "Auf schwachwachsender Unterlage (z. B. Gisela 5) bleibt sie bei 3–4 m. Die meisten Sorten brauchen eine zweite Sorte zur Befruchtung."],
	["sauerkirsche", "Sauerkirsche", "Rosengewächse", 4, true, 1, 1, 1, -25, 30, false, [], [3, 4, 10, 11], [7], [4, 5], "#c02030", 400, 400, 300, 100, 1.0, "bienenweide voegel pflegeleicht", "Selbstfruchtbar und kleiner als die Süßkirsche. Die Schattenmorelle trägt sogar im Halbschatten."],
	["zwetschge", "Zwetschge", "Rosengewächse", 4, true, 1, 1, 1, -25, 28, false, [], [3, 4, 10, 11], [8, 9], [4], "#4a3a7a", 500, 400, 300, 100, 1.0, "bienenweide voegel", "Robuster Klassiker für Kuchen und Mus. Viele Sorten sind selbstfruchtbar. Wurzelausläufer regelmäßig entfernen."],
	["mirabelle", "Mirabelle", "Rosengewächse", 4, true, 1, 1, 1, -25, 28, false, [], [3, 4, 10, 11], [8], [4], "#f0c030", 400, 400, 300, 100, 1.0, "bienenweide voegel", "Kleine, süße, gelbe Pflaumen. Selbstfruchtbar und unkompliziert."],
	["reneklode", "Reneklode", "Rosengewächse", 4, true, 1, 1, 1, -25, 28, false, [], [3, 4, 10, 11], [8, 9], [4], "#90b040", 500, 400, 300, 100, 1.0, "bienenweide voegel", "Runde, sehr süße grüne Pflaumen. Braucht meist eine Befruchtersorte und einen warmen Platz."],
	["pfirsich", "Pfirsich", "Rosengewächse", 4, true, 0, 1, 2, -20, 32, false, [], [3, 4], [8, 9], [3, 4], "#f0a070", 350, 350, 250, 80, 1.0, "bienenweide", "Braucht einen warmen, geschützten Platz. Gegen die Kräuselkrankheit robuste Sorten wie 'Benedicte' wählen."],
	["aprikose", "Aprikose", "Rosengewächse", 4, true, 0, 0, 1, -20, 32, false, [], [3, 4], [7, 8], [3, 4], "#f0a040", 400, 400, 300, 100, 1.0, "bienenweide", "Blüht sehr früh und ist daher spätfrostgefährdet. Am besten vor einer warmen Süd- oder Westwand."],
	["quitte", "Quitte", "Rosengewächse", 4, true, 1, 1, 1, -20, 30, false, [], [3, 4, 10, 11], [10], [5], "#e8d040", 450, 450, 300, 80, 1.0, "bienenweide voegel pflegeleicht", "Große, duftende Früchte für Gelee und Kompott. Selbstfruchtbar, blüht spät und entgeht so meist dem Frost."],
	["mispel", "Mispel", "Rosengewächse", 4, true, 1, 1, 0, -25, 30, false, [], [3, 4, 10, 11], [11], [5, 6], "#a07040", 400, 400, 250, 80, 1.0, "bienenweide voegel trocken pflegeleicht", "Alte Obstart, deren Früchte erst nach dem ersten Frost weich und süß werden."],
	["walnuss", "Walnussbaum", "Walnussgewächse", 4, true, 1, 1, 1, -25, 32, false, [], [3, 4, 10, 11], [9, 10], [5], "#6a5030", 1500, 1200, 1000, 200, 1.0, "voegel fledermaeuse", "Wird sehr groß und braucht viel Platz. Seine Blätter enthalten Juglon, das viele Pflanzen unter dem Baum hemmt. Fledermäuse jagen gern in seiner Krone."],
	["esskastanie", "Esskastanie (Marone)", "Buchengewächse", 4, true, 1, 1, 1, -20, 32, false, [], [3, 4, 10, 11], [10], [6, 7], "#8a5a2a", 1500, 1200, 1000, 150, 1.0, "bienenweide voegel", "Großer Baum für milde Lagen und kalkarmen Boden. Die Blüten im Juni sind eine reiche Bienenweide."],
	["baumhasel", "Baumhasel", "Birkengewächse", 4, true, 1, 0, 1, -25, 32, false, [], [3, 4, 10, 11], [9, 10], [2, 3], "#a07040", 1500, 800, 600, 150, 1.0, "bienenweide voegel trocken pflegeleicht", "Stadtklima- und trockenheitsfester Baum mit essbaren Nüssen und frühem Pollen für Bienen."],
	["maulbeere", "Schwarze Maulbeere", "Maulbeergewächse", 4, true, 0, 1, 1, -15, 32, false, [], [3, 4], [7, 8], [5], "#3a1a3a", 600, 600, 400, 100, 1.0, "voegel trocken", "Sehr aromatische, brombeerartige Früchte. Für warme Lagen, junge Bäume brauchen Winterschutz."],
	["feige", "Feige", "Maulbeergewächse", 4, true, 0, 1, 1, -12, 35, true, [], [4, 5], [8, 9], [], "#6a4a6a", 350, 350, 300, 80, 1.0, "trocken", "Für geschützte, sehr warme Plätze, etwa vor einer Südwand. Winterharte Sorten wie 'Brown Turkey' überstehen bis −15 °C."],
	["mandel", "Mandelbaum", "Rosengewächse", 4, true, 0, 0, 1, -15, 35, false, [], [3, 4], [9], [3], "#f0d0d8", 500, 400, 300, 150, 1.0, "bienenweide trocken", "Rosa Blüten schon im März. In Deutschland nur in Weinbaulagen, selbstfruchtbare Sorten wählen."],
	["eberesche", "Eberesche (Vogelbeere)", "Rosengewächse", 4, true, 1, 1, 0, -30, 28, false, [], [3, 4, 10, 11], [], [5, 6], "#e04a20", 1000, 500, 400, 100, 1.0, "heimisch bienenweide voegel pflegeleicht", "Heimischer, schlanker Baum, dessen orangerote Beeren von über 60 Vogelarten gefressen werden. Passt auch in kleinere Gärten."],
	["feldahorn", "Feldahorn", "Seifenbaumgewächse", 4, true, 1, 0, 1, -30, 32, false, [], [3, 4, 10, 11], [], [5], "#e8c040", 1000, 700, 600, 150, 1.0, "heimisch bienenweide voegel trocken pflegeleicht", "Robuster heimischer Baum oder Hecke, stadtklimafest und mit goldgelbem Herbstlaub."],
	["hainbuche", "Hainbuche", "Birkengewächse", 4, true, 2, 1, 1, -30, 28, false, [], [3, 4, 10, 11], [], [4, 5], "#4a8a3a", 1200, 800, 600, 150, 1.0, "heimisch voegel igel pflegeleicht", "Als Hecke geschnitten behält sie ihr trockenes Laub bis zum Frühjahr und bietet Vögeln und Igeln Schutz. Als Baum bis 20 m hoch."],
	["birke", "Sandbirke", "Birkengewächse", 4, true, 0, 0, 0, -35, 30, false, [], [3, 4, 10, 11], [], [4, 5], "#e8e8d8", 1800, 800, 800, 100, 1.0, "heimisch schmetterlinge voegel trocken pflegeleicht", "Lichter Pionierbaum und Raupenfutter für viele Falter, die Samen fressen Zeisige. Ihr Pollen ist ein starkes Allergen."],
	["winterlinde", "Winterlinde", "Malvengewächse", 4, true, 1, 1, 1, -30, 30, false, [], [3, 4, 10, 11], [], [6, 7], "#a0c060", 2500, 1500, 1200, 200, 1.0, "heimisch bienenweide fledermaeuse voegel", "Großer, langlebiger Hausbaum. In der Blüte im Juli summt der ganze Baum, abends jagen Fledermäuse in der Krone."],
	["vogelkirsche", "Vogelkirsche", "Rosengewächse", 4, true, 1, 1, 1, -25, 30, false, [], [3, 4, 10, 11], [6, 7], [4, 5], "#8a1a2a", 1500, 900, 600, 150, 1.0, "heimisch bienenweide schmetterlinge voegel", "Heimische Wildform der Süßkirsche. Die kleinen Kirschen fressen Amseln, Stare und Pirol."],
	["zierapfel", "Zierapfel", "Rosengewächse", 4, true, 1, 1, 1, -25, 28, false, [], [3, 4, 10, 11], [], [4, 5], "#e05a7a", 500, 400, 300, 80, 1.0, "bienenweide voegel pflegeleicht", "Üppige Blüte im Frühling und kleine Äpfel, die bis in den Winter hängen und dann Vögel ernähren. Guter Befruchter für Apfelbäume."],
	["zierkirsche", "Japanische Zierkirsche", "Rosengewächse", 4, true, 1, 1, 1, -25, 28, false, [], [3, 4, 10, 11], [], [4, 5], "#f8b0c8", 600, 500, 350, 80, 1.0, "", "Berühmt für ihre Blütenwolken. Die meisten Sorten haben gefüllte Blüten ohne Nektar und Pollen."],
]

## Neue Beziehungen: [id_1, id_2, gut (true) / schlecht (false), Grund]
const BEZIEHUNGEN: Array = [
	["lavendel", "edelrose", true, "Lavendel soll Blattläuse von Rosen fernhalten und lockt Nützlinge an."],
	["lavendel", "wildrose_strauch", true, "Lavendel soll Blattläuse von Rosen fernhalten und lockt Nützlinge an."],
	["knoblauch", "edelrose", true, "Knoblauch unter Rosen beugt Sternrußtau und Blattläusen vor."],
	["tagetes", "edelrose", true, "Tagetes vertreibt Fadenwürmer (Nematoden) im Boden."],
	["kapuzinerkresse", "apfel", true, "Kapuzinerkresse unter Obstbäumen soll Blutläuse fernhalten."],
	["schnittlauch", "apfel", true, "Schnittlauch unter Apfelbäumen gilt als Mittel gegen Schorf."],
	["walnuss", "tomate", false, "Juglon aus Walnusslaub und -wurzeln hemmt das Wachstum von Tomaten."],
	["walnuss", "kartoffel", false, "Juglon aus Walnusslaub und -wurzeln hemmt Kartoffeln."],
	["walnuss", "apfel", false, "Juglon aus Walnusslaub hemmt Apfelbäume in der Nähe."],
	["walnuss", "heidelbeere", false, "Heidelbeeren reagieren besonders empfindlich auf Juglon."],
	["walnuss", "rhododendron", false, "Rhododendren reagieren empfindlich auf Juglon."],
	["kamille", "kohl", true, "Echte Kamille gilt als Stärkung für Kohl und verbessert sein Aroma."],
	["kamille", "zwiebel", true, "Echte Kamille gilt als guter Nachbar für Zwiebeln."],
	["heidelbeere", "rhododendron", true, "Beide lieben sauren Moorboden und lassen sich gemeinsam pflanzen."],
	["phacelia", "kohl", true, "Phacelia lockt Schwebfliegen an, deren Larven Blattläuse am Kohl fressen."],
	["ringelblume", "edelrose", true, "Ringelblumen vertreiben Fadenwürmer und locken Nützlinge an."],
	["himbeere", "brombeere", false, "Beide teilen sich Krankheiten wie die Rutenkrankheit."],
	["johannisbeere", "stachelbeere", true, "Verwandte Beerensträucher mit gleichen Ansprüchen, passen gut in eine Reihe."],
]


# =====================================================================
#  Anwenden
# =====================================================================

## Setzt Art, Blütezeit und Merkmale einer der 60 alten Standard-Pflanzen. false, wenn die ID unbekannt ist.
static func wende_bestand_an(e: PflanzeEintrag) -> bool:
	if not BESTAND.has(e.id):
		return false
	var zeile: Array = BESTAND[e.id]
	e.art = int(zeile[0]) as PflanzenMerkmale.Art
	e.bluete_monate = _monate(zeile[1])
	e.merkmale = PflanzenMerkmale.aus_text(String(zeile[2]))
	return true


static func ist_neue_pflanze(pflanze_id: String) -> bool:
	for zeile: Array in NEUE_PFLANZEN:
		if String(zeile[0]) == pflanze_id:
			return true
	return false


## Hängt alle neuen Pflanzen an (Bild: res://Gartenplaner/assets/pflanzen/<id>.svg).
static func fuege_neue_pflanzen_hinzu(db: PflanzenDatenbank, bild_ordner: String) -> void:
	for zeile: Array in NEUE_PFLANZEN:
		db.eintraege.append(erstelle_eintrag(zeile, bild_ordner))


static func fuege_beziehungen_hinzu(db: PflanzenDatenbank) -> void:
	for zeile: Array in BEZIEHUNGEN:
		var art: PflanzenBeziehung.Art = PflanzenBeziehung.Art.GUT if bool(zeile[2]) else PflanzenBeziehung.Art.SCHLECHT
		db.setze_beziehung(String(zeile[0]), String(zeile[1]), art, String(zeile[3]))


static func erstelle_eintrag(z: Array, bild_ordner: String) -> PflanzeEintrag:
	var e: PflanzeEintrag = PflanzeEintrag.new()
	e.id = String(z[0])
	e.pflanzen_name = String(z[1])
	e.familie = String(z[2])
	e.art = int(z[3]) as PflanzenMerkmale.Art
	e.mehrjaehrig = bool(z[4])
	e.licht = int(z[5]) as PflanzeEintrag.Licht
	e.wasserbedarf = int(z[6]) as PflanzeEintrag.Wasser
	e.naehrstoffbedarf = int(z[7]) as PflanzeEintrag.Naehrstoff
	e.temperatur_min = int(z[8])
	e.temperatur_max = int(z[9])
	e.frostempfindlich = bool(z[10])
	e.vorzucht_monate = _monate(z[11])
	e.aussaat_monate = _monate(z[12])
	e.ernte_monate = _monate(z[13])
	e.bluete_monate = _monate(z[14])
	e.farbe = Color(String(z[15]))
	e.wuchs_hoehe_cm = float(z[16])
	e.wuchs_breite_cm = float(z[17])
	e.wurzel_breite_cm = float(z[18])
	e.wurzel_tiefe_cm = float(z[19])
	e.keimrate = float(z[20])
	e.merkmale = PflanzenMerkmale.aus_text(String(z[21]))
	e.beschreibung = String(z[22])
	e.bild_pfad = bild_ordner + e.id + ".svg"
	return e


static func _monate(wert: Variant) -> Array[int]:
	var monate: Array[int] = []
	for m: Variant in wert as Array:
		monate.append(int(m))
	return monate
