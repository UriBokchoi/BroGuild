class_name CharacterSheet
extends VBoxContainer
## La ficha del personaje en la selección: nombre (de su color), descripción, sus diferencias de
## stats, arma, pasiva, habilidad y su mejor partida en los récords. Un personaje secreto sale como
## «???» con lo que hay que hacer para desbloquearlo; el bro al azar, con lo suyo.

## Color del nombre de un personaje secreto («???») y del bro al azar.
@export var secret_name_color: Color = Color(0.55, 0.55, 0.6)

@onready var _name: Label = %CharacterName
@onready var _description: Label = %CharacterDescription
@onready var _stats_header: Control = %StatsHeader
@onready var _stats: VBoxContainer = %CharacterStats
@onready var _weapon_header: Control = %WeaponHeader
@onready var _weapon_row: Control = %WeaponRow
@onready var _weapon_icon: TextureRect = %WeaponIcon
@onready var _weapon_name: Label = %WeaponName
@onready var _passive_header: Control = %PassiveHeader
@onready var _passive_name: Label = %PassiveName
@onready var _passive_description: Label = %PassiveDescription
@onready var _ability_header: Label = %AbilityHeader
@onready var _ability_row: Control = %AbilityRow
@onready var _ability_icon: TextureRect = %AbilityIcon
@onready var _ability_name: Label = %AbilityName
@onready var _ability_description: Label = %AbilityDescription
@onready var _record: Label = %CharacterRecord


## Enseña a [param character], con su mejor partida [param best] (o ninguna).
func show_character(character: CharacterData, best: RunRecord) -> void:
	_clear_stats()
	_set_details_visible(true)
	_name.text = character.name_key
	_name.add_theme_color_override(&"font_color", character.color)
	_description.text = character.description_key
	for modifier: StatModifier in character.stat_modifiers:
		_stats.add_child(_line(ModifierFormat.describe(modifier)))
	var weapon := character.starting_weapon
	_weapon_icon.texture = weapon.icon if weapon else null
	_weapon_name.text = weapon.name_key if weapon else &""
	_passive_name.text = character.passive_name_key
	_passive_description.text = character.passive_description_key
	_show_ability(character)
	_record.visible = best != null
	if best:
		_record.text = tr(&"SELECT_CHARACTER_RECORD") % [best.kills, tr(best.level_name_key)]


## Un personaje secreto: «???» y [param hint] (lo que hay que hacer para desbloquearlo).
func show_secret(hint: String) -> void:
	_show_plain(tr(&"QUESTS_SECRET"), hint)


## El bro al azar: elige a uno de los desbloqueados.
func show_random() -> void:
	_show_plain(tr(&"SELECT_RANDOM_NAME"), tr(&"SELECT_RANDOM_DESCRIPTION"))


func _show_plain(title: String, description: String) -> void:
	_clear_stats()
	_set_details_visible(false)
	_name.text = title
	_name.add_theme_color_override(&"font_color", secret_name_color)
	_description.text = description


## Su habilidad, con la tecla que la lanza (sin habilidad, nada).
func _show_ability(character: CharacterData) -> void:
	var has_ability := character.ability != null
	for part: Control in [_ability_header, _ability_row, _ability_description]:
		part.visible = has_ability
	if not has_ability:
		return
	_ability_header.text = tr(&"SELECT_ABILITY") % KeyBindings.label(InputActions.ABILITY)
	_ability_icon.texture = character.ability_icon
	_ability_name.text = character.ability_name_key
	_ability_description.text = character.ability_description_key


## Lo que solo tiene un personaje que se ve (stats, arma, pasiva, habilidad y récord).
func _set_details_visible(shown: bool) -> void:
	for part: Control in [_stats_header, _stats, _weapon_header, _weapon_row, _passive_header,
			_passive_name, _passive_description, _ability_header, _ability_row, _ability_description, _record]:
		part.visible = shown


func _clear_stats() -> void:
	for child: Node in _stats.get_children():
		_stats.remove_child(child)
		child.queue_free()


func _line(text_value: String) -> Label:
	var label := Label.new()
	label.text = text_value
	label.theme_type_variation = &"StatModifiedLabel"
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return label
