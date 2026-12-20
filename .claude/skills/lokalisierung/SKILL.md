---
name: lokalisierung
description: Übersetzen/Lokalisieren von MeineBastelEcke (Godot 4.7) - Sprachwahl in den Einstellungen, Klasse Sprache, locale/texte.csv (deutscher Text als Schlüssel, Spalten de/en), automatische Übersetzung von Label/Button/Tabs, tr()/tr_n() mit benannten Platzhaltern, Kontext, Mehrzahl, Zahlen, Schriften, Textlänge, Pseudolokalisierung und Testen. Laden, wenn Texte übersetzt, eine Sprache ergänzt, eine App (Gartenplaner, Sinus) übersetzbar gemacht oder neue sichtbare Texte geschrieben werden, die übersetzt werden sollen, und bei Fragen wie "warum ist das nicht übersetzt".
---

# Lokalisierung in MeineBastelEcke

Quellen: Godot-Doku „Internationalizing games“, „Localization using spreadsheets“, „Localization using gettext“
(docs.godotengine.org, Stand 4.x). Der Nutzer schreibt Deutsch; Ausgangssprache ist **Deutsch**.

## 1. Wie es im Projekt aufgebaut ist (Dez. 2026)

| Teil | Datei | Aufgabe |
|---|---|---|
| Texte | `locale/texte.csv` | Spalte `keys` = deutscher Originaltext, dann `de`, `en`; `_hinweis` = Kommentarspalte (wird beim Import übersprungen) |
| Import | `locale/texte.de.translation`, `…en.translation` | erzeugt der Godot-Editor beim Import der CSV – nicht von Hand bearbeiten |
| Sprache | `UI/sprache.gd` (`class_name Sprache`) | lädt die Übersetzungen, liest/speichert die Wahl, `TranslationServer.set_locale()` |
| Start | `ThemeManager._ready()` → `Sprache.einrichten()` | |
| Auswahl | `settings/settings_scren.tscn`, Knoten `OptionButton_sprache` + `settings/option_button_sprache.gd` | Einträge stehen in der Szene (ID 0 = Automatisch, ID n = `Sprache.SPRACHEN[n-1]`); das Skript wählt nur den aktuellen Eintrag aus und meldet die Wahl an `Sprache` |
| Gespeichert | `user://einstellungen.cfg`, `[sprache] code=""` | `""` = automatisch (Systemsprache) |

- Übersetzt sind: Hauptmenü, Einstellungen (alle Reiter), Update-Hinweis, `UpdateManager.status_text()`.
- **Noch nicht übersetzt** und darum mit `auto_translate_mode = DISABLED` ganz deutsch gehalten:
  Gartenplaner (`gartenplaner.gd _ready`) und Sinus-Simulation (Wurzelknoten in `sinusSimulation2.tscn`).
  Sonst würden einzelne gleichlautende Wörter („Speichern“, „Back“) mitübersetzt – halb übersetzt ist schlechter
  als gar nicht. Beim Übersetzen einer App: Texte in die CSV, dann die Sperre entfernen.
- Die Übersetzungen werden in `Sprache.UEBERSETZUNGEN` per Code registriert, nicht in den Projekteinstellungen
  (Projekt > Projekteinstellungen > Lokalisierung > Übersetzungen) – so muss `project.godot` nicht geändert werden,
  während der Editor offen ist. Nachteil: Die Editor-Vorschau (Ansicht > Übersetzung anzeigen) kennt sie nicht.
- Rückfallsprache: Projekteinstellung `internationalization/locale/fallback` (leer = `en`). Eine Systemsprache
  ohne Übersetzung (z. B. Französisch) zeigt darum Englisch.

## 2. Neue Texte schreiben (Regeln)

1. **Feste Texte** in Label, Button, CheckBox, Tabs (Knotenname/Titel), Menü-/Auswahl-Einträgen, Tooltips und
   Platzhaltern übersetzen sich **von selbst**, wenn der Text genau ein Schlüssel der CSV ist. Also: Text im
   Code/der Szene deutsch lassen und dieselbe Zeichenkette in die CSV.
2. **Zusammengesetzte Texte** nie mit `+` oder `%` aus Bruchstücken bauen, sondern ganzer Satz mit
   **benannten Platzhaltern** – die Wortstellung ist in jeder Sprache anders:
   ```gdscript
   lbl.text = tr("Neue Version {version} ist verfügbar.").format({"version": v})
   ```
   In der CSV steht der Schlüssel mit `{version}`; die Übersetzung behält den Platzhalter.
3. **Mehrzahl** nie mit `if n == 1` – andere Sprachen haben andere Regeln. `tr_n("{n} Pflanze", "{n} Pflanzen", n)`
   plus `?plural`-Spalte in der CSV (Godot ≥ 4.6, Aufbau siehe Abschnitt 4). Nur für ganze Zahlen ≥ 0.
4. **Mehrdeutige Wörter** („Schließen“ = Knopf vs. Abstand) mit Kontext: `tr("Schließen", "Knopf")` und
   `?context`-Spalte. Automatische Übersetzung von Knoten wirkt dann nicht – im Code `tr()` setzen.
5. **Nicht übersetzen**: Nutzerdaten (Gartennamen, Pflanzennamen aus der Datenbank, Dateinamen),
   Sprachnamen in der Sprachauswahl (immer in ihrer eigenen Sprache: „Deutsch“, „English“).
   Bei Knoten mit solchen Texten `auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED`.
