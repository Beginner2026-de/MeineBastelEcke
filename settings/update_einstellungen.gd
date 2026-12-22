extends MarginContainer
## Tab "Updates" in den Einstellungen: Status, automatische Prüfung und Update-Quelle.
## Die Oberfläche wird hier im Code gebaut, die Werte liegen im UpdateManager.

const QUELLEN_TEXT: Array[String] = ["GitHub Releases", "Eigene Adresse (version.json)"]
const BESCHRIFTUNG_BREITE: float = 280.0

var _status_lbl: Label
var _pruefen_btn: Button
var _download_btn: Button
var _auto_check: CheckButton
var _beta_check: CheckButton
var _quelle_opt: OptionButton
var _github_box: VBoxContainer
var _repo_edit: LineEdit
var _win_edit: LineEdit
var _linux_edit: LineEdit
var _android_edit: LineEdit
var _url_box: VBoxContainer
var _url_edit: LineEdit
var _meldung_lbl: Label
var _version_lbl: Label
var _url_hinweis: Label


func _ready() -> void:
	if UpdateManager.ohne_updater():
		# Build ohne Updater (Feature no_updater_manager): Reiter "Updates" ganz ausblenden
		var reiter: TabContainer = get_parent() as TabContainer
		if reiter != null:
			reiter.set_tab_hidden(get_index(), true)
		visible = false
		return
	for seite: String in ["left", "top", "right", "bottom"]:
		add_theme_constant_override("margin_" + seite, 16)
	_baue()
	_zeige_werte()
	_zeige_status()
	_zeige_zusammengesetzte_texte()
	UpdateManager.status_geaendert.connect(_zeige_status)


## Texte, die aus mehreren Teilen bestehen, übersetzt Godot nicht selbst – bei Sprachwechsel neu setzen.
func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and _version_lbl != null:
		_zeige_status()
		_zeige_zusammengesetzte_texte()


func _zeige_zusammengesetzte_texte() -> void:
	_version_lbl.text = tr("Installierte Version: {version}").format({"version": UpdateManager.installierte_version()})
	_url_hinweis.text = tr("Muss mit https:// beginnen. Inhalt der Datei:") + "\n" \
		+ "{ \"version\": \"1.2.3\", \"seite\": \"https://…\",\n" \
		+ "  \"downloads\": { \"windows\": \"https://….exe\", \"linux\": \"https://….zip\" } }\n" \
		+ tr("Jedes GitHub-Release enthält diese Datei schon – sie kann einfach mit umziehen.")


# =====================================================================
#  AUFBAU
# =====================================================================

func _baue() -> void:
	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)
	var spalte: VBoxContainer = VBoxContainer.new()
	spalte.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spalte.add_theme_constant_override("separation", 10)
	scroll.add_child(spalte)

	# --- Status ---
	_ueberschrift(spalte, "Status")
	_version_lbl = _label(spalte, "")
	_status_lbl = _label(spalte, "")
	var knoepfe: HBoxContainer = _zeile(spalte)
	_pruefen_btn = _knopf(knoepfe, "Jetzt prüfen", UpdateManager.pruefe)
	_download_btn = _knopf(knoepfe, "Neue Version herunterladen", UpdateManager.oeffne_download)

	# --- Automatik ---
	_ueberschrift(spalte, "Automatik")
	_auto_check = CheckButton.new()
	_auto_check.text = "Beim Programmstart nach Updates suchen"
	spalte.add_child(_auto_check)
	_beta_check = CheckButton.new()
	_beta_check.text = "Auch Vorabversionen anzeigen (z. B. 1.3.0-beta)"
	spalte.add_child(_beta_check)
	_hinweis(spalte, "Vorabversionen gibt es nur bei GitHub als Quelle.")

	# --- Quelle ---
	_ueberschrift(spalte, "Update-Quelle")
	var quelle_zeile: HBoxContainer = _zeile(spalte)
	_beschriftung(quelle_zeile, "Quelle")
	_quelle_opt = OptionButton.new()
	for text: String in QUELLEN_TEXT:
		_quelle_opt.add_item(text)
	_quelle_opt.item_selected.connect(_on_quelle_gewaehlt)
	quelle_zeile.add_child(_quelle_opt)

	_github_box = VBoxContainer.new()
	spalte.add_child(_github_box)
	_repo_edit = _feld(_github_box, "Repository", "besitzer/name")
	_hinweis(_github_box, "Steht in der Adresse des Repositorys: github.com/besitzer/name")
	_win_edit = _feld(_github_box, "Download-Datei enthält (Windows)", "windows")
	_linux_edit = _feld(_github_box, "Download-Datei enthält (Linux)", "linux")
	_android_edit = _feld(_github_box, "Download-Datei enthält (Android)", "android")
	_hinweis(_github_box, "Daran wird im Release die passende Datei erkannt. Passt keine, öffnet sich die Release-Seite.")

	_url_box = VBoxContainer.new()
	spalte.add_child(_url_box)
	_url_edit = _feld(_url_box, "Adresse der version.json", "https://example.com/version.json")
	_url_hinweis = _label(_url_box, "")
	_url_hinweis.add_theme_font_size_override("font_size", 15)
	_url_hinweis.modulate.a = 0.65

	# --- Speichern ---
	spalte.add_child(HSeparator.new())
	var unten: HBoxContainer = _zeile(spalte)
	_knopf(unten, "Speichern", _speichern)
	_knopf(unten, "Standard wiederherstellen", _standard)
	_meldung_lbl = _label(spalte, "")


