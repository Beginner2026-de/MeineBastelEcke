---
name: izzyondroid
description: Anforderungen des IzzyOnDroid-Repositorys (F-Droid-kompatibles Zusatz-Repo, nimmt die APK aus den GitHub-Releases) - Aufnahmeregeln, Lizenz, 30-MB-Grenze, Signierung, Self-Updater-Regel, KI-Regel, Fastlane-Metadaten, Antrag auf Codeberg, Prüfung, reproduzierbare Builds. Laden bei Fragen zu IzzyOnDroid, "App in F-Droid-Client ohne offizielles F-Droid", APK-Größe für Izzy, Store-Texte/Screenshots für Izzy oder bevor ein Aufnahme-Antrag vorbereitet wird.
---

# IzzyOnDroid

Quellen (Stand 2026-12-22, vor einem Antrag neu lesen – Regeln ändern sich):
- https://izzyondroid.org/docs/general/AppInclusionPolicy/
- https://izzyondroid.org/docs/general/Fastlane/
- https://izzyondroid.org/contributing/NewAppInclusions/
- https://izzyondroid.org/docs/reproducibleBuilds/RBDevHints/

## Was IzzyOnDroid ist

Ein **F-Droid-kompatibles Repository** (in der F-Droid-App unter Paketquellen hinzufügbar, in Droid-ify/Neo
Store oft schon eingetragen). Anders als F-Droid.org **baut es nicht selbst**: es übernimmt die vom Entwickler
signierte **APK aus den Releases** (GitHub/GitLab/Codeberg), prüft sie und holt neue Versionen automatisch.
Für Obtainium (eigene App, kein Repo) gelten diese Regeln nicht.

## Aufnahmeregeln

**Code und Lizenz**
- Frei und Open Source, Lizenz von OSI/FSF anerkannt (SPDX). „free as in free beer **and** free speech“.
- Quellcode öffentlich (GitHub, GitLab, Codeberg oder dauerhaft erreichbares eigenes Forgejo/Gitea).
- Keine proprietären Teile (nur geduldet, wenn für die Kernfunktion unverzichtbar); **keine Tracker, Werbung,
  Analytics**. Apps mit sensiblen Daten / für Kinder: gar keine Werbe-/Tracking-Elemente.
- `android:usesCleartextTraffic` vermeiden (nur wenn nötig, dann mit Network Security Config).

**Verhalten**
- Für Endnutzer (keine Bibliotheken, Demos).
- **Self-Updater / Nachladen von Code**: nur mit **ausdrücklicher Zustimmung (opt-in)**, Ablehnen nicht schwerer
  als Zustimmen, Nutzer muss erfahren, dass er die Prüfung des Repos umgeht.
  → Im Projekt: Vorlage mit Feature `no_updater_manager` nehmen (Skill `release-und-android`), dann gibt es
  keinen Updater. Der normale Build prüft standardmäßig beim Start (`automatisch_pruefen: true`) = nicht opt-in.

**KI-Regel (wichtig für dieses Projekt)**
- Das Team ist „strongly opposed“ gegen Apps, die ganz oder teilweise mit generativer KI erstellt wurden;
  **„Vibe-coded apps will be rejected.“** LLM-Frontends werden abgelehnt.
- Erlaubt: KI-Texte in README/Changelog; KI für Recherche, Brainstorming, Debugging, solange ihre Ausgabe
  **nicht in den Code** kommt. Fehlende Transparenz kann zur Ablehnung führen.
- Dieses Projekt enthält viel Code, der mit Claude geschrieben wurde (Commits mit „Co-Authored-By: Claude“).
  Vor einem Antrag dem Nutzer das offen sagen; nicht verschleiern (Transparenz ist ausdrücklich gefordert).

**Abgelehnt werden u. a.**: Spiele (Lernspiele evtl.), Gewalt/Hass, explizite Inhalte, Tracker-Apps,
Social-Media-Clients, Clients großer „KI“-Plattformen, reine Webview-Hüllen.

**Metadaten**
- Eindeutiger `packageName` (hier `com.beginner2026.gartenplanner` – **nie mehr ändern**), möglichst eindeutiger Name.
- Repo braucht eine ordentliche Beschreibung; Name/Grafiken „safe for everyone“.
- Forks: Original nennen, eigener Name/Icon/Screenshots.

## APK-Anforderungen

- Vom Entwickler mit **Release-Schlüssel** signiert (unser Keystore aus den Secrets); nicht `debuggable`/`testOnly`.
  Immer derselbe Schlüssel, sonst kein Update möglich.
