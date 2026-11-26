extends GutTest
## Misiones en el juego: lo bloqueado no sale al subir de nivel; al acabar una partida que cumple una
## misión, el RunRecorder la apunta en el perfil y los resultados lo dicen; en la selección de
## personaje, el que da una misión sin cumplir sale sin poder elegirse; la pestaña «Misiones» las
## lista con su estado.

const SWORD := preload("res://data/weapons/sword.tres")
const HAMMER := preload("res://data/weapons/hammer.tres")
const AXE := preload("res://data/weapons/axe.tres")
const WARRIOR := preload("res://data/characters/warrior.tres")
const MAGE := preload("res://data/characters/mage.tres")
const PALADIN := preload("res://data/characters/paladin.tres")
const QUESTS := preload("res://data/meta/quests.tres")
const PlayerScene := preload("res://entities/player/player.tscn")
const LevelUpPanelScene := preload("res://ui/menus/level_up/level_up_panel.tscn")
const ResultsScene := preload("res://ui/menus/results/results_panel.tscn")
const SetupScene := preload("res://ui/menus/run_setup/run_setup.tscn")
const QuestsPanelScene := preload("res://ui/menus/quests/quests_panel.tscn")


func before_each() -> void:
	Save.profile = PlayerProfile.new()


func after_each() -> void:
	RunState.locked = []
	Save.profile = PlayerProfile.new()
	Save.save_profile()
	Save.load_leaderboard()
	get_tree().paused = false


func test_locked_weapons_never_show_up_when_leveling() -> void:
	RunState.locked = QUESTS.locked_content(Save.profile)
	var player := PlayerScene.instantiate() as Player
	add_child_autofree(player)
	var panel := LevelUpPanelScene.instantiate() as LevelUpPanel
	add_child_autofree(panel)
	var controller := LevelUpController.new()
	controller.data = preload("res://data/progression/level_up.tres")
	controller.player = player
	controller.panel = panel
	add_child_autofree(controller)
	var offerable := controller.get_offerable()
	assert_false(offerable.has(HAMMER), "el martillo, bloqueado")
	assert_false(offerable.has(AXE), "el hacha, bloqueada")
	assert_true(offerable.has(SWORD))
	player.weapons.add(AXE)
	assert_true(controller.get_offerable().has(AXE), "si ya la lleva, se puede subir")


func test_the_recorder_completes_quests_and_the_results_say_so() -> void:
	var player := PlayerScene.instantiate() as Player
	add_child_autofree(player)
	player.set_character(WARRIOR)
	player.weapons.get_weapon(SWORD).set_level(10)
	var recorder := RunRecorder.new()
	recorder.player = player
	recorder.record_runs = true
	recorder.quests = QUESTS
	add_child_autofree(recorder)
	var results := ResultsScene.instantiate() as ResultsPanel
	results.recorder = recorder
	add_child_autofree(results)
	EventBus.run_won.emit(&"BROSQUE_VICTORY", 60.0, 1.0)
	assert_eq(recorder.completed_quests.size(), 1, "el martillo (el Guerrero no llegó a 30)")
	assert_true(Save.profile.has_completed(&"hammer"))
	assert_false(QUESTS.is_locked(HAMMER, Save.profile))
	results.open_victory(&"BROSQUE_VICTORY")
	assert_eq(results.get_rows().get("RESULTS_UNLOCKED", "") as String, tr(HAMMER.name_key))


func test_locked_characters_cannot_be_chosen() -> void:
	var catalog := QuestCatalog.new()
	var quest := QuestData.new()
	quest.id = &"mage_test"
	quest.description_key = &"QUEST_AXE_DESC"
	quest.rewards = [MAGE]
	catalog.quests = [quest]
	var setup := SetupScene.instantiate() as RunSetup
	setup.quests = catalog
	add_child_autofree(setup)
	assert_true(setup.is_locked(MAGE))
	setup.choose(MAGE)
	assert_false(setup.is_choosing_level(), "no se puede elegir")
	Save.profile.complete_quest(&"mage_test")
	assert_false(setup.is_locked(MAGE))


func test_the_quests_panel_splits_pending_and_completed_with_dates() -> void:
	Save.profile.complete_quest(QUESTS.quests[0].id)
	Save.profile.mark_quests_seen()
	var panel := QuestsPanelScene.instantiate() as QuestsPanel
	add_child_autofree(panel)
	panel.open()
	assert_false(panel.is_showing_done(), "sin nada nuevo, empieza por las pendientes")
	assert_eq(panel.get_notice(), "", "ni aviso")
	var waiting := panel.get_states()
	assert_eq(waiting.size(), QUESTS.quests.size() - 1)
	for state: String in waiting:
		assert_eq(state, tr(&"QUESTS_PENDING"))
	panel.show_tab(true)
	var done := panel.get_states()
	assert_eq(done.size(), 1, "las completadas, aparte")
	assert_true(done[0].begins_with(tr(&"QUESTS_DONE_AT").get_slice("%", 0)), "con su fecha")


func test_the_quests_panel_announces_what_was_just_unlocked() -> void:
	Save.profile.complete_quest(&"hammer")
	Save.profile.complete_quest(&"axe")
	var panel := QuestsPanelScene.instantiate() as QuestsPanel
	add_child_autofree(panel)
	panel.open()
	assert_true(panel.is_showing_done(), "se abre en las completadas")
	assert_true(panel.get_notice().contains(tr(HAMMER.name_key)), "avisa de lo desbloqueado")
	assert_true(panel.get_notice().contains(tr(AXE.name_key)), "de todo, aunque sean varias")
	for state: String in panel.get_states():
		assert_true(state.begins_with(tr(&"QUESTS_NEW").get_slice("%", 0)), "marcadas como nuevas")
	assert_true(Save.profile.unseen_quests.is_empty(), "ya vistas")
	panel.close()
	panel.open()
	assert_eq(panel.get_notice(), "", "la segunda vez, sin aviso")


func test_locked_characters_and_runes_are_secret_but_weapons_are_not() -> void:
	var panel := QuestsPanelScene.instantiate() as QuestsPanel
	add_child_autofree(panel)
	panel.open()
	var texts := panel.get_reward_texts()
	assert_true(texts.has(tr(HAMMER.name_key)), "el martillo (un arma) se ve")
	assert_false(texts.has(tr(PALADIN.name_key)), "el Paladín, no")
	assert_true(texts.has(tr(&"QUESTS_SECRET")), "sale como ???")
	var setup := SetupScene.instantiate() as RunSetup
	add_child_autofree(setup)
	assert_true(setup.is_secret(PALADIN))
	setup.show_character(PALADIN)
	assert_eq((setup.get_node(^"%CharacterName") as Label).text, tr(&"QUESTS_SECRET"), "en la selección, también")
	assert_false(setup.is_secret(MAGE), "uno abierto, no")
