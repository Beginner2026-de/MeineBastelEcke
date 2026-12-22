class_name PflanzenWiki
extends RefCounted
## Wikipedia-Artikel (de) zu den Standardpflanzen. Der Link steht in PflanzeEintrag.wiki_link und kann
## im Datenbank-Fenster geändert werden; diese Tabelle füllt ihn nur bei neuen Datenbanken und in der
## Migration auf Version 11 (dort nur, wo noch kein Link eingetragen ist).
##
## Geprüft am 22.12.2026 über die Wikipedia-Schnittstelle: Jeder Titel ist ein Artikel, keine
## Begriffsklärung. Wo der Name mehrdeutig ist (z. B. "Dill", "Apfelbaum") oder auf die ganze Gattung
## zeigt, steht der Artikel der passenden Art (z. B. "Dill (Pflanze)", "Kulturapfel", "Echter Salbei").

const BASIS_URL: String = "https://de.wikipedia.org/wiki/"

## Pflanzen-ID -> Titel des Artikels
const ARTIKEL: Dictionary = {
	"tomate": "Tomate", "basilikum": "Basilikum", "karotte": "Karotte", "salat": "Kopfsalat",
	"erdbeere": "Gartenerdbeere", "zucchini": "Zucchini", "radieschen": "Radieschen", "paprika": "Gemüsepaprika",
	"zwiebel": "Zwiebel", "knoblauch": "Knoblauch", "buschbohne": "Gartenbohne", "gurke": "Gurke",
	"ringelblume": "Ringelblume", "spinat": "Spinat", "kartoffel": "Kartoffel", "fenchel": "Fenchel",
	"petersilie": "Petersilie", "sellerie": "Echter Sellerie", "kohl": "Kopfkohl", "erbse": "Erbse",
	"salbei": "Echter Salbei", "melisse": "Zitronenmelisse", "mangold": "Mangold", "rote_bete": "Rote Bete",
	"stangenbohne": "Gartenbohne", "dicke_bohne": "Ackerbohne", "porree": "Lauch", "kohlrabi": "Kohlrabi",
	"brokkoli": "Brokkoli", "blumenkohl": "Blumenkohl", "rosenkohl": "Rosenkohl", "gruenkohl": "Grünkohl",
	"chinakohl": "Chinakohl", "kuerbis": "Gartenkürbis", "feldsalat": "Feldsalat", "rucola": "Rucola",
	"pastinake": "Pastinak", "rettich": "Garten-Rettich", "mais": "Zuckermais", "aubergine": "Aubergine",
	"endivie": "Endivie", "schwarzwurzel": "Garten-Schwarzwurzel", "meerrettich": "Meerrettich",
	"rhabarber": "Gemeiner Rhabarber", "spargel": "Gemüsespargel", "schnittlauch": "Schnittlauch",
	"dill": "Dill (Pflanze)", "thymian": "Echter Thymian", "rosmarin": "Rosmarin", "oregano": "Oregano",
	"minze": "Minzen", "koriander": "Echter Koriander", "bohnenkraut": "Sommer-Bohnenkraut", "kerbel": "Kerbel",
	"liebstoeckel": "Liebstöckel", "borretsch": "Borretsch", "lavendel": "Echter Lavendel", "tagetes": "Tagetes",
	"kapuzinerkresse": "Große Kapuzinerkresse", "sonnenblume": "Sonnenblume", "majoran": "Majoran",
	"estragon": "Estragon", "ysop": "Ysop", "currykraut": "Italienische Strohblume",
	"pimpinelle": "Kleiner Wiesenknopf", "sauerampfer": "Wiesen-Sauerampfer", "baerlauch": "Bärlauch",
	"waldmeister": "Waldmeister", "kamille": "Echte Kamille", "gartenkresse": "Gartenkresse",
	"beinwell": "Beinwell", "brennnessel": "Große Brennnessel", "schnittknoblauch": "Knoblauch-Schnittlauch",
	"zitronenverbene": "Zitronenstrauch", "kuemmel": "Echter Kümmel", "phacelia": "Rainfarn-Phazelie",
	"kornblume": "Kornblume", "klatschmohn": "Klatschmohn", "kornrade": "Kornrade", "zinnie": "Zinnie",
	"cosmea": "Schmuckkörbchen", "jungfer_im_gruenen": "Jungfer im Grünen",
	"loewenmaeulchen": "Großes Löwenmaul", "duftwicke": "Duftende Platterbse", "strohblume": "Garten-Strohblume",
	"geranie": "Pelargonien", "petunie": "Petunien", "fuchsie": "Fuchsien", "begonie": "Begonien",
	"fleissiges_lieschen": "Fleißiges Lieschen", "lobelie": "Männertreu", "verbene": "Patagonisches Eisenkraut",
	"vergissmeinnicht": "Vergissmeinnicht", "hornveilchen": "Hornveilchen", "bartnelke": "Bartnelke",
	"goldlack": "Goldlack", "ziertabak": "Tabak (Gattung)", "wunderblume": "Wunderblume",
	"nachtviole": "Nachtviolen", "portulakroeschen": "Portulakröschen", "dahlie": "Dahlien",
	"gladiole": "Gladiolen", "sonnenhut": "Purpur-Sonnenhut", "rudbeckia": "Rudbeckien",
	"katzenminze": "Echte Katzenminze", "steppensalbei": "Hain-Salbei", "wiesensalbei": "Wiesensalbei",
	"fetthenne": "Große Fetthenne", "schafgarbe": "Gemeine Schafgarbe", "margerite": "Magerwiesen-Margerite",
	"rittersporn": "Rittersporne", "lupine": "Vielblättrige Lupine", "fingerhut": "Roter Fingerhut",
	"glockenblume": "Pfirsichblättrige Glockenblume", "akelei": "Gemeine Akelei",
	"storchschnabel": "Wiesen-Storchschnabel", "phlox": "Hoher Stauden-Phlox", "pfingstrose": "Pfingstrosen",
	"funkie": "Funkien", "herbstaster": "Raublatt-Aster", "taglilie": "Taglilien", "iris": "Schwertlilien",
	"maedchenauge": "Mädchenaugen", "kugeldistel": "Kugeldisteln", "blutweiderich": "Gewöhnlicher Blutweiderich",
	"wasserdost": "Wasserdost", "koenigskerze": "Großblütige Königskerze",
	"natternkopf": "Gewöhnlicher Natternkopf", "wilde_moehre": "Wilde Möhre", "wilde_malve": "Wilde Malve",
	"stockrose": "Gewöhnliche Stockrose", "nachtkerze": "Gemeine Nachtkerze",
	"seifenkraut": "Gewöhnliches Seifenkraut", "flockenblume": "Wiesen-Flockenblume",
	"skabiose": "Tauben-Skabiose", "kartaeusernelke": "Kartäusernelke", "hornklee": "Gewöhnlicher Hornklee",
	"karde": "Wilde Karde", "grasnelke": "Grasnelken", "blaukissen": "Blaukissen",
	"schleifenblume": "Immergrüne Schleifenblume", "hauswurz": "Hauswurz (Gattung)", "christrose": "Schneerose",
	"herbstanemone": "Herbst-Anemone", "bergenie": "Bergenien", "schluesselblume": "Echte Schlüsselblume",
	"lichtnelke": "Weiße Lichtnelke", "kokardenblume": "Kokardenblumen", "madonnenlilie": "Madonnen-Lilie",
	"tulpe": "Tulpen", "narzisse": "Narzissen", "krokus": "Krokusse", "schneegloeckchen": "Schneeglöckchen",
	"winterling": "Winterling", "traubenhyazinthe": "Traubenhyazinthen", "blaustern": "Blausterne",
	"zierlauch": "Lauch (Gattung)", "hyazinthe": "Gartenhyazinthe", "johannisbeere": "Rote Johannisbeere",
	"schwarze_johannisbeere": "Schwarze Johannisbeere", "stachelbeere": "Stachelbeere",
	"jostabeere": "Jostabeere", "himbeere": "Himbeere", "brombeere": "Brombeeren",
	"heidelbeere": "Kulturheidelbeeren", "aronia": "Apfelbeeren", "holunder": "Schwarzer Holunder",
	"haselnuss": "Gemeine Hasel", "weissdorn": "Eingriffeliger Weißdorn", "schlehe": "Schlehdorn",
	"hundsrose": "Hundsrose", "kornelkirsche": "Kornelkirsche", "felsenbirne": "Felsenbirnen",
	"sanddorn": "Sanddorn", "salweide": "Sal-Weide", "sommerflieder": "Sommerflieder", "flieder": "Flieder",
	"forsythie": "Forsythien", "hortensie": "Gartenhortensie", "rhododendron": "Rhododendren",
	"buchsbaum": "Gewöhnlicher Buchsbaum", "liguster": "Gewöhnlicher Liguster",
	"pfaffenhuetchen": "Gewöhnlicher Spindelstrauch", "schneeball": "Gewöhnlicher Schneeball",
	"berberitze": "Gewöhnliche Berberitze", "efeu": "Gemeiner Efeu", "geissblatt": "Waldgeißblatt",
	"weinrebe": "Weinrebe", "wildrose_strauch": "Wildrosen", "edelrose": "Teehybride", "apfel": "Kulturapfel",
	"saeulenapfel": "Kulturapfel", "birne": "Kultur-Birne", "suesskirsche": "Vogelkirsche",
	"sauerkirsche": "Sauerkirsche", "zwetschge": "Zwetschge", "mirabelle": "Mirabelle",
	"reneklode": "Edel-Pflaume", "pfirsich": "Pfirsich", "aprikose": "Aprikose", "quitte": "Quitte",
	"mispel": "Mispel", "walnuss": "Echte Walnuss", "esskastanie": "Edelkastanie", "baumhasel": "Baum-Hasel",
	"maulbeere": "Schwarze Maulbeere", "feige": "Echte Feige", "mandel": "Mandelbaum", "eberesche": "Vogelbeere",
	"feldahorn": "Feldahorn", "hainbuche": "Gemeine Hainbuche", "birke": "Hänge-Birke",
	"winterlinde": "Winterlinde", "vogelkirsche": "Vogelkirsche", "zierapfel": "Äpfel",
	"zierkirsche": "Japanische Blütenkirsche", "suesskartoffel": "Süßkartoffel", "okra": "Okra",
	"chili": "Capsicum frutescens", "tomatillo": "Tomatillo", "physalis": "Kapstachelbeere",
	"melone": "Zuckermelone", "wassermelone": "Wassermelone", "erdnuss": "Erdnuss", "edamame": "Edamame",
	"kichererbse": "Kichererbse", "linse": "Linse (Botanik)", "spargelbohne": "Spargelbohne",
	"feuerbohne": "Feuerbohne", "pak_choi": "Pak Choi", "mizuna": "Rübsen (Pflanze)", "daikon": "Winterrettich",
	"steckruebe": "Steckrübe", "mairuebe": "Mairübe", "palmkohl": "Palmkohl", "radicchio": "Radicchio",
	"melde": "Gartenmelde", "neuseelaender_spinat": "Neuseeländer Spinat", "amaranth": "Amarant",
	"quinoa": "Quinoa", "buchweizen": "Buchweizen", "artischocke": "Artischocke", "topinambur": "Topinambur",
	"yacon": "Yacón", "ingwer": "Ingwer", "kurkuma": "Kurkuma", "maniok": "Maniok", "taro": "Taro",
	"zitronengras": "Zitronengras", "thai_basilikum": "Thai-Basilikum", "shiso": "Schwarznessel",
	"stevia": "Stevia", "anis": "Anis", "schwarzkuemmel": "Schwarzkümmel", "bockshornklee": "Bockshornklee",
	"lorbeer": "Echter Lorbeer", "johanniskraut": "Echtes Johanniskraut", "engelwurz": "Arznei-Engelwurz",
	"weinraute": "Weinraute", "wermut": "Wermutkraut", "ananassalbei": "Honigmelonen-Salbei",
	"brunnenkresse": "Echte Brunnenkresse", "loewenzahn": "Gewöhnlicher Löwenzahn",
	"tithonie": "Mexikanische Sonnenblume", "kapkoerbchen": "Kapkörbchen", "gazanie": "Gazanien",
	"kalifornischer_mohn": "Kalifornischer Mohn", "bechermalve": "Strauchpappeln", "sommeraster": "Sommeraster",
	"mehlsalbei": "Mehliger Salbei", "canna": "Blumenrohr", "tigerlilie": "Tiger-Lilie",
	"chrysantheme": "Garten-Chrysantheme", "prachtspiere": "Prachtspieren", "ballonblume": "Ballonblume",
	"traenendes_herz": "Tränendes Herz", "schmucklilie": "Schmucklilien", "indianernessel": "Indianernessel",
	"prachtkerze": "Prachtkerze", "eisblume": "Delosperma", "gaensebluemchen": "Gänseblümchen",
	"schachbrettblume": "Schachblume", "kaiserkrone": "Kaiserkrone", "garteneibisch": "Straucheibisch",
	"roseneibisch": "Chinesischer Roseneibisch", "bougainvillea": "Bougainvillea", "oleander": "Oleander",
	"jasmin": "Echter Jasmin", "passionsblume": "Blaue Passionsblume", "kamelie": "Japanische Kamelie",
	"teestrauch": "Tee (Pflanze)", "faecherahorn": "Fächer-Ahorn", "bambus": "Fargesia",
	"granatapfel": "Granatapfel", "kiwi": "Actinidia deliciosa", "kiwibeere": "Scharfzähniger Strahlengriffel",
	"maibeere": "Blaue Heckenkirsche", "cranberry": "Großfrüchtige Moosbeere", "goji": "Gemeiner Bocksdorn",
	"erbsenstrauch": "Gemeiner Erbsenstrauch", "eibe": "Europäische Eibe", "olive": "Olivenbaum",
	"zitrone": "Zitrone", "orange": "Orange (Frucht)", "kaki": "Kaki", "mango": "Mango", "avocado": "Avocado",
	"banane": "Bananen", "papaya": "Papaya", "hanfpalme": "Chinesische Hanfpalme",
	"indianerbanane": "Dreilappige Papau", "zuckerahorn": "Zucker-Ahorn", "laerche": "Europäische Lärche",
	"zirbe": "Zirbelkiefer", "waldkiefer": "Waldkiefer", "rotbuche": "Rotbuche", "stieleiche": "Stieleiche",
	"trompetenbaum": "Gewöhnlicher Trompetenbaum", "ginkgo": "Ginkgo", "magnolie": "Tulpen-Magnolie",
}


