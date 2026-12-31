class_name GartenCanvas
extends Control
## Die Zeichenfläche des Gartenplaners.
##
## Aufgaben:
##   - Kamera: Zoomen & Verschieben (1 Welt-Einheit = 1 cm)
##   - Maus & Tastatur: Auswählen, Ziehen, Größe ändern, Drehen, Zeichnen, Pflanzen setzen
##   - Alles zeichnen (die Objekte selbst zeichnet ObjektZeichner)
##
## Der Canvas hält den Editor-Zustand (Werkzeug, Auswahl, offenes Beet).
## Jede Änderung daran meldet er mit zustand_geaendert – egal ob per Maus oder per Methode.
## Beim Ziehen schreibt er Position & Größe direkt ins Objekt und meldet geometrie_geaendert.

## Werkzeug, Auswahl oder Beet-Modus haben sich geändert.
signal zustand_geaendert()
## Ein Objekt oder eine Pflanze wurde verschoben/skaliert/gedreht. fertig = Maus losgelassen.
signal geometrie_geaendert(fertig: bool)
## Der Nutzer hat ein neues Objekt aufgezogen (wird vom Controller in den Plan übernommen).
signal objekt_erstellt(objekt: Dictionary)
## Der Nutzer hat ins Beet geklickt, um eine Pflanze zu setzen.
signal pflanze_platziert(beet_id: String, pflanze_id: String, lokal_pos: Vector2)
signal loeschen_angefordert()
signal cursor_cm_geaendert(pos_cm: Vector2)
signal zoom_geaendert(zoom_wert: float)
## Rechtsklick ohne Ziehen (nur PC): Ziel ist schon ausgewählt, der Controller zeigt das Menü
signal kontextmenue_angefordert(pos_bildschirm: Vector2)
## Auswahl wurde mit den Pfeiltasten verschoben (für Rückgängig zusammenfassen)
signal per_taste_verschoben()
## Finger lange auf einem Beet/Rasen gehalten (Handy-Ersatz für Rechtsklick): Bepflanzung planen
signal bepflanzung_angefordert(beet_id: String)

## GESTE = zwei Finger auf dem Touchscreen (zoomen und verschieben)
## FORM_ECKE = eine Ecke einer freien Form ziehen (Form-Modus)
enum Ziehen { NICHTS, ANSICHT, OBJEKT_BEWEGEN, OBJEKT_GROESSE, OBJEKT_DREHEN, FORM_ECKE, OBJEKT_ZEICHNEN, PFLANZE_BEWEGEN, GESTE }

const MIN_ZOOM: float = 0.25
const MAX_ZOOM: float = 8.0
const MIN_OBJEKT_CM: float = 10.0
const GRIFF_RADIUS_PX: float = 10.0
const ZIEH_SCHWELLE_PX: float = 4.0
## Finger sind ungenauer als die Maus: größere Griffe und erst ab mehr Bewegung "gezogen"
const GRIFF_RADIUS_TOUCH_PX: float = 24.0
const ZIEH_SCHWELLE_TOUCH_PX: float = 14.0
## So lange muss ein Finger ruhig auf einem Beet liegen, bis sich "Bepflanzung planen" öffnet
const LANG_DRUCK_SEK: float = 0.5
## Dreh-Griff: Punkt über der oberen Kante des ausgewählten Objekts (Abstand in Pixeln)
const GRIFF_DREHEN: String = "drehen"
const DREH_ABSTAND_PX: float = 30.0
const DREH_ABSTAND_TOUCH_PX: float = 52.0
## Beim Drehen rastet der Winkel in der Nähe von 15°-Schritten ein (Umschalt = frei drehen)
const DREH_RASTER_GRAD: float = 15.0
const DREH_MAGNET_GRAD: float = 4.0
## Form-Modus: Hover-Kennungen für Ecken- und Kanten-Griffe
const GRIFF_ECKE: String = "ecke"
const GRIFF_KANTE: String = "kante"

# Daten (vom Controller gesetzt)
var plan: GartenPlan = null
var datenbank: PflanzenDatenbank = null

# Editor-Zustand – lesen darf jeder, ändern bitte über die Methoden unten
var werkzeug: String = GartenObjektFactory.WERKZEUG_AUSWAHL
var aktive_pflanze_id: String = ""
## Gewählter Katalogeintrag, wenn das Werkzeug TYP_DEKO ist.
var aktive_deko_id: String = ""
var ausgewaehltes_objekt_id: String = ""
var aktives_beet_id: String = ""
var ausgewaehlte_pflanze_instanz_id: String = ""
## Form ändern: Ecken des ausgewählten Beets/Rasens/der Hütte ziehen, auf Kanten neue Ecken anlegen.
var form_modus: bool = false

# Ansichts-Optionen
var raster_snap_cm: float = 10.0
var zeige_raster: bool = true
var zeige_masse: bool = true
var zeige_abstaende: bool = true

## Pflanzen im offenen Beet, die eine Abstandsregel verletzen (instanz_id -> true). Wird beim Zeichnen ermittelt.
var _konflikte: Dictionary = {}
## Objekte, die auf der offenen Fläche liegen (lokale Rechtecke), z. B. Terrasse auf dem Rasen.
var _hindernisse: Array[Rect2] = []

# Kamera
var _cam_center: Vector2 = Vector2(400.0, 300.0)
var _cam_zoom: float = 1.15
var _ziel_center: Vector2 = Vector2(400.0, 300.0)
var _ziel_zoom: float = 1.15
var _kamera_animiert: bool = false

# Ziehen
var _ziehen: Ziehen = Ziehen.NICHTS
## Klick auf die bereits ausgewählte Pflanze: beim Loslassen ohne Ziehen wird sie abgewählt.
var _pflanze_war_ausgewaehlt: bool = false
## Pflanze, die gerade gezogen wird. Auf Touch wird sie dabei nicht ausgewählt: sonst klappt schon beim
## Aufsetzen des Fingers die Detail-Leiste mit dem Steckbrief auf. Ausgewählt wird dort erst per Tipp.
var _zieh_pflanze_id: String = ""
var _zieh_start_bildschirm: Vector2 = Vector2.ZERO
var _zieh_start_welt: Vector2 = Vector2.ZERO
var _zieh_start_pos: Vector2 = Vector2.ZERO
var _zieh_start_groesse: Vector2 = Vector2.ZERO
var _zieh_start_drehung: float = 0.0
var _zieh_start_form: Array = []
## Form-Modus: zuletzt angetippte Ecke (für "Ecke löschen") und Stand beim Beginn des Ziehens
var _form_ecke: int = -1
var _form_stand: Dictionary = {}
## Umschalt beim Drehen: ohne Einrasten
var _drehen_frei: bool = false
var _zieh_start_kamera: Vector2 = Vector2.ZERO
var _zieh_griff: String = ""
var _hat_bewegt: bool = false
var _neues_rechteck: Rect2 = Rect2()
## Was ein kurzer Tipp im Beet tun soll, wenn der Finger nicht gezogen hat (sonst wird nur die Ansicht verschoben):
## "" = nichts, "pflanzen", "abwaehlen", "verlassen"
var _tipp_aktion: String = ""
var _tipp_lokal: Vector2 = Vector2.ZERO

# Maus-Hover
var _maus_welt: Vector2 = Vector2.ZERO
var _maus_im_canvas: bool = false
var _hover_objekt_id: String = ""
var _hover_griff: String = ""
var _hover_pflanze_id: String = ""
var _leertaste_gedrueckt: bool = false

# Touch: Finger-Index -> Bildschirmposition, und Startwerte der Zwei-Finger-Geste
var _finger: Dictionary = {}
var _touch_modus: bool = false
var _geste_start_abstand: float = 1.0
var _geste_start_zoom: float = 1.0
var _geste_start_welt: Vector2 = Vector2.ZERO
## Pixel-Rahmen für Maßketten (gedrehte Beete); sonst Einheitsmatrix
var _masskette_basis: Transform2D = Transform2D.IDENTITY


func _ready() -> void:
	clip_contents = true
	focus_mode = Control.FOCUS_ALL
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	mouse_exited.connect(_on_mouse_exited)
	resized.connect(queue_redraw)


func _on_mouse_exited() -> void:
	_maus_im_canvas = false
	queue_redraw()


func _process(delta: float) -> void:
	if not _kamera_animiert:
		return
	var t: float = clampf(delta * 10.0, 0.0, 1.0)
	_cam_center = _cam_center.lerp(_ziel_center, t)
	_cam_zoom = lerpf(_cam_zoom, _ziel_zoom, t)
	if _cam_center.distance_to(_ziel_center) < 0.35 and absf(_cam_zoom - _ziel_zoom) < 0.004:
		_cam_center = _ziel_center
		_cam_zoom = _ziel_zoom
		_kamera_animiert = false
	zoom_geaendert.emit(_cam_zoom)
	queue_redraw()


# =====================================================================
#  ÖFFENTLICH: Zustand ändern
# =====================================================================

## auswahl_id: Pflanze beim Pflanz-Werkzeug, Katalogeintrag beim Deko-Werkzeug.
func setze_werkzeug(neues_werkzeug: String, auswahl_id: String = "") -> void:
	werkzeug = neues_werkzeug
	aktive_pflanze_id = auswahl_id if neues_werkzeug == GartenObjektFactory.WERKZEUG_PFLANZEN else ""
	aktive_deko_id = auswahl_id if neues_werkzeug == GartenObjektFactory.TYP_DEKO else ""
	_melde_zustand()


func waehle_objekt(objekt_id: String) -> void:
	if objekt_id != ausgewaehltes_objekt_id:
		form_modus = false
		_form_ecke = -1
	ausgewaehltes_objekt_id = objekt_id
	_melde_zustand()


## Form-Modus an/aus (nur für Objekte, deren Form man ändern kann).
func setze_form_modus(an: bool) -> void:
	var obj: Dictionary = finde_objekt(ausgewaehltes_objekt_id)
	form_modus = an and not obj.is_empty() and GartenObjektFactory.kann_form(String(obj.get("typ", "")))
	_form_ecke = -1
	_melde_zustand()


## Ist im Form-Modus eine Ecke gewählt, die man löschen darf (mehr als drei Ecken)?
func kann_ecke_loeschen() -> bool:
	var obj: Dictionary = finde_objekt(ausgewaehltes_objekt_id)
	return form_modus and _form_ecke >= 0 and GartenGeometrie.umriss_lokal(obj).size() > GartenGeometrie.MIN_ECKEN


func loesche_form_ecke() -> void:
	if not kann_ecke_loeschen():
		return
	var obj: Dictionary = finde_objekt(ausgewaehltes_objekt_id)
	var stand: Dictionary = GartenGeometrie.merke_stand(obj)
	var punkte: PackedVector2Array = (stand["form"] as PackedVector2Array).duplicate()
	punkte.remove_at(_form_ecke)
	if not GartenGeometrie.ist_gueltige_form(punkte):
		return
	GartenGeometrie.setze_form(obj, punkte, stand)
	_form_ecke = -1
	_klemme_pflanzen_auf_erde(obj)
	geometrie_geaendert.emit(true)
	_melde_zustand()


## Zurück zum Rechteck (das Rechteck um die bisherige Form).
func setze_rechteck() -> void:
	var obj: Dictionary = finde_objekt(ausgewaehltes_objekt_id)
	if obj.is_empty() or not obj.has("form"):
		return
	obj.erase("form")
	_form_ecke = -1
	geometrie_geaendert.emit(true)
	_melde_zustand()


func waehle_pflanze(instanz_id: String) -> void:
	ausgewaehlte_pflanze_instanz_id = instanz_id
	_melde_zustand()


## Neuer/geladener Plan: Auswahl zurücksetzen und Ansicht einpassen.
func setze_plan(neuer_plan: GartenPlan) -> void:
	plan = neuer_plan
	aktives_beet_id = ""
	ausgewaehltes_objekt_id = ""
	ausgewaehlte_pflanze_instanz_id = ""
	werkzeug = GartenObjektFactory.WERKZEUG_AUSWAHL
	aktive_pflanze_id = ""
	ansicht_einpassen(true)
	_melde_zustand()


