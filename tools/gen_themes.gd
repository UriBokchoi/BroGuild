extends SceneTree
## Genera ui/theme/main_theme.tres (tema global) y ui/debug/debug_theme.tres (panel de depuración).
## Paleta: pizarra oscura con acentos dorados (medieval + apuestas). Todo lleva un contorno negro fino
## (los textos y las cajas) para leerse sobre el escenario; las cajas tienen las esquinas biseladas,
## como placas, y los botones son gruesos y se hunden al pulsarlos. Los títulos y los avisos van en
## una letra más gruesa e inclinada. Los temas se cambian aquí y se regeneran, no a mano:
## [code]"$G" --headless --path . -s res://tools/gen_themes.gd[/code]

const INK := Color("ece6d9")
const MUTED := Color("a59f92")
const GOLD := Color("e8b04a")
const GOLD_DARK := Color("9c7426")
## Las bro-monedas son plateadas.
const SILVER := Color("c9d0db")
const SILVER_DARK := Color("6b7482")
const SLATE := Color("1b1f29")
const SLATE_LIGHT := Color("2b313e")
const SLATE_HOVER := Color("394152")
const MODIFIED := Color("7cc7ff")
const BOON := Color("8fd16a")
const CURSE := Color("ee6a6a")
const HEALTH := Color("c94a4a")
## El rastro de la vida perdida: un rosa claro que se vacía detrás de la barra.
const HEALTH_TRAIL := Color("f2c6b8")
const EXPERIENCE := Color("4fb6ff")
const DIFFICULTY := Color("e0806e")
const BOSS := Color("e0602f")
## La barra del miniboss (el Trolleador Cara): verde troll, para no confundirla con la del jefe.
const MINI_BOSS := Color("8db84a")
const BOSS_KEY := Color("3fd6b8")
## El contorno de todo: casi negro.
const OUTLINE := Color(0.03, 0.03, 0.05, 1.0)
## Grosor del contorno de las cajas (un halo oscuro alrededor) y de los textos normales.
const BOX_RIM := 2
const TEXT_OUTLINE := 3
## Píxeles de letra por píxel de contorno en los textos grandes (72 px: 8 de contorno).
const OUTLINE_RATIO := 9
## Tramos de cada esquina de las cajas: pocos, para que queden biseladas (como una placa) y no
## redondas.
const CORNER_DETAIL := 2
## Tramos de cada esquina de lo que es redondo (las monedas).
const ROUND_DETAIL := 8
## Lo que se hunde un botón al pulsarlo (el borde de abajo, de grueso a fino).
const BUTTON_DEPTH := 5
## Inclinación de la letra de los títulos y avisos (parte del alto que se desplaza arriba).
const DISPLAY_SLANT := 0.16
## Las etiquetas que van con la letra de los títulos: gruesa e inclinada.
const DISPLAY_LABELS: Array[StringName] = [
	&"TitleLabel", &"HeaderLabel", &"VictoryLabel", &"DeathLineLabel", &"IntroTitleLabel",
	&"AnnouncementLabel", &"SlotJackpotLabel",
	&"MeterLabel",
]
const TOGGLE_ON := preload("res://assets/textures/icons/ui/toggle_on.svg")
const TOGGLE_OFF := preload("res://assets/textures/icons/ui/toggle_off.svg")


func _initialize() -> void:
	var main_err := ResourceSaver.save(_main_theme(), "res://ui/theme/main_theme.tres")
	var debug_err := ResourceSaver.save(_debug_theme(), "res://ui/debug/debug_theme.tres")
	print("main=", main_err, " debug=", debug_err)
	quit(0 if main_err == OK and debug_err == OK else 1)


func _main_theme() -> Theme:
	var theme := Theme.new()
	var font := FontVariation.new()
	font.variation_embolden = 0.6
	theme.default_font = font
	theme.default_font_size = 22
	_add_labels(theme)
	_add_display_font(theme, font)
	_add_buttons(theme)
	_add_small_buttons(theme)
	_add_cards(theme)
	_add_panels(theme)
	_add_layouts(theme)
	_add_hud(theme)
	_add_scrollbar(theme)
	_add_options(theme)
	return theme


