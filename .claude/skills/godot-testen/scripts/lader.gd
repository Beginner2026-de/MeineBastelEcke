extends SceneTree
## Startet die Testlogik erst zur Laufzeit, damit sie Autoloads (SaveManager, Loggie, ...) nutzen kann.
## Aufruf:  XDG_DATA_HOME=<testordner> godot --headless -s <pfad>/lader.gd
## LOGIK auf den absoluten Pfad der Logik-Datei setzen.

const LOGIK: String = "/ABSOLUTER/PFAD/test_logik_vorlage.gd"


func _initialize() -> void:
	var n: Node = Node.new()
	n.set_script(load(LOGIK))
	root.add_child.call_deferred(n)
