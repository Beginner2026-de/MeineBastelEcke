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
  VERSION      Versionsnummer für alle Apps erzwingen, z. B. 0.0.3 (sonst die Nummer jeder App aus project.godot)
  GODOT        Pfad zur Godot-Programmdatei (Standard: godot)
  AUSGABE      Zielordner (Standard: build)
  NUR_ANZEIGEN 1 = nur zeigen, was gebaut würde
  MIT_ANDROID  true = Android mit planen, auch wenn hier kein Schlüssel liegt (Workflow: Secret vorhanden)

Eigenes Release-Repository für eine App: packaging/release_repos.cfg (dann Tag "v<Version>" dort).

Versionsnummern: jede App hat ihre eigene (project.godot, Abschnitt [application]):
  config/version="0.0.14"                 MeineBastelEcke und jede App ohne eigene Nummer
  config/version.gartenplaner="0.0.13"    Gartenplaner (Feature-Tag + Godot-Override, gilt im Export)
  config/version_code[.gartenplaner]=13   optional, für F-Droid (wird geprüft)
"plan" baut nur Apps, deren Nummer es noch nicht als Release-Tag gibt, und warnt bei Apps, deren Dateien
sich seit ihrem letzten Release geändert haben, ohne dass die Nummer erhöht wurde (packaging/versionen.cfg).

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
from base64 import b64encode
from fnmatch import fnmatch

PLATTFORMEN = {
    # Godot-Plattform -> (system, Dateiendung des Exports)
    "Windows Desktop": ("windows", ".exe"),
    "Linux": ("linux", ""),
    "Android": ("android", ".apk"),
}
ERLAUBTE_ZEICHEN = re.compile(r"[^A-Za-z0-9_.-]+")


def lies_cfg(pfad):
    """Liest eine Godot-.cfg-Datei: {abschnitt: {schluessel: roher_wert}}."""
    with open(pfad, encoding="utf-8") as datei:
        return lies_cfg_text(datei.read())


def lies_cfg_text(inhalt):
    """Wie lies_cfg, aber aus einem Text (z. B. einer älteren Fassung aus git)."""
    daten = {}
    abschnitt = None
    for zeile in inhalt.splitlines():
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


def liste(wert):
    """PackedStringArray("a", "b") oder ["a", "b"] -> ["a", "b"]."""
    return re.findall(r'"((?:[^"\\]|\\.)*)"', wert or "")


GUELTIGE_VERSION = re.compile(r"^[0-9]+\.[0-9]+\.[0-9]+(-[0-9A-Za-z.]+)?$")


def app_version(projekt, feature):
    """Versionsnummer einer App: VERSION aus der Umgebung, sonst config/version.<feature>, sonst config/version."""
    erzwungen = os.environ.get("VERSION", "").strip()
    if erzwungen:
        return erzwungen.lstrip("vV")
    eigene = text(projekt.get("config/version." + feature)) if feature else ""
    return (eigene or text(projekt.get("config/version"))).strip().lstrip("vV")


def version_schluessel(projekt, feature, art="version"):
    """Projekteinstellung der Nummer einer App, z. B. "config/version.gartenplaner" (art "version_code" analog)."""
    if feature and ("config/version." + feature) in projekt:
        return "config/%s.%s" % (art, feature)
    return "config/" + art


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


def lies_umzugs_hinweise():
    """Features mit umzugs_hinweis=true in packaging/release_repos.cfg (früher im Haupt-Repo veröffentlicht)."""
    pfad = os.path.join("packaging", "release_repos.cfg")
    if not os.path.isfile(pfad):
        return set()
    return {feature for feature, werte in lies_cfg(pfad).items()
            if text(werte.get("umzugs_hinweis", "false")).strip().lower() == "true"}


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


