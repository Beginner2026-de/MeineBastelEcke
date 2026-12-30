extends Node
## UpdateManager (Autoload) – schaut nach, ob es eine neuere Version des Programms gibt.
##
## Woher die Info kommt, steht in den Einstellungen (Einstellungen → Tab "Updates"):
##   GITHUB      – neuestes Release dieser App in einem GitHub-Repository (über die GitHub-API;
##                 jede App hat eigene Tags, z. B. v1.2.0 und gartenplaner-v1.2.0)
##   EIGENE_URL  – eine version.json auf einem beliebigen Server
##
## Format der version.json (der GitHub-Workflow legt genau diese Datei jedem Release bei,
## ein Umzug auf einen anderen Server braucht also nur die Dateien und eine neue Adresse):
##   {
##     "version": "1.2.3",
##     "seite": "https://…/seite-zum-release",
##     "downloads": { "windows": "https://….exe", "linux": "https://….zip" }
##   }
##
## Das Programm lädt selbst nichts herunter: der Download-Knopf öffnet die Datei im Browser.
## Welche Datei, hängt von der Installationsart ab (paket_art): portable .exe/ZIP, AppImage,
## Windows-Setup oder Arch-Paket – jeweils wieder dieselbe Art, dazu eine kurze Anleitung (anleitung()).
## Die eigene Version steht in den Projekteinstellungen (application/config/version, für eine App mit
## eigener Nummer application/config/version.<feature>, siehe packaging/versionen.cfg).

## Status oder Ergebnis haben sich geändert (Prüfung gestartet / fertig).
signal status_geaendert()

enum Quelle { GITHUB, EIGENE_URL }
enum Status { NICHT_GEPRUEFT, PRUEFT, AKTUELL, UPDATE_VERFUEGBAR, FEHLER }

const EINSTELLUNGEN_PFAD: String = "user://update_einstellungen.cfg"
const ABSCHNITT: String = "update"
const ZEITLIMIT_S: float = 10.0

## Standardwerte. In der Datei landet nur, was davon abweicht – ändert sich hier später
## z. B. das Repository, bekommen alle Nutzer ohne eigene Einstellung den neuen Wert.
## github_repo ist nur der Ersatz: eine App mit eigenem Release-Repo bekommt ihres beim Build
## (application/config/update_repo, siehe standard_werte()).
const STANDARD: Dictionary = {
	"automatisch_pruefen": true,
	"vorabversionen": false,
	"quelle": Quelle.GITHUB,
	"github_repo": "Beginner2026-de/MeineBastelEcke",
	"eigene_url": "",
	"datei_windows": "windows",
	"datei_linux": "linux",
	"datei_android": "android",
	"ignorierte_version": "",
}

var einstellungen: Dictionary = {}
var status: Status = Status.NICHT_GEPRUEFT
## Ergebnis der letzten Prüfung: { version, seite, download } – download passt zum System, kann leer sein.
var neueste: Dictionary = {}
var fehler_text: String = ""

var _http: HTTPRequest
## In dieser Sitzung "Später" gewählt
var _spaeter: bool = false
## Wie das Programm installiert ist: "appimage", "setup" (Windows-Installer), "pacman" (Arch-Paket)
## oder "" (portable .exe, entpacktes ZIP, Android, Editor). Siehe _ermittle_paket_art().
var paket_art: String = ""


