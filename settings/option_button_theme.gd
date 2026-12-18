extends OptionButton

func _ready() -> void:
	selected = ThemeManager.current_theme_index

func _on_item_selected(index: int) -> void:
	ThemeManager.GetColorForThemesByIndex(index)
