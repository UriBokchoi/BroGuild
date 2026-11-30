extends SceneTree
## Genera los temas de la interfaz, uno por estilo (se elige en Opciones → Interfaz: ver
## [code]data/settings/ui_styles.tres[/code]), y ui/debug/debug_theme.tres (panel de depuración).
## Cada estilo es una paleta de [constant STYLES] con los mismos nombres: el mismo tema con otros
## colores, otras esquinas y otro peso de letra. El dinero (oro y bro-monedas) es del mismo color en
## todos. Los temas se cambian aquí y se regeneran, no a mano:
## [code]"$G" --headless --path . -s res://tools/gen_themes.gd[/code]

## Las paletas, por archivo de tema. «radius» multiplica lo redondeado de las esquinas y «embolden»
## es el peso de la letra.
const STYLES := {
	# Clásico: pizarra oscura con acentos dorados (medieval + apuestas).
	"res://ui/theme/main_theme.tres": {
		"ink": Color("ece6d9"), "muted": Color("a59f92"),
		"accent": Color("e8b04a"), "accent_dark": Color("9c7426"),
		"slate": Color("1b1f29"), "slate_light": Color("2b313e"), "slate_hover": Color("394152"),
		"panel": Color(0.09, 0.1, 0.13, 0.94),
		"modified": Color("7cc7ff"), "boon": Color("8fd16a"), "curse": Color("ee6a6a"),
		"health": Color("c94a4a"), "health_trail": Color("f2c6b8"), "experience": Color("4fb6ff"),
		"difficulty": Color("e0806e"), "boss": Color("e0602f"), "mini_boss": Color("8db84a"),
		"boss_key": Color("3fd6b8"),
		"toggle_on": "res://assets/textures/icons/ui/toggle_on.svg",
		"toggle_off": "res://assets/textures/icons/ui/toggle_off.svg",
		"radius": 1.0, "embolden": 0.6,
	},
	# Moderno: casi negro y plano, acento turquesa y esquinas casi rectas.
	"res://ui/theme/modern_theme.tres": {
		"ink": Color("eef3f7"), "muted": Color("8e9aa6"),
		"accent": Color("38d1c4"), "accent_dark": Color("1f7f78"),
		"slate": Color("0f1419"), "slate_light": Color("1a222b"), "slate_hover": Color("243040"),
		"panel": Color(0.05, 0.07, 0.09, 0.96),
		"modified": Color("9be7ff"), "boon": Color("7ee08a"), "curse": Color("ff6b7a"),
		"health": Color("e0475a"), "health_trail": Color("ffc2c8"), "experience": Color("5ab8ff"),
		"difficulty": Color("ff8a6a"), "boss": Color("ff5a3c"), "mini_boss": Color("9bd35a"),
		"boss_key": Color("ffd23f"),
		"toggle_on": "res://assets/textures/icons/ui/toggle_on_modern.svg",
		"toggle_off": "res://assets/textures/icons/ui/toggle_off_modern.svg",
		"radius": 0.3, "embolden": 0.35,
	},
}
## El dinero, igual en todos los estilos: el oro es dorado y las bro-monedas, plateadas.
const COIN := Color("e8b04a")
const COIN_DARK := Color("9c7426")

# La paleta del estilo que se está generando ([method _use]).
var _ink: Color
var _muted: Color
var _accent: Color
var _accent_dark: Color
var _silver := Color("c9d0db")
var _silver_dark := Color("6b7482")
var _slate: Color
var _slate_light: Color
var _slate_hover: Color
var _panel: Color
var _modified: Color
var _boon: Color
var _curse: Color
var _health: Color
## El rastro de la vida perdida: un rosa claro que se vacía detrás de la barra.
var _health_trail: Color
var _experience: Color
var _difficulty: Color
var _boss: Color
## La barra del miniboss (el Trolleador Cara): verde troll, para no confundirla con la del jefe.
var _mini_boss: Color
var _boss_key: Color
var _toggle_on: Texture2D
var _toggle_off: Texture2D
var _radius_scale: float = 1.0
var _embolden: float = 0.6