func zoome_auf_beet(beet_id: String, animiert: bool = true) -> void:
	var beet: Dictionary = finde_objekt(beet_id)
	if beet.is_empty():
		return
	aktives_beet_id = beet_id
	ausgewaehltes_objekt_id = beet_id
	ausgewaehlte_pflanze_instanz_id = ""
	werkzeug = GartenObjektFactory.WERKZEUG_AUSWAHL
	aktive_deko_id = ""
	_zoome_auf_rechteck(GartenGeometrie.umschliessendes_rect(beet), 110.0, MIN_ZOOM, 5.2, animiert)
	_melde_zustand()


func verlasse_beet_modus(animiert: bool = true) -> void:
	if aktives_beet_id.is_empty():
		return
	aktives_beet_id = ""
	ausgewaehlte_pflanze_instanz_id = ""
	werkzeug = GartenObjektFactory.WERKZEUG_AUSWAHL
	aktive_pflanze_id = ""
	ansicht_einpassen(animiert)
	_melde_zustand()


## true, solange der Nutzer etwas zieht (Objekt, Griff, Pflanze, Ansicht oder Geste).
func zieht_gerade() -> bool:
	return _ziehen != Ziehen.NICHTS


func ist_beet_modus() -> bool:
	return not aktives_beet_id.is_empty()


func _melde_zustand() -> void:
	_aktualisiere_cursor()
	queue_redraw()
	zustand_geaendert.emit()


# =====================================================================
#  ÖFFENTLICH: Kamera
# =====================================================================

func ansicht_einpassen(animiert: bool = true) -> void:
	if plan == null:
		return
	_zoome_auf_rechteck(Rect2(Vector2.ZERO, Vector2(plan.breite_cm, plan.laenge_cm)), 90.0, MIN_ZOOM, 3.0, animiert)


func zoom_faktor(faktor: float) -> void:
	_setze_kamera(_ziel_center, clampf(_ziel_zoom * faktor, MIN_ZOOM, MAX_ZOOM), true)


func _zoome_auf_rechteck(r: Rect2, rand_px: float, min_z: float, max_z: float, animiert: bool) -> void:
	var platz: Vector2 = (size - Vector2(rand_px, rand_px) * 2.0).max(Vector2(120.0, 120.0))
	var zoom_x: float = platz.x / maxf(r.size.x, 40.0)
	var zoom_y: float = platz.y / maxf(r.size.y, 40.0)
	_setze_kamera(r.get_center(), clampf(minf(zoom_x, zoom_y), min_z, max_z), animiert)


func _setze_kamera(center: Vector2, zoom_wert: float, animiert: bool) -> void:
	_ziel_center = center
	_ziel_zoom = zoom_wert
	_kamera_animiert = animiert
	if not animiert:
		_cam_center = center
		_cam_zoom = zoom_wert
		zoom_geaendert.emit(_cam_zoom)
	queue_redraw()


# =====================================================================
#  Koordinaten & Suche
# =====================================================================

func welt_zu_bildschirm(w: Vector2) -> Vector2:
	return (w - _cam_center) * _cam_zoom + size * 0.5


func bildschirm_zu_welt(s: Vector2) -> Vector2:
	return (s - size * 0.5) / _cam_zoom + _cam_center


func finde_objekt(obj_id: String) -> Dictionary:
	var idx: int = finde_objekt_index(obj_id)
	return plan.objekte[idx] if idx >= 0 else {}


func finde_objekt_index(obj_id: String) -> int:
	if plan == null or obj_id.is_empty():
		return -1
	for i: int in range(plan.objekte.size()):
		if String(plan.objekte[i].get("id", "")) == obj_id:
			return i
	return -1


static func finde_pflanze_im_beet(beet: Dictionary, instanz_id: String) -> Dictionary:
	for p: Variant in beet.get("pflanzen", []):
		if p is Dictionary and String((p as Dictionary).get("instanz_id", "")) == instanz_id:
			return p as Dictionary
	return {}


func _fang(v: float) -> float:
	if raster_snap_cm <= 0.0:
		return roundf(v * 2.0) * 0.5
	return roundf(v / raster_snap_cm) * raster_snap_cm


func _fang_vec(v: Vector2) -> Vector2:
	return Vector2(_fang(v.x), _fang(v.y))


func _objekt_rect(obj: Dictionary) -> Rect2:
	return Rect2(obj.get("pos", Vector2.ZERO) as Vector2, obj.get("groesse", Vector2(50.0, 50.0)) as Vector2)


## Erdfläche des Beets in lokalen Koordinaten (ohne Rahmen), Rechteck oder freie Form.
func _beet_boden_lokal(beet: Dictionary) -> PackedVector2Array:
	return GartenGeometrie.boden_lokal(beet, GartenObjektFactory.beet_rahmen_cm(beet))


func _auf_beet_boden(beet: Dictionary, welt: Vector2) -> bool:
	return GartenGeometrie.liegt_innen(_beet_boden_lokal(beet), GartenGeometrie.zu_lokal(beet, welt))


func _pflanze_welt(beet: Dictionary, pflanze: Dictionary) -> Vector2:
	return GartenGeometrie.zu_welt(beet, pflanze.get("pos", Vector2.ZERO) as Vector2)


## Klemmt eine Pflanzenposition (lokal im Beet) auf die Erdfläche.
func _klemme_ins_beet(beet: Dictionary, lokal: Vector2) -> Vector2:
	var innen: PackedVector2Array = GartenGeometrie.boden_lokal(beet, GartenObjektFactory.beet_rahmen_cm(beet) + 4.0)
	if innen.size() < GartenGeometrie.MIN_ECKEN:
		# Sehr schmale Fläche: dann eben auf die Erde selbst
		innen = _beet_boden_lokal(beet)
	return GartenGeometrie.klemme_in(innen, lokal)


func _pflanze_eintrag(pflanze: Dictionary) -> PflanzeEintrag:
	if datenbank == null:
		return null
	return datenbank.finde_nach_id(String(pflanze.get("pflanze_id", "")))


static func _symbol_radius_cm(eintrag: PflanzeEintrag) -> float:
	if eintrag == null:
		return 10.0
	# Bäume und Sträucher bekommen größere Symbole, damit man sie auf dem Rasen sieht
	if eintrag.ist_gehoelz():
		return clampf(eintrag.wuchs_breite_cm * 0.16, 12.0, 60.0)
	return clampf(eintrag.pflanzabstand_cm() * 0.30, 4.0, 15.0)


# =====================================================================
#  Treffertests
# =====================================================================

func _treffer_objekt(p_welt: Vector2) -> String:
	if plan == null:
		return ""
	# Oberstes Objekt (zuletzt gezeichnet) zuerst
	for i: int in range(plan.objekte.size() - 1, -1, -1):
		var obj: Dictionary = plan.objekte[i]
		if GartenGeometrie.enthaelt(obj, p_welt):
			return String(obj.get("id", ""))
	return ""


func _griff_punkte_welt(obj: Dictionary) -> Dictionary:
	var r: Rect2 = _objekt_rect(obj)
	var h: Vector2 = r.size * 0.5
	var rot: float = _rotation_rad(obj)
	var lokal: Dictionary = {
		"tl": Vector2(-h.x, -h.y), "t": Vector2(0.0, -h.y), "tr": Vector2(h.x, -h.y),
		"r": Vector2(h.x, 0.0), "br": Vector2(h.x, h.y), "b": Vector2(0.0, h.y),
		"bl": Vector2(-h.x, h.y), "l": Vector2(-h.x, 0.0),
	}
	var welt: Dictionary = {}
	for key: String in lokal.keys():
		welt[key] = r.get_center() + (lokal[key] as Vector2).rotated(rot)
	return welt


## Dreh-Griff: über der Mitte der oberen Kante, mit festem Abstand in Pixeln (dreht mit dem Objekt).
func _dreh_griff_bildschirm(obj: Dictionary) -> Vector2:
	var oben: Vector2 = welt_zu_bildschirm(GartenGeometrie.zu_welt(obj, Vector2(GartenGeometrie.groesse(obj).x * 0.5, 0.0)))
	var abstand: float = DREH_ABSTAND_TOUCH_PX if _touch_modus or TouchAnpassung.aktiv else DREH_ABSTAND_PX
	return oben + Vector2(0.0, -abstand).rotated(_rotation_rad(obj))


## Form-Modus: Ecken und Kantenmitten in Bildschirmkoordinaten.
func _form_ecken_bildschirm(obj: Dictionary) -> PackedVector2Array:
	var ergebnis: PackedVector2Array = PackedVector2Array()
	for p: Vector2 in GartenGeometrie.umriss_welt(obj):
		ergebnis.append(welt_zu_bildschirm(p))
	return ergebnis


## Index der getroffenen Ecke (-1 = keine).
func _treffer_form_ecke(obj: Dictionary, pos_bildschirm: Vector2) -> int:
	var radius: float = GRIFF_RADIUS_TOUCH_PX if _touch_modus or TouchAnpassung.aktiv else GRIFF_RADIUS_PX + 2.0
	var ecken: PackedVector2Array = _form_ecken_bildschirm(obj)
	for i: int in ecken.size():
		if pos_bildschirm.distance_to(ecken[i]) <= radius:
			return i
	return -1


## Index der Kante, deren "+" (Mitte) getroffen wurde (-1 = keine). Kante k geht von Ecke k zu k+1.
func _treffer_form_kante(obj: Dictionary, pos_bildschirm: Vector2) -> int:
	var radius: float = GRIFF_RADIUS_TOUCH_PX if _touch_modus or TouchAnpassung.aktiv else GRIFF_RADIUS_PX
	var ecken: PackedVector2Array = _form_ecken_bildschirm(obj)
	if ecken.size() >= GartenGeometrie.MAX_ECKEN:
		return -1
	for k: int in ecken.size():
		var mitte: Vector2 = (ecken[k] + ecken[(k + 1) % ecken.size()]) * 0.5
		# Zu kurze Kanten bekommen kein "+", sonst liegt es auf den Ecken
		if ecken[k].distance_to(ecken[(k + 1) % ecken.size()]) < radius * 3.0:
			continue
		if pos_bildschirm.distance_to(mitte) <= radius:
			return k
	return -1


## Getroffener Griff: GRIFF_DREHEN, eine Ecke/Kante ("tl", "t", …) oder "".
func _treffer_griff(obj: Dictionary, pos_bildschirm: Vector2) -> String:
	if GartenObjektFactory.ist_gesperrt(obj):
		return ""
	var radius: float = GRIFF_RADIUS_TOUCH_PX if _touch_modus else GRIFF_RADIUS_PX
	if pos_bildschirm.distance_to(_dreh_griff_bildschirm(obj)) <= radius:
		return GRIFF_DREHEN
	var griffe: Dictionary = _griff_punkte_welt(obj)
	for key: String in griffe.keys():
		if pos_bildschirm.distance_to(welt_zu_bildschirm(griffe[key] as Vector2)) <= radius:
			return key
	return ""


func _treffer_pflanze(beet: Dictionary, p_welt: Vector2) -> String:
	var liste: Array = beet.get("pflanzen", [])
	var mindest_px: float = maxf(24.0, clampf(14.0 * _cam_zoom, 10.0, 34.0) + 6.0)
	for i: int in range(liste.size() - 1, -1, -1):
		var p: Dictionary = liste[i] as Dictionary
		var p_welt_pos: Vector2 = _pflanze_welt(beet, p)
		var treffer_px: float = maxf(mindest_px, _symbol_radius_cm(_pflanze_eintrag(p)) * _cam_zoom)
		if (p_welt_pos - p_welt).length() * _cam_zoom <= treffer_px:
			return String(p.get("instanz_id", ""))
	return ""


## Alle Objekte lassen sich drehen; Pflanzen in Beeten/Rasen drehen mit (lokale Koordinaten).
func _rotation_rad(obj: Dictionary) -> float:
	return GartenGeometrie.rotation_rad(obj)


# =====================================================================
#  EINGABE
# =====================================================================

