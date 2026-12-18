class_name GartenCanvas
extends Control

signal objekt_ausgewaehlt(objekt_id: String)
signal objekt_geaendert(objekt_id: String, live_nur: bool)
signal objekt_erstellt(objekt: Dictionary)
signal beet_geoeffnet(beet_id: String)
signal beet_geschlossen()
signal pflanze_platziert(beet_id: String, pflanze_id: String, lokal_pos: Vector2)
signal pflanze_ausgewaehlt(beet_id: String, instanz_id: String)
signal pflanze_verschoben(beet_id: String, instanz_id: String, lokal_pos: Vector2, live_nur: bool)
signal cursor_cm_geaendert(pos_cm: Vector2)
signal zoom_geaendert(zoom_wert: float)
signal loeschen_angefordert()

# Datenreferenzen (werden vom Hauptcontroller gesetzt)
var plan: GartenPlan = null
var datenbank: PflanzenDatenbank = null

# Editor-Zustand
var werkzeug: String = GartenObjektFactory.WERKZEUG_AUSWAHL
var aktive_pflanze_id: String = ""
var ausgewaehltes_objekt_id: String = ""
var aktives_beet_id: String = ""
var ausgewaehlte_pflanze_instanz_id: String = ""
var raster_snap_cm: float = 10.0
var zeige_raster: bool = true
var zeige_abstaende: bool = true
var zeige_labels: bool = true
var zeige_masse: bool = true

# Kamera (1 World-Einheit = 1 cm)
var _cam_center: Vector2 = Vector2(400.0, 300.0)
var _cam_zoom: float = 1.15
var _target_center: Vector2 = Vector2(400.0, 300.0)
var _target_zoom: float = 1.15
var _kamera_animiert: bool = false
const MIN_ZOOM: float = 0.25
const MAX_ZOOM: float = 8.0

# Interaktion
var _drag_modus: String = "" # "", "pan", "move_obj", "resize_obj", "draw_obj", "move_plant"
var _drag_start_screen: Vector2 = Vector2.ZERO
var _drag_start_world: Vector2 = Vector2.ZERO
var _drag_obj_start_pos: Vector2 = Vector2.ZERO
var _drag_obj_start_size: Vector2 = Vector2.ZERO
var _drag_cam_start: Vector2 = Vector2.ZERO
var _drag_handle: String = ""
var _drag_hat_bewegt: bool = false
var _hover_world: Vector2 = Vector2.ZERO
var _hover_in_canvas: bool = false
var _hover_objekt_id: String = ""
var _hover_handle: String = ""
var _hover_pflanze_instanz_id: String = ""
var _space_gedrueckt: bool = false
var _draw_aktuell_rect: Rect2 = Rect2()
var _runde_textur_cache: Dictionary = {}


func _ready() -> void:
	clip_contents = true
	focus_mode = Control.FOCUS_ALL
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	mouse_exited.connect(_on_mouse_exited)
	resized.connect(_on_resized)
	set_process(true)


func _on_resized() -> void:
	queue_redraw()


func _on_mouse_exited() -> void:
	_hover_in_canvas = false
	queue_redraw()


func _process(delta: float) -> void:
	if _kamera_animiert:
		var t: float = clampf(delta * 10.0, 0.0, 1.0)
		_cam_center = _cam_center.lerp(_target_center, t)
		_cam_zoom = lerpf(_cam_zoom, _target_zoom, t)
		if _cam_center.distance_to(_target_center) < 0.35 and absf(_cam_zoom - _target_zoom) < 0.004:
			_cam_center = _target_center
			_cam_zoom = _target_zoom
			_kamera_animiert = false
		zoom_geaendert.emit(_cam_zoom)
		queue_redraw()


# --- Öffentliche Kamera- & Ansichts-Methoden ---

func ansicht_einpassen(animiert: bool = true) -> void:
	if plan == null:
		return
	var rand_px: float = 90.0
	var verfuegbar_x: float = maxf(size.x - rand_px * 2.0, 120.0)
	var verfuegbar_y: float = maxf(size.y - rand_px * 2.0, 120.0)
	var z_x: float = verfuegbar_x / maxf(plan.breite_cm, 50.0)
	var z_y: float = verfuegbar_y / maxf(plan.laenge_cm, 50.0)
	var ziel_zoom: float = clampf(minf(z_x, z_y), MIN_ZOOM, 3.0)
	var ziel_center: Vector2 = Vector2(plan.breite_cm * 0.5, plan.laenge_cm * 0.5)
	_setze_kamera(ziel_center, ziel_zoom, animiert)


func zoome_auf_beet(beet_id: String, animiert: bool = true) -> void:
	var beet: Dictionary = finde_objekt(beet_id)
	if beet.is_empty():
		return
	aktives_beet_id = beet_id
	ausgewaehltes_objekt_id = beet_id
	ausgewaehlte_pflanze_instanz_id = ""
	var pos: Vector2 = beet.get("pos", Vector2.ZERO) as Vector2
	var gr: Vector2 = beet.get("groesse", Vector2(200.0, 100.0)) as Vector2
	var rand_px: float = 110.0
	var verfuegbar_x: float = maxf(size.x - rand_px * 2.0, 160.0)
	var verfuegbar_y: float = maxf(size.y - rand_px * 2.0, 160.0)
	var z_x: float = verfuegbar_x / maxf(gr.x, 40.0)
	var z_y: float = verfuegbar_y / maxf(gr.y, 40.0)
	var ziel_zoom: float = clampf(minf(z_x, z_y), 0.8, 5.2)
	var ziel_center: Vector2 = pos + gr * 0.5
	_setze_kamera(ziel_center, ziel_zoom, animiert)
	beet_geoeffnet.emit(beet_id)


func verlasse_beet_modus(animiert: bool = true) -> void:
	if aktives_beet_id.is_empty():
		return
	aktives_beet_id = ""
	ausgewaehlte_pflanze_instanz_id = ""
	werkzeug = GartenObjektFactory.WERKZEUG_AUSWAHL
	ansicht_einpassen(animiert)
	beet_geschlossen.emit()


func zoom_faktor(faktor: float) -> void:
	var neuer_zoom: float = clampf(_target_zoom * faktor, MIN_ZOOM, MAX_ZOOM)
	_setze_kamera(_target_center, neuer_zoom, true)


func setze_zoom_wert(wert: float) -> void:
	_setze_kamera(_target_center, clampf(wert, MIN_ZOOM, MAX_ZOOM), true)


func runde_textur_cache_leeren() -> void:
	_runde_textur_cache.clear()
	queue_redraw()


func _setze_kamera(center: Vector2, zoom_wert: float, animiert: bool) -> void:
	_target_center = center
	_target_zoom = zoom_wert
	if animiert:
		_kamera_animiert = true
	else:
		_cam_center = center
		_cam_zoom = zoom_wert
		_kamera_animiert = false
		zoom_geaendert.emit(_cam_zoom)
	queue_redraw()


# --- Koordinaten-Umrechnung ---

func world_to_screen(w: Vector2) -> Vector2:
	return (w - _cam_center) * _cam_zoom + size * 0.5


func screen_to_world(s: Vector2) -> Vector2:
	return (s - size * 0.5) / _cam_zoom + _cam_center


func _snap(v: float) -> float:
	if raster_snap_cm <= 0.0:
		return roundf(v * 2.0) * 0.5
	return roundf(v / raster_snap_cm) * raster_snap_cm


func _snap_vec(v: Vector2) -> Vector2:
	return Vector2(_snap(v.x), _snap(v.y))


func finde_objekt(obj_id: String) -> Dictionary:
	if plan == null or obj_id.is_empty():
		return {}
	for obj: Dictionary in plan.objekte:
		if String(obj.get("id", "")) == obj_id:
			return obj
	return {}


func finde_objekt_index(obj_id: String) -> int:
	if plan == null or obj_id.is_empty():
		return -1
	for i: int in range(plan.objekte.size()):
		if String(plan.objekte[i].get("id", "")) == obj_id:
			return i
	return -1


# --- Eingabe ---

func _gui_input(event: InputEvent) -> void:
	if plan == null:
		return

	if event is InputEventKey:
		var ke: InputEventKey = event as InputEventKey
		if ke.keycode == KEY_SPACE:
			_space_gedrueckt = ke.pressed
			_aktualisiere_cursor()
		elif ke.pressed and not ke.echo:
			if ke.keycode == KEY_ESCAPE:
				if not aktives_beet_id.is_empty():
					if not aktive_pflanze_id.is_empty():
						aktive_pflanze_id = ""
						werkzeug = GartenObjektFactory.WERKZEUG_AUSWAHL
						queue_redraw()
					else:
						verlasse_beet_modus(true)
				elif werkzeug != GartenObjektFactory.WERKZEUG_AUSWAHL:
					werkzeug = GartenObjektFactory.WERKZEUG_AUSWAHL
					queue_redraw()
			elif ke.keycode == KEY_DELETE or ke.keycode == KEY_BACKSPACE:
				loeschen_angefordert.emit()
		return

	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		var pos_screen: Vector2 = mb.position
		var pos_world: Vector2 = screen_to_world(pos_screen)

		# Zoom mit Mausrad (auf Mausposition zentriert)
		if mb.pressed and (mb.button_index == MOUSE_BUTTON_WHEEL_UP or mb.button_index == MOUSE_BUTTON_WHEEL_DOWN):
			var faktor: float = 1.16 if mb.button_index == MOUSE_BUTTON_WHEEL_UP else 1.0 / 1.16
			var neuer_zoom: float = clampf(_cam_zoom * faktor, MIN_ZOOM, MAX_ZOOM)
			var welt_vorher: Vector2 = screen_to_world(pos_screen)
			_cam_zoom = neuer_zoom
			_target_zoom = neuer_zoom
			var welt_nachher: Vector2 = screen_to_world(pos_screen)
			_cam_center += welt_vorher - welt_nachher
			_target_center = _cam_center
			_kamera_animiert = false
			zoom_geaendert.emit(_cam_zoom)
			queue_redraw()
			accept_event()
			return

		# Pan mit Mittelklick, Rechtsklick oder Space+Linksklick
		if mb.button_index == MOUSE_BUTTON_MIDDLE or mb.button_index == MOUSE_BUTTON_RIGHT or (mb.button_index == MOUSE_BUTTON_LEFT and _space_gedrueckt):
			if mb.pressed:
				_drag_modus = "pan"
				_drag_start_screen = pos_screen
				_drag_cam_start = _cam_center
				_kamera_animiert = false
				grab_focus()
				_aktualisiere_cursor()
			elif _drag_modus == "pan":
				_drag_modus = ""
				_aktualisiere_cursor()
			accept_event()
			return

		if mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				grab_focus()
				_handle_left_press(pos_screen, pos_world, mb.shift_pressed, mb.double_click)
			else:
				_handle_left_release(pos_world, mb.shift_pressed)
			accept_event()
			return

	elif event is InputEventMouseMotion:
		var mm: InputEventMouseMotion = event as InputEventMouseMotion
		_hover_in_canvas = true
		_hover_world = screen_to_world(mm.position)
		cursor_cm_geaendert.emit(_hover_world)
		_handle_mouse_motion(mm.position, _hover_world)
		queue_redraw()


