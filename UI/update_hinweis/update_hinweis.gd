class_name UpdateHinweis
extends MarginContainer
## Balken "Neue Version verfügbar" mit Herunterladen / Später / Überspringen.
## Aussehen und Texte: update_hinweis.tscn (im Editor anpassbar). Die Szene zeigt sich selbst nur,
## wenn der UpdateManager ein Update gefunden hat, und blendet sich danach wieder aus.
## Benutzt im Hauptmenü und im Gartenplaner (dort ist er bei der eigenen App der einzige Hinweis).

@onready var _rahmen: PanelContainer = $Rahmen
@onready var _text: Label = %Text
@onready var _anleitung: Label = %Anleitung
@onready var _herunterladen: Button = %Herunterladen
@onready var _spaeter: Button = %Spaeter
@onready var _ueberspringen: Button = %Ueberspringen


func _ready() -> void:
	visible = false
	_herunterladen.pressed.connect(UpdateManager.oeffne_download)
	_spaeter.pressed.connect(_on_spaeter)
	_ueberspringen.pressed.connect(_on_ueberspringen)
	UpdateManager.status_geaendert.connect(_aktualisiere)
	ThemeManager.theme_changed.connect(_on_theme_gewechselt)
	_faerbe()
	_aktualisiere()


func _aktualisiere() -> void:
	visible = UpdateManager.soll_hinweis_zeigen()
	if not visible:
		return
	# atr: im Gartenplaner (noch nicht übersetzt, auto_translate aus) bleibt der Text deutsch
	_text.text = atr("Neue Version {version} ist verfügbar  (installiert: {installiert})").format({
		"version": String(UpdateManager.neueste.get("version", "")),
		"installiert": UpdateManager.installierte_version(),
	})
	var anleitung: String = UpdateManager.anleitung()
	_anleitung.text = atr(anleitung)
	_anleitung.visible = not anleitung.is_empty()


## Farben aus dem aktuellen Theme; Rand, Ecken und Abstände stehen in der Szene.
func _faerbe() -> void:
	var stil: StyleBoxFlat = (_rahmen.get_theme_stylebox("panel") as StyleBoxFlat).duplicate() as StyleBoxFlat
	stil.bg_color = ThemeManager.color_surface
	stil.border_color = ThemeManager.color_accent
	_rahmen.add_theme_stylebox_override("panel", stil)
	_text.add_theme_color_override("font_color", ThemeManager.color_text_primary)
	_anleitung.add_theme_color_override("font_color", ThemeManager.color_text_secondary)


func _on_theme_gewechselt(_index: int) -> void:
	_faerbe()


func _on_spaeter() -> void:
	UpdateManager.spaeter_erinnern()


func _on_ueberspringen() -> void:
	UpdateManager.ueberspringe_version(String(UpdateManager.neueste.get("version", "")))
