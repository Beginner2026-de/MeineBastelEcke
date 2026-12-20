extends OptionButton
## Sprachauswahl in den Einstellungen. Die Einträge stehen in settings_scren.tscn:
##   ID 0 = Automatisch (Systemsprache), ID 1, 2 … = Sprache.SPRACHEN in derselben Reihenfolge
##   (1 = Deutsch, 2 = English). Neue Sprache: Eintrag in der Szene anhängen und in Sprache.SPRACHEN ergänzen.


func _ready() -> void:
	select(get_item_index(_id_von(Sprache.gewaehlt)))


func _on_item_selected(index: int) -> void:
	# Beschriftungen mit Schlüssel aus locale/texte.csv wechseln sofort mit
	Sprache.setze(_code_von(get_item_id(index)))


static func _code_von(id: int) -> String:
	if id <= 0 or id > Sprache.SPRACHEN.size():
		return Sprache.AUTOMATISCH
	return String(Sprache.SPRACHEN[id - 1][0])


static func _id_von(code: String) -> int:
	for i: int in range(Sprache.SPRACHEN.size()):
		if String(Sprache.SPRACHEN[i][0]) == code:
			return i + 1
	return 0