## Namensmuster der passenden Release-Datei, z. B. "MeineBastelEcke-v*-linux-x86_64.*".
## Trägt der Build-Workflow beim Export ein (.github/scripts/alle_exporte.py); lokal fehlt es.
const UPDATE_DATEI_EINSTELLUNG: String = "application/config/update_datei"
## Anfang der Release-Tags dieses Programms: "v" (MeineBastelEcke) oder z. B. "gartenplaner-v".
## Jede App hat ihr eigenes Release, weil GitHub-Releases keine Ordner kennen; der Build-Workflow
## trägt den Wert beim Export ein. Lokal fehlt er (dann "v").
const UPDATE_TAG_EINSTELLUNG: String = "application/config/update_tag"
## Eigenes Release-Repository dieser App, z. B. "Beginner2026-de/Gartenplaner" (packaging/release_repos.cfg).
## Trägt der Build-Workflow beim Export ein; leer = github_repo aus STANDARD.
const UPDATE_REPO_EINSTELLUNG: String = "application/config/update_repo"
## Feature-Tag einer Export-Vorlage: dieser Build hat keinen eigenen Updater (z. B. für F-Droid oder
## Google Play – Play erlaubt keine Updates an Play vorbei). Keine Prüfung, kein Reiter "Updates".
const OHNE_UPDATER_FEATURE: String = "no_updater_manager"
## Wie viele Releases abgefragt werden (mehrere Apps teilen sich die Liste)
const RELEASES_PRO_ABFRAGE: int = 30


func _ready() -> void:
	_http = HTTPRequest.new()
	_http.timeout = ZEITLIMIT_S
	_http.request_completed.connect(_on_antwort)
	add_child(_http)
	paket_art = _ermittle_paket_art()
	lade_einstellungen()
	if bool(einstellungen["automatisch_pruefen"]):
		pruefe.call_deferred()


# --- Versionen ---

## Die Version dieses Programms, z. B. "1.2.3" (beim Entwickeln im Editor "0.0.0").
func installierte_version() -> String:
	var version: String = einstellung("application/config/version")
	return version if not version.is_empty() else "0.0.0"


## Projekteinstellung als Text, mit Feature-Overrides (z. B. config/version.gartenplaner im Gartenplaner).
## ProjectSettings.get_setting() beachtet diese Overrides nicht, nur get_setting_with_override().
static func einstellung(name: String) -> String:
	if not ProjectSettings.has_setting(name):
		return ""
	return String(ProjectSettings.get_setting_with_override(name)).strip_edges()


## true, wenn kandidat neuer ist als aktuell.  "1.10.0" > "1.9.2",  "1.2.0" > "1.2.0-beta"
static func ist_neuer(kandidat: String, aktuell: String) -> bool:
	var a: Array[int] = _zahlen(kandidat)
	var b: Array[int] = _zahlen(aktuell)
	for i: int in range(3):
		if a[i] != b[i]:
			return a[i] > b[i]
	return _hat_zusatz(aktuell) and not _hat_zusatz(kandidat)


static func _zahlen(version: String) -> Array[int]:
	var teile: PackedStringArray = _ohne_v(version).get_slice("-", 0).split(".")
	var zahlen: Array[int] = [0, 0, 0]
	for i: int in range(mini(3, teile.size())):
		zahlen[i] = teile[i].to_int()
	return zahlen


static func _hat_zusatz(version: String) -> bool:
	return _ohne_v(version).contains("-")


static func _ohne_v(version: String) -> String:
	return version.strip_edges().trim_prefix("v").trim_prefix("V")


# --- Einstellungen ---

## STANDARD mit dem Release-Repo dieser App (falls sie ein eigenes hat).
static func standard_werte() -> Dictionary:
	var werte: Dictionary = STANDARD.duplicate()
	var repo: String = einstellung(UPDATE_REPO_EINSTELLUNG)
	if ist_gueltiges_repo(repo):
		werte["github_repo"] = repo
	return werte


func lade_einstellungen() -> void:
	var standard: Dictionary = standard_werte()
	einstellungen = standard.duplicate()
	var datei: ConfigFile = ConfigFile.new()
	if datei.load(EINSTELLUNGEN_PFAD) != OK:
		return
	for key: String in standard:
		einstellungen[key] = datei.get_value(ABSCHNITT, key, standard[key])
	# Umzug in ein eigenes Repo: ein früher gespeichertes altes Standard-Repo nicht festhalten
	if String(einstellungen["github_repo"]) == String(STANDARD["github_repo"]):
		einstellungen["github_repo"] = standard["github_repo"]


