class_name TouchTippFilter
extends Node
## Eingabefelder (LineEdit, TextEdit, SpinBox) und Reiterleisten (TabBar) reagieren auf Handy/Tablet erst
## auf echtes Antippen, nicht schon, wenn beim Wischen der Finger darauf landet.
##
## Godot gibt Eingabefeldern schon beim Aufsetzen des Fingers den Fokus (die Tastatur springt auf) und
## Reiter wechseln beim Aufsetzen. Darum:
##   - Solange ein Feld nicht bearbeitet wird, lässt es Berührungen durch (MOUSE_FILTER_IGNORE): Die Liste
##     darunter scrollt normal, auch wenn man auf dem Feld anfängt zu wischen.
##   - Dieser Knoten erkennt ein Antippen (Finger kaum bewegt) und aktiviert erst dann das Feld, schaltet
##     den Reiter um oder ändert bei Zahlenfeldern den Wert über die Pfeile.
##   - Während man in einem Feld schreibt, nimmt es Berührungen wieder selbst an (Cursor setzen, markieren).
## Wird von TouchAnpassung.einrichten() angelegt; am PC gibt es ihn nicht.

## So weit (in dp) darf sich der Finger bewegen, damit es noch als Tippen zählt
const TIPP_TOLERANZ_DP: float = 10.0

## Alle betreuten Steuerelemente (schwache Referenzen, damit gelöschte nicht festgehalten werden)
static var _ziele: Array[WeakRef] = []

var _finger_unten: bool = false
var _start: Vector2 = Vector2.ZERO
var _gewischt: bool = false


## Nimmt ein Steuerelement in die Betreuung auf (ruft TouchAnpassung für neue Knoten auf).
static func betreue(ctrl: Control) -> void:
	if ctrl.has_meta(&"_tipp_filter"):
		return
	# Das eingebaute Textfeld einer SpinBox wird über die SpinBox betreut
	if ctrl is LineEdit and ctrl.get_parent() is SpinBox:
		return
	# Felder in eigenen Fenstern (z. B. Dateiauswahl) bekommen ihre Eingaben nicht über die Wurzel
	if ctrl.get_viewport() != ctrl.get_tree().root:
		return
	ctrl.set_meta(&"_tipp_filter", true)
	_ziele.append(weakref(ctrl))
	var feld: Control = _bearbeitungsfeld(ctrl)
	if feld == null:
		# Reiterleiste: nimmt Berührungen nie selbst an, umgeschaltet wird nur beim Antippen
		ctrl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		return
	_lass_durch(ctrl, feld, true)
	# Beim Bearbeiten wieder normal bedienbar, danach wieder durchlässig
	feld.focus_entered.connect(func() -> void: _lass_durch(ctrl, feld, false))
	feld.focus_exited.connect(func() -> void: _lass_durch(ctrl, feld, true))


## Das Feld, das den Fokus bekommt (bei SpinBox das eingebaute LineEdit), null bei Reiterleisten.
static func _bearbeitungsfeld(ctrl: Control) -> Control:
	if ctrl is SpinBox:
		return (ctrl as SpinBox).get_line_edit()
	if ctrl is LineEdit or ctrl is TextEdit:
		return ctrl
	return null


static func _lass_durch(ctrl: Control, feld: Control, durchlassen: bool) -> void:
	if not is_instance_valid(ctrl) or not is_instance_valid(feld):
		return
	var filter: Control.MouseFilter = Control.MOUSE_FILTER_IGNORE if durchlassen else Control.MOUSE_FILTER_STOP
	ctrl.mouse_filter = filter
	feld.mouse_filter = filter


