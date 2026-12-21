#!/usr/bin/env python3
"""Baut aus dem Windows-Export einer App ein Installationsprogramm (Inno Setup, packaging/windows/installer.iss).

Ergebnis: <AUSGABE>/<APP>/<APP>-v<Version>-windows-x86_64-setup.exe
Die portable .exe bleibt daneben im Release.

Umgebung:
  VERSION   Versionsnummer (Pflicht)
  APP       Ordner/Dateiname der App in build/, z. B. gartenplaner (Pflicht)
  TITEL     Anzeigename, z. B. Gartenplaner (Standard: APP)
  SYMBOL    .ico-Datei, als res://… oder Pfad (Standard: UI/icon_bastelecke.ico)
  AUSGABE   Ordner der Exporte (Standard: build)
  ISCC      Pfad zu ISCC.exe (Standard: suchen)
"""

import os
import re
import shutil
import subprocess
import sys
import tempfile

ISS = os.path.join("packaging", "windows", "installer.iss")
STANDARD_SYMBOL = os.path.join("UI", "icon_bastelecke.ico")


def finde_iscc():
    kandidaten = [os.environ.get("ISCC", ""), shutil.which("iscc") or "", shutil.which("ISCC") or ""]
    for basis in (os.environ.get("ProgramFiles(x86)", ""), os.environ.get("ProgramFiles", "")):
        if basis:
            kandidaten.append(os.path.join(basis, "Inno Setup 6", "ISCC.exe"))
    for pfad in kandidaten:
        if pfad and os.path.isfile(pfad):
            return pfad
    sys.exit("::error::Inno Setup (ISCC.exe) nicht gefunden")


def main():
    version = os.environ.get("VERSION", "").strip()
    app = os.environ.get("APP", "").strip()
    if not version or not app:
        sys.exit("::error::VERSION und APP sind Pflicht")
    titel = os.environ.get("TITEL", "").strip() or app
    ausgabe = os.environ.get("AUSGABE", "build")
    symbol = os.environ.get("SYMBOL", "").strip().replace("res://", "") or STANDARD_SYMBOL
    if not os.path.isfile(symbol):
        print("::notice::Symbol %s fehlt, nehme %s" % (symbol, STANDARD_SYMBOL))
        symbol = STANDARD_SYMBOL

    ordner = os.path.join(ausgabe, app)
    quelle = os.path.join(ordner, "%s-v%s-windows-x86_64.exe" % (app, version))
    if not os.path.isfile(quelle):
        sys.exit("::error::Windows-Export fehlt: %s" % quelle)

    # Merker für den Updater: liegt nach der Installation als paket_art.txt neben dem Programm
    merker = os.path.join(tempfile.mkdtemp(), "paket_art.txt")
    with open(merker, "w", encoding="utf-8") as datei:
        datei.write("setup\n")

    # Dateiversion von Windows: nur Zahlen (1.3.0-beta -> 1.3.0.0)
    zahlen = (re.findall(r"\d+", version.split("-")[0]) + ["0", "0", "0"])[:3]
    datei = "%s-v%s-windows-x86_64-setup" % (app, version)
    befehl = [finde_iscc(), "/Qp",
              "/DAPP_NAME=" + titel,
              "/DAPP_ID=" + app.lower(),
              "/DAPP_VERSION=" + version,
              "/DAPP_VERSION_ZAHL=" + ".".join(zahlen + ["0"]),
              "/DQUELLE=" + os.path.abspath(quelle),
              "/DSYMBOL=" + os.path.abspath(symbol),
              "/DMERKER=" + os.path.abspath(merker),
              "/DAUSGABE=" + os.path.abspath(ordner),
              "/DDATEI=" + datei,
              ISS]
    print(" ".join(befehl))
    subprocess.run(befehl, check=True)
    ziel = os.path.join(ordner, datei + ".exe")
    if not os.path.isfile(ziel):
        sys.exit("::error::Setup wurde nicht erstellt: %s" % ziel)
    print("Installer: %s" % ziel)


if __name__ == "__main__":
    main()
