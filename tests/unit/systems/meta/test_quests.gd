extends GutTest
## QuestData y QuestCatalog: una partida cumple una misión si lleva su arma al nivel pedido, con su
## personaje, llega a su nivel y gana (si lo pide). Lo que da una misión sin cumplir está bloqueado;
## al cumplirla, se abre. El perfil guarda las cumplidas. Las de data/meta/quests.tres son las pedidas.

const SWORD := preload("res://data/weapons/sword.tres")
const HAMMER := preload("res://data/weapons/hammer.tres")
const AXE := preload("res://data/weapons/axe.tres")
const STAFF := preload("res://data/weapons/staff.tres")
const WARRIOR := preload("res://data/characters/warrior.tres")
const MAGE := preload("res://data/characters/mage.tres")
const WARLOCK := preload("res://data/characters/warlock.tres")
const EVIL_EYE := preload("res://data/weapons/evil_eye.tres")
const QUESTS := preload("res://data/meta/quests.tres")


func _record(character: CharacterData, sword_level: int, player_level: int, won: bool) -> RunRecord:
	var record := RunRecord.new()
	record.character_id = character.id
	if sword_level > 0:
		record.weapons["sword"] = sword_level
	record.player_level = player_level
	record.won = won
	return record


func test_the_hammer_needs_the_sword_at_10_and_a_win() -> void:
	var quest := QUESTS.quest_for(HAMMER)
	assert_not_null(quest)
	assert_false(quest.is_met_by(_record(WARRIOR, 10, 20, false)), "sin ganar")
	assert_false(quest.is_met_by(_record(WARRIOR, 9, 20, true)), "espada a 9")
	assert_true(quest.is_met_by(_record(WARRIOR, 10, 20, true)))
	assert_true(quest.is_met_by(_record(MAGE, 12, 20, true)), "con cualquier personaje")


func test_the_axe_needs_the_warrior_at_30() -> void:
	var quest := QUESTS.quest_for(AXE)
	assert_not_null(quest)
	assert_false(quest.is_met_by(_record(WARRIOR, 0, 29, true)))
	assert_false(quest.is_met_by(_record(MAGE, 0, 35, true)), "con otro personaje")
	assert_true(quest.is_met_by(_record(WARRIOR, 0, 30, false)), "sin ganar también")


func test_the_starting_weapons_are_open() -> void:
	var profile := PlayerProfile.new()
	for weapon: WeaponData in [SWORD, STAFF, preload("res://data/weapons/dagger.tres")]:
		assert_false(QUESTS.is_locked(weapon, profile), "%s abierta" % weapon.id)
	assert_true(QUESTS.is_locked(HAMMER, profile))
	assert_true(QUESTS.is_locked(AXE, profile))
	var rewards := 0
	for quest: QuestData in QUESTS.quests:
		rewards += quest.rewards.size()
	assert_eq(QUESTS.locked_content(profile).size(), rewards, "todo lo que dan las misiones")


func test_completing_a_quest_unlocks_its_reward() -> void:
	var profile := PlayerProfile.new()
	var met := QUESTS.newly_met(_record(WARRIOR, 10, 30, true), profile)
	assert_eq(met.size(), 2, "martillo y hacha a la vez")
	for quest: QuestData in met:
		profile.complete_quest(quest.id)
	assert_false(QUESTS.is_locked(HAMMER, profile))
	assert_eq(QUESTS.newly_met(_record(WARRIOR, 10, 30, true), profile).size(), 0, "una sola vez")


func test_the_profile_keeps_the_completed_quests() -> void:
	var profile := PlayerProfile.new()
	assert_true(profile.complete_quest(&"hammer"))
	assert_false(profile.complete_quest(&"hammer"), "ya estaba")
	var config := ConfigFile.new()
	profile.write_to(config)
	var loaded := PlayerProfile.new()
	loaded.read_from(config)
	assert_true(loaded.has_completed(&"hammer"))
	assert_false(loaded.has_completed(&"axe"))


func test_the_profile_keeps_when_each_quest_was_completed() -> void:
	var profile := PlayerProfile.new()
	profile.complete_quest(&"hammer", 1700000000.0)
	profile.complete_quest(&"axe")
	assert_eq(profile.completed_at(&"hammer"), 1700000000.0)
	assert_gt(profile.completed_at(&"axe"), 1700000000.0, "sin fecha, ahora")
	assert_eq(profile.completed_at(&"warlock"), 0.0)
	var config := ConfigFile.new()
	profile.write_to(config)
	var loaded := PlayerProfile.new()
	loaded.read_from(config)
	assert_eq(loaded.completed_at(&"hammer"), 1700000000.0)


