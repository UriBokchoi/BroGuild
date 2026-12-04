class_name RunSetup
extends Node3D
## Elegir personaje y nivel antes de jugar. A la izquierda, una rejilla con los retratos de los
## personajes (con scroll: caben muchos) y, al final, el bro al azar; en el centro, el modelo del que
## se mira; a la derecha, su ficha ([CharacterSheet]).
##
## Al elegir personaje salen los niveles, en una fila de tarjetas: un clic marca uno y enseña sus
## tiers (los que no se han abierto, sin poder elegirlos), lo que se endurecen, su lore y su mejor
## partida, y «Jugar» empieza la partida. Esc o «Volver» retroceden de los niveles a los personajes y
## de ahí al menú.

## Se eligió personaje, nivel y tier (1 en un nivel sin tiers).
signal play_requested(character: CharacterData, level: LevelData, tier: int)
## Se pidió volver al menú principal.
signal back_requested

## Personajes que se pueden elegir, en orden.
@export var characters: Array[CharacterData] = []
## Misiones: los personajes que da una aún sin cumplir salen sin poder elegirse (dicen cuál).
@export var quests: QuestCatalog
## Los tipos de contenido: si un personaje bloqueado se oculta («???», en silueta y sin ficha).
@export var content: ContentCatalog
## Color de la silueta de un personaje oculto (y del bro al azar).
@export var silhouette_color: Color = Color(0.08, 0.08, 0.1)
## Niveles, en orden.
@export var levels: Array[LevelData] = []
## Modelo del personaje que se mira.
@export var model: CharacterModel
## Cámara que lo mira: se corre de lado para que el modelo quede en el hueco libre (entre la rejilla
## y la ficha; con los niveles, a la izquierda del panel).
@export var camera: Camera3D
@export var camera_x_characters: float = 0.0
@export var camera_x_levels: float = 0.0
@export_range(0.0, 2.0, 0.05, "suffix:s") var camera_time: float = 0.3

@export_group("layout")
## Lado de cada casilla de personaje y tamaño de cada tarjeta de nivel (crece si el nombre no cabe).
@export_range(32.0, 256.0, 1.0, "suffix:px") var tile_size: float = 80.0
@export var card_size: Vector2 = Vector2(180.0, 96.0)
## Ancho del panel de la derecha con la ficha del personaje y con los niveles (entonces no está la
## rejilla y hay sitio para que se vean las tarjetas).
@export_range(200.0, 1200.0, 1.0, "suffix:px") var sheet_width: float = 460.0
@export_range(200.0, 1200.0, 1.0, "suffix:px") var levels_width: float = 620.0
## Candado de las casillas bloqueadas y dibujo de la del bro al azar.
@export var lock_icon: Texture2D
@export var random_icon: Texture2D

var _shown: CharacterData
var _chosen: CharacterData
## Nivel marcado (o [code]null[/code]) y su tier marcado.
var _selected: LevelData
var _tier: int = 1
var _tier_group := ButtonGroup.new()
var _camera_tween: Tween

@onready var _side: Control = %Side
@onready var _panel: Control = %Panel
@onready var _grid: GridContainer = %CharacterGrid
@onready var _sheet: CharacterSheet = %Info
@onready var _choose: Button = %Choose
@onready var _level_panel: Control = %LevelPanel
@onready var _level_cards: HBoxContainer = %LevelCards
@onready var _level_info: Control = %LevelInfo
@onready var _level_play: Button = %LevelPlay
@onready var _level_name: Label = %LevelName
@onready var _tier_row: HBoxContainer = %TierRow
@onready var _level_strength: Label = %LevelStrength
@onready var _level_lore: Label = %LevelLore
@onready var _level_record: Label = %LevelRecord
@onready var _chosen_name: Label = %ChosenName


func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	for character: CharacterData in characters:
		_grid.add_child(_character_tile(character))
	_grid.add_child(_random_tile())
	for level: LevelData in levels:
		_level_cards.add_child(_level_card(level))
	_choose.pressed.connect(_on_choose_pressed)
	(%Back as Button).pressed.connect(back)
	(%LevelBack as Button).pressed.connect(back)
	_level_play.pressed.connect(func() -> void: play(_selected))
	var first := RunState.character if RunState.character else characters[0]
	show_character(first)
	_show_levels(false)
	if camera:
		camera.position.x = camera_x_characters
	get_tile(first).grab_focus()


func _unhandled_input(event: InputEvent) -> void:
	if InputActions.is_back(event):
		back()
		get_viewport().set_input_as_handled()