6. **Sprachwechsel zur Laufzeit**: automatisch übersetzte Knoten wechseln sofort. Texte, die im Code mit `tr()`
   gebaut wurden, bei `NOTIFICATION_TRANSLATION_CHANGED` neu setzen (Vorlage: `update_einstellungen.gd`).
   Apps, die beim Theme-Wechsel ihre Oberfläche neu bauen, können das beim Sprachwechsel genauso machen.
7. **Platz**: Übersetzungen sind oft 30–40 % länger (Englisch meist kürzer, Französisch/Deutsch länger).
   Container statt fester Breiten, `autowrap_mode` für Erklärtexte, `clip_text` + Auslassungszeichen nur bei
   Namen. Reiter brauchen Innenabstand (ThemeManager setzt 14 px links/rechts).
8. **Zahlen/Datum**: SpinBox und ProgressBar formatieren selbst; sonst
   `TranslationServer.format_number(text, Sprache.aktuell())`. Monatsnamen u. ä. ebenfalls in die CSV.
9. **Schriften**: Die Standardschrift kann nur Latein. Für Kyrillisch/Chinesisch/Arabisch eine Noto-Schrift
   als Fallback ins Theme; Arabisch/Hebräisch spiegeln Container automatisch (RTL) – Pfeil-Symbole dann tauschen.

## 3. Sprache ergänzen (z. B. Französisch)

1. In `locale/texte.csv` Spalte `fr` anhängen (UTF-8 **ohne BOM**; LibreOffice oder ein Texteditor,
   nicht Excel – das speichert ANSI). Felder mit Komma, Zeilenumbruch oder `"` in Anführungszeichen,
   `"` darin verdoppeln.
2. Im Godot-Editor importieren (passiert beim Wechsel ins Editorfenster) → `texte.fr.translation`.
3. `Sprache.SPRACHEN` um `["fr", "Français"]` und `Sprache.UEBERSETZUNGEN` um den Pfad ergänzen, in
   `settings_scren.tscn` beim `OptionButton_sprache` einen Eintrag „Français“ mit der nächsten ID anhängen
   (im Editor: Inspector > Items). Reihenfolge der IDs = Reihenfolge in `SPRACHEN`.
4. Prüfen (Abschnitt 5). Bei Schriften außerhalb Latein: Punkt 9 oben.

## 4. CSV-Format (Godot ≥ 4.6)

```
keys,de,en,_hinweis
Einstellungen,Einstellungen,Settings,
Back,Zurück,Back,alter englischer Szenentext als Schlüssel
"Speichern fehlgeschlagen ({fehler})","Speichern fehlgeschlagen ({fehler})","Saving failed ({fehler})",
```
- Erste Zelle `keys`, Schlüssel eindeutig und Groß-/Kleinschreibung beachtet. Jede Sprachspalte voll ausfüllen
  (auch `de` = Schlüssel), damit nichts leer angezeigt wird.
- Spalten mit `_` am Anfang sind Kommentare.
- Mehrzahl: Spalte `?plural` (zweite Spalte) und Zeile `?pluralrule` für Sprachen mit eigener Regel.
- Kontext: Spalte `?context` (nach `?plural`).
- Für viele Texte/Übersetzer ist gettext (`.po`, Vorlage per Projekteinstellungen > Lokalisierung >
  Vorlagenerstellung, `msgmerge` zum Aktualisieren) besser: eine Datei je Sprache, gut für Git, Poedit/Weblate.
  Für dieses Projekt reicht die CSV.

## 5. Testen

- Skript/Tests: `Sprache.setze("en")`, dann `tr("Einstellungen") == "Settings"` oder `knopf.atr(knopf.text)`
  (`atr` beachtet `auto_translate_mode`). Vorlage: Sprachtest im Scratchpad (`sprachtest.gd`).
- Start in einer Sprache: `godot --path . --language en` (Engine-Argument, also vor einem `--`);
  steht die Sprachwahl auf „Automatisch“, übernimmt `Sprache` diese Sprache.
- **Pseudolokalisierung** (Projekteinstellungen, erweitert: `internationalization/pseudolocalization`) verlängert
  Texte und setzt Akzente: zeigt, was nicht übersetzbar ist und welche Layouts bei langen Texten brechen.
  Nur zum Testen einschalten, nicht committen. Dasselbe gilt für `internationalization/locale/test`.
- Neue CSV in der Testkopie: `godot --headless --editor --quit` importiert sie (Skill godot-testen).

## 6. Checkliste

- [ ] Jeder neue sichtbare Text steht als Schlüssel in `locale/texte.csv`, alle Sprachspalten gefüllt.
- [ ] Zusammengesetzte Texte als ganzer Satz mit `{platzhalter}` über `tr().format()`.
- [ ] Keine Mehrzahl per `if`, keine Satzbausteine; Nutzerdaten nicht übersetzt.
- [ ] Layout hält längere Texte aus (Container, Umbruch); in beiden Sprachen angesehen.
- [ ] Im Code gebaute Texte werden bei `NOTIFICATION_TRANSLATION_CHANGED` erneuert.
- [ ] CSV im Editor importiert, `.translation`-Dateien vorhanden.