func _gui_input(event: InputEvent) -> void:
	if plan == null:
		return
	if event is InputEventScreenTouch:
		_touch(event as InputEventScreenTouch)
		return
	if event is InputEventScreenDrag:
		_touch_ziehen(event as InputEventScreenDrag)
		return
	if event is InputEventMouse:
		# Vom Finger nachgemachte Mausereignisse haben die Emulations-Geräte-ID
		_touch_modus = event.device == InputEvent.DEVICE_ID_EMULATION
		# Während zwei Finger zoomen, die nachgemachte Maus des ersten Fingers ignorieren
		if _ziehen == Ziehen.GESTE or _finger.size() >= 2:
			accept_event()
			return
	if event is InputEventKey:
		_taste(event as InputEventKey)
	elif event is InputEventMouseButton:
		_maustaste(event as InputEventMouseButton)
	elif event is InputEventMouseMotion:
		_mausbewegung((event as InputEventMouseMotion).position)


# --- Touch: zwei Finger zoomen und verschieben die Ansicht ---
# Ein Finger wird von Godot als linke Maustaste nachgemacht und läuft über _maustaste.

func _touch(st: InputEventScreenTouch) -> void:
	accept_event()
	_touch_modus = true
	if st.pressed:
		_finger[st.index] = st.position
		if _finger.size() == 2:
			_starte_geste()
	else:
		_finger.erase(st.index)
		if _finger.is_empty() and _ziehen == Ziehen.GESTE:
			_ziehen = Ziehen.NICHTS
			queue_redraw()


func _touch_ziehen(sd: InputEventScreenDrag) -> void:
	accept_event()
	if not _finger.has(sd.index):
		return
	_finger[sd.index] = sd.position
	if _ziehen != Ziehen.GESTE or _finger.size() < 2:
		return
	var punkte: Array = _finger.values()
	var a: Vector2 = punkte[0]
	var b: Vector2 = punkte[1]
	var mitte: Vector2 = (a + b) * 0.5
	_cam_zoom = clampf(_geste_start_zoom * maxf(a.distance_to(b), 1.0) / _geste_start_abstand, MIN_ZOOM, MAX_ZOOM)
	# Der Weltpunkt, der zu Beginn zwischen den Fingern lag, bleibt zwischen den Fingern
	_cam_center += _geste_start_welt - bildschirm_zu_welt(mitte)
	_setze_kamera(_cam_center, _cam_zoom, false)


func _starte_geste() -> void:
	# Was der erste Finger angefangen hat, rückgängig machen: er wollte zoomen, nicht verschieben
	_brich_ziehen_ab()
	_ziehen = Ziehen.GESTE
	_kamera_animiert = false
	var punkte: Array = _finger.values()
	var a: Vector2 = punkte[0]
	var b: Vector2 = punkte[1]
	_geste_start_abstand = maxf(a.distance_to(b), 1.0)
	_geste_start_zoom = _cam_zoom
	_geste_start_welt = bildschirm_zu_welt((a + b) * 0.5)


func _brich_ziehen_ab() -> void:
	match _ziehen:
		Ziehen.OBJEKT_BEWEGEN, Ziehen.OBJEKT_GROESSE, Ziehen.OBJEKT_DREHEN:
			var obj: Dictionary = finde_objekt(ausgewaehltes_objekt_id)
			if not obj.is_empty():
				obj["pos"] = _zieh_start_pos
				obj["groesse"] = _zieh_start_groesse
				obj["rotation_deg"] = _zieh_start_drehung
				if not _zieh_start_form.is_empty():
					obj["form"] = _zieh_start_form.duplicate()
				geometrie_geaendert.emit(false)
		Ziehen.FORM_ECKE:
			var form_obj: Dictionary = finde_objekt(ausgewaehltes_objekt_id)
			if not form_obj.is_empty() and not _form_stand.is_empty():
				GartenGeometrie.setze_form(form_obj, _form_stand["form"] as PackedVector2Array, _form_stand)
				geometrie_geaendert.emit(false)
			_form_stand = {}
		Ziehen.PFLANZE_BEWEGEN:
			var pflanze: Dictionary = finde_pflanze_im_beet(finde_objekt(aktives_beet_id), _zieh_pflanze_id)
			if not pflanze.is_empty():
				pflanze["pos"] = _zieh_start_pos
				geometrie_geaendert.emit(false)
			_zieh_pflanze_id = ""
		Ziehen.OBJEKT_ZEICHNEN:
			_neues_rechteck = Rect2()
	_tipp_aktion = ""
	_ziehen = Ziehen.NICHTS
	queue_redraw()


func _taste(ke: InputEventKey) -> void:
	if ke.keycode == KEY_SPACE:
		_leertaste_gedrueckt = ke.pressed
		_aktualisiere_cursor()
		return
	if ke.pressed and _pfeil_richtung(ke.keycode) != Vector2.ZERO:
		if _verschiebe_per_taste(_pfeil_richtung(ke.keycode), ke.shift_pressed):
			accept_event()
		return
	if not ke.pressed or ke.echo:
		return
	match ke.keycode:
		KEY_ESCAPE:
			_escape()
		KEY_DELETE, KEY_BACKSPACE:
			loeschen_angefordert.emit()


static func _pfeil_richtung(taste: Key) -> Vector2:
	match taste:
		KEY_LEFT:
			return Vector2.LEFT
		KEY_RIGHT:
			return Vector2.RIGHT
		KEY_UP:
			return Vector2.UP
		KEY_DOWN:
			return Vector2.DOWN
	return Vector2.ZERO


## Pfeiltasten verschieben die Auswahl (im Beet die Pflanze) um einen Fang-Schritt,
## mit Umschalt fein um 1 cm. false, wenn nichts ausgewählt ist (dann darf der Fokus wandern).
func _verschiebe_per_taste(richtung: Vector2, fein: bool) -> bool:
	if _ziehen != Ziehen.NICHTS:
		return true
	var schritt: float = 1.0 if fein or raster_snap_cm <= 0.0 else raster_snap_cm
	if ist_beet_modus():
		var beet: Dictionary = finde_objekt(aktives_beet_id)
		var pflanze: Dictionary = finde_pflanze_im_beet(beet, ausgewaehlte_pflanze_instanz_id)
		if pflanze.is_empty():
			return false
		# Pfeil nach oben = auf dem Bildschirm nach oben, auch im gedrehten Beet
		var lokal_richtung: Vector2 = GartenGeometrie.richtung_zu_lokal(beet, richtung)
		pflanze["pos"] = _klemme_ins_beet(beet, (pflanze.get("pos", Vector2.ZERO) as Vector2) + lokal_richtung * schritt)
	else:
		var obj: Dictionary = finde_objekt(ausgewaehltes_objekt_id)
		if obj.is_empty() or GartenObjektFactory.ist_gesperrt(obj):
			return false
		obj["pos"] = (obj.get("pos", Vector2.ZERO) as Vector2) + richtung * schritt
	geometrie_geaendert.emit(false)
	per_taste_verschoben.emit()
	queue_redraw()
	return true


## Esc geht immer einen Schritt zurück: Pflanz-Werkzeug -> Beet schließen -> Zeichenwerkzeug aus.
func _escape() -> void:
	if form_modus:
		setze_form_modus(false)
	elif ist_beet_modus() and not aktive_pflanze_id.is_empty():
		setze_werkzeug(GartenObjektFactory.WERKZEUG_AUSWAHL)
	elif ist_beet_modus():
		verlasse_beet_modus(true)
	elif werkzeug != GartenObjektFactory.WERKZEUG_AUSWAHL:
		setze_werkzeug(GartenObjektFactory.WERKZEUG_AUSWAHL)


func _maustaste(mb: InputEventMouseButton) -> void:
	accept_event()
	if mb.pressed and (mb.button_index == MOUSE_BUTTON_WHEEL_UP or mb.button_index == MOUSE_BUTTON_WHEEL_DOWN):
		_zoome_an_maus(mb.position, 1.16 if mb.button_index == MOUSE_BUTTON_WHEEL_UP else 1.0 / 1.16)
		return

	var ist_pan_taste: bool = mb.button_index == MOUSE_BUTTON_MIDDLE or mb.button_index == MOUSE_BUTTON_RIGHT \
		or (mb.button_index == MOUSE_BUTTON_LEFT and _leertaste_gedrueckt)
	if ist_pan_taste:
		if mb.pressed:
			_starte_ansicht_ziehen(mb.position)
			_hat_bewegt = false
		elif _ziehen == Ziehen.ANSICHT:
			_ziehen = Ziehen.NICHTS
			# Rechtsklick ohne Ziehen: Kontextmenü statt Ansicht verschieben
			if mb.button_index == MOUSE_BUTTON_RIGHT and not _hat_bewegt and not _touch_modus:
				_oeffne_kontextmenue(mb.position)
		_aktualisiere_cursor()
		return

	if mb.button_index != MOUSE_BUTTON_LEFT:
		return
	# Doppelklick auf eine Rasenfläche öffnet sie zum Bepflanzen
	# (ein einfacher Klick wählt sie nur aus, damit man Dinge darauf noch anklicken kann)
	if mb.pressed and mb.double_click and not ist_beet_modus() and werkzeug == GartenObjektFactory.WERKZEUG_AUSWAHL:
		var treffer: Dictionary = finde_objekt(_treffer_objekt(bildschirm_zu_welt(mb.position)))
		if String(treffer.get("typ", "")) == GartenObjektFactory.TYP_GRUENFLAECHE:
			_ziehen = Ziehen.NICHTS
			zoome_auf_beet(String(treffer.get("id", "")), true)
			return
	if mb.pressed:
		grab_focus()
		_linksklick(mb.position, mb.shift_pressed)
	else:
		_loslassen(mb.position, mb.shift_pressed)


# --- Langes Drücken (Finger): öffnet "Bepflanzung planen" für das Beet unter dem Finger ---

var _lang_druck_nummer: int = 0


func _starte_lang_druck() -> void:
	_lang_druck_nummer += 1
	var nummer: int = _lang_druck_nummer
	get_tree().create_timer(LANG_DRUCK_SEK).timeout.connect(_pruefe_lang_druck.bind(nummer))


func _pruefe_lang_druck(nummer: int) -> void:
	# Nur derselbe Druck, der Finger liegt noch und hat sich nicht bewegt
	if nummer != _lang_druck_nummer or _hat_bewegt or _finger.size() > 1:
		return
	if _ziehen == Ziehen.NICHTS or _ziehen == Ziehen.GESTE:
		return
	var beet_id: String = beet_unter(_zieh_start_welt)
	if beet_id.is_empty():
		return
	# Was der Druck angefangen hat (Ansicht ziehen, Objekt bewegen, Tipp-Aktion), verwerfen
	_brich_ziehen_ab()
	bepflanzung_angefordert.emit(beet_id)


## Bepflanzbare Fläche an pos_welt: im Beet-Modus das offene Beet (aber nicht auf einer Pflanze),
## in der Übersicht das oberste Beet bzw. der oberste Rasen.
func beet_unter(pos_welt: Vector2) -> String:
	if ist_beet_modus():
		var beet: Dictionary = finde_objekt(aktives_beet_id)
		if GartenGeometrie.enthaelt(beet, pos_welt) and _treffer_pflanze(beet, pos_welt).is_empty():
			return aktives_beet_id
		return ""
	var treffer_id: String = _treffer_objekt(pos_welt)
	if GartenObjektFactory.ist_bepflanzbar(String(finde_objekt(treffer_id).get("typ", ""))):
		return treffer_id
	return ""


## Wählt aus, was unter der Maus liegt (wie ein Linksklick, aber ohne Beet zu öffnen), und meldet das Menü an.
func _oeffne_kontextmenue(pos_bildschirm: Vector2) -> void:
	var pos_welt: Vector2 = bildschirm_zu_welt(pos_bildschirm)
	if werkzeug != GartenObjektFactory.WERKZEUG_AUSWAHL and werkzeug != GartenObjektFactory.WERKZEUG_PFLANZEN:
		setze_werkzeug(GartenObjektFactory.WERKZEUG_AUSWAHL)
	if ist_beet_modus():
		var beet: Dictionary = finde_objekt(aktives_beet_id)
		var pflanze_id: String = _treffer_pflanze(beet, pos_welt)
		if pflanze_id != ausgewaehlte_pflanze_instanz_id:
			waehle_pflanze(pflanze_id)
	else:
		var treffer_id: String = _treffer_objekt(pos_welt)
		if treffer_id != ausgewaehltes_objekt_id:
			waehle_objekt(treffer_id)
	kontextmenue_angefordert.emit(pos_bildschirm)