func speichere_einstellungen() -> Error:
	var standard: Dictionary = standard_werte()
	var datei: ConfigFile = ConfigFile.new()
	for key: String in standard:
		if einstellungen[key] != standard[key]:
			datei.set_value(ABSCHNITT, key, einstellungen[key])
	var fehler: Error = datei.save(EINSTELLUNGEN_PFAD)
	if fehler == OK:
		Loggie.info("Update-Einstellungen gespeichert")
	else:
		Loggie.error("Update-Einstellungen nicht gespeichert: ", error_string(fehler))
	return fehler


func setze_standard() -> Error:
	einstellungen = standard_werte()
	return speichere_einstellungen()


## "besitzer/name" – so, wie es in github.com/besitzer/name steht.
static func ist_gueltiges_repo(repo: String) -> bool:
	var muster: RegEx = RegEx.create_from_string("^[A-Za-z0-9_.-]+/[A-Za-z0-9_.-]+$")
	return muster.search(repo) != null


## Nur verschlüsselte Adressen werden abgefragt oder im Browser geöffnet.
static func ist_sichere_url(url: String) -> bool:
	return url.begins_with("https://") and url.length() > 8


# --- Prüfen ---

## Der Updater ist in diesem Build abgeschaltet (Feature-Tag "no_updater_manager").
static func ohne_updater() -> bool:
	return OS.has_feature(OHNE_UPDATER_FEATURE)


func pruefe() -> void:
	if status == Status.PRUEFT or ohne_updater():
		return
	var url: String = _abfrage_url()
	if url.is_empty():
		_fertig(Status.FEHLER, "Keine gültige Update-Quelle eingestellt")
		return
	status = Status.PRUEFT
	fehler_text = ""
	status_geaendert.emit()
	var kopfzeilen: PackedStringArray = ["User-Agent: MeineBastelEcke-Updater", "Accept: application/json"]
	var fehler: Error = _http.request(url, kopfzeilen)
	if fehler != OK:
		_fertig(Status.FEHLER, "Anfrage konnte nicht gestartet werden (%s)" % error_string(fehler))


func _abfrage_url() -> String:
	if int(einstellungen["quelle"]) == Quelle.EIGENE_URL:
		var url: String = String(einstellungen["eigene_url"]).strip_edges()
		return url if ist_sichere_url(url) else ""
	var repo: String = String(einstellungen["github_repo"]).strip_edges()
	if not ist_gueltiges_repo(repo):
		return ""
	# Immer die Liste (neueste zuerst): "latest" kennt weder Vorabversionen noch die Releases
	# der anderen Apps im selben Repository
	return "https://api.github.com/repos/%s/releases?per_page=%d" % [repo, RELEASES_PRO_ABFRAGE]


func tag_anfang() -> String:
	var anfang: String = einstellung(UPDATE_TAG_EINSTELLUNG)
	return anfang if not anfang.is_empty() else "v"


## Das neueste Release dieser App aus der Liste: eigener Tag-Anfang, kein Entwurf,
## Vorabversionen nur, wenn eingestellt. Ältere gemeinsame Releases (Tag "v…") gelten als Ersatz.
func _waehle_release(liste: Array) -> Dictionary:
	for anfang: String in ([tag_anfang(), "v"] if tag_anfang() != "v" else ["v"]):
		for eintrag: Variant in liste:
			if not eintrag is Dictionary:
				continue
			var r: Dictionary = eintrag as Dictionary
			if bool(r.get("draft", false)) or (bool(r.get("prerelease", false)) and not bool(einstellungen["vorabversionen"])):
				continue
			if _tag_version(String(r.get("tag_name", "")), anfang).is_empty():
				continue
			r["_tag_anfang"] = anfang
			return r
	return {}


