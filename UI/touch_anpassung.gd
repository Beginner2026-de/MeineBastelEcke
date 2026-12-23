class_name TouchAnpassung
extends RefCounted
## Macht die Oberfläche auf Handys und Tablets bedienbar (wird vom ThemeManager beim Start eingerichtet):
##   - Alles wird passend zur Pixeldichte des Bildschirms vergrößert. Das Projekt ist für
##     1920 × 1080 gebaut und wäre auf einem Handy sonst winzig.
##   - Knöpfe bekommen eine Mindesthöhe, die man mit dem Finger trifft.
##   - Listen lassen sich mit dem Finger scrollen, auch wenn man auf einem Knopf anfängt.
##   - Langes Antippen zeigt den Tooltip (TouchLangDruck).
##   - Eingabefelder und Reiter reagieren erst auf Antippen, nicht beim Wischen (TouchTippFilter).
## Am PC ändert sich nichts. Zum Ausprobieren am PC:  godot -- --touch --touch-dpi=400

## Android rechnet in "dp": 160 dpi = Faktor 1
const BASIS_DPI: float = 160.0
## Etwas kleiner als echte Android-Apps, sonst passt der Gartenplaner nicht auf ein Handy
const GROESSEN_FAKTOR: float = 0.8
## So viele (skalierte) Pixel hoch muss die Oberfläche mindestens bleiben
const MIN_HOEHE: float = 560.0
## Mindestgröße eines Tippziels in dp (Material Design 3 / Android-Barrierefreiheit)
const MIN_TIPP_DP: float = 48.0
## So weit (in dp) darf sich der Finger bewegen, damit es noch als Tippen zählt
const TIPP_TOLERANZ_DP: float = 10.0
## Kleinste lesbare Schrift in sp
const MIN_SCHRIFT_SP: float = 12.0

## Knöpfe mit dieser Meta-Angabe bekommen nur die Mindesthöhe, nicht die Mindestbreite
## (z. B. 12 Monatsknöpfe nebeneinander, die sonst nicht ins Fenster passen).
const META_FREIE_BREITE: StringName = &"touch_freie_breite"

static var aktiv: bool = false


static func ist_touch_geraet() -> bool:
	return OS.has_feature("mobile") or OS.get_cmdline_user_args().has("--touch")


static func einrichten(baum: SceneTree) -> void:
	aktiv = ist_touch_geraet()
	if not aktiv:
		return
	var root: Window = baum.root
	root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
	_passe_skalierung_an(root)
	root.size_changed.connect(_passe_skalierung_an.bind(root))
	baum.node_added.connect(_on_node_added)
	# Langes Antippen zeigt Tooltips (es gibt kein Hover ohne Maus)
	baum.root.add_child.call_deferred(TouchLangDruck.new())
	# Eingabefelder und Reiter reagieren nur auf Antippen, nicht auf Wischen
	baum.root.add_child.call_deferred(TouchTippFilter.new())
	Loggie.info("Touch-Oberfläche aktiv, Vergrößerung ", snappedf(skalierung(), 0.01))


## Faktor, um den alles vergrößert wird (mindestens 1).
static func skalierung() -> float:
	var fenster: Vector2 = _fenster_groesse()
	var nach_dpi: float = _dpi() / BASIS_DPI * GROESSEN_FAKTOR
	return clampf(minf(nach_dpi, fenster.y / MIN_HOEHE), 1.0, 4.0)


## Wie viele (skalierte) Pixel ein dp auf diesem Gerät sind. Auf einem Handy quer begrenzt
## MIN_HOEHE die Skalierung, dann ist 1 px kleiner als 1 dp und alle Mindestmaße müssen mitwachsen.
static func px_pro_dp() -> float:
	if not aktiv:
		return 1.0
	return maxf(_dpi() / BASIS_DPI / skalierung(), 1.0)


## Mindesthöhe (und -breite) eines Knopfs in skalierten Pixeln, entspricht MIN_TIPP_DP.
static func min_tipp() -> float:
	return ceilf(MIN_TIPP_DP * px_pro_dp())


## Schriftgröße in skalierten Pixeln, die mindestens MIN_SCHRIFT_SP entspricht.
static func min_schrift() -> int:
	return ceili(MIN_SCHRIFT_SP * px_pro_dp())


## Fenstergröße; zum Testen am PC mit --touch-fenster=2400x1080 vorgebbar.
static func _fenster_groesse() -> Vector2:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--touch-fenster="):
			var teile: PackedStringArray = arg.get_slice("=", 1).split("x")
			if teile.size() == 2:
				return Vector2(teile[0].to_float(), teile[1].to_float())
	return Vector2(DisplayServer.window_get_size())


static func _dpi() -> float:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--touch-dpi="):
			return arg.get_slice("=", 1).to_float()
	return float(DisplayServer.screen_get_dpi())


static func _passe_skalierung_an(root: Window) -> void:
	var fenster: Vector2 = Vector2(DisplayServer.window_get_size())
	if fenster.x < 1.0 or fenster.y < 1.0:
		return
	var ziel: Vector2i = Vector2i((fenster / skalierung()).round())
	if root.content_scale_size != ziel:
		root.content_scale_size = ziel


