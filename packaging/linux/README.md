# Linux-Pakete

Der Workflow „Release bauen“ macht aus jedem Linux-Export (eine Datei, das Spiel steckt per
`embed_pck` mit drin) zusätzlich:

| Datei im Release | Für wen | Installieren |
|---|---|---|
| `<App>-v<Version>-x86_64.AppImage` / `-aarch64.AppImage` | alle Distributionen | `chmod +x` und starten; mit z. B. *Gear Lever* oder *AppImageLauncher* ins Startmenü |
| `<App>-v<Version>-arch-pkgbuild.tar.gz` | Arch Linux, Manjaro, EndeavourOS, Omarchy | entpacken, `cd` hinein, `makepkg -si` – deinstallieren mit `sudo pacman -R <app>-bin` |
| `<App>-v<Version>-linux-<arch>.zip` | wie bisher | entpacken, `chmod +x`, starten |

Hier im Ordner, je App (Name = App-Ordner aus dem Export in Kleinbuchstaben, z. B. `gartenplaner`):

- `<app>.desktop` – Startmenü-Eintrag (Name, Beschreibung, Kategorien). Frei bearbeitbar.
- `<app>.png` – Symbol, 256 × 256. Fehlt es, wird `meinebastelecke.png` genommen.
- `PKGBUILD.in` – Vorlage für das Arch-Paket; `@…@` füllt `.github/scripts/linux_pakete.py`.

Das Arch-Paket legt das Programm nach `/opt/<app>/`, den Befehl nach `/usr/bin/<app>`, den
Starter nach `/usr/share/applications/` und das Symbol nach `/usr/share/icons/hicolor/256x256/apps/`.
`options=('!strip')` ist wichtig: Strippen würde das eingebettete Spiel in der Datei zerstören.
Ein AUR-Paket wäre der nächste Schritt (dafür braucht es ein AUR-Konto und einen SSH-Schlüssel).