func _initialize() -> void:
	var failed := false
	for path: String in STYLES:
		_use(STYLES[path] as Dictionary)
		var error := ResourceSaver.save(_main_theme(), path)
		print(path, " = ", error)
		failed = failed or error != OK
	_use(STYLES["res://ui/theme/main_theme.tres"] as Dictionary)
	var debug_err := ResourceSaver.save(_debug_theme(), "res://ui/debug/debug_theme.tres")
	print("debug = ", debug_err)
	quit(1 if failed or debug_err != OK else 0)


## Pone la paleta de [param style] para lo que se genere a continuación.
func _use(style: Dictionary) -> void:
	_ink = style["ink"]
	_muted = style["muted"]
	_accent = style["accent"]
	_accent_dark = style["accent_dark"]
	_slate = style["slate"]
	_slate_light = style["slate_light"]
	_slate_hover = style["slate_hover"]
	_panel = style["panel"]
	_modified = style["modified"]
	_boon = style["boon"]
	_curse = style["curse"]
	_health = style["health"]
	_health_trail = style["health_trail"]
	_experience = style["experience"]
	_difficulty = style["difficulty"]
	_boss = style["boss"]
	_mini_boss = style["mini_boss"]
	_boss_key = style["boss_key"]
	_toggle_on = load(style["toggle_on"] as String) as Texture2D
	_toggle_off = load(style["toggle_off"] as String) as Texture2D
	_radius_scale = style["radius"]
	_embolden = style["embolden"]


func _main_theme() -> Theme:
	var theme := Theme.new()
	var font := FontVariation.new()
	font.variation_embolden = _embolden
	theme.default_font = font
	theme.default_font_size = 22
	_add_labels(theme)
	_add_buttons(theme)
	_add_small_buttons(theme)
	_add_cards(theme)
	_add_panels(theme)
	_add_layouts(theme)
	_add_hud(theme)
	_add_scrollbar(theme)
	_add_options(theme)
	return theme


## Panel de opciones: deslizadores de volumen, interruptores y la lista de resoluciones.
func _add_options(theme: Theme) -> void:
	_separation(theme, &"OptionsRow", &"HBoxContainer", 16)
	theme.set_type_variation(&"OptionsGrid", &"GridContainer")
	theme.set_constant(&"h_separation", &"OptionsGrid", 24)
	theme.set_constant(&"v_separation", &"OptionsGrid", 10)
	_label_variation(theme, &"OptionsValueLabel", 20, _accent)
	theme.set_constant(&"minimum_character_width", &"OptionsValueLabel", 5)
	# Deslizador: pista oscura, relleno dorado.
	theme.set_stylebox(&"slider", &"HSlider", _box(Color(_slate, 0.95), 4, Vector2(0, 4), Color(_accent, 0.3), 1, 1))
	theme.set_stylebox(&"grabber_area", &"HSlider", _box(Color(_accent, 0.75), 4, Vector2(0, 4), Color.TRANSPARENT, 0, 0))
	theme.set_stylebox(&"grabber_area_highlight", &"HSlider", _box(_accent, 4, Vector2(0, 4), Color.TRANSPARENT, 0, 0))
	# Interruptores sin la caja de los botones (si no, la heredan de Button) y con iconos propios.
	for state: StringName in [&"normal", &"hover", &"pressed", &"hover_pressed", &"disabled", &"focus"]:
		theme.set_stylebox(state, &"CheckButton", StyleBoxEmpty.new())
	for icon: StringName in [&"checked", &"checked_mirrored", &"checked_disabled", &"checked_disabled_mirrored"]:
		theme.set_icon(icon, &"CheckButton", _toggle_on)
	for icon: StringName in [&"unchecked", &"unchecked_mirrored", &"unchecked_disabled", &"unchecked_disabled_mirrored"]:
		theme.set_icon(icon, &"CheckButton", _toggle_off)
	# Lista desplegable.
	theme.set_stylebox(&"panel", &"PopupMenu", _box(_slate_light, 8, Vector2(8, 8), Color(_accent, 0.45), 2, 2))
	theme.set_stylebox(&"hover", &"PopupMenu", _box(_slate_hover, 6, Vector2(8, 4), Color.TRANSPARENT, 0, 0))
	theme.set_color(&"font_color", &"PopupMenu", _ink)
	theme.set_color(&"font_hover_color", &"PopupMenu", _accent)
	theme.set_font_size(&"font_size", &"PopupMenu", 20)


