extends Button


# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	if OS.has_feature("sinus_wellen_simulation"):
		visible = false


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(_delta: float) -> void:
	pass
