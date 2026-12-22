class_name PflanzenKlima
extends RefCounted
## Winterhärte der Standardpflanzen (tiefste Wintertemperatur im Freien, °C), für den Standort-Filter.
## Richtwerte aus Staudenkatalogen und USDA-Zonen, gerundet; im Topf, an der Hauswand oder mit Schutz
## geht oft mehr. Pflanzen ohne Eintrag schätzt PflanzeEintrag.winterhaerte().
## Neue Standardpflanzen hier eintragen; bestehende Nutzer bekommen die Werte per Migration
## (nur wenn das Feld noch leer ist).

const WINTERHAERTE: Dictionary = {
	# Stauden und Kräuter (mehrjährig)
	"akelei": -35, "beinwell": -35, "bergenie": -35, "blaukissen": -25, "blutweiderich": -35,
	"baerlauch": -30, "christrose": -30, "currykraut": -10, "schluesselblume": -30, "seifenkraut": -30,
	"erdbeere": -25, "estragon": -25, "fetthenne": -30, "funkie": -35, "rudbeckia": -35, "hornklee": -30,
	"grasnelke": -30, "brennnessel": -35, "herbstanemone": -20, "phlox": -30, "hornveilchen": -25,
	"schleifenblume": -25, "kartaeusernelke": -30, "katzenminze": -30, "pimpinelle": -30,
	"kokardenblume": -25, "kugeldistel": -30, "lavendel": -20, "liebstoeckel": -30, "lupine": -30,
	"madonnenlilie": -20, "meerrettich": -35, "melisse": -20, "minze": -30, "maedchenauge": -30,
	"nachtviole": -25, "oregano": -25, "pfingstrose": -35, "glockenblume": -30, "sonnenhut": -35,
	"herbstaster": -30, "rhabarber": -35, "rittersporn": -35, "rosmarin": -10, "salbei": -20,
	"sauerampfer": -35, "schafgarbe": -35, "schnittknoblauch": -25, "schnittlauch": -35, "iris": -30,
	"spargel": -30, "steppensalbei": -30, "taglilie": -35, "skabiose": -30, "thymian": -20,
	"waldmeister": -30, "wasserdost": -30, "lichtnelke": -30, "flockenblume": -30, "margerite": -30,
	"storchschnabel": -30, "wiesensalbei": -30, "wilde_malve": -25, "ysop": -25, "zitronenverbene": -5,
	# Zweijährige: überwintern als Rosette im Beet
	"fingerhut": -25, "nachtkerze": -30, "stockrose": -25, "koenigskerze": -25, "karde": -25,
	"wilde_moehre": -30, "bartnelke": -25, "goldlack": -15, "vergissmeinnicht": -25, "natternkopf": -25,
	# Gehölze, deren Mindesttemperatur nicht die Winterhärte ist
	"feige": -12, "mandel": -18, "pfirsich": -22, "aprikose": -22, "esskastanie": -22, "weinrebe": -20,
	"rhododendron": -22, "hortensie": -18, "buchsbaum": -22, "maulbeere": -20, "sommerflieder": -20,
	# Ab Version 8 (Pflanzen aus aller Welt; Gehölze über ihre Mindesttemperatur)
	"artischocke": -10, "topinambur": -30, "lorbeer": -8, "johanniskraut": -30, "engelwurz": -30, "weinraute": -20, "wermut": -30, "brunnenkresse": -20, "loewenzahn": -35, "tigerlilie": -35, "chrysantheme": -25, "prachtspiere": -35, "ballonblume": -35, "traenendes_herz": -35, "indianernessel": -30, "prachtkerze": -15, "eisblume": -20, "gaensebluemchen": -35, "schachbrettblume": -30, "kaiserkrone": -25,
}


## Wert aus der Tabelle oder WINTERHAERTE_UNBEKANNT.
static func winterhaerte_fuer(pflanze_id: String) -> int:
	return int(WINTERHAERTE.get(pflanze_id, PflanzeEintrag.WINTERHAERTE_UNBEKANNT))
