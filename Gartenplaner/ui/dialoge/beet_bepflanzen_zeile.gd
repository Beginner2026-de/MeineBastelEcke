class_name BeetBepflanzenZeile
extends HBoxContainer
## Eine gewählte Pflanze im Dialog "Bepflanzung planen": Farbe, Name, Pflanzabstand, Anzahl, Entfernen.
## Aufbau in szenen/beet_bepflanzen_zeile.tscn; hier nur Inhalt und Farben.

signal geaendert()
signal entfernen_gedrueckt()

var eintrag: PflanzeEintrag = null

@onready var _farbe: ColorRect = $Farbe
@onready var _name: Label = $Name
@onready var _abstand: Label = $Abstand
@onready var _anzahl: SpinBox = $Anzahl
@onready var _entfernen: Button = $Entfernen


func _ready() -> void:
	_anzahl.value_changed.connect(geaendert.emit.unbind(1))
	_entfernen.pressed.connect(entfernen_gedrueckt.emit)
	GartenTheme.style_label(_name, 14)
	GartenTheme.style_label(_abstand, 12, true)
	GartenTheme.style_input(_anzahl.get_line_edit(), 8, 5, 14)
	GartenTheme.style_spin_pfeile(_anzahl)
	GartenTheme.style_button(_entfernen, "neutral", 6, 8, 4, 13)
	_zeige()


func setze(neu: PflanzeEintrag, anzahl: int) -> void:
	eintrag = neu
	if is_node_ready():
		_anzahl.set_value_no_signal(anzahl)
		_zeige()
	else:
		ready.connect(func() -> void: _anzahl.set_value_no_signal(anzahl), CONNECT_ONE_SHOT)


func anzahl() -> int:
	return int(_anzahl.value)


## Die Anzahl gilt nur bei "Feste Anzahl"; sonst bestimmt der Platz, wie viele es werden.
func zeige_anzahl(sichtbar: bool) -> void:
	_anzahl.visible = sichtbar


func _zeige() -> void:
	if eintrag == null:
		return
	_farbe.color = eintrag.farbe
	_name.text = eintrag.pflanzen_name
	_name.tooltip_text = eintrag.pflanzen_name
	_abstand.text = PflanzeEintrag.laenge_text(eintrag.pflanzabstand_cm())
