class_name POPUP_UMBENNEN
extends PopupPanel
## Fragt einen neuen Namen ab und meldet ihn per Signal.

signal speicherstand_zelle_neuer_name(neuer_name: String)

@onready var zeile_neuer_name: LineEdit = $PanelContainer/MarginContainer/VBoxContainer/neuer_name


func _ready() -> void:
	zeile_neuer_name.grab_focus()


func _on_abbrechen_pressed() -> void:
	queue_free()


func _on_speichern_pressed() -> void:
	var neuer_name: String = zeile_neuer_name.text.strip_edges()
	if neuer_name.is_empty():
		return
	speicherstand_zelle_neuer_name.emit(neuer_name)
	queue_free()


func _on_neuer_name_text_submitted(_new_text: String) -> void:
	_on_speichern_pressed()
