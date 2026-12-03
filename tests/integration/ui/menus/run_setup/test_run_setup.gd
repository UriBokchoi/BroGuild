extends GutTest
## Selección de personaje y nivel: una casilla por personaje (las bloqueadas, apagadas) y la del bro
## al azar; al mirar uno, el modelo y la ficha son suyos, con su mejor partida; el bro al azar elige a
## uno de los desbloqueados. Al elegir, salen los niveles en tarjetas (los que aún no existen,
## apagados), con el panel más ancho, y elegir uno pide jugar con ese personaje; «Volver» retrocede de
## los niveles a los personajes y de ahí al menú.

const SetupScene := preload("res://ui/menus/run_setup/run_setup.tscn")
const MAGE := preload("res://data/characters/mage.tres")
const ROGUE := preload("res://data/characters/rogue.tres")
const BROSQUE := preload("res://data/levels/brosque.tres")
const DUNGEON := preload("res://data/levels/dungeon.tres")
const PALADIN := preload("res://data/characters/paladin.tres")

var _setup: RunSetup
var _played: Array = []


func before_each() -> void:
	RunState.character = null
	_played.clear()
	_setup = SetupScene.instantiate() as RunSetup
	add_child_autofree(_setup)
	_setup.play_requested.connect(func(character: CharacterData, level: LevelData, tier: int) -> void: _played.append([character, level, tier]))


func after_each() -> void:
	RunState.character = null


func test_a_tile_per_character_and_the_random_one_last() -> void:
	var tiles := (_setup.get_node(^"%CharacterGrid") as Node).get_children()
	assert_eq(tiles.size(), _setup.characters.size() + 1)
	for index: int in _setup.characters.size():
		assert_same((tiles[index] as CharacterTile).character, _setup.characters[index])
		assert_eq((tiles[index] as CharacterTile).disabled, _setup.is_locked(_setup.characters[index]), "las bloqueadas, apagadas")
	assert_true((tiles[-1] as CharacterTile).is_random())


func test_the_random_bro_picks_an_unlocked_one() -> void:
	_setup.show_random()
	assert_null(_setup.get_shown())
	assert_eq((_setup.get_node(^"%CharacterName") as Label).text, tr(&"SELECT_RANDOM_NAME"))
	assert_true(_setup.get_tile(null).button_pressed, "su casilla, marcada")
	(_setup.get_node(^"%Choose") as Button).pressed.emit()
	assert_true(_setup.is_choosing_level())
	_setup.play(BROSQUE)
	assert_eq(_played.size(), 1)
	var picked: CharacterData = _played[0][0]
	assert_true(_setup.characters.has(picked))
	assert_false(_setup.is_locked(picked))


func test_the_sheets_show_the_best_runs() -> void:
	var saved := Save.leaderboard
	Save.leaderboard = Leaderboard.new(10)
	var record := RunRecord.new()
	record.character_id = MAGE.id
	record.character_name_key = MAGE.name_key
	record.level_name_key = BROSQUE.name_key
	record.kills = 812
	Save.leaderboard.add(record)
	_setup.show_character(MAGE)
	var character_record := _setup.get_node(^"%CharacterRecord") as Label
	assert_true(character_record.visible)
	assert_string_contains(character_record.text, "812")
	_setup.show_character(ROGUE)
	assert_false(character_record.visible, "sin partidas, nada")
	_setup.choose(MAGE)
	_setup.select(BROSQUE)
	var level_record := _setup.get_node(^"%LevelRecord") as Label
	assert_true(level_record.visible)
	assert_string_contains(level_record.text, tr(MAGE.name_key))
	Save.leaderboard = saved


func test_the_panel_widens_for_the_levels() -> void:
	var panel := _setup.get_node(^"%Panel") as Control
	assert_eq(panel.custom_minimum_size.x, _setup.sheet_width)
	_setup.choose(MAGE)
	assert_eq(panel.custom_minimum_size.x, _setup.levels_width)
	_setup.back()
	assert_eq(panel.custom_minimum_size.x, _setup.sheet_width)


func test_looking_at_a_character_shows_its_model_and_sheet() -> void:
	_setup.show_character(MAGE)
	assert_same(_setup.get_shown(), MAGE)
	assert_eq(_setup.model.get_color(), MAGE.color)
	assert_eq((_setup.get_node(^"%CharacterName") as Label).text, String(MAGE.name_key))
	assert_eq((_setup.get_node(^"%WeaponName") as Label).text, String(MAGE.starting_weapon.name_key))
	assert_eq((_setup.get_node(^"%PassiveName") as Label).text, String(MAGE.passive_name_key))
	assert_eq((_setup.get_node(^"%CharacterStats") as Node).get_child_count(), MAGE.stat_modifiers.size())


