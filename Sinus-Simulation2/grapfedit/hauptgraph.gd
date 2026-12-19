extends GraphEdit

const SPEICHER_APP: String = "welle"
const ERSTELLER_SZENE: PackedScene = preload("uid://doc504xbfauql")
const ZUSAMMENFUEGER_SZENE: PackedScene = preload("uid://cypx130nkc2j7")
@onready var nachrichten: LineEdit = $MarginContainer2/nachrichten

# Ein Verzeichnis, das speichert, welches Node-Skript welches Ergebnis liefert
var Liste_der_verbundenen_nodes_paare: Array = []

#Signal um alle wellen ersteller ein neuen punkt zu erzeugen
signal set_new_point_wellen_ersteller(current_time: float)

#Signal um alle wellen zusammen füger ein neuen punkt zu erzeugen
signal set_new_point_wellen_zusammen_steller()
var global_time: float = 0.0
var geschwindigkeit: float = 1


func _ready() -> void:
	# Signale verbinden, um Verbindungen zu verwalten
	connection_request.connect(_on_connection_request)
	disconnection_request.connect(_on_disconnection_request)
	# NEU: Lauschen, wenn ein Node gelöscht wird
	child_exiting_tree.connect(_on_child_exiting_tree)
	DateiBus.speicherstand_laden_gedrückt.connect(_speicher_stand_laden)

func _process(delta: float) -> void:
	global_time += delta * geschwindigkeit
	set_new_point_wellen_ersteller.emit(global_time)
	set_new_point_wellen_zusammen_steller.emit()

			
	for i: Array in Liste_der_verbundenen_nodes_paare:
		transfer_data(i[0], i[1], i[2], i[3])

func _on_connection_request(from_node: StringName, from_port: int, to_node: StringName, to_port: int) -> void:
	# Optische Verbindung im Graph erzeugen
	connect_node(from_node, from_port, to_node, to_port)
	
	Liste_der_verbundenen_nodes_paare.append([from_node, from_port, to_node, to_port])
	
func _on_disconnection_request(from_node: StringName, from_port: int, to_node: StringName, to_port: int) -> void:
	Liste_der_verbundenen_nodes_paare.erase([from_node, from_port, to_node, to_port])
	disconnect_node(from_node, from_port, to_node, to_port)

func transfer_data(from_node_name: StringName, _from_port: int, to_node_name: StringName, to_port: int) -> void:
	var source_node: Node = get_node(NodePath(from_node_name))
	var target_node: Node = get_node(NodePath(to_node_name))
	
	# 1. Daten vom Quell-Node abrufen
	var output_data: Array = source_node.get_output_data()
	
	# 2. Daten an den Ziel-Node übergeben und dort verarbeiten
	target_node.receive_input_data(to_port, output_data)

# Diese Funktion wird automatisch aufgerufen, wenn ein Node gelöscht wird (queue_free)
func _on_child_exiting_tree(node: Node) -> void:
	if node is GraphNode:
		_entferne_alle_verbindungen_fuer_node(node.name)

func _entferne_alle_verbindungen_fuer_node(node_name: StringName) -> void:
	# 1. Visuelle Linien im GraphEdit trennen
	for conn: Dictionary in get_connection_list():
		if conn.from_node == node_name or conn.to_node == node_name:
			disconnect_node(conn.from_node, conn.from_port, conn.to_node, conn.to_port)
	
	# 2. Interne Liste 'Liste_der_verbundenen_nodes_paare' bereinigen
	var i: int = 0
	while i < Liste_der_verbundenen_nodes_paare.size():
		var pair: Array = Liste_der_verbundenen_nodes_paare[i]
		# Prüfen, ob der gelöschte Node Start- oder Endpunkt der Verbindung war
		if pair[0] == node_name or pair[2] == node_name:
			Liste_der_verbundenen_nodes_paare.remove_at(i)
		else:
			i += 1

