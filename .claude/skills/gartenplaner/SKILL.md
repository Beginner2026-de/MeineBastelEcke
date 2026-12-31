---
name: gartenplaner
description: Aufbau, Datenmodell und Regeln der Gartenplaner-App in MeineBastelEcke - Controller, Zeichenfläche, Seitenleisten, Pflanzen-Datenbank mit Versionen und Migration, Pflanzen-/Deko-Katalog, Merkmale und Filter, Mischkultur-Beziehungen, Abstands- und Sortierregeln, Rasen/Bäume, Anbau-Übersicht, Speichern. Laden bei jeder Arbeit an Gartenplaner/ - neue Pflanzen oder Deko, Datenbank-Änderungen, UI im Garten, Bugs beim Zeichnen, Sortieren oder Speichern.
---

# Gartenplaner

Alles liegt in `Gartenplaner/`. Einheit überall **Zentimeter**. Für GDScript-Stil siehe Skill `godot-gdscript`,
zum Testen `godot-testen`.

## Aufbau

```
gartenplaner.gd            Controller: baut die Oberfläche, verbindet Signale, entscheidet, speichert/lädt
ui/kopfleiste.gd           GartenKopfleiste (oben; auf Touch kompakt mit Menüs "Ansicht"/"Datei")
ui/garten_canvas.gd        GartenCanvas: Kamera, Zeichnen, Maus/Touch, Auswahl, Beet-Modus
ui/objekt_zeichner.gd      zeichnet Plan-Objekte nach typ/stil; Deko über ui/deko_zeichner.gd
ui/links_werkzeuge.gd      Übersicht: Werkzeuge, Deko-Katalog mit DekoFilterLeiste
ui/links_beet_palette.gd   Beet/Rasen offen: Pflanzenliste mit PflanzenFilterLeiste, Sortieren
ui/rechts_*.gd             Garten-Einstellungen | Objekt-Inspector | Pflanzen-Steckbrief
ui/seitenleiste.gd         GartenSeitenleiste (Szene ui/szenen/seitenleiste.tscn): Rahmen links/rechts, ≤ 1/3 breit, Griff zum Einklappen/Ziehen
ui/dialoge/                Pflanzen-DB (+ DekoKatalogAnsicht), Anbau-Übersicht, Neuer Garten
ui/garten_theme.gd         GartenTheme: alle Farben und UI-Bausteine
ui/szenen/*.tscn           neue UI-Teile als Szenen (Aufbau im Editor änderbar), Skript daneben in ui/
                           z. B. auswahl_anzeige.tscn (unten mittig: Auswahl/Werkzeug + "Fertig")
data/                      Datenbank, Katalog, Migration, Services (siehe unten)
tools/pflanzen_icons.py    erzeugt assets/pflanzen/<id>.svg für Katalog-Pflanzen
```
Regel: UI-Teile **melden nur per Signal**, der Controller entscheidet und ruft `_aktualisiere_leisten()`.

## Plan-Datenmodell (`GartenPlan`, gespeichert unter `user://garten/<name>.tres`)

`plan.objekte: Array[Dictionary]`, Reihenfolge = Zeichenreihenfolge (hinten zuerst):
```
{id, typ, name, pos: Vector2, groesse: Vector2, rotation_deg, farbe, stil,
 pflanzen: [{instanz_id, pflanze_id, pos (lokal zur Fläche), notiz}],   # nur bepflanzbare
 deko_id,                                                             # nur typ "deko"
 gesperrt: bool}                       # optional; fehlt er, ist nur Rasen gesperrt (ist_gesperrt())
```
Gesperrte (fixierte) Objekte: Ziehen darauf verschiebt die Ansicht, keine Griffe, keine Pfeiltasten;
Checkbox „Position fixieren“ im Objekt-Inspector.
Typen in `GartenObjektFactory`: `pflanzbeet`, `gruenflaeche`, `huette`, `terrasse`, `mauer`, `steinplatte`,
`stein`, `deko`. `ist_bepflanzbar(typ)` = Beet oder Rasen.
**Drehen**: alle Objekte (auch Beet/Rasen) über `rotation_deg` um die Mitte – Dreh-Griff über der oberen Kante
(`GRIFF_DREHEN`, rastet nahe 15° ein, Umschalt = frei) oder Feld „Drehung“. Umrechnen immer über
`GartenGeometrie` (`zu_lokal`/`zu_welt`, `enthaelt`, `umschliessendes_rect[_in]`): Pflanzen-`pos` ist lokal
ab der linken oberen Ecke des **ungedrehten** Objekts und dreht so automatisch mit. Nie `beet.pos + pflanze.pos`.
**Freie Form** (`GartenObjektFactory.kann_form`: Beet, Rasen, Hütte, Terrasse): `obj["form"]` = Ecken lokal (3–48),
fehlt = Rechteck. `groesse` umschließt immer die Form, kleinste Ecke bei (0,0) – nur über
`GartenGeometrie.setze_form(obj, punkte, merke_stand(obj))` ändern (hält Ecken und Pflanzen in der Welt fest),
beim Skalieren `strecke_form`. Umriss/Erde: `umriss_lokal`, `boden_lokal(obj, rahmen)`, `liegt_innen`, `klemme_in`.
UI: Knopf „Form ändern“ in `AuswahlAnzeige` → `canvas.form_modus` (Ecken ziehen, „+“ auf Kantenmitte = neue Ecke,
„Ecke löschen“, „Rechteck“, „Fertig“/Esc). Kreuzende Kanten werden abgelehnt (`ist_gueltige_form`); Pflanzen
neben der Erde rücken nach dem Loslassen auf die Erde. Sortierer/Bepflanzer beschränken auf die Form
(`zonen` = Erde nach innen versetzt). `.garten`-Datei speichert `form` als `[[x,y], …]` (geprüft).
Deko-Objekte speichern eine Kopie von Größe/Farbe/Stil, damit alte Pläne gleich aussehen.
Der Controller merkt sich `_speicher_datei`: ist ein Speicherstand offen, speichert „Speichern“ direkt dorthin,
sonst (neuer Garten, Beispiel) fragt er nach dem Namen.