func _add_labels(theme: Theme) -> void:
	theme.set_color(&"font_color", &"Label", _ink)
	theme.set_color(&"font_shadow_color", &"Label", Color(0.0, 0.0, 0.0, 0.5))
	theme.set_constant(&"shadow_offset_y", &"Label", 2)
	_label_variation(theme, &"TitleLabel", 72, _accent)
	_label_variation(theme, &"HeaderLabel", 30, _accent)
	_label_variation(theme, &"StatGroupLabel", 17, Color(_accent, 0.85))
	_label_variation(theme, &"StatNameLabel", 20, _ink)
	_label_variation(theme, &"StatValueLabel", 20, _ink)
	_label_variation(theme, &"StatModifiedLabel", 20, _modified)
	_label_variation(theme, &"StatBaseLabel", 15, _muted)
	# Lo bueno y lo malo de un pacto.
	_label_variation(theme, &"BoonLabel", 20, _boon)
	_label_variation(theme, &"CurseLabel", 20, _curse)


func _add_buttons(theme: Theme) -> void:
	_button_boxes(theme, &"Button", Vector2(28, 12), 10)
	theme.set_font_size(&"font_size", &"Button", 26)
	theme.set_color(&"font_color", &"Button", _ink)
	theme.set_color(&"font_hover_color", &"Button", _accent)
	theme.set_color(&"font_focus_color", &"Button", _accent)
	theme.set_color(&"font_pressed_color", &"Button", _slate)
	theme.set_color(&"font_hover_pressed_color", &"Button", _slate)
	theme.set_color(&"font_disabled_color", &"Button", Color(_muted, 0.5))


## Botón compacto para filas y cabeceras (armería…); hereda los colores del botón normal.
func _add_small_buttons(theme: Theme) -> void:
	theme.set_type_variation(&"SmallButton", &"Button")
	_button_boxes(theme, &"SmallButton", Vector2(16, 6), 8)
	theme.set_font_size(&"font_size", &"SmallButton", 18)
	# El selector de idioma del menú principal, igual de pequeño.
	theme.set_type_variation(&"SmallOptionButton", &"OptionButton")
	_button_boxes(theme, &"SmallOptionButton", Vector2(12, 6), 8)
	theme.set_font_size(&"font_size", &"SmallOptionButton", 18)
	theme.set_constant(&"icon_max_width", &"SmallOptionButton", 26)
	# Las partidas de los récords: compactas, con el icono del personaje.
	theme.set_type_variation(&"RecordRow", &"Button")
	_button_boxes(theme, &"RecordRow", Vector2(12, 6), 8)
	theme.set_font_size(&"font_size", &"RecordRow", 18)
	theme.set_constant(&"icon_max_width", &"RecordRow", 30)
	theme.set_constant(&"h_separation", &"RecordRow", 10)
	# La última partida jugada, en azul (como lo que cambia en las stats).
	theme.set_type_variation(&"RecordRowLatest", &"RecordRow")
	theme.set_color(&"font_color", &"RecordRowLatest", _modified)
	# Saltar (verde) y vetar (rojo) al subir de nivel.
	_colored_button(theme, &"SkipButton", _boon)
	_colored_button(theme, &"BanButton", _curse)


