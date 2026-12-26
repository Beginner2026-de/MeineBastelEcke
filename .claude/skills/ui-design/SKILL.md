---
name: ui-design
description: UI- und UX-Gestaltung für MeineBastelEcke nach mobilen Design-Richtlinien (Material Design 3, Android-Barrierefreiheit, App-Design-Prozess) - Designsystem/Tokens, Fenstergrößenklassen und Layout für Handy/Tablet/PC, Tippziele, Typografie, Farben und Kontrast, Navigation, Zustände und Feedback, Prüf-Checkliste. Laden, bevor ein Bildschirm, Dialog, Menü, Panel oder eine Komponente neu gestaltet oder umgebaut wird, bei "sieht schlecht aus / zu klein / unübersichtlich / auf dem Handy schlecht bedienbar" und bei Farb- oder Theme-Änderungen.
---

# UI-Design für MeineBastelEcke

Quellen: Material Design 3 (m3.material.io, über die Android-Entwicklerdoku gelesen), Android-Barrierefreiheit,
App-Design-Prozess von pixel2tech und codana (Dez. 2026). Umsetzung in Godot: Skill `godot-gdscript`,
Prüfen per Screenshot: Skill `godot-testen`.
PC-spezifisches (Tastatur, Maus, Menüs, Dialoge, Fenster): Skill `ui-design-pc`.

## 1. Vorgehen (Prozess im Kleinen)

1. **Kernaufgabe in einem Satz** festhalten („Pflanze ins Beet setzen“). Jeder Bildschirm hat **eine** Hauptaufgabe;
   braucht man für die Kernaufgabe eine Erklärung, ist das Design noch nicht fertig.
2. **Ablauf vor Optik**: Wege, Abzweigungen, Fehlerfälle skizzieren. Für jeden Bildschirm die Zustände
   **leer, lädt, Fehler, Erfolg** (und ggf. offline) mitdenken, nicht nur den Normalfall.
3. **Komponenten statt Einzelbildschirme**: erst prüfen, ob `GartenTheme` (bzw. das Theme der App) schon einen
   Baustein hat; sonst den Baustein dort ergänzen und wiederverwenden.
4. **Nach Nutzerzielen gruppieren**, nicht nach Technik (Navigationsprobleme sind meist Strukturprobleme).
5. **Prüfen** mit Screenshots in mehreren Größen (Abschnitt 8) und, wenn möglich, vom Nutzer am Handy ausprobieren
   lassen: Wo zögert er, tippt daneben, fragt nach? Kleine Änderung → erneut prüfen.

## 2. Designsystem = Tokens + Komponenten

- **Eine Quelle** für Farben, Schriftgrößen, Abstände, Radien: im Gartenplaner `GartenTheme`
  (liest Grundfarben aus `ThemeManager`). Keine Farben/Größen hart im Bildschirmcode; neue Werte als Konstante
  oder Funktion dort anlegen.
- **Farbrollen** wie Material: Primär (wichtigste Aktion, aktive Zustände) = `akzent()`, Flächen
  `panel_farbe()`/`karte_farbe()`, Text auf Flächen `text_primaer()`/`text_sekundaer()`, Gefahr `AKZENT_GEFAHR`.
  Immer das passende „on“-Paar verwenden (Text auf Akzent = `akzent_text()`), nie zwei Akzentfarben aufeinander.
- **Betonung abstufen** wie Material-Knöpfe: höchste = `primaer` (pro Bereich höchstens eine), mittlere =
  `werkzeug_aktiv`/`neutral`, niedrige = `ghost`; zerstörend = `gefahr`.
- **Radien-Skala** (Material Shapes): 4 · 8 · 12 · 16 · 24, Pillen = voll rund (99). Gleiches Element → gleicher Radius.
- **Zustände jeder Komponente** gestalten: normal, gedrückt, aktiv/ausgewählt, deaktiviert, Fokus, Fehler.

## 3. Maße, Raster, Tippziele

- **8er-Raster** für Abstände und Größen (8, 16, 24, 32 …), **4er** für Kleines (Symbole, Abstand Text–Icon).
- **Tippziele mindestens 48 dp**, auch wenn das Sichtbare kleiner ist (Trefferfläche größer machen);
  Abstand zwischen Zielen ≥ 8 dp. Mit Maus dürfen Ziele kleiner sein.
- **Schrift**: Fließtext nie unter **12 sp**, besser 14–16.
- **Umrechnung in diesem Projekt**: Godot rechnet in logischen Pixeln. Wie viele px ein dp sind, hängt vom
  Gerät ab: Auf dem Handy quer begrenzt die Mindesthöhe von 560 px die Skalierung (400 dpi: 1 dp ≈ 1,3 px),
  auf Tablets gilt 1 dp = 1,25 px. Nie selbst rechnen, sondern:
  - `TouchAnpassung.px_pro_dp()`, `min_tipp()` (48 dp in px), `min_schrift()` (12 sp in px);
  - Schrift immer über `GartenTheme.schrift(px_am_pc)` (macht alle `mache_*`/`style_*` schon): am PC ≥ 12 px,
    auf Touch × 1,15 und ≥ 12 sp – die Abstufung bleibt;
  - `GartenTheme.tipp_polster(schrift, polster)` für Innenabstände von Tabs u. ä., die keine Knöpfe sind.
  `TouchAnpassung` setzt allen Knöpfen, Eingaben und SpinBoxen Mindesthöhe (Knöpfen auch Mindestbreite) =
  `min_tipp()` und macht Menüeinträge (auch von Auswahlfeldern) groß genug.
  Stand Dez. 2026: Handy quer in allen 4 Themes 100 % der Tippziele ≥ 48 dp, keine Schrift < 12 sp.