func _zoome_an_maus(pos_bildschirm: Vector2, faktor: float) -> void:
	var welt_vorher: Vector2 = bildschirm_zu_welt(pos_bildschirm)
	_cam_zoom = clampf(_cam_zoom * faktor, MIN_ZOOM, MAX_ZOOM)
	_cam_center += welt_vorher - bildschirm_zu_welt(pos_bildschirm)
	_setze_kamera(_cam_center, _cam_zoom, false)


func _starte_ansicht_ziehen(pos_bildschirm: Vector2) -> void:
	_ziehen = Ziehen.ANSICHT
	_zieh_start_bildschirm = pos_bildschirm
	_zieh_start_kamera = _cam_center
	_kamera_animiert = false
	grab_focus()


func _linksklick(pos_bildschirm: Vector2, shift: bool) -> void:
	_drehen_frei = shift
	_zieh_start_bildschirm = pos_bildschirm
	_zieh_start_welt = bildschirm_zu_welt(pos_bildschirm)
	_hat_bewegt = false
	if _touch_modus:
		_starte_lang_druck()
	if ist_beet_modus():
		_linksklick_im_beet(_zieh_start_welt, shift)
	else:
		_linksklick_in_uebersicht(pos_bildschirm, _zieh_start_welt)


func _linksklick_im_beet(pos_welt: Vector2, shift: bool) -> void:
	var beet: Dictionary = finde_objekt(aktives_beet_id)
	if beet.is_empty():
		verlasse_beet_modus(true)
		return

	# 1. Pflanz-Werkzeug aktiv: beim Loslassen ohne Ziehen Pflanze setzen (Klicks daneben werden ignoriert),
	#    mit Ziehen die Ansicht verschieben
	if werkzeug == GartenObjektFactory.WERKZEUG_PFLANZEN and not aktive_pflanze_id.is_empty():
		_starte_tipp_oder_verschieben("")
		if _auf_beet_boden(beet, pos_welt):
			_tipp_aktion = "pflanzen"
			_tipp_lokal = _klemme_ins_beet(beet, _fang_vec(GartenGeometrie.zu_lokal(beet, pos_welt)))
		return

	# 2. Auf eine Pflanze geklickt: Ziehen vorbereiten. Maus: sofort auswählen; Finger: erst beim
	#    Loslassen ohne Bewegung (Tipp), damit Verschieben nicht den Steckbrief öffnet.
	#    Nochmal auf dieselbe Pflanze tippen/klicken wählt sie ab (siehe _loslassen).
	var inst_id: String = _treffer_pflanze(beet, pos_welt)
	if not inst_id.is_empty():
		_pflanze_war_ausgewaehlt = inst_id == ausgewaehlte_pflanze_instanz_id
		_ziehen = Ziehen.PFLANZE_BEWEGEN
		_zieh_pflanze_id = inst_id
		_zieh_start_pos = finde_pflanze_im_beet(beet, inst_id).get("pos", Vector2.ZERO) as Vector2
		if not TouchAnpassung.aktiv:
			waehle_pflanze(inst_id)
		return

	# 3. Leere Stelle im Beet: Tipp hebt die Pflanzenauswahl auf, Ziehen verschiebt die Ansicht
	if GartenGeometrie.enthaelt(beet, pos_welt):
		_starte_tipp_oder_verschieben("abwaehlen")
		return

	# 4. Außerhalb des Beets: Tipp geht zurück zur Übersicht, Ziehen verschiebt die Ansicht
	_starte_tipp_oder_verschieben("" if shift else "verlassen")


## Ziehen verschiebt die Ansicht (auch mit einem Finger), ein kurzer Tipp führt beim Loslassen "aktion" aus.
func _starte_tipp_oder_verschieben(aktion: String) -> void:
	var start: Vector2 = _zieh_start_bildschirm
	_starte_ansicht_ziehen(start)
	_tipp_aktion = aktion


func _linksklick_in_uebersicht(pos_bildschirm: Vector2, pos_welt: Vector2) -> void:
	# 1. Zeichenwerkzeug aktiv: neues Objekt aufziehen
	if werkzeug != GartenObjektFactory.WERKZEUG_AUSWAHL and werkzeug != GartenObjektFactory.WERKZEUG_PFLANZEN:
		_ziehen = Ziehen.OBJEKT_ZEICHNEN
		_neues_rechteck = Rect2(_fang_vec(pos_welt), Vector2.ZERO)
		queue_redraw()
		return

	# 2. Griff des ausgewählten Objekts: im Form-Modus Ecken ziehen / neue Ecke, sonst drehen oder Größe ändern
	var auswahl: Dictionary = finde_objekt(ausgewaehltes_objekt_id)
	if form_modus and not auswahl.is_empty():
		var ecke: int = _treffer_form_ecke(auswahl, pos_bildschirm)
		if ecke < 0:
			var kante: int = _treffer_form_kante(auswahl, pos_bildschirm)
			if kante >= 0:
				ecke = _fuege_form_ecke_ein(auswahl, kante)
		if ecke >= 0:
			_ziehen = Ziehen.FORM_ECKE
			_form_ecke = ecke
			_form_stand = GartenGeometrie.merke_stand(auswahl)
			_melde_zustand()
			return
	elif not auswahl.is_empty():
		_zieh_griff = _treffer_griff(auswahl, pos_bildschirm)
		if _zieh_griff == GRIFF_DREHEN:
			_ziehen = Ziehen.OBJEKT_DREHEN
			_merke_startgeometrie(auswahl)
			return
		if not _zieh_griff.is_empty():
			_ziehen = Ziehen.OBJEKT_GROESSE
			_merke_startgeometrie(auswahl)
			return

	# 3. Objekt getroffen: auswählen und Verschieben vorbereiten.
	#    Gesperrte Objekte (z. B. Rasen) nur auswählen – Ziehen verschiebt dann die ganze Ansicht.
	var treffer_id: String = _treffer_objekt(pos_welt)
	if not treffer_id.is_empty() and GartenObjektFactory.ist_gesperrt(finde_objekt(treffer_id)):
		_starte_ansicht_ziehen(pos_bildschirm)
		_hat_bewegt = false
		waehle_objekt(treffer_id)
		return
	if not treffer_id.is_empty():
		_ziehen = Ziehen.OBJEKT_BEWEGEN
		_merke_startgeometrie(finde_objekt(treffer_id))
		waehle_objekt(treffer_id)
		return

	# 4. Leere Fläche: Auswahl aufheben, Ansicht verschieben
	_starte_ansicht_ziehen(pos_bildschirm)
	if not ausgewaehltes_objekt_id.is_empty():
		waehle_objekt("")


## Nach dem Ändern der Form: Pflanzen, die jetzt neben der Erde stehen, an den nächsten Platz auf der Erde.
func _klemme_pflanzen_auf_erde(obj: Dictionary) -> void:
	if obj.is_empty() or not GartenObjektFactory.ist_bepflanzbar(String(obj.get("typ", ""))):
		return
	var boden: PackedVector2Array = _beet_boden_lokal(obj)
	for p: Variant in obj.get("pflanzen", []):
		var pflanze: Dictionary = p as Dictionary
		var pos: Vector2 = pflanze.get("pos", Vector2.ZERO) as Vector2
		if not GartenGeometrie.liegt_innen(boden, pos):
			pflanze["pos"] = _klemme_ins_beet(obj, pos)


## Neue Ecke in der Mitte von Kante k; gibt ihren Index zurück.
func _fuege_form_ecke_ein(obj: Dictionary, k: int) -> int:
	var stand: Dictionary = GartenGeometrie.merke_stand(obj)
	var punkte: PackedVector2Array = (stand["form"] as PackedVector2Array).duplicate()
	var neu: Vector2 = (punkte[k] + punkte[(k + 1) % punkte.size()]) * 0.5
	punkte.insert(k + 1, neu)
	GartenGeometrie.setze_form(obj, punkte, stand)
	geometrie_geaendert.emit(false)
	return k + 1


## Ecke ziehen: Mausposition im Rahmen vom Beginn des Ziehens (mit Fang), Form danach neu einpassen.
## Würden sich Kanten kreuzen, bleibt die Ecke stehen.
func _ziehe_form_ecke() -> void:
	var obj: Dictionary = finde_objekt(ausgewaehltes_objekt_id)
	if obj.is_empty() or _form_stand.is_empty() or not _hat_bewegt:
		return
	var punkte: PackedVector2Array = (_form_stand["form"] as PackedVector2Array).duplicate()
	if _form_ecke < 0 or _form_ecke >= punkte.size():
		return
	punkte[_form_ecke] = _fang_vec(GartenGeometrie.zu_lokal(_form_stand, _maus_welt))
	if not GartenGeometrie.ist_gueltige_form(punkte):
		return
	GartenGeometrie.setze_form(obj, punkte, _form_stand)
	geometrie_geaendert.emit(false)


func _merke_startgeometrie(obj: Dictionary) -> void:
	_zieh_start_pos = obj.get("pos", Vector2.ZERO) as Vector2
	_zieh_start_groesse = obj.get("groesse", Vector2(50.0, 50.0)) as Vector2
	_zieh_start_drehung = float(obj.get("rotation_deg", 0.0))
	_zieh_start_form = (obj.get("form", []) as Array).duplicate() if GartenGeometrie.hat_form(obj) else []


func _mausbewegung(pos_bildschirm: Vector2) -> void:
	_maus_im_canvas = true
	_maus_welt = bildschirm_zu_welt(pos_bildschirm)
	cursor_cm_geaendert.emit(_maus_welt)
	if pos_bildschirm.distance_to(_zieh_start_bildschirm) > (ZIEH_SCHWELLE_TOUCH_PX if _touch_modus else ZIEH_SCHWELLE_PX):
		_hat_bewegt = true

	match _ziehen:
		Ziehen.ANSICHT:
			_cam_center = _zieh_start_kamera - (pos_bildschirm - _zieh_start_bildschirm) / _cam_zoom
			_ziel_center = _cam_center
		Ziehen.OBJEKT_BEWEGEN:
			_ziehe_objekt()
		Ziehen.OBJEKT_GROESSE:
			_ziehe_griff()
		Ziehen.OBJEKT_DREHEN:
			_ziehe_drehung()
		Ziehen.FORM_ECKE:
			_ziehe_form_ecke()
		Ziehen.OBJEKT_ZEICHNEN:
			var a: Vector2 = _fang_vec(_zieh_start_welt)
			var b: Vector2 = _fang_vec(_maus_welt)
			_neues_rechteck = Rect2(a.min(b), (b - a).abs())
		Ziehen.PFLANZE_BEWEGEN:
			_ziehe_pflanze()
		Ziehen.NICHTS:
			_aktualisiere_hover(pos_bildschirm)
	queue_redraw()


func _ziehe_objekt() -> void:
	var obj: Dictionary = finde_objekt(ausgewaehltes_objekt_id)
	if obj.is_empty() or not _hat_bewegt:
		return
	obj["pos"] = _fang_vec(_zieh_start_pos + _maus_welt - _zieh_start_welt)
	geometrie_geaendert.emit(false)


