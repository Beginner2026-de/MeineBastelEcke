extends Button


# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	if OS.has_feature("sinus_wellen_simulation"):
		visible = true
	else:
		visible = false
		




func _on_pressed() -> void:
	get_tree().quit()