- Was dadurch höher wird, muss scrollen können: Popups mit festem Kopf und `ScrollContainer` darunter
  (Vorlage: Filterfenster in `PflanzenFilterLeiste._passe_fenster_an`).
- **Keine Funktion nur per Geste oder Hover**: Zoom hat auf Touch `+`/`−`-Knöpfe unten rechts auf der
  Zeichenfläche; langes Antippen (0,5 s) zeigt den Tooltip als Blase (`TouchLangDruck`, für alle Apps) und
  löst den Knopf dann nicht aus. Wichtige Erklärungen also in `tooltip_text` bzw. `_get_tooltip()` legen.
- Statuszeile auf Touch: ein kurzer Satz, der ganz hineinpasst (`_status_text_kurz`), keine Mauskoordinaten.

## 4. Typografie (Material-Typo-Skala, Größe/Zeilenhöhe in sp)

| Rolle | L | M | S | Verwendung |
|---|---|---|---|---|
| Display | 57/64 | 45/52 | 36/44 | kaum nötig |
| Headline | 32/40 | 28/36 | 24/32 | Bildschirm-/Dialogtitel |
| Title | 22/28 | 16/24 | 14/20 | Abschnitts- und Kartentitel (Medium-Gewicht) |
| Body | 16/24 | 14/20 | 12/16 | Fließtext, Beschreibungen |
| Label | 14/20 | 12/16 | 11/16 | Knöpfe, Chips, Badges |

Eine App braucht meist nur **4–5** dieser Stufen: z. B. Headline S, Title M, Body M, Body S, Label M.
Hierarchie über Größe **und** Gewicht/Farbe (Primär- vs. Sekundärtext), nicht über viele Größen.

## 5. Farbe & Kontrast

- Text ≥ **4,5:1** zum Hintergrund (große Schrift ≥ 18 sp oder fett ≥ 14 sp: ≥ 3:1).
- Symbole, Rahmen von Eingabefeldern, Flächen-Abgrenzungen ≥ **3:1**.
- **Bedeutung nie nur über Farbe** (gut/schlecht-Nachbarn: zusätzlich Text, Symbol oder Abschnittstitel).
- Prüfen: `python3 .claude/skills/ui-design/scripts/kontrast.py "#vorne" "#hinten" …`
- Im Code nicht raten, sondern `GartenTheme.lesbar(farbe, [hintergründe])` nehmen: hellt/dunkelt die Farbe so weit
  auf, dass sie ≥ 4,5:1 auf allen genannten Flächen hat (ohne Liste: Panel, Karte, Akzent-Fläche).
  Gefüllte Knöpfe: `flaeche_fuer_text(flaeche, text)`; Text auf Akzent: `akzent_text()`;
  Sekundärtext: `text_sekundaer()` (schon lesbar). Messen: `GartenTheme.kontrast(a, b)`.
- Hell **und** dunkel prüfen (ThemeManager hat beide).

## 6. Layout nach Fenstergröße (Material Window Size Classes)

| Breite | Klasse | typisch | Layout / Navigation |
|---|---|---|---|
| < 600 dp | compact | Handy hochkant | eine Spalte; Nebeninhalte in Bottom-Sheet/Menü; Navigationsleiste unten (≤ 5 Ziele) |
| 600–839 | medium | Tablet hochkant, Handy quer | zwei Bereiche 50/50 möglich; Navigation Rail |
| 840–1199 | expanded | Tablet quer | Haupt 70 % / Nebenbereich 30 %; Rail oder Drawer |
| 1200–1599 | large | großes Tablet, kleiner PC | dauerhafte Seitenleisten |
| ≥ 1600 | extra large | PC | wie large, mehr Luft |

Höhe < 480 dp (**Handy quer**) ist „compact height“: keine zwei festen Leisten plus Kopf- und Fußzeile
stapeln; Kopfleiste schlank, Nebeninhalte einklappbar. Die Apps hier sind im Querformat → das ist der Handy-Normalfall.

Standard-Layouts:
- **Liste–Detail** (z. B. Pflanzen-Datenbank): breit = beide nebeneinander; schmal = erst Liste, Tippen öffnet
  Detail, Zurück führt zur Liste.
- **Hauptinhalt + Nebenbereich** (z. B. Zeichenfläche + Inspector): expanded 70/30, medium 50/50,
  compact Nebenbereich als Sheet oder per Knopf ein-/ausblendbar.
