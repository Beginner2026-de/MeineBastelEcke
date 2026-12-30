---
name: release-und-android
description: Versionen, GitHub-Release-Workflow, Export-Vorlagen (Windows, Linux x86_64/arm64, Android), eigene App per Feature-Tag, Updater-Dateinamen und Android-Signierung in MeineBastelEcke. Laden bei Fragen zu Builds, CI-Fehlern im Workflow "Release bauen", export_presets.cfg, Versionsnummern, APK/Keystore, Updates oder wenn eine App als eigenes Programm gebaut werden soll.
---

# Release & Android

## Ablauf eines Releases

1. **Jede App hat ihre eigene Versionsnummer** in `project.godot` – nur die Nummer der App erhöhen, an der
   gearbeitet wurde (Erklärung und Einstellungen: `packaging/versionen.cfg`):
   - `config/version="X.Y.Z"` – MeineBastelEcke und jede App ohne eigene Nummer
   - `config/version.<feature>="X.Y.Z"` – App mit Feature-Tag, z. B. `config/version.gartenplaner`
   - dazu jeweils `config/version_code[.<feature>]` (= X·10000 + Y·100 + Z, z. B. 0.0.12 → 12) – F-Droid liest
     ihn per Regex; der Workflow bricht mit genauer Meldung ab, wenn er nicht zur Version passt.
   MeineBastelEcke enthält alle Apps: Änderungen an einer App meist auch dort mit einer neuen Nummer ausliefern.
2. Committen und auf `master` pushen. Der Nutzer committet und pusht **selbst** bzw. nur auf ausdrückliche Bitte.
3. `.github/workflows/release.yml` (Schritt 1, `alle_exporte.py plan`) baut **nur die Apps**, deren Tag es noch
   nicht gibt (Haupt-App `vX.Y.Z` hier, Gartenplaner `vX.Y.Z` in seinem Release-Repo); `-beta` = Vorabversion.
   Für die anderen: Warnung, wenn sich ihre Dateien seit dem letzten Release geändert haben (welche Dateien
   zur App gehören, folgt aus ihren Export-Vorlagen: ausgeschlossene Dateien/Filter; Ausnahmen in
   `packaging/versionen.cfg`). Die Commit-Nachricht wird zur Release-Beschreibung.
   Manuell: Actions → „Release bauen“ → Run workflow (baut wie ein Push nur, was noch fehlt).
4. Apps mit eigenem Release-Repo bekommen hier den Quell-Tag `<feature>-vX.Y.Z` (für F-Droid und als
   Vergleichsbasis der Warnung).

Im Code die Version **immer mit Override** lesen: `UpdateManager.einstellung("application/config/version")`
(nutzt `ProjectSettings.get_setting_with_override`); `get_setting()` ignoriert `config/version.gartenplaner`.
Im Editor offene `project.godot`: Wer sie von außen ändert, muss danach Projekt → Projekt neu laden, sonst
überschreibt der Editor die Änderung beim nächsten Speichern der Projekteinstellungen.

Godot-Version im Workflow: automatisch aus `project.godot` (`config/features`, z. B. "4.8") → neueste stabile
Version dieser Reihe (4.8, 4.8.1 …), bestimmt im Job „Version prüfen“. Festhalten: `env.GODOT_VERSION: "4.8.1"`.
Godot + Vorlagen werden je Version gecacht.

## Ein Release pro App (keine Ordner bei GitHub)

GitHub-Releases haben eine flache Dateiliste ohne Ordner. Darum veröffentlicht der Workflow **pro App ein
eigenes Release**: Haupt-App Tag `vX.Y.Z` (als „Latest“), Feature-Apps `<feature>-vX.Y.Z`
(z. B. `gartenplaner-v0.0.9`, nicht „Latest“, Haupt-App wird zuletzt erstellt). `alle_exporte.py` legt
die Dateien in `build/<App>/` (je mit `version.json`) und die Liste in `build/releases.json`; der Schritt
„Releases veröffentlichen“ erstellt sie mit `gh release create`. x86_64-Dateien werden zuerst
hochgeladen (v0.0.2 nimmt die erste Datei mit „linux“ im Namen).