## Cartas de la elección al subir de nivel: un botón grande con su contenido en columna.
func _add_cards(theme: Theme) -> void:
	theme.set_type_variation(&"CardButton", &"Button")
	_button_boxes(theme, &"CardButton", Vector2(20, 20), 14)
	_separation(theme, &"CardColumn", &"VBoxContainer", 8)
	_separation(theme, &"CardRow", &"HBoxContainer", 24)


func _add_panels(theme: Theme) -> void:
	var panel := _box(_panel, 16, Vector2(24, 24), Color(_accent, 0.55), 2, 2)
	panel.shadow_color = Color(0.0, 0.0, 0.0, 0.45)
	panel.shadow_size = 16
	theme.set_stylebox(&"panel", &"PanelContainer", panel)
	_panel_variation(theme, &"StatRow", Color(1.0, 1.0, 1.0, 0.035))
	_panel_variation(theme, &"StatRowAlt", Color(1.0, 1.0, 1.0, 0.07))


## Espaciados de las pantallas de menú.
func _add_layouts(theme: Theme) -> void:
	theme.set_type_variation(&"ScreenMargin", &"MarginContainer")
	theme.set_constant(&"margin_left", &"ScreenMargin", 64)
	theme.set_constant(&"margin_right", &"ScreenMargin", 64)
	theme.set_constant(&"margin_top", &"ScreenMargin", 48)
	theme.set_constant(&"margin_bottom", &"ScreenMargin", 24)
	_separation(theme, &"MenuList", &"VBoxContainer", 14)
	_separation(theme, &"StatList", &"VBoxContainer", 4)
	_separation(theme, &"ArmoryBody", &"HBoxContainer", 28)
	_separation(theme, &"ArmoryRowLayout", &"VBoxContainer", 6)
	_separation(theme, &"ArmoryRowButtons", &"HBoxContainer", 8)
	# Resultados: la frase de muerte, filas de nombre y valor, y botones lado a lado.
	_label_variation(theme, &"DeathLineLabel", 56, _accent)
	theme.set_type_variation(&"ResultsGrid", &"GridContainer")
	theme.set_constant(&"h_separation", &"ResultsGrid", 48)
	theme.set_constant(&"v_separation", &"ResultsGrid", 10)
	_separation(theme, &"ResultsButtons", &"HBoxContainer", 16)