## La letra de los títulos y avisos ([constant DISPLAY_LABELS]): la misma, más gruesa e inclinada.
func _add_display_font(theme: Theme, base: FontVariation) -> void:
	var display := FontVariation.new()
	display.base_font = base
	display.variation_embolden = 1.0
	display.variation_transform = Transform2D(Vector2(1.0, 0.0), Vector2(-DISPLAY_SLANT, 1.0), Vector2.ZERO)
	for variation: StringName in DISPLAY_LABELS:
		theme.set_font(&"font", variation, display)


## Panel de opciones: deslizadores de volumen, interruptores y la lista de resoluciones.
func _add_options(theme: Theme) -> void:
	_separation(theme, &"OptionsRow", &"HBoxContainer", 16)
	theme.set_type_variation(&"OptionsGrid", &"GridContainer")
	theme.set_constant(&"h_separation", &"OptionsGrid", 24)
	theme.set_constant(&"v_separation", &"OptionsGrid", 10)
	# Rejilla de casillas (los personajes de la selección).
	theme.set_type_variation(&"TileGrid", &"GridContainer")
	theme.set_constant(&"h_separation", &"TileGrid", 12)
	theme.set_constant(&"v_separation", &"TileGrid", 12)
	_label_variation(theme, &"OptionsValueLabel", 20, GOLD)
	theme.set_constant(&"minimum_character_width", &"OptionsValueLabel", 5)
	# Deslizador: pista oscura, relleno dorado.
	theme.set_stylebox(&"slider", &"HSlider", _box(Color(SLATE, 0.95), 4, Vector2(0, 4), Color(GOLD, 0.3), 1, 1))
	theme.set_stylebox(&"grabber_area", &"HSlider", _box(Color(GOLD, 0.75), 4, Vector2(0, 4), Color.TRANSPARENT, 0, 0))
	theme.set_stylebox(&"grabber_area_highlight", &"HSlider", _box(GOLD, 4, Vector2(0, 4), Color.TRANSPARENT, 0, 0))
	# Interruptores sin la caja de los botones (si no, la heredan de Button) y con iconos propios.
	for state: StringName in [&"normal", &"hover", &"pressed", &"hover_pressed", &"disabled", &"focus"]:
		theme.set_stylebox(state, &"CheckButton", StyleBoxEmpty.new())
	for icon: StringName in [&"checked", &"checked_mirrored", &"checked_disabled", &"checked_disabled_mirrored"]:
		theme.set_icon(icon, &"CheckButton", TOGGLE_ON)
	for icon: StringName in [&"unchecked", &"unchecked_mirrored", &"unchecked_disabled", &"unchecked_disabled_mirrored"]:
		theme.set_icon(icon, &"CheckButton", TOGGLE_OFF)
	# Lista desplegable.
	theme.set_stylebox(&"panel", &"PopupMenu", _box(SLATE_LIGHT, 8, Vector2(8, 8), Color(GOLD, 0.45), 2, 2))
	theme.set_stylebox(&"hover", &"PopupMenu", _box(SLATE_HOVER, 6, Vector2(8, 4), Color.TRANSPARENT, 0, 0))
	theme.set_color(&"font_color", &"PopupMenu", INK)
	theme.set_color(&"font_hover_color", &"PopupMenu", GOLD)
	theme.set_font_size(&"font_size", &"PopupMenu", 20)