Updater: `application/config/update_tag` (vom Export-Skript gesetzt, z. B. `gartenplaner-v`) bestimmt,
welche Releases zur App gehören; fehlt ein eigenes, gilt das alte gemeinsame `v…`-Release.

## Ablauf im Workflow (einzelne Jobs)

`1 · Version prüfen` (liest Version, `alle_exporte.py plan` schreibt die Job-Listen exporte/pakete/apps)
→ `2 · Godot bereitstellen` (Cache) → `3 · Bauen: <App> · <Art>` (Matrix, ein Job pro Vorlage,
`alle_exporte.py bauen` mit `VORLAGE`) → `4 · Linux-Paket: <App> · AppImage/Arch` (`linux_pakete.py` mit
`APP`/`PAKET`) → `5 · Veröffentlichen: <App>` (`alle_exporte.py infos` mit `APP`, dann `gh release`).
Windows: `4 · Windows-Installer: <App>` (windows-latest, Inno Setup, `windows_installer.py` +
`packaging/windows/installer.iss`) baut `<App>-v<V>-windows-x86_64-setup.exe` neben der portablen `.exe`.
Installiert ohne Admin nach `%LOCALAPPDATA%\Programs\<Titel>`, Startmenü, optional Desktop, deinstallierbar;
`AppId` = `<app>.MeineBastelEcke` nie ändern. Neben das Programm legt er `paket_art.txt` ("setup").
Updater und Installationsart: `UpdateManager.paket_art` = "appimage" (Umgebung `APPIMAGE`), "setup" bzw.
"pacman" (`paket_art.txt` neben dem Programm, legen Installer und PKGBUILD an) oder "" (portabel).
`paket_muster()` macht daraus das Dateimuster, `anleitung()` den Hinweistext; version.json-Schlüssel =
Dateiname ohne `-v<Version>` und Endung (z. B. `gartenplaner-arch-pkgbuild`).
Eigenes Release-Repo pro App: `packaging/release_repos.cfg` (`[feature]` + `repo="besitzer/name"`, z. B.
Gartenplaner → `Beginner2026-de/Gartenplaner`). Dort Tag `v<Version>` mit eigenem "Latest"; Secret
`RELEASE_TOKEN` (fine-grained, Contents read/write auf das Ziel-Repo) nötig, das Ziel-Repo braucht einen
ersten Commit. Beim Export landet `config/update_repo` in project.godot, `UpdateManager.standard_werte()`
nimmt es als Standard-Repo. `umzugs_hinweis=true` im Abschnitt der App legt im Haupt-Repo
zusätzlich ein leeres `<feature>-v<Version>`-Release mit Link an, damit Programme von vor dem Umzug das
Update finden – **nur** für Apps, die früher im Haupt-Repo veröffentlicht wurden (Gartenplaner), nicht für
neue Apps mit eigenem Repo von Anfang an (Sinus). Den Quell-Tag `<feature>-v<Version>` gibt es immer.
Dateien wandern als Artifacts `export-<App>-<teil>` und `paket-<App>-<art>` zwischen den Jobs.
"Latest" wird ausdrücklich gesetzt (`--latest` / `--latest=false`), die Reihenfolge der Jobs ist egal.
**Neue App** = neues Feature in den Export-Vorlagen; Jobs und Release `<feature>-v<Version>` entstehen
von selbst. Ohne `packaging/linux/<feature>.desktop`/`.png` wird ein einfacher Starter erzeugt.

## Export-Vorlagen dynamisch

`.github/scripts/alle_exporte.py` liest `export_presets.cfg` und baut **jede** Vorlage für Windows, Linux
und (mit Schlüssel) Android – Namen der Vorlagen sind egal, neue brauchen keine Workflow-Änderung.
- Dateinamen: `<App>-v<Version>-<system>-<arch>.<ext>`; App = `config/name` bzw. bei eigenem Feature
  `config/name.<feature>` oder das Feature selbst (z. B. `gartenplaner-v0.0.7-android.apk`).