func _add_hud(theme: Theme) -> void:
	# Barras de stamina.
	theme.set_type_variation(&"ChargeBar", &"ProgressBar")
	theme.set_stylebox(&"background", &"ChargeBar", _box(Color(_slate, 0.85), 5, Vector2(0, 0), Color(_accent, 0.35), 2, 2))
	theme.set_stylebox(&"fill", &"ChargeBar", _box(_accent, 5, Vector2(0, 0), Color.TRANSPARENT, 0, 0))
	_separation(theme, &"ChargeRow", &"HBoxContainer", 8)
	# Barra de vida y columna que la apila con la stamina.
	# La vida dibuja solo su relleno: el fondo y el rastro de lo perdido (claro, que se vacía con
	# retraso) los dibuja HealthTrailBar, detrás.
	theme.set_type_variation(&"HealthBar", &"ProgressBar")
	theme.set_stylebox(&"background", &"HealthBar", StyleBoxEmpty.new())
	theme.set_stylebox(&"fill", &"HealthBar", _box(_health, 6, Vector2(0, 0), Color.TRANSPARENT, 0, 0))
	theme.set_type_variation(&"HealthTrailBar", &"ProgressBar")
	theme.set_stylebox(&"background", &"HealthTrailBar", _box(Color(_slate, 0.85), 6, Vector2(0, 0), Color(_accent, 0.35), 2, 2))
	theme.set_stylebox(&"fill", &"HealthTrailBar", _box(_health_trail, 6, Vector2(0, 0), Color.TRANSPARENT, 0, 0))
	# Vida en números dentro de la barra, con contorno para leerse sobre el rojo y sobre el fondo.
	_label_variation(theme, &"HealthValueLabel", 15, _ink)
	theme.set_constant(&"outline_size", &"HealthValueLabel", 4)
	theme.set_color(&"font_outline_color", &"HealthValueLabel", _slate)
	_separation(theme, &"HudColumn", &"VBoxContainer", 8)
	# Aviso de «interactuar»: la tecla en una tecla dibujada y el texto al lado.
	theme.set_type_variation(&"PromptPanel", &"PanelContainer")
	theme.set_stylebox(&"panel", &"PromptPanel", _box(Color(_slate, 0.88), 10, Vector2(14, 8), Color(_accent, 0.45), 2, 2))
	_separation(theme, &"PromptRow", &"HBoxContainer", 10)
	theme.set_type_variation(&"KeyCap", &"PanelContainer")
	theme.set_stylebox(&"panel", &"KeyCap", _box(_slate_light, 6, Vector2(10, 1), _accent, 2, 4))
	_label_variation(theme, &"KeyCapLabel", 20, _accent)
	_label_variation(theme, &"PromptLabel", 20, _ink)
	# Experiencia y nivel, arriba.
	# Experiencia abajo del todo, a lo ancho: una franja fina sin borde y el nivel pequeño a su izquierda.
	theme.set_type_variation(&"XpBar", &"ProgressBar")
	theme.set_stylebox(&"background", &"XpBar", _box(Color(_slate, 0.6), 3, Vector2(0, 0), Color.TRANSPARENT, 0, 0))
	theme.set_stylebox(&"fill", &"XpBar", _box(_experience, 3, Vector2(0, 0), Color.TRANSPARENT, 0, 0))
	_separation(theme, &"XpRow", &"HBoxContainer", 10)
	_label_variation(theme, &"LevelLabel", 16, _experience)
	_separation(theme, &"HudBottom", &"VBoxContainer", 14)
	# Oro, arriba a la izquierda: una moneda dibujada y la cantidad.
	_separation(theme, &"HudTop", &"VBoxContainer", 6)
	_separation(theme, &"GoldRow", &"HBoxContainer", 8)
	theme.set_type_variation(&"CoinIcon", &"PanelContainer")
	theme.set_stylebox(&"panel", &"CoinIcon", _box(COIN, 9, Vector2(0, 0), COIN_DARK, 2, 3, true))
	_label_variation(theme, &"GoldLabel", 22, COIN)
	# Bro-monedas ganadas en la partida, encima del oro: una moneda plateada y la cantidad.
	theme.set_type_variation(&"BroCoinIcon", &"PanelContainer")
	theme.set_stylebox(&"panel", &"BroCoinIcon", _box(_silver, 9, Vector2(0, 0), _silver_dark, 2, 3, true))
	_label_variation(theme, &"BroCoinLabel", 22, _silver)
	# Reloj de la ronda, arriba en el centro; en rojo pasada la ronda.
	_label_variation(theme, &"ClockLabel", 28, _ink)
	_label_variation(theme, &"ClockLabelOvertime", 28, _health)
	# Dificultad, arriba a la derecha: una calavera y su valor. Encima, los enemigos derrotados.
	_label_variation(theme, &"DifficultyLabel", 22, _difficulty)
	_label_variation(theme, &"KillsLabel", 22, _ink)
	_separation(theme, &"HudRight", &"VBoxContainer", 2)
	_add_slots(theme)
	# Bienvenida al nivel, en el centro: el título y unas líneas.
	_label_variation(theme, &"IntroTitleLabel", 56, _accent)
	_label_variation(theme, &"IntroLineLabel", 26, _ink)
	_add_loadout(theme)
	_add_boss(theme)


