extends Button
## Öffnet die Einstellungen (Sprache, Theme …) als Fenster über der Simulation – nur in der eigenen App,
## im Hauptprogramm erreicht man sie über das Hauptmenü. Die Simulation bleibt dabei unverändert offen.

const EINSTELLUNGEN_SZENE: PackedScene = preload("res://settings/settings_scren.tscn")

## Die offenen Einstellungen (damit ein zweiter Klick kein zweites Fenster öffnet)
var _einstellungen: Control = null


func _ready() -> void:
	visible = OS.has_feature("sinus_wellen_simulation")


func _on_pressed() -> void:
	if is_instance_valid(_einstellungen):
		return
	_einstellungen = EINSTELLUNGEN_SZENE.instantiate() as Control
	# Vor add_child setzen: _ready() der Einstellungen blendet dann den Hintergrund ein,
	# und "Zurück" schließt nur das Fenster statt zum Hauptmenü zu wechseln.
	_einstellungen.set("als_fenster", true)
	# Am Fenster statt an der Simulation, damit es auch einen Neuaufbau darunter übersteht
	get_tree().root.add_child(_einstellungen)