func _add_labels(theme: Theme) -> void:
	theme.set_color(&"font_color", &"Label", INK)
	theme.set_color(&"font_shadow_color", &"Label", Color(0.0, 0.0, 0.0, 0.5))
	theme.set_constant(&"shadow_offset_y", &"Label", 2)
	theme.set_color(&"font_outline_color", &"Label", OUTLINE)
	theme.set_constant(&"outline_size", &"Label", TEXT_OUTLINE)
	# Los botones, con el mismo contorno.
	for type: StringName in [&"Button", &"OptionButton", &"CheckButton"]:
		theme.set_color(&"font_outline_color", type, OUTLINE)
		theme.set_constant(&"outline_size", type, TEXT_OUTLINE)
	_label_variation(theme, &"TitleLabel", 72, GOLD)
	_label_variation(theme, &"HeaderLabel", 30, GOLD)
	_label_variation(theme, &"StatGroupLabel", 17, Color(GOLD, 0.85))
	_label_variation(theme, &"StatNameLabel", 20, INK)
	_label_variation(theme, &"StatValueLabel", 20, INK)
	_label_variation(theme, &"StatModifiedLabel", 20, MODIFIED)
	_label_variation(theme, &"StatBaseLabel", 15, MUTED)
	# Lo bueno y lo malo de un pacto.
	_label_variation(theme, &"BoonLabel", 20, BOON)
	_label_variation(theme, &"CurseLabel", 20, CURSE)


func _add_buttons(theme: Theme) -> void:
	_button_boxes(theme, &"Button", Vector2(28, 12), 10)
	theme.set_font_size(&"font_size", &"Button", 26)
	theme.set_color(&"font_color", &"Button", INK)
	theme.set_color(&"font_hover_color", &"Button", GOLD)
	theme.set_color(&"font_focus_color", &"Button", GOLD)
	theme.set_color(&"font_pressed_color", &"Button", SLATE)
	theme.set_color(&"font_hover_pressed_color", &"Button", SLATE)
	theme.set_color(&"font_disabled_color", &"Button", Color(MUTED, 0.5))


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
	theme.set_color(&"font_color", &"RecordRowLatest", MODIFIED)
	# Saltar (verde) y vetar (rojo) al subir de nivel.
	_colored_button(theme, &"SkipButton", BOON)
	_colored_button(theme, &"BanButton", CURSE)


## Cartas de la elección al subir de nivel: un botón grande con su contenido en columna.
func _add_cards(theme: Theme) -> void:
	theme.set_type_variation(&"CardButton", &"Button")
	_button_boxes(theme, &"CardButton", Vector2(20, 20), 14)
	# Con el mando, la carta elegida se ve bien sobre cualquier borde de rareza: blanca y gruesa.
	var card_focus := _box(Color.TRANSPARENT, 14, Vector2(20, 20), Color.WHITE, 4, 4)
	card_focus.draw_center = false
	theme.set_stylebox(&"focus", &"CardButton", card_focus)
	_separation(theme, &"CardColumn", &"VBoxContainer", 8)
	_separation(theme, &"CardRow", &"HBoxContainer", 24)


func _add_panels(theme: Theme) -> void:
	var panel := _box(Color(0.09, 0.1, 0.13, 0.94), 16, Vector2(24, 24), Color(GOLD, 0.55), 2, 2)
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
	_label_variation(theme, &"DeathLineLabel", 56, GOLD)
	theme.set_type_variation(&"ResultsGrid", &"GridContainer")
	theme.set_constant(&"h_separation", &"ResultsGrid", 48)
	theme.set_constant(&"v_separation", &"ResultsGrid", 10)
	_separation(theme, &"ResultsButtons", &"HBoxContainer", 16)