- Vor jedem Export schreibt das Skript `application/config/update_datei` (Muster wie
  `gartenplaner-v*-linux-arm64.*`) und `application/config/update_tag` in `project.godot`; der
  `UpdateManager` sucht damit nur sein eigenes Release und seine eigene Datei.
- Android: Versionsname = Version, Versionscode = `1.2.3 → 10203`.
- `NUR_ANZEIGEN=1 VERSION=0.0.0 python3 .github/scripts/alle_exporte.py` zeigt nur, was gebaut würde.
- `*.idsig` (APK-Signatur v4 für `adb install --incremental`) wird vor dem Hochladen gelöscht.

## Eine App als eigenes Programm

Über einen **Feature-Tag** in der Export-Vorlage (`custom_features="gartenplaner"`):
- `project.godot`: `run/main_scene.gartenplaner=...`, `config/name.gartenplaner=...` usw. (Overrides mit `.<feature>`).
- Im Code `OS.has_feature("gartenplaner")` (siehe `GartenKopfleiste.ist_eigene_app()`): „✕ Beenden“
  statt „← Menü“, `get_tree().quit()` statt Hauptmenü.
- Für jede Plattform eine eigene Vorlage mit demselben Feature anlegen (z. B. „Linux arm64 (gartenplaner)“).

## Linux-Pakete (AppImage, Arch)

Nach dem Export baut `.github/scripts/linux_pakete.py` je App `<App>-v<V>-x86_64.AppImage` /
`-aarch64.AppImage` (appimagetool + aarch64-Runtime werden im Workflow geladen) und
`<App>-v<V>-arch-pkgbuild.tar.gz` (`makepkg -si`). Starter `.desktop`, Symbol `.png` und `PKGBUILD.in`
liegen in `packaging/linux/` (README dort). Namen ohne „-linux-“, damit der Updater weiter die ZIP findet;
läuft das Programm als AppImage (`APPIMAGE` gesetzt), sucht er das AppImage. Lokal testen:
Platzhalter-Export + `VERSION=… python3 .github/scripts/linux_pakete.py`, dann `makepkg -f --nodeps`.

## Symbole der Gartenplaner-App

`Gartenplaner/assets/icon/`: `gartenplaner.svg` (Quelle), Android-Teile (`_vordergrund`, `_hintergrund`,
`_einfarbig`, je 432 px; Vordergrund auf 66 % für die Safe-Zone) und `gartenplaner.ico`. Nach Änderungen
`sh Gartenplaner/assets/icon/erzeuge.sh` (schreibt auch `packaging/linux/gartenplaner.png`).
Eingetragen in den „(gartenplaner)“-Vorlagen (Windows `application/icon`, Android `launcher_icons/*`,
`package/name="Gartenplaner"`) und als `config/icon.gartenplaner` (Fenstersymbol). `config/name` **nicht**
überschreiben: davon hängt der user://-Ordner ab (gespeicherte Gärten wären weg).

## Symbole je App

Alle Symbole einer eigenen App liegen in `<App-Ordner>/assets/icon/` (z. B. `Gartenplaner/assets/icon/`,
`Sinus-Simulation2/assets/icon/`): SVG als Quelle, daraus erzeugt `sh <ordner>/erzeuge.sh` die `.ico` (Windows),
`.icns` (macOS), Android-PNGs und `packaging/linux/<app>.png` (Linux-Pakete). Eingetragen in `project.godot`
als `config/icon.<feature>`, `config/windows_native_icon.<feature>`, `config/macos_native_icon.<feature>` und
in der Windows-Vorlage unter `application/icon`. Die Vorlagen jeder App schließen die Ordner der anderen Apps
per `exclude_filter` aus (z. B. `Gartenplaner/*, packaging/*`), damit neue Dateien automatisch richtig zugeordnet sind.
Die Haupt-App nutzt `UI/icon_bastelecke.*`.

## Linux arm64