## "gartenplaner-v1.2.0" mit Anfang "gartenplaner-v" -> "1.2.0"; passt der Anfang nicht -> "".
## "v…" passt nur, wenn direkt eine Zahl folgt (sonst wäre jeder Tag ein "v"-Tag).
static func _tag_version(tag: String, anfang: String) -> String:
	if not tag.to_lower().begins_with(anfang.to_lower()):
		return ""
	var rest: String = tag.substr(anfang.length())
	return rest if not rest.is_empty() and rest[0].is_valid_int() else ""


func _on_antwort(ergebnis: int, code: int, _kopfzeilen: PackedStringArray, inhalt: PackedByteArray) -> void:
	if ergebnis != HTTPRequest.RESULT_SUCCESS:
		_fertig(Status.FEHLER, _verbindungs_fehler(ergebnis))
		return
	if code == 404:
		_fertig(Status.FEHLER, "Nichts gefunden (404) – stimmt die Quelle und gibt es schon ein Release?")
		return
	if code == 403 or code == 429:
		_fertig(Status.FEHLER, "Zu viele Anfragen (%d) – bitte später nochmal versuchen" % code)
		return
	if code != 200:
		_fertig(Status.FEHLER, "Server antwortet mit Code %d" % code)
		return

	var daten: Variant = JSON.parse_string(inhalt.get_string_from_utf8())
	var info: Dictionary
	if int(einstellungen["quelle"]) == Quelle.EIGENE_URL:
		info = _lies_version_json(daten)
	else:
		info = _lies_github(daten)
	if info.is_empty():
		_fertig(Status.FEHLER, "Antwort des Servers nicht verstanden")
		return

	neueste = info
	if ist_neuer(String(info["version"]), installierte_version()):
		Loggie.info("Update verfügbar: ", info["version"], " (installiert: ", installierte_version(), ")")
		_fertig(Status.UPDATE_VERFUEGBAR)
	else:
		_fertig(Status.AKTUELL)


func _lies_github(daten: Variant) -> Dictionary:
	var release: Dictionary = {}
	if daten is Array:
		release = _waehle_release(daten as Array)
	elif daten is Dictionary:
		release = daten as Dictionary
		release["_tag_anfang"] = "v"
	if not release.has("tag_name"):
		return {}

	# Unter allen passenden Dateien die beste: gleicher Programmname und gleicher Prozessor zuerst
	var download: String = ""
	var beste_punkte: int = -1
	for asset: Variant in release.get("assets", []):
		if not asset is Dictionary:
			continue
		var datei_name: String = String((asset as Dictionary).get("name", ""))
		if not _passt_zu_mir(datei_name):
			continue
		var punkte: int = _naehe(datei_name)
		if punkte > beste_punkte:
			beste_punkte = punkte
			download = String((asset as Dictionary).get("browser_download_url", ""))
	var version: String = _tag_version(String(release["tag_name"]), String(release.get("_tag_anfang", "v")))
	return {
		"version": version if not version.is_empty() else _ohne_v(String(release["tag_name"])),
		"seite": String(release.get("html_url", "")),
		"download": download,
	}


func _lies_version_json(daten: Variant) -> Dictionary:
	if not daten is Dictionary or not (daten as Dictionary).has("version"):
		return {}
	var d: Dictionary = daten as Dictionary
	var download: String = ""
	var downloads: Variant = d.get("downloads", {})
	if downloads is Dictionary:
		var liste: Dictionary = downloads as Dictionary
		# Genaue Art (z. B. "gartenplaner-linux-arm64"), sonst Kurzform ("linux"). Bei Setup/Paket
		# keine Kurzform: die wäre die portable Datei – dann lieber die Release-Seite öffnen.
		var ersatz: String = String(liste.get(_system_schluessel(), "")) if paket_art.is_empty() else ""
		download = String(liste.get(_download_schluessel(), ersatz))
	return {
		"version": _ohne_v(String(d["version"])),
		"seite": String(d.get("seite", "")),
		"download": download,
	}


## "windows", "linux", "android" oder "macos"
func _system_schluessel() -> String:
	return OS.get_name().to_lower()