func _handle_left_press(pos_screen: Vector2, pos_world: Vector2, shift_pressed: bool, _double_click: bool) -> void:
	_drag_start_screen = pos_screen
	_drag_start_world = pos_world
	_drag_hat_bewegt = false

	# --- BEET-BEARBEITUNGSMODUS ---
	if not aktives_beet_id.is_empty():
		var beet: Dictionary = finde_objekt(aktives_beet_id)
		if beet.is_empty():
			verlasse_beet_modus(true)
			return
		var beet_rect: Rect2 = _objekt_rect(beet)
		var innere_flaeche: Rect2 = _beet_boden_rect(beet)

		# Pflanze platzieren, falls im Pflanzen-Werkzeug
		if not aktive_pflanze_id.is_empty() and werkzeug == GartenObjektFactory.WERKZEUG_PFLANZEN:
			if innere_flaeche.has_point(pos_world):
				var lokal: Vector2 = pos_world - beet_rect.position
				lokal = Vector2(_snap(lokal.x), _snap(lokal.y))
				var rahmen: float = _beet_rahmen_cm(beet)
				lokal.x = clampf(lokal.x, rahmen + 4.0, beet_rect.size.x - rahmen - 4.0)
				lokal.y = clampf(lokal.y, rahmen + 4.0, beet_rect.size.y - rahmen - 4.0)
				pflanze_platziert.emit(aktives_beet_id, aktive_pflanze_id, lokal)
				return
			# Klick außerhalb verlässt Beet-Modus nur ohne aktives Pflanz-Werkzeug
			return

		# Prüfen, ob eine Pflanze im Beet angeklickt wurde
		var hit_inst_id: String = _hit_test_pflanze(beet, pos_world)
		if not hit_inst_id.is_empty():
			ausgewaehlte_pflanze_instanz_id = hit_inst_id
			pflanze_ausgewaehlt.emit(aktives_beet_id, hit_inst_id)
			_drag_modus = "move_plant"
			var p_dict: Dictionary = _finde_pflanze_im_beet(beet, hit_inst_id)
			_drag_obj_start_pos = p_dict.get("pos", Vector2.ZERO) as Vector2
			queue_redraw()
			return

		# Klick ins Beet leert Pflanzenauswahl
		if beet_rect.has_point(pos_world):
			ausgewaehlte_pflanze_instanz_id = ""
			pflanze_ausgewaehlt.emit(aktives_beet_id, "")
			queue_redraw()
			return

		# Klick außerhalb des Beets schließt Beet-Modus sanft
		if not shift_pressed:
			verlasse_beet_modus(true)
		return

	# --- GARTEN-ÜBERSICHT ---
	if werkzeug != GartenObjektFactory.WERKZEUG_AUSWAHL and werkzeug != GartenObjektFactory.WERKZEUG_PFLANZEN:
		# Neues Objekt zeichnen
		_drag_modus = "draw_obj"
		var s: Vector2 = _snap_vec(pos_world)
		_draw_aktuell_rect = Rect2(s, Vector2.ZERO)
		queue_redraw()
		return

	# Resize-Handle des aktuell ausgewählten Objekts prüfen
	if not ausgewaehltes_objekt_id.is_empty():
		var sel_obj: Dictionary = finde_objekt(ausgewaehltes_objekt_id)
		if not sel_obj.is_empty():
			var handle: String = _hit_test_handle(sel_obj, pos_screen)
			if not handle.is_empty():
				_drag_modus = "resize_obj"
				_drag_handle = handle
				_drag_obj_start_pos = sel_obj.get("pos", Vector2.ZERO) as Vector2
				_drag_obj_start_size = sel_obj.get("groesse", Vector2(50.0, 50.0)) as Vector2
				return

	# Objekt-Treffertest (oberstes zuerst)
	var hit_id: String = _hit_test_objekt(pos_world)
	if not hit_id.is_empty():
		ausgewaehltes_objekt_id = hit_id
		objekt_ausgewaehlt.emit(hit_id)
		var hit_obj: Dictionary = finde_objekt(hit_id)
		_drag_modus = "move_obj"
		_drag_obj_start_pos = hit_obj.get("pos", Vector2.ZERO) as Vector2
		_drag_obj_start_size = hit_obj.get("groesse", Vector2(50.0, 50.0)) as Vector2
		queue_redraw()
		return

	# Leere Stelle: Auswahl aufheben & Panning erlauben
	ausgewaehltes_objekt_id = ""
	objekt_ausgewaehlt.emit("")
	_drag_modus = "pan"
	_drag_cam_start = _cam_center
	_kamera_animiert = false
	queue_redraw()


func _handle_mouse_motion(pos_screen: Vector2, pos_world: Vector2) -> void:
	if _drag_modus == "pan":
		var delta_screen: Vector2 = pos_screen - _drag_start_screen
		if delta_screen.length() > 3.0:
			_drag_hat_bewegt = true
		_cam_center = _drag_cam_start - delta_screen / _cam_zoom
		_target_center = _cam_center
		return

	if _drag_modus == "move_obj" and not ausgewaehltes_objekt_id.is_empty():
		if pos_screen.distance_to(_drag_start_screen) > 4.0:
			_drag_hat_bewegt = true
		if _drag_hat_bewegt:
			var obj: Dictionary = finde_objekt(ausgewaehltes_objekt_id)
			if not obj.is_empty():
				var delta_w: Vector2 = pos_world - _drag_start_world
				var neu_pos: Vector2 = _snap_vec(_drag_obj_start_pos + delta_w)
				obj["pos"] = neu_pos
				objekt_geaendert.emit(ausgewaehltes_objekt_id, true)
		return

	if _drag_modus == "resize_obj" and not ausgewaehltes_objekt_id.is_empty():
		_drag_hat_bewegt = true
		var obj: Dictionary = finde_objekt(ausgewaehltes_objekt_id)
		if not obj.is_empty():
			var min_cm: float = 10.0
			var pos_neu: Vector2 = _drag_obj_start_pos
			var gr_neu: Vector2 = _drag_obj_start_size
			var rot_deg: float = float(obj.get("rotation_deg", 0.0))
			var delta_w: Vector2 = pos_world - _drag_start_world
			if absf(rot_deg) > 0.1:
				delta_w = delta_w.rotated(-deg_to_rad(rot_deg))

			if _drag_handle.contains("l"):
				var rechts: float = _drag_obj_start_pos.x + _drag_obj_start_size.x
				var neu_x: float = minf(_snap(_drag_obj_start_pos.x + delta_w.x), rechts - min_cm)
				pos_neu.x = neu_x
				gr_neu.x = rechts - neu_x
			elif _drag_handle.contains("r"):
				gr_neu.x = maxf(_snap(_drag_obj_start_size.x + delta_w.x), min_cm)

			if _drag_handle.contains("t"):
				var unten: float = _drag_obj_start_pos.y + _drag_obj_start_size.y
				var neu_y: float = minf(_snap(_drag_obj_start_pos.y + delta_w.y), unten - min_cm)
				pos_neu.y = neu_y
				gr_neu.y = unten - neu_y
			elif _drag_handle.contains("b"):
				gr_neu.y = maxf(_snap(_drag_obj_start_size.y + delta_w.y), min_cm)

			obj["pos"] = pos_neu
			obj["groesse"] = gr_neu
			objekt_geaendert.emit(ausgewaehltes_objekt_id, true)
		return

	if _drag_modus == "draw_obj":
		if pos_screen.distance_to(_drag_start_screen) > 4.0:
			_drag_hat_bewegt = true
		var p1: Vector2 = _snap_vec(_drag_start_world)
		var p2: Vector2 = _snap_vec(pos_world)
		var x0: float = minf(p1.x, p2.x)
		var y0: float = minf(p1.y, p2.y)
		var w: float = absf(p2.x - p1.x)
		var h: float = absf(p2.y - p1.y)
		_draw_aktuell_rect = Rect2(x0, y0, w, h)
		return

	if _drag_modus == "move_plant" and not aktives_beet_id.is_empty() and not ausgewaehlte_pflanze_instanz_id.is_empty():
		var beet: Dictionary = finde_objekt(aktives_beet_id)
		if not beet.is_empty():
			if pos_screen.distance_to(_drag_start_screen) > 3.0:
				_drag_hat_bewegt = true
			if _drag_hat_bewegt:
				var delta_w: Vector2 = pos_world - _drag_start_world
				var lokal: Vector2 = _snap_vec(_drag_obj_start_pos + delta_w)
				var gr: Vector2 = beet.get("groesse", Vector2(200.0, 100.0)) as Vector2
				var rahmen: float = _beet_rahmen_cm(beet)
				lokal.x = clampf(lokal.x, rahmen + 4.0, gr.x - rahmen - 4.0)
				lokal.y = clampf(lokal.y, rahmen + 4.0, gr.y - rahmen - 4.0)
				var p_dict: Dictionary = _finde_pflanze_im_beet(beet, ausgewaehlte_pflanze_instanz_id)
				if not p_dict.is_empty():
					p_dict["pos"] = lokal
					pflanze_verschoben.emit(aktives_beet_id, ausgewaehlte_pflanze_instanz_id, lokal, true)
		return

	# Hover-Status aktualisieren
	_hover_handle = ""
	_hover_objekt_id = ""
	_hover_pflanze_instanz_id = ""
	if not aktives_beet_id.is_empty():
		var beet: Dictionary = finde_objekt(aktives_beet_id)
		if not beet.is_empty():
			_hover_pflanze_instanz_id = _hit_test_pflanze(beet, pos_world)
	else:
		if not ausgewaehltes_objekt_id.is_empty():
			var sel: Dictionary = finde_objekt(ausgewaehltes_objekt_id)
			if not sel.is_empty():
				_hover_handle = _hit_test_handle(sel, pos_screen)
		if _hover_handle.is_empty():
			_hover_objekt_id = _hit_test_objekt(pos_world)
	_aktualisiere_cursor()