func _ueberschrift(eltern: Control, text: String) -> void:
	var lbl: Label = _label(eltern, text)
	lbl.add_theme_font_size_override("font_size", 24)
	if eltern.get_child_count() > 1:
		lbl.custom_minimum_size.y = 44.0
		lbl.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM


func _label(eltern: Control, text: String) -> Label:
	var lbl: Label = Label.new()
	lbl.text = text
	lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	eltern.add_child(lbl)
	return lbl


## Kleinerer, blasser Erklärtext (Transparenz statt eigener Farbe – passt so zu jedem Theme).
func _hinweis(eltern: Control, text: String) -> void:
	var lbl: Label = _label(eltern, text)
	lbl.add_theme_font_size_override("font_size", 15)
	lbl.modulate.a = 0.65


func _zeile(eltern: Control) -> HBoxContainer:
	var zeile: HBoxContainer = HBoxContainer.new()
	zeile.add_theme_constant_override("separation", 10)
	eltern.add_child(zeile)
	return zeile


func _beschriftung(eltern: Control, text: String) -> void:
	var lbl: Label = Label.new()
	lbl.text = text
	lbl.custom_minimum_size.x = BESCHRIFTUNG_BREITE
	eltern.add_child(lbl)


func _feld(eltern: Control, beschriftung: String, platzhalter: String) -> LineEdit:
	var zeile: HBoxContainer = _zeile(eltern)
	_beschriftung(zeile, beschriftung)
	var edit: LineEdit = LineEdit.new()
	edit.placeholder_text = platzhalter
	edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	zeile.add_child(edit)
	return edit


func _knopf(eltern: Control, text: String, aktion: Callable) -> Button:
	var btn: Button = Button.new()
	btn.text = text
	btn.pressed.connect(aktion)
	eltern.add_child(btn)
	return btn


# =====================================================================
#  WERTE
# =====================================================================

func _zeige_werte() -> void:
	var e: Dictionary = UpdateManager.einstellungen
	_auto_check.button_pressed = bool(e["automatisch_pruefen"])
	_beta_check.button_pressed = bool(e["vorabversionen"])
	_quelle_opt.selected = int(e["quelle"])
	_repo_edit.text = String(e["github_repo"])
	_win_edit.text = String(e["datei_windows"])
	_linux_edit.text = String(e["datei_linux"])
	_android_edit.text = String(e["datei_android"])
	_url_edit.text = String(e["eigene_url"])
	_on_quelle_gewaehlt(_quelle_opt.selected)


func _zeige_status() -> void:
	_status_lbl.text = UpdateManager.status_text()
	_pruefen_btn.disabled = UpdateManager.status == UpdateManager.Status.PRUEFT
	_download_btn.visible = UpdateManager.status == UpdateManager.Status.UPDATE_VERFUEGBAR


func _on_quelle_gewaehlt(index: int) -> void:
	var ist_github: bool = index == UpdateManager.Quelle.GITHUB
	_github_box.visible = ist_github
	_url_box.visible = not ist_github
	_beta_check.disabled = not ist_github


func _speichern() -> void:
	var quelle: int = _quelle_opt.selected
	var repo: String = _repo_edit.text.strip_edges()
	var url: String = _url_edit.text.strip_edges()
	if quelle == UpdateManager.Quelle.GITHUB and not UpdateManager.ist_gueltiges_repo(repo):
		_melde("Das Repository muss die Form besitzer/name haben.")
		return
	if quelle == UpdateManager.Quelle.EIGENE_URL and not UpdateManager.ist_sichere_url(url):
		_melde("Die Adresse muss mit https:// beginnen.")
		return

	var e: Dictionary = UpdateManager.einstellungen
	e["automatisch_pruefen"] = _auto_check.button_pressed
	e["vorabversionen"] = _beta_check.button_pressed
	e["quelle"] = quelle
	e["github_repo"] = repo
	e["datei_windows"] = _win_edit.text.strip_edges()
	e["datei_linux"] = _linux_edit.text.strip_edges()
	e["datei_android"] = _android_edit.text.strip_edges()
	e["eigene_url"] = url
	_melde_ergebnis(UpdateManager.speichere_einstellungen(), "Gespeichert.")
	# Mit der (vielleicht neuen) Quelle gleich einmal prüfen
	UpdateManager.pruefe()


func _standard() -> void:
	_melde_ergebnis(UpdateManager.setze_standard(), "Standard wiederhergestellt.")
	_zeige_werte()


func _melde_ergebnis(fehler: Error, erfolg_text: String) -> void:
	_melde(erfolg_text if fehler == OK else tr("Speichern fehlgeschlagen ({fehler})").format({"fehler": error_string(fehler)}))


func _melde(text: String) -> void:
	_meldung_lbl.text = text