## Ranuras de armas y runas, debajo del oro: llenas, vacías y cerradas; el nivel en una esquina.
func _add_loadout(theme: Theme) -> void:
	_separation(theme, &"LoadoutBar", &"VBoxContainer", 6)
	_separation(theme, &"LoadoutRow", &"HBoxContainer", 6)
	var padding := Vector2(4, 4)
	theme.set_type_variation(&"LoadoutSlot", &"PanelContainer")
	theme.set_stylebox(&"panel", &"LoadoutSlot", _box(Color(_slate, 0.88), 8, padding, Color(_accent, 0.55), 2, 3))
	theme.set_type_variation(&"LoadoutSlotEmpty", &"PanelContainer")
	theme.set_stylebox(&"panel", &"LoadoutSlotEmpty", _box(Color(_slate, 0.55), 8, padding, Color(_accent, 0.2), 2, 2))
	theme.set_type_variation(&"LoadoutSlotLocked", &"PanelContainer")
	theme.set_stylebox(&"panel", &"LoadoutSlotLocked", _box(Color(_slate, 0.35), 8, Vector2(10, 10), Color(_muted, 0.12), 2, 2))
	for variation: StringName in [&"LoadoutLevelLabel", &"LoadoutLevelMaxLabel"]:
		_label_variation(theme, variation, 15, _accent if variation == &"LoadoutLevelMaxLabel" else _ink)
		theme.set_constant(&"outline_size", variation, 5)
		theme.set_color(&"font_outline_color", variation, _slate)


func _add_scrollbar(theme: Theme) -> void:
	theme.set_stylebox(&"scroll", &"VScrollBar", _box(Color(1.0, 1.0, 1.0, 0.05), 4, Vector2(4, 4), Color.TRANSPARENT, 0, 0))
	theme.set_stylebox(&"grabber", &"VScrollBar", _box(Color(_accent, 0.55), 4, Vector2(4, 4), Color.TRANSPARENT, 0, 0))
	theme.set_stylebox(&"grabber_highlight", &"VScrollBar", _box(Color(_accent, 0.8), 4, Vector2(4, 4), Color.TRANSPARENT, 0, 0))
	theme.set_stylebox(&"grabber_pressed", &"VScrollBar", _box(_accent, 4, Vector2(4, 4), Color.TRANSPARENT, 0, 0))


func _debug_theme() -> Theme:
	var theme := Theme.new()
	theme.default_font_size = 14
	theme.set_font_size(&"font_size", &"Label", 14)
	theme.set_font_size(&"font_size", &"Button", 14)
	theme.set_stylebox(&"normal", &"Button", _box(_slate_light, 4, Vector2(6, 2), _slate, 0, 0))
	theme.set_stylebox(&"hover", &"Button", _box(_slate_hover, 4, Vector2(6, 2), _accent, 1, 1))
	theme.set_stylebox(&"pressed", &"Button", _box(_accent_dark, 4, Vector2(6, 2), _accent, 1, 1))
	theme.set_stylebox(&"hover_pressed", &"Button", _box(_accent_dark, 4, Vector2(6, 2), _accent, 1, 1))
	theme.set_stylebox(&"panel", &"PanelContainer", _box(Color(0.05, 0.06, 0.08, 0.85), 8, Vector2(10, 10), Color.TRANSPARENT, 0, 0))
	return theme


## Fondos de un tipo de botón con márgenes [param margin] y esquinas [param radius].
func _button_boxes(theme: Theme, type: StringName, margin: Vector2, radius: int) -> void:
	theme.set_stylebox(&"normal", type, _box(_slate_light, radius, margin, _slate, 0, 3))
	theme.set_stylebox(&"hover", type, _box(_slate_hover, radius, margin, _accent, 2, 3))
	theme.set_stylebox(&"pressed", type, _box(_accent, radius, margin, _accent_dark, 2, 3))
	theme.set_stylebox(&"hover_pressed", type, _box(_accent, radius, margin, _accent_dark, 2, 3))
	theme.set_stylebox(&"disabled", type, _box(Color(_slate_light, 0.45), radius, margin, _slate, 0, 3))
	var focus := _box(Color.TRANSPARENT, radius, margin, _accent, 2, 2)
	focus.draw_center = false
	theme.set_stylebox(&"focus", type, focus)


