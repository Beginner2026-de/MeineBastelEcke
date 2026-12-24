---
name: f-droid
description: Anforderungen des offiziellen F-Droid-Repositorys (f-droid.org) - Aufnahmekriterien, FLOSS-Lizenz und 100% freie Werkzeugkette, Bau aus dem Quellcode durch F-Droid, Anti-Features (Tracking, NonFreeNet …), Self-Updater-Regel, Einreichen per fdroiddata-Merge-Request (metadata/<appid>.yml), Update-Erkennung über Tags, ABI-Splits, Fastlane-Texte/Screenshots, reproduzierbare Builds. Laden bei Fragen zu F-Droid, fdroiddata, Bau-Rezept, Anti-Features oder bevor die App bei F-Droid eingereicht wird. Für das Zusatz-Repo IzzyOnDroid den Skill izzyondroid.
---

# F-Droid (offizielles Repository)

Quellen (Stand 2026-12-22, vor dem Einreichen neu lesen):
- Übersicht: https://f-droid.org/de/docs/
- https://f-droid.org/en/docs/Inclusion_Policy/
- https://f-droid.org/en/docs/Anti-Features/
- https://f-droid.org/en/docs/Submitting_to_F-Droid_Quick_Start_Guide/
- https://f-droid.org/en/docs/All_About_Descriptions_Graphics_and_Screenshots/
- Weitere: Build_Metadata_Reference, Reproducible_Builds, Signing_Process, FAQ_-_App_Developers

## Grundprinzip

F-Droid **baut jede App selbst aus dem öffentlichen Quellcode** (nach einem Rezept in
`fdroiddata/metadata/<appid>.yml`) und signiert sie mit eigenem Schlüssel. Die APK aus unseren GitHub-Releases
wird nicht benutzt – außer bei reproduzierbaren Builds (F-Droid baut, vergleicht Bit für Bit mit unserer APK und
verteilt dann unsere Signatur). Folge: Eine F-Droid-Version hat eine **andere Signatur** als unsere APK; Nutzer
können nicht zwischen beiden updaten.

## Aufnahmekriterien

**Freie Software**
- Alles FLOSS (DFSG/FSF/OSI, z. B. GPL, Apache). Prüfung durch Sichtung des Codes und Bau.
- **100 % freie Werkzeugkette**, proprietäre Build-Tools verboten.
- Vorkompilierte Binärteile nur aus: Debian main, Maven Central/Google Maven/Sonatype/JFrog/JitPack/Clojars
  (müssen trotzdem frei lizenziert sein), Android SDK, Flutter SDK u. ä. Sonst aus Quellcode bauen.
  → Für Godot heißt das: Godot-Editor **und** Android-Export-Vorlagen im Rezept aus dem Quellcode bauen
  (keine Vorlagen von godotengine.org herunterladen). Aufwendig, aber es gibt Godot-Apps auf F-Droid.
- Grafiken/Schriften dürfen lockerer lizenziert sein, müssen aber Weitergabe erlauben (Lizenz nachweisen).
- Verboten: Google Play Services, Firebase, Crashlytics, proprietäre Werbe-/Tracking-SDKs.

**Ausschlussgründe**
- Unfertig, nicht funktionsfähig, unbetreut; Demos; reine Webseiten-Hüllen; kleine Umbenennungen.
- **Weniger als 6 Monate öffentliche Entwicklung** (Ausnahmen: nachweislich Nutzer, Autor hat schon F-Droid-Apps).
- Nicht für alle Nutzer geeignet, **auch Kinder**.
- Application-ID passend zu einer fremden Domain → automatische Ablehnung. Unsere ID
  `com.beginner2026.gartenplanner` sollte zu einer eigenen Domain/Namen passen (beginner2026 = GitHub-Name, ok).
- Marken-/Urheberrechte Dritter verletzen.

**Self-Updater / Nachladen**
- Keine ausführbaren Dateien (Add-ons, Auto-Updates) **ohne ausdrückliche Zustimmung (opt-in)**; Ablehnen
  nicht schwerer als Zustimmen; Hinweis, dass F-Droids Prüfung umgangen wird.
- Update-Prüfung ohne Wissen/Erlaubnis zählt als Anti-Feature **Tracking** (wird im Client standardmäßig ausgeblendet).
  → Im Projekt: im Rezept die Vorlage mit `no_updater_manager` exportieren (Skill `release-und-android`).

KI-generierter Code: Die Aufnahmekriterien sagen dazu (Stand oben) nichts – anders als IzzyOnDroid.

## Anti-Features (Kennzeichnung statt Ablehnung; nicht angegebene → Ablehnung)

| Kennung | Wann |
|---|---|
| `Ads` | Werbung (ohne proprietäre Werbebibliothek) |
| `Tracking` | verfolgt/meldet Aktivität ohne Erlaubnis, auch Update-Prüfung ohne Zustimmung |
| `NonFreeNet` | wirbt für / hängt ab von proprietärem Netzdienst |
| `NonFreeAdd` | wirbt für unfreie Apps/Plugins |
| `NonFreeDep` | braucht unfreie Software auf dem Gerät |
| `NonFreeAssets` | unfreie Medien (Bilder, Töne, Modelle) |
| `TetheredNet` | hängt an einer einzigen, schwer ersetzbaren Server-Instanz |
| `KnownVuln` | bekannte Sicherheitslücke |
| `DisabledAlgorithm` | unsichere Signatur |
| `NoSourceSince` | Quellcode nicht mehr verfügbar |

