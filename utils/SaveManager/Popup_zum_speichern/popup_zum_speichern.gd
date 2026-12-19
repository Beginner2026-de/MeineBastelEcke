class_name POPUP_ZUM_SPEICHERN
extends PopupPanel
## Fragt einen Namen für den Speicherstand ab.
## Öffnen:  var fenster := POPUP_ZUM_SPEICHERN.oeffnen("Vorschlag")
##          fenster.name_bestaetigt.connect(meine_speicher_funktion)

signal name_bestaetigt(speicher_name: String)

# Szene wird erst in oeffnen() geladen (preload der eigenen Szene wäre ein Zirkelbezug)
const SZENE_PFAD: String = "res://utils/SaveManager/Popup_zum_speichern/Popup_zum_speichern.tscn"
const MIN_LAENGE: int = 2

@onready var line_edit: LineEdit = $PanelContainer/MarginContainer/VBoxContainer/LineEdit
@onready var error_nachrichten: LineEdit = $"PanelContainer/MarginContainer/VBoxContainer/Error Nachrichten"


static func oeffnen(vorschlag: String = "") -> POPUP_ZUM_SPEICHERN:
	var fenster: POPUP_ZUM_SPEICHERN = (load(SZENE_PFAD) as PackedScene).instantiate()
	var baum: SceneTree = Engine.get_main_loop() as SceneTree
	baum.root.add_child(fenster)
	fenster.line_edit.text = vorschlag
	fenster.line_edit.select_all()
	fenster.size = Vector2i(int(baum.root.size.x / 3.0), 10)
	fenster.popup_centered()
	return fenster


func _ready() -> void:
	error_nachrichten.visible = false
	line_edit.grab_focus()


func _on_abrechen_pressed() -> void:
	queue_free()


func _on_speichern_pressed() -> void:
	var speicher_name: String = line_edit.text.strip_edges()
	if speicher_name.length() < MIN_LAENGE:
		_zeige_fehler("Name ist zu kurz (mindestens %d Zeichen)" % MIN_LAENGE)
		return
	name_bestaetigt.emit(speicher_name)
	queue_free()


func _zeige_fehler(nachricht: String) -> void:
	error_nachrichten.add_theme_color_override("font_uneditable_color", Color.RED)
	error_nachrichten.visible = true
	error_nachrichten.text = nachricht


func _on_line_edit_text_submitted(_new_text: String) -> void:
	_on_speichern_pressed()