func _handle_left_release(pos_world: Vector2, shift_pressed: bool) -> void:
	var alter_modus: String = _drag_modus
	_drag_modus = ""

	if alter_modus == "draw_obj":
		var pos: Vector2 = _draw_aktuell_rect.position
		var gr: Vector2 = _draw_aktuell_rect.size
		if not _drag_hat_bewegt or gr.x < 10.0 or gr.y < 10.0:
			gr = GartenObjektFactory.standard_groesse(werkzeug)
			pos = _snap_vec(pos_world - gr * 0.5)
		var neues_obj: Dictionary = GartenObjektFactory.erstelle_objekt(werkzeug, pos, gr)
		objekt_erstellt.emit(neues_obj)
		_draw_aktuell_rect = Rect2()
		queue_redraw()
		_aktualisiere_cursor()
		return

	if alter_modus == "move_obj" and not ausgewaehltes_objekt_id.is_empty():
		if _drag_hat_bewegt:
			objekt_geaendert.emit(ausgewaehltes_objekt_id, false)
		elif not shift_pressed:
			# Ein schneller Klick auf ein Pflanzbeet zoomt direkt heran & öffnet den Beet-Editor!
			var obj: Dictionary = finde_objekt(ausgewaehltes_objekt_id)
			if String(obj.get("typ", "")) == GartenObjektFactory.TYP_PFLANZBEET:
				zoome_auf_beet(ausgewaehltes_objekt_id, true)
		_aktualisiere_cursor()
		return

	if alter_modus == "resize_obj" and not ausgewaehltes_objekt_id.is_empty():
		if _drag_hat_bewegt:
			objekt_geaendert.emit(ausgewaehltes_objekt_id, false)
		_aktualisiere_cursor()
		return

	if alter_modus == "move_plant" and not aktives_beet_id.is_empty() and not ausgewaehlte_pflanze_instanz_id.is_empty():
		if _drag_hat_bewegt:
			var beet: Dictionary = finde_objekt(aktives_beet_id)
			var p_dict: Dictionary = _finde_pflanze_im_beet(beet, ausgewaehlte_pflanze_instanz_id)
			if not p_dict.is_empty():
				pflanze_verschoben.emit(aktives_beet_id, ausgewaehlte_pflanze_instanz_id, p_dict.get("pos", Vector2.ZERO) as Vector2, false)
		_aktualisiere_cursor()
		return

	_aktualisiere_cursor()


func _aktualisiere_cursor() -> void:
	if _drag_modus == "pan" or _space_gedrueckt:
		mouse_default_cursor_shape = Control.CURSOR_MOVE
		return
	if not aktives_beet_id.is_empty():
		if werkzeug == GartenObjektFactory.WERKZEUG_PFLANZEN and not aktive_pflanze_id.is_empty():
			mouse_default_cursor_shape = Control.CURSOR_CROSS
		elif not _hover_pflanze_instanz_id.is_empty():
			mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		else:
			mouse_default_cursor_shape = Control.CURSOR_ARROW
		return
	if werkzeug != GartenObjektFactory.WERKZEUG_AUSWAHL:
		mouse_default_cursor_shape = Control.CURSOR_CROSS
		return
	match _hover_handle:
		"tl", "br":
			mouse_default_cursor_shape = Control.CURSOR_FDIAGSIZE
		"tr", "bl":
			mouse_default_cursor_shape = Control.CURSOR_BDIAGSIZE
		"t", "b":
			mouse_default_cursor_shape = Control.CURSOR_VSIZE
		"l", "r":
			mouse_default_cursor_shape = Control.CURSOR_HSIZE
		_:
			if not _hover_objekt_id.is_empty():
				mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
			else:
				mouse_default_cursor_shape = Control.CURSOR_ARROW


# --- Treffertests ---

func _objekt_rect(obj: Dictionary) -> Rect2:
	var p: Vector2 = obj.get("pos", Vector2.ZERO) as Vector2
	var s: Vector2 = obj.get("groesse", Vector2(50.0, 50.0)) as Vector2
	return Rect2(p, s)


func _welt_zu_objekt_lokal(obj: Dictionary, p_world: Vector2) -> Vector2:
	var r: Rect2 = _objekt_rect(obj)
	var center: Vector2 = r.get_center()
	var rot_rad: float = deg_to_rad(float(obj.get("rotation_deg", 0.0)))
	var lokal: Vector2 = (p_world - center).rotated(-rot_rad)
	return lokal


func _hit_test_objekt(p_world: Vector2) -> String:
	if plan == null:
		return ""
	for i: int in range(plan.objekte.size() - 1, -1, -1):
		var obj: Dictionary = plan.objekte[i]
		var r: Rect2 = _objekt_rect(obj)
		var lokal: Vector2 = _welt_zu_objekt_lokal(obj, p_world)
		var half: Vector2 = r.size * 0.5
		if absf(lokal.x) <= half.x and absf(lokal.y) <= half.y:
			return String(obj.get("id", ""))
	return ""


func _handle_punkte_lokal(groesse: Vector2) -> Dictionary:
	var h: Vector2 = groesse * 0.5
	return {
		"tl": Vector2(-h.x, -h.y),
		"t": Vector2(0.0, -h.y),
		"tr": Vector2(h.x, -h.y),
		"r": Vector2(h.x, 0.0),
		"br": Vector2(h.x, h.y),
		"b": Vector2(0.0, h.y),
		"bl": Vector2(-h.x, h.y),
		"l": Vector2(-h.x, 0.0),
	}


func _hit_test_handle(obj: Dictionary, pos_screen: Vector2) -> String:
	var r: Rect2 = _objekt_rect(obj)
	var center: Vector2 = r.get_center()
	var rot_rad: float = deg_to_rad(float(obj.get("rotation_deg", 0.0)))
	var handles: Dictionary = _handle_punkte_lokal(r.size)
	for key: Variant in handles.keys():
		var h_lokal: Vector2 = handles[key] as Vector2
		var h_world: Vector2 = center + h_lokal.rotated(rot_rad)
		var h_screen: Vector2 = world_to_screen(h_world)
		if pos_screen.distance_to(h_screen) <= 10.0:
			return String(key)
	return ""


func _beet_rahmen_cm(beet: Dictionary) -> float:
	var stil: String = String(beet.get("stil", "hochbeet"))
	var gr: Vector2 = beet.get("groesse", Vector2(200.0, 100.0)) as Vector2
	var max_rahmen: float = minf(gr.x, gr.y) * 0.14
	if stil == "hochbeet":
		return minf(7.0, max_rahmen)
	return minf(3.0, max_rahmen)


func _beet_boden_rect(beet: Dictionary) -> Rect2:
	var r: Rect2 = _objekt_rect(beet)
	var rahmen: float = _beet_rahmen_cm(beet)
	return Rect2(r.position + Vector2(rahmen, rahmen), (r.size - Vector2(rahmen * 2.0, rahmen * 2.0)).max(Vector2(10.0, 10.0)))


func _finde_pflanze_im_beet(beet: Dictionary, inst_id: String) -> Dictionary:
	var liste: Array = beet.get("pflanzen", [])
	for p: Variant in liste:
		if p is Dictionary and String((p as Dictionary).get("instanz_id", "")) == inst_id:
			return p as Dictionary
	return {}


func _hit_test_pflanze(beet: Dictionary, p_world: Vector2) -> String:
	var r: Rect2 = _objekt_rect(beet)
	var liste: Array = beet.get("pflanzen", [])
	var treffer_radius: float = maxf(14.0, 16.0 / maxf(_cam_zoom * 0.5, 0.7))
	for i: int in range(liste.size() - 1, -1, -1):
		var item: Variant = liste[i]
		if item is Dictionary:
			var p_dict: Dictionary = item as Dictionary
			var p_world_pos: Vector2 = r.position + (p_dict.get("pos", Vector2.ZERO) as Vector2)
			var dist_px: float = world_to_screen(p_world_pos).distance_to(world_to_screen(p_world))
			if dist_px <= maxf(24.0, _pflanze_symbol_radius_px() + 6.0) or p_world_pos.distance_to(p_world) <= treffer_radius * 0.7:
				return String(p_dict.get("instanz_id", ""))
	return ""


func _pflanze_symbol_radius_px() -> float:
	return clampf(14.0 * _cam_zoom, 10.0, 34.0)


# --- ZEICHNEN ---

