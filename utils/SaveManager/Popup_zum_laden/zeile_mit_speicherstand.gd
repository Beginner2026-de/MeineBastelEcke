class_name ZELLE_MIT_SPEICHER_STAND
extends Control
## Eine Zeile im Lade-Popup. Sendet nur Anfragen über den DateiBus,
## die eigentliche Arbeit macht der SaveManager bzw. die App.

const POPUP_UMBENENNEN: PackedScene = preload("uid://mgf7cilwu2yy")

@onready var name_des_speicherstand: Label = $PanelContainer/MarginContainer/HBoxContainer/Name_des_speicherstand

var path_zu_der_datei: String = ""


func init(datei_pfad: String) -> void:
	path_zu_der_datei = datei_pfad
	name_des_speicherstand.text = SaveManager.name_aus_pfad(datei_pfad)
	# Lange Namen mit "…" kürzen, statt das Fenster breiter zu machen; voller Name als Tooltip
	name_des_speicherstand.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_des_speicherstand.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	name_des_speicherstand.tooltip_text = name_des_speicherstand.text


func _on_laden_pressed() -> void:
	DateiBus.speicherstand_laden_gedrückt.emit(path_zu_der_datei)


func _on_umbennenen_pressed() -> void:
	var fenster: POPUP_UMBENNEN = POPUP_UMBENENNEN.instantiate()
	add_child(fenster)
	fenster.size = Vector2i(int(get_tree().root.size.x / 3.0), fenster.size.y)
	fenster.popup_centered()
	fenster.speicherstand_zelle_neuer_name.connect(_on_neuer_name)


func _on_neuer_name(neuer_name: String) -> void:
	DateiBus.speicherstand_umbenennen_gedrückt.emit(path_zu_der_datei, neuer_name)


func _on_löschen_pressed() -> void:
	DateiBus.speicherstand_loeschen_gedrückt.emit(path_zu_der_datei)
