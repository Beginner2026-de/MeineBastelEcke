#!/usr/bin/env python3
"""Exportiert alle Godot-Export-Vorlagen (Windows und Linux) aus export_presets.cfg.

Aufruf (im Projektordner):  python3 .github/scripts/alle_exporte.py [plan|bauen|infos]
  ohne Angabe  alles nacheinander bauen und die Infos schreiben (lokal)
  plan         nur planen: schreibt die Job-Listen für den Workflow (exporte, pakete, installer, apps) als JSON
               nach $GITHUB_OUTPUT (sonst auf die Konsole). Daraus baut GitHub die einzelnen Jobs.
  bauen        nur die Vorlage aus VORLAGE bauen (ein Job im Workflow)
  infos        aus den Dateien in <AUSGABE>/ version.json (pro App) und releases.json schreiben;
               mit APP nur für diese App
Umgebung:
  VERSION      Versionsnummer, z. B. 0.0.3 (Pflicht)
  GODOT        Pfad zur Godot-Programmdatei (Standard: godot)
  AUSGABE      Zielordner (Standard: build)
  NUR_ANZEIGEN 1 = nur zeigen, was gebaut würde
  MIT_ANDROID  true = Android mit planen, auch wenn hier kein Schlüssel liegt (Workflow: Secret vorhanden)

Eigenes Release-Repository für eine App: packaging/release_repos.cfg (dann Tag "v<Version>" dort).

Neue App: in den Export-Vorlagen ein eigenes Feature eintragen (Features → Benutzerdefiniert, z. B.
"neue_app"), optional config/name.neue_app in project.godot. Mehr braucht es nicht: der Workflow
baut sie, macht Linux-Pakete und ein eigenes Release "neue_app-v<Version>".

Dateinamen:  <App>-v<Version>-<system>-<architektur>.exe / .zip
  App = config/name aus project.godot; bei Vorlagen mit eigenem Feature (z. B. "gartenplaner")
        der Name aus config/name.<feature>, sonst das Feature selbst.

Ein Release pro App: GitHub-Releases kennen keine Ordner, deshalb bekommt jede App ihr eigenes
Release mit eigenem Tag – die Haupt-App "v<Version>", jede Feature-App "<feature>-v<Version>"
(z. B. gartenplaner-v0.0.9). Die Dateien landen in <AUSGABE>/<App>/ (je mit eigener version.json),
die Liste der Releases in <AUSGABE>/releases.json; der Workflow veröffentlicht daraus.

Damit der Updater im Programm das passende Release und die passende Datei findet, schreibt das
Skript vor jedem Export in project.godot:
  application/config/update_tag    Tag-Anfang des eigenen Releases, z. B. "gartenplaner-v"
  application/config/update_datei  Namensmuster der Datei, z. B. "gartenplaner-v*-linux-arm64.*"

Feature-Tags einer Vorlage (custom_features, mehrere mit Komma), z. B. "gartenplaner,no_updater_manager,fdroid":
  - das erste Feature, das kein Schalter ist, bestimmt die App ("gartenplaner")
  - weitere Features sind Varianten und kommen in den Dateinamen ("…-android-fdroid…")
  - Schalter (SCHALTER_FEATURES) ändern den Build:
      no_updater_manager  ohne eigenen Updater (keine Prüfung, kein Update-Reiter), Datei "…-ohne-updater"
Varianten und Builds ohne Updater bekommen kein Setup/AppImage/PKGBUILD; Builds ohne Updater stehen
auch nicht in version.json, damit kein Updater sie lädt.

Aus jeder Android-Vorlage entstehen zwei Dateien: <App>-v<V>-android<…>.apk und <App>-v<V>-android<…>.aab
(Gradle-Build, z. B. für Google Play). Das AAB hat denselben Updater wie die APK – für Google Play eine
Vorlage mit no_updater_manager nehmen (Play erlaubt keine Updates an Play vorbei).

Android wird nur gebaut, wenn ein Signier-Schlüssel da ist (Umgebungsvariable
GODOT_ANDROID_KEYSTORE_RELEASE_PATH, dazu _USER und _PASSWORD; die liest Godot selbst).
Versionsname und Versionscode (1.2.3 -> 10203) setzt das Skript für den Export ein.
Andere Plattformen (macOS, Web) werden übersprungen: macOS bräuchte einen Mac zum Signieren.
"""

import json
import os
import re
import subprocess
import sys

