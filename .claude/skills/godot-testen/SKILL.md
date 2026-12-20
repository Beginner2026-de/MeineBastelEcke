---
name: godot-testen
description: Wie man Änderungen in MeineBastelEcke prüft, ohne die echten Nutzerdaten anzufassen - Kompilierprüfung, Headless-Tests mit Autoloads, Testdaten über XDG_DATA_HOME, Screenshots (auch Handy-Format), simulierte Touch-Eingaben und was zu tun ist, wenn der Godot-Editor offen ist. Laden, bevor Godot-Code getestet, ein Screenshot gemacht oder "godot" auf der Kommandozeile gestartet wird.
---

# Testen in MeineBastelEcke

## Grundregeln

- **Nie die echten Daten anfassen.** Sie liegen in `~/.local/share/godot/app_userdata/MeineBastelEcke/`
  (Gartenpläne in `garten/`, Pflanzen-Datenbank in `garten_datenbank/pflanzen.tres`).
  Für Tests `XDG_DATA_HOME` auf einen Ordner im Scratchpad setzen; bei Bedarf vorher eine **Kopie** der
  echten Daten dorthin legen (`godot/app_userdata/MeineBastelEcke/...`).
- **Ist der Godot-Editor des Nutzers offen** (`pgrep -af "godot.*-e"`), nicht im Projektordner testen:
  Gleichzeitige Läufe haben schon `.godot/uid_cache.bin` zerschossen (→ Autoloads `Nil`).
  Stattdessen eine Kopie verwenden:
  ```bash
  K=<scratchpad>/projekt
  rsync -a --exclude .git --exclude .godot --exclude build /home/mili/Projects/MeineBastelEcke/ $K/
  (cd $K && godot --headless --editor --quit)        # Import + Klassen-Cache in der Kopie
  ```
  Nach jeder Code-Änderung erneut `rsync` (ohne `.godot`), neuer Import nur bei neuen Dateien/`class_name`.
  Meldet der Testlauf „Failed to instantiate an autoload“ oder „Unrecognized UID“, fehlt in der Kopie
  `.godot/uid_cache.bin` → Kopie neu importieren (Befehl oben), dann erneut starten.

## 1. Kompilieren prüfen

```bash
cd <projekt> && timeout 300 godot --headless --editor --quit 2>&1 | grep -E "SCRIPT ERROR|Parse Error|ERROR"
```
„Unrecognized UID uid://cai3brn5qfu2v“ (Hauptszene) ist ein bekannter, harmloser Hinweis.
Zusätzlich alle Skripte laden: `load(p) as GDScript` und `can_instantiate()` prüfen (siehe Vorlage).

## 2. Headless-Test mit Autoloads

Ein `-s`-Skript wird kompiliert, bevor die Autoloads existieren. Darum zweiteilig:
- `scripts/lader.gd` (SceneTree) hängt per `load()` einen Node mit der eigentlichen Testlogik an.
- `scripts/test_logik_vorlage.gd` (Node) enthält die Tests und darf Autoloads und `class_name`s nutzen.

```bash
S=<scratchpad>; cp .claude/skills/godot-testen/scripts/*.gd $S/
# in lader.gd den Pfad zur Logik-Datei eintragen, Logik anpassen
cd <projekt oder kopie> && XDG_DATA_HOME=$S/xdg timeout 90 godot --headless -s $S/lader.gd > $S/test.log 2>&1
grep -vE "^\s*$" $S/test.log | grep -v "^\[1m\|^:\|^---\|^|" | tail -40
```
- Ausgabe immer in eine Datei umleiten; `| tail` direkt hinter godot puffert und ein Hänger zeigt nichts.
- Am Ende `get_tree().quit()`, sonst läuft der Prozess bis zum `timeout` (Exit 124).
- Private Funktionen per `obj.call("_name", ...)`, Felder per `obj.get("_feld")` erreichen.

## 3. Screenshots

Ohne `--headless` starten (rendert ein Fenster). Der Fenstermanager (Hyprland) kachelt das Fenster und
ignoriert `--resolution`/`window.size`. Für feste Größen deshalb in einen `SubViewport` rendern:
```gdscript
vp.size = Vector2i(2400, 1080)                  # physische Pixel (Handy quer)
vp.size_2d_override = Vector2i(1244, 560)       # logische Größe = physisch / Skalierung
vp.size_2d_override_stretch = true
vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
# Szene in vp hängen, root-Control.size = logische Größe, ein paar Frames warten, dann:
await RenderingServer.frame_post_draw
vp.get_texture().get_image().save_png(pfad)
```
Handy-Darstellung aktivieren: `godot -s lader.gd -- --touch --touch-dpi=400 --touch-fenster=2400x1080`.
`--touch-fenster` legt die Fenstergröße fest, mit der `TouchAnpassung` dp und Mindestgrößen rechnet – ohne das
rechnet es mit dem echten (Test-)Fenster und Knöpfe/Schrift werden zu groß oder zu klein.
Skalierung = `min(dpi/160*0.8, hoehe/560)` (siehe `TouchAnpassung.skalierung()`).
Bilder danach mit dem Read-Werkzeug ansehen; dem Nutzer den vollen Pfad nennen.

## 4. Touch simulieren

```gdscript
var e: InputEventScreenTouch = InputEventScreenTouch.new()
e.index = 0; e.position = fenster_pos; e.pressed = true
Input.parse_input_event(e)   # erzeugt bei Finger 0 zusätzlich eine linke Maustaste
```
Positionen müssen **Fenster**-Koordinaten sein:
`get_viewport().get_final_transform() * (control.get_global_transform() * lokale_pos)`.
Nach jedem Ereignis 2–3 Frames warten. Für Ziehen `InputEventScreenDrag` mit `relative` senden.

## 5. Daten-/Migrationstests

- Migration: echte DB nach `$S/xdgN/...` kopieren, `GartenDatenbankService.lade_datenbank()` aufrufen,
  Bericht im Log (`Pflanzen-Datenbank migriert: ...`), zweiten Aufruf prüfen (darf nichts mehr ändern).
- Neue Installation: leeren `XDG_DATA_HOME` nehmen → Standard-Datenbank wird angelegt.
- Vergleichen: gleiche Anzahl Pflanzen/Beziehungen/Deko bei migrierter und neuer Datenbank.

## Was dem Nutzer berichten

Was getestet wurde und was nicht (z. B. „nicht auf einem echten Handy“), mit den konkreten Zahlen
aus dem Log. Fehlgeschlagene Läufe ehrlich nennen.