static func _on_node_added(node: Node) -> void:
	if node is PopupMenu:
		var menue: PopupMenu = node as PopupMenu
		(func() -> void: _passe_menue_an(menue)).call_deferred()
		return
	if node is LineEdit or node is TextEdit or node is SpinBox or node is TabBar:
		_betreue_feld.call_deferred(node as Control)
	if node is BaseButton or node is SpinBox or node is LineEdit or node is PanelContainer:
		# Erst nach dem Aufbau anpassen, damit eigene Größen schon gesetzt sind
		var ctrl: Control = node as Control
		(func() -> void: _passe_an(ctrl)).call_deferred()


static func _betreue_feld(feld: Control) -> void:
	if is_instance_valid(feld) and feld.is_inside_tree():
		TouchTippFilter.betreue(feld)


static func _passe_an(ctrl: Control) -> void:
	if not is_instance_valid(ctrl) or not ctrl.is_inside_tree():
		return
	var in_liste: bool = _liegt_in_scroll(ctrl)
	if ctrl is PanelContainer:
		# Karten in Listen (z. B. Pflanzen im Datenbank-Fenster) dürfen das Scrollen nicht blockieren
		if in_liste and ctrl.mouse_filter == Control.MOUSE_FILTER_STOP:
			ctrl.mouse_filter = Control.MOUSE_FILTER_PASS
		return
	var min_groesse: float = min_tipp()
	ctrl.custom_minimum_size.y = maxf(ctrl.custom_minimum_size.y, min_groesse)
	# Symbol-Knöpfe (←, ?, Rückgängig) auch in der Breite fingerfreundlich
	if ctrl is BaseButton and not ctrl.has_meta(META_FREIE_BREITE):
		ctrl.custom_minimum_size.x = maxf(ctrl.custom_minimum_size.x, min_groesse)
	if ctrl is OptionButton or ctrl is MenuButton:
		_nur_bei_tippen_oeffnen(ctrl as BaseButton)
	# Knöpfe in Listen geben das Ziehen an die Liste weiter; sobald sie scrollt, wird der Knopf nicht ausgelöst
	if in_liste and ctrl is BaseButton:
		ctrl.mouse_filter = Control.MOUSE_FILTER_PASS


## Auswahlfelder und Menüknöpfe öffnen in Godot schon beim Aufsetzen des Fingers – beim Wischen
## durch eine Liste ging dann ständig eine Auswahl auf. Hier öffnen sie erst beim Loslassen und nur,
## wenn sich der Finger dazwischen kaum bewegt hat (also getippt und nicht gewischt wurde).
static func _nur_bei_tippen_oeffnen(knopf: BaseButton) -> void:
	knopf.action_mode = BaseButton.ACTION_MODE_BUTTON_RELEASE
	knopf.gui_input.connect(func(ereignis: InputEvent) -> void: _pruefe_wischen(knopf, ereignis))


static func _pruefe_wischen(knopf: BaseButton, ereignis: InputEvent) -> void:
	if knopf.disabled:
		return
	var taste: InputEventMouseButton = ereignis as InputEventMouseButton
	if taste != null and taste.button_index == MOUSE_BUTTON_LEFT and taste.pressed:
		knopf.set_meta(&"_tipp_start", taste.global_position)
		return
	var bewegung: InputEventMouseMotion = ereignis as InputEventMouseMotion
	if bewegung == null or not knopf.has_meta(&"_tipp_start"):
		return
	if (bewegung.button_mask & MOUSE_BUTTON_MASK_LEFT) == 0:
		knopf.remove_meta(&"_tipp_start")
		return
	var start: Vector2 = knopf.get_meta(&"_tipp_start")
	if bewegung.global_position.distance_to(start) > TIPP_TOLERANZ_DP * px_pro_dp():
		# Gewischt: Druck abbrechen (Ab- und wieder Einschalten setzt den Knopf zurück),
		# damit er beim Loslassen nicht aufgeht. Die Bewegung geht weiter an die Liste.
		knopf.remove_meta(&"_tipp_start")
		knopf.disabled = true
		knopf.disabled = false


## Menüeinträge (auch die Listen von Auswahlfeldern) groß genug zum Tippen.
static func _passe_menue_an(menue: PopupMenu) -> void:
	if not is_instance_valid(menue):
		return
	var schrift: int = maxi(menue.get_theme_font_size("font_size"), min_schrift() + 2)
	menue.add_theme_font_size_override("font_size", schrift)
	var abstand: int = maxi(menue.get_theme_constant("v_separation"), ceili(min_tipp() - float(schrift) * 1.4))
	menue.add_theme_constant_override("v_separation", abstand)


static func _liegt_in_scroll(node: Node) -> bool:
	var p: Node = node.get_parent()
	while p != null:
		if p is ScrollContainer:
			return true
		if p is Window:
			return false
		p = p.get_parent()
	return false