PLATTFORMEN = {
    # Godot-Plattform -> (system, Dateiendung des Exports)
    "Windows Desktop": ("windows", ".exe"),
    "Linux": ("linux", ""),
    "Android": ("android", ".apk"),
}
ERLAUBTE_ZEICHEN = re.compile(r"[^A-Za-z0-9_.-]+")


def lies_cfg(pfad):
    """Liest eine Godot-.cfg-Datei: {abschnitt: {schluessel: roher_wert}}."""
    daten = {}
    abschnitt = None
    with open(pfad, encoding="utf-8") as datei:
        for zeile in datei:
            zeile = zeile.rstrip("\n")
            treffer = re.match(r"^\[(.+)\]\s*$", zeile)
            if treffer:
                abschnitt = treffer.group(1)
                daten.setdefault(abschnitt, {})
            elif abschnitt is not None and "=" in zeile and not zeile.startswith(";"):
                schluessel, wert = zeile.split("=", 1)
                daten[abschnitt][schluessel.strip()] = wert.strip()
    return daten


def text(wert):
    """Godot-String "abc" -> abc (andere Werte unverändert)."""
    if wert is not None and len(wert) >= 2 and wert[0] == '"' and wert[-1] == '"':
        return wert[1:-1].replace('\\"', '"')
    return wert or ""


def sicher(name):
    return ERLAUBTE_ZEICHEN.sub("_", name).strip("_") or "App"


def versions_code(version):
    """1.2.3 -> 10203 (muss bei jedem Android-Update steigen). Zusätze wie -beta zählen nicht."""
    zahlen = [int(z) for z in re.findall(r"\d+", version.split("-")[0])[:3]]
    zahlen += [0] * (3 - len(zahlen))
    return max(1, zahlen[0] * 10000 + zahlen[1] * 100 + zahlen[2])


def setze_android_version(vorlagen_text, version):
    """Trägt Versionsname und -code in alle Android-Vorlagen ein (nur sie haben diese Schlüssel)."""
    vorlagen_text = re.sub(r"^version/code=.*$", "version/code=%d" % versions_code(version), vorlagen_text, flags=re.M)
    return re.sub(r"^version/name=.*$", 'version/name="%s"' % version.split("-")[0], vorlagen_text, flags=re.M)


def setze_aab(vorlagen_text, abschnitt):
    """Schaltet in einer Android-Vorlage Gradle-Build und Format AAB ein (nur für diesen Export)."""
    teile = re.split(r"(?m)^(\[[^\]]+\]\s*$)", vorlagen_text)
    for i in range(1, len(teile), 2):
        if teile[i].strip() == "[%s.options]" % abschnitt:
            inhalt = teile[i + 1]
            for schluessel, wert in (("gradle_build/use_gradle_build", "true"), ("gradle_build/export_format", "1")):
                muster = r"(?m)^" + re.escape(schluessel) + r"=.*$"
                if re.search(muster, inhalt):
                    inhalt = re.sub(muster, "%s=%s" % (schluessel, wert), inhalt)
                else:
                    inhalt = "\n%s=%s" % (schluessel, wert) + inhalt
            teile[i + 1] = inhalt
    return "".join(teile)


def android_schluessel_da():
    if os.environ.get("MIT_ANDROID", "").lower() == "true":
        return True
    pfad = os.environ.get("GODOT_ANDROID_KEYSTORE_RELEASE_PATH", "")
    return bool(pfad) and os.path.isfile(pfad)


def setze_einstellung(projekt_text, schluessel, wert):
    """Schreibt application/<schluessel> in den [application]-Abschnitt."""
    zeile = '%s="%s"' % (schluessel, wert)
    muster = r"^" + re.escape(schluessel) + r"=.*$"
    if re.search(muster, projekt_text, flags=re.M):
        return re.sub(muster, lambda _: zeile, projekt_text, flags=re.M)
    return re.sub(r"^(\[application\]\s*\n)", lambda t: t.group(1) + "\n" + zeile + "\n", projekt_text, count=1, flags=re.M)


def setze_update_datei(projekt_text, muster, tag_anfang, update_repo=""):
    projekt_text = setze_einstellung(projekt_text, "config/update_datei", muster)
    projekt_text = setze_einstellung(projekt_text, "config/update_tag", tag_anfang)
    # Leer = Standard des Updaters (Haupt-Repository)
    return setze_einstellung(projekt_text, "config/update_repo", update_repo)


