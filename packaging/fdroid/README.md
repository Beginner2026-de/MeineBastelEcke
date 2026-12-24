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

Der Gartenplaner hat eine eigene Versionsnummer (siehe `packaging/versionen.cfg`). Neue Versionen findet
F-Droid über die Tags `gartenplaner-v…` in diesem Repository (legt der Release-Workflow an) und liest
`config/version_code.gartenplaner` und `config/version.gartenplaner` aus `project.godot`. Darum muss
`config/version_code.gartenplaner` bei jeder Version passen (der Release-Workflow prüft das).
Im `Builds`-Block steht als `commit` ebenfalls der Tag `gartenplaner-v<Version>`.

Texte, Icon und Screenshots liest F-Droid aus `fastlane/metadata/android/`.

## Vor dem Einreichen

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