func _add_hud(theme: Theme) -> void:
	# Barras de stamina.
	theme.set_type_variation(&"ChargeBar", &"ProgressBar")
	theme.set_stylebox(&"background", &"ChargeBar", _box(Color(SLATE, 0.85), 5, Vector2(0, 0), OUTLINE, 2, 2))
	theme.set_stylebox(&"fill", &"ChargeBar", _box(GOLD, 5, Vector2(0, 0), Color.TRANSPARENT, 0, 0))
	_separation(theme, &"ChargeRow", &"HBoxContainer", 8)
	# Barra de vida y columna que la apila con la stamina.
	# La vida dibuja solo su relleno: el fondo y el rastro de lo perdido (claro, que se vacía con
	# retraso) los dibuja HealthTrailBar, detrás.
	theme.set_type_variation(&"HealthBar", &"ProgressBar")
	theme.set_stylebox(&"background", &"HealthBar", StyleBoxEmpty.new())
	theme.set_stylebox(&"fill", &"HealthBar", _box(HEALTH, 6, Vector2(0, 0), Color.TRANSPARENT, 0, 0))
	theme.set_type_variation(&"HealthTrailBar", &"ProgressBar")
	theme.set_stylebox(&"background", &"HealthTrailBar", _box(Color(SLATE, 0.85), 6, Vector2(0, 0), OUTLINE, 2, 2))
	theme.set_stylebox(&"fill", &"HealthTrailBar", _box(HEALTH_TRAIL, 6, Vector2(0, 0), Color.TRANSPARENT, 0, 0))
	# Vida en números dentro de la barra, con contorno para leerse sobre el rojo y sobre el fondo.
	_label_variation(theme, &"HealthValueLabel", 15, INK)
	theme.set_constant(&"outline_size", &"HealthValueLabel", 4)
	theme.set_color(&"font_outline_color", &"HealthValueLabel", SLATE)
	_separation(theme, &"HudColumn", &"VBoxContainer", 8)
	# Aviso de «interactuar»: la tecla en una tecla dibujada y el texto al lado.
	theme.set_type_variation(&"PromptPanel", &"PanelContainer")
	theme.set_stylebox(&"panel", &"PromptPanel", _box(Color(SLATE, 0.88), 10, Vector2(14, 8), Color(GOLD, 0.45), 2, 2))
	_separation(theme, &"PromptRow", &"HBoxContainer", 10)
	theme.set_type_variation(&"KeyCap", &"PanelContainer")
	theme.set_stylebox(&"panel", &"KeyCap", _box(SLATE_LIGHT, 6, Vector2(10, 1), GOLD, 2, 4))
	_label_variation(theme, &"KeyCapLabel", 20, GOLD)
	_label_variation(theme, &"PromptLabel", 20, INK)
	# Experiencia y nivel, arriba.
	# Experiencia abajo del todo, a lo ancho: una franja fina sin borde y el nivel pequeño a su izquierda.
	theme.set_type_variation(&"XpBar", &"ProgressBar")
	theme.set_stylebox(&"background", &"XpBar", _box(Color(SLATE, 0.6), 3, Vector2(0, 0), OUTLINE, 1, 1))
	theme.set_stylebox(&"fill", &"XpBar", _box(EXPERIENCE, 3, Vector2(0, 0), Color.TRANSPARENT, 0, 0))
	_separation(theme, &"XpRow", &"HBoxContainer", 10)
	_label_variation(theme, &"LevelLabel", 16, EXPERIENCE)
	_separation(theme, &"HudBottom", &"VBoxContainer", 14)
	# Oro, arriba a la izquierda: una moneda dibujada y la cantidad.
	_separation(theme, &"HudTop", &"VBoxContainer", 6)
	_separation(theme, &"GoldRow", &"HBoxContainer", 8)
	theme.set_type_variation(&"CoinIcon", &"PanelContainer")
	theme.set_stylebox(&"panel", &"CoinIcon", _box(GOLD, 9, Vector2(0, 0), GOLD_DARK, 2, 3, true))
	_label_variation(theme, &"GoldLabel", 22, GOLD)
	# Bro-monedas ganadas en la partida, encima del oro: una moneda plateada y la cantidad.
	theme.set_type_variation(&"BroCoinIcon", &"PanelContainer")
	theme.set_stylebox(&"panel", &"BroCoinIcon", _box(SILVER, 9, Vector2(0, 0), SILVER_DARK, 2, 3, true))
	_label_variation(theme, &"BroCoinLabel", 22, SILVER)
	# Reloj de la ronda, arriba en el centro; en rojo pasada la ronda.
	_label_variation(theme, &"ClockLabel", 28, INK)
	_label_variation(theme, &"ClockLabelOvertime", 28, HEALTH)
	# El reloj, como siempre: su letra, sin contorno (solo la sombra).
	for clock: StringName in [&"ClockLabel", &"ClockLabelOvertime"]:
		theme.set_constant(&"outline_size", clock, 0)
	# Dificultad, arriba a la derecha: una calavera y su valor. Encima, los enemigos derrotados.
	_label_variation(theme, &"DifficultyLabel", 22, DIFFICULTY)
	_label_variation(theme, &"KillsLabel", 22, INK)
	_separation(theme, &"HudRight", &"VBoxContainer", 2)
	_add_slots(theme)
	# Bienvenida al nivel, en el centro: el título y unas líneas.
	_label_variation(theme, &"IntroTitleLabel", 56, GOLD)
	_label_variation(theme, &"IntroLineLabel", 26, INK)
	_add_loadout(theme)
	_add_boss(theme)