## Einreichen (Kurzanleitung)

1. Voraussetzungen: öffentliches Repo, Lizenzdatei, nur freie Abhängigkeiten, Beschreibung/Icon/Screenshot im Repo.
2. **Jede Release mit Tag** passend zur Version (`v0.0.12` ↔ versionName `0.0.12` ✔); Changelog
   `changelogs/<versionCode>.txt` (≤ 500 Zeichen; 0.0.12 → versionCode 12).
3. `fdroiddata` auf GitLab forken (https://gitlab.com/fdroid/fdroiddata), Branch = App-ID.
4. `metadata/<appid>.yml`: AuthorName, License, WebSite, SourceCode, `Repo`, `RepoType`, mindestens ein
   `Builds`-Block (versionName, versionCode, commit, Bau-Befehle). Vorlage: ähnliche App oder `fdroid import`.
5. Auto-Update einschalten (neue Tags werden erkannt). Versionswerte nur per Regex auslesbar, nicht berechnet
   (`UpdateCheckData`). Unser versionCode steht erst beim Export fest (1.2.3 → 10203, `alle_exporte.py`) –
   für F-Droid muss er im Repo lesbar sein (z. B. in `export_presets.cfg` `version/code` committen).
6. Große APKs: pro ABI ein Build-Block, `VercodeOperation`, Codes steigend armeabi-v7a < arm64-v8a < x86 < x86_64.
7. Reproduzierbare Builds: empfohlen, nicht Pflicht.
8. Testen: `fdroid readmeta`, `fdroid rewritemeta <appid>`, `fdroid checkupdates --allow-dirty <appid>`,
   `fdroid lint <appid>`, `fdroid build <appid>` (im Build-Container).
9. Push, CI muss grün sein, Merge Request (Label „New App“); alternativ Antrag (RFP) im Issue-Tracker.
10. Nach dem Merge ~24–48 h bis zur Veröffentlichung (Signieren mit menschlichem Schritt).

## Beschreibungen, Grafiken, Screenshots (Fastlane)

Im Quellcode-Repo unter `fastlane/metadata/android/<locale>/` (oder `metadata/<locale>/`); Rückfallsprache `en-US`.

| Datei | Regel |
|---|---|
| `short_description.txt` | Pflicht, max. 80 Zeichen |
| `full_description.txt` | Pflicht, max. 4000 Zeichen (HTML in einer Zeile halten) |
| `title.txt` | max. 50 Zeichen |
| `images/icon.png` | üblich 512×512 |
| `images/featureGraphic.png` | Querformat, üblich 1024×500 |
| `images/phoneScreenshots/1.png …` | PNG/JPG |
| `changelogs/<versionCode>.txt` | max. 500 Zeichen, Name exakt = versionCode |

Nur Metadaten der neuesten Release zählen. Ohne Changelog/Grafiken erscheint die App nicht unter „Neueste“.

## Stand im Projekt

- **Rezept-Entwurf**: `packaging/fdroid/com.beginner2026.gartenplanner.yml` (+ README mit Testbefehlen), nach
  fdroiddata `templates/build-godot.yml` und dem laufenden 4.7.2-Rezept `metadata/org.seishingakuen.shougibu.yml`
  (srclib `Godot@4.7.2-stable`, `ndk: 29.0.14206865`, Editor + Android-Vorlage per scons, Export mit
  `custom_template/release="./android_release.apk"`, `package/signed=false`). Die Export-Vorlage wird im Rezept
  per `sed` angepasst (Features `gartenplaner,no_updater_manager,fdroid`, nur arm64) – keine eigene Vorlage nötig.
  Noch nie gebaut.
- **versionCode**: `config/version_code.gartenplaner` (eigene Nummer des Gartenplaners, `packaging/versionen.cfg`)
  in project.godot; `UpdateCheckMode: Tags ^gartenplaner-v[\d.]+$` (Quell-Tags legt der Release-Workflow an),
  `UpdateCheckData` liest `config/version_code.gartenplaner` / `config/version.gartenplaner`. Workflow prüft ihn.
- **Fastlane**: `fastlane/metadata/android/{en-US,de}/` (Bilder nur in en-US = Rückfall), `.gdignore` darin,
  damit Godot die Bilder nicht importiert. Screenshots 2160×1080 aus dem Beispielgarten (Skill `godot-testen`).
  Changelog-Datei = versionCode (`12.txt` für 0.0.12). Gartenplaner-Oberfläche ist nur Deutsch → englische
  Beschreibung sagt das.
- 6-Monats-Regel erfüllt (Repo seit 2025-08).
- **Lizenz**: GPL-3.0-or-later (`LICENSE` im Repo, Abschnitt „Lizenz“ in der README, `License:` im Rezept).
  Fremde Teile: Godot (MIT), `addons/loggie` (MIT, `addons/loggie/LICENSE`), Schrift Patrick Hand SC (OFL),
  Schrift Coffee Soda (Freeware „personal & commercial use“, keine echte freie Lizenz → evtl. Anti-Feature
  `NonFreeAssets`; notfalls die Loggie-Schriften vom Export ausschließen).
