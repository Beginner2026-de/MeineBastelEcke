class_name POPUP_ZUM_LADEN
extends PopupPanel
## Listet alle Speicherstände einer App. Jede Zeile kann laden, umbenennen und löschen.
## Öffnen:  POPUP_ZUM_LADEN.oeffnen("garten")
## Geladen wird nicht hier: die App hört auf DateiBus.speicherstand_laden_gedrückt.

# Szene wird erst in oeffnen() geladen (preload der eigenen Szene wäre ein Zirkelbezug)
const SZENE_PFAD: String = "res://utils/SaveManager/Popup_zum_laden/popup_zum_laden.tscn"
const ZEILE: PackedScene = preload("res://utils/SaveManager/Popup_zum_laden/zeile_mit_speicherstand.tscn")

@onready var button_container: VBoxContainer = $"Hintergrund/MarginContainer/VBoxContainer/Spielstande container/Spielstände button container"

var app_name: String = ""


static func oeffnen(p_app_name: String) -> POPUP_ZUM_LADEN:
	var fenster: POPUP_ZUM_LADEN = (load(SZENE_PFAD) as PackedScene).instantiate()
	var baum: SceneTree = Engine.get_main_loop() as SceneTree
	baum.root.add_child(fenster)
	fenster.zeige_speicherstaende(p_app_name)
	# Ein Drittel der Bildfläche. Nicht root.size nehmen: das ist die echte Fenstergröße in Pixeln,
	# das Projekt rechnet aber immer mit 1920 × 1080 und skaliert nur (stretch mode canvas_items).
	var groesse: Vector2i = Vector2i(baum.root.get_visible_rect().size / 3.0)
	fenster.size = groesse
	fenster.popup_centered(groesse)
	return fenster


func _ready() -> void:
	DateiBus.speicherstand_laden_gedrückt.connect(_on_laden_gedrueckt)
	DateiBus.speicherstand_geloescht.connect(_liste_neu_aufbauen)
	DateiBus.speicherstand_umbenannt.connect(_liste_neu_aufbauen)


func zeige_speicherstaende(p_app_name: String) -> void:
	app_name = p_app_name
	var pfade: PackedStringArray = SaveManager.liste(app_name)
	Loggie.debug("Speicherstände für ", app_name, ": ", pfade.size())
	for pfad: String in pfade:
		var zeile: ZELLE_MIT_SPEICHER_STAND = ZEILE.instantiate()
		button_container.add_child(zeile)
		zeile.init(pfad)


func _liste_neu_aufbauen() -> void:
	for zeile: Node in button_container.get_children():
		zeile.queue_free()
	zeige_speicherstaende(app_name)


func _on_laden_gedrueckt(_pfad: String) -> void:
	queue_free()


func _on_abbrechen_pressed() -> void:
	queue_free()
