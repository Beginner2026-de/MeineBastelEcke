class_name GartenNeuDialog
extends ColorRect
## Dialog "Neue Gartenfläche anlegen": Name, Breite und Länge.
## (Speichern & Laden laufen über die gemeinsamen Popups des SaveManagers.)

signal bestaetigt(plan_name: String, breite_cm: float, laenge_cm: float)

var vorschlag_breite: float = 800.0
var vorschlag_laenge: float = 600.0

var _name_feld: LineEdit
var _breite: SpinBox
var _laenge: SpinBox
var _fehler_lbl: Label


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	color = Color(0.02, 0.04, 0.03, 0.68)
	mouse_filter = Control.MOUSE_FILTER_STOP

	var mitte: CenterContainer = CenterContainer.new()
	mitte.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(mitte)

	var fenster: PanelContainer = PanelContainer.new()
	fenster.custom_minimum_size = GartenTheme.fenster_groesse(Vector2(520.0, 260.0), self)
	fenster.add_theme_stylebox_override("panel", GartenTheme.schatten_box(GartenTheme.panel_farbe(), GartenTheme.rand_farbe(), 14, 24, 22, 20))
	mitte.add_child(fenster)

	var spalte: VBoxContainer = VBoxContainer.new()
	spalte.add_theme_constant_override("separation", 14)
	fenster.add_child(spalte)

	spalte.add_child(GartenTheme.mache_label("Neue Gartenfläche anlegen", 20))

	spalte.add_child(GartenTheme.mache_sektion_titel("Name"))
	_name_feld = GartenTheme.mache_eingabe("Neuer Garten", "z. B. Vorgarten, Hinterhof...", 15)
	_name_feld.text_submitted.connect(_on_bestaetigen.unbind(1))
	spalte.add_child(_name_feld)

	var raster: GridContainer = GartenTheme.mache_raster(2)
	raster.add_child(GartenTheme.mache_sektion_titel("Breite (cm)"))
	raster.add_child(GartenTheme.mache_sektion_titel("Länge (cm)"))
	_breite = GartenTheme.mache_cm_spin(vorschlag_breite, 50.0, 10000.0, 10.0)
	_laenge = GartenTheme.mache_cm_spin(vorschlag_laenge, 50.0, 10000.0, 10.0)
	raster.add_child(_breite)
	raster.add_child(_laenge)
	spalte.add_child(raster)

	_fehler_lbl = GartenTheme.mache_label("", 13, false, GartenTheme.AKZENT_GEFAHR)
	_fehler_lbl.visible = false
	spalte.add_child(_fehler_lbl)

	var knoepfe: HBoxContainer = HBoxContainer.new()
	knoepfe.add_theme_constant_override("separation", 10)
	knoepfe.alignment = BoxContainer.ALIGNMENT_END
	var abbrechen: Button = GartenTheme.mache_button("Abbrechen", "neutral", 14)
	abbrechen.pressed.connect(queue_free)
	knoepfe.add_child(abbrechen)
	var anlegen: Button = GartenTheme.mache_button("Fläche anlegen", "primaer", 14)
	anlegen.pressed.connect(_on_bestaetigen)
	knoepfe.add_child(anlegen)
	spalte.add_child(knoepfe)

	_name_feld.grab_focus()
	_name_feld.select_all()


## Esc = Abbrechen, Enter = Fläche anlegen (auch wenn gerade eine Zahl eingegeben wird).
func _input(event: InputEvent) -> void:
	var taste: InputEventKey = event as InputEventKey
	if taste == null or not taste.pressed or taste.echo:
		return
	if taste.keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		queue_free()
	elif taste.keycode == KEY_ENTER or taste.keycode == KEY_KP_ENTER:
		get_viewport().set_input_as_handled()
		_on_bestaetigen()


func _on_bestaetigen() -> void:
	var plan_name: String = _name_feld.text.strip_edges()
	if plan_name.length() < 2:
		_fehler_lbl.text = "Bitte gib einen Namen mit mindestens 2 Zeichen ein."
		_fehler_lbl.visible = true
		return
	bestaetigt.emit(plan_name, _breite.value, _laenge.value)
	queue_free()
