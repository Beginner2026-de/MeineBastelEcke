; Windows-Installer für eine App aus MeineBastelEcke (Inno Setup 6).
; Wird vom Release-Workflow für jede App mit Windows-Export gebaut (.github/scripts/windows_installer.py),
; dabei kommen alle Angaben über /D...=... herein:
;   APP_NAME     Anzeigename, z. B. "Gartenplaner"
;   APP_ID       fester Kenner der App, z. B. "gartenplaner" (nie ändern, sonst gibt es zwei Installationen)
;   APP_VERSION  z. B. "1.2.0"
;   QUELLE       Pfad zur exportierten .exe
;   SYMBOL       Pfad zur .ico-Datei
;   AUSGABE      Ordner für die fertige Setup-Datei
;   DATEI        Dateiname der Setup-Datei ohne .exe
;   APP_VERSION_ZAHL  nur Zahlen für Windows, z. B. "1.2.0.0"
;   MERKER       Textdatei "setup" -> wird paket_art.txt (Updater bietet dann wieder das Setup an)
;
; Installiert ohne Admin-Rechte nach %LOCALAPPDATA%\Programs\<APP_NAME>, mit Startmenü-Eintrag,
; auf Wunsch Desktop-Verknüpfung, und Eintrag unter "Apps deinstallieren".
; Ein neueres Setup über eine alte Installation laufen lassen = Update (gleicher Ordner, gleiche
; Verknüpfungen). Speicherstände liegen in %APPDATA%\Godot\app_userdata und bleiben erhalten.

#ifndef APP_NAME
  #error APP_NAME fehlt
#endif

[Setup]
AppId={#APP_ID}.MeineBastelEcke
AppName={#APP_NAME}
AppVersion={#APP_VERSION}
AppVerName={#APP_NAME} {#APP_VERSION}
AppPublisher=MeineBastelEcke
VersionInfoVersion={#APP_VERSION_ZAHL}
DefaultDirName={autopf}\{#APP_NAME}
DefaultGroupName={#APP_NAME}
DisableProgramGroupPage=yes
DisableDirPage=auto
; Nur für den aktuellen Benutzer, ohne Admin-Abfrage ({autopf} = %LOCALAPPDATA%\Programs)
PrivilegesRequired=lowest
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
SetupIconFile={#SYMBOL}
UninstallDisplayIcon={app}\{#APP_NAME}.exe
UninstallDisplayName={#APP_NAME}
OutputDir={#AUSGABE}
OutputBaseFilename={#DATEI}
Compression=lzma2
SolidCompression=yes
WizardStyle=modern
; Läuft das Programm noch, wird es zum Update geschlossen
CloseApplications=yes

[Languages]
Name: "de"; MessagesFile: "compiler:Languages\German.isl"
Name: "en"; MessagesFile: "compiler:Default.isl"

[Tasks]
Name: "desktop"; Description: "{cm:CreateDesktopIcon}"; GroupDescription: "{cm:AdditionalIcons}"; Flags: unchecked

[Files]
; Fester Name ohne Version, damit Verknüpfungen nach einem Update weiter stimmen
Source: "{#QUELLE}"; DestDir: "{app}"; DestName: "{#APP_NAME}.exe"; Flags: ignoreversion
; Merker für den Updater im Programm: "per Setup installiert" -> bietet beim Update wieder das Setup an
Source: "{#MERKER}"; DestDir: "{app}"; DestName: "paket_art.txt"; Flags: ignoreversion

[Icons]
Name: "{autoprograms}\{#APP_NAME}"; Filename: "{app}\{#APP_NAME}.exe"
Name: "{autodesktop}\{#APP_NAME}"; Filename: "{app}\{#APP_NAME}.exe"; Tasks: desktop

[Run]
Filename: "{app}\{#APP_NAME}.exe"; Description: "{cm:LaunchProgram,{#APP_NAME}}"; Flags: nowait postinstall skipifsilent