func _draw() -> void:
	var bg_col: Color = GartenTheme.canvas_bg()
	draw_rect(Rect2(Vector2.ZERO, size), bg_col, true)

	# Subtiles Punktmuster im Canvas-Hintergrund
	_draw_workspace_dots()

	if plan == null:
		return

	# Welt-Transformation anwenden
	draw_set_transform(size * 0.5 - _cam_center * _cam_zoom, 0.0, Vector2(_cam_zoom, _cam_zoom))

	# Grundstück / Hauptfläche
	_draw_garten_flaeche()

	# Alle Objekte in Z-Reihenfolge zeichnen
	for obj: Dictionary in plan.objekte:
		var obj_id: String = String(obj.get("id", ""))
		var ist_aktives_beet: bool = (not aktives_beet_id.is_empty() and obj_id == aktives_beet_id)
		if not aktives_beet_id.is_empty() and not ist_aktives_beet:
			_draw_objekt(obj, 0.34, false)
		elif not ist_aktives_beet:
			_draw_objekt(obj, 1.0, obj_id == _hover_objekt_id and aktives_beet_id.is_empty())

	# Falls Beet-Modus aktiv: sanfte Abdunklung über Rest des Gartens, dann aktives Beet kristallklar obenauf
	if not aktives_beet_id.is_empty():
		var beet: Dictionary = finde_objekt(aktives_beet_id)
		if not beet.is_empty():
			_draw_beet_fokus_overlay()
			_draw_objekt(beet, 1.0, false)
			_draw_beet_innen_raster(beet)
			_draw_beet_pflanzen(beet, true)
			if werkzeug == GartenObjektFactory.WERKZEUG_PFLANZEN and not aktive_pflanze_id.is_empty() and _hover_in_canvas:
				_draw_pflanz_vorschau(beet)

	# Zurück in Screen-Space für gestochen scharfe Handles, Maßketten, Tooltips & Labels
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	# Maßketten der gesamten Gartenfläche (in Übersicht)
	if zeige_masse and aktives_beet_id.is_empty():
		_draw_garten_massketten()

	# Maßketten des aktiven Beets (im Beet-Modus)
	if zeige_masse and not aktives_beet_id.is_empty():
		var beet: Dictionary = finde_objekt(aktives_beet_id)
		if not beet.is_empty():
			_draw_beet_massketten(beet)

	# Auswahlrahmen & Resize-Handles (in Übersicht)
	if aktives_beet_id.is_empty() and not ausgewaehltes_objekt_id.is_empty():
		var sel: Dictionary = finde_objekt(ausgewaehltes_objekt_id)
		if not sel.is_empty():
			_draw_auswahl_handles(sel)

	# Hover-Hinweis auf Pflanzbeet in Übersicht
	if aktives_beet_id.is_empty() and werkzeug == GartenObjektFactory.WERKZEUG_AUSWAHL and not _hover_objekt_id.is_empty() and _drag_modus.is_empty():
		var h_obj: Dictionary = finde_objekt(_hover_objekt_id)
		if String(h_obj.get("typ", "")) == GartenObjektFactory.TYP_PFLANZBEET:
			_draw_beet_klick_hinweis(h_obj)

	# Live-Zeichenvorschau beim Ziehen neuer Objekte
	if _drag_modus == "draw_obj" and _draw_aktuell_rect.size.x >= 2.0 and _draw_aktuell_rect.size.y >= 2.0:
		_draw_neue_objekt_vorschau()


func _draw_workspace_dots() -> void:
	var abstand: float = 28.0
	var dot_col: Color = Color(1.0, 1.0, 1.0, 0.045) if not GartenTheme.ist_hell() else Color(0.0, 0.0, 0.0, 0.07)
	var x: float = fmod(size.x * 0.5 - _cam_center.x * _cam_zoom, abstand)
	if x < 0.0:
		x += abstand
	while x < size.x:
		var y: float = fmod(size.y * 0.5 - _cam_center.y * _cam_zoom, abstand)
		if y < 0.0:
			y += abstand
		while y < size.y:
			draw_circle(Vector2(x, y), 1.2, dot_col)
			y += abstand
		x += abstand


func _draw_garten_flaeche() -> void:
	var flaeche: Rect2 = Rect2(Vector2.ZERO, Vector2(plan.breite_cm, plan.laenge_cm))

	# Weicher Schatten unter dem Grundstück
	var shadow_off: float = 8.0 / maxf(_cam_zoom, 0.5)
	draw_rect(Rect2(flaeche.position + Vector2(shadow_off, shadow_off), flaeche.size), Color(0.0, 0.0, 0.0, 0.25), true)

	# Erdboden-/Grundfläche
	var boden_col: Color = Color("#242b26") if not GartenTheme.ist_hell() else Color("#f4f1ea")
	draw_rect(flaeche, boden_col, true)

	# Metrisches Raster
	if zeige_raster:
		var fein_alpha: float = clampf((_cam_zoom - 0.85) * 0.16, 0.0, 0.09)
		var g_col_base: Color = Color.WHITE if not GartenTheme.ist_hell() else Color("#1c2b22")
		if fein_alpha > 0.01:
			var c_fein: Color = Color(g_col_base.r, g_col_base.g, g_col_base.b, fein_alpha)
			var w_fein: float = 1.0 / _cam_zoom
			var gx: float = 10.0
			while gx < plan.breite_cm:
				draw_line(Vector2(gx, 0.0), Vector2(gx, plan.laenge_cm), c_fein, w_fein)
				gx += 10.0
			var gy: float = 10.0
			while gy < plan.laenge_cm:
				draw_line(Vector2(0.0, gy), Vector2(plan.breite_cm, gy), c_fein, w_fein)
				gy += 10.0

		# 50 cm & 100 cm Linien
		var c_50: Color = Color(g_col_base.r, g_col_base.g, g_col_base.b, 0.08 if not GartenTheme.ist_hell() else 0.09)
		var c_100: Color = Color(g_col_base.r, g_col_base.g, g_col_base.b, 0.16 if not GartenTheme.ist_hell() else 0.18)
		var x: float = 50.0
		while x < plan.breite_cm:
			var ist_m: bool = (int(roundf(x)) % 100 == 0)
			draw_line(Vector2(x, 0.0), Vector2(x, plan.laenge_cm), c_100 if ist_m else c_50, (1.4 if ist_m else 1.0) / _cam_zoom)
			x += 50.0
		var y: float = 50.0
		while y < plan.laenge_cm:
			var ist_m: bool = (int(roundf(y)) % 100 == 0)
			draw_line(Vector2(0.0, y), Vector2(plan.breite_cm, y), c_100 if ist_m else c_50, (1.4 if ist_m else 1.0) / _cam_zoom)
			y += 50.0

	# Grundstücks-Umrandung
	var akz_rand: Color = GartenTheme.akzent()
	var rand_col: Color = Color(akz_rand.r, akz_rand.g, akz_rand.b, 0.88)
	draw_rect(flaeche, rand_col, false, 2.2 / maxf(_cam_zoom, 0.4))


func _draw_beet_fokus_overlay() -> void:
	var r: Rect2 = Rect2(Vector2(-2000.0, -2000.0), Vector2(plan.breite_cm + 4000.0, plan.laenge_cm + 4000.0))
	draw_rect(r, Color(0.03, 0.06, 0.04, 0.46) if not GartenTheme.ist_hell() else Color(0.92, 0.95, 0.93, 0.48), true)


func _draw_objekt(obj: Dictionary, alpha: float, hover: bool) -> void:
	var typ: String = String(obj.get("typ", ""))
	var rect: Rect2 = _objekt_rect(obj)
	var center: Vector2 = rect.get_center()
	var rot_rad: float = deg_to_rad(float(obj.get("rotation_deg", 0.0)))
	var farbe: Color = obj.get("farbe", GartenObjektFactory.standard_farbe(typ)) as Color
	farbe.a *= alpha
	var size_l: Vector2 = rect.size
	var lokal_rect: Rect2 = Rect2(-size_l * 0.5, size_l)

	# Lokale Rotation anwenden
	var basis_origin: Vector2 = size * 0.5 - _cam_center * _cam_zoom + center * _cam_zoom
	draw_set_transform(basis_origin, rot_rad, Vector2(_cam_zoom, _cam_zoom))

	match typ:
		GartenObjektFactory.TYP_GRUENFLAECHE:
			_draw_gruenflaeche(lokal_rect, farbe, alpha)
		GartenObjektFactory.TYP_TERRASSE:
			_draw_terrasse(lokal_rect, farbe, alpha)
		GartenObjektFactory.TYP_HUETTE:
			_draw_huette(lokal_rect, farbe, alpha)
		GartenObjektFactory.TYP_MAUER:
			_draw_mauer(lokal_rect, farbe, alpha)
		GartenObjektFactory.TYP_STEINPLATTE:
			_draw_steinplatte(lokal_rect, farbe, alpha)
		GartenObjektFactory.TYP_STEIN:
			_draw_stein(lokal_rect, farbe, alpha)
		GartenObjektFactory.TYP_PFLANZBEET:
			_draw_pflanzbeet(obj, lokal_rect, farbe, alpha)
		_:
			draw_rect(lokal_rect, farbe, true)

	# Dezenter Hover-Rahmen
	if hover:
		draw_rect(lokal_rect, Color(1.0, 1.0, 1.0, 0.7), false, 2.0 / maxf(_cam_zoom, 0.5))

	# Bei Pflanzbeet in der Übersicht auch kleine Pflanzen-Badges zeichnen
	if typ == GartenObjektFactory.TYP_PFLANZBEET and aktives_beet_id != String(obj.get("id", "")):
		_draw_beet_pflanzen_mini(obj, lokal_rect, alpha)

	# Objekt-Name als dezentes Label im Screen-Maßstab
	if zeige_labels and alpha > 0.6 and aktives_beet_id.is_empty():
		var name_txt: String = String(obj.get("name", ""))
		var gr_px: Vector2 = size_l * _cam_zoom
		if not name_txt.is_empty() and gr_px.x > 42.0 and gr_px.y > 24.0:
			var font: Font = ThemeDB.fallback_font
			var f_size: int = 12
			var inv: float = 1.0 / maxf(_cam_zoom, 0.35)
			draw_set_transform(basis_origin, 0.0, Vector2.ONE)
			var tw: float = font.get_string_size(name_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, f_size).x
			if typ == GartenObjektFactory.TYP_PFLANZBEET:
				var pill_y: float = -gr_px.y * 0.5 - 12.0
				var pill_rect: Rect2 = Rect2(-tw * 0.5 - 8.0, pill_y - 10.0, tw + 16.0, 20.0)
				draw_style_box(GartenTheme.box(GartenTheme.panel_farbe(), GartenTheme.akzent(), 99, 1, 0, 0), pill_rect)
				draw_string(font, Vector2(-tw * 0.5, pill_y + 4.0), name_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, f_size, GartenTheme.text_primaer())
			elif typ != GartenObjektFactory.TYP_STEIN and typ != GartenObjektFactory.TYP_STEINPLATTE and typ != GartenObjektFactory.TYP_GRUENFLAECHE:
				var pill_rect2: Rect2 = Rect2(-tw * 0.5 - 7.0, -10.0, tw + 14.0, 20.0)
				draw_style_box(GartenTheme.box(Color(0.06, 0.08, 0.09, 0.72), Color.TRANSPARENT, 6, 0, 0, 0), pill_rect2)
				draw_string(font, Vector2(-tw * 0.5, 4.0), name_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, f_size, Color(0.96, 0.98, 0.99, 0.95))
			elif typ == GartenObjektFactory.TYP_GRUENFLAECHE:
				draw_string(font, Vector2(-gr_px.x * 0.5 + 10.0, gr_px.y * 0.5 - 10.0), name_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(0.95, 1.0, 0.95, 0.75))
			var _unused: float = inv

	# Zurück auf Welt-Transformation
	draw_set_transform(size * 0.5 - _cam_center * _cam_zoom, 0.0, Vector2(_cam_zoom, _cam_zoom))