func _ziehe_griff() -> void:
	var obj: Dictionary = finde_objekt(ausgewaehltes_objekt_id)
	if obj.is_empty():
		return
	_hat_bewegt = true
	# Mausweg in die (evtl. gedrehte) Objekt-Ausrichtung umrechnen
	var weg: Vector2 = (_maus_welt - _zieh_start_welt).rotated(-_rotation_rad(obj))
	var pos_neu: Vector2 = _zieh_start_pos
	var gr_neu: Vector2 = _zieh_start_groesse

	if _zieh_griff.contains("l"):
		var rechts: float = _zieh_start_pos.x + _zieh_start_groesse.x
		pos_neu.x = minf(_fang(_zieh_start_pos.x + weg.x), rechts - MIN_OBJEKT_CM)
		gr_neu.x = rechts - pos_neu.x
	elif _zieh_griff.contains("r"):
		gr_neu.x = maxf(_fang(_zieh_start_groesse.x + weg.x), MIN_OBJEKT_CM)

	if _zieh_griff.contains("t"):
		var unten: float = _zieh_start_pos.y + _zieh_start_groesse.y
		pos_neu.y = minf(_fang(_zieh_start_pos.y + weg.y), unten - MIN_OBJEKT_CM)
		gr_neu.y = unten - pos_neu.y
	elif _zieh_griff.contains("b"):
		gr_neu.y = maxf(_fang(_zieh_start_groesse.y + weg.y), MIN_OBJEKT_CM)

	# Gedrehte Objekte: die gegenüberliegende Kante bleibt in der Welt stehen. Dazu die neue Mitte
	# aus dem ungedrehten Rahmen zurück in die Welt drehen.
	var mitte_lokal: Vector2 = (pos_neu - _zieh_start_pos) + gr_neu * 0.5 - _zieh_start_groesse * 0.5
	var mitte_welt: Vector2 = _zieh_start_pos + _zieh_start_groesse * 0.5 + mitte_lokal.rotated(_rotation_rad(obj))
	obj["pos"] = mitte_welt - gr_neu * 0.5
	obj["groesse"] = gr_neu
	# Freie Form mitstrecken
	GartenGeometrie.strecke_form(obj, _zieh_start_form, _zieh_start_groesse, gr_neu)
	geometrie_geaendert.emit(false)


## Dreh-Griff ziehen: Winkel von der Objektmitte zur Maus, rastet nahe 15°-Schritten ein.
func _ziehe_drehung() -> void:
	var obj: Dictionary = finde_objekt(ausgewaehltes_objekt_id)
	if obj.is_empty():
		return
	_hat_bewegt = true
	var richtung: Vector2 = _maus_welt - GartenGeometrie.mitte(obj)
	if richtung.length() < 0.5:
		return
	# Der Griff sitzt oben (−90°), deshalb +90°
	var grad: float = roundf(rad_to_deg(richtung.angle()) + 90.0)
	if not _drehen_frei:
		var raster: float = roundf(grad / DREH_RASTER_GRAD) * DREH_RASTER_GRAD
		if absf(grad - raster) <= DREH_MAGNET_GRAD:
			grad = raster
	obj["rotation_deg"] = GartenGeometrie.normiere_grad(grad)
	geometrie_geaendert.emit(false)


func _ziehe_pflanze() -> void:
	var beet: Dictionary = finde_objekt(aktives_beet_id)
	var pflanze: Dictionary = finde_pflanze_im_beet(beet, _zieh_pflanze_id)
	if pflanze.is_empty() or not _hat_bewegt:
		return
	var weg: Vector2 = GartenGeometrie.richtung_zu_lokal(beet, _maus_welt - _zieh_start_welt)
	pflanze["pos"] = _klemme_ins_beet(beet, _fang_vec(_zieh_start_pos + weg))
	geometrie_geaendert.emit(false)


func _loslassen(pos_bildschirm: Vector2, shift: bool) -> void:
	var war: Ziehen = _ziehen
	_ziehen = Ziehen.NICHTS
	var tipp: String = _tipp_aktion
	_tipp_aktion = ""
	match war:
		Ziehen.ANSICHT:
			if not _hat_bewegt:
				_fuehre_tipp_aus(tipp)
		Ziehen.OBJEKT_ZEICHNEN:
			_beende_zeichnen(bildschirm_zu_welt(pos_bildschirm))
		Ziehen.OBJEKT_BEWEGEN:
			if _hat_bewegt:
				geometrie_geaendert.emit(true)
			elif not shift and String(finde_objekt(ausgewaehltes_objekt_id).get("typ", "")) == GartenObjektFactory.TYP_PFLANZBEET:
				# Kurzer Klick auf ein Beet öffnet es
				zoome_auf_beet(ausgewaehltes_objekt_id, true)
		Ziehen.OBJEKT_GROESSE, Ziehen.OBJEKT_DREHEN:
			if _hat_bewegt:
				geometrie_geaendert.emit(true)
		Ziehen.FORM_ECKE:
			# Auch eine neu angelegte Ecke (ohne Ziehen) ist eine Änderung
			_klemme_pflanzen_auf_erde(finde_objekt(ausgewaehltes_objekt_id))
			geometrie_geaendert.emit(true)
			_form_stand = {}
		Ziehen.PFLANZE_BEWEGEN:
			if _hat_bewegt:
				geometrie_geaendert.emit(true)
			elif _pflanze_war_ausgewaehlt:
				waehle_pflanze("")
			elif TouchAnpassung.aktiv:
				# Tipp ohne Ziehen: jetzt erst auswählen (zeigt den Steckbrief)
				waehle_pflanze(_zieh_pflanze_id)
			_zieh_pflanze_id = ""
	_aktualisiere_cursor()
	queue_redraw()


func _fuehre_tipp_aus(tipp: String) -> void:
	match tipp:
		"pflanzen":
			if not aktive_pflanze_id.is_empty():
				pflanze_platziert.emit(aktives_beet_id, aktive_pflanze_id, _tipp_lokal)
		"abwaehlen":
			waehle_pflanze("")
		"verlassen":
			verlasse_beet_modus(true)


func _beende_zeichnen(pos_welt: Vector2) -> void:
	var pos: Vector2 = _neues_rechteck.position
	var gr: Vector2 = _neues_rechteck.size
	var deko: DekoEintrag = _aktive_deko()
	# Nur geklickt (oder winzig gezogen): Standardgröße um den Mauszeiger
	if not _hat_bewegt or gr.x < MIN_OBJEKT_CM or gr.y < MIN_OBJEKT_CM:
		gr = _standard_groesse_werkzeug()
		pos = _fang_vec(pos_welt - gr * 0.5)
	_neues_rechteck = Rect2()
	if werkzeug == GartenObjektFactory.TYP_DEKO:
		if deko != null:
			objekt_erstellt.emit(GartenObjektFactory.erstelle_deko(deko, pos, gr))
		return
	objekt_erstellt.emit(GartenObjektFactory.erstelle_objekt(werkzeug, pos, gr))


func _aktive_deko() -> DekoEintrag:
	if werkzeug != GartenObjektFactory.TYP_DEKO or datenbank == null:
		return null
	return datenbank.finde_deko(aktive_deko_id)


func _standard_groesse_werkzeug() -> Vector2:
	var deko: DekoEintrag = _aktive_deko()
	if deko != null:
		return Vector2(deko.breite_cm, deko.tiefe_cm)
	return GartenObjektFactory.standard_groesse(werkzeug)


func _aktualisiere_hover(pos_bildschirm: Vector2) -> void:
	_hover_griff = ""
	_hover_objekt_id = ""
	_hover_pflanze_id = ""
	if ist_beet_modus():
		_hover_pflanze_id = _treffer_pflanze(finde_objekt(aktives_beet_id), _maus_welt)
	else:
		var auswahl: Dictionary = finde_objekt(ausgewaehltes_objekt_id)
		if form_modus and not auswahl.is_empty():
			if _treffer_form_ecke(auswahl, pos_bildschirm) >= 0:
				_hover_griff = GRIFF_ECKE
			elif _treffer_form_kante(auswahl, pos_bildschirm) >= 0:
				_hover_griff = GRIFF_KANTE
		elif not auswahl.is_empty():
			_hover_griff = _treffer_griff(auswahl, pos_bildschirm)
		if _hover_griff.is_empty():
			_hover_objekt_id = _treffer_objekt(_maus_welt)
	_aktualisiere_cursor()


func _aktualisiere_cursor() -> void:
	mouse_default_cursor_shape = _passender_cursor()


func _passender_cursor() -> CursorShape:
	if _ziehen == Ziehen.ANSICHT or _leertaste_gedrueckt:
		return Control.CURSOR_MOVE
	if ist_beet_modus():
		if werkzeug == GartenObjektFactory.WERKZEUG_PFLANZEN and not aktive_pflanze_id.is_empty():
			return Control.CURSOR_CROSS
		return Control.CURSOR_POINTING_HAND if not _hover_pflanze_id.is_empty() else Control.CURSOR_ARROW
	if werkzeug != GartenObjektFactory.WERKZEUG_AUSWAHL:
		return Control.CURSOR_CROSS
	match _hover_griff:
		GRIFF_DREHEN:
			return Control.CURSOR_DRAG
		GRIFF_ECKE:
			return Control.CURSOR_MOVE
		GRIFF_KANTE:
			return Control.CURSOR_CROSS
		"tl", "br":
			return Control.CURSOR_FDIAGSIZE
		"tr", "bl":
			return Control.CURSOR_BDIAGSIZE
		"t", "b":
			return Control.CURSOR_VSIZE
		"l", "r":
			return Control.CURSOR_HSIZE
	if not _hover_objekt_id.is_empty() and GartenObjektFactory.ist_gesperrt(finde_objekt(_hover_objekt_id)):
		return Control.CURSOR_ARROW
	return Control.CURSOR_POINTING_HAND if not _hover_objekt_id.is_empty() else Control.CURSOR_ARROW


# =====================================================================
#  ZEICHNEN – Ablauf
# =====================================================================

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), GartenTheme.canvas_bg(), true)
	_zeichne_hintergrund_punkte()
	if plan == null:
		return

	# --- Welt-Koordinaten (cm) ---
	_setze_welt_transform()
	_zeichne_grundstueck()
	for obj: Dictionary in plan.objekte:
		var obj_id: String = String(obj.get("id", ""))
		if obj_id == aktives_beet_id:
			continue
		var hover: bool = not ist_beet_modus() and obj_id == _hover_objekt_id
		_zeichne_objekt(obj, 0.34 if ist_beet_modus() else 1.0, hover)

	var beet: Dictionary = finde_objekt(aktives_beet_id)
	var analyse: Dictionary = {}
	if not beet.is_empty():
		analyse = MischkulturService.analysiere_beet_nachbarn(beet, ausgewaehlte_pflanze_instanz_id, datenbank)
		_hindernisse = BeetSortierer.hindernisse_fuer(plan, beet)
		_konflikte = BeetSortierer.finde_konflikte(beet, datenbank, _hindernisse)
		_zeichne_beet_fokus(beet)
		_zeichne_hindernisse(beet)
		_zeichne_beet_pflanzen(beet, analyse)
		_zeichne_pflanz_vorschau(beet)

	# --- Bildschirm-Koordinaten (Pixel) für scharfe Texte & Griffe ---
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if beet.is_empty():
		_zeichne_objekt_namen()
		if zeige_masse:
			_zeichne_garten_massketten()
		_zeichne_auswahl(finde_objekt(ausgewaehltes_objekt_id))
		_zeichne_beet_klick_hinweis()
		_zeichne_neues_objekt_vorschau()
	else:
		_zeichne_pflanzen_beschriftung(beet, analyse)
		if zeige_masse:
			_zeichne_beet_massketten(beet)


func _setze_welt_transform() -> void:
	draw_set_transform(size * 0.5 - _cam_center * _cam_zoom, 0.0, Vector2(_cam_zoom, _cam_zoom))


## Zeichnen in lokalen Koordinaten eines Objekts (0,0 = linke obere Ecke, gedreht wie das Objekt).
func _setze_objekt_transform(obj: Dictionary) -> void:
	var xf: Transform2D = Transform2D(_rotation_rad(obj), GartenGeometrie.mitte(obj))
	xf = xf * Transform2D(0.0, -GartenGeometrie.groesse(obj) * 0.5)
	var welt: Transform2D = Transform2D(0.0, Vector2(_cam_zoom, _cam_zoom), 0.0, size * 0.5 - _cam_center * _cam_zoom)
	draw_set_transform_matrix(welt * xf)


## Linienbreite in Welt-Einheiten, die unabhängig vom Zoom etwa so viele Pixel breit ist.
func _px(pixel: float) -> float:
	return pixel / maxf(_cam_zoom, 0.4)


# =====================================================================
#  ZEICHNEN – Welt
# =====================================================================

func _zeichne_hintergrund_punkte() -> void:
	var abstand: float = 28.0
	var farbe: Color = Color(0.0, 0.0, 0.0, 0.07) if GartenTheme.ist_hell() else Color(1.0, 1.0, 1.0, 0.045)
	var start: Vector2 = (size * 0.5 - _cam_center * _cam_zoom).posmod(abstand)
	var x: float = start.x
	while x < size.x:
		var y: float = start.y
		while y < size.y:
			draw_circle(Vector2(x, y), 1.2, farbe)
			y += abstand
		x += abstand


