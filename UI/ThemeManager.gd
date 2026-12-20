extends Node

signal theme_changed(index: int)

var current_theme_index: int = 0
var color_bg_dark: Color = Color("#111213")
var color_bg_panel: Color = Color("#1b1c1e")
var color_surface: Color = Color("#242528")
var color_surface_hover: Color = Color("#35373b")
var color_surface_active: Color = Color("#4b4d51")
var color_accent: Color = Color("#5e81ac")
var color_border: Color = Color("#2e3034")
var color_text_primary: Color = Color("#e5e9f0")
var color_text_secondary: Color = Color("#888c94")
var font_size_base: int = 20

func GetColorForThemesByIndex(index : int) -> void:
	Loggie.debug("Theme gewechselt auf Index ", index)
	current_theme_index = index
	# --- ERWEITERTE FARBPALETTE ---
	# Hintergründe
	var _bg_dark: Color        # Tiefste Ebene (z. B. Spiel-Hintergrund, App-Hintergrund)
	var _bg_panel: Color       # Anhebung für Panels, Containers, Fenster

	# Interaktive Elemente (Buttons, Inputs, Slider)
	var _surface: Color        # Normaler Zustand von Buttons / Feldern
	var _surface_hover: Color  # Hover-Zustand (Maus bewegt sich darüber)
	var _surface_active: Color # Pressed / Fokus-Zustand (Aktiv geklickt)
	var button_content_margins: float = 10
	# Akzente & Highlights
	var _accent: Color         # Haupt-Akzentfarbe (z. B. ausgewählte Tabs, Slider-Grabber, Rahmen)
	var _border: Color         # Subtile Ränder zur Abgrenzung von Elementen

	# Typografie / Text-Hierarchie
	var _text_primary: Color   # Haupttext (Überschriften, wichtige Labels) - bester Kontrast
	var _text_secondary: Color # Sekundärer Text (Untertitel, Platzhalter, Beschreibungen)
	var font_size_neu: int = 20

	match index:
		0: # --- DUNKEL / SCHWARZ (Dark Mode) ---
			_bg_dark        = Color("#111213") # Tiefschwarz
			_bg_panel       = Color("#1b1c1e") # Leicht angehobenes Panel
			_surface        = Color("#242528") # Button normal
			_surface_hover  = Color("#35373b") # Button hover
			_surface_active = Color("#4b4d51") # Button pressed
			_accent         = Color("#5e81ac") # Kühles Blau als Akzent
			_border         = Color("#2e3034") # Subtiler Rand
			_text_primary   = Color("#e5e9f0") # Sehr helles Weiß-Grau für Haupttext
			_text_secondary = Color("#888c94") # Gedämpftes Grau für Sekundärtext

		1: # --- HELL / WEISS (Light Mode) ---
			_bg_dark        = Color("#f0f2f5") # Softes Hellgrau als Hintergrund
			_bg_panel       = Color("#ffffff") # Reines Weiß für Fenster/Panels
			_surface        = Color("#e4e7eb") # Hellgrau für Buttons
			_surface_hover  = Color("#d0d5dd") # Dunkleres Grau für Hover
			_surface_active = Color("#b8c0cc") # Noch dunkler für Pressed
			_accent         = Color("#1a73e8") # Material-Blau als Akzent
			_border         = Color("#d1d5db") # Abgrenzungsränder
			_text_primary   = Color("#111827") # Fast Schwarz für beste Lesbarkeit
			_text_secondary = Color("#6b7280") # Mittleres Grau für Nebeninformationen

		2: # --- BRAUN / ERDE (Warm Cozy Mode) ---
			_bg_dark        = Color("#1f1917") # Dunkles Schokoladenbraun
			_bg_panel       = Color("#2b221f") # Angenehmes Erdbraun
			_surface        = Color("#3d302c") # Terracotta-Basis
			_surface_hover  = Color("#52423c") # Helligkeitsgewinn bei Hover
			_surface_active = Color("#69554d") # Aktivierte Fläche
			_accent         = Color("#d97724") # Warmes Amber/Orange
			_border         = Color("#4a3b36") # Rahmen im Ton
			_text_primary   = Color("#f5ebd9") # Cremeweiß / Beige
			_text_secondary = Color("#a89a8b") # Gedämpftes Sandgrau

		3: # --- BLAU (Modern Tech Mode) ---
			_bg_dark        = Color("#0f172a") # Tiefes Nachtblau
			_bg_panel       = Color("#1e293b") # Angehobenes Blau-Grau
			_surface        = Color("#334155") # Interaktionsfläche
			_surface_hover  = Color("#475569") # Hover
			_surface_active = Color("#64748b") # Pressed
			_accent         = Color("#38bdf8") # Cyan / Neonblau
			_border         = Color("#1e293b") # Trennlinie
			_text_primary   = Color("#f8fafc") # Strahlend Hellblau-Weiß
			_text_secondary = Color("#94a3b8") # Gedämpftes Blau-Grau

	color_bg_dark        = _bg_dark
	color_bg_panel       = _bg_panel
	color_surface        = _surface
	color_surface_hover  = _surface_hover
	color_surface_active = _surface_active
	color_accent         = _accent
	color_border         = _border
	color_text_primary   = _text_primary
	color_text_secondary = _text_secondary
	font_size_base       = font_size_neu

	apply_colors_to_theme(color_bg_dark,
						color_bg_panel,
						color_surface,
						color_surface_hover,
						color_surface_active,
						color_accent,
						color_border,
						color_text_primary,
						color_text_secondary,
						button_content_margins,
						font_size_neu)
	theme_changed.emit(index)


