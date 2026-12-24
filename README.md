# MeineBastelEcke
## Eine Samlung von Programmen die ich haben wollte also hab ich sie erstellt

## Neue Version veröffentlichen

1. Im Godot-Editor unter Projekt → Projekteinstellungen → Application → Config → **Version**
   die Nummer erhöhen (steht in `project.godot` als `config/version="1.2.0"`).
   Apps mit eigener Nummer (z. B. der Gartenplaner: `config/version.gartenplaner`) werden nur neu
   veröffentlicht, wenn ihre eigene Nummer erhöht wurde – siehe `packaging/versionen.cfg`.
2. Committen und auf `master` pushen – die Commit-Nachricht wird zur Beschreibung des Releases.

GitHub baut dann die Programme mit neuer Nummer und legt je ein Release an (z. B. `v1.2.0`,
siehe `.github/workflows/release.yml`). Ein Push ohne neue Nummer baut nichts,
`1.3.0-beta` wird eine Vorabversion.

Das Programm prüft beim Start, ob es ein neueres Release gibt, und zeigt im Hauptmenü einen Hinweis
mit Download-Knopf. Einstellbar unter Einstellungen → Updates (auch eine andere Quelle als GitHub).

## Lizenz

Der Code von MeineBastelEcke (auch der Gartenplaner) steht unter der
**GNU General Public License, Version 3 oder später** (GPL-3.0-or-later), siehe [LICENSE](LICENSE).
Du darfst ihn nutzen, verändern und weitergeben – veränderte Versionen müssen ebenfalls unter der GPL
stehen und ihren Quellcode offenlegen.

**Name und Symbol:** „MeineBastelEcke“, „Gartenplaner“ und die App-Symbole sind nicht Teil der
Lizenzerlaubnis für abgewandelte Versionen. Wer eine eigene Version verbreitet, gibt ihr bitte einen
anderen Namen, ein anderes Symbol und eine andere App-ID.

### Fremde Teile

| Teil | Lizenz |
|---|---|
| [Godot Engine](https://godotengine.org) | MIT |
| `addons/loggie` ([Loggie](https://github.com/Shiva-Shadowsong/loggie)) | MIT, siehe `addons/loggie/LICENSE` |
| Schrift Patrick Hand SC (in Loggie) | SIL Open Font License, siehe Lizenzdatei daneben |
| Schrift Coffee Soda (in Loggie) | frei für private und kommerzielle Nutzung, siehe Lizenzdatei daneben |