## Ist diese Release-Datei die richtige für dieses Programm?
## Reihenfolge: eigener Filter aus den Einstellungen > Muster vom Build > Standard-Filter.
func _passt_zu_mir(datei_name: String) -> bool:
	var filter: String = _datei_filter()
	var muster: String = einstellung(UPDATE_DATEI_EINSTELLUNG)
	if filter == _standard_filter() and not muster.is_empty():
		# Wieder dieselbe Art anbieten: AppImage, Setup oder Arch-Paket statt der portablen Datei
		return datei_name.matchn(paket_muster(muster, paket_art))
	return not filter.is_empty() and datei_name.to_lower().contains(filter.to_lower())


## Installer (packaging/windows/installer.iss) und Arch-Paket (packaging/linux/PKGBUILD.in) legen
## paket_art.txt neben das Programm; ein AppImage erkennt man an der Umgebungsvariable APPIMAGE.
func _ermittle_paket_art() -> String:
	if OS.has_environment("APPIMAGE"):
		return "appimage"
	if OS.has_feature("editor") or OS.has_feature("android"):
		return ""
	var merker: String = OS.get_executable_path().get_base_dir().path_join("paket_art.txt")
	if not FileAccess.file_exists(merker):
		return ""
	var art: String = FileAccess.get_file_as_string(merker).strip_edges().to_lower()
	return art if art in ["setup", "pacman"] else ""


## Muster vom Build (portable Datei) -> Muster der Datei für diese Installationsart:
##   "App-v*-windows-x86_64.*"  setup  -> "App-v*-windows-x86_64-setup.exe"
##   "App-v*-linux-x86_64.*"    pacman -> "App-v*-arch-pkgbuild.tar.gz"
##   "App-v*-linux-arm64.*"   appimage -> "App-v*-aarch64.AppImage"
static func paket_muster(muster: String, art: String) -> String:
	match art:
		"appimage":
			return _appimage_muster(muster)
		"setup":
			if muster.contains("-windows-"):
				return muster.trim_suffix(".*") + "-setup.exe"
		"pacman":
			var teile: PackedStringArray = muster.rsplit("-linux-", true, 1)
			if teile.size() == 2:
				return teile[0] + "-arch-pkgbuild.tar.gz"
	return muster


## "MeineBastelEcke-v*-linux-arm64.*" -> "MeineBastelEcke-v*-aarch64.AppImage" (Namen aus linux_pakete.py)
static func _appimage_muster(muster: String) -> String:
	var teile: PackedStringArray = muster.trim_suffix(".*").rsplit("-linux-", true, 1)
	if teile.size() != 2:
		return muster
	var arch: String = "aarch64" if teile[1] == "arm64" else teile[1]
	return "%s-%s.AppImage" % [teile[0], arch]


## Für Builds ohne Muster (z. B. aus dem Editor): Wie gut passt der Dateiname zu diesem Programm?
func _naehe(datei_name: String) -> int:
	var klein: String = datei_name.to_lower()
	var programm: String = einstellung("application/config/name").to_lower()
	var punkte: int = 0
	if not programm.is_empty() and klein.begins_with(programm + "-"):
		punkte += 2
	if klein.contains("-" + Engine.get_architecture_name().to_lower()):
		punkte += 1
	return punkte


## Schlüssel in version.json = Dateiname ohne Version und Endung, z. B. "MeineBastelEcke-linux-x86_64",
## "gartenplaner-windows-x86_64-setup" oder "gartenplaner-arch-pkgbuild" (siehe alle_exporte.py).
func _download_schluessel() -> String:
	var muster: String = paket_muster(einstellung(UPDATE_DATEI_EINSTELLUNG), paket_art)
	var schluessel: String = muster.replace("-v*-", "-")
	for endung: String in [".*", ".tar.gz", ".exe", ".AppImage"]:
		schluessel = schluessel.trim_suffix(endung)
	return schluessel


func _standard_filter() -> String:
	var schluessel: String = "datei_" + _system_schluessel()
	return String(STANDARD.get(schluessel, ""))


