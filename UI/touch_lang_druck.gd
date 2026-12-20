class_name TouchLangDruck
extends CanvasLayer
## Langes Antippen zeigt auf Handy/Tablet den Tooltip des Elements unter dem Finger (wie bei Android).
## Ohne Maus gibt es kein Hover – so bleiben Erklärungen, die am PC im Tooltip stehen, erreichbar.
## Nach dem Anzeigen löst das Loslassen den Knopf nicht mehr aus.
## Wird von TouchAnpassung.einrichten() angelegt; am PC gibt es ihn nicht.

const HALTE_ZEIT: float = 0.5
const ANZEIGE_NACH_LOSLASSEN: float = 2.5
const MAX_BREITE: float = 340.0
## Geräte-ID für die nachgemachten Mausereignisse, mit denen der gedrückte Knopf "losgelassen" wird
const EIGENES_GERAET: int = -77

var _finger_unten: bool = false
var _gedrueckt_zeit: float = 0.0
var _start: Vector2 = Vector2.ZERO
var _gezeigt: bool = false
var _rest_anzeige: float = 0.0
var _blase: PanelContainer
var _text: Label


func _ready() -> void:
	layer = 120
	_blase = PanelContainer.new()
	_blase.visible = false
	_blase.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_text = Label.new()
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_blase.add_child(_text)
	add_child(_blase)


func _input(event: InputEvent) -> void:
	if event.device == EIGENES_GERAET:
		return
	if event is InputEventScreenTouch:
		var st: InputEventScreenTouch = event as InputEventScreenTouch
		if st.index != 0:
			_brich_ab()
		elif st.pressed:
			_finger_unten = true
			_gedrueckt_zeit = 0.0
			_start = st.position
			_gezeigt = false
			_blase.visible = false
		else:
			_finger_unten = false
			if _gezeigt:
				_rest_anzeige = ANZEIGE_NACH_LOSLASSEN
				# Auch das Loslassen des Fingers selbst nicht weitergeben (Knöpfe werten es sonst aus)
				get_viewport().set_input_as_handled()
	elif event is InputEventScreenDrag:
		var sd: InputEventScreenDrag = event as InputEventScreenDrag
		if not _gezeigt and sd.index == 0 and sd.position.distance_to(_start) > 14.0:
			_brich_ab()
	elif _gezeigt and event is InputEventMouse and event.device == InputEvent.DEVICE_ID_EMULATION:
		# Der Finger lag auf einem Knopf: dessen Loslassen nicht auswerten, sondern den Druck abbrechen
		get_viewport().set_input_as_handled()
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if mb != null and not mb.pressed:
			_lasse_knopf_los()


func _process(delta: float) -> void:
	if _finger_unten and not _gezeigt:
		_gedrueckt_zeit += delta
		if _gedrueckt_zeit >= HALTE_ZEIT:
			_zeige_tooltip_bei(_start)
	elif _gezeigt and not _finger_unten:
		_rest_anzeige -= delta
		if _rest_anzeige <= 0.0:
			_gezeigt = false
			_blase.visible = false


func _brich_ab() -> void:
	_finger_unten = false
	_gedrueckt_zeit = 0.0


func _zeige_tooltip_bei(pos: Vector2) -> void:
	var text: String = finde_tooltip(get_tree().root, pos)
	if text.is_empty():
		_brich_ab()
		return
	_gezeigt = true
	var schrift: int = TouchAnpassung.min_schrift() + 2
	_text.add_theme_font_size_override("font_size", schrift)
	_text.add_theme_color_override("font_color", ThemeManager.color_text_primary)
	var box: StyleBoxFlat = StyleBoxFlat.new()
	box.bg_color = ThemeManager.color_bg_panel
	box.border_color = ThemeManager.color_accent
	box.set_border_width_all(1)
	box.set_corner_radius_all(10)
	box.set_content_margin_all(12.0)
	box.shadow_color = Color(0.0, 0.0, 0.0, 0.35)
	box.shadow_size = 8
	_blase.add_theme_stylebox_override("panel", box)
	_text.text = text
	# Breite: so schmal wie der Text, höchstens MAX_BREITE
	var schrift_obj: Font = _text.get_theme_font("font")
	var breite: float = minf(schrift_obj.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, schrift).x + 26.0, MAX_BREITE)
	_text.custom_minimum_size = Vector2(breite - 24.0, 0.0)
	_blase.reset_size()
	_blase.visible = true
	_platziere.call_deferred(pos)