def plane(projekt, vorlagen):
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
        version = app_version(projekt, feature)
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
            eintrag["vorlage_daten"] = (vorlage, optionen)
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
            # Versionsnummer dieser App (eigene oder die von MeineBastelEcke)
            "version": version,
            "tag": tag_anfang + version,
            # Tag im Haupt-Repository, an dem der Quellcode dieser Version steht (auch bei eigenem Release-Repo)
            "quell_tag": ("%s-v" % sicher(feature).lower() if feature else "v") + version,
            # Wo die Nummer in project.godot steht (für Hinweise)
            "version_schluessel": version_schluessel(projekt, feature),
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
                "version": e["version"], "system": e["system"], "format": "aab" if e["aab"] else "",
                "kennung": "%s-%s%s" % (e["app"], e["teil"], "-aab" if e["aab"] else "")} for e in geplant]
    apps = []
    pakete = []
    umzugs_hinweise = lies_umzugs_hinweise()
    for e in geplant:
        if any(a["app"] == e["app"] for a in apps):
            continue
        apps.append({"app": e["app"], "titel": e["titel"], "haupt": e["haupt"], "version": e["version"],
                     "tag": e["tag"], "repo": e["eigenes_repo"], "feature": e["feature"],
                     # Hinweis-Release im Haupt-Repo für alte Programmversionen (nur mit eigenem Repo)
                     "umzugs_hinweis": bool(e["eigenes_repo"]) and e["feature"] in umzugs_hinweise})
        if any(x["app"] == e["app"] and x["system"] == "linux" and not x["zusatz"] for x in geplant):
            pakete.append({"app": e["app"], "titel": e["titel"], "version": e["version"], "paket": "appimage",
                           "art": "AppImage", "dateien": "*.AppImage"})
            pakete.append({"app": e["app"], "titel": e["titel"], "version": e["version"], "paket": "arch",
                           "art": "Arch-Paket (PKGBUILD)", "dateien": "*-arch-pkgbuild.tar.gz"})
    # Windows-Installer (Inno Setup) für jede App mit Windows-x86_64-Export
    installer = [{"app": e["app"], "titel": e["titel"], "version": e["version"], "symbol": e["symbol"]}
                 for e in geplant if e["system"] == "windows" and e["architektur"] == "x86_64"
                 and not e["zusatz"]]
    ausgaben = {"exporte": exporte, "pakete": pakete, "installer": installer, "apps": apps,
                "bauen": "true" if geplant else "false"}
    for schluessel, wert in ausgaben.items():
        print("%s: %s" % (schluessel, json.dumps(wert, indent=2, ensure_ascii=False)))
    ziel = os.environ.get("GITHUB_OUTPUT", "")
    if ziel:
        with open(ziel, "a", encoding="utf-8") as datei:
            for schluessel, wert in ausgaben.items():
                datei.write("%s=%s\n" % (schluessel, wert if isinstance(wert, str) else json.dumps(wert, ensure_ascii=False)))


def baue(eintraege, godot, ausgabe):
    os.makedirs(ausgabe, exist_ok=True)
    with open("project.godot", encoding="utf-8") as datei:
        original = datei.read()
    with open("export_presets.cfg", encoding="utf-8") as datei:
        vorlagen_original = datei.read()
    try:
        for eintrag in eintraege:
            mit_version = setze_android_version(vorlagen_original, eintrag["version"])
            with open("export_presets.cfg", "w", encoding="utf-8") as datei:
                datei.write(setze_aab(mit_version, eintrag["abschnitt"]) if eintrag["aab"] else mit_version)
            projekt = setze_update_datei(original, eintrag["muster"], eintrag["tag_anfang"], eintrag["eigenes_repo"])
            # Die Nummer, die das Programm anzeigt und mit der der Updater vergleicht
            projekt = setze_einstellung(projekt, "config/version", eintrag["version"]) if eintrag["haupt"] \
                else setze_einstellung(projekt, "config/version." + eintrag["feature"], eintrag["version"])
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


