class_name AuswahlAnzeige
extends PanelContainer
## Leiste unten in der Mitte der Zeichenfläche: zeigt, was ausgewählt bzw. welches Werkzeug aktiv ist,
## mit einem Knopf zum Beenden. Wichtig auf dem Handy: Nach dem Setzen einer Pflanze bleibt das
## Pflanz-Werkzeug aktiv – mit "Fertig" verschiebt der Finger wieder die Ansicht, statt neu zu pflanzen.
## Aussehen (Aufbau, Größen, Texte) steht in szenen/auswahl_anzeige.tscn; hier nur Farben und Inhalt.

signal abwaehlen_gedrueckt()

@onready var _symbol: ColorRect = $Zeile/Symbol
@onready var _art: Label = $Zeile/Texte/Art
@onready var _name: Label = $Zeile/Texte/Name
@onready var _knopf: Button = $Zeile/Abwaehlen


func _ready() -> void:
	visible = false
	_knopf.pressed.connect(abwaehlen_gedrueckt.emit)
	faerbe()


## Farben aus dem aktuellen Theme (auch nach einem Theme-Wechsel aufrufen).
func faerbe() -> void:
	add_theme_stylebox_override("panel", GartenTheme.schatten_box(GartenTheme.panel_farbe(), GartenTheme.akzent(), 12, 12, 14, 8))
	GartenTheme.style_label(_art, 11, true)
	GartenTheme.style_label(_name, 14)
	GartenTheme.style_button(_knopf, "primaer", 7, 14, 6, 13)


## art: "Setzen", "Ausgewählt" …; leerer Name blendet die Leiste aus.
func zeige(art: String, objekt_name: String, farbe: Color, knopf_text: String) -> void:
	visible = not objekt_name.is_empty()
	_art.text = art
	_name.text = objekt_name
	_name.tooltip_text = objekt_name
	_symbol.color = farbe
	_knopf.text = knopf_text