func _draw_gruenflaeche(r: Rect2, farbe: Color, alpha: float) -> void:
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = farbe
	sb.border_color = farbe.darkened(0.22)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(6)
	draw_style_box(sb, r)

	# Subtile Rasenmäh-Streifen
	var streifen_w: float = 28.0
	var hell: Color = farbe.lightened(0.08)
	hell.a = 0.35 * alpha
	var x: float = r.position.x + 2.0
	var idx: int = 0
	while x < r.end.x - 2.0:
		if idx % 2 == 0:
			var w: float = minf(streifen_w, r.end.x - 2.0 - x)
			draw_rect(Rect2(x, r.position.y + 2.0, w, r.size.y - 4.0), hell, true)
		x += streifen_w
		idx += 1

	# Feine Grashalm-Akzente
	var halm_col: Color = farbe.lightened(0.25)
	halm_col.a = 0.28 * alpha
	var step_x: float = 55.0
	var step_y: float = 55.0
	var gx: float = r.position.x + 24.0
	while gx < r.end.x - 16.0:
		var gy: float = r.position.y + 24.0
		while gy < r.end.y - 16.0:
			var ox: float = fmod(gx * 0.7 + gy * 0.3, 18.0) - 9.0
			var oy: float = fmod(gx * 0.4 + gy * 0.9, 18.0) - 9.0
			var p: Vector2 = Vector2(gx + ox, gy + oy)
			draw_line(p, p + Vector2(-2.5, -6.0), halm_col, 1.2)
			draw_line(p, p + Vector2(2.5, -5.0), halm_col, 1.2)
			gy += step_y
		gx += step_x


func _draw_terrasse(r: Rect2, farbe: Color, alpha: float) -> void:
	draw_rect(Rect2(r.position + Vector2(4.0, 4.0), r.size), Color(0.0, 0.0, 0.0, 0.22 * alpha), true)
	draw_rect(r, farbe, true)

	# Holzdielen
	var dielen_h: float = 14.0
	var fuge_col: Color = farbe.darkened(0.32)
	fuge_col.a = 0.72 * alpha
	var glanz_col: Color = farbe.lightened(0.12)
	glanz_col.a = 0.28 * alpha
	var y: float = r.position.y
	var row: int = 0
	while y < r.end.y:
		var h: float = minf(dielen_h, r.end.y - y)
		if row % 2 == 1:
			draw_rect(Rect2(r.position.x, y, r.size.x, h), glanz_col, true)
		draw_line(Vector2(r.position.x, y), Vector2(r.end.x, y), fuge_col, 1.2)
		# Stoßfugen versetzt
		var offset: float = 95.0 if row % 2 == 0 else 45.0
		var sx: float = r.position.x + offset
		while sx < r.end.x - 10.0:
			draw_line(Vector2(sx, y), Vector2(sx, y + h), fuge_col, 1.0)
			sx += 135.0
		y += dielen_h
		row += 1

	draw_rect(r, farbe.darkened(0.38), false, 2.2)


func _draw_huette(r: Rect2, farbe: Color, alpha: float) -> void:
	# Schlagschatten
	draw_rect(Rect2(r.position + Vector2(7.0, 8.0), r.size), Color(0.0, 0.0, 0.0, 0.30 * alpha), true)

	# Satteldach (zwei Dachflächen)
	var dach_hell: Color = farbe.lightened(0.10)
	var dach_dunkel: Color = farbe.darkened(0.18)
	var halb_y: float = r.size.y * 0.5
	draw_rect(Rect2(r.position, Vector2(r.size.x, halb_y)), dach_hell, true)
	draw_rect(Rect2(Vector2(r.position.x, r.position.y + halb_y), Vector2(r.size.x, halb_y)), dach_dunkel, true)

	# Dachschindeln / Lattenlinien
	var lin_col: Color = farbe.darkened(0.34)
	lin_col.a = 0.42 * alpha
	var step: float = 14.0
	var y: float = r.position.y + step
	while y < r.end.y - 4.0:
		if absf(y - (r.position.y + halb_y)) > 4.0:
			draw_line(Vector2(r.position.x + 2.0, y), Vector2(r.end.x - 2.0, y), lin_col, 1.0)
		y += step

	# Dachfirst
	var first_y: float = r.position.y + halb_y
	draw_line(Vector2(r.position.x, first_y), Vector2(r.end.x, first_y), farbe.lightened(0.28), 3.6)
	draw_line(Vector2(r.position.x, first_y + 2.0), Vector2(r.end.x, first_y + 2.0), Color(0.0, 0.0, 0.0, 0.25 * alpha), 1.5)

	# Traufe / Rahmen
	draw_rect(r, farbe.darkened(0.42), false, 2.8)


func _draw_mauer(r: Rect2, farbe: Color, alpha: float) -> void:
	draw_rect(Rect2(r.position + Vector2(3.0, 4.0), r.size), Color(0.0, 0.0, 0.0, 0.28 * alpha), true)
	draw_rect(r, farbe, true)

	var fuge: Color = farbe.darkened(0.36)
	fuge.a = 0.72 * alpha
	var horizontal: bool = r.size.x >= r.size.y
	if horizontal:
		var stein_l: float = 28.0
		var x: float = r.position.x + stein_l
		while x < r.end.x - 4.0:
			draw_line(Vector2(x, r.position.y), Vector2(x, r.end.y), fuge, 1.4)
			x += stein_l
		draw_line(Vector2(r.position.x, r.position.y + r.size.y * 0.5), Vector2(r.end.x, r.position.y + r.size.y * 0.5), Color(1.0, 1.0, 1.0, 0.14 * alpha), 1.4)
	else:
		var stein_h: float = 28.0
		var y: float = r.position.y + stein_h
		while y < r.end.y - 4.0:
			draw_line(Vector2(r.position.x, y), Vector2(r.end.x, y), fuge, 1.4)
			y += stein_h
		draw_line(Vector2(r.position.x + r.size.x * 0.5, r.position.y), Vector2(r.position.x + r.size.x * 0.5, r.end.y), Color(1.0, 1.0, 1.0, 0.14 * alpha), 1.4)

	draw_rect(r, farbe.darkened(0.45), false, 2.0)


func _draw_steinplatte(r: Rect2, farbe: Color, alpha: float) -> void:
	var sb_sh: StyleBoxFlat = StyleBoxFlat.new()
	sb_sh.bg_color = Color(0.0, 0.0, 0.0, 0.24 * alpha)
	sb_sh.set_corner_radius_all(5)
	draw_style_box(sb_sh, Rect2(r.position + Vector2(3.0, 3.0), r.size))

	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = farbe
	sb.border_color = farbe.darkened(0.32)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(5)
	draw_style_box(sb, r)

	# Subtiler Lichtrand innen
	var inner: Rect2 = Rect2(r.position + Vector2(4.0, 4.0), (r.size - Vector2(8.0, 8.0)).max(Vector2.ONE))
	var hl: Color = farbe.lightened(0.22)
	hl.a = 0.30 * alpha
	draw_rect(inner, hl, false, 1.2)


