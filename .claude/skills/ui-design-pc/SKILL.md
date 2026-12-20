---
name: ui-design-pc
description: Regeln für die Desktop-/PC-Oberfläche von MeineBastelEcke (Windows, Linux, macOS) nach den Richtlinien von Microsoft (Windows/Fluent 2), KDE, GNOME und Apple - Fenster und Größenklassen, 4px-Raster, Schriftstufen, Menüs und Befehle, Tastatur (Fokus, Tab, Esc/Enter, Kürzel), Maus (Hover, Rechtsklick, Trefferflächen), Dialoge, Bestätigen vs. Rückgängig, Texte und Beschriftungen, Fehlermeldungen. Laden, wenn die PC-Version einer App gestaltet oder umgebaut wird, bei Tastenkürzeln, Menüs, Dialogen, Tooltips, Fenstergrößen oder "am PC unpraktisch". Für Handy/Tablet und gemeinsame Grundlagen (Farben, Kontrast, Zustände) zusätzlich Skill ui-design.
---

# PC-Design für MeineBastelEcke

Quellen (Dez. 2026): Windows-Designrichtlinien + Fluent 2 (Microsoft), KDE HIG, GNOME HIG, Apple HIG (macOS).
Die vier sind sich in fast allem einig – das hier ist die gemeinsame Schnittmenge, angepasst an Godot.
Grundlagen, die für alle Geräte gelten (Prozess, Tokens in `GartenTheme`, Kontrast 4,5:1, Zustände, Feedback):
Skill `ui-design`. Code-Stil: `godot-gdscript`. Screenshots am PC: `godot-testen` (`-- --pc` im Screenshot-Skript).

## 1. Grundsätze

- **Einfach als Standard, mächtig bei Bedarf** (KDE): Die Hauptaufgabe ist sofort sichtbar und ohne Einstellung
  bedienbar. Seltenes kommt in Menüs, Unterseiten oder einklappbare Bereiche – aber **nichts Wichtiges nur**
  per Rechtsklick, Hover, Tastenkürzel oder Geste. Diese sind nur Beschleuniger.
- **Eine Sache gut machen, Aufwand sparen** (GNOME): wenige Schritte, gute Voreinstellungen, sich Dinge merken
  (letzte Datei, Fenstergröße, gewählte Ansicht), kurze Texte.
- **Rückgängig statt Nachfragen** (GNOME, Windows): Nachfragen nur, wenn etwas nicht rückgängig zu machen ist
  und schwere Folgen hat (überschreiben, endgültig löschen, ungespeichert schließen).
- **Plattform-Gewohnheiten nutzen** (Fluent: „natürlich auf jeder Plattform“): Standardkürzel, Esc schließt,
  Enter bestätigt, Rechtsklick = Kontextmenü, Mausrad = scrollen/zoomen.
- **Den großen Bildschirm nutzen** (Apple): mehr Inhalt nebeneinander, weniger verschachtelte Ebenen und
  weniger Dialoge als auf dem Handy – aber nicht vollstopfen; Platz um Elemente zeigt Wichtigkeit.

## 2. Fenster, Raster, Größenklassen

- **4er-Raster** (Windows/Fluent): Größen, Abstände, Positionen in Vielfachen von 4 px (Fluent-Reihe
  0, 2, 4, 6, 8, 12, 16, 20, 24, 32, 40, 48, 56). Abstände **innerhalb** einer Gruppe klein (4–8),
  **zwischen** Gruppen groß (16–24); Rand zum Fenster 12–16. Gruppierung über Abstand statt über viele Linien.
- **Größenklassen nach Fensterbreite** (Windows, in logischen px): klein < 640, mittel 641–1007, groß ≥ 1008.
  Für das **Fenster**, nicht den Bildschirm gestalten – es kann halb so groß, gekachelt (Hyprland!) oder maximiert sein.
- Fenster müssen **schmal, klein, maximiert und gekachelt** funktionieren (KDE). Mindestgröße setzen
  (`get_window().min_size`), Inhalt mit `ScrollContainer`, Seitenleisten ab „mittel“ einklappbar.
- Standard-Desktop-Aufteilung (KDE): Menü/Werkzeugleiste **oben**, Navigation/Seitenleiste **vorne (links)**,
  Eigenschaften/Vorschau **hinten (rechts)**, Statuszeile **unten**. (Auf dem Handy: Werkzeugleiste unten,
  Seitenleisten auf Abruf – siehe `ui-design`.)
- Startgröße so wählen, dass alle Beschriftungen ohne Abschneiden passen; Fenstergröße und -position merken.

## 3. Schrift