## Muestra a [param character]: su modelo y su ficha. Si aún es secreto ([method is_secret]), en
## silueta, como «???» y con lo que hay que hacer para desbloquearlo.
func show_character(character: CharacterData) -> void:
	if character == null or _chosen:
		return
	_shown = character
	_mark(get_tile(character))
	_choose.disabled = is_locked(character)
	if is_secret(character):
		model.show_silhouette(silhouette_color)
		var quest := quests.quest_for(character)
		var hint := tr(&"CHARACTER_UNLOCK_HINT") % quests.describe(quest, content, Save.profile) if quest else tr(&"QUESTS_SECRET")
		_sheet.show_secret(hint)
		return
	model.dress(character)
	_sheet.show_character(character, _leaderboard().best_with(character.id))


## Muestra el bro al azar: su silueta y lo que hace.
func show_random() -> void:
	if _chosen:
		return
	_shown = null
	_mark(get_tile(null))
	model.show_silhouette(silhouette_color)
	_sheet.show_random()
	_choose.disabled = unlocked_characters().is_empty()


## Elige a uno de los desbloqueados al azar (y pasa a los niveles con él).
func choose_random() -> void:
	var unlocked := unlocked_characters()
	if unlocked.is_empty() or _chosen:
		return
	var pick := unlocked[Rng.stream(Rng.Stream.GAMBLE).randi_range(0, unlocked.size() - 1)]
	show_character(pick)
	choose(pick)


## Los personajes que se pueden elegir ya.
func unlocked_characters() -> Array[CharacterData]:
	return characters.filter(func(character: CharacterData) -> bool: return not is_locked(character))


## ¿Está bloqueado y su tipo se oculta mientras lo esté (los personajes)?
func is_secret(character: CharacterData) -> bool:
	return is_locked(character) and content != null and content.is_secret(character)


## Elige a [param character]: la ficha se cambia por los niveles, sin ninguno marcado. Si está
## bloqueado, no hace nada.
func choose(character: CharacterData) -> void:
	if character == null or is_locked(character):
		return
	show_character(character)
	_chosen = character
	_chosen_name.text = character.name_key
	_chosen_name.add_theme_color_override(&"font_color", character.color)
	_show_levels(true)
	select(null)
	for card: Node in _level_cards.get_children():
		if not (card as Button).disabled:
			(card as Button).grab_focus()
			break


## Marca [param level] (o ninguno, con [code]null[/code]) y saca su ficha debajo. «Jugar» solo se
## puede pulsar con un nivel que ya exista.
func select(level: LevelData) -> void:
	_selected = level
	_level_info.visible = level != null
	_level_play.disabled = level == null or not level.is_available()
	for index: int in _level_cards.get_child_count():
		(_level_cards.get_child(index) as Button).set_pressed_no_signal(level != null and levels[index] == level)
	if level:
		show_level(level)


## Nivel marcado (o [code]null[/code]).
func get_selected() -> LevelData:
	return _selected


## Juega [param level] con el personaje elegido, hasta el tier marcado (si el nivel ya existe).
func play(level: LevelData) -> void:
	if _chosen and level and level.is_available():
		play_requested.emit(_chosen, level, _tier if level == _selected else 1)


## Marca el tier [param tier] del nivel marcado (si está abierto) y dice cuánto más fuertes son sus
## enemigos.
func select_tier(tier: int) -> void:
	if _selected == null or _selected.tiers.is_empty():
		return
	if tier < 1 or tier > _selected.tiers.size() or not Save.is_tier_unlocked(_selected.id, tier):
		return
	_tier = tier
	for index: int in _tier_row.get_child_count():
		(_tier_row.get_child(index) as Button).set_pressed_no_signal(index + 1 == tier)
	# Lo que se endurece cada tier que se juega (el nivel 2 juega los tiers 1 y 2).
	var lines := PackedStringArray()
	for index: int in tier:
		var played := _selected.tiers[index]
		if played.strength_percent() > 0:
			lines.append(tr(&"TIER_STRENGTH") % [index + 1, played.strength_percent()])
	_level_strength.text = "\n".join(lines)
	_level_strength.visible = not lines.is_empty()


## Tier marcado.
func get_tier() -> int:
	return _tier


## Retrocede: de los niveles a los personajes; de ahí, al menú.
func back() -> void:
	if _chosen:
		var chosen := _chosen
		_chosen = null
		_show_levels(false)
		get_tile(chosen).grab_focus()
	else:
		back_requested.emit()


