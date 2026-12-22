# Gartenplaner bei F-Droid

`com.beginner2026.gartenplanner.yml` ist ein **Entwurf** für das Bau-Rezept, das F-Droid in seinem
Repository [fdroiddata](https://gitlab.com/fdroid/fdroiddata) unter `metadata/` braucht. Es gehört nicht
in dieses Repo, sondern wird dort per Merge Request eingereicht. Hier liegt es nur, damit man es pflegen kann.

Aufgebaut nach der offiziellen Vorlage `templates/build-godot.yml` aus fdroiddata und einem Godot-4.7.2-Rezept,
das dort schon läuft (`metadata/org.seishingakuen.shougibu.yml`).

## Was das Rezept macht

1. Godot 4.7.2 aus dem Quellcode bauen: Editor für Linux und die Android-Vorlage (nur arm64).
   F-Droid erlaubt keine fertigen Godot-Dateien von godotengine.org.
2. Die vorhandene Export-Vorlage „Android (gartenplaner)“ nur für diesen Bau ändern:
   - unsigniert (F-Droid signiert selbst),
   - selbst gebaute Android-Vorlage statt der offiziellen,
   - nur 64-Bit,
   - Features `gartenplaner,no_updater_manager,fdroid` → **kein eigener Updater** (F-Droid-Regel).
3. Exportieren.

Neue Versionen findet F-Droid über die Tags `v…` und liest `config/version_code` und `config/version`
aus `project.godot`. Darum muss `config/version_code` bei jeder Version passen (der Release-Workflow prüft das).

Texte, Icon und Screenshots liest F-Droid aus `fastlane/metadata/android/`.

## Vor dem Einreichen

- [ ] `License:` eintragen (SPDX-Kennung, z. B. `GPL-3.0-or-later`) und eine `LICENSE`-Datei ins Repo
- [ ] Version/Commit im `Builds`-Block auf die aktuelle Version setzen
- [ ] Lokal testen (siehe unten), bis `fdroid build` durchläuft

## Lokal testen (Linux, mit Docker/Podman)

```bash
git clone https://gitlab.com/fdroid/fdroiddata.git && cd fdroiddata
cp /pfad/zu/MeineBastelEcke/packaging/fdroid/com.beginner2026.gartenplanner.yml metadata/
fdroid readmeta
fdroid rewritemeta com.beginner2026.gartenplanner
fdroid lint com.beginner2026.gartenplanner
fdroid checkupdates --allow-dirty com.beginner2026.gartenplanner
fdroid build -v -l com.beginner2026.gartenplanner     # im Build-Container von F-Droid
```

Das Rezept ist noch **nicht** gebaut worden. Die Godot-Schritte sind von einem laufenden Rezept übernommen,
aber Fehler beim ersten echten Bau sind wahrscheinlich.
