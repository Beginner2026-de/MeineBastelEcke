# MeineBastelEcke
## Eine Samlung von Programmen die ich haben wollte also hab ich sie erstellt

## Neue Version veröffentlichen

1. Im Godot-Editor unter Projekt → Projekteinstellungen → Application → Config → **Version**
   die Nummer erhöhen (steht in `project.godot` als `config/version="1.2.0"`).
2. Committen und auf `master` pushen – die Commit-Nachricht wird zur Beschreibung des Releases.

GitHub baut dann die Programme für Windows und Linux und legt ein Release `v1.2.0` an
(siehe `.github/workflows/release.yml`). Ein Push ohne neue Nummer baut nichts,
`1.3.0-beta` wird eine Vorabversion.

Das Programm prüft beim Start, ob es ein neueres Release gibt, und zeigt im Hauptmenü einen Hinweis
mit Download-Knopf. Einstellbar unter Einstellungen → Updates (auch eine andere Quelle als GitHub).