## Personaje que se está mirando ([code]null[/code]: el bro al azar).
func get_shown() -> CharacterData:
	return _shown


## La casilla de [param character] ([code]null[/code]: la del bro al azar).
func get_tile(character: CharacterData) -> CharacterTile:
	for tile: Node in _grid.get_children():
		if (tile as CharacterTile).character == character:
			return tile as CharacterTile
	return null


## ¿Se ven los niveles?
func is_choosing_level() -> bool:
	return _level_panel.visible


## ¿Falta cumplir la misión que da [param character]?
func is_locked(character: CharacterData) -> bool:
	if quests == null:
		return false
	if Save.profile == null:
		Save.load_profile()
	return quests.is_locked(character, Save.profile)


## Muestra la ficha de [param level]: su nombre, sus tiers, su lore y su mejor partida (lo que no
## tenga, no sale). Marca el último tier jugado si está abierto; si no, el 1.
func show_level(level: LevelData) -> void:
	_level_name.text = level.name_key
	_level_lore.text = level.lore_key
	_level_lore.visible = not level.lore_key.is_empty()
	var best := _leaderboard().best_on(level.name_key)
	_level_record.visible = best != null
	if best:
		_level_record.text = tr(&"SELECT_LEVEL_RECORD") % [best.kills, tr(best.character_name_key)]
	for child: Node in _tier_row.get_children():
		_tier_row.remove_child(child)
		child.queue_free()
	_tier = 1
	_tier_row.visible = not level.tiers.is_empty()
	for index: int in level.tiers.size():
		_tier_row.add_child(_tier_button(level, index + 1))
	if not level.tiers.is_empty():
		var last := RunState.tier if RunState.level == level else 1
		select_tier(last if Save.is_tier_unlocked(level.id, last) else 1)


func _show_levels(on: bool) -> void:
	_panel.custom_minimum_size.x = levels_width if on else sheet_width
	_side.visible = not on
	_sheet.visible = not on
	_choose.visible = not on
	_level_panel.visible = on
	if camera:
		if _camera_tween:
			_camera_tween.kill()
		_camera_tween = create_tween()
		_camera_tween.tween_property(camera, ^"position:x", camera_x_levels if on else camera_x_characters, camera_time).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


## Marca [param tile] (la que se mira) y desmarca las demás.
func _mark(tile: CharacterTile) -> void:
	for other: Node in _grid.get_children():
		(other as CharacterTile).set_pressed_no_signal(other == tile)


func _character_tile(character: CharacterData) -> CharacterTile:
	var locked := is_locked(character)
	var tile := CharacterTile.new(character, character.icon, tile_size, locked, is_secret(character), lock_icon)
	tile.mouse_entered.connect(show_character.bind(character))
	tile.focus_entered.connect(show_character.bind(character))
	tile.pressed.connect(choose.bind(character))
	tile.tooltip_text = quests.describe(quests.quest_for(character), content, Save.profile) if locked else tr(character.name_key)
	return tile


func _random_tile() -> CharacterTile:
	var tile := CharacterTile.new(null, random_icon, tile_size)
	tile.mouse_entered.connect(show_random)
	tile.focus_entered.connect(show_random)
	tile.pressed.connect(choose_random)
	tile.tooltip_text = tr(&"SELECT_RANDOM_NAME")
	return tile


## «Elegir»: el que se mira o, con el bro al azar, uno al azar.
func _on_choose_pressed() -> void:
	if _shown:
		choose(_shown)
	else:
		choose_random()


func _level_card(level: LevelData) -> LevelCard:
	var card := LevelCard.new(level, card_size)
	card.pressed.connect(select.bind(level))
	return card


## Botón de un tier: con su número, sin poder pulsarlo si aún no se ha abierto (dice cuál abrirlo).
func _tier_button(level: LevelData, tier: int) -> Button:
	var button := Button.new()
	var unlocked := Save.is_tier_unlocked(level.id, tier)
	button.text = tr(&"TIER_SHORT") % tier
	button.disabled = not unlocked
	button.tooltip_text = String(level.tiers[tier - 1].name_key) if unlocked else tr(&"TIER_LOCKED") % (tier - 1)
	button.theme_type_variation = &"SmallButton"
	button.toggle_mode = true
	button.button_group = _tier_group
	button.pressed.connect(select_tier.bind(tier))
	return button


func _leaderboard() -> Leaderboard:
	if Save.leaderboard == null:
		Save.load_leaderboard()
	return Save.leaderboard