def schreibe_infos(geplant, ausgabe, app_name, repo, nur_app=""):
    """version.json pro App (Update-Quelle "eigene Adresse") und releases.json – aus den Dateien, die da sind."""
    releases = {}
    for eintrag in geplant:
        if nur_app and eintrag["app"] != nur_app:
            continue
        if not os.path.isfile(os.path.join(ausgabe, eintrag["app"], eintrag["datei"])):
            continue
        version = eintrag["version"]
        tag = eintrag["tag"]
        e_repo = eintrag["eigenes_repo"] or repo
        basis = "https://github.com/%s/releases/download/%s/" % (e_repo, tag) if e_repo else ""
        r = releases.setdefault(eintrag["app"], {
            "ordner": eintrag["app"], "tag": tag, "titel": "%s v%s" % (eintrag["titel"], version),
            "haupt": eintrag["haupt"], "links": {}, "repo": eintrag["eigenes_repo"], "version": version,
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
                    schluessel = datei_name.replace("-v%s-" % r["version"], "-")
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
        info = {"version": r["version"], "seite": r["seite"], "downloads": links}
        with open(os.path.join(ausgabe, r["ordner"], "version.json"), "w", encoding="utf-8") as datei:
            json.dump(info, datei, indent=2, ensure_ascii=False)
        print(json.dumps(info, indent=2, ensure_ascii=False))
    # Haupt-App zuletzt veröffentlichen, damit sie das neueste ("Latest") Release ist
    liste = sorted(({k: v for k, v in r.items() if k != "links"} for r in releases.values()), key=lambda r: r["haupt"])
    with open(os.path.join(ausgabe, "releases.json"), "w", encoding="utf-8") as datei:
        json.dump(liste, datei, indent=2, ensure_ascii=False)
    print(json.dumps(liste, indent=2, ensure_ascii=False))


# --- Welche Apps werden gebaut? (Modus "plan") ---

VERSIONEN_CFG = os.path.join("packaging", "versionen.cfg")
# Zeilen in project.godot, die eine Versionsnummer sind (zählen nicht als Änderung an einer App)
VERSIONS_ZEILE = re.compile(r"^[+-]\s*config/version(_code)?(\.[A-Za-z0-9_]+)?\s*=")


def lies_versionen_cfg():
    """packaging/versionen.cfg: ob gewarnt wird und welche Dateien zu keiner App gehören."""
    cfg = lies_cfg(VERSIONEN_CFG).get("warnung", {}) if os.path.isfile(VERSIONEN_CFG) else {}
    return {"aktiv": text(cfg.get("aktiv", "true")).strip().lower() != "false",
            "ignorieren": liste(cfg.get("ignorieren"))}


def git(*argumente):
    return subprocess.run(["git", "-c", "core.quotepath=off"] + list(argumente), capture_output=True, text=True)


def tag_existiert(repo, tag):
    """Gibt es den Tag schon? repo leer = dieses Repository (origin), sonst das eigene Release-Repo der App."""
    ziel = "https://github.com/%s.git" % repo if repo else "origin"
    argumente = ["ls-remote", "--exit-code", "--tags", ziel, "refs/tags/" + tag]
    ergebnis = git(*argumente)
    token = os.environ.get("RELEASE_TOKEN", "")
    if ergebnis.returncode not in (0, 2) and repo and token:
        # Privates Release-Repo: mit Token fragen (der Token erscheint nicht im Log)
        kopf = b64encode(("x-access-token:" + token).encode()).decode()
        ergebnis = git("-c", "http.extraHeader=Authorization: Basic " + kopf, *argumente)
    if ergebnis.returncode == 0:
        return True
    if ergebnis.returncode == 2:
        return False
    sys.exit("::error::Konnte nicht prüfen, ob es den Tag %s in %s gibt: %s"
             % (tag, repo or "diesem Repository", ergebnis.stderr.strip()))


def nur_neue_versionen(geplant, vorlagen):
    """Nur die Apps, deren Versionsnummer es noch nicht als Release gibt. Für die anderen: Hinweis und
    eine Warnung, wenn sich ihre Dateien seit dem letzten Release geändert haben."""
    einstellungen = lies_versionen_cfg()
    apps = {}
    for eintrag in geplant:
        apps.setdefault(eintrag["app"], []).append(eintrag)
    bleiben = []
    for eintraege in apps.values():
        e = eintraege[0]
        version = e["version"]
        if not version or version == "0.0.0":
            print("::notice::%s: keine Versionsnummer (oder 0.0.0) in %s – wird nicht gebaut."
                  % (e["titel"], e["version_schluessel"]))
            continue
        if tag_existiert(e["eigenes_repo"], e["tag"]):
            print("::notice::%s v%s ist schon veröffentlicht – wird nicht gebaut. Für ein neues Release "
                  "%s in project.godot erhöhen." % (e["titel"], version, e["version_schluessel"]))
            if einstellungen["aktiv"]:
                warne_bei_aenderungen(eintraege, vorlagen, einstellungen["ignorieren"])
            continue
        print("%s: neue Version %s – wird gebaut und veröffentlicht (%s)"
              % (e["titel"], version, e["eigenes_repo"] or "dieses Repository"))
        bleiben.extend(eintraege)
    if not bleiben:
        print("::notice::Keine App hat eine neue Versionsnummer – es wird nichts gebaut.")
    return bleiben


def gehoert_zur_vorlage(pfad, vorlage):
    """Kommt die Datei (Pfad im Repo) in einen Export dieser Vorlage? Nach den Einstellungen unter
    Export → Ressourcen: alle / ausgewählte ausschließen / nur ausgewählte, dazu die Filter."""
    pfad_ohne_import = pfad[:-len(".import")] if pfad.endswith(".import") else pfad
    res = "res://" + pfad_ohne_import
    name = os.path.basename(pfad_ohne_import)

    def passt(filter_text):
        muster = [m.strip() for m in text(filter_text).split(",") if m.strip()]
        return any(fnmatch(pfad_ohne_import, m) or fnmatch(res, m) or fnmatch(name, m) for m in muster)

    if passt(vorlage.get("exclude_filter")):
        return False
    art = text(vorlage.get("export_filter"))
    dateien = set(liste(vorlage.get("export_files")))
    if art == "exclude":
        return res not in dateien
    if art in ("resources", "scenes"):
        # Nur ausgewählte: deren Abhängigkeiten kennt nur Godot, darum hier nur die Liste selbst
        return res in dateien or passt(vorlage.get("include_filter"))
    return True


def _vorlagen_der_app(vorlagen, namen):
    """{name: (vorlage ohne Versionsangaben, optionen ohne Versionsangaben)} – zum Vergleichen zweier Fassungen."""
    ergebnis = {}
    for abschnitt, werte in vorlagen.items():
        if re.fullmatch(r"preset\.\d+", abschnitt) and text(werte.get("name")) in namen:
            optionen = {k: v for k, v in vorlagen.get(abschnitt + ".options", {}).items()
                        if k not in ("version/code", "version/name")}
            ergebnis[text(werte.get("name"))] = (werte, optionen)
    return ergebnis


def warne_bei_aenderungen(eintraege, vorlagen, ignorieren):
    """Warnung, wenn Dateien der App sich seit ihrem Release-Tag geändert haben (Version nicht erhöht)."""
    e = eintraege[0]
    basis = git("rev-parse", "-q", "--verify", "refs/tags/%s^{commit}" % e["quell_tag"]).stdout.strip()
    if not basis:
        print("::notice::%s: Tag %s fehlt hier, Änderungen seit dem letzten Release werden nicht geprüft."
              % (e["titel"], e["quell_tag"]))
        return
    geaendert = git("diff", "--name-only", "--no-renames", "-z", basis, "HEAD")
    if geaendert.returncode != 0:
        print("::notice::%s: Vergleich mit %s nicht möglich: %s" % (e["titel"], e["quell_tag"], geaendert.stderr.strip()))
        return
    namen = {x["vorlage"] for x in eintraege}
    vorlagen_daten = [x["vorlage_daten"][0] for x in eintraege]
    treffer = []
    for pfad in [p for p in geaendert.stdout.split("\0") if p]:
        if any(fnmatch(pfad, m) for m in ignorieren):
            continue
        if pfad == "project.godot":
            unterschied = git("diff", "-U0", basis, "HEAD", "--", "project.godot").stdout.splitlines()
            zeilen = [z for z in unterschied if z[:1] in "+-" and not z.startswith(("+++", "---"))
                      and z[1:].strip() and not VERSIONS_ZEILE.match(z)]
            if zeilen:
                treffer.append(pfad)
        elif pfad == "export_presets.cfg":
            alt = git("show", "%s:export_presets.cfg" % basis)
            if alt.returncode != 0 or _vorlagen_der_app(lies_cfg_text(alt.stdout), namen) != _vorlagen_der_app(vorlagen, namen):
                treffer.append(pfad + " (Vorlagen dieser App)")
        elif any(gehoert_zur_vorlage(pfad, v) for v in vorlagen_daten):
            treffer.append(pfad)
    if treffer:
        beispiele = ", ".join(treffer[:5]) + (" … (%d Dateien)" % len(treffer) if len(treffer) > 5 else "")
        print("::warning title=%s: Version nicht erhöht::Seit %s geändert: %s. Diese Änderungen erreichen die "
              "Nutzer erst, wenn %s in project.godot erhöht wird." % (e["titel"], e["quell_tag"], beispiele,
                                                                      e["version_schluessel"]))
    else:
        print("%s: seit %s nichts an der App geändert" % (e["titel"], e["quell_tag"]))


def pruefe_versionen(projekt, apps):
    """Jede Versionsnummer muss gültig sein. config/version_code (für F-Droid, das ihn per Regex aus
    project.godot liest) muss zur Version der App passen: config/version_code.<feature> zu
    config/version.<feature>, sonst config/version_code zu config/version. Fehlt er, rechnet der Export
    ihn wie bisher aus."""
    for feature in apps:
        version = app_version(projekt, feature)
        if not version or version == "0.0.0":
            continue
        if not GUELTIGE_VERSION.match(version):
            sys.exit("::error::Ungültige Versionsnummer '%s' in %s (erwartet z. B. 1.2.0 oder 1.3.0-beta)"
                     % (version, "VERSION" if os.environ.get("VERSION", "").strip()
                        else version_schluessel(projekt, feature)))
        if os.environ.get("VERSION", "").strip():
            continue
        code_schluessel = version_schluessel(projekt, feature, "version_code")
        code = text(projekt.get(code_schluessel)).strip()
        if not code:
            continue
        erwartet = versions_code(version)
        if not code.isdigit() or int(code) != erwartet:
            sys.exit("::error::Projekteinstellung application/%s ist %s, zu Version %s gehört %d. "
                     "Bitte in project.godot %s=%d eintragen (F-Droid liest ihn dort)."
                     % (code_schluessel, code, version, erwartet, code_schluessel, erwartet))


def main():
    modus = sys.argv[1] if len(sys.argv) > 1 else "alles"
    if modus not in ("alles", "plan", "bauen", "infos"):
        sys.exit("Aufruf: alle_exporte.py [plan|bauen|infos]")
    godot = os.path.expanduser(os.environ.get("GODOT", "godot"))
    ausgabe = os.environ.get("AUSGABE", "build")
    repo = os.environ.get("GITHUB_REPOSITORY", "")

    projekt = lies_cfg("project.godot").get("application", {})
    app_name = text(projekt.get("config/name")) or "App"
    vorlagen = lies_cfg("export_presets.cfg")
    geplant = plane(projekt, vorlagen)
    pruefe_versionen(projekt, sorted({e["feature"] for e in geplant}))

    if modus == "plan":
        schreibe_plan(nur_neue_versionen(geplant, vorlagen))
        return
    if modus == "infos":
        schreibe_infos(geplant, ausgabe, app_name, repo, os.environ.get("APP", ""))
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
    baue(geplant, godot, ausgabe)
    if modus == "alles":
        schreibe_infos(geplant, ausgabe, app_name, repo)


if __name__ == "__main__":
    main()