func _draw_stein(r: Rect2, farbe: Color, alpha: float) -> void:
	var punkte: PackedVector2Array = PackedVector2Array()
	var schatten_punkte: PackedVector2Array = PackedVector2Array()
	var rx: float = r.size.x * 0.5
	var ry: float = r.size.y * 0.5
	var segmente: int = 16
	for i: int in range(segmente):
		var a: float = (TAU * float(i)) / float(segmente)
		var mod: float = 0.90 + 0.10 * sin(a * 3.0 + 0.7) + 0.05 * cos(a * 5.0)
		var p: Vector2 = Vector2(cos(a) * rx * mod, sin(a) * ry * mod)
		punkte.append(p)
		schatten_punkte.append(p + Vector2(2.5, 3.0))

	draw_colored_polygon(schatten_punkte, Color(0.0, 0.0, 0.0, 0.28 * alpha))
	draw_colored_polygon(punkte, farbe)

	# Highlight oben links
	var hl_punkte: PackedVector2Array = PackedVector2Array()
	for i: int in range(segmente):
		var a2: float = (TAU * float(i)) / float(segmente)
		var mod2: float = 0.50 + 0.06 * sin(a2 * 3.0 + 0.7)
		hl_punkte.append(Vector2(-rx * 0.18 + cos(a2) * rx * mod2 * 0.85, -ry * 0.18 + sin(a2) * ry * mod2 * 0.85))
	var hl_col: Color = farbe.lightened(0.28)
	hl_col.a = 0.38 * alpha
	draw_colored_polygon(hl_punkte, hl_col)

	var rand_pts: PackedVector2Array = punkte.duplicate()
	rand_pts.append(punkte[0])
	draw_polyline(rand_pts, farbe.darkened(0.38), 1.8)


func _draw_pflanzbeet(obj: Dictionary, r: Rect2, erde_farbe: Color, alpha: float) -> void:
	var stil: String = String(obj.get("stil", "hochbeet"))
	var rahmen: float = _beet_rahmen_cm(obj)

	# Schatten
	var sb_sh: StyleBoxFlat = StyleBoxFlat.new()
	sb_sh.bg_color = Color(0.0, 0.0, 0.0, 0.32 * alpha)
	sb_sh.set_corner_radius_all(6 if stil == "hochbeet" else 10)
	draw_style_box(sb_sh, Rect2(r.position + Vector2(5.0, 6.0), r.size))

	if stil == "hochbeet":
		var holz: Color = Color("#9b6f47")
		holz.a = alpha
		var sb_rahmen: StyleBoxFlat = StyleBoxFlat.new()
		sb_rahmen.bg_color = holz
		sb_rahmen.border_color = holz.darkened(0.42)
		sb_rahmen.set_border_width_all(2)
		sb_rahmen.set_corner_radius_all(5)
		draw_style_box(sb_rahmen, r)

		# Eckpfosten-Akzent
		var ecke_col: Color = holz.darkened(0.25)
		var ec: float = rahmen * 1.15
		draw_rect(Rect2(r.position, Vector2(ec, ec)), ecke_col, true)
		draw_rect(Rect2(Vector2(r.end.x - ec, r.position.y), Vector2(ec, ec)), ecke_col, true)
		draw_rect(Rect2(Vector2(r.position.x, r.end.y - ec), Vector2(ec, ec)), ecke_col, true)
		draw_rect(Rect2(r.end - Vector2(ec, ec), Vector2(ec, ec)), ecke_col, true)
	else:
		var sb_rand: StyleBoxFlat = StyleBoxFlat.new()
		sb_rand.bg_color = erde_farbe.darkened(0.28)
		sb_rand.set_corner_radius_all(10)
		draw_style_box(sb_rand, r)

	# Erde im Inneren
	var boden: Rect2 = Rect2(r.position + Vector2(rahmen, rahmen), (r.size - Vector2(rahmen * 2.0, rahmen * 2.0)).max(Vector2(6.0, 6.0)))
	var sb_erde: StyleBoxFlat = StyleBoxFlat.new()
	sb_erde.bg_color = erde_farbe
	sb_erde.set_corner_radius_all(3 if stil == "hochbeet" else 8)
	draw_style_box(sb_erde, boden)

	# Dezente Pflanzfurchen
	var furche_col: Color = erde_farbe.darkened(0.24)
	furche_col.a = 0.45 * alpha
	var fy: float = boden.position.y + 18.0
	while fy < boden.end.y - 10.0:
		draw_line(Vector2(boden.position.x + 6.0, fy), Vector2(boden.end.x - 6.0, fy), furche_col, 2.2)
		fy += 24.0


func _draw_beet_innen_raster(beet: Dictionary) -> void:
	var r: Rect2 = _objekt_rect(beet)
	var rahmen: float = _beet_rahmen_cm(beet)
	var boden: Rect2 = Rect2(r.position + Vector2(rahmen, rahmen), (r.size - Vector2(rahmen * 2.0, rahmen * 2.0)).max(Vector2(8.0, 8.0)))

	# Feines 10 cm Raster im aktiven Beet
	var c10: Color = Color(1.0, 1.0, 1.0, 0.11)
	var c25: Color = Color(1.0, 1.0, 1.0, 0.22)
	var x: float = 10.0
	while x < r.size.x - rahmen:
		var wx: float = r.position.x + x
		if wx > boden.position.x and wx < boden.end.x:
			var ist_major: bool = (int(roundf(x)) % 50 == 0)
			draw_line(Vector2(wx, boden.position.y), Vector2(wx, boden.end.y), c25 if ist_major else c10, (1.2 if ist_major else 0.8) / _cam_zoom)
		x += 10.0
	var y: float = 10.0
	while y < r.size.y - rahmen:
		var wy: float = r.position.y + y
		if wy > boden.position.y and wy < boden.end.y:
			var ist_major: bool = (int(roundf(y)) % 50 == 0)
			draw_line(Vector2(boden.position.x, wy), Vector2(boden.end.x, wy), c25 if ist_major else c10, (1.2 if ist_major else 0.8) / _cam_zoom)
		y += 10.0

	# Leuchtender Fokus-Rahmen um das aktive Beet
	draw_rect(r, GartenTheme.akzent(), false, 2.8 / maxf(_cam_zoom, 0.5))


func _draw_beet_pflanzen_mini(beet: Dictionary, lokal_rect: Rect2, alpha: float) -> void:
	var liste: Array = beet.get("pflanzen", [])
	if liste.is_empty():
		return
	var gr: Vector2 = beet.get("groesse", Vector2(200.0, 100.0)) as Vector2
	for item: Variant in liste:
		if not (item is Dictionary):
			continue
		var p_dict: Dictionary = item as Dictionary
		var p_id: String = String(p_dict.get("pflanze_id", ""))
		var p_pos: Vector2 = (p_dict.get("pos", Vector2.ZERO) as Vector2) - gr * 0.5
		var eintrag: PflanzeEintrag = datenbank.finde_nach_id(p_id) if datenbank != null else null
		var rad: float = clampf((eintrag.abstand_cm * 0.34) if eintrag != null else 10.0, 7.0, 16.0)
		var akzent: Color = eintrag.farbe if eintrag != null else GartenTheme.akzent()
		var tex: Texture2D = _hole_runde_textur(eintrag.bild_pfad) if eintrag != null else null

		draw_circle(p_pos + Vector2(1.0, 1.5), rad + 1.0, Color(0.0, 0.0, 0.0, 0.28 * alpha))
		if tex != null:
			draw_texture_rect(tex, Rect2(p_pos - Vector2(rad, rad), Vector2(rad * 2.0, rad * 2.0)), false, Color(1.0, 1.0, 1.0, alpha))
		else:
			draw_circle(p_pos, rad, Color(akzent.r, akzent.g, akzent.b, 0.9 * alpha))
			draw_arc(p_pos, rad, 0.0, TAU, 20, Color(1.0, 1.0, 1.0, 0.7 * alpha), 1.4)
	var _unused: Rect2 = lokal_rect