## Ranuras de armas y runas, debajo del oro: llenas, vacías y cerradas; el nivel en una esquina.
func _add_loadout(theme: Theme) -> void:
	_separation(theme, &"LoadoutBar", &"VBoxContainer", 6)
	_separation(theme, &"LoadoutRow", &"HBoxContainer", 6)
	var padding := Vector2(4, 4)
	theme.set_type_variation(&"LoadoutSlot", &"PanelContainer")
	theme.set_stylebox(&"panel", &"LoadoutSlot", _box(Color(SLATE, 0.88), 8, padding, Color(GOLD, 0.55), 2, 3))
	theme.set_type_variation(&"LoadoutSlotEmpty", &"PanelContainer")
	theme.set_stylebox(&"panel", &"LoadoutSlotEmpty", _box(Color(SLATE, 0.55), 8, padding, Color(GOLD, 0.2), 2, 2))
	theme.set_type_variation(&"LoadoutSlotLocked", &"PanelContainer")
	theme.set_stylebox(&"panel", &"LoadoutSlotLocked", _box(Color(SLATE, 0.35), 8, Vector2(10, 10), Color(MUTED, 0.12), 2, 2))
	for variation: StringName in [&"LoadoutLevelLabel", &"LoadoutLevelMaxLabel"]:
		_label_variation(theme, variation, 15, GOLD if variation == &"LoadoutLevelMaxLabel" else INK)
		theme.set_constant(&"outline_size", variation, 5)
		theme.set_color(&"font_outline_color", variation, SLATE)


func _add_scrollbar(theme: Theme) -> void:
	theme.set_stylebox(&"scroll", &"VScrollBar", _box(Color(1.0, 1.0, 1.0, 0.05), 4, Vector2(4, 4), Color.TRANSPARENT, 0, 0))
	theme.set_stylebox(&"grabber", &"VScrollBar", _box(Color(GOLD, 0.55), 4, Vector2(4, 4), Color.TRANSPARENT, 0, 0))
	theme.set_stylebox(&"grabber_highlight", &"VScrollBar", _box(Color(GOLD, 0.8), 4, Vector2(4, 4), Color.TRANSPARENT, 0, 0))
	theme.set_stylebox(&"grabber_pressed", &"VScrollBar", _box(GOLD, 4, Vector2(4, 4), Color.TRANSPARENT, 0, 0))


func _debug_theme() -> Theme:
	var theme := Theme.new()
	theme.default_font_size = 14
	theme.set_font_size(&"font_size", &"Label", 14)
	theme.set_font_size(&"font_size", &"Button", 14)
	theme.set_stylebox(&"normal", &"Button", _box(SLATE_LIGHT, 4, Vector2(6, 2), SLATE, 0, 0))
	theme.set_stylebox(&"hover", &"Button", _box(SLATE_HOVER, 4, Vector2(6, 2), GOLD, 1, 1))
	theme.set_stylebox(&"pressed", &"Button", _box(GOLD_DARK, 4, Vector2(6, 2), GOLD, 1, 1))
	theme.set_stylebox(&"hover_pressed", &"Button", _box(GOLD_DARK, 4, Vector2(6, 2), GOLD, 1, 1))
	theme.set_stylebox(&"panel", &"PanelContainer", _box(Color(0.05, 0.06, 0.08, 0.85), 8, Vector2(10, 10), Color.TRANSPARENT, 0, 0))
	return theme