## Botón pequeño de un color (verde, rojo…), con el texto oscuro encima.
func _colored_button(theme: Theme, variation: StringName, color: Color) -> void:
	theme.set_type_variation(variation, &"SmallButton")
	var margin := Vector2(16, 6)
	theme.set_stylebox(&"normal", variation, _box(color.darkened(0.15), 8, margin, color.darkened(0.45), 0, 3))
	theme.set_stylebox(&"hover", variation, _box(color, 8, margin, _accent, 2, 3))
	theme.set_stylebox(&"pressed", variation, _box(color.lightened(0.2), 8, margin, color.darkened(0.45), 2, 3))
	theme.set_stylebox(&"hover_pressed", variation, _box(color.lightened(0.2), 8, margin, _accent, 2, 3))
	theme.set_stylebox(&"disabled", variation, _box(Color(color, 0.3), 8, margin, _slate, 0, 3))
	for state: StringName in [&"font_color", &"font_hover_color", &"font_focus_color", &"font_pressed_color",
			&"font_hover_pressed_color"]:
		theme.set_color(state, variation, _slate)


func _label_variation(theme: Theme, variation: StringName, size: int, color: Color) -> void:
	theme.set_type_variation(variation, &"Label")
	theme.set_font_size(&"font_size", variation, size)
	theme.set_color(&"font_color", variation, color)


func _panel_variation(theme: Theme, variation: StringName, color: Color) -> void:
	theme.set_type_variation(variation, &"PanelContainer")
	theme.set_stylebox(&"panel", variation, _box(color, 8, Vector2(14, 7), Color.TRANSPARENT, 0, 0))


func _separation(theme: Theme, variation: StringName, base: StringName, pixels: int) -> void:
	theme.set_type_variation(variation, base)
	theme.set_constant(&"separation", variation, pixels)


## Caja con fondo, esquinas redondeadas, márgenes (x: lados, y: arriba/abajo) y borde
## (`bottom` es el grosor del borde de abajo, para dar relieve a los botones).
## Una caja de [param color] con sus esquinas, márgenes y borde. Las esquinas se redondean según el
## estilo, salvo con [param keep_round] (lo que es redondo de por sí, como las monedas).
func _box(
	color: Color, radius: int, margin: Vector2, border: Color, width: int, bottom: int, keep_round: bool = false
) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = color
	box.set_corner_radius_all(radius if keep_round else roundi(radius * _radius_scale))
	box.content_margin_left = margin.x
	box.content_margin_right = margin.x
	box.content_margin_top = margin.y
	box.content_margin_bottom = margin.y
	box.border_color = border
	box.border_width_left = width
	box.border_width_right = width
	box.border_width_top = width
	box.border_width_bottom = bottom
	return box


## Tragaperras en el HUD: un panel con los rodillos (cajas oscuras con borde dorado) y el resultado
## debajo; el jackpot, más grande y en dorado.
func _add_slots(theme: Theme) -> void:
	theme.set_type_variation(&"SlotPanel", &"PanelContainer")
	theme.set_stylebox(&"panel", &"SlotPanel", _box(Color(_slate, 0.9), 12, Vector2(14, 10), Color(_accent, 0.6), 2, 3))
	theme.set_type_variation(&"SlotReel", &"PanelContainer")
	theme.set_stylebox(&"panel", &"SlotReel", _box(_slate_light, 8, Vector2(6, 6), _accent_dark, 2, 2))
	_label_variation(theme, &"SlotResultLabel", 22, _ink)
	_label_variation(theme, &"SlotJackpotLabel", 32, _accent)
	_add_chests(theme)


