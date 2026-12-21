class_name GartenStandort
extends RefCounted
## Wo der Garten liegt (Klimaregion) und welche Pflanzen deshalb in den Listen erscheinen.
## Gilt für alle Gärten und wird in user://einstellungen.cfg, Abschnitt [garten_standort], gespeichert.
##
## Eine Pflanze passt, wenn
##   - sie im Beet überwintert und ihre Winterhärte mindestens so tief ist wie der Winter der Region,
##   - der Sommer warm genug für ihre Mindesttemperatur ist (einjährige Pflanzen),
##   - und (nur in frostfreien Tropen) sie kein Obstgehölz ist, das Winterkälte zum Blühen braucht.
## Pro Pflanze lässt sich das übersteuern: Automatisch, Immer zeigen, Nie zeigen.

enum Modus { AUTOMATISCH, IMMER, NIE }

const DATEI: String = "user://einstellungen.cfg"
const ABSCHNITT: String = "garten_standort"

## [id, Gruppe, Name, Wintertiefst °C, Sommer (mittlere Tageshöchsttemperatur im wärmsten Monat) °C]
## Werte sind grobe Mittel für die Region; Höhenlage und Stadtklima verschieben sie.
const REGIONEN: Array[Array] = [
	["mitteleuropa", "Europa", "Mitteleuropa (Deutschland, Österreich, Schweiz)", -20, 24],
	["westeuropa", "Europa", "Westeuropa, atlantisch (Großbritannien, Irland, Benelux, Nordfrankreich)", -12, 21],
	["nordeuropa", "Europa", "Nordeuropa (Südskandinavien, Baltikum, Südfinnland)", -24, 20],
	["osteuropa", "Europa", "Osteuropa (Polen, Tschechien, Ukraine, Rumänien)", -25, 26],
	["suedeuropa", "Europa", "Südeuropa, Mittelmeer (Italien, Spanien, Portugal, Griechenland)", -5, 31],
	["gebirge", "Europa", "Gebirge, Hochlagen über 800 m", -28, 18],
	["russland_west", "Russland", "Westrussland (Moskau, St. Petersburg, Wolga)", -32, 23],
	["russland_sued", "Russland", "Südrussland (Krasnodar, Kaukasus-Vorland, Krim)", -20, 30],
	["sibirien", "Russland", "Ural und Sibirien", -45, 23],
	["russland_fernost", "Russland", "Russischer Fernost (Wladiwostok, Amur)", -32, 25],
	["ostasien", "Asien", "Ostasien gemäßigt (Japan, Korea, Nordchina)", -18, 29],
	["zentralasien", "Asien", "Zentralasien, Steppe (Kasachstan, Mongolei)", -38, 28],
	["naher_osten", "Asien", "Vorderasien (Türkei, Kaukasus, Iran-Hochland)", -12, 31],
	["subtropen_asien", "Asien", "Subtropisches Asien (Südchina, Taiwan, Nordindien)", 0, 33],
	["tropen_asien", "Asien", "Tropisches Asien (Südindien, Südostasien)", 15, 33],
	["nordamerika_ost", "Amerika", "Nordamerika Ost (Kanada Süd, USA Nordost, Mittlerer Westen)", -26, 28],
	["nordamerika_west", "Amerika", "Nordamerika Westküste (Pazifik-Nordwest, Kalifornien)", -6, 25],
	["nordamerika_sued", "Amerika", "Südliche USA, Mexiko-Hochland", -6, 34],
	["suedamerika_gemaessigt", "Amerika", "Südamerika gemäßigt (Chile, Argentinien, Uruguay)", -6, 28],
	["tropen_amerika", "Amerika", "Tropisches Amerika (Brasilien, Karibik, Mittelamerika)", 15, 32],
	["nordafrika", "Afrika & Ozeanien", "Nordafrika (Mittelmeerküste)", 0, 32],
	["tropen_afrika", "Afrika & Ozeanien", "Tropisches Afrika", 15, 32],
	["suedafrika", "Afrika & Ozeanien", "Südliches Afrika", -4, 28],
	["australien", "Afrika & Ozeanien", "Australien Süd, Neuseeland", -4, 26],
]
const STANDARD_REGION: String = "mitteleuropa"
## Ab diesem Wintertiefst gilt eine Region als frostfrei (Obstgehölze tragen dort kaum)
const FROSTFREI_AB_C: int = 10