def lies_release_repos():
    """packaging/release_repos.cfg: {feature: "besitzer/repo"} für Apps mit eigenem Release-Repo."""
    pfad = os.path.join("packaging", "release_repos.cfg")
    if not os.path.isfile(pfad):
        return {}
    return {feature: text(werte.get("repo")) for feature, werte in lies_cfg(pfad).items() if text(werte.get("repo"))}


# Beschriftung der Jobs im Workflow
ARTEN = {"windows": "Windows (.exe)", "linux": "Linux %s (.zip)", "android": "Android (.apk)",
         "aab": "Android (.aab)"}
# Feature-Tags, die keine App sind, sondern nur den Build ändern
OHNE_UPDATER = "no_updater_manager"
SCHALTER_FEATURES = {OHNE_UPDATER}


def plane(version, projekt, vorlagen):
    """Alle Exporte, die gebaut werden: eine Liste von Einträgen (siehe unten)."""
    app_name = text(projekt.get("config/name")) or "App"
    haupt_repo = os.environ.get("GITHUB_REPOSITORY", "")
    eigene_repos = lies_release_repos()
    geplant = []
    for abschnitt in sorted(vorlagen, key=lambda s: [int(t) if t.isdigit() else t for t in s.split(".")]):
        if not re.fullmatch(r"preset\.\d+", abschnitt):
            continue
        vorlage = vorlagen[abschnitt]
        optionen = vorlagen.get(abschnitt + ".options", {})
        name = text(vorlage.get("name"))
        plattform = text(vorlage.get("platform"))
        if plattform not in PLATTFORMEN:
            print("::notice::Übersprungen: \"%s\" (%s wird hier nicht gebaut)" % (name, plattform))
            continue
        if vorlage.get("dedicated_server") == "true":
            print("::notice::Übersprungen: \"%s\" (Server-Export)" % name)
            continue
        system, endung = PLATTFORMEN[plattform]
        if system == "android":
            if not android_schluessel_da():
                print("::notice::Übersprungen: \"%s\" (kein Signier-Schlüssel, Secret ANDROID_KEYSTORE_BASE64 fehlt)" % name)
                continue
        architektur = text(optionen.get("binary_format/architecture")) or "x86_64"
        features = [f.strip() for f in text(vorlage.get("custom_features")).split(",") if f.strip()]
        app_features = [f for f in features if f not in SCHALTER_FEATURES]
        feature = app_features[0] if app_features else ""
        ohne_updater = OHNE_UPDATER in features
        # Varianten (weitere Features) und Schalter in den Dateinamen, damit Builds sich nicht überschreiben
        zusatz = "".join("-" + sicher(f).lower() for f in app_features[1:]) + ("-ohne-updater" if ohne_updater else "")
        app = app_name
        titel = app_name
        tag_anfang = "v"
        release_repo = haupt_repo
        eigenes_repo = ""
        if feature:
            app = text(projekt.get("config/name." + feature)) or feature
            # Anzeigename (Release-Titel, Jobs): "neue_app" -> "Neue App"; Dateinamen bleiben bei app
            titel = text(projekt.get("config/name." + feature)) or feature.replace("_", " ").title()
            tag_anfang = sicher(feature).lower() + "-v"
            eigenes_repo = eigene_repos.get(feature, "")
            if eigenes_repo:
                # Eigenes Repo: eigene Tags "v1.2.0" und eigenes "Latest"
                tag_anfang = "v"
                release_repo = eigenes_repo
        # Android: aus jeder Vorlage eine APK (zum Installieren) und ein AAB für den Google Play Store
        # (Gradle-Build). Eine Vorlage, die schon auf AAB steht, ergibt nur das AAB.
        varianten = [False]
        if system == "android":
            varianten = [True] if optionen.get("gradle_build/export_format", "0") == "1" else [False, True]
        for aab in varianten:
            eintrag = _plane_eintrag(name, abschnitt, system, endung, architektur, app, titel, version,
                                     tag_anfang, release_repo, eigenes_repo, feature, aab,
                                     ohne_updater, zusatz, optionen, projekt)
            geplant.append(eintrag)
    return _pruefe_plan(geplant)


