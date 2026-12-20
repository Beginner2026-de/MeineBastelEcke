extends Control

## Hinweis "Neue Version verfügbar" – wird nur gebaut, wenn es ein Update gibt.
var _update_hinweis: Control = null


func _ready() -> void:
	UpdateManager.status_geaendert.connect(_zeige_update_hinweis)
	_zeige_update_hinweis()


func _on_gotosettings_button_pressed() -> void:
	get_tree().change_scene_to_file("res://settings/settings_scren.tscn")


func _on_sinus_wellen_simulation_2_pressed() -> void:
	get_tree().change_scene_to_file("res://Sinus-Simulation2/grapfedit/sinusSimulation2.tscn")


func _on_gartenplaner_pressed() -> void:
	get_tree().change_scene_to_file("res://Gartenplaner/gartenplaner.tscn")


# --- Update-Hinweis ---

func _zeige_update_hinweis() -> void:
	if _update_hinweis != null or not UpdateManager.soll_hinweis_zeigen():
		return
	_update_hinweis = _baue_update_hinweis(String(UpdateManager.neueste.get("version", "")))
	var spalte: VBoxContainer = $VBoxContainer
	spalte.add_child(_update_hinweis)
	spalte.move_child(_update_hinweis, 1)  # direkt unter die Überschrift


func _baue_update_hinweis(version: String) -> Control:
	var aussen: MarginContainer = MarginContainer.new()
	aussen.add_theme_constant_override("margin_left", 10)
	aussen.add_theme_constant_override("margin_right", 10)

	var rahmen: PanelContainer = PanelContainer.new()
	var stil: StyleBoxFlat = StyleBoxFlat.new()
	stil.bg_color = ThemeManager.color_surface
	stil.border_color = ThemeManager.color_accent
	stil.set_border_width_all(2)
	stil.set_corner_radius_all(6)
	stil.set_content_margin_all(12)
	rahmen.add_theme_stylebox_override("panel", stil)
	aussen.add_child(rahmen)

	var zeile: HBoxContainer = HBoxContainer.new()
	zeile.add_theme_constant_override("separation", 12)
	rahmen.add_child(zeile)

	var text: Label = Label.new()
	text.text = tr("Neue Version {version} ist verfügbar  (installiert: {installiert})").format(
		{"version": version, "installiert": UpdateManager.installierte_version()})
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	text.add_theme_font_size_override("font_size", ThemeManager.font_size_base)
	zeile.add_child(text)

	var download: Button = Button.new()
	download.text = "Herunterladen"
	download.pressed.connect(UpdateManager.oeffne_download)
	zeile.add_child(download)

	var spaeter: Button = Button.new()
	spaeter.text = "Später"
	spaeter.tooltip_text = "Beim nächsten Start wieder erinnern"
	spaeter.pressed.connect(aussen.queue_free)
	zeile.add_child(spaeter)

	var ueberspringen: Button = Button.new()
	ueberspringen.text = "Überspringen"
	ueberspringen.tooltip_text = "Für diese Version nicht mehr erinnern"
	ueberspringen.pressed.connect(func() -> void:
		UpdateManager.ueberspringe_version(version)
		aussen.queue_free()
	)
	zeile.add_child(ueberspringen)
	return aussen