func apply_colors_to_theme(color_bg_dark: Color,
						color_bg_panel: Color,
						color_surface: Color,
						color_surface_hover: Color,
						color_surface_active: Color,
						color_accent: Color,
						color_border: Color,
						color_text_primary: Color,
						color_text_secondary: Color,
						button_content_margins: float,
						font_size_n: int,
						my_theme:  Resource=load("res://UI/standard.tres")) -> void:
							
	RenderingServer.set_default_clear_color(color_bg_dark)
	# --- 1. BUTTONS (Button, OptionButton, MenuButton) ---
	var button_types: PackedStringArray = ["Button", "OptionButton", "MenuButton"]
	for b_type: String in button_types:
		my_theme.set_color("font_color", b_type, color_text_primary)
		my_theme.set_color("font_hover_color", b_type, color_text_primary)
		my_theme.set_color("font_pressed_color", b_type, color_text_primary)
		my_theme.set_color("font_focus_color", b_type, color_text_primary)
		my_theme.set_font_size("font_size", b_type, font_size_n)
		
		# Normal
		var btn_normal: StyleBoxFlat = StyleBoxFlat.new()
		btn_normal.bg_color = color_surface
		btn_normal.border_color = color_border
		btn_normal.border_width_bottom = 2
		btn_normal.set_corner_radius_all(4)
		btn_normal.set_content_margin(SIDE_LEFT, button_content_margins)
		btn_normal.set_content_margin(SIDE_RIGHT, button_content_margins)
		# Hover
		var btn_hover: StyleBoxFlat = StyleBoxFlat.new()
		btn_hover.bg_color = color_surface_hover
		btn_hover.border_color = color_accent
		btn_hover.border_width_bottom = 2
		btn_hover.set_corner_radius_all(4)

		# Pressed
		var btn_pressed: StyleBoxFlat = StyleBoxFlat.new()
		btn_pressed.bg_color = color_surface_active
		btn_pressed.set_corner_radius_all(4)

		my_theme.set_stylebox("normal", b_type, btn_normal)
		my_theme.set_stylebox("hover", b_type, btn_hover)
		my_theme.set_stylebox("pressed", b_type, btn_pressed)
		my_theme.set_stylebox("focus", b_type, btn_hover)

	# --- 2. PANELS & HINTERGRÜNDE ---
	var panel_bg: StyleBoxFlat = StyleBoxFlat.new()
	panel_bg.bg_color = color_bg_panel
	panel_bg.border_color = color_border
	panel_bg.set_border_width_all(1)
	panel_bg.set_corner_radius_all(6)

	my_theme.set_stylebox("panel", "PanelContainer", panel_bg)
	my_theme.set_stylebox("panel", "Panel", panel_bg)

	# --- 3. TAB CONTAINER ---
	my_theme.set_color("font_selected_color", "TabContainer", color_text_primary)
	my_theme.set_color("font_unselected_color", "TabContainer", color_text_secondary)
	
	var tab_sel: StyleBoxFlat = StyleBoxFlat.new()
	tab_sel.bg_color = color_bg_panel
	tab_sel.border_color = color_accent
	tab_sel.border_width_top = 3
	tab_sel.set_corner_radius_all(4)

	var tab_unsel: StyleBoxFlat = StyleBoxFlat.new()
	tab_unsel.bg_color = color_bg_dark
	tab_unsel.set_corner_radius_all(4)

	# Innenabstand, damit die Reiter nicht aneinanderkleben (wichtig bei längeren Übersetzungen)
	for reiter: StyleBoxFlat in [tab_sel, tab_unsel]:
		reiter.content_margin_left = 14.0
		reiter.content_margin_right = 14.0
		reiter.content_margin_top = 6.0
		reiter.content_margin_bottom = 6.0
	my_theme.set_stylebox("tab_selected", "TabContainer", tab_sel)
	my_theme.set_stylebox("tab_unselected", "TabContainer", tab_unsel)
	my_theme.set_stylebox("panel", "TabContainer", panel_bg)

	# --- 4. SLIDER (HSlider / VSlider) ---
	for s_type: String in ["HSlider", "VSlider"]:
		var slider_rail: StyleBoxFlat = StyleBoxFlat.new()
		slider_rail.bg_color = color_surface
		slider_rail.set_corner_radius_all(2)

		var slider_grabber: StyleBoxFlat = StyleBoxFlat.new()
		slider_grabber.bg_color = color_accent
		slider_grabber.set_corner_radius_all(6)

		my_theme.set_stylebox("slider", s_type, slider_rail)
		my_theme.set_stylebox("grabber_area", s_type, slider_grabber)
		my_theme.set_stylebox("grabber_area_highlight", s_type, slider_grabber)

	# --- 5. TEXT-EINGABEFELDER & LABELS ---
	var input_types: PackedStringArray = ["LineEdit", "TextEdit", "CodeEdit"]
	for i_type: String in input_types:
		my_theme.set_color("font_color", i_type, color_text_primary)
		my_theme.set_color("font_placeholder_color", i_type, color_text_secondary)
		
		var input_style: StyleBoxFlat = StyleBoxFlat.new()
		input_style.bg_color = color_bg_dark
		input_style.border_color = color_border
		input_style.set_border_width_all(1)
		input_style.set_corner_radius_all(4)
		
		var input_focus: StyleBoxFlat = input_style.duplicate()
		input_focus.border_color = color_accent
		
		my_theme.set_stylebox("normal", i_type, input_style)
		my_theme.set_stylebox("focus", i_type, input_focus)

	my_theme.set_color("font_color", "Label", color_text_primary)
	my_theme.set_color("default_color", "RichTextLabel", color_text_primary)

func _ready() -> void:
	# Auf Handy/Tablet die Oberfläche vergrößern und für Finger anpassen (am PC passiert nichts)
	TouchAnpassung.einrichten(get_tree())
	# Am PC: Fenster neu anordnen statt verkleinern, Mindestgröße, Größe/Position merken
	FensterAnpassung.einrichten(get_tree())
	# Gewählte Sprache (oder Systemsprache) und die Übersetzungen laden
	Sprache.einrichten()
	GetColorForThemesByIndex(0)