Windows-Typo-Stufen (Größe/Zeilenhöhe in px) – auf das Projekt übertragen:

| Stufe | Größe | Verwendung im Projekt |
|---|---|---|
| Caption | 12/16 | Hinweise, Untertitel in Listen, Statuszeile |
| Body | 14/20 | normaler Text, Knöpfe, Eingaben |
| Body Strong | 14/20 halbfett | Hervorhebung, Abschnittstitel |
| Body Large | 18/24 | wichtige Werte |
| Subtitle | 20/28 halbfett | Kartentitel, Dialog-Unterkopf |
| Title | 28/36 halbfett | Dialog-/Seitentitel |

- **Mindestens 12 px normal bzw. 14 px halbfett** – darunter wird Text in manchen Sprachen unleserlich.
- Halbfett statt fett, keine Kursivschrift für UI-Text; linksbündig (zentriert nur unter Symbolen).
- Zeilenlänge für Fließtext 50–60 Zeichen (Beschreibungen in breiten Dialogen begrenzen).
- Zu langer Text: mit „…“ kürzen (`text_overrun_behavior`), Volltext im Tooltip.

## 4. Befehle: wo welche Aktion hingehört

| Ort | Wofür |
|---|---|
| Zeichenfläche/Inhalt direkt | ständig gebrauchte Aktionen, direkt am Objekt (ziehen, Griffe) – direkte Manipulation vor Knöpfen |
| Werkzeugleiste oben | häufige Befehle, max. ~8–10 sichtbar, nach Gruppen getrennt |
| Menüknopf („Datei“, „Ansicht“, ☰) | seltene Befehle; ☰-Menü bis ca. 15 Einträge, darüber echte Menüleiste |
| Kontextmenü (Rechtsklick) | Abkürzung für Befehle zum angeklickten Objekt – **immer auch woanders erreichbar** |
| Seitenleiste / Inspector | Eigenschaften des Ausgewählten, sofort wirksam |
| Dialog | nur wenn vor dem Weitermachen eine Entscheidung/Eingabe nötig ist |

Menüs (Apple/KDE): Einträge mit Verb („Garten laden …“), Wichtiges oben, Gruppen mit Trennlinie, höchstens
eine Untermenü-Ebene (≤ 5 Einträge), nicht verfügbare Einträge **ausgrauen statt ausblenden**, Tastenkürzel
rechts im Eintrag anzeigen, Symbole für alle oder keinen Eintrag einer Gruppe.
Umschalter im Menü: Häkchen (`add_check_item`) oder Text, der den Zustand nennt.
Knopf öffnet Menü → Pfeil nach unten (▾ ist in der Schrift riskant, besser „Ansicht ⌄“ testen oder nur Text);
Knopf braucht noch Eingabe → Text endet mit „…“ (Zeichen U+2026), z. B. „Speichern unter…“.

## 5. Tastatur

Alles muss **ohne Maus** gehen (GNOME, Windows). In Godot:
- **Fokus sichtbar** (Theme-Stylebox `focus`), **Tab-Reihenfolge = Lesereihenfolge** (Baumreihenfolge;
  sonst `focus_next`/`focus_neighbor_*`). Beschriftungen haben keinen Fokus (`focus_mode = FOCUS_NONE`).
- **Anfangsfokus** auf das, was man zuerst tut (Suchfeld, Namensfeld) – nie auf „Löschen“ (`grab_focus.call_deferred()`).
- **Esc** schließt das Vorübergehende (Menü, Popup, Dialog) und bricht ab; **Enter** löst die Hauptaktion aus –
  außer sie ist zerstörerisch. Leertaste betätigt den fokussierten Knopf.
- **Pfeiltasten** innerhalb einer Gruppe (Liste, Raster, Knopfreihe); in der Zeichenfläche: Auswahl verschieben.
- **Standardkürzel** (nur für vorhandene Funktionen, nie anders belegen):

| Kürzel | Aktion | Kürzel | Aktion |
|---|---|---|---|
| Strg+S | Speichern | Strg+Umschalt+S | Speichern unter… |
| Strg+O | Öffnen/Laden | Strg+N | Neu |
| Strg+Z | Rückgängig | Strg+Umschalt+Z / Strg+Y | Wiederholen |
| Strg+C / X / V | Kopieren / Ausschneiden / Einfügen | Strg+D | Duplizieren |
| Strg+A | Alles auswählen | Entf | Auswahl löschen |
| Strg+F | Suchen (Fokus ins Suchfeld) | F1 | Hilfe |
| Strg++ / Strg+- / Strg+0 | Zoom rein / raus / einpassen | Esc | abbrechen, schließen, Auswahl aufheben |
| F6 | zwischen Bereichen springen | Strg+Q / Strg+W | Beenden / Fenster schließen |

