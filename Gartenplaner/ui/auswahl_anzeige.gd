class_name AuswahlAnzeige
extends PanelContainer
## Leiste unten in der Mitte der Zeichenfläche: zeigt, was ausgewählt bzw. welches Werkzeug aktiv ist,
## mit einem Knopf zum Beenden. Wichtig auf dem Handy: Nach dem Setzen einer Pflanze bleibt das
## Pflanz-Werkzeug aktiv – mit "Fertig" verschiebt der Finger wieder die Ansicht, statt neu zu pflanzen.
## Aussehen (Aufbau, Größen, Texte) steht in szenen/auswahl_anzeige.tscn; hier nur Farben und Inhalt.

signal abwaehlen_gedrueckt()
## Nur bei Beet, Rasen, Hütte und Terrasse: Form-Modus starten, Ecke löschen, zurück zum Rechteck
signal form_gedrueckt()
signal ecke_loeschen_gedrueckt()
signal rechteck_gedrueckt()

@onready var _symbol: ColorRect = $Zeile/Symbol
@onready var _art: Label = $Zeile/Texte/Art
@onready var _name: Label = $Zeile/Texte/Name
@onready var _knopf: Button = $Zeile/Abwaehlen
@onready var _form: Button = $Zeile/Form
@onready var _ecke_loeschen: Button = $Zeile/EckeLoeschen
@onready var _rechteck: Button = $Zeile/Rechteck


func _ready() -> void:
	visible = false
	_knopf.pressed.connect(abwaehlen_gedrueckt.emit)
	_form.pressed.connect(form_gedrueckt.emit)
	_ecke_loeschen.pressed.connect(ecke_loeschen_gedrueckt.emit)
	_rechteck.pressed.connect(rechteck_gedrueckt.emit)
	faerbe()


## Farben aus dem aktuellen Theme (auch nach einem Theme-Wechsel aufrufen).
func faerbe() -> void:
	add_theme_stylebox_override("panel", GartenTheme.schatten_box(GartenTheme.panel_farbe(), GartenTheme.akzent(), 12, 12, 14, 8))
	GartenTheme.style_label(_art, 11, true)
	GartenTheme.style_label(_name, 14)
	GartenTheme.style_button(_knopf, "primaer", 7, 14, 6, 13)
	for extra: Button in [_form, _ecke_loeschen, _rechteck]:
		GartenTheme.style_button(extra, "neutral", 7, 12, 6, 13)


## art: "Setzen", "Ausgewählt" …; leerer Name blendet die Leiste aus.
func zeige(art: String, objekt_name: String, farbe: Color, knopf_text: String) -> void:
	visible = not objekt_name.is_empty()
	_art.text = art
	_name.text = objekt_name
	_name.tooltip_text = objekt_name
	_symbol.color = farbe
	_knopf.text = knopf_text
	zeige_form_knoepfe(false, false, false)


## Zusatzknöpfe für die Form (nach zeige() aufrufen; zeige() blendet sie aus).
func zeige_form_knoepfe(form_aendern: bool, ecke_loeschen: bool, rechteck: bool) -> void:
	_form.visible = form_aendern
	_ecke_loeschen.visible = ecke_loeschen
	_rechteck.visible = rechteck
