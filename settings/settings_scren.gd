extends Control

@onready var _sprache_auswahl: OptionButton = $VBoxContainer/MarginContainer/TabContainer/Aussehen/HBoxContainer/VBoxContainer2/OptionButton


func _ready() -> void:
	_baue_sprach_auswahl()


## Einträge: "Automatisch" und jede Sprache mit ihrem eigenen Namen (Sprache.SPRACHEN).
func _baue_sprach_auswahl() -> void:
	_sprache_auswahl.clear()
	_sprache_auswahl.add_item("Automatisch (Systemsprache)")
	_sprache_auswahl.set_item_metadata(0, Sprache.AUTOMATISCH)
	for eintrag: Array in Sprache.SPRACHEN:
		_sprache_auswahl.add_item(String(eintrag[1]))
		_sprache_auswahl.set_item_metadata(_sprache_auswahl.item_count - 1, String(eintrag[0]))
	for i: int in range(_sprache_auswahl.item_count):
		if String(_sprache_auswahl.get_item_metadata(i)) == Sprache.gewaehlt:
			_sprache_auswahl.select(i)
	_sprache_auswahl.tooltip_text = "Sprache der Oberfläche"
	_sprache_auswahl.item_selected.connect(_on_sprache_gewaehlt)


func _on_sprache_gewaehlt(index: int) -> void:
	# Beschriftungen mit Schlüssel aus locale/texte.csv wechseln sofort mit
	Sprache.setze(String(_sprache_auswahl.get_item_metadata(index)))


func _on_auflösungaussuchen_item_selected(index: int) -> void:
	if DisplayServer.window_get_mode() == 3:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	match index:
		0:
			DisplayServer.window_set_size(Vector2i(1920,1080))
		1:
			DisplayServer.window_set_size(Vector2i(1280,720))
		2:
			DisplayServer.window_set_size(FensterAnpassung.MIN_GROESSE)

func _on_scenexit_button_pressed() -> void:
	get_tree().change_scene_to_file("res://Hauptmenü/hauptmenü.tscn")


func _on_vollbild_pressed() -> void:
	if DisplayServer.window_get_mode() == 0:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	else:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