func _zeichne_grundstueck() -> void:
	var flaeche: Rect2 = Rect2(Vector2.ZERO, Vector2(plan.breite_cm, plan.laenge_cm))
	draw_rect(Rect2(flaeche.position + Vector2.ONE * _px(8.0), flaeche.size), Color(0.0, 0.0, 0.0, 0.25), true)
	draw_rect(flaeche, Color("#f4f1ea") if GartenTheme.ist_hell() else Color("#242b26"), true)
	if zeige_raster:
		_zeichne_raster(flaeche)
	draw_rect(flaeche, Color(GartenTheme.akzent(), 0.88), false, _px(2.2))


func _zeichne_raster(flaeche: Rect2) -> void:
	var basis: Color = Color("#1c2b22") if GartenTheme.ist_hell() else Color.WHITE
	# Feines 10-cm-Raster erst beim Hineinzoomen einblenden
	var fein_alpha: float = clampf((_cam_zoom - 0.85) * 0.16, 0.0, 0.09)
	if fein_alpha > 0.01:
		_zeichne_linien(flaeche, 10.0, Color(basis, fein_alpha), Color(basis, fein_alpha), 1.0)
	var alpha_50: float = 0.09 if GartenTheme.ist_hell() else 0.08
	var alpha_100: float = 0.18 if GartenTheme.ist_hell() else 0.16
	_zeichne_linien(flaeche, 50.0, Color(basis, alpha_50), Color(basis, alpha_100), 1.4)


## Rasterlinien im Abstand schritt; jede volle 100-cm-Linie bekommt farbe_meter.
func _zeichne_linien(flaeche: Rect2, schritt: float, farbe: Color, farbe_meter: Color, breite_meter_px: float) -> void:
	var x: float = flaeche.position.x + schritt
	while x < flaeche.end.x:
		var meter: bool = int(roundf(x - flaeche.position.x)) % 100 == 0
		draw_line(Vector2(x, flaeche.position.y), Vector2(x, flaeche.end.y), farbe_meter if meter else farbe, _px(breite_meter_px if meter else 1.0))
		x += schritt
	var y: float = flaeche.position.y + schritt
	while y < flaeche.end.y:
		var meter: bool = int(roundf(y - flaeche.position.y)) % 100 == 0
		draw_line(Vector2(flaeche.position.x, y), Vector2(flaeche.end.x, y), farbe_meter if meter else farbe, _px(breite_meter_px if meter else 1.0))
		y += schritt


func _zeichne_objekt(obj: Dictionary, alpha: float, hover: bool) -> void:
	var r: Rect2 = _objekt_rect(obj)
	var typ: String = String(obj.get("typ", ""))
	var farbe: Color = obj.get("farbe", GartenObjektFactory.standard_farbe(typ)) as Color
	farbe.a *= alpha
	var lokal: Rect2 = Rect2(-r.size * 0.5, r.size)

	# Transformation auf Objektmitte inkl. Drehung
	draw_set_transform(welt_zu_bildschirm(r.get_center()), _rotation_rad(obj), Vector2(_cam_zoom, _cam_zoom))
	ObjektZeichner.zeichne(self, obj, lokal, farbe, alpha)
	# Im geöffneten Beet zeichnet _zeichne_beet_pflanzen die großen Symbole
	if GartenObjektFactory.ist_bepflanzbar(typ) and String(obj.get("id", "")) != aktives_beet_id:
		_zeichne_beet_pflanzen_mini(obj, alpha)
	if hover:
		var umriss: PackedVector2Array = GartenGeometrie.umriss_um_mitte(obj)
		umriss.append(umriss[0])
		draw_polyline(umriss, Color(1.0, 1.0, 1.0, 0.7), _px(2.0))
	_setze_welt_transform()


## Kleine Pflanzen-Symbole im Beet (Übersicht). Koordinaten relativ zur Beetmitte.
func _zeichne_beet_pflanzen_mini(beet: Dictionary, alpha: float) -> void:
	var halbe_groesse: Vector2 = (beet.get("groesse", Vector2(200.0, 100.0)) as Vector2) * 0.5
	# Erst die Kronen der Bäume und Sträucher, dann alle Symbole darüber
	for item: Variant in beet.get("pflanzen", []):
		var pflanze: Dictionary = item as Dictionary
		var eintrag: PflanzeEintrag = _pflanze_eintrag(pflanze)
		if eintrag != null and eintrag.ist_gehoelz():
			_zeichne_krone(eintrag, (pflanze.get("pos", Vector2.ZERO) as Vector2) - halbe_groesse, alpha)
	for item: Variant in beet.get("pflanzen", []):
		var pflanze: Dictionary = item as Dictionary
		_zeichne_pflanzen_symbol(pflanze, (pflanze.get("pos", Vector2.ZERO) as Vector2) - halbe_groesse, alpha, false)


## Baumkrone von oben: Kreis mit der ausgewachsenen Breite, etwas dunkler am Rand.
func _zeichne_krone(eintrag: PflanzeEintrag, mitte: Vector2, alpha: float) -> void:
	var r: float = eintrag.wuchs_breite_cm * 0.5
	var gruen: Color = Color("#3f7f3a")
	draw_circle(mitte + Vector2(r * 0.06, r * 0.08), r, Color(0.0, 0.0, 0.0, 0.18 * alpha))
	draw_circle(mitte, r, Color(gruen, 0.42 * alpha))
	draw_circle(mitte - Vector2(r * 0.2, r * 0.2), r * 0.6, Color(gruen.lightened(0.15), 0.25 * alpha))
	draw_arc(mitte, r, 0.0, TAU, 48, Color(gruen.darkened(0.3), 0.6 * alpha), _px(1.4))


## Objekte, die auf der offenen Fläche liegen (z. B. Terrasse oder Beet auf dem Rasen), bleiben sichtbar.
## Gestrichelter Rahmen: Hier dürfen keine Wurzeln hin.
func _zeichne_hindernisse(flaeche: Dictionary) -> void:
	if _hindernisse.is_empty():
		return
	var idx: int = finde_objekt_index(String(flaeche.get("id", "")))
	for i: int in range(idx + 1, plan.objekte.size()):
		var obj: Dictionary = plan.objekte[i]
		if String(obj.get("typ", "")) == GartenObjektFactory.TYP_GRUENFLAECHE:
			continue
		if GartenGeometrie.umschliessendes_rect(obj).intersects(GartenGeometrie.umschliessendes_rect(flaeche)):
			_zeichne_objekt(obj, 0.75, false)
	# Die Hindernis-Rechtecke liegen in den lokalen Koordinaten der Fläche
	for h: Rect2 in _hindernisse:
		var ecken: Array[Vector2] = []
		for lokal: Vector2 in [h.position, Vector2(h.end.x, h.position.y), h.end, Vector2(h.position.x, h.end.y)]:
			ecken.append(GartenGeometrie.zu_welt(flaeche, lokal))
		for k: int in range(4):
			draw_dashed_line(ecken[k], ecken[(k + 1) % 4], Color(1.0, 1.0, 1.0, 0.55), _px(1.4), _px(6.0))


func _zeichne_beet_fokus(beet: Dictionary) -> void:
	# Rest des Gartens abdunkeln, dann das Beet klar darüber
	var ueberall: Rect2 = Rect2(-2000.0, -2000.0, plan.breite_cm + 4000.0, plan.laenge_cm + 4000.0)
	draw_rect(ueberall, Color(0.92, 0.95, 0.93, 0.48) if GartenTheme.ist_hell() else Color(0.03, 0.06, 0.04, 0.46), true)
	_zeichne_objekt(beet, 1.0, false)

	# Feines 10-cm-Raster auf der Erde, alle 50 cm etwas kräftiger – in der Ausrichtung des Beets
	# (auf die Erde zugeschnitten, damit es auch bei freier Form passt)
	_setze_objekt_transform(beet)
	var gr: Vector2 = GartenGeometrie.groesse(beet)
	var boden: PackedVector2Array = _beet_boden_lokal(beet)
	if boden.size() >= GartenGeometrie.MIN_ECKEN:
		var x: float = 10.0
		while x < gr.x:
			var major: bool = int(roundf(x)) % 50 == 0
			_raster_linie(boden, Vector2(x, 0.0), Vector2(x, gr.y), major)
			x += 10.0
		var y: float = 10.0
		while y < gr.y:
			var major: bool = int(roundf(y)) % 50 == 0
			_raster_linie(boden, Vector2(0.0, y), Vector2(gr.x, y), major)
			y += 10.0
	var umriss: PackedVector2Array = GartenGeometrie.umriss_lokal(beet)
	umriss.append(umriss[0])
	draw_polyline(umriss, GartenTheme.akzent(), _px(2.8))
	_setze_welt_transform()


func _raster_linie(boden: PackedVector2Array, a: Vector2, b: Vector2, major: bool) -> void:
	for stueck: PackedVector2Array in Geometry2D.intersect_polyline_with_polygon(PackedVector2Array([a, b]), boden):
		if stueck.size() >= 2:
			draw_line(stueck[0], stueck[stueck.size() - 1], Color(1.0, 1.0, 1.0, 0.22 if major else 0.11), _px(1.2 if major else 0.8))


func _zeichne_beet_pflanzen(beet: Dictionary, analyse: Dictionary) -> void:
	var liste: Array = beet.get("pflanzen", [])

	# 1. Blattkreise (ausgewachsen) und Hauptwurzelbereiche
	if zeige_abstaende:
		for item: Variant in liste:
			var pflanze: Dictionary = item as Dictionary
			var eintrag: PflanzeEintrag = _pflanze_eintrag(pflanze)
			if eintrag == null:
				continue
			var inst_id: String = String(pflanze.get("instanz_id", ""))
			var mitte: Vector2 = _pflanze_welt(beet, pflanze)
			_zeichne_wuchs_kreise(eintrag, mitte, inst_id == ausgewaehlte_pflanze_instanz_id, _konflikte.has(inst_id))

	# 2. Mischkultur-Linien von der ausgewählten Pflanze zu guten/schlechten Nachbarn
	var ziel: Dictionary = finde_pflanze_im_beet(beet, ausgewaehlte_pflanze_instanz_id)
	if not ziel.is_empty():
		var von: Vector2 = _pflanze_welt(beet, ziel)
		for nb: Dictionary in _wichtige_nachbarn(analyse):
			var nach: Vector2 = _pflanze_welt(beet, nb)
			var farbe: Color = GartenTheme.status_farbe(String(nb.get("status", "")))
			if String(nb.get("status", "")) == MischkulturService.STATUS_GUT:
				draw_line(von, nach, Color(farbe, 0.78), _px(2.4))
			else:
				draw_dashed_line(von, nach, Color(farbe, 0.90), _px(2.6), _px(7.0))

	# 3. Pflanzen-Symbole
	for item: Variant in liste:
		var pflanze: Dictionary = item as Dictionary
		_zeichne_pflanzen_symbol(pflanze, _pflanze_welt(beet, pflanze), 1.0, true)


## Nur Nachbarn, die eine Linie bekommen: gut, schlecht oder zu eng.
func _wichtige_nachbarn(analyse: Dictionary) -> Array[Dictionary]:
	var ergebnis: Array[Dictionary] = []
	for nb: Dictionary in analyse.get("nachbarn", []):
		if String(nb.get("status", "")) != MischkulturService.STATUS_NEUTRAL or bool(nb.get("zu_eng", false)):
			ergebnis.append(nb)
	return ergebnis