### Als Datei auf dem PC, zuletzt bearbeiteter Garten (`data/garten_datei.gd`, `GartenDatei`)

- PC und Android (`GartenDatei.verfuegbar()`): Datei-Menü „Als Datei speichern…“ / „Datei öffnen…“, Dialog aus
  `ui/szenen/garten_datei_dialog.tscn` (nativer Dialog des Systems, sonst Godots FileDialog).
- Android (ab Godot 4.6, SAF): Die Dateiauswahl liefert `content://…`-Adressen statt Pfaden; FileAccess kann sie
  direkt lesen/schreiben. Keine Endung anhängen (`mit_endung`), Namen über `anzeige_name` zeigen, Filter leer lassen
  (Android kennt `.garten` nicht), Zugriff mit `behalte_zugriff()` (AndroidRuntime.updatePersistableUriPermission)
  dauerhaft halten, sonst klappt das Öffnen beim nächsten Start nicht. Braucht Android 10 (API 29) oder neuer.
- Format `.garten` = lesbares JSON (`format`, `version`, `plan`), Vector2 als `[x, y]`, Farben `"#rrggbbaa"`.
  **Nie .tres für fremde Dateien** – Ressourcen können Skripte ausführen. Beim Laden prüft `_objekt_aus` jedes Feld
  (unbekannter Typ/keine Position = Objekt verworfen, falsche Werte = Standard); Format erweitern → `VERSION` erhöhen.
- Ist eine Datei offen (`_externe_datei`), speichert „Speichern“/Strg+S dorthin; sonst in den Speicherstand.
- Merker `user://garten_zuletzt.cfg` (art `intern`/`datei`, pfad, letzter Ordner): wird bei jedem Speichern/Öffnen
  gesetzt; beim Start öffnet `_lade_zuletzt_bearbeiteten()` diesen Garten, fehlt er, den ersten Speicherstand.

## Pflanzen-Datenbank

Eine Ressource `PflanzenDatenbank` in `user://garten_datenbank/pflanzen.tres` mit `eintraege`
(`PflanzeEintrag`), `beziehungen` (`PflanzenBeziehung`, ungerichtet, je Paar einmal) und `deko_eintraege`
(`DekoEintrag`). Sie ist die **einzige Quelle**; der Nutzer kann alles im Dialog ändern.

Herkunft der Standardwerte:
- `GartenDatenbankService.erstelle_standard_datenbank()`: die ersten 60 Pflanzen + ihre Beziehungen (`_b(...)`).
- `PflanzenWuchsDaten`: Wuchs/Wurzel/Keimrate der 60 alten Pflanzen.
- `PflanzenKatalog`: `BESTAND` (Art, Blüte, Merkmale der alten 60), `NEUE_PFLANZEN` (eine JSON-fähige Zeile
  pro Pflanze, Felder 0–22: id, name, familie, art, mehrjaehrig, licht, wasser, naehrstoff, tmin, tmax, frost,
  vorzucht, aussaat, ernte, bluete, farbe, hoehe, breite, wurzel_b, wurzel_t, keimrate, "merkmale", text)
  und `BEZIEHUNGEN` (`[a, b, gut: bool, grund]`).
