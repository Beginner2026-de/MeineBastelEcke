class_name LeistenKnoepfe
extends Control
## Zwei Knöpfe oben auf der Zeichenfläche: links klappt die linke Leiste ein/auf, rechts "Details" die rechte.
## Gleiche Wirkung wie ein Tipp auf den Griff der jeweiligen Leiste (GartenSeitenleiste).
## Aufbau und Position stehen in szenen/leisten_knoepfe.tscn; hier nur Farben und Texte.

signal links_gedrueckt()
signal rechts_gedrueckt()

@onready var _links: Button = $Links
@onready var _rechts: Button = $Rechts

var _links_offen: bool = true
var _links_name: String = "Werkzeuge"
var _rechts_offen: bool = true


func _ready() -> void:
	_links.pressed.connect(links_gedrueckt.emit)
	_rechts.pressed.connect(rechts_gedrueckt.emit)
	_faerbe()


## name: wie die linke Leiste gerade heißt ("Werkzeuge" in der Übersicht, "Pflanzen" im Beet).
func zeige(links_offen: bool, links_name: String, rechts_offen: bool) -> void:
	_links_offen = links_offen
	_links_name = links_name
	_rechts_offen = rechts_offen
	if is_node_ready():
		_faerbe()


func _faerbe() -> void:
	_links.text = ("%s ausblenden" if _links_offen else "%s") % _links_name
	_links.tooltip_text = "Linke Leiste ein- oder ausklappen"
	_rechts.text = "Details ausblenden" if _rechts_offen else "Details"
	_rechts.tooltip_text = "Rechte Leiste (Details) ein- oder ausklappen"
	GartenTheme.style_button(_links, "werkzeug_aktiv" if _links_offen else "neutral", 6, 12, 7, 13)
	GartenTheme.style_button(_rechts, "werkzeug_aktiv" if _rechts_offen else "neutral", 6, 12, 7, 13)