def _plane_eintrag(name, abschnitt, system, endung, architektur, app, titel, version,
                   tag_anfang, release_repo, eigenes_repo, feature, aab, ohne_updater, zusatz, optionen, projekt):
    """Ein Export: Vorlage + Variante (aab = Play-Store-Build) -> Dateiname, Muster, Job-Beschriftung."""
    if system == "android":
        # APKs enthalten alle angehakten Architekturen, deshalb ohne Architektur im Namen
        teil = "android"
    else:
        teil = "%s-%s" % (system, sicher(architektur))
    teil += zusatz
    if aab:
        # Gleicher Name wie die APK, nur .aab. Ältere Updater (Muster "…-android.*") nehmen trotzdem
        # die APK: der Workflow lädt sie vor dem AAB hoch, und sie suchen die erste passende Datei.
        endung = ".aab"
    stamm = "%s-v%s-%s" % (sicher(app), version, teil)
    # Muster für den Updater im Build: bei Android nur die APK
    muster = "%s-v*-%s%s" % (sicher(app), teil, ".apk" if system == "android" else ".*")
    return {
            "vorlage": name,
            # Abschnitt in export_presets.cfg, z. B. "preset.3" (für die Gradle-Optionen beim AAB)
            "abschnitt": abschnitt,
            "aab": aab,
            # Build ohne eigenen Updater (Feature no_updater_manager)
            "ohne_updater": ohne_updater,
            # Variante/Schalter im Namen, z. B. "-fdroid-ohne-updater"; leer = Standard-Build
            "zusatz": zusatz,
            "system": system,
            "architektur": architektur,
            "app": sicher(app),
            "stamm": stamm,
            "endung": endung,
            # Name der fertigen Datei (Linux wird gezippt, damit sie ausführbar bleibt)
            "datei": stamm + (".zip" if system == "linux" else endung),
            "muster": muster,
            "teil": teil,
            "tag_anfang": tag_anfang,
            # Wo das Release landet; eigenes_repo leer = Haupt-Repository
            "release_repo": release_repo,
            "eigenes_repo": eigenes_repo,
            "feature": feature,
            "titel": titel,
            "haupt": not feature,
            "art": (ARTEN["aab"] if aab else (ARTEN[system] % architektur if system == "linux" else ARTEN[system]))
                   + "".join(" " + t for t in zusatz.replace("-ohne-updater", "").split("-") if t)
                   + (" ohne Updater" if ohne_updater else ""),
            # Symbol für den Windows-Installer: aus der Vorlage, sonst das Projektsymbol
            "symbol": text(optionen.get("application/icon")) or text(projekt.get("config/windows_native_icon")),
    }


def _pruefe_plan(geplant):
    if not geplant:
        sys.exit("::error::Keine Export-Vorlage für Windows oder Linux in export_presets.cfg gefunden.")
    doppelt = {}
    for eintrag in geplant:
        doppelt.setdefault(eintrag["datei"], []).append(eintrag["vorlage"])
    for stamm, namen in doppelt.items():
        if len(namen) > 1:
            sys.exit("::error::Diese Vorlagen ergeben denselben Dateinamen %s: %s. "
                     "Bitte bei einer ein Feature (Features → Benutzerdefiniert) oder eine andere Architektur eintragen."
                     % (stamm, ", ".join(namen)))
    # Haupt-App zuerst, dann die anderen Apps; innerhalb der App Reihenfolge der Vorlagen
    geplant.sort(key=lambda e: (not e["haupt"], e["app"].lower()))
    return geplant


def schreibe_plan(geplant):
    """Job-Listen für den Workflow (strategy.matrix)."""
    exporte = [{"vorlage": e["vorlage"], "app": e["app"], "titel": e["titel"], "art": e["art"],
                "system": e["system"], "format": "aab" if e["aab"] else "",
                "kennung": "%s-%s%s" % (e["app"], e["teil"], "-aab" if e["aab"] else "")} for e in geplant]
    apps = []
    pakete = []
    for e in geplant:
        if any(a["app"] == e["app"] for a in apps):
            continue
        apps.append({"app": e["app"], "titel": e["titel"], "haupt": e["haupt"],
                     "tag": e["tag_anfang"] + os.environ.get("VERSION", "").strip(),
                     "repo": e["eigenes_repo"], "feature": e["feature"]})
        if any(x["app"] == e["app"] and x["system"] == "linux" and not x["zusatz"] for x in geplant):
            pakete.append({"app": e["app"], "titel": e["titel"], "paket": "appimage", "art": "AppImage",
                           "dateien": "*.AppImage"})
            pakete.append({"app": e["app"], "titel": e["titel"], "paket": "arch", "art": "Arch-Paket (PKGBUILD)",
                           "dateien": "*-arch-pkgbuild.tar.gz"})
    # Windows-Installer (Inno Setup) für jede App mit Windows-x86_64-Export
    installer = [{"app": e["app"], "titel": e["titel"], "symbol": e["symbol"]}
                 for e in geplant if e["system"] == "windows" and e["architektur"] == "x86_64"
                 and not e["zusatz"]]
    ausgaben = {"exporte": exporte, "pakete": pakete, "installer": installer, "apps": apps}
    for schluessel, wert in ausgaben.items():
        print("%s: %s" % (schluessel, json.dumps(wert, indent=2, ensure_ascii=False)))
    ziel = os.environ.get("GITHUB_OUTPUT", "")
    if ziel:
        with open(ziel, "a", encoding="utf-8") as datei:
            for schluessel, wert in ausgaben.items():
                datei.write("%s=%s\n" % (schluessel, json.dumps(wert, ensure_ascii=False)))


