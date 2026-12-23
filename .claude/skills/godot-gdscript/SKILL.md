---
name: godot-gdscript
description: Code-Regeln und Stolperfallen für GDScript in MeineBastelEcke (Godot 4.7). Immer laden, bevor .gd-Dateien in diesem Projekt geschrieben oder geändert werden, auch bei kleinen Änderungen, neuen Klassen, UI im Code, Autoloads, Touch/Handy-Anpassung oder Fehlern wie "Identifier not found" / "Nonexistent function in base Nil".
---

# GDScript in MeineBastelEcke

Projekt: Godot **4.7.2** (`/usr/bin/godot`), Projektwurzel `/home/mili/Projects/MeineBastelEcke`.
Mehrere Apps unter einem Hauptmenü (`Hauptmenü/`, `Sinus-Simulation2/`, `Gartenplaner/`), gemeinsamer Code in `utils/` und `UI/`.
Der Nutzer spricht Deutsch und programmiert als Hobby: Bezeichner, Kommentare, UI-Texte und Log-Meldungen auf **Deutsch**.

## Stil (strikt einhalten)

- **Immer explizite Typen**, nie `:=`. Auch Schleifenvariablen: `for e: PflanzeEintrag in liste:`.
  Ausnahme nur, wo der Typ wirklich `Variant` ist: `for item: Variant in obj.get("pflanzen", []):`.
- Typisierte Arrays: `var ids: Array[String] = []`. Einem typisierten Array-Feld nie ein untypisiertes
  Array zuweisen, sondern `assign()` (Godot wirft sonst zur Laufzeit einen Fehler).
- `class_name` für jede wiederverwendbare Klasse; Doc-Kommentare mit `##` direkt über Klasse/Funktion.
- Sichtbare Texte sind übersetzbar (Skill `lokalisierung`): fester deutscher Text als Schlüssel in
  `locale/texte.csv`, zusammengesetzte Texte mit `tr("… {name} …").format({...})`, nie aus Bruchstücken.
- Namen deutsch, Umlaute in Bezeichnern umschreiben (`groesse`, `pruefe`, `loeschen`); in Texten echte Umlaute.
- Private Member mit `_` (`_plan`, `_baue_ui()`), Signale im Partizip/Präsens (`geometrie_geaendert`, `pflanze_platziert`).
- Mehrzeilige Ausdrücke mit `+`/`or` außerhalb von Klammern brauchen ein `\` am Zeilenende.
- Lambdas sind erlaubt (`(func() -> void: _passe_an(ctrl)).call_deferred()`), auch in statischen Funktionen.
- `match` mit `_:` als Rest; Konstanten als `const NAME: Typ = ...`.
- Keine Emojis im Code-UI erfinden: Die Standardschrift hat viele Symbole nicht (▾ ▸ sind riskant, ● • ← ✕ · × – gehen).

## Autoloads (in `project.godot`, per UID eingetragen)

| Name | Datei | Zweck |
|---|---|---|
| `ThemeManager` | `UI/ThemeManager.gd` | Farben/Schrift; ruft beim Start `TouchAnpassung.einrichten()` |
| `SaveManager` | `utils/SaveManager/SaveManager.gd` | Ressourcen speichern/laden unter `user://<app>/<name>.tres` |
| `DateiBus` | `utils/SignalManager/DateiBus.gd` | Signale der Speicher-Popups (laden/löschen/umbenennen) |
| `Loggie` | `addons/loggie` | Logging: `Loggie.info/notice/warn/error/debug(...)` – statt `print` |
| `UpdateManager` | `utils/UpdateManager/UpdateManager.gd` | Update-Prüfung gegen GitHub-Releases |

- Autoloads existieren nur zur Laufzeit. Ein mit `godot -s skript.gd` gestartetes Skript, das sie direkt
  nennt, kompiliert nicht → siehe Skill `godot-testen`.
- Fehler `Invalid call ... in base 'Nil'` bei einem Autoload heißt fast immer: Autoload nicht geladen,
  meist wegen kaputtem `.godot/uid_cache.bin` (Meldung „Unrecognized UID“). Lösung: Editor schließen,
  `.godot/uid_cache.bin` löschen, Projekt neu öffnen. Nicht löschen, solange der Editor läuft
  (er schreibt seinen Stand beim Beenden zurück).

## Speichern & Laden (gemeinsam für alle Apps)

