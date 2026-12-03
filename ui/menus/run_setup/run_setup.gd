class_name RunSetup
extends Node3D
## Elegir personaje y nivel antes de jugar. A la izquierda, los personajes; en el centro, el modelo
## del que se mira; a la derecha, su ficha.
##
## Al elegir personaje salen los niveles: un clic marca uno y enseña sus tiers (los que no se han
## abierto, sin poder elegirlos), el objetivo del tier marcado y su lore, y «Jugar» empieza la
## partida. Esc o «Volver» retroceden de los niveles a los personajes y de ahí al menú.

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
## Color de la silueta de un personaje oculto y de su nombre («???»).
@export var silhouette_color: Color = Color(0.08, 0.08, 0.1)
@export var secret_name_color: Color = Color(0.55, 0.55, 0.6)
## Niveles, en orden.
@export var levels: Array[LevelData] = []
## Modelo del personaje que se mira.
@export var model: CharacterModel

var _shown: CharacterData
var _chosen: CharacterData
## Nivel marcado (o [code]null[/code]) y su tier marcado.
var _selected: LevelData
var _tier: int = 1
var _level_group := ButtonGroup.new()
var _tier_group := ButtonGroup.new()

@onready var _side: Control = %Side
@onready var _character_list: VBoxContainer = %CharacterList
@onready var _info: Control = %Info
@onready var _level_panel: Control = %LevelPanel
@onready var _level_list: VBoxContainer = %LevelList
@onready var _level_info: Control = %LevelInfo
@onready var _level_play: Button = %LevelPlay
@onready var _level_name: Label = %LevelName
@onready var _tier_row: HBoxContainer = %TierRow
@onready var _level_strength: Label = %LevelStrength
@onready var _level_lore: Label = %LevelLore
@onready var _name: Label = %CharacterName
@onready var _description: Label = %CharacterDescription
@onready var _stats: VBoxContainer = %CharacterStats
@onready var _weapon_icon: TextureRect = %WeaponIcon
@onready var _weapon_name: Label = %WeaponName
@onready var _passive_name: Label = %PassiveName
@onready var _passive_description: Label = %PassiveDescription
@onready var _ability_header: Label = %AbilityHeader
@onready var _ability_row: Control = %AbilityRow
@onready var _ability_icon: TextureRect = %AbilityIcon
@onready var _ability_name: Label = %AbilityName
@onready var _ability_description: Label = %AbilityDescription


func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	for character: CharacterData in characters:
		_character_list.add_child(_character_button(character))
	for level: LevelData in levels:
		_level_list.add_child(_level_button(level))
	(%Choose as Button).pressed.connect(func() -> void: choose(_shown))
	(%Back as Button).pressed.connect(back)
	(%LevelBack as Button).pressed.connect(back)
	_level_play.pressed.connect(func() -> void: play(_selected))
	var first := RunState.character if RunState.character else characters[0]
	show_character(first)
	_show_levels(false)
	(_character_list.get_child(characters.find(first)) as Button).grab_focus()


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
	for child: Node in _stats.get_children():
		_stats.remove_child(child)
		child.queue_free()
	(%Choose as Button).disabled = is_locked(character)
	if is_secret(character):
		_show_secret(character)
		return
	model.dress(character)
	_name.text = character.name_key
	_name.add_theme_color_override(&"font_color", character.color)
	_description.text = character.description_key
	for modifier: StatModifier in character.stat_modifiers:
		_stats.add_child(_line(ModifierFormat.describe(modifier), &"StatModifiedLabel"))
	var weapon := character.starting_weapon
	_weapon_icon.texture = weapon.icon if weapon else null
	_weapon_name.text = weapon.name_key if weapon else &""
	_passive_name.text = character.passive_name_key
	_passive_description.text = character.passive_description_key
	_show_ability(character)


## Su habilidad, con la tecla que la lanza (sin habilidad, nada).
func _show_ability(character: CharacterData) -> void:
	var has_ability := character != null and character.ability != null
	for part: Control in [_ability_header, _ability_row, _ability_description]:
		part.visible = has_ability
	if not has_ability:
		return
	_ability_header.text = tr(&"SELECT_ABILITY") % KeyBindings.label(InputActions.ABILITY)
	_ability_icon.texture = character.ability_icon
	_ability_name.text = character.ability_name_key
	_ability_description.text = character.ability_description_key