func _draw_beet_pflanzen(beet: Dictionary, detail_modus: bool) -> void:
	var r: Rect2 = _objekt_rect(beet)
	var liste: Array = beet.get("pflanzen", [])
	if liste.is_empty():
		return

	# Zuerst optionale Pflanzabstands-Kreise im Hintergrund
	if zeige_abstaende:
		for item: Variant in liste:
			if not (item is Dictionary):
				continue
			var p_dict: Dictionary = item as Dictionary
			var p_id: String = String(p_dict.get("pflanze_id", ""))
			var inst_id: String = String(p_dict.get("instanz_id", ""))
			var p_world: Vector2 = r.position + (p_dict.get("pos", Vector2.ZERO) as Vector2)
			var eintrag: PflanzeEintrag = datenbank.finde_nach_id(p_id) if datenbank != null else null
			var abstand_r: float = (eintrag.abstand_cm * 0.5) if eintrag != null else 15.0
			var akzent: Color = eintrag.farbe if eintrag != null else GartenTheme.akzent()
			var ist_sel: bool = (inst_id == ausgewaehlte_pflanze_instanz_id)
			draw_circle(p_world, abstand_r, Color(akzent.r, akzent.g, akzent.b, 0.16 if ist_sel else 0.08))
			draw_arc(p_world, abstand_r, 0.0, TAU, 40, Color(akzent.r, akzent.g, akzent.b, 0.65 if ist_sel else 0.30), (1.8 if ist_sel else 1.1) / _cam_zoom)

	# Mischkultur-Linien für die aktuell ausgewählte Pflanze (nur gut & schlecht, damit es ruhig bleibt)
	var analyse: Dictionary = {}
	if detail_modus and not ausgewaehlte_pflanze_instanz_id.is_empty():
		analyse = MischkulturService.analysiere_beet_nachbarn(beet, ausgewaehlte_pflanze_instanz_id, datenbank)
		var ziel_dict: Dictionary = _finde_pflanze_im_beet(beet, ausgewaehlte_pflanze_instanz_id)
		if not ziel_dict.is_empty():
			var ziel_w: Vector2 = r.position + (ziel_dict.get("pos", Vector2.ZERO) as Vector2)
			var nb_liste: Array = analyse.get("nachbarn", [])
			for nb_var: Variant in nb_liste:
				if not (nb_var is Dictionary):
					continue
				var nb: Dictionary = nb_var as Dictionary
				var st: String = String(nb.get("status", MischkulturService.STATUS_NEUTRAL))
				if st == MischkulturService.STATUS_NEUTRAL and not bool(nb.get("zu_eng", false)):
					continue
				var nb_w: Vector2 = r.position + (nb.get("pos", Vector2.ZERO) as Vector2)
				var l_col: Color = GartenTheme.AKZENT_ERNTE if st == MischkulturService.STATUS_GUT else GartenTheme.AKZENT_GEFAHR
				if st == MischkulturService.STATUS_GUT:
					draw_line(ziel_w, nb_w, Color(l_col.r, l_col.g, l_col.b, 0.78), 2.4 / _cam_zoom)
				else:
					draw_dashed_line(ziel_w, nb_w, Color(l_col.r, l_col.g, l_col.b, 0.90), 2.6 / _cam_zoom, 7.0 / _cam_zoom)
				# Kleines Symbol in der Linienmitte (+ oder !)
				var mitte_sc: Vector2 = world_to_screen((ziel_w + nb_w) * 0.5)
				draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
				var badge_sym: String = "+" if st == MischkulturService.STATUS_GUT else "!"
				draw_circle(mitte_sc, 9.0, l_col)
				draw_arc(mitte_sc, 9.0, 0.0, TAU, 18, Color(0.05, 0.08, 0.06, 0.75), 1.2)
				var f_sym: Font = ThemeDB.fallback_font
				var sw_sym: float = f_sym.get_string_size(badge_sym, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
				draw_string(f_sym, Vector2(mitte_sc.x - sw_sym * 0.5, mitte_sc.y + 4.5), badge_sym, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color("#0b140d") if st == MischkulturService.STATUS_GUT else Color.WHITE)
				draw_set_transform(size * 0.5 - _cam_center * _cam_zoom, 0.0, Vector2(_cam_zoom, _cam_zoom))

	# Dann Pflanzen-Symbole & Bilder
	var font: Font = ThemeDB.fallback_font
	for item: Variant in liste:
		if not (item is Dictionary):
			continue
		var p_dict2: Dictionary = item as Dictionary
		var p_id2: String = String(p_dict2.get("pflanze_id", ""))
		var inst_id2: String = String(p_dict2.get("instanz_id", ""))
		var p_world2: Vector2 = r.position + (p_dict2.get("pos", Vector2.ZERO) as Vector2)
		var eintrag2: PflanzeEintrag = datenbank.finde_nach_id(p_id2) if datenbank != null else null
		var akzent2: Color = eintrag2.farbe if eintrag2 != null else GartenTheme.akzent()
		var rad_cm: float = clampf((eintrag2.abstand_cm * 0.30) if eintrag2 != null else 10.0, 8.0, 15.0)
		var ist_sel2: bool = (inst_id2 == ausgewaehlte_pflanze_instanz_id)
		var ist_hov2: bool = (inst_id2 == _hover_pflanze_instanz_id)

		draw_circle(p_world2 + Vector2(1.0, 1.8), rad_cm + 1.2, Color(0.0, 0.0, 0.0, 0.38))

		var tex: Texture2D = _hole_runde_textur(eintrag2.bild_pfad) if eintrag2 != null else null
		if tex != null:
			draw_circle(p_world2, rad_cm + 0.8, Color(0.12, 0.14, 0.15, 0.95))
			draw_texture_rect(tex, Rect2(p_world2 - Vector2(rad_cm, rad_cm), Vector2(rad_cm * 2.0, rad_cm * 2.0)), false)
		else:
			draw_circle(p_world2, rad_cm, akzent2)
			var init_txt: String = eintrag2.pflanzen_name.left(1).to_upper() if (eintrag2 != null and not eintrag2.pflanzen_name.is_empty()) else "?"
			draw_string(font, p_world2 + Vector2(-4.0, 4.0), init_txt, HORIZONTAL_ALIGNMENT_CENTER, -1, 11, Color.WHITE)

		if ist_sel2:
			draw_arc(p_world2, rad_cm + 2.6, 0.0, TAU, 36, Color.WHITE, 2.4 / _cam_zoom)
			draw_arc(p_world2, rad_cm + 4.4, 0.0, TAU, 36, GartenTheme.akzent(), 2.2 / _cam_zoom)
		elif ist_hov2:
			draw_arc(p_world2, rad_cm + 2.0, 0.0, TAU, 32, Color(1.0, 1.0, 1.0, 0.82), 1.8 / _cam_zoom)
		else:
			draw_arc(p_world2, rad_cm, 0.0, TAU, 32, Color(akzent2.r, akzent2.g, akzent2.b, 0.8), 1.2 / _cam_zoom)

		# Pflanzenname als kleines Badge unter dem Symbol
		if detail_modus and eintrag2 != null:
			var p_screen: Vector2 = world_to_screen(p_world2)
			var rad_px: float = rad_cm * _cam_zoom
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			var txt: String = eintrag2.pflanzen_name
			var tw: float = font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x
			var py: float = p_screen.y + rad_px + 11.0
			draw_style_box(GartenTheme.box(Color(0.06, 0.09, 0.08, 0.84), Color(akzent2.r, akzent2.g, akzent2.b, 0.55), 99, 1, 0, 0), Rect2(p_screen.x - tw * 0.5 - 6.0, py - 9.0, tw + 12.0, 18.0))
			draw_string(font, Vector2(p_screen.x - tw * 0.5, py + 4.0), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color("#f2f7f4"))
			# Kompaktes Zufriedenheits-Badge direkt über der ausgewählten Pflanze
			if ist_sel2 and not analyse.is_empty():
				var score: int = int(analyse.get("score", 50))
				var s_status: String = String(analyse.get("status", MischkulturService.STATUS_NEUTRAL))
				var s_col: Color = GartenTheme.AKZENT_ERNTE if s_status == MischkulturService.STATUS_GUT else (GartenTheme.AKZENT_GEFAHR if s_status == MischkulturService.STATUS_SCHLECHT else GartenTheme.AKZENT_AUSSAAT)
				var s_txt: String = "%d%% · %s" % [score, String(analyse.get("label", "Neutral"))]
				var stw: float = font.get_string_size(s_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x
				var spy: float = p_screen.y - rad_px - 18.0
				draw_style_box(GartenTheme.box(GartenTheme.panel_farbe(), s_col, 99, 1, 0, 0), Rect2(p_screen.x - stw * 0.5 - 9.0, spy - 10.0, stw + 18.0, 20.0))
				draw_string(font, Vector2(p_screen.x - stw * 0.5, spy + 4.0), s_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, GartenTheme.text_primaer())
			draw_set_transform(size * 0.5 - _cam_center * _cam_zoom, 0.0, Vector2(_cam_zoom, _cam_zoom))


func _draw_pflanz_vorschau(beet: Dictionary) -> void:
	var boden: Rect2 = _beet_boden_rect(beet)
	if not boden.has_point(_hover_world):
		return
	var r: Rect2 = _objekt_rect(beet)
	var lokal: Vector2 = _snap_vec(_hover_world - r.position)
	var rahmen: float = _beet_rahmen_cm(beet)
	lokal.x = clampf(lokal.x, rahmen + 4.0, r.size.x - rahmen - 4.0)
	lokal.y = clampf(lokal.y, rahmen + 4.0, r.size.y - rahmen - 4.0)
	var pw: Vector2 = r.position + lokal
	var eintrag: PflanzeEintrag = datenbank.finde_nach_id(aktive_pflanze_id) if datenbank != null else null
	if eintrag == null:
		return
	var rad_cm: float = clampf(eintrag.abstand_cm * 0.30, 8.0, 15.0)
	var abstand_r: float = eintrag.abstand_cm * 0.5
	draw_circle(pw, abstand_r, Color(eintrag.farbe.r, eintrag.farbe.g, eintrag.farbe.b, 0.14))
	draw_arc(pw, abstand_r, 0.0, TAU, 36, Color(eintrag.farbe.r, eintrag.farbe.g, eintrag.farbe.b, 0.65), 1.4 / _cam_zoom)
	var tex: Texture2D = _hole_runde_textur(eintrag.bild_pfad)
	if tex != null:
		draw_texture_rect(tex, Rect2(pw - Vector2(rad_cm, rad_cm), Vector2(rad_cm * 2.0, rad_cm * 2.0)), false, Color(1.0, 1.0, 1.0, 0.72))
	else:
		draw_circle(pw, rad_cm, Color(eintrag.farbe.r, eintrag.farbe.g, eintrag.farbe.b, 0.72))


func _draw_garten_massketten() -> void:
	var tl: Vector2 = world_to_screen(Vector2.ZERO)
	var tr: Vector2 = world_to_screen(Vector2(plan.breite_cm, 0.0))
	var bl: Vector2 = world_to_screen(Vector2(0.0, plan.laenge_cm))
	_draw_masskette_horizontal(tl.x, tr.x, tl.y - 26.0, tl.y - 6.0, _formatiere_cm(plan.breite_cm))
	_draw_masskette_vertikal(tl.y, bl.y, tl.x - 28.0, tl.x - 6.0, _formatiere_cm(plan.laenge_cm))


func _draw_beet_massketten(beet: Dictionary) -> void:
	var r: Rect2 = _objekt_rect(beet)
	var tl: Vector2 = world_to_screen(r.position)
	var tr: Vector2 = world_to_screen(Vector2(r.end.x, r.position.y))
	var bl: Vector2 = world_to_screen(Vector2(r.position.x, r.end.y))
	_draw_masskette_horizontal(tl.x, tr.x, tl.y - 30.0, tl.y - 6.0, "%s  ·  %d cm" % [String(beet.get("name", "Beet")), int(roundf(r.size.x))])
	_draw_masskette_vertikal(tl.y, bl.y, tl.x - 32.0, tl.x - 6.0, "%d cm" % int(roundf(r.size.y)))


func _draw_masskette_horizontal(x0: float, x1: float, y_linie: float, y_basis: float, text: String) -> void:
	var col: Color = GartenTheme.akzent()
	var line_col: Color = Color(col.r, col.g, col.b, 0.75)
	draw_line(Vector2(x0, y_basis), Vector2(x0, y_linie - 6.0), line_col, 1.2)
	draw_line(Vector2(x1, y_basis), Vector2(x1, y_linie - 6.0), line_col, 1.2)
	draw_line(Vector2(x0, y_linie), Vector2(x1, y_linie), col, 1.6)
	# End-Ticks
	draw_line(Vector2(x0 - 4.0, y_linie + 4.0), Vector2(x0 + 4.0, y_linie - 4.0), col, 2.0)
	draw_line(Vector2(x1 - 4.0, y_linie + 4.0), Vector2(x1 + 4.0, y_linie - 4.0), col, 2.0)

	var font: Font = ThemeDB.fallback_font
	var tw: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
	var cx: float = (x0 + x1) * 0.5
	var pill: Rect2 = Rect2(cx - tw * 0.5 - 10.0, y_linie - 12.0, tw + 20.0, 24.0)
	draw_style_box(GartenTheme.box(GartenTheme.panel_farbe(), col, 99, 1, 0, 0), pill)
	draw_string(font, Vector2(cx - tw * 0.5, y_linie + 5.0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, GartenTheme.text_primaer())


func _draw_masskette_vertikal(y0: float, y1: float, x_linie: float, x_basis: float, text: String) -> void:
	var col: Color = GartenTheme.akzent()
	var line_col: Color = Color(col.r, col.g, col.b, 0.75)
	draw_line(Vector2(x_basis, y0), Vector2(x_linie - 6.0, y0), line_col, 1.2)
	draw_line(Vector2(x_basis, y1), Vector2(x_linie - 6.0, y1), line_col, 1.2)
	draw_line(Vector2(x_linie, y0), Vector2(x_linie, y1), col, 1.6)
	draw_line(Vector2(x_linie - 4.0, y0 + 4.0), Vector2(x_linie + 4.0, y0 - 4.0), col, 2.0)
	draw_line(Vector2(x_linie - 4.0, y1 + 4.0), Vector2(x_linie + 4.0, y1 - 4.0), col, 2.0)

	var font: Font = ThemeDB.fallback_font
	var tw: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
	var cy: float = (y0 + y1) * 0.5
	draw_set_transform(Vector2(x_linie, cy), -PI * 0.5, Vector2.ONE)
	var pill: Rect2 = Rect2(-tw * 0.5 - 10.0, -12.0, tw + 20.0, 24.0)
	draw_style_box(GartenTheme.box(GartenTheme.panel_farbe(), col, 99, 1, 0, 0), pill)
	draw_string(font, Vector2(-tw * 0.5, 5.0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, GartenTheme.text_primaer())
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw_auswahl_handles(obj: Dictionary) -> void:
	var r: Rect2 = _objekt_rect(obj)
	var center: Vector2 = r.get_center()
	var rot_rad: float = deg_to_rad(float(obj.get("rotation_deg", 0.0)))
	var h: Vector2 = r.size * 0.5
	var ecken: Array[Vector2] = [
		world_to_screen(center + Vector2(-h.x, -h.y).rotated(rot_rad)),
		world_to_screen(center + Vector2(h.x, -h.y).rotated(rot_rad)),
		world_to_screen(center + Vector2(h.x, h.y).rotated(rot_rad)),
		world_to_screen(center + Vector2(-h.x, h.y).rotated(rot_rad)),
		world_to_screen(center + Vector2(-h.x, -h.y).rotated(rot_rad)),
	]
	draw_polyline(PackedVector2Array(ecken), GartenTheme.akzent(), 2.2)

	# 8 Griffpunkte
	var handles: Dictionary = _handle_punkte_lokal(r.size)
	for key: Variant in handles.keys():
		var h_lokal: Vector2 = handles[key] as Vector2
		var p_sc: Vector2 = world_to_screen(center + h_lokal.rotated(rot_rad))
		var ist_hov: bool = (String(key) == _hover_handle)
		var g: float = 6.0 if ist_hov else 5.0
		var h_rect: Rect2 = Rect2(p_sc - Vector2(g, g), Vector2(g * 2.0, g * 2.0))
		draw_rect(h_rect, Color.WHITE if not ist_hov else GartenTheme.akzent(), true)
		draw_rect(h_rect, GartenTheme.akzent_dunkel(), false, 1.8)

	# Kompaktes Live-Maß-Badge unten am ausgewählten Objekt
	var mass_txt: String = "%d × %d cm" % [int(roundf(r.size.x)), int(roundf(r.size.y))]
	var font: Font = ThemeDB.fallback_font
	var tw: float = font.get_string_size(mass_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x
	var unten_mitte: Vector2 = world_to_screen(center + Vector2(0.0, h.y).rotated(rot_rad)) + Vector2(0.0, 18.0)
	draw_style_box(GartenTheme.box(GartenTheme.panel_farbe(), GartenTheme.akzent(), 99, 1, 0, 0), Rect2(unten_mitte.x - tw * 0.5 - 8.0, unten_mitte.y - 9.0, tw + 16.0, 18.0))
	draw_string(font, Vector2(unten_mitte.x - tw * 0.5, unten_mitte.y + 4.0), mass_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, GartenTheme.text_primaer())


func _draw_beet_klick_hinweis(obj: Dictionary) -> void:
	var r: Rect2 = _objekt_rect(obj)
	var sc: Vector2 = world_to_screen(r.get_center())
	var txt: String = "Klicken zum Bepflanzen"
	var font: Font = ThemeDB.fallback_font
	var tw: float = font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x
	var pill: Rect2 = Rect2(sc.x - tw * 0.5 - 10.0, sc.y - 12.0, tw + 20.0, 24.0)
	draw_style_box(GartenTheme.box(GartenTheme.akzent(), Color(1.0, 1.0, 1.0, 0.35), 99, 1, 0, 0), pill)
	draw_string(font, Vector2(sc.x - tw * 0.5, sc.y + 4.0), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, GartenTheme.akzent_text())


func _draw_neue_objekt_vorschau() -> void:
	var tl: Vector2 = world_to_screen(_draw_aktuell_rect.position)
	var br: Vector2 = world_to_screen(_draw_aktuell_rect.end)
	var sc_rect: Rect2 = Rect2(tl, br - tl)
	var col: Color = GartenObjektFactory.standard_farbe(werkzeug)
	draw_rect(sc_rect, Color(col.r, col.g, col.b, 0.42), true)
	draw_rect(sc_rect, GartenTheme.akzent(), false, 2.2)
	var txt: String = "%s: %d × %d cm" % [GartenObjektFactory.typ_kurzname(werkzeug), int(roundf(_draw_aktuell_rect.size.x)), int(roundf(_draw_aktuell_rect.size.y))]
	var font: Font = ThemeDB.fallback_font
	var tw: float = font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x
	var tip_pos: Vector2 = Vector2(sc_rect.position.x + sc_rect.size.x * 0.5 - tw * 0.5 - 8.0, sc_rect.position.y - 28.0)
	draw_style_box(GartenTheme.box(GartenTheme.panel_farbe(), GartenTheme.akzent(), 99, 1, 0, 0), Rect2(tip_pos, Vector2(tw + 16.0, 22.0)))
	draw_string(font, tip_pos + Vector2(8.0, 15.0), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, GartenTheme.text_primaer())


func _formatiere_cm(cm: float) -> String:
	var gerundet: int = int(roundf(cm))
	if gerundet >= 100:
		var m_str: String = String.num(cm / 100.0, 2).replace(".", ",")
		if m_str.ends_with(",00"):
			m_str = m_str.left(m_str.length() - 3)
		elif m_str.ends_with("0"):
			m_str = m_str.left(m_str.length() - 1)
		return "%d cm (%s m)" % [gerundet, m_str]
	return "%d cm" % gerundet


# --- Runde Textur-Vorschau für Pflanzenbilder (für PNG/JPG & SVG gleich schick) ---

func _hole_runde_textur(bild_pfad: String) -> Texture2D:
	if bild_pfad.is_empty():
		return null
	if _runde_textur_cache.has(bild_pfad):
		var c: Variant = _runde_textur_cache[bild_pfad]
		if c is Texture2D:
			return c as Texture2D
		return null
	var basis_tex: Texture2D = GartenDatenbankService.lade_textur(bild_pfad)
	if basis_tex == null:
		return null
	# Unsere eingebauten SVGs sind bereits kreisrund mit transparentem Rand
	if bild_pfad.begins_with("res://Gartenplaner/assets/pflanzen/"):
		_runde_textur_cache[bild_pfad] = basis_tex
		return basis_tex
	var img: Image = basis_tex.get_image()
	if img == null or img.is_empty():
		_runde_textur_cache[bild_pfad] = basis_tex
		return basis_tex
	var ziel_sz: int = 128
	var kopie: Image = img.duplicate() as Image
	kopie.convert(Image.FORMAT_RGBA8)
	var min_side: int = mini(kopie.get_width(), kopie.get_height())
	var sx: int = int((kopie.get_width() - min_side) * 0.5)
	var sy: int = int((kopie.get_height() - min_side) * 0.5)
	var quad: Image = kopie.get_region(Rect2i(sx, sy, min_side, min_side))
	quad.resize(ziel_sz, ziel_sz, Image.INTERPOLATE_BILINEAR)
	var r: float = float(ziel_sz) * 0.5
	for py: int in range(ziel_sz):
		for px: int in range(ziel_sz):
			var d: float = Vector2(float(px) + 0.5 - r, float(py) + 0.5 - r).length()
			if d > r - 0.5:
				var pcol: Color = quad.get_pixel(px, py)
				pcol.a = 0.0
				quad.set_pixel(px, py, pcol)
			elif d > r - 2.0:
				var pcol2: Color = quad.get_pixel(px, py)
				pcol2.a *= clampf((r - 0.5 - d) / 1.5, 0.0, 1.0)
				quad.set_pixel(px, py, pcol2)
	var runde_tex: ImageTexture = ImageTexture.create_from_image(quad)
	_runde_textur_cache[bild_pfad] = runde_tex
	return runde_tex