## Über dem Finger (der verdeckt sonst den Text), innerhalb des Bildschirms.
func _platziere(pos: Vector2) -> void:
	var bereich: Vector2 = get_viewport().get_visible_rect().size
	var groesse: Vector2 = _blase.get_combined_minimum_size()
	_blase.size = groesse
	var ziel: Vector2 = pos + Vector2(-groesse.x * 0.5, -groesse.y - 56.0)
	if ziel.y < 8.0:
		ziel.y = pos.y + 56.0
	_blase.position = ziel.clamp(Vector2(8.0, 8.0), (bereich - groesse - Vector2(8.0, 8.0)).max(Vector2(8.0, 8.0)))


## Der Knopf unter dem Finger wartet noch auf das Loslassen. Ein Loslassen außerhalb bricht den Druck ab.
func _lasse_knopf_los() -> void:
	var weit_weg: Vector2 = Vector2(-10000.0, -10000.0)
	var weg: InputEventMouseMotion = InputEventMouseMotion.new()
	weg.device = EIGENES_GERAET
	weg.position = weit_weg
	weg.global_position = weit_weg
	weg.button_mask = MOUSE_BUTTON_MASK_LEFT
	Input.parse_input_event(weg)
	var los: InputEventMouseButton = InputEventMouseButton.new()
	los.device = EIGENES_GERAET
	los.button_index = MOUSE_BUTTON_LEFT
	los.pressed = false
	los.position = weit_weg
	los.global_position = weit_weg
	Input.parse_input_event(los)


# --- Element unter dem Finger finden (auch in eingebetteten Popups) ---

## Tooltip des obersten Elements an pos (Koordinaten des Hauptfensters), sonst "".
static func finde_tooltip(root: Window, pos: Vector2) -> String:
	# Offene Popups liegen über allem – zuerst dort suchen, das zuletzt geöffnete zuerst
	var fenster: Array[Window] = []
	for kind: Node in root.get_children():
		_sammle_fenster(kind, fenster)
	for i: int in range(fenster.size() - 1, -1, -1):
		var w: Window = fenster[i]
		var lokal: Vector2 = pos - Vector2(w.position)
		if Rect2(Vector2.ZERO, Vector2(w.size)).has_point(lokal):
			return _tooltip_in(w, lokal)
	return _tooltip_in(root, pos)


static func _sammle_fenster(node: Node, liste: Array[Window]) -> void:
	if node is Window:
		var w: Window = node as Window
		if w.visible and w.is_embedded():
			liste.append(w)
	for kind: Node in node.get_children():
		_sammle_fenster(kind, liste)


static func _tooltip_in(wurzel: Node, pos: Vector2) -> String:
	var treffer: Array[Control] = [null]
	for kind: Node in wurzel.get_children():
		_suche_oberstes(kind, pos, treffer)
	var ctrl: Control = treffer[0]
	# Vom getroffenen Element nach oben, bis eines einen Tooltip hat
	while ctrl != null:
		var lokal: Vector2 = ctrl.get_global_transform().affine_inverse() * pos
		var text: String = ctrl.get_tooltip(lokal)
		if not text.strip_edges().is_empty():
			return text
		if ctrl.mouse_filter == Control.MOUSE_FILTER_STOP and not (ctrl is Label):
			return ""
		ctrl = ctrl.get_parent() as Control
	return ""


## Merkt sich das zuletzt gezeichnete (= oberste) Element an pos, das Eingaben annimmt.
static func _suche_oberstes(node: Node, pos: Vector2, treffer: Array[Control]) -> void:
	if node is Window or node is CanvasLayer:
		return
	var ctrl: Control = node as Control
	if ctrl != null:
		if not ctrl.visible:
			return
		var drin: bool = ctrl.get_global_rect().has_point(pos)
		if ctrl.clip_contents and not drin:
			return
		if drin and ctrl.mouse_filter != Control.MOUSE_FILTER_IGNORE:
			treffer[0] = ctrl
	for kind: Node in node.get_children():
		_suche_oberstes(kind, pos, treffer)