- `DekoKatalog.STANDARD`: `[id, name, kategorie, stil, farbe, b, t, h, "merkmale", text]`.

### Datenbank ändern = neue Version + Migration (Pflicht)

Neue Standarddaten erreichen bestehende Nutzer nur über eine Migration:
1. `PflanzenDatenbank.AKTUELLE_VERSION` erhöhen.
2. In `PflanzenMigration.migriere()` `if db.version < N:` + `_migriere_vX_auf_vN(...)` ergänzen, das
   `db.version = N` setzt und einen kurzen Bericht zurückgibt.
3. **Nutzeränderungen respektieren**: nur ergänzen, was fehlt (Pflanze/Beziehung/Deko gibt es noch nicht);
   gelöschte Standardpflanzen nicht zurückholen; geänderte Werte nur korrigieren, wenn sie noch dem alten
   Standardwert entsprechen (Muster `KORREKTUREN_V3`).
4. `lade_datenbank()` legt vorher automatisch `pflanzen_backup_v<alt>.tres` an.
5. Testen: Kopie einer alten DB migrieren, zweiter Start ändert nichts, neue Installation hat dieselben Zahlen.

### Neue Pflanze in den Katalog

Seit v8 stehen am Ende von `NEUE_PFLANZEN` gut 100 Pflanzen aus aller Welt; ihre IDs listet `NEU_IN_V8`
(nur diese ergänzt die v8-Migration). Neue Pflanzen künftig mit neuer Version + eigener ID-Liste ergänzen.

Zeile in `NEUE_PFLANZEN` (eine Zeile, gültiges JSON), Icon mit `python3 tools/pflanzen_icons.py`
(Motiv in `MOTIV` eintragen, `--alle` überschreibt), mindestens zwei gute Nachbarn in `BEZIEHUNGEN`,
Migration für bestehende Nutzer. Nach neuen SVGs einmal importieren (`godot --headless --editor --quit`).
Wikipedia-Artikel in `PflanzenWiki.ARTIKEL` eintragen (Titel vorher prüfen: Artikel, keine Begriffsklärung;
bei Gattungen lieber die Art). `PflanzeEintrag.wiki_link` ist vom Nutzer änderbar.
Standardwerte korrigieren: Wert im Quelltext ändern und den **alten** Wert in `PflanzenKorrekturen`
eintragen (die Migration ändert nur, was noch dem alten Standard entspricht).
Monate 1–12; Gehölze und gekaufte Pflanzen `keimrate` 1.0 (dann „Pflanzen“ statt „Aussaat“, keine Reserve).

### Merkmale, Arten, Filter

- `PflanzenMerkmale`: `enum Art {GEMUESE, KRAEUTER, BLUMEN, STRAEUCHER, BAEUME}`; `ist_gehoelz(art)`.
  Merkmal-IDs: insekten, schmetterlinge, voegel, igel, fledermaeuse, nuetzlinge, heimisch, ungefuellt,
  bienenweide, trocken, pflegeleicht. `insekten` wird aus bienenweide/schmetterlinge/nuetzlinge **abgeleitet**.
  `THEMEN` = Vorschläge (Naturgarten, Wildbienengarten, …).
- `PflanzenFilter`: Suchtext + Art + Merkmale, **alle Merkmale müssen passen** (UND).
  UI: `PflanzenFilterLeiste`; Filterzustand als `static var`, damit er beim Neuaufbau erhalten bleibt.
- Deko genauso: `DekoFilter` (Suchtext in Name/Stil/Kategorie + Kategorie + Merkmale, UND) und
  `DekoFilterLeiste` (gleiche Chips über `GartenTheme.mache_filter_chip`, Kategorie-Punkt aus
  `DekoEintrag.kategorie_farbe`). Merkmal-Chips nur für Merkmale, die mindestens eine Deko hat
  (`DekoFilter.vorhandene_merkmale`). In der linken Leiste wird bei `geaendert` nur die Liste neu gefüllt,
  nicht die ganze Leiste – sonst verliert das Suchfeld den Fokus.
- Suche sortiert nach Trefferwert (`SuchTreffer.punkte`): Felder nach Wichtigkeit (Pflanze: Name, Familie;
  Deko: Name, Aussehen, Kategorie), je Feld genau > Anfang > Wortanfang > enthalten. `filtere()` gibt mit
  Suchtext die besten Treffer zuerst zurück; Kategorie-Überschriften dann weglassen.
- Unbekannte Merkmal-IDs warnt `PflanzenMerkmale.aus_text()` über Loggie.

### Standort (Klimaregion)