static var region_id: String = STANDARD_REGION
## Aus: alle Pflanzen erscheinen (nur die Nie-zeigen-Liste wirkt)
static var nur_passende: bool = false
## pflanze_id -> Modus (nur IMMER und NIE werden gespeichert)
static var modi: Dictionary = {}
static var _geladen: bool = false


static func lade() -> void:
	if _geladen:
		return
	_geladen = true
	var cfg: ConfigFile = ConfigFile.new()
	if cfg.load(DATEI) != OK:
		return
	region_id = String(cfg.get_value(ABSCHNITT, "region", STANDARD_REGION))
	if region(region_id).is_empty():
		region_id = STANDARD_REGION
	nur_passende = bool(cfg.get_value(ABSCHNITT, "nur_passende", false))
	modi.clear()
	for pid: String in cfg.get_value(ABSCHNITT, "immer", PackedStringArray()) as PackedStringArray:
		modi[pid] = Modus.IMMER
	for pid: String in cfg.get_value(ABSCHNITT, "nie", PackedStringArray()) as PackedStringArray:
		modi[pid] = Modus.NIE


## Schreibt nur den eigenen Abschnitt; andere Einstellungen (z. B. Sprache) bleiben erhalten.
static func speichere() -> void:
	var cfg: ConfigFile = ConfigFile.new()
	cfg.load(DATEI)
	var immer: PackedStringArray = []
	var nie: PackedStringArray = []
	for pid: String in modi:
		if int(modi[pid]) == Modus.IMMER:
			immer.append(pid)
		elif int(modi[pid]) == Modus.NIE:
			nie.append(pid)
	cfg.set_value(ABSCHNITT, "region", region_id)
	cfg.set_value(ABSCHNITT, "nur_passende", nur_passende)
	cfg.set_value(ABSCHNITT, "immer", immer)
	cfg.set_value(ABSCHNITT, "nie", nie)
	var fehler: Error = cfg.save(DATEI)
	if fehler != OK:
		Loggie.warn("Standort nicht gespeichert: ", error_string(fehler))


static func region(id: String) -> Array:
	for r: Array in REGIONEN:
		if String(r[0]) == id:
			return r
	return []


static func modus(pflanze_id: String) -> Modus:
	lade()
	return int(modi.get(pflanze_id, Modus.AUTOMATISCH)) as Modus


static func setze_modus(pflanze_id: String, neu: Modus) -> void:
	if neu == Modus.AUTOMATISCH:
		modi.erase(pflanze_id)
	else:
		modi[pflanze_id] = neu


## Soll die Pflanze in Auswahllisten erscheinen?
static func zeigen(e: PflanzeEintrag) -> bool:
	lade()
	match modus(e.id):
		Modus.IMMER:
			return true
		Modus.NIE:
			return false
	return not nur_passende or grund(e).is_empty()


## Warum die Pflanze in der Region nicht (gut) wächst; leer = passt.
static func grund(e: PflanzeEintrag, id: String = "") -> String:
	lade()
	var r: Array = region(region_id if id.is_empty() else id)
	if r.is_empty():
		return ""
	var winter: int = int(r[3])
	var sommer: int = int(r[4])
	if e.ueberwintert() and e.winterhaerte() > winter:
		return "erfriert im Winter (winterhart bis %d °C, hier bis %d °C)" % [e.winterhaerte(), winter]
	if not e.mehrjaehrig and e.temperatur_min > sommer - 4:
		return "Sommer zu kühl (braucht ab %d °C, hier um %d °C)" % [e.temperatur_min, sommer]
	if winter >= FROSTFREI_AB_C and e.ist_gehoelz() and e.winterhaerte() <= -15 \
			and (e.ernte_monate.size() > 0 or e.art == PflanzenMerkmale.Art.BAEUME):
		return "braucht Winterkälte zum Blühen und Fruchten"
	return ""


static func region_text() -> String:
	lade()
	var r: Array = region(region_id)
	return String(r[2]) if not r.is_empty() else ""
