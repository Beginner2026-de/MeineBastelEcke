class_name PflanzenBeziehung
extends Resource
## Wie zwei Pflanzen der Datenbank zueinander stehen.
##
## Jede Beziehung steht genau einmal in PflanzenDatenbank.beziehungen und gilt in beide
## Richtungen: "Tomate – Basilikum: gut" ist dasselbe wie "Basilikum – Tomate: gut".
## pflanze_a / pflanze_b sind IDs von Pflanzen, die in der Datenbank existieren.

enum Art { GUT, NEUTRAL, SCHLECHT }

const ART_TEXT: Array[String] = ["Gut", "Neutral", "Schlecht"]

@export var pflanze_a: String = ""
@export var pflanze_b: String = ""
@export var art: Art = Art.NEUTRAL
@export_multiline var grund: String = ""


static func erstelle(id_1: String, id_2: String, p_art: Art, p_grund: String) -> PflanzenBeziehung:
	var b: PflanzenBeziehung = PflanzenBeziehung.new()
	# Feste Reihenfolge, damit ein Paar immer gleich aussieht
	b.pflanze_a = mini_id(id_1, id_2)
	b.pflanze_b = id_2 if b.pflanze_a == id_1 else id_1
	b.art = p_art
	b.grund = p_grund
	return b


static func mini_id(id_1: String, id_2: String) -> String:
	return id_1 if id_1 < id_2 else id_2


func betrifft(pflanze_id: String) -> bool:
	return pflanze_a == pflanze_id or pflanze_b == pflanze_id


func verbindet(id_1: String, id_2: String) -> bool:
	return (pflanze_a == id_1 and pflanze_b == id_2) or (pflanze_a == id_2 and pflanze_b == id_1)


## Die jeweils andere Pflanze der Beziehung.
func partner_von(pflanze_id: String) -> String:
	return pflanze_b if pflanze_a == pflanze_id else pflanze_a


func art_text() -> String:
	return ART_TEXT[art]