func test_choosing_shows_the_levels_and_a_level_starts_the_run() -> void:
	_setup.choose(ROGUE)
	assert_true(_setup.is_choosing_level())
	_setup.play(DUNGEON)
	assert_eq(_played.size(), 0, "la Mazmorra aún no existe")
	_setup.play(BROSQUE)
	assert_eq(_played, [[ROGUE, BROSQUE, 1]])


func test_a_click_marks_the_level_and_play_starts_it() -> void:
	_setup.choose(ROGUE)
	var info := _setup.get_node(^"%LevelInfo") as Control
	var play := _setup.get_node(^"%LevelPlay") as Button
	assert_false(info.visible, "sin nivel marcado, sin ficha")
	assert_true(play.disabled)
	var button := _setup.get_node(^"%LevelCards").get_child(_setup.levels.find(BROSQUE)) as Button
	button.pressed.emit()
	assert_same(_setup.get_selected(), BROSQUE)
	assert_true(button.button_pressed, "se queda marcado")
	assert_true(info.visible, "su ficha, debajo")
	assert_eq((_setup.get_node(^"%LevelName") as Label).text, String(BROSQUE.name_key))
	assert_eq(_played.size(), 0, "el clic no empieza la partida")
	assert_false(play.disabled)
	play.pressed.emit()
	assert_eq(_played, [[ROGUE, BROSQUE, 1]])


func test_play_sits_above_back() -> void:
	var panel := _setup.get_node(^"%LevelPanel") as Node
	var play := _setup.get_node(^"%LevelPlay") as Node
	var back := _setup.get_node(^"%LevelBack") as Node
	var info := _setup.get_node(^"%LevelInfo") as Node
	assert_eq(play.get_parent(), panel)
	assert_lt(info.get_index(), play.get_index(), "la ficha, encima de «Jugar»")
	assert_eq(play.get_index() + 1, back.get_index(), "«Jugar» justo encima de «Volver»")


func test_going_back_and_in_again_forgets_the_level() -> void:
	_setup.choose(ROGUE)
	_setup.select(BROSQUE)
	_setup.back()
	_setup.choose(MAGE)
	assert_null(_setup.get_selected())
	assert_true((_setup.get_node(^"%LevelPlay") as Button).disabled)


func test_levels_that_do_not_exist_yet_are_disabled() -> void:
	var buttons := (_setup.get_node(^"%LevelCards") as Node).get_children()
	for index: int in buttons.size():
		assert_eq((buttons[index] as Button).disabled, not _setup.levels[index].is_available())


func test_back_goes_from_levels_to_characters_to_the_menu() -> void:
	watch_signals(_setup)
	_setup.choose(MAGE)
	_setup.back()
	assert_false(_setup.is_choosing_level())
	assert_signal_not_emitted(_setup, "back_requested")
	_setup.back()
	assert_signal_emitted(_setup, "back_requested")


func test_while_choosing_a_level_the_character_list_hides() -> void:
	var side := _setup.get_node(^"%Side") as Control
	assert_true(side.visible)
	_setup.choose(MAGE)
	assert_false(side.visible, "un solo «Volver», el de los niveles")
	_setup.back()
	assert_true(side.visible)


func test_a_level_with_tiers_only_lets_you_choose_the_open_ones() -> void:
	var saved := Save.progress
	Save.progress = LevelProgress.new()
	_setup.choose(ROGUE)
	_setup.select(BROSQUE)
	var row := _setup.get_node(^"%TierRow") as HBoxContainer
	assert_eq(row.get_child_count(), BROSQUE.tiers.size())
	assert_false((row.get_child(0) as Button).disabled)
	assert_true((row.get_child(1) as Button).disabled, "el 2, cerrado hasta superar el 1")
	_setup.select_tier(2)
	assert_eq(_setup.get_tier(), 1, "uno cerrado no se elige")
	Save.progress.complete(&"brosque", 1)
	_setup.select(BROSQUE)
	_setup.select_tier(2)
	assert_eq(_setup.get_tier(), 2)
	var strength := _setup.get_node(^"%LevelStrength") as Label
	assert_true(strength.visible, "dice cuánto más fuertes son")
	assert_true(strength.text.contains("35"), "el tier 2, un 35 %")
	assert_eq(strength.text.count("\n"), 0, "el nivel 2 solo endurece su tier 2")
	_setup.play(BROSQUE)
	assert_eq(_played, [[ROGUE, BROSQUE, 2]])
	Save.progress = saved