func _zeichne_pflanzen_symbol(pflanze: Dictionary, mitte: Vector2, alpha: float, mit_rahmen: bool) -> void:
	var eintrag: PflanzeEintrag = _pflanze_eintrag(pflanze)
	var farbe: Color = eintrag.farbe if eintrag != null else GartenTheme.akzent()
	var radius: float = _symbol_radius_cm(eintrag)
	var bild: Texture2D = GartenDatenbankService.lade_runde_textur(eintrag.bild_pfad) if eintrag != null else null

	draw_circle(mitte + Vector2(1.0, 1.8), radius + 1.2, Color(0.0, 0.0, 0.0, 0.38 * alpha))
	if bild != null:
		draw_texture_rect(bild, Rect2(mitte - Vector2.ONE * radius, Vector2.ONE * radius * 2.0), false, Color(1.0, 1.0, 1.0, alpha))
	else:
		draw_circle(mitte, radius, Color(farbe, 0.9 * alpha))
		_zeichne_anfangsbuchstabe(eintrag, mitte, radius, alpha)
	if not mit_rahmen:
		return

	var inst_id: String = String(pflanze.get("instanz_id", ""))
	if inst_id == ausgewaehlte_pflanze_instanz_id:
		draw_arc(mitte, radius + 2.6, 0.0, TAU, 36, Color.WHITE, _px(2.4))
		draw_arc(mitte, radius + 4.4, 0.0, TAU, 36, GartenTheme.akzent(), _px(2.2))
	elif inst_id == _hover_pflanze_id:
		draw_arc(mitte, radius + 2.0, 0.0, TAU, 32, Color(1.0, 1.0, 1.0, 0.82), _px(1.8))
	else:
		draw_arc(mitte, radius, 0.0, TAU, 32, Color(farbe, 0.8), _px(1.2))
	# Zu eng: roter Ring, auch wenn die Abstandskreise ausgeblendet sind
	if _konflikte.has(inst_id):
		draw_arc(mitte, radius + 2.4, 0.0, TAU, 36, GartenTheme.AKZENT_GEFAHR, _px(2.6))


## Blattkreis (gefüllt, Durchmesser ausgewachsen) und Hauptwurzelbereich (gestrichelt,
## bei Gehölzen die Baumscheibe). Bei verletzten Abständen werden beide rot.
func _zeichne_wuchs_kreise(eintrag: PflanzeEintrag, mitte: Vector2, hervorheben: bool, konflikt: bool) -> void:
	var farbe: Color = GartenTheme.AKZENT_GEFAHR if konflikt else eintrag.farbe
	var blatt_r: float = eintrag.wuchs_breite_cm * 0.5
	var wurzel_r: float = eintrag.platz_radius_cm()
	draw_circle(mitte, blatt_r, Color(farbe, 0.18 if hervorheben or konflikt else 0.09))
	draw_arc(mitte, blatt_r, 0.0, TAU, 48, Color(farbe, 0.70 if hervorheben or konflikt else 0.35), _px(1.8 if hervorheben else 1.1))
	_zeichne_gestrichelter_kreis(mitte, wurzel_r, Color(farbe.darkened(0.35), 0.85 if hervorheben or konflikt else 0.55), _px(1.4 if hervorheben else 1.0))


func _zeichne_gestrichelter_kreis(mitte: Vector2, radius: float, farbe: Color, breite: float) -> void:
	if radius <= 0.5:
		return
	# Strichlänge auf dem Bildschirm etwa gleich, egal wie weit gezoomt ist
	var strich_px: float = 6.0
	var umfang_px: float = TAU * radius * _cam_zoom
	var striche: int = clampi(int(umfang_px / (strich_px * 2.0)), 6, 64)
	var schritt: float = TAU / float(striche)
	for i: int in range(striche):
		var start: float = float(i) * schritt
		draw_arc(mitte, radius, start, start + schritt * 0.55, 6, farbe, breite)


func _zeichne_pflanz_vorschau(beet: Dictionary) -> void:
	if werkzeug != GartenObjektFactory.WERKZEUG_PFLANZEN or not _maus_im_canvas:
		return
	var eintrag: PflanzeEintrag = datenbank.finde_nach_id(aktive_pflanze_id) if datenbank != null else null
	if eintrag == null or not _auf_beet_boden(beet, _maus_welt):
		return
	var mitte: Vector2 = GartenGeometrie.zu_welt(beet, _klemme_ins_beet(beet, _fang_vec(GartenGeometrie.zu_lokal(beet, _maus_welt))))
	var radius: float = _symbol_radius_cm(eintrag)
	_zeichne_wuchs_kreise(eintrag, mitte, true, false)
	var bild: Texture2D = GartenDatenbankService.lade_runde_textur(eintrag.bild_pfad)
	if bild != null:
		draw_texture_rect(bild, Rect2(mitte - Vector2.ONE * radius, Vector2.ONE * radius * 2.0), false, Color(1.0, 1.0, 1.0, 0.72))
	else:
		draw_circle(mitte, radius, Color(eintrag.farbe, 0.72))
		_zeichne_anfangsbuchstabe(eintrag, mitte, radius, 0.72)


## Für Pflanzen ohne Bild: Anfangsbuchstabe mittig im Farbkreis.
func _zeichne_anfangsbuchstabe(eintrag: PflanzeEintrag, mitte: Vector2, radius: float, alpha: float) -> void:
	if eintrag == null or eintrag.pflanzen_name.is_empty():
		return
	var font: Font = ThemeDB.fallback_font
	var buchstabe: String = eintrag.pflanzen_name.left(1).to_upper()
	var groesse: int = maxi(4, int(radius * 1.15))
	var text_groesse: Vector2 = font.get_string_size(buchstabe, HORIZONTAL_ALIGNMENT_LEFT, -1, groesse)
	var hell: bool = eintrag.farbe.get_luminance() > 0.6
	var text_farbe: Color = Color(0.1, 0.1, 0.1, alpha) if hell else Color(1.0, 1.0, 1.0, alpha)
	var grundlinie: Vector2 = mitte + Vector2(-text_groesse.x * 0.5, font.get_ascent(groesse) * 0.5 - font.get_descent(groesse) * 0.35)
	draw_string(font, grundlinie, buchstabe, HORIZONTAL_ALIGNMENT_LEFT, -1, groesse, text_farbe)


# =====================================================================
#  ZEICHNEN – Bildschirm (Texte, Maße, Griffe)
# =====================================================================

## Breite der Namens-Pille in Pixeln (wie in _zeichne_pille mit Schriftgröße 11).
func _name_breite_px(text: String) -> float:
	return ThemeDB.fallback_font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x + 18.0


## Text in einer abgerundeten "Pille", zentriert auf mitte.
func _zeichne_pille(text: String, mitte: Vector2, schrift: int, hintergrund: Color, rand: Color, text_farbe: Color) -> void:
	var font: Font = ThemeDB.fallback_font
	var breite: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, schrift).x
	var hoehe: float = float(schrift) + 9.0
	draw_style_box(GartenTheme.box(hintergrund, rand, 99, 1, 0, 0), Rect2(mitte.x - breite * 0.5 - 9.0, mitte.y - hoehe * 0.5, breite + 18.0, hoehe))
	draw_string(font, Vector2(mitte.x - breite * 0.5, mitte.y + float(schrift) * 0.36), text, HORIZONTAL_ALIGNMENT_LEFT, -1, schrift, text_farbe)


## Pille im Standard-Look: Panel-Hintergrund, farbiger Rand (Standard: Akzentfarbe).
func _zeichne_info_pille(text: String, mitte: Vector2, schrift: int = 11, rand: Color = Color.TRANSPARENT) -> void:
	var rand_farbe: Color = rand if rand.a > 0.0 else GartenTheme.akzent()
	_zeichne_pille(text, mitte, schrift, GartenTheme.panel_farbe(), rand_farbe, GartenTheme.text_primaer())


func _zeichne_objekt_namen() -> void:
	for obj: Dictionary in plan.objekte:
		var name_txt: String = String(obj.get("name", ""))
		# Gedrehte Objekte: Beschriftung am umschließenden Rechteck ausrichten
		var r: Rect2 = GartenGeometrie.umschliessendes_rect(obj)
		var gr_px: Vector2 = r.size * _cam_zoom
		var ist_deko: bool = String(obj.get("typ", "")) == GartenObjektFactory.TYP_DEKO
		if name_txt.is_empty() or (not ist_deko and (gr_px.x <= 42.0 or gr_px.y <= 24.0)):
			continue
		var mitte: Vector2 = welt_zu_bildschirm(r.get_center())
		match String(obj.get("typ", "")):
			GartenObjektFactory.TYP_PFLANZBEET:
				_zeichne_info_pille(name_txt, mitte - Vector2(0.0, gr_px.y * 0.5 + 12.0), 12)
			GartenObjektFactory.TYP_GRUENFLAECHE:
				# Linke untere Ecke der Fläche, 10 px nach innen
				var innen: Vector2 = Vector2(10.0, GartenGeometrie.groesse(obj).y * _cam_zoom - 10.0) / _cam_zoom
				var ecke: Vector2 = welt_zu_bildschirm(GartenGeometrie.zu_welt(obj, innen))
				draw_string(ThemeDB.fallback_font, ecke, name_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(0.95, 1.0, 0.95, 0.75))
			GartenObjektFactory.TYP_STEIN, GartenObjektFactory.TYP_STEINPLATTE:
				pass
			GartenObjektFactory.TYP_DEKO:
				var obj_id: String = String(obj.get("id", ""))
				if obj_id == _hover_objekt_id or obj_id == ausgewaehltes_objekt_id:
					_zeichne_pille(name_txt, mitte - Vector2(0.0, gr_px.y * 0.5 + 12.0), 11, Color(0.06, 0.08, 0.09, 0.8), Color.TRANSPARENT, Color(0.96, 0.98, 0.99, 0.95))
			_:
				_zeichne_pille(name_txt, mitte, 12, Color(0.06, 0.08, 0.09, 0.72), Color.TRANSPARENT, Color(0.96, 0.98, 0.99, 0.95))


func _zeichne_pflanzen_beschriftung(beet: Dictionary, analyse: Dictionary) -> void:

	# + / ! in der Mitte jeder Mischkultur-Linie
	var ziel: Dictionary = finde_pflanze_im_beet(beet, ausgewaehlte_pflanze_instanz_id)
	if not ziel.is_empty():
		var von: Vector2 = _pflanze_welt(beet, ziel)
		for nb: Dictionary in _wichtige_nachbarn(analyse):
			var gut: bool = String(nb.get("status", "")) == MischkulturService.STATUS_GUT
			var nach: Vector2 = _pflanze_welt(beet, nb)
			var farbe: Color = GartenTheme.status_farbe(String(nb.get("status", "")))
			_zeichne_pille("+" if gut else "!", welt_zu_bildschirm((von + nach) * 0.5), 13, farbe, Color(0.05, 0.08, 0.06, 0.75), Color("#0b140d") if gut else Color.WHITE)

	# Name unter jeder Pflanze, Zufriedenheit über der ausgewählten
	for item: Variant in beet.get("pflanzen", []):
		var pflanze: Dictionary = item as Dictionary
		var eintrag: PflanzeEintrag = _pflanze_eintrag(pflanze)
		if eintrag == null:
			continue
		var mitte: Vector2 = welt_zu_bildschirm(_pflanze_welt(beet, pflanze))
		var radius_px: float = _symbol_radius_cm(eintrag) * _cam_zoom
		var inst_id: String = String(pflanze.get("instanz_id", ""))
		var hervorgehoben: bool = inst_id == ausgewaehlte_pflanze_instanz_id or inst_id == _hover_pflanze_id \
			or inst_id == _zieh_pflanze_id
		# Bei dicht stehenden kleinen Pflanzen würden sich die Namen überdecken:
		# dann nur beim Drüberfahren oder für die ausgewählte Pflanze zeigen.
		if hervorgehoben or eintrag.pflanzabstand_cm() * _cam_zoom >= _name_breite_px(eintrag.pflanzen_name):
			_zeichne_pille(eintrag.pflanzen_name, mitte + Vector2(0.0, radius_px + 11.0), 11, Color(0.06, 0.09, 0.08, 0.84), Color(eintrag.farbe, 0.55), Color("#f2f7f4"))
		if inst_id == ausgewaehlte_pflanze_instanz_id:
			var text: String = "%d%% · %s" % [int(analyse.get("score", 50)), String(analyse.get("label", "Neutral"))]
			_zeichne_info_pille(text, mitte - Vector2(0.0, radius_px + 18.0), 11, GartenTheme.status_farbe(String(analyse.get("status", ""))))