```gdscript
var fehler: Error = SaveManager.speichern(resource, "garten", datei_name)   # user://garten/<datei_name>.tres
var res: Resource = SaveManager.laden(SaveManager.pfad_von("garten", name))
_zeige_toast(SaveManager.meldung(fehler))
```
Popups: `utils/SaveManager/Popup_zum_speichern`, `Popup_zum_laden`, `Popup_umbennen` (Klassen `POPUP_ZUM_...`,
statisch `oeffnen(...)`). Das Lade-Popup meldet über `DateiBus.speicherstand_laden_gedrückt(pfad)`;
jede App prüft mit `SaveManager.app_aus_pfad(pfad)`, ob der Pfad zu ihr gehört.
Datenformate mit Versionsfeld versehen und beim Laden migrieren (Beispiel: `PflanzenMigration`).

## UI wird im Code gebaut

Die Apps bauen ihre Oberfläche überwiegend in `_ready()`/`_baue_ui()` statt in `.tscn`.
- Im Gartenplaner alle Bausteine über `GartenTheme` holen (`mache_button(text, typ)`, Typen: `neutral`,
  `primaer`, `gefahr`, `werkzeug_aktiv`, `ghost`; `mache_label`, `mache_eingabe`, `mache_auswahl`,
  `mache_checkbox`, `mache_cm_spin`, `mache_badge`, `mache_hinweis`, `box()`, `leere(container)`).
  Farben nie hart codieren, sondern `GartenTheme.text_primaer()`, `akzent()`, `AKZENT_*` usw.
- Neu aufbauen statt mutieren: Container mit `GartenTheme.leere()` leeren und neu füllen.
  `leere()` nutzt `queue_free` → Kinder sind im selben Frame noch da (Indizes/`get_child_count` beachten).
- Dialoge sind `ColorRect`-Overlays mit `CenterContainer` + `PanelContainer`; Größe immer über
  `GartenTheme.fenster_groesse(Vector2(…), self)` begrenzen, damit sie aufs Handy passen.
- Labels mit langem Text: `clip_text = true` + `text_overrun_behavior`, sonst wird das Fenster breiter.
- Neue Steuerelemente in Listen: `ScrollContainer` mit `horizontal_scroll_mode = SCROLL_MODE_DISABLED`.

## Handy & Tablet (`UI/touch_anpassung.gd`)

- `TouchAnpassung.aktiv` ist true auf Android/iOS (oder am PC mit `godot -- --touch --touch-dpi=400`).
- Es skaliert das Fenster nach DPI (`content_scale_size`), setzt Knöpfen/Eingaben eine Mindestgröße von 48 dp
  (`TouchAnpassung.min_tipp()`), stellt Knöpfe/Karten in ScrollContainern auf `MOUSE_FILTER_PASS`, damit Wischen
  scrollt, und legt `TouchLangDruck` an (langes Antippen zeigt Tooltips). Schriftgrößen über `GartenTheme.schrift()`.
- Nur bei Antippen, nicht beim Wischen: OptionButton/MenuButton öffnen beim Loslassen (`_nur_bei_tippen_oeffnen`);
  LineEdit, TextEdit, SpinBox und TabBar (auch in TabContainer) betreut `TouchTippFilter`: Sie stehen auf
  `MOUSE_FILTER_IGNORE`, solange sie nicht bearbeitet werden, und werden erst bei einem Tipp aktiviert.
  `mouse_filter` dieser Felder darum nicht selbst setzen; Felder in eigenen `Window`s sind ausgenommen.
- Am PC richtet `FensterAnpassung` das Fenster ein (Mindestgröße 1024 × 640, Größe merken, neu anordnen statt verkleinern).
- Für kompakte Varianten auf Touch `if TouchAnpassung.aktiv:` verwenden (Beispiel: `GartenKopfleiste._baue_kompakt`).
- Zeichenflächen: Godot macht aus dem ersten Finger eine linke Maustaste (Gerät `InputEvent.DEVICE_ID_EMULATION`).
  Zwei-Finger-Gesten über `InputEventScreenTouch/ScreenDrag` selbst auswerten und währenddessen die
  emulierten Mausereignisse ignorieren (Vorlage: `GartenCanvas._touch`, `_touch_ziehen`, `_brich_ziehen_ab`).
- Keine Funktionen nur per Hover oder Rechtsklick anbieten; Tipp-Aktionen erst beim Loslassen ohne Bewegung auslösen.

## Neue App ins Hauptmenü

1. Ordner `MeineApp/` mit Hauptszene.
2. Knopf in `Hauptmenü/hauptmenü.tscn` + Handler `get_tree().change_scene_to_file("res://MeineApp/....tscn")`.
3. Zurück zum Menü: `change_scene_to_file("res://Hauptmenü/hauptmenü.tscn")`; als eigene App
   (Feature-Tag, siehe Skill `release-und-android`) stattdessen `get_tree().quit()`.

## Nach jeder Änderung

Kompilieren prüfen (siehe `godot-testen`): Parse-Fehler zeigen sich erst beim Import oder Laden.
Nicht committen oder pushen, ohne dass der Nutzer es verlangt.