## ¿Está bloqueado y su tipo se oculta mientras lo esté (los personajes)?
func is_secret(character: CharacterData) -> bool:
	return is_locked(character) and content != null and content.is_secret(character)


func _show_secret(character: CharacterData) -> void:
	model.show_silhouette(silhouette_color)
	var secret := tr(&"QUESTS_SECRET")
	_name.text = secret
	_name.add_theme_color_override(&"font_color", secret_name_color)
	var quest := quests.quest_for(character)
	_description.text = tr(&"CHARACTER_UNLOCK_HINT") % quests.describe(quest, content, Save.profile) if quest else secret
	_weapon_icon.texture = null
	_weapon_name.text = secret
	_passive_name.text = secret
	_passive_description.text = ""
	_show_ability(null)


## Elige a [param character]: la ficha se cambia por la lista de niveles, sin ninguno marcado. Si
## está bloqueado, no hace nada.
func choose(character: CharacterData) -> void:
	if is_locked(character):
		return
	show_character(character)
	_chosen = character
	_show_levels(true)
	select(null)
	if _level_list.get_child_count() > 0:
		(_level_list.get_child(0) as Button).grab_focus()


## Marca [param level] (o ninguno, con [code]null[/code]) y saca su ficha debajo. «Jugar» solo se
## puede pulsar con un nivel que ya exista.
func select(level: LevelData) -> void:
	_selected = level
	_level_info.visible = level != null
	_level_play.disabled = level == null or not level.is_available()
	for index: int in _level_list.get_child_count():
		(_level_list.get_child(index) as Button).set_pressed_no_signal(level != null and levels[index] == level)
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
		_chosen = null
		_show_levels(false)
	else:
		back_requested.emit()


## Personaje que se está mirando.
func get_shown() -> CharacterData:
	return _shown


## ¿Se ve la lista de niveles?
func is_choosing_level() -> bool:
	return _level_panel.visible


func _show_levels(on: bool) -> void:
	_side.visible = not on
	_info.visible = not on
	_level_panel.visible = on


func _character_button(character: CharacterData) -> Button:
	var button := Button.new()
	button.text = character.name_key
	button.mouse_entered.connect(show_character.bind(character))
	button.focus_entered.connect(show_character.bind(character))
	button.pressed.connect(choose.bind(character))
	if is_locked(character):
		button.disabled = true
		button.text = tr(&"CHARACTER_LOCKED") if is_secret(character) else tr(character.name_key)
		button.tooltip_text = quests.describe(quests.quest_for(character), content, Save.profile)
	return button


## ¿Falta cumplir la misión que da [param character]?
func is_locked(character: CharacterData) -> bool:
	if quests == null:
		return false
	if Save.profile == null:
		Save.load_profile()
	return quests.is_locked(character, Save.profile)


## Muestra la ficha de [param level]: su nombre, sus tiers y su lore (lo que no tenga,
## no sale). Marca el último tier jugado si está abierto; si no, el 1.
func show_level(level: LevelData) -> void:
	_level_name.text = level.name_key
	_level_lore.text = level.lore_key
	_level_lore.visible = not level.lore_key.is_empty()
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


func _level_button(level: LevelData) -> Button:
	var button := Button.new()
	button.text = String(level.name_key) if level.is_available() else tr(&"LEVEL_COMING_SOON") % tr(level.name_key)
	button.disabled = not level.is_available()
	# Botones bajos: así la lista, la ficha y «Jugar» caben juntos. Se queda hundido el marcado (uno
	# solo a la vez).
	button.theme_type_variation = &"SmallButton"
	button.toggle_mode = true
	button.button_group = _level_group
	button.pressed.connect(select.bind(level))
	return button


func _line(text_value: String, variation: StringName) -> Label:
	var label := Label.new()
	label.text = text_value
	label.theme_type_variation = variation
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return label