- **Raster/Feed** (Kataloge, Kacheln): Spaltenzahl aus Mindestbreite pro Kachel berechnen (`HFlowContainer`
  oder `GridContainer.columns = maxi(1, breite / min_kachel)`).

Beispiele im Projekt (Handy/Tablet, `TouchAnpassung.aktiv`) – so wird verdichtet, ohne Inhalt wegzunehmen:
- **Filter hinter einem Knopf**: `PflanzenFilterLeiste._baue_kompakt` – Suchfeld + „Filter (n)“, Art/Themen/Merkmale
  in einem `PopupPanel` mit „Fertig“/„Zurücksetzen“; darunter eine Zeile „Aktiv: …“ als sichtbarer Zustand.
- **Selten Gebrauchtes auf Tipp**: Legende der Beet-Leiste hinter „?“ (`BeetPalette._baue_kopf_kompakt`).
- **Mehrere Aktionen in eine Zeile**, kurze Beschriftung + Tooltip mit dem langen Text (Werkzeug-Raster in
  `GartenWerkzeuge._baue_werkzeuge_kompakt`).
- **Seitenleisten einklappbar** (`GartenSeitenleiste`, `ui/szenen/seitenleiste.tscn`): höchstens 1/3 der
  Fensterbreite, mindestens so breit wie der Inhalt; Griff an der Innenkante – antippen = zum Rand einklappen,
  ziehen = Breite. Dazu oben auf der Zeichenfläche (PC und Handy) die Knöpfe „Werkzeuge“/„Pflanzen“ (links) und
  „Details“ (rechts), `LeistenKnoepfe` in `ui/szenen/leisten_knoepfe.tscn`. Die rechte Leiste öffnet sich nie von
  selbst (Nutzerwunsch), nur über Griff oder „Details“ (`gartenplaner.gd` `_zeige_details`). Lange Texte in Leisten umbrechen (`autowrap_mode`, `HFlowContainer`),
  sonst braucht die Leiste mehr als 1/3 und der Inhalt wird abgeschnitten.
- PopupPanel-Höhe erst nach einem Frame setzen (umbrechende `HFlowContainer` kennen ihre Höhe sonst noch nicht);
  keine `schatten_box` im Popup (Schatten wird am Fensterrand abgeschnitten).

Umsetzen über die **Fenstergröße, nicht „ist Handy“**: Größe kann sich ändern (Drehen, Split-Screen, Fenster).
In Godot: auf `get_viewport().size_changed` reagieren und anhand von
`get_viewport_rect().size × 0,8` (logische px → dp, bei aktiver TouchAnpassung) die Klasse bestimmen.
`TouchAnpassung.aktiv` nur für Eingabe-Unterschiede (Finger vs. Maus) verwenden.

## 7. Interaktion, Navigation, Feedback

- **Hauptbereiche mit einem Tipp erreichbar**; tiefe Menüs vermeiden. Zurück verhält sich vorhersehbar
  (Detail → Liste → Übersicht).
- **Jede Aktion bestätigt sich sichtbar** (Toast, Zustandswechsel des Knopfs, Markierung). Lange Vorgänge
  zeigen Fortschritt oder überbrücken sinnvoll.
- **Rückgängig statt Nachfragen**, wo möglich (z. B. „Sortieren rückgängig“); Nachfrage nur bei echtem Datenverlust.
- **Fehlermeldungen sagen, wie man es löst** („Bitte einen Namen eingeben“), nicht nur, dass etwas schiefging.
- **Keine Funktion nur per Geste, Hover, Rechtsklick oder Doppelklick**: immer auch ein sichtbarer Knopf
  (Wischen zum Löschen → zusätzlich Löschknopf). Tipp-Aktionen beim Loslassen ohne Bewegung auslösen.
- **Vertraute Muster** der Plattform nutzen (Material auf Android): Bottom-Sheet, Chips für Filter,
  Menüknopf für Zusatzaktionen, Floating-Button für die eine Hauptaktion.
- Bedienelemente immer **beschriften** (Text oder Tooltip); reine Symbole nur bei sehr bekannten Zeichen.

## 8. Checkliste vor dem Abschluss

- [ ] Kernaufgabe ohne Erklärung lösbar? Eine Hauptaktion pro Bereich deutlich hervorgehoben?
- [ ] Screenshots: PC (z. B. 1920 × 1080), Handy quer (2400 × 1080 @ 400 dpi) und Tablet
      (2560 × 1600 @ 280 dpi) – siehe Skill `godot-testen`. Nichts abgeschnitten, nichts überlappt, lange Texte gekürzt.
- [ ] Tippziele ≥ 48 dp bzw. bekannte Abweichung nicht verschlimmert; Abstände im 8er-Raster.
- [ ] Kontraste mit `kontrast.py` geprüft, hell und dunkel; Bedeutung nicht nur über Farbe.
- [ ] Zustände leer / Fehler / Erfolg vorhanden; jede Aktion gibt Rückmeldung.
- [ ] Alles auch ohne Hover, Rechtsklick und Gesten erreichbar.
- [ ] Neue Farben/Größen als Token im Theme, nicht im Bildschirmcode.
