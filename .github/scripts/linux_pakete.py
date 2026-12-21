#!/usr/bin/env python3
"""Macht aus den Linux-Exporten in build/<App>/ installierbare Pakete (nach alle_exporte.py aufrufen).

Pro App (Liste aus build/releases.json):
  <App>-v<Version>-<arch>.AppImage          für jede Linux-Architektur (x86_64, aarch64)
  <App>-v<Version>-arch-pkgbuild.tar.gz     PKGBUILD + Starter + Symbol für Arch Linux (makepkg -si)

Starter (.desktop) und Symbole (.png) kommen aus packaging/linux/ (siehe README dort).
Die Dateinamen enthalten absichtlich nicht "-linux-", damit der Updater im Programm weiter die
ZIP-Datei findet (Muster "<App>-v*-linux-<arch>.*") – außer er läuft selbst als AppImage.

Fehlt packaging/linux/<app>.desktop (z. B. bei einer neuen App), wird ein einfacher Starter erzeugt
und das Symbol der Haupt-App genommen – mit Hinweis im Log. Eigene Dateien dort sind schöner.

Umgebung:
  VERSION        Versionsnummer (Pflicht)
  APP            nur diese App (Ordnername in build/), sonst alle
  PAKET          appimage oder arch = nur diese Art, sonst beide
  AUSGABE        Ordner der Exporte (Standard: build)
  APPIMAGETOOL   Pfad zu appimagetool (ohne: keine AppImages)
  RUNTIME_AARCH64  Pfad zur AppImage-Laufzeit für aarch64 (ohne: kein aarch64-AppImage)
  GITHUB_REPOSITORY  besitzer/repo für die Download-Adressen im PKGBUILD
"""

import hashlib
import io
import json
import os
import re
import shutil
import subprocess
import sys
import tarfile
import zipfile

PAKETE = os.path.join("packaging", "linux")
# Godot-Architektur im Dateinamen -> AppImage-/Arch-Name
ARCHITEKTUREN = {"x86_64": "x86_64", "arm64": "aarch64"}


def sha256(pfad):
    h = hashlib.sha256()
    with open(pfad, "rb") as datei:
        for block in iter(lambda: datei.read(1 << 20), b""):
            h.update(block)
    return h.hexdigest()


def lies_desktop(pfad):
    """Name und Comment (ohne Sprachzusatz) aus einer .desktop-Datei."""
    werte = {}
    with open(pfad, encoding="utf-8") as datei:
        for zeile in datei:
            treffer = re.match(r"^(Name|Comment)=(.*)$", zeile.strip())
            if treffer:
                werte[treffer.group(1)] = treffer.group(2)
    return werte


def paket_dateien(app_id, titel, ausgabe):
    desktop = os.path.join(PAKETE, app_id + ".desktop")
    if not os.path.isfile(desktop):
        print("::warning::%s fehlt – erzeuge einen einfachen Starter für %s (Vorlage: meinebastelecke.desktop)"
              % (desktop, app_id))
        desktop = os.path.join(ausgabe, app_id + ".desktop")
        with open(desktop, "w", encoding="utf-8") as datei:
            datei.write("[Desktop Entry]\nType=Application\nName=%s\nComment=%s\nExec=%s\nIcon=%s\n"
                        "Terminal=false\nCategories=Utility;\n" % (titel, titel, app_id, app_id))
    symbol = os.path.join(PAKETE, app_id + ".png")
    if not os.path.isfile(symbol):
        print("::notice::%s fehlt, nehme meinebastelecke.png" % symbol)
        symbol = os.path.join(PAKETE, "meinebastelecke.png")
    return desktop, symbol


def appimage(app_id, programm, arch, ziel, desktop, symbol, werkzeug, laufzeit):
    appdir = ziel + ".AppDir"
    shutil.rmtree(appdir, ignore_errors=True)
    os.makedirs(os.path.join(appdir, "usr", "bin"))
    shutil.copy2(programm, os.path.join(appdir, "usr", "bin", app_id))
    os.chmod(os.path.join(appdir, "usr", "bin", app_id), 0o755)
    shutil.copy2(desktop, os.path.join(appdir, app_id + ".desktop"))
    shutil.copy2(symbol, os.path.join(appdir, app_id + ".png"))
    shutil.copy2(symbol, os.path.join(appdir, ".DirIcon"))
    apprun = os.path.join(appdir, "AppRun")
    with open(apprun, "w", encoding="utf-8") as datei:
        datei.write('#!/bin/sh\nHIER="$(dirname "$(readlink -f "$0")")"\nexec "$HIER/usr/bin/%s" "$@"\n' % app_id)
    os.chmod(apprun, 0o755)
    befehl = [werkzeug, "--no-appstream"]
    if laufzeit:
        befehl += ["--runtime-file", laufzeit]
    umgebung = dict(os.environ, ARCH=arch, APPIMAGE_EXTRACT_AND_RUN="1")
    subprocess.run(befehl + [appdir, ziel], check=True, env=umgebung)
    shutil.rmtree(appdir)