func test_the_keen_eye_rune_needs_2500_kills_in_one_run() -> void:
	var rune := preload("res://data/runes/keen_eye.tres")
	var quest := QUESTS.quest_for(rune)
	assert_not_null(quest)
	var record := _record(MAGE, 0, 10, false)
	record.kills = 2499
	assert_false(quest.is_met_by(record))
	record.kills = 2500
	assert_true(quest.is_met_by(record), "con cualquier personaje y sin ganar")


func test_the_evil_eye_needs_3000_kills_with_the_warlock_in_one_run() -> void:
	var quest := QUESTS.quest_for(EVIL_EYE)
	assert_not_null(quest)
	if quest == null:
		return
	var record := _record(WARLOCK, 0, 10, false)
	record.kills = 2999
	assert_false(quest.is_met_by(record))
	record.kills = 3000
	assert_true(quest.is_met_by(record), "sin ganar")
	record.character_id = MAGE.id
	assert_false(quest.is_met_by(record), "con otro personaje, no")


func test_the_new_characters_have_their_quests() -> void:
	var paladin := QUESTS.quest_for(preload("res://data/characters/paladin.tres"))
	var barbarian := QUESTS.quest_for(preload("res://data/characters/barbarian.tres"))
	var warlock := QUESTS.quest_for(preload("res://data/characters/warlock.tres"))
	assert_eq(paladin.item, HAMMER)
	assert_true(paladin.needs_win)
	assert_eq(barbarian.item, AXE)
	assert_eq(warlock.character, MAGE)
	assert_eq(warlock.player_level, 30)
	assert_false(warlock.unlocks(EVIL_EYE), "su arma, aparte")
	var bloodlust := QUESTS.quest_for(preload("res://data/runes/bloodlust.tres"))
	assert_eq(bloodlust.character, preload("res://data/characters/barbarian.tres"))
	assert_eq(bloodlust.player_level, 50)


func test_the_profile_remembers_which_completed_quests_are_unseen() -> void:
	var profile := PlayerProfile.new()
	profile.complete_quest(&"hammer")
	profile.complete_quest(&"axe")
	assert_true(profile.is_unseen(&"hammer"))
	var config := ConfigFile.new()
	profile.write_to(config)
	var loaded := PlayerProfile.new()
	loaded.read_from(config)
	assert_eq(loaded.unseen_quests.size(), 2, "varias a la vez")
	loaded.mark_quests_seen()
	assert_false(loaded.is_unseen(&"hammer"))


func test_descriptions_take_their_numbers_and_names_from_the_quest() -> void:
	var hammer := QUESTS.quest_for(HAMMER)
	var text := hammer.describe()
	assert_true(text.contains(str(hammer.item_level)), "el nivel del arma, de la misión")
	assert_true(text.contains(tr(SWORD.name_key)), "el nombre del arma, de su recurso")
	assert_false(text.contains("{"), "sin huecos por rellenar")
	for quest: QuestData in QUESTS.quests:
		assert_false(quest.describe().contains("{"), "%s: hueco sin rellenar" % quest.id)


func test_a_secret_name_shows_as_question_marks_until_unlocked() -> void:
	var content := preload("res://data/content.tres") as ContentCatalog
	var barbarian := preload("res://data/characters/barbarian.tres") as CharacterData
	var bloodlust: QuestData
	for quest: QuestData in QUESTS.quests:
		if quest.character == barbarian:
			bloodlust = quest
	assert_not_null(bloodlust, "hay una misión con el Bárbaro")
	if bloodlust == null:
		return
	var profile := PlayerProfile.new()
	var text := QUESTS.describe(bloodlust, content, profile)
	assert_false(text.contains(tr(barbarian.name_key)), "con el Bárbaro bloqueado, no se dice")
	assert_true(text.contains(tr(&"QUESTS_SECRET")))
	profile.complete_quest(QUESTS.quest_for(barbarian).id, 0.0)
	assert_true(QUESTS.describe(bloodlust, content, profile).contains(tr(barbarian.name_key)), "desbloqueado, sí")