func speicher_den_grapf(Speicher_name: String) -> void:
	const SpeicherStruckturWellen = preload("uid://q5irkds078yp")
	var speicher: Resource = SpeicherStruckturWellen.new()
	Loggie.debug("Anzahl in Graphf gefundenen Nodes: ", get_child_count())
	
	var node_daten_liste: Array = []
	
	# 1. Alle Kinder durchgehen und nur GraphNodes herausfiltern
	for child: Node in get_children():
		if child is Wellen_Ersteller:
			# Beispiel: Wenn du im GraphNode ein Eingabefeld (LineEdit) hast, 
			# greifst du so darauf zu (passe den Pfad an deine Node-Struktur an):
			# var input_text = child.get_node("LineEdit").text 
			var node_info: Dictionary = {
				"name": child.name,
				"title": child.title, # Name des Nodes (wichtig zum Wiederfinden)
				"position": child.position_offset,
				"frequency": child.local_data.frequency,
				"amplitude": child.local_data.amplitude,
				"visible_cycles": child.local_data.visible_cycles,
				"num_points": child.local_data.num_points
				}
				         # WICHTIG: position_offset statt position!
			Loggie.debug("Wellen Ersteller gefunden mit den internen Daten: ", node_info)
			node_daten_liste.append(node_info)

		if child is Welle_Zusammen_fueger:
			var node_info: Dictionary = {
				"name": child.name,
				"title": child.title,
				"position": child.position_offset,
			}
			Loggie.debug("Wellen Zusammenfüger gefunden mit den internen Daten: ", node_info)
			node_daten_liste.append(node_info)

	# 2. Alle Verbindungen direkt von Godot holen
	# get_connection_list() liefert automatisch ein Array voller Dictionaries mit from, from_port, to, to_port
	var verbindungen: Array = get_connection_list()
	
	# 3. Alles in das zentrale Speicher-Objekt (SaveManager) schreiben
	speicher.graph_name = Speicher_name
	speicher.saved_nodes = node_daten_liste
	speicher.saved_connections = verbindungen
	
	var fehler: Error = SaveManager.speichern(speicher, SPEICHER_APP, Speicher_name)
	print_nachricten(SaveManager.meldung(fehler))
	
func print_nachricten(text: String) -> void:
	nachrichten.visible = true
	nachrichten.text = text
	await get_tree().create_timer(4).timeout
	nachrichten.visible = false

func _on_speichern_pressed() -> void:
	var fenster: POPUP_ZUM_SPEICHERN = POPUP_ZUM_SPEICHERN.oeffnen()
	fenster.name_bestaetigt.connect(speicher_den_grapf)


func _on_laden_pressed() -> void:
	POPUP_ZUM_LADEN.oeffnen(SPEICHER_APP)


func _speicher_stand_laden(path: String) -> void:
	if SaveManager.app_aus_pfad(path) != SPEICHER_APP:
		return
	var speicher: GameData = SaveManager.laden(path) as GameData
	if speicher == null:
		print_nachricten("Speicherstand konnte nicht geladen werden")
		return

	_leere_graph()

	# Alte Namen -> neue Nodes. Godot erlaubt kein "@" in Namen, deshalb können
	# gespeicherte Namen wie "@GraphNode@31" nicht 1:1 wiederhergestellt werden.
	var neue_namen: Dictionary = {}
	for info: Dictionary in speicher.saved_nodes:
		var node: GraphNode = _erstelle_node_aus(info)
		neue_namen[StringName(info.get("name", ""))] = node.name

	for verbindung: Dictionary in speicher.saved_connections:
		var von: StringName = StringName(verbindung.get("from_node", ""))
		var nach: StringName = StringName(verbindung.get("to_node", ""))
		if not neue_namen.has(von) or not neue_namen.has(nach):
			Loggie.warn("Verbindung übersprungen, Node fehlt: ", von, " -> ", nach)
			continue
		_on_connection_request(neue_namen[von], int(verbindung.get("from_port", 0)), neue_namen[nach], int(verbindung.get("to_port", 0)))

	Loggie.info("Wellen-Graph geladen: ", path, " (", speicher.saved_nodes.size(), " Nodes)")
	print_nachricten("Geladen: " + speicher.graph_name)


## Entfernt alle Wellen-Nodes und Verbindungen (Buttons & Leisten bleiben).
func _leere_graph() -> void:
	clear_connections()
	Liste_der_verbundenen_nodes_paare.clear()
	for child: Node in get_children():
		if child is GraphNode:
			# Sofort aus dem Baum nehmen, damit die Namen wieder frei sind
			remove_child(child)
			child.queue_free()


func _erstelle_node_aus(info: Dictionary) -> GraphNode:
	var ist_ersteller: bool = info.has("frequency")
	var szene: PackedScene = ERSTELLER_SZENE if ist_ersteller else ZUSAMMENFUEGER_SZENE
	var node: GraphNode = szene.instantiate() as GraphNode
	node.name = String(info.get("name", node.name)).validate_node_name()
	add_child(node, true)
	node.title = String(info.get("title", node.title))
	node.position_offset = info.get("position", Vector2.ZERO) as Vector2
	if ist_ersteller:
		_setze_ersteller_werte(node as Wellen_Ersteller, info)
	return node


func _setze_ersteller_werte(ersteller: Wellen_Ersteller, info: Dictionary) -> void:
	var eingaben: String = "HBoxContainer/VBoxContainer/Text_Eingabe/"
	var felder: Dictionary = {"frequency": "Fre_Eingabe1", "amplitude": "Amp_Eingabe1", "visible_cycles": "Sekundem"}
	for key: String in felder:
		if not info.has(key):
			continue
		var wert: float = float(info[key])
		ersteller.set_data(key, wert)
		(ersteller.get_node(eingaben + String(felder[key])) as LineEdit).text = str(wert)
	if info.has("num_points"):
		ersteller.set_data("num_points", int(info["num_points"]))