def pkgbuild(app_id, name, beschreibung, version, repo, tag, zips, ordner, desktop, symbol):
    with open(os.path.join(PAKETE, "PKGBUILD.in"), encoding="utf-8") as datei:
        text = datei.read()
    basis = "https://github.com/%s/releases/download/%s/" % (repo, tag) if repo else ""
    ersatz = {
        "@ID@": app_id,
        "@NAME@": name,
        # pkgver darf keinen Bindestrich enthalten (1.3.0-beta -> 1.3.0_beta)
        "@PKGVER@": version.replace("-", "_"),
        "@BESCHREIBUNG@": beschreibung.replace('"', "'"),
        "@SEITE@": "https://github.com/%s" % repo if repo else "",
        "@SHA_DESKTOP@": sha256(desktop),
        "@SHA_PNG@": sha256(symbol),
    }
    for arch in ("x86_64", "aarch64"):
        gross = arch.upper()
        if arch in zips:
            zip_name = os.path.basename(zips[arch])
            ersatz["@ZIP_%s@" % gross] = zip_name
            ersatz["@URL_%s@" % gross] = basis + zip_name
            ersatz["@SHA_%s@" % gross] = sha256(zips[arch])
        else:
            # Architektur nicht gebaut: ihre Zeilen weglassen
            text = re.sub(r"^.*_%s=.*\n" % arch, "", text, flags=re.M)
            text = text.replace(" '%s'" % arch, "").replace("'%s' " % arch, "")
    for alt, neu in ersatz.items():
        text = text.replace(alt, neu)
    rest = re.findall(r"@[A-Z_0-9]+@", text)
    if rest:
        sys.exit("::error::PKGBUILD.in: unbekannte Platzhalter %s" % ", ".join(sorted(set(rest))))
    ziel = os.path.join(ordner, "%s-v%s-arch-pkgbuild.tar.gz" % (os.path.basename(ordner), version))
    with tarfile.open(ziel, "w:gz") as archiv:
        def dazu(pfad_oder_text, name_im_archiv, ist_text=False):
            if ist_text:
                daten = pfad_oder_text.encode("utf-8")
                info = tarfile.TarInfo(app_id + "-bin/" + name_im_archiv)
                info.size = len(daten)
                info.mode = 0o644
                archiv.addfile(info, io.BytesIO(daten))
            else:
                archiv.add(pfad_oder_text, app_id + "-bin/" + name_im_archiv)
        dazu(text, "PKGBUILD", True)
        dazu(desktop, app_id + ".desktop")
        dazu(symbol, app_id + ".png")
    return ziel


def main():
    version = os.environ.get("VERSION", "").strip()
    if not version:
        sys.exit("::error::VERSION fehlt")
    ausgabe = os.environ.get("AUSGABE", "build")
    werkzeug = os.environ.get("APPIMAGETOOL", "")
    laufzeit_arm = os.environ.get("RUNTIME_AARCH64", "")
    repo = os.environ.get("GITHUB_REPOSITORY", "")
    nur_app = os.environ.get("APP", "")
    paket = os.environ.get("PAKET", "")
    with open(os.path.join(ausgabe, "releases.json"), encoding="utf-8") as datei:
        releases = json.load(datei)

    for release in releases:
        if nur_app and release["ordner"] != nur_app:
            continue
        ordner = os.path.join(ausgabe, release["ordner"])
        app_id = release["ordner"].lower()
        zips = {}
        for datei_name in sorted(os.listdir(ordner)):
            treffer = re.match(r"^.+-v.+-linux-([A-Za-z0-9_]+)\.zip$", datei_name)
            if treffer and treffer.group(1) in ARCHITEKTUREN:
                zips[ARCHITEKTUREN[treffer.group(1)]] = os.path.join(ordner, datei_name)
        if not zips:
            print("::notice::%s: kein Linux-Export, keine Pakete" % release["ordner"])
            continue
        # Titel "Gartenplaner v1.2.0" -> "Gartenplaner"
        desktop, symbol = paket_dateien(app_id, release["titel"].rsplit(" v", 1)[0], ausgabe)
        angaben = lies_desktop(desktop)

        if paket == "arch":
            pass
        elif werkzeug:
            for arch, zip_pfad in zips.items():
                laufzeit = laufzeit_arm if arch == "aarch64" else ""
                if arch == "aarch64" and not laufzeit:
                    print("::notice::%s: kein aarch64-AppImage (RUNTIME_AARCH64 fehlt)" % release["ordner"])
                    continue
                entpackt = zip_pfad + ".d"
                with zipfile.ZipFile(zip_pfad) as archiv:
                    archiv.extractall(entpackt)
                programm = os.path.join(entpackt, os.listdir(entpackt)[0])
                ziel = os.path.join(ordner, "%s-v%s-%s.AppImage" % (release["ordner"], version, arch))
                print("::group::AppImage %s" % os.path.basename(ziel))
                appimage(app_id, programm, arch, ziel, desktop, symbol, werkzeug, laufzeit)
                print("::endgroup::")
                shutil.rmtree(entpackt)
        else:
            print("::notice::APPIMAGETOOL nicht gesetzt – keine AppImages")

        if paket == "appimage":
            continue
        ziel = pkgbuild(app_id, angaben.get("Name", release["ordner"]), angaben.get("Comment", ""),
                        version, release.get("repo") or repo, release["tag"], zips, ordner, desktop, symbol)
        print("Arch-Paket: %s" % ziel)


if __name__ == "__main__":
    main()
