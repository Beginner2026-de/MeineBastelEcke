class_name PflanzenArtenListe
extends VBoxContainer
## Gepflanzte Pflanzen eines Beets, nach Art zusammengefasst (Szene: ui/szenen/pflanzen_arten_liste.tscn).
## Zugeklappt: "+  3 Arten · 12 Pflanzen". Aufgeklappt: je Art eine Zeile, links die Anzahl.
## Ein Tipp auf eine Art meldet eine ihrer Pflanzen; beim nächsten Mal die nächste derselben Art.

signal pflanze_gewaehlt(instanz_id: String)

## Auf-/Zugeklappt bleibt beim Neuaufbau der Leiste (z. B. nach jeder Änderung) erhalten
static var offen: bool = false

@onready var _kopf: Button = %Kopf
@onready var _arten: VBoxContainer = %Arten

## {pflanze_id: nächster Index} für das Weiterschalten beim wiederholten Tippen.
## Statisch, weil die Leiste nach der Auswahl neu aufgebaut wird.
static var _naechste: Dictionary = {}
var _pflanzen_anzahl: int = 0
var _arten_anzahl: int = 0


func _ready() -> void:
	GartenTheme.style_button(_kopf, "neutral", 6, 12, 7, 13)
	_kopf.button_pressed = offen
	_kopf.toggled.connect(_on_kopf)


## pflanzen: die Liste "pflanzen" des Beets ({instanz_id, pflanze_id, pos, ...})
func zeige(pflanzen: Array, datenbank: PflanzenDatenbank) -> void:
	# Nach Art gruppieren: {pflanze_id: [instanz_id, ...]}
	var gruppen: Dictionary = {}
	for item: Variant in pflanzen:
		var p: Dictionary = item as Dictionary
		var id: String = String(p.get("pflanze_id", ""))
		if not gruppen.has(id):
			gruppen[id] = []
		(gruppen[id] as Array).append(String(p.get("instanz_id", "")))
	_pflanzen_anzahl = pflanzen.size()
	_arten_anzahl = gruppen.size()

	# Häufigste zuerst, dann nach Name
	var ids: Array = gruppen.keys()
	var namen: Dictionary = {}
	for id: Variant in ids:
		var e: PflanzeEintrag = datenbank.finde_nach_id(String(id))
		namen[id] = e.pflanzen_name if e != null else "Unbekannt"
	ids.sort_custom(func(a: Variant, b: Variant) -> bool:
		var na: int = (gruppen[a] as Array).size()
		var nb: int = (gruppen[b] as Array).size()
		return na > nb if na != nb else String(namen[a]).naturalnocasecmp_to(String(namen[b])) < 0)

	GartenTheme.leere(_arten)
	for id: Variant in ids:
		_arten.add_child(_mache_zeile(String(namen[id]), gruppen[id] as Array, String(id)))
	_zeige_kopf()


func _mache_zeile(name: String, instanzen: Array, pflanze_id: String) -> Control:
	var zeile: HBoxContainer = HBoxContainer.new()
	zeile.add_theme_constant_override("separation", 6)
	var anzahl: Label = GartenTheme.mache_label("%d ×" % instanzen.size(), 13, true)
	anzahl.custom_minimum_size = Vector2(44.0, 0.0)
	anzahl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	zeile.add_child(anzahl)
	var knopf: Button = GartenTheme.mache_button(name, "ghost", 13)
	knopf.alignment = HORIZONTAL_ALIGNMENT_LEFT
	knopf.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	knopf.clip_text = true
	knopf.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	knopf.tooltip_text = "Im Beet zeigen"
	knopf.pressed.connect(_on_art_gewaehlt.bind(pflanze_id, instanzen))
	zeile.add_child(knopf)
	return zeile


func _on_art_gewaehlt(pflanze_id: String, instanzen: Array) -> void:
	if instanzen.is_empty():
		return
	var index: int = int(_naechste.get(pflanze_id, 0)) % instanzen.size()
	_naechste[pflanze_id] = index + 1
	pflanze_gewaehlt.emit(String(instanzen[index]))


func _on_kopf(an: bool) -> void:
	offen = an
	_zeige_kopf()


func _zeige_kopf() -> void:
	_arten.visible = offen
	var arten: String = "1 Art" if _arten_anzahl == 1 else "%d Arten" % _arten_anzahl
	var pflanzen: String = "1 Pflanze" if _pflanzen_anzahl == 1 else "%d Pflanzen" % _pflanzen_anzahl
	_kopf.text = "%s  %s · %s" % ["–" if offen else "+", arten, pflanzen]