- Als **Datei an einem getaggten Release** (GitHub Releases ✔ – so wie der Workflow es macht).
- **Größe: Faustregel bis 30 MB pro App = auch Höchstgröße einer APK** („We cannot currently accept APK files
  over 30 MB“). Bis zu 3 Versionen werden behalten, wenn sie zusammen ins Limit passen.
  Gartenplaner v0.0.11: 57 MB (zwei Engines: armeabi-v7a 25,5 MB + arm64-v8a 24 MB, App-Daten < 2 MB).
  Wege: nur arm64-v8a (~32 MB), dazu eigene Engine mit `disable_3d`/`optimize=size`/Bauprofil.
- Tags müssen zu versionName **oder** versionCode passen (unser Tag `v0.0.12` ↔ versionName `0.0.12` ✔).
- Mehrere APKs im Release (normal + `…-ohne-updater.apk`): im Antrag angeben, welche Datei gemeint ist
  (Dateiname-Muster, z. B. `-ohne-updater\.apk$`).

## Fastlane-Metadaten (Pflicht: Kurz-, Langbeschreibung, Icon, Screenshots)

Im **Quellcode-Repo**, Pfad pro App frei (dem Team mitteilen), Aufbau `…/metadata/android/<locale>/`:

| Datei | Regel |
|---|---|
| `en-US/` | **Pflicht** (Rückfallsprache); weitere z. B. `de/` |
| `short_description.txt` | Pflicht, max. 80 Zeichen, Text |
| `full_description.txt` | Pflicht, max. 4000 Zeichen (Ziel ~3500–3700), einfaches HTML oder Markdown |
| `title.txt` | optional, max. 30 Zeichen |
| `images/icon.png` | dringend empfohlen, 48×48 bis 512×512 |
| `images/featureGraphic.png` | empfohlen, 512×250 oder 1024×500 |
| `images/phoneScreenshots/1.png …` | dringend empfohlen, nur dieser Ordner wird genommen, Seitenverhältnis ≤ 2:1, PNG/JPG |
| `changelogs/<versionCode>.txt` | empfohlen, max. 500 Byte, ASCII, kein HTML; Name exakt = versionCode (0.0.12 → `12.txt`) |

Metadaten werden vom **selben Tag** wie die APK gelesen → Changelog vor dem Taggen committen.
Neue Fastlane-Teile dem Team melden, sonst werden sie nicht übernommen.
Screenshots im Handy-Format: Skill `godot-testen` (SubViewport 2400×1080 bzw. hochkant).

## Antrag und Prüfung

1. Issue auf Codeberg: https://codeberg.org/IzzyOnDroid/repodata/issues (Repo-Link, welche APK, Fastlane-Pfad).
2. Prüfung: Lizenz (auch Konflikte mit Bibliotheken), Fastlane, Beschreibung, Tags.
3. Gerätetest: APK am neuesten Release, Scan (VirusTotal, Pithus: Rechte, Strings, Verhalten), Installation,
   **Netzwerküberwachung** – Verbindungen direkt nach dem Start ohne Nutzeraktion sind ein Warnsignal
   (normaler Build: automatische Update-Prüfung bei api.github.com!).
4. Danach holt Izzy neue Releases selbst.
Regelverstöße in Updates: Update wird entfernt, Updates pausiert, bei keiner Korrektur App entfernt.

## Reproduzierbare Builds (optional, empfohlen)

Aus sauberem Stand exakt am Tag-Commit bauen, eigener Release-Schlüssel, feste Abhängigkeitsversionen, keine
Zeitstempel/UUIDs im Build, bei nativem Code `--build-id=none`. Zu Godot/vorkompilierten Engines sagt die
Seite nichts – beim Team nachfragen.

## Checkliste für dieses Projekt

- [x] Lizenz GPL-3.0-or-later (`LICENSE`); fremde Teile in der README (Schrift Coffee Soda ist nur Freeware)
- [ ] Quellcode öffentlich (Repo MeineBastelEcke)
- [ ] Android-Vorlage mit `gartenplaner,no_updater_manager,<variante>` → APK ohne Updater
- [ ] APK ≤ 30 MB (siehe oben)
- [x] Fastlane-Ordner `fastlane/metadata/android/` mit en-US (+ de), Icon, Banner, Screenshots, Changelog
- [x] versionCode lesbar (`config/version_code.gartenplaner` in project.godot)
- [ ] KI-Regel mit dem Nutzer besprochen (siehe oben) – wahrscheinlich Ablehnungsgrund