## Fondos de un tipo de botón con márgenes [param margin] y esquinas [param radius]: gruesos, con
## contorno negro y un borde de abajo que se hunde al pulsarlo (el texto baja con él).
func _button_boxes(theme: Theme, type: StringName, margin: Vector2, radius: int) -> void:
	theme.set_stylebox(&"normal", type, _box(SLATE_LIGHT, radius, margin, OUTLINE, 2, BUTTON_DEPTH))
	theme.set_stylebox(&"hover", type, _box(SLATE_HOVER, radius, margin, GOLD, 2, BUTTON_DEPTH))
	theme.set_stylebox(&"pressed", type, _pressed(_box(GOLD, radius, margin, GOLD_DARK, 2, 2)))
	theme.set_stylebox(&"hover_pressed", type, _pressed(_box(GOLD, radius, margin, GOLD_DARK, 2, 2)))
	theme.set_stylebox(&"disabled", type, _box(Color(SLATE_LIGHT, 0.45), radius, margin, Color(OUTLINE, 0.6), 2, BUTTON_DEPTH))
	var focus := _box(Color.TRANSPARENT, radius, margin, GOLD, 2, 2)
	focus.draw_center = false
	theme.set_stylebox(&"focus", type, focus)


## Botón pequeño de un color (verde, rojo…), con el texto oscuro encima.
func _colored_button(theme: Theme, variation: StringName, color: Color) -> void:
	theme.set_type_variation(variation, &"SmallButton")
	var margin := Vector2(16, 6)
	theme.set_stylebox(&"normal", variation, _box(color.darkened(0.15), 8, margin, OUTLINE, 2, BUTTON_DEPTH))
	theme.set_stylebox(&"hover", variation, _box(color, 8, margin, GOLD, 2, BUTTON_DEPTH))
	theme.set_stylebox(&"pressed", variation, _pressed(_box(color.lightened(0.2), 8, margin, OUTLINE, 2, 2)))
	theme.set_stylebox(&"hover_pressed", variation, _pressed(_box(color.lightened(0.2), 8, margin, GOLD, 2, 2)))
	theme.set_stylebox(&"disabled", variation, _box(Color(color, 0.3), 8, margin, Color(OUTLINE, 0.6), 2, BUTTON_DEPTH))
	for state: StringName in [&"font_color", &"font_hover_color", &"font_focus_color", &"font_pressed_color",
			&"font_hover_pressed_color"]:
		theme.set_color(state, variation, SLATE)
	# Texto oscuro sobre color: el contorno, claro.
	theme.set_color(&"font_outline_color", variation, Color(1.0, 1.0, 1.0, 0.25))


## [param box] hundido: el texto baja lo que sube el borde de abajo y no hace sombra.
func _pressed(box: StyleBoxFlat) -> StyleBoxFlat:
	var sink := BUTTON_DEPTH - box.border_width_bottom
	box.content_margin_top += sink
	box.content_margin_bottom -= sink
	box.shadow_size = 0
	return box


## Una etiqueta de [param size] y [param color], con el contorno que le toca a su tamaño.
func _label_variation(theme: Theme, variation: StringName, size: int, color: Color) -> void:
	theme.set_type_variation(variation, &"Label")
	theme.set_font_size(&"font_size", variation, size)
	theme.set_color(&"font_color", variation, color)
	theme.set_constant(&"outline_size", variation, maxi(TEXT_OUTLINE, floori(float(size) / OUTLINE_RATIO)))


func _panel_variation(theme: Theme, variation: StringName, color: Color) -> void:
	theme.set_type_variation(variation, &"PanelContainer")
	theme.set_stylebox(&"panel", variation, _box(color, 8, Vector2(14, 7), Color.TRANSPARENT, 0, 0))


func _separation(theme: Theme, variation: StringName, base: StringName, pixels: int) -> void:
	theme.set_type_variation(variation, base)
	theme.set_constant(&"separation", variation, pixels)