func _datei_filter() -> String:
	var schluessel: String = "datei_" + _system_schluessel()
	return String(einstellungen.get(schluessel, "")).strip_edges()


## Verständlicher Text zu einem HTTPRequest-Fehler, mit der Nummer zum Nachschlagen.
static func _verbindungs_fehler(ergebnis: int) -> String:
	var grund: String = "Keine Verbindung zum Server"
	match ergebnis:
		HTTPRequest.RESULT_CANT_RESOLVE:
			# Auf Android auch, wenn der App die Internet-Berechtigung fehlt (Export-Vorlage: permissions/internet)
			grund = "Server nicht gefunden – ist das Internet an?"
		HTTPRequest.RESULT_CANT_CONNECT, HTTPRequest.RESULT_CONNECTION_ERROR:
			grund = "Keine Verbindung zum Server – ist das Internet an?"
		HTTPRequest.RESULT_TLS_HANDSHAKE_ERROR:
			grund = "Sichere Verbindung fehlgeschlagen – stimmen Datum und Uhrzeit?"
		HTTPRequest.RESULT_TIMEOUT:
			grund = "Der Server antwortet nicht – bitte später nochmal versuchen"
	return "%s (Fehler %d)" % [grund, ergebnis]


func _fertig(neuer_status: Status, text: String = "") -> void:
	status = neuer_status
	fehler_text = text
	if not text.is_empty():
		Loggie.warn("Update-Prüfung: ", text)
	status_geaendert.emit()


# --- Für die Oberfläche ---

func status_text() -> String:
	match status:
		Status.PRUEFT:
			return tr("Suche nach Updates …")
		Status.AKTUELL:
			return tr("Du hast die neueste Version.")
		Status.UPDATE_VERFUEGBAR:
			return tr("Neue Version {version} ist verfügbar.").format({"version": String(neueste.get("version", "?"))})
		Status.FEHLER:
			return tr("Prüfung fehlgeschlagen: {fehler}").format({"fehler": fehler_text})
	return tr("Noch nicht geprüft.")


## Soll der Update-Hinweis (UpdateHinweis) erscheinen? Nicht, wenn der Nutzer diese Version
## übersprungen oder in dieser Sitzung schon "Später" gewählt hat.
func soll_hinweis_zeigen() -> bool:
	return status == Status.UPDATE_VERFUEGBAR and not _spaeter \
		and String(neueste.get("version", "")) != String(einstellungen["ignorierte_version"])


func ueberspringe_version(version: String) -> void:
	einstellungen["ignorierte_version"] = version
	speichere_einstellungen()
	status_geaendert.emit()


## "Später": bis zum nächsten Programmstart nicht mehr erinnern.
func spaeter_erinnern() -> void:
	_spaeter = true
	status_geaendert.emit()


## Kurzer Hinweis, wie das Update bei dieser Installationsart eingespielt wird ("" = keiner).
## Gibt den deutschen Schlüssel zurück; übersetzt wird in der Anzeige (UpdateHinweis, atr).
func anleitung() -> String:
	match paket_art:
		"setup":
			return "Setup herunterladen und starten – es ersetzt die installierte Version."
		"pacman":
			return "Arch-Paket herunterladen, entpacken und im Ordner „makepkg -si“ ausführen."
		"appimage":
			return "Die neue AppImage-Datei herunterladen und die alte damit ersetzen."
	if OS.has_feature("android") or OS.has_feature("editor"):
		return ""
	return "Die neue Datei herunterladen und die alte damit ersetzen."


## Öffnet die passende Datei im Browser – oder die Release-Seite, wenn keine Datei passt.
func oeffne_download() -> void:
	var url: String = String(neueste.get("download", ""))
	if not ist_sichere_url(url):
		url = String(neueste.get("seite", ""))
	if not ist_sichere_url(url):
		Loggie.warn("Kein Download-Link für Version ", neueste.get("version", "?"))
		return
	OS.shell_open(url)