func _zeichne_garten_massketten() -> void:
	var oben_links: Vector2 = welt_zu_bildschirm(Vector2.ZERO)
	var oben_rechts: Vector2 = welt_zu_bildschirm(Vector2(plan.breite_cm, 0.0))
	var unten_links: Vector2 = welt_zu_bildschirm(Vector2(0.0, plan.laenge_cm))
	_zeichne_masskette_horizontal(oben_links.x, oben_rechts.x, oben_links.y - 26.0, oben_links.y - 6.0, _formatiere_cm(plan.breite_cm))
	_zeichne_masskette_vertikal(oben_links.y, unten_links.y, oben_links.x - 28.0, oben_links.x - 6.0, _formatiere_cm(plan.laenge_cm))


## Maßketten entlang der oberen und linken Kante; bei gedrehten Beeten in deren Ausrichtung (Pixel-Rahmen
## um die Bildschirmposition der linken oberen Ecke, damit Texte scharf bleiben).
func _zeichne_beet_massketten(beet: Dictionary) -> void:
	var gr: Vector2 = GartenGeometrie.groesse(beet)
	var px: Vector2 = gr * _cam_zoom
	var ecke: Vector2 = welt_zu_bildschirm(GartenGeometrie.zu_welt(beet, Vector2.ZERO))
	_masskette_basis = Transform2D(_rotation_rad(beet), ecke)
	draw_set_transform_matrix(_masskette_basis)
	_zeichne_masskette_horizontal(0.0, px.x, -30.0, -6.0, "%s  ·  %d cm" % [String(beet.get("name", "Beet")), int(roundf(gr.x))])
	_zeichne_masskette_vertikal(0.0, px.y, -32.0, -6.0, "%d cm" % int(roundf(gr.y)))
	_masskette_basis = Transform2D.IDENTITY
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _zeichne_masskette_horizontal(x0: float, x1: float, y_linie: float, y_basis: float, text: String) -> void:
	var farbe: Color = GartenTheme.akzent()
	for x: float in [x0, x1]:
		draw_line(Vector2(x, y_basis), Vector2(x, y_linie - 6.0), Color(farbe, 0.75), 1.2)
		draw_line(Vector2(x - 4.0, y_linie + 4.0), Vector2(x + 4.0, y_linie - 4.0), farbe, 2.0)
	draw_line(Vector2(x0, y_linie), Vector2(x1, y_linie), farbe, 1.6)
	_zeichne_info_pille(text, Vector2((x0 + x1) * 0.5, y_linie), 13)


func _zeichne_masskette_vertikal(y0: float, y1: float, x_linie: float, x_basis: float, text: String) -> void:
	var farbe: Color = GartenTheme.akzent()
	for y: float in [y0, y1]:
		draw_line(Vector2(x_basis, y), Vector2(x_linie - 6.0, y), Color(farbe, 0.75), 1.2)
		draw_line(Vector2(x_linie - 4.0, y + 4.0), Vector2(x_linie + 4.0, y - 4.0), farbe, 2.0)
	draw_line(Vector2(x_linie, y0), Vector2(x_linie, y1), farbe, 1.6)
	# Beschriftung um 90° gedreht
	draw_set_transform_matrix(_masskette_basis * Transform2D(-PI * 0.5, Vector2(x_linie, (y0 + y1) * 0.5)))
	_zeichne_info_pille(text, Vector2.ZERO, 13)
	draw_set_transform_matrix(_masskette_basis)


func _zeichne_auswahl(obj: Dictionary) -> void:
	if obj.is_empty():
		return
	var griffe: Dictionary = _griff_punkte_welt(obj)
	var ecken: PackedVector2Array = PackedVector2Array()
	for key: String in ["tl", "tr", "br", "bl", "tl"]:
		ecken.append(welt_zu_bildschirm(griffe[key] as Vector2))
	draw_polyline(ecken, GartenTheme.akzent(), 2.2)

	var gr: Vector2 = obj.get("groesse", Vector2.ZERO) as Vector2
	if form_modus:
		_zeichne_form_griffe(obj)
		return
	if GartenGeometrie.hat_form(obj):
		var form_linie: PackedVector2Array = _form_ecken_bildschirm(obj)
		form_linie.append(form_linie[0])
		draw_polyline(form_linie, Color(GartenTheme.akzent(), 0.8), 1.6, true)
	if GartenObjektFactory.ist_gesperrt(obj):
		# Keine Griffe: zeigt, dass Ziehen hier die Ansicht bewegt
		_zeichne_info_pille("Fixiert  ·  %d × %d cm" % [int(roundf(gr.x)), int(roundf(gr.y))], welt_zu_bildschirm(griffe["b"] as Vector2) + Vector2(0.0, 18.0))
		return
	_zeichne_dreh_griff(obj, welt_zu_bildschirm(griffe["t"] as Vector2))
	for key: String in griffe.keys():
		var hover: bool = key == _hover_griff
		var halb: float = 6.0 if hover else 5.0
		var griff: Rect2 = Rect2(welt_zu_bildschirm(griffe[key] as Vector2) - Vector2.ONE * halb, Vector2.ONE * halb * 2.0)
		draw_rect(griff, GartenTheme.akzent() if hover else Color.WHITE, true)
		draw_rect(griff, GartenTheme.akzent_dunkel(), false, 1.8)

	var info: String = "%d × %d cm" % [int(roundf(gr.x)), int(roundf(gr.y))]
	var grad: float = float(obj.get("rotation_deg", 0.0))
	if _ziehen == Ziehen.OBJEKT_DREHEN or not is_zero_approx(grad):
		info += "  ·  %d°" % int(roundf(grad))
	_zeichne_info_pille(info, welt_zu_bildschirm(griffe["b"] as Vector2) + Vector2(0.0, 18.0))


## Form-Modus: Umriss, runde Eck-Griffe (gewählte Ecke gefüllt) und kleine "+" auf den Kantenmitten.
func _zeichne_form_griffe(obj: Dictionary) -> void:
	var ecken: PackedVector2Array = _form_ecken_bildschirm(obj)
	var linie: PackedVector2Array = ecken.duplicate()
	linie.append(ecken[0])
	var akzent: Color = GartenTheme.akzent()
	draw_polyline(linie, akzent, 2.4, true)
	var touch: bool = TouchAnpassung.aktiv
	var r_ecke: float = 11.0 if touch else 7.0
	var r_plus: float = 9.0 if touch else 6.0
	var radius_treffer: float = GRIFF_RADIUS_TOUCH_PX if _touch_modus or touch else GRIFF_RADIUS_PX
	if ecken.size() < GartenGeometrie.MAX_ECKEN:
		for k: int in ecken.size():
			var a: Vector2 = ecken[k]
			var b: Vector2 = ecken[(k + 1) % ecken.size()]
			if a.distance_to(b) < radius_treffer * 3.0:
				continue
			var m: Vector2 = (a + b) * 0.5
			draw_circle(m, r_plus, Color(GartenTheme.panel_farbe(), 0.85))
			draw_arc(m, r_plus, 0.0, TAU, 20, Color(akzent, 0.9), 1.4, true)
			draw_line(m - Vector2(r_plus * 0.55, 0.0), m + Vector2(r_plus * 0.55, 0.0), akzent, 1.8)
			draw_line(m - Vector2(0.0, r_plus * 0.55), m + Vector2(0.0, r_plus * 0.55), akzent, 1.8)
	for i: int in ecken.size():
		var gewaehlt: bool = i == _form_ecke
		draw_circle(ecken[i], r_ecke + (1.5 if gewaehlt else 0.0), akzent if gewaehlt else Color.WHITE)
		draw_arc(ecken[i], r_ecke + (1.5 if gewaehlt else 0.0), 0.0, TAU, 24, GartenTheme.akzent_dunkel(), 1.8, true)
	var unten: float = -INF
	var mitte_x: float = 0.0
	for p: Vector2 in ecken:
		unten = maxf(unten, p.y)
		mitte_x += p.x / float(ecken.size())
	var hinweis: String = "%d Ecken  ·  ziehen, + = neue Ecke" if touch else "Form ändern  ·  %d Ecken  ·  Ecken ziehen, + für neue Ecke"
	_zeichne_info_pille(hinweis % ecken.size(), Vector2(mitte_x, unten + 26.0), 11)


## Runder Griff über der oberen Kante mit Pfeil im Kreis (Drehen), verbunden mit der Kante.
func _zeichne_dreh_griff(obj: Dictionary, kante: Vector2) -> void:
	var punkt: Vector2 = _dreh_griff_bildschirm(obj)
	var aktiv: bool = _hover_griff == GRIFF_DREHEN or _ziehen == Ziehen.OBJEKT_DREHEN
	var radius: float = (13.0 if TouchAnpassung.aktiv else 8.0) + (1.5 if aktiv else 0.0)
	draw_line(kante, punkt, GartenTheme.akzent(), 1.6)
	draw_circle(punkt, radius, GartenTheme.akzent() if aktiv else Color.WHITE)
	draw_arc(punkt, radius, 0.0, TAU, 32, GartenTheme.akzent_dunkel(), 1.8)
	# Pfeil im Kreis
	var farbe: Color = GartenTheme.akzent_text() if aktiv else GartenTheme.akzent_dunkel()
	var r: float = radius * 0.55
	draw_arc(punkt, r, -PI * 0.9, PI * 0.45, 16, farbe, 1.6)
	var spitze: Vector2 = punkt + Vector2.from_angle(PI * 0.45) * r
	var tangente: Vector2 = Vector2.from_angle(PI * 0.45 + PI * 0.5)
	var normale: Vector2 = Vector2.from_angle(PI * 0.45)
	draw_colored_polygon(PackedVector2Array([spitze + tangente * r * 0.7, spitze + normale * r * 0.5, spitze - normale * r * 0.5]), farbe)


func _zeichne_beet_klick_hinweis() -> void:
	if werkzeug != GartenObjektFactory.WERKZEUG_AUSWAHL or _ziehen != Ziehen.NICHTS:
		return
	var obj: Dictionary = finde_objekt(_hover_objekt_id)
	var typ: String = String(obj.get("typ", ""))
	if not GartenObjektFactory.ist_bepflanzbar(typ):
		return
	var text: String = "Klicken zum Bepflanzen" if typ == GartenObjektFactory.TYP_PFLANZBEET else "Doppelklick zum Bepflanzen"
	var mitte: Vector2 = welt_zu_bildschirm(_maus_welt + Vector2(0.0, 40.0 / _cam_zoom)) if typ == GartenObjektFactory.TYP_GRUENFLAECHE else welt_zu_bildschirm(_objekt_rect(obj).get_center())
	_zeichne_pille(text, mitte, 12, GartenTheme.akzent(), Color(1.0, 1.0, 1.0, 0.35), GartenTheme.akzent_text())


func _zeichne_neues_objekt_vorschau() -> void:
	if _ziehen != Ziehen.OBJEKT_ZEICHNEN or _neues_rechteck.size.x < 2.0 or _neues_rechteck.size.y < 2.0:
		return
	var oben_links: Vector2 = welt_zu_bildschirm(_neues_rechteck.position)
	var rect: Rect2 = Rect2(oben_links, welt_zu_bildschirm(_neues_rechteck.end) - oben_links)
	var deko: DekoEintrag = _aktive_deko()
	var farbe: Color = deko.farbe if deko != null else GartenObjektFactory.standard_farbe(werkzeug)
	var kurzname: String = deko.deko_name if deko != null else GartenObjektFactory.typ_kurzname(werkzeug)
	draw_rect(rect, Color(farbe, 0.42), true)
	draw_rect(rect, GartenTheme.akzent(), false, 2.2)
	var text: String = "%s: %d × %d cm" % [kurzname, int(roundf(_neues_rechteck.size.x)), int(roundf(_neues_rechteck.size.y))]
	_zeichne_info_pille(text, Vector2(rect.get_center().x, rect.position.y - 17.0), 12)


## 250 -> "250 cm (2,5 m)"
static func _formatiere_cm(cm: float) -> String:
	var gerundet: int = int(roundf(cm))
	if gerundet < 100:
		return "%d cm" % gerundet
	return "%d cm (%s m)" % [gerundet, String.num(cm / 100.0, 2).replace(".", ",")]