- Eigene Kürzel: Strg + Buchstabe, merkbar; Umschalt dazu für die Umkehrung. Nicht Alt (Zugriffstasten),
  nicht Super/Meta (System), keine Funktionstasten allein am Laptop.
- Godot: `Shortcut` mit `InputEventKey` (`command_or_control_autoremap = true`, dann wird auf dem Mac ⌘ genutzt)
  an `button.shortcut` hängen – das zeigt das Kürzel auch im Tooltip. App-weite Kürzel in `_unhandled_key_input`,
  damit sie nicht feuern, während ein Textfeld tippt.

## 6. Maus

- **Hover-Zustand** für alles Anklickbare (leichte Aufhellung, Rand in Akzentfarbe – `GartenTheme.style_button`
  macht das); Hover zeigt nur, er löst nie etwas aus.
- **Trefferfläche** größer als das Sichtbare (Apple: ca. 12 px Rand bei Knöpfen mit Rahmen, 24 px ohne);
  Griffe auf der Zeichenfläche mit Fangradius; nebeneinanderliegende Knöpfe ohne Lücke zwischen den Trefferflächen.
- **Mauszeiger** passend (`mouse_default_cursor_shape`): Hand nur für Links, Verschieben-Kreuz/offene Hand beim
  Ziehen, Pfeile zum Größe ändern, Fadenkreuz zum Aufziehen, „nicht erlaubt“ beim ungültigen Ablegen.
- **Rechtsklick** = Kontextmenü mit wenigen, passenden Befehlen (Duplizieren, Löschen, In den Vordergrund …).
- **Mausrad** scrollt Listen; auf Zeichenflächen zoomt es zur Mausposition; Strg+Mausrad zoomt überall.
  Touchpad: Zwei-Finger-Wischen = verschieben, Kneifen = zoomen; keine eigenen 3-/4-Finger-Gesten.
- **Tooltips** für jedes Symbol ohne Text und für gekürzte Texte; kurz, Satzform, mit Tastenkürzel.
  Keine Anleitungstexte am Mauszeiger.

## 7. Dialoge, Bestätigen, Rückgängig

- Dialog nur, wenn **vor dem Weitermachen** eine Entscheidung nötig ist; sonst Eingaben inline in der Leiste.
  Nie zwei Dialoge übereinander, nie ein Dialog, der den nächsten öffnet.
- Nur auf **bewusste Aktion** des Nutzers öffnen, nie überraschend.
- Hauptknopf mit **konkretem Verb** („Speichern“, „Garten anlegen“, „Löschen“) statt „OK“; deaktiviert, bis
  die nötigen Eingaben da sind. **Abbrechen vor der Hauptaktion** (links davon, GNOME/KDE-Linux-Konvention;
  in Godot `DisplayServer.get_swap_cancel_ok()` beachten, wenn man `ConfirmationDialog` nutzt).
- **Esc = Abbrechen**, **Enter = Hauptaktion**, außer sie ist zerstörerisch.
- Zerstörerisches (endgültig löschen, überschreiben): Bestätigung mit klarer Folge im Text und roter
  Hauptaktion (`gefahr`). Alles andere: sofort ausführen und **Rückgängig** anbieten (Toast mit Knopf oder Strg+Z).
- Kleine Fehler als Toast/Meldung in der Leiste, kein Fehlerdialog.

## 8. Texte

- Kurz, klar, neutral; Begriffe der Nutzer (Beet, Pflanze), kein Technikjargon („Ressource“, „Pfad“).
- **Knöpfe und Menüeinträge mit Verb** im Infinitiv („Beet öffnen“, „Pflanze löschen“); Überschriften ohne Verb.
- „…“ am Ende nur, wenn danach noch eine Eingabe oder Bestätigung kommt.
- Keine Sätze über mehrere Steuerelemente bauen. Platzhalter in Eingaben: Beispiel oder kurze Aufforderung, ohne „…“
  am Ende, wenn ein Label daneben steht.
- **Fehlermeldungen** (KDE): erst versuchen, den Fehler zu vermeiden oder automatisch zu beheben; sonst sagen,
  was passiert ist **und was man tun kann** (am besten mit Knopf „Beheben“). Nie still scheitern, nie nur Technik.
- Fenster-/Dialogtitel kurz und eindeutig, ohne Versionsnummer; beim Öffnen über einen Knopf dessen Text wiederholen.
- Längen: Übersetzungen können 50 % länger werden → Knöpfe nicht auf Kante bauen.