## Link zum Artikel einer Standardpflanze, "" wenn es keinen gibt.
static func link_fuer(pflanze_id: String) -> String:
	if not ARTIKEL.has(pflanze_id):
		return ""
	return BASIS_URL + String(ARTIKEL[pflanze_id]).replace(" ", "_")


## Trägt bei Standardpflanzen ohne Link den Wikipedia-Link ein. Gibt die Anzahl zurück.
static func ergaenze(db: PflanzenDatenbank) -> int:
	var anzahl: int = 0
	for e: PflanzeEintrag in db.eintraege:
		if e == null or not e.wiki_link.is_empty():
			continue
		var link: String = link_fuer(e.id)
		if not link.is_empty():
			e.wiki_link = link
			anzahl += 1
	return anzahl


## Öffnet einen Link im Browser. Umlaute, Leerzeichen und Klammern werden dabei kodiert,
## damit auch selbst eingetragene Links überall funktionieren.
static func oeffne(link: String) -> void:
	var text: String = link.strip_edges()
	if text.is_empty():
		return
	if not text.contains("://"):
		text = "https://" + text
	var sicher: String = ""
	for i: int in range(text.length()):
		var zeichen: String = text[i]
		if zeichen.unicode_at(0) > 127 or zeichen == " " or zeichen == "(" or zeichen == ")":
			sicher += zeichen.uri_encode()
		else:
			sicher += zeichen
	OS.shell_open(sicher)