def baue(eintraege, godot, version, ausgabe):
    os.makedirs(ausgabe, exist_ok=True)
    with open("project.godot", encoding="utf-8") as datei:
        original = datei.read()
    with open("export_presets.cfg", encoding="utf-8") as datei:
        vorlagen_original = datei.read()
    mit_version = setze_android_version(vorlagen_original, version)
    try:
        for eintrag in eintraege:
            with open("export_presets.cfg", "w", encoding="utf-8") as datei:
                datei.write(setze_aab(mit_version, eintrag["abschnitt"]) if eintrag["aab"] else mit_version)
            projekt = setze_update_datei(original, eintrag["muster"], eintrag["tag_anfang"], eintrag["eigenes_repo"])
            with open("project.godot", "w", encoding="utf-8") as datei:
                datei.write(projekt)
            ordner = os.path.join(ausgabe, eintrag["app"])
            os.makedirs(ordner, exist_ok=True)
            ziel = os.path.abspath(os.path.join(ordner, eintrag["stamm"] + eintrag["endung"]))
            print("::group::Export \"%s\"" % eintrag["vorlage"])
            befehl = [godot, "--headless", "--export-release", eintrag["vorlage"], ziel]
            if eintrag["aab"]:
                # Legt die Android-Build-Vorlage (res://android/build) an, die der Gradle-Build braucht
                befehl.insert(2, "--install-android-build-template")
            ergebnis = subprocess.run(befehl)
            print("::endgroup::")
            if ergebnis.returncode != 0 or not os.path.isfile(ziel):
                sys.exit("::error::Export \"%s\" ist fehlgeschlagen." % eintrag["vorlage"])
            if eintrag["system"] == "linux":
                # Als zip, damit die Datei ausführbar bleibt
                os.chmod(ziel, 0o755)
                subprocess.run(["zip", "-q", "-j", os.path.join(ordner, eintrag["datei"]), ziel], check=True)
                os.remove(ziel)
            print("Fertig: %s" % os.path.join(ordner, eintrag["datei"]))
    finally:
        with open("project.godot", "w", encoding="utf-8") as datei:
            datei.write(original)
        with open("export_presets.cfg", "w", encoding="utf-8") as datei:
            datei.write(vorlagen_original)