`GartenStandort` (static, `user://einstellungen.cfg [garten_standort]`): Region aus `REGIONEN`
(Wintertiefst, Sommer), `nur_passende`, pro Pflanze Modus Automatisch/Immer/Nie. `zeigen(e)` filtert die
Beet-Palette und den Bepflanzen-Dialog (nicht die Datenbank), `grund(e)` erklärt (Steckbrief, Dialog).
Winterhärte: Feld `winterhaerte_c` (99 = geschätzt über `winterhaerte()`), Standardwerte in
`PflanzenKlima.WINTERHAERTE` – neue mehrjährige Katalogpflanzen dort eintragen. Dialog: `ui/szenen/standort_dialog.tscn`,
geöffnet aus den Garten-Grundeinstellungen.

### Invasivität (eigene Kategorie)

`PflanzeEintrag.invasiv` (`Invasiv {UNBEKANNT, NEIN, POTENZIELL, JA}`) + `invasiv_grund`, getrennt von Art und
Merkmalen. Standardwerte in `PflanzenInvasiv.TABELLE` (nur invasive/potenziell invasive; alle anderen
Standardpflanzen = NEIN, eigene Pflanzen bleiben UNBEKANNT). Bezug Mitteleuropa (BfN, Info Flora, EU-Liste);
"wuchert im Beet" ist nicht invasiv. Filter: `PflanzenFilter.invasiv` (eigene Chip-Zeile in der Filterleiste).
Neue invasive Standardpflanze → in TABELLE eintragen (+ Migration, wenn bestehende Nutzer sie brauchen).

### Beziehungen

`MischkulturService.sammle_empfehlungen()` speist den Reiter „Passt dazu“. Jede Pflanze soll mindestens zwei
gute Nachbarn haben. Begründungen ehrlich formulieren: Gärtnerüberlieferung mit „soll“/„alte Gärtnerregel“,
belegte Probleme klar benennen (Feuerbrand-Wirte, Bohnenlaus-Winterwirte, Kreuzung Wilde Möhre/Karotte,
Juglon der Walnuss, Lauch ↔ Hülsenfrüchte). Vor dem Eintragen auf Widersprüche zu bestehenden Paaren prüfen.

## Abstände, Sortieren, Rasen

- `PflanzeEintrag.mindestabstand_cm(a, b)` = max((wurzel_a+wurzel_b)/2, (blatt_a+blatt_b)/2·0,9).
  **Unterpflanzung**: Gehölz + krautige Pflanze → max(Baumscheibe + halbe Wurzel der kleinen,
  Krone·0,25 + halbe Blattbreite·0,9). `platz_radius_cm()` = Baumscheibe bei Gehölzen, sonst halbe Wurzel.
- `BeetSortierer.sortiere(beet, db, hindernisse)`: gieriges Packen an Kontaktpunkten.
  `hindernisse_fuer(plan, flaeche)` = Objekte **über** der Fläche (Z-Reihenfolge), außer anderen Rasenflächen.
  Im Rasen darf die halbe Wurzel über den Rand ragen, die Baumscheibe nicht.
- **Bepflanzung planen** (Rechtsklick-Menü oder Finger 0,5 s ruhig auf Beet/Rasen → Canvas-Signal
  `bepflanzung_angefordert`): Dialog `ui/szenen/beet_bepflanzen_dialog.tscn`, Rechnen in `BeetBepflanzer.plane()`
  (Abstand WURZEL/ANZAHL, Anordnung REIHEN/RASTER/GEMISCHT, horizontal/vertikal, Hindernisse, bleibende Pflanzen).
- Rasen öffnet sich per **Doppelklick/Doppeltipp** (Einzelklick wählt nur aus), Beete per Klick/Tipp.

## Zeichenfläche (Eingabe)

`_ziehen`-Zustand (`Ziehen.ANSICHT`, `OBJEKT_BEWEGEN`, `GESTE`, …). Ein Finger = emulierte linke Maustaste;
zwei Finger zoomen/verschieben (`_touch`). Im Beet verschiebt Ziehen auf leerer Fläche die Ansicht; ein
Tipp ohne Bewegung führt `_tipp_aktion` aus (pflanzen / abwaehlen / verlassen). Schwellen und Griffradien
sind auf Touch größer (`*_TOUCH_PX`). Neue Interaktionen immer für Maus **und** Finger denken.

## Anbau-Übersicht

`AnbauUebersichtService.sammle()` zählt Pflanzen in allen bepflanzbaren Flächen,
`anbau_anzahl()` = geplant ÷ Keimrate + Reserve (keine Reserve bei Keimrate ≥ 1).
`AnbauZeitstrahl` zeichnet Vorzucht, Aussaat/Pflanzen, Ernte, Blüte und die Heute-Linie.
