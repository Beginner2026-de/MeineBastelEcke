#!/usr/bin/env python3
"""Exportiert alle Godot-Export-Vorlagen (Windows und Linux) aus export_presets.cfg.

Aufruf (im Projektordner):  python3 .github/scripts/alle_exporte.py
Umgebung:
  VERSION      Versionsnummer, z. B. 0.0.3 (Pflicht)
  GODOT        Pfad zur Godot-Programmdatei (Standard: godot)
  AUSGABE      Zielordner (Standard: build)
  NUR_ANZEIGEN 1 = nur zeigen, was gebaut würde

Dateinamen:  <App>-v<Version>-<system>-<architektur>.exe / .zip
  App = config/name aus project.godot; bei Vorlagen mit eigenem Feature (z. B. "gartenplaner")
        der Name aus config/name.<feature>, sonst das Feature selbst.

Damit der Updater im Programm die passende Datei findet, schreibt das Skript vor jedem Export
das Namensmuster nach application/config/update_datei in project.godot (z. B.
"gartenplaner-v*-linux-arm64.*"). Jedes Programm sucht dann nur nach seiner eigenen Art.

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


def android_schluessel_da():
    pfad = os.environ.get("GODOT_ANDROID_KEYSTORE_RELEASE_PATH", "")
    return bool(pfad) and os.path.isfile(pfad)


def setze_update_datei(projekt_text, muster):
    """Schreibt application/config/update_datei in den [application]-Abschnitt."""
    zeile = 'config/update_datei="%s"' % muster
    if re.search(r"^config/update_datei=.*$", projekt_text, flags=re.M):
        return re.sub(r"^config/update_datei=.*$", zeile, projekt_text, flags=re.M)
    return re.sub(r"^(\[application\]\s*\n)", r"\1\n" + zeile + "\n", projekt_text, count=1, flags=re.M)


def main():
    version = os.environ.get("VERSION", "").strip()
    if not version:
        sys.exit("::error::VERSION fehlt")
    godot = os.path.expanduser(os.environ.get("GODOT", "godot"))
    ausgabe = os.environ.get("AUSGABE", "build")
    nur_anzeigen = os.environ.get("NUR_ANZEIGEN") == "1"
    repo = os.environ.get("GITHUB_REPOSITORY", "")

    projekt = lies_cfg("project.godot").get("application", {})
    app_name = text(projekt.get("config/name")) or "App"
    vorlagen = lies_cfg("export_presets.cfg")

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
            if optionen.get("gradle_build/export_format", "0") != "0":
                print("::notice::Übersprungen: \"%s\" (nur APK wird gebaut, AAB braucht den Gradle-Build)" % name)
                continue
        architektur = text(optionen.get("binary_format/architecture")) or "x86_64"
        features = [f.strip() for f in text(vorlage.get("custom_features")).split(",") if f.strip()]
        app = app_name
        if features:
            app = text(projekt.get("config/name." + features[0])) or features[0]
        # Android-APKs enthalten alle angehakten Architekturen, deshalb ohne Architektur im Namen
        teil = system if system == "android" else "%s-%s" % (system, sicher(architektur))
        stamm = "%s-v%s-%s" % (sicher(app), version, teil)
        geplant.append({
            "vorlage": name,
            "system": system,
            "architektur": architektur,
            "app": sicher(app),
            "stamm": stamm,
            "endung": endung,
            "muster": "%s-v*-%s.*" % (sicher(app), teil),
            "teil": teil,
        })

    if not geplant:
        sys.exit("::error::Keine Export-Vorlage für Windows oder Linux in export_presets.cfg gefunden.")
    doppelt = {}
    for eintrag in geplant:
        doppelt.setdefault(eintrag["stamm"], []).append(eintrag["vorlage"])
    for stamm, namen in doppelt.items():
        if len(namen) > 1:
            sys.exit("::error::Diese Vorlagen ergeben denselben Dateinamen %s: %s. "
                     "Bitte bei einer ein Feature (Features → Benutzerdefiniert) oder eine andere Architektur eintragen."
                     % (stamm, ", ".join(namen)))

    for eintrag in geplant:
        print("Geplant: \"%s\" -> %s" % (eintrag["vorlage"], eintrag["stamm"]))
    if nur_anzeigen:
        return

    os.makedirs(ausgabe, exist_ok=True)
    with open("project.godot", encoding="utf-8") as datei:
        original = datei.read()
    with open("export_presets.cfg", encoding="utf-8") as datei:
        vorlagen_original = datei.read()
    with open("export_presets.cfg", "w", encoding="utf-8") as datei:
        datei.write(setze_android_version(vorlagen_original, version))

    downloads = {}
    try:
        for eintrag in geplant:
            with open("project.godot", "w", encoding="utf-8") as datei:
                datei.write(setze_update_datei(original, eintrag["muster"]))
            ziel = os.path.abspath(os.path.join(ausgabe, eintrag["stamm"] + eintrag["endung"]))
            print("::group::Export \"%s\"" % eintrag["vorlage"])
            ergebnis = subprocess.run([godot, "--headless", "--export-release", eintrag["vorlage"], ziel])
            print("::endgroup::")
            if ergebnis.returncode != 0 or not os.path.isfile(ziel):
                sys.exit("::error::Export \"%s\" ist fehlgeschlagen." % eintrag["vorlage"])

            datei_name = os.path.basename(ziel)
            if eintrag["system"] == "linux":
                # Als zip, damit die Datei ausführbar bleibt
                os.chmod(ziel, 0o755)
                datei_name = eintrag["stamm"] + ".zip"
                subprocess.run(["zip", "-q", "-j", os.path.join(ausgabe, datei_name), ziel], check=True)
                os.remove(ziel)
            schluessel = "%s-%s" % (eintrag["app"], eintrag["teil"])
            downloads[schluessel] = datei_name
    finally:
        with open("project.godot", "w", encoding="utf-8") as datei:
            datei.write(original)
        with open("export_presets.cfg", "w", encoding="utf-8") as datei:
            datei.write(vorlagen_original)

    # version.json für die Update-Quelle "eigene Adresse"
    basis = "https://github.com/%s/releases/download/v%s/" % (repo, version) if repo else ""
    links = {schluessel: basis + datei for schluessel, datei in downloads.items()}
    for system, teil in (("windows", "windows-x86_64"), ("linux", "linux-x86_64"), ("android", "android")):
        # Kurzform für ältere Programmversionen: Haupt-App (Windows/Linux: x86_64)
        haupt = "%s-%s" % (sicher(app_name), teil)
        if haupt in links:
            links[system] = links[haupt]
    info = {
        "version": version,
        "seite": "https://github.com/%s/releases/tag/v%s" % (repo, version) if repo else "",
        "downloads": links,
    }
    with open(os.path.join(ausgabe, "version.json"), "w", encoding="utf-8") as datei:
        json.dump(info, datei, indent=2, ensure_ascii=False)
    print(json.dumps(info, indent=2, ensure_ascii=False))


if __name__ == "__main__":
    main()