## Cofres en el HUD: un panel como el de la tragaperras con una casilla por rareza (su color lo pone
## el panel) y el objeto que sale; debajo de las runas, los objetos que lleva.
func _add_chests(theme: Theme) -> void:
	theme.set_type_variation(&"ChestPanel", &"PanelContainer")
	theme.set_stylebox(&"panel", &"ChestPanel", _box(Color(_slate, 0.9), 12, Vector2(14, 10), Color(_accent, 0.6), 2, 3))
	theme.set_type_variation(&"ChestTile", &"Panel")
	theme.set_stylebox(&"panel", &"ChestTile", _box(Color.WHITE, 6, Vector2.ZERO, _slate, 2, 2))
	_label_variation(theme, &"ChestItemLabel", 26, _ink)
	_label_variation(theme, &"ChestEffectLabel", 18, _modified)
	_label_variation(theme, &"ChestDescriptionLabel", 16, _muted)
	theme.set_type_variation(&"PassiveBar", &"HFlowContainer")
	theme.set_constant(&"h_separation", &"PassiveBar", 6)
	theme.set_constant(&"v_separation", &"PassiveBar", 6)
	# La build de una partida en los récords: cada pieza (icono y número), bien separada de la siguiente.
	theme.set_type_variation(&"BuildFlow", &"HFlowContainer")
	theme.set_constant(&"h_separation", &"BuildFlow", 22)
	theme.set_constant(&"v_separation", &"BuildFlow", 8)


## Jefe: arriba en el centro (bajo el reloj), su nombre, su barra de vida y lo que grita; debajo
## del oro, las llaves que lleva el jugador. La victoria, en la pantalla de resultados.
func _add_boss(theme: Theme) -> void:
	# Columna arriba en el centro: la barra del jefe, la del miniboss debajo y los textos breves.
	theme.set_type_variation(&"BossBarFrame", &"PanelContainer")
	var frame := StyleBoxEmpty.new()
	frame.content_margin_top = 56
	theme.set_stylebox(&"panel", &"BossBarFrame", frame)
	_separation(theme, &"BossBars", &"VBoxContainer", 8)
	theme.set_type_variation(&"BossBarPanel", &"PanelContainer")
	theme.set_stylebox(&"panel", &"BossBarPanel", StyleBoxEmpty.new())
	_separation(theme, &"BossColumn", &"VBoxContainer", 2)
	# Nombre a la izquierda y vida en números a la derecha, sobre una barra fina: se lee sin tapar.
	_label_variation(theme, &"BossNameLabel", 18, _ink)
	_label_variation(theme, &"BossValueLabel", 18, _boss)
	theme.set_type_variation(&"BossHealthBar", &"ProgressBar")
	theme.set_stylebox(&"background", &"BossHealthBar", _box(Color(_slate, 0.8), 4, Vector2.ZERO, Color.TRANSPARENT, 0, 0))
	theme.set_stylebox(&"fill", &"BossHealthBar", _box(_boss, 4, Vector2.ZERO, Color.TRANSPARENT, 0, 0))
	# El miniboss: lo mismo, más pequeño y en verde.
	_label_variation(theme, &"MiniBossNameLabel", 15, _ink)
	_label_variation(theme, &"MiniBossValueLabel", 15, _mini_boss)
	theme.set_type_variation(&"MiniBossHealthBar", &"ProgressBar")
	theme.set_stylebox(&"background", &"MiniBossHealthBar", _box(Color(_slate, 0.8), 3, Vector2.ZERO, Color.TRANSPARENT, 0, 0))
	theme.set_stylebox(&"fill", &"MiniBossHealthBar", _box(_mini_boss, 3, Vector2.ZERO, Color.TRANSPARENT, 0, 0))
	_label_variation(theme, &"BossKeyLabel", 22, _ink)
	_label_variation(theme, &"BossKeyReadyLabel", 22, _boss_key)
	_label_variation(theme, &"VictoryLabel", 64, _boss_key)
	# Textos breves (power-ups, mejoras): en la misma columna, por debajo de las barras de los jefes.
	theme.set_type_variation(&"AnnouncementFrame", &"PanelContainer")
	var announcements := StyleBoxEmpty.new()
	announcements.content_margin_top = 24
	theme.set_stylebox(&"panel", &"AnnouncementFrame", announcements)
	_label_variation(theme, &"AnnouncementLabel", 32, _ink)