## Caja con fondo, esquinas biseladas, márgenes (x: lados, y: arriba/abajo) y borde (`bottom` es el
## grosor del borde de abajo, para dar relieve a los botones). Si se ve (no es casi transparente),
## lleva alrededor un contorno negro fino ([constant BOX_RIM]). Con [param rounded], las esquinas son
## redondas de verdad (las monedas).
func _box(
	color: Color, radius: int, margin: Vector2, border: Color, width: int, bottom: int, rounded: bool = false
) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = color
	box.set_corner_radius_all(radius)
	box.corner_detail = ROUND_DETAIL if rounded else CORNER_DETAIL
	if color.a >= 0.3:
		box.shadow_color = OUTLINE
		box.shadow_size = BOX_RIM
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
	theme.set_stylebox(&"panel", &"SlotPanel", _box(Color(SLATE, 0.9), 12, Vector2(14, 10), Color(GOLD, 0.6), 2, 3))
	theme.set_type_variation(&"SlotReel", &"PanelContainer")
	theme.set_stylebox(&"panel", &"SlotReel", _box(SLATE_LIGHT, 8, Vector2(6, 6), GOLD_DARK, 2, 2))
	_label_variation(theme, &"SlotResultLabel", 22, INK)
	_label_variation(theme, &"SlotJackpotLabel", 32, GOLD)
	_add_chests(theme)


## Cofres en el HUD: un panel como el de la tragaperras con una casilla por rareza (su color lo pone
## el panel) y el objeto que sale; debajo de las runas, los objetos que lleva.
func _add_chests(theme: Theme) -> void:
	theme.set_type_variation(&"ChestPanel", &"PanelContainer")
	theme.set_stylebox(&"panel", &"ChestPanel", _box(Color(SLATE, 0.9), 12, Vector2(14, 10), Color(GOLD, 0.6), 2, 3))
	theme.set_type_variation(&"ChestTile", &"Panel")
	theme.set_stylebox(&"panel", &"ChestTile", _box(Color.WHITE, 6, Vector2.ZERO, SLATE, 2, 2))
	_label_variation(theme, &"ChestItemLabel", 26, INK)
	_label_variation(theme, &"ChestEffectLabel", 18, MODIFIED)
	_label_variation(theme, &"ChestDescriptionLabel", 16, MUTED)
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
	_label_variation(theme, &"BossNameLabel", 18, INK)
	_label_variation(theme, &"BossValueLabel", 18, BOSS)
	theme.set_type_variation(&"BossHealthBar", &"ProgressBar")
	theme.set_stylebox(&"background", &"BossHealthBar", _box(Color(SLATE, 0.8), 4, Vector2.ZERO, OUTLINE, 2, 2))
	theme.set_stylebox(&"fill", &"BossHealthBar", _box(BOSS, 4, Vector2.ZERO, Color.TRANSPARENT, 0, 0))
	# El miniboss: lo mismo, más pequeño y en verde.
	_label_variation(theme, &"MiniBossNameLabel", 15, INK)
	_label_variation(theme, &"MiniBossValueLabel", 15, MINI_BOSS)
	theme.set_type_variation(&"MiniBossHealthBar", &"ProgressBar")
	theme.set_stylebox(&"background", &"MiniBossHealthBar", _box(Color(SLATE, 0.8), 3, Vector2.ZERO, OUTLINE, 2, 2))
	theme.set_stylebox(&"fill", &"MiniBossHealthBar", _box(MINI_BOSS, 3, Vector2.ZERO, Color.TRANSPARENT, 0, 0))
	_label_variation(theme, &"BossKeyLabel", 22, INK)
	_label_variation(theme, &"BossKeyReadyLabel", 22, BOSS_KEY)
	_label_variation(theme, &"VictoryLabel", 64, BOSS_KEY)
	# Textos breves (power-ups, mejoras): en la misma columna, por debajo de las barras de los jefes.
	theme.set_type_variation(&"AnnouncementFrame", &"PanelContainer")
	var announcements := StyleBoxEmpty.new()
	announcements.content_margin_top = 24
	theme.set_stylebox(&"panel", &"AnnouncementFrame", announcements)
	_label_variation(theme, &"AnnouncementLabel", 32, INK)
	# Los power-ups con tiempo (Día de paga, modo diablo): su nombre grande; el color lo pone cada uno.
	_label_variation(theme, &"MeterLabel", 28, INK)
