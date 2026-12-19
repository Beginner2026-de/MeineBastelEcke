# MeineBastelEcke
## Eine Samlung von Programmen die ich haben wollte also hab ich sie erstellt

## Neue Version veröffentlichen

Versionsnummer in eckigen Klammern in die Commit-Nachricht schreiben und auf `master` pushen:

```bash
git commit -m "[v1.2.0] Gartenplaner: Beete drehen"
git push
```

GitHub baut dann die Programme für Windows und Linux und legt ein Release `v1.2.0` an
(siehe `.github/workflows/release.yml`). Ohne `[vX.Y.Z]` wird nichts gebaut,
`[v1.3.0-beta]` wird eine Vorabversion. Jede Nummer darf es nur einmal geben.

Das Programm prüft beim Start, ob es ein neueres Release gibt, und zeigt im Hauptmenü einen Hinweis
mit Download-Knopf. Einstellbar unter Einstellungen → Updates (auch eine andere Quelle als GitHub).
