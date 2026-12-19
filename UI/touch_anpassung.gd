class_name TouchAnpassung
extends RefCounted
## Macht die Oberfläche auf Handys und Tablets bedienbar (wird vom ThemeManager beim Start eingerichtet):
##   - Alles wird passend zur Pixeldichte des Bildschirms vergrößert. Das Projekt ist für
##     1920 × 1080 gebaut und wäre auf einem Handy sonst winzig.
##   - Knöpfe bekommen eine Mindesthöhe, die man mit dem Finger trifft.
##   - Listen lassen sich mit dem Finger scrollen, auch wenn man auf einem Knopf anfängt.
## Am PC ändert sich nichts. Zum Ausprobieren am PC:  godot -- --touch --touch-dpi=400

## Android rechnet in "dp": 160 dpi = Faktor 1
const BASIS_DPI: float = 160.0
## Etwas kleiner als echte Android-Apps, sonst passt der Gartenplaner nicht auf ein Handy
const GROESSEN_FAKTOR: float = 0.8
## So viele (skalierte) Pixel hoch muss die Oberfläche mindestens bleiben
const MIN_HOEHE: float = 560.0
const MIN_KNOPF_HOEHE: float = 40.0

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
	Loggie.info("Touch-Oberfläche aktiv, Vergrößerung ", snappedf(skalierung(), 0.01))


## Faktor, um den alles vergrößert wird (mindestens 1).
static func skalierung() -> float:
	var fenster: Vector2 = Vector2(DisplayServer.window_get_size())
	var nach_dpi: float = _dpi() / BASIS_DPI * GROESSEN_FAKTOR
	return clampf(minf(nach_dpi, fenster.y / MIN_HOEHE), 1.0, 4.0)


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
	if node is BaseButton or node is SpinBox or node is LineEdit or node is PanelContainer:
		# Erst nach dem Aufbau anpassen, damit eigene Größen schon gesetzt sind
		var ctrl: Control = node as Control
		(func() -> void: _passe_an(ctrl)).call_deferred()


static func _passe_an(ctrl: Control) -> void:
	if not is_instance_valid(ctrl) or not ctrl.is_inside_tree():
		return
	var in_liste: bool = _liegt_in_scroll(ctrl)
	if ctrl is PanelContainer:
		# Karten in Listen (z. B. Pflanzen im Datenbank-Fenster) dürfen das Scrollen nicht blockieren
		if in_liste and ctrl.mouse_filter == Control.MOUSE_FILTER_STOP:
			ctrl.mouse_filter = Control.MOUSE_FILTER_PASS
		return
	ctrl.custom_minimum_size.y = maxf(ctrl.custom_minimum_size.y, MIN_KNOPF_HOEHE)
	# Knöpfe in Listen geben das Ziehen an die Liste weiter; sobald sie scrollt, wird der Knopf nicht ausgelöst
	if in_liste and ctrl is BaseButton:
		ctrl.mouse_filter = Control.MOUSE_FILTER_PASS


static func _liegt_in_scroll(node: Node) -> bool:
	var p: Node = node.get_parent()
	while p != null:
		if p is ScrollContainer:
			return true
		if p is Window:
			return false
		p = p.get_parent()
	return false