func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		var st: InputEventScreenTouch = event as InputEventScreenTouch
		if st.index != 0:
			_gewischt = true
		elif st.pressed:
			_finger_unten = true
			_gewischt = false
			_start = st.position
		elif _finger_unten:
			_finger_unten = false
			if not _gewischt:
				# Erst nach der GUI auswerten, damit Knöpfe, Menüs usw. Vorrang haben
				_tippe.call_deferred(st.position)
	elif event is InputEventScreenDrag:
		var sd: InputEventScreenDrag = event as InputEventScreenDrag
		if sd.index != 0 or sd.position.distance_to(_start) > TIPP_TOLERANZ_DP * TouchAnpassung.px_pro_dp():
			_gewischt = true
	elif event.device != InputEvent.DEVICE_ID_EMULATION:
		# Echte Maus (Test am PC mit --touch ohne Touch-Emulation): genauso behandeln
		if event is InputEventMouseButton and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
			var mb: InputEventMouseButton = event as InputEventMouseButton
			if mb.pressed:
				_finger_unten = true
				_gewischt = false
				_start = mb.position
			elif _finger_unten:
				_finger_unten = false
				if not _gewischt:
					_tippe.call_deferred(mb.position)
		elif event is InputEventMouseMotion and _finger_unten:
			if (event as InputEventMouseMotion).position.distance_to(_start) > TIPP_TOLERANZ_DP * TouchAnpassung.px_pro_dp():
				_gewischt = true


## Ein Antippen an pos (Fensterkoordinaten der Wurzel): passendes Steuerelement darunter auslösen.
func _tippe(pos: Vector2) -> void:
	var ziel: Control = _ziel_unter(pos)
	if ziel == null:
		return
	var lokal: Vector2 = ziel.get_global_transform_with_canvas().affine_inverse() * pos
	if ziel is TabBar:
		var leiste: TabBar = ziel as TabBar
		var reiter: int = leiste.get_tab_idx_at_point(lokal)
		if reiter >= 0 and not leiste.is_tab_disabled(reiter) and reiter != leiste.current_tab:
			leiste.current_tab = reiter
		return
	if ziel is SpinBox:
		var zahl: SpinBox = ziel as SpinBox
		if zahl.editable and lokal.x > zahl.size.x - _pfeil_breite(zahl):
			zahl.value += zahl.step if lokal.y < zahl.size.y * 0.5 else -zahl.step
			return
	var feld: Control = _bearbeitungsfeld(ziel)
	if feld != null and not feld.has_focus():
		feld.grab_focus()
		if feld is LineEdit:
			(feld as LineEdit).edit()


## Das oberste betreute, sichtbare Steuerelement unter pos – nur, wenn nichts anderes darüber liegt.
func _ziel_unter(pos: Vector2) -> Control:
	var oben: Control = get_viewport().gui_get_hovered_control()
	var treffer: Control = null
	var lebend: Array[WeakRef] = []
	for ref: WeakRef in _ziele:
		var ctrl: Control = ref.get_ref() as Control
		if ctrl == null:
			continue
		lebend.append(ref)
		if not ctrl.is_visible_in_tree() or ctrl.mouse_filter != Control.MOUSE_FILTER_IGNORE:
			continue
		var lokal: Vector2 = ctrl.get_global_transform_with_canvas().affine_inverse() * pos
		if not Rect2(Vector2.ZERO, ctrl.size).has_point(lokal):
			continue
		# Liegt z. B. ein Dialog darüber, ist das Element unter dem Finger kein Vorfahre des Feldes
		if oben != null and oben != ctrl and not oben.is_ancestor_of(ctrl):
			continue
		if treffer == null or treffer.is_ancestor_of(ctrl):
			treffer = ctrl
	_ziele = lebend
	return treffer


## Breite der Pfeiltasten rechts in einem Zahlenfeld.
static func _pfeil_breite(zahl: SpinBox) -> float:
	var breite: float = float(zahl.get_theme_constant("buttons_width"))
	if breite <= 0.0:
		var pfeil: Texture2D = zahl.get_theme_icon("updown")
		breite = float(pfeil.get_width()) if pfeil != null else 16.0
	return maxf(breite, 16.0) + 4.0