def schreibe_infos(geplant, version, ausgabe, app_name, repo, nur_app=""):
    """version.json pro App (Update-Quelle "eigene Adresse") und releases.json – aus den Dateien, die da sind."""
    releases = {}
    for eintrag in geplant:
        if nur_app and eintrag["app"] != nur_app:
            continue
        if not os.path.isfile(os.path.join(ausgabe, eintrag["app"], eintrag["datei"])):
            continue
        tag = eintrag["tag_anfang"] + version
        e_repo = eintrag["eigenes_repo"] or repo
        basis = "https://github.com/%s/releases/download/%s/" % (e_repo, tag) if e_repo else ""
        r = releases.setdefault(eintrag["app"], {
            "ordner": eintrag["app"], "tag": tag, "titel": "%s v%s" % (eintrag["titel"], version),
            "haupt": eintrag["haupt"], "links": {}, "repo": eintrag["eigenes_repo"],
            "seite": "https://github.com/%s/releases/tag/%s" % (e_repo, tag) if e_repo else "",
        })
        if not eintrag["aab"] and not eintrag["ohne_updater"]:
            r["links"]["%s-%s" % (eintrag["app"], eintrag["teil"])] = basis + eintrag["datei"]
    # Pakete dazu (wenn schon da): Schlüssel = Dateiname ohne "-v<Version>" und Endung,
    # z. B. gartenplaner-windows-x86_64-setup, gartenplaner-arch-pkgbuild, gartenplaner-x86_64 (AppImage)
    for r in releases.values():
        r_repo = r["repo"] or repo
        basis = "https://github.com/%s/releases/download/%s/" % (r_repo, r["tag"]) if r_repo else ""
        for datei_name in sorted(os.listdir(os.path.join(ausgabe, r["ordner"]))):
            for endung in ("-setup.exe", "-arch-pkgbuild.tar.gz", ".AppImage"):
                if datei_name.endswith(endung):
                    schluessel = datei_name.replace("-v%s-" % version, "-")
                    for teil in (".tar.gz", ".exe", ".AppImage"):
                        if schluessel.endswith(teil):
                            schluessel = schluessel[:-len(teil)]
                    r["links"][schluessel] = basis + datei_name
    if not releases:
        sys.exit("::error::Keine fertigen Exporte in %s gefunden." % ausgabe)
    for r in releases.values():
        links = dict(r["links"])
        if r["haupt"]:
            for system, teil in (("windows", "windows-x86_64"), ("linux", "linux-x86_64"), ("android", "android")):
                # Kurzform für ältere Programmversionen: Haupt-App (Windows/Linux: x86_64)
                haupt = "%s-%s" % (sicher(app_name), teil)
                if haupt in links:
                    links[system] = links[haupt]
        info = {"version": version, "seite": r["seite"], "downloads": links}
        with open(os.path.join(ausgabe, r["ordner"], "version.json"), "w", encoding="utf-8") as datei:
            json.dump(info, datei, indent=2, ensure_ascii=False)
        print(json.dumps(info, indent=2, ensure_ascii=False))
    # Haupt-App zuletzt veröffentlichen, damit sie das neueste ("Latest") Release ist
    liste = sorted(({k: v for k, v in r.items() if k != "links"} for r in releases.values()), key=lambda r: r["haupt"])
    with open(os.path.join(ausgabe, "releases.json"), "w", encoding="utf-8") as datei:
        json.dump(liste, datei, indent=2, ensure_ascii=False)
    print(json.dumps(liste, indent=2, ensure_ascii=False))


def pruefe_versions_code(version, projekt):
    """application/config/version_code (für F-Droid, das ihn per Regex aus project.godot liest) muss zur
    Version passen. Fehlt er, rechnet der Export ihn wie bisher aus."""
    code = text(projekt.get("config/version_code")).strip()
    if not code or text(projekt.get("config/version")) != version:
        return
    erwartet = versions_code(version)
    if not code.isdigit() or int(code) != erwartet:
        sys.exit("::error::Projekteinstellung application/config/version_code ist %s, zu Version %s gehört %d. "
                 "Bitte in project.godot config/version_code=%d eintragen (F-Droid liest ihn dort)."
                 % (code, version, erwartet, erwartet))


def main():
    modus = sys.argv[1] if len(sys.argv) > 1 else "alles"
    if modus not in ("alles", "plan", "bauen", "infos"):
        sys.exit("Aufruf: alle_exporte.py [plan|bauen|infos]")
    version = os.environ.get("VERSION", "").strip()
    if not version:
        sys.exit("::error::VERSION fehlt")
    godot = os.path.expanduser(os.environ.get("GODOT", "godot"))
    ausgabe = os.environ.get("AUSGABE", "build")
    repo = os.environ.get("GITHUB_REPOSITORY", "")

    projekt = lies_cfg("project.godot").get("application", {})
    app_name = text(projekt.get("config/name")) or "App"
    pruefe_versions_code(version, projekt)
    geplant = plane(version, projekt, lies_cfg("export_presets.cfg"))

    if modus == "plan":
        schreibe_plan(geplant)
        return
    if modus == "infos":
        schreibe_infos(geplant, version, ausgabe, app_name, repo, os.environ.get("APP", ""))
        return
    if modus == "bauen":
        vorlage = os.environ.get("VORLAGE", "")
        aab = os.environ.get("FORMAT", "") == "aab"
        geplant = [e for e in geplant if e["vorlage"] == vorlage and e["aab"] == aab]
        if not geplant:
            sys.exit("::error::Vorlage \"%s\" gibt es nicht (oder sie wird nicht gebaut)." % vorlage)
    for eintrag in geplant:
        print("Geplant: \"%s\" -> %s" % (eintrag["vorlage"], eintrag["datei"]))
    if os.environ.get("NUR_ANZEIGEN") == "1":
        return
    baue(geplant, godot, version, ausgabe)
    if modus == "alles":
        schreibe_infos(geplant, version, ausgabe, app_name, repo)


if __name__ == "__main__":
    main()