Eigene Vorlage mit `binary_format/architecture="arm64"`. Auf dem Ziel: ZIP entpacken, `chmod +x`, starten.
Auf x86-Rechnern läuft die arm64-Datei nicht (qemu-Fehler sind normal). Ältere Geräte ohne Vulkan
brauchen ggf. den Renderer `gl_compatibility` (Projekt-Override nur für diese Vorlage).

## AAB (Gradle-Build)

Jede Android-Vorlage wird zweimal gebaut: APK (`<App>-v<V>-android<…>.apk`) und AAB (`…-android<…>.aab`,
Job "Android (.aab)"). Für das AAB schaltet `alle_exporte.py` (`setze_aab`) nur für diesen Export
`gradle_build/use_gradle_build=true` und `export_format=1` ein und ruft Godot mit
`--install-android-build-template` auf (Ordner `android/` ist in .gitignore). Das AAB hat **denselben
Updater wie die APK**; für Google Play eine Vorlage mit `no_updater_manager` nehmen (Play-Richtlinie).
Das AAB steht nicht in version.json. Ältere Updater (Muster `…-android.*`) nehmen trotzdem die APK,
weil der Workflow `.aab` zuletzt hochlädt; neue suchen `…-android.apk`.
Erste Version in der Play Console von Hand hochladen; der Keystore ist dort der Upload-Schlüssel.

## Mehrere Features: App, Varianten, Schalter

`custom_features="gartenplaner,no_updater_manager,fdroid"` wird dynamisch gelesen:
- erstes Feature, das kein Schalter ist (`SCHALTER_FEATURES`) → App (`gartenplaner`, Release, Repo)
- weitere Features → Variante im Dateinamen, z. B. `gartenplaner-v<V>-android-fdroid-ohne-updater.apk`
- `no_updater_manager` → Build ohne Updater: `UpdateManager.ohne_updater()` (= `OS.has_feature`) →
  keine Prüfung, kein Hinweis, Reiter „Updates“ in den Einstellungen ausgeblendet; Name `…-ohne-updater`,
  nicht in version.json.
Varianten und Builds ohne Updater bekommen kein Setup/AppImage/PKGBUILD. Neue Schalter in
`SCHALTER_FEATURES` eintragen; neue Varianten brauchen keine Änderung.

## Android-Berechtigungen

`permissions/internet=true` in jeder Android-Vorlage – Godot setzt sie standardmäßig auf false. Ohne sie
meldet die Update-Prüfung „Server nicht gefunden (Fehler 3)“ (`RESULT_CANT_RESOLVE`), obwohl das Handy online ist.

## Android-Signierung

Secrets (Repository secrets, nicht Environment): `ANDROID_KEYSTORE_BASE64` (`base64 -w0 datei.keystore`),
`ANDROID_KEYSTORE_ALIAS` (bisher `meinebastelecke`), `ANDROID_KEYSTORE_PASSWORD`.
- Der Keystore gehört **nie** ins Repo; ohne genau diese Datei lassen sich keine Updates der App signieren.
- Der Schritt „Android einrichten“ prüft vor dem Export mit `keytool`, ob Passwort und Alias passen, und
  meldet genau, welches Secret falsch ist (Werte werden nie ausgegeben). Häufigster Fehler: Leerzeichen
  oder Zeilenumbruch am Ende eines Secrets → Wert neu eintippen.
- Godot nimmt dasselbe Passwort für Keystore und Schlüssel (PKCS12-Standard von keytool).
- Lokal prüfen: `keytool -list -keystore <datei> -alias meinebastelecke` (fragt nach dem Passwort).
- Godot liest `GODOT_ANDROID_KEYSTORE_RELEASE_PATH/_USER/_PASSWORD` selbst; der Debug-Schlüssel wird im
  Workflow nur erzeugt, weil Godot ihn prüft.

## Handy-Bedienung

Auf Android aktiviert `TouchAnpassung` automatisch die vergrößerte Oberfläche (siehe Skill `godot-gdscript`).
Neue UI immer auch im Handy-Format prüfen (siehe Skill `godot-testen`, Abschnitt Screenshots).

## Sicherheit

Keine Secrets, Passwörter oder die E-Mail-Adresse des Nutzers in Code, Logs, Commits oder an externe Dienste.