## 9. Stand im Projekt (Dez. 2026)

Vorhanden im Gartenplaner:
- Kürzel in `gartenplaner.gd` `_unhandled_key_input` (gesperrt, solange ein Dialog offen ist – `_dialog_offen()`):
  Strg+S, Strg+Umschalt+S, Strg+O, Strg+N, Strg+Z, Strg+Y / Strg+Umschalt+Z, Strg+D, Strg++/−/0, Strg+F.
  Canvas: Esc, Entf, Leertaste (Ansicht ziehen).
- Rückgängig/Wiederholen über `GartenVerlauf` (ganze Plan-Stände, max. 60). Neue Aktionen am Plan rufen danach
  `_merke_jetzt()` (abgeschlossene Aktion) oder `_merke_spaeter()` (Tippen/SpinBox, fasst 0,6 s zusammen) auf –
  sonst sind sie nicht rückgängig zu machen. Symbol-Knöpfe in der Kopfleiste, ausgegraut wenn leer.
- Kopfleiste passt sich der Breite an (`_passe_an_breite_an`: breit / mittel / schmal), Datei-Menü mit
  angezeigten Kürzeln (`shortcut_context = self`, damit das Menü sie nicht selbst auslöst).
- Esc schließt Pflanzen-Datenbank, Anbau-Übersicht und „Neuer Garten“; Enter legt im „Neuer Garten“ an.
- Mausrad-Zoom zur Maus, Pan mit Mitte/Rechts, Hover auf Knöpfen, Tooltips mit Kürzeln.
- `GartenTheme`: Schrift nie unter `MIN_SCHRIFT` (12 px, wird in style_button/input/label/badge geklemmt),
  Fokus = `fokus_rahmen(radius)` (2-px-Akzentring, nur Tastatur; auf Touch leer), Pfeil-Cursor statt Hand,
  Chips ≥ 28 px hoch, SpinBox-Pfeile per `style_spin_pfeile(sb)` gut sichtbar.
- Knöpfe ohne Text (Farbwähler, Listenknöpfe) bekommen `tooltip_text` und `accessibility_name`.
- Rechtsklick ohne Ziehen auf der Zeichenfläche: Kontextmenü (`GartenCanvas.kontextmenue_angefordert` →
  `gartenplaner._zeige_kontextmenue`); der Canvas wählt das Ziel vorher aus. Rechts/Mitte *ziehen* verschiebt
  weiter die Ansicht. Jeder Menüeintrag hat auch einen anderen Weg (Knopf/Kürzel); Kürzel stehen rechts daneben.
- Pfeiltasten verschieben die Auswahl (im Beet die Pflanze) um einen Fang-Schritt, Umschalt = 1 cm fein;
  ohne Auswahl wandert normal der Fokus. Rückgängig fasst die Schritte zusammen (`per_taste_verschoben`).
- `FensterAnpassung` (UI/, Autoload-Start über ThemeManager, nur PC): Fenster unter 1920 × 1080 werden nicht mehr
  verkleinert gezeichnet, sondern neu angeordnet (1:1, größer erst ab Full HD); Mindestgröße 1024 × 640;
  Größe, Position und „maximiert“ in `user://fenster.cfg`. Neue Bildschirme müssen darum ab 1024 × 640 passen.

Fehlt noch:
- Kürzel in den anderen Apps (Sinus-Simulation, Hauptmenü)

## 10. Checkliste PC

- [ ] Hauptaufgabe sichtbar ohne Menü; nichts Wichtiges nur per Rechtsklick/Hover/Kürzel.
- [ ] Screenshots bei 1920 × 1080, 1366 × 768 und halber Breite (~960) – nichts abgeschnitten, Leisten einklappbar.
- [ ] Abstände im 4er-Raster, Text ≥ 12 px (halbfett ≥ 14), Kontrast geprüft (`ui-design/scripts/kontrast.py`).
- [ ] Komplett per Tastatur bedienbar: Tab-Reihenfolge logisch, Fokus sichtbar, Esc/Enter wie erwartet,
      Standardkürzel für vorhandene Funktionen, Kürzel in Tooltip/Menü genannt.
- [ ] Jeder anklickbare Bereich hat Hover-Zustand und passenden Mauszeiger; Symbole haben Tooltips.
- [ ] Dialoge: konkretes Verb, Abbrechen links, Zerstörerisches rot und nicht auf Enter.
- [ ] Aktionen rückgängig machbar oder (bei Endgültigem) bestätigt; Fehler sagen, was zu tun ist.
- [ ] Handy-Version nicht verschlechtert (`TouchAnpassung.aktiv`-Zweige unverändert, Skill `ui-design`).
