extends Button

func _ready() -> void:
	if OS.has_feature("sinus_wellen_simulation"):
		visible = false

func _on_pressed() -> void:
	get_tree().change_scene_to_file("res://Hauptmenü/hauptmenü.tscn")
