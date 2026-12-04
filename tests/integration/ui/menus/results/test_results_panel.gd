extends GutTest
## Pantalla de resultados: al morir el jugador y tras su espera, pausa y muestra lo apuntado por el
## RunRecorder bajo una frase de muerte al azar, con el foco en «Reintentar» (que lleva su tecla);
## Esc no la cierra. Al ganar (cruzar el portal del jefe), tras su espera, la victoria con su premio
## por rapidez; morir después no la cambia. Si la partida entró en los récords, su puesto.
## Reintentar y Salir van por el flujo del juego (RunFlow). Lo desbloqueado sale en un aviso encima,
## que se cierra (también con la tecla de reintentar) sin cerrar los resultados.

const PanelScene := preload("res://ui/menus/results/results_panel.tscn")

var _recorder: RunRecorder
var _panel: ResultsPanel


func before_each() -> void:
	_recorder = RunRecorder.new()
	add_child_autofree(_recorder)
	_panel = PanelScene.instantiate() as ResultsPanel
	_panel.recorder = _recorder
	_panel.delay = 0.1
	add_child_autofree(_panel)


func after_each() -> void:
	# Nunca dejar el árbol en pausa: GUT se quedaría parado.
	get_tree().paused = false


func test_hidden_while_alive() -> void:
	assert_false(_panel.is_open())


func test_opens_after_the_player_dies() -> void:
	EventBus.player_died.emit()
	assert_false(_panel.is_open(), "espera un momento")
	# Temporizador que corre en pausa: el panel pausa el árbol al abrirse y GUT esperaría para siempre.
	await get_tree().create_timer(0.3, true).timeout
	assert_true(_panel.is_open())
	assert_true(get_tree().paused)


func test_shows_what_the_recorder_saw() -> void:
	_recorder.stats.seconds = 125.0
	_recorder.stats.level = 12
	_recorder.stats.kills = 340
	_recorder.stats.elite_kills = 4
	_recorder.stats.gold_earned = 57.6
	_recorder.stats.damage_dealt = 9876.5
	_panel.open()
	var rows := _panel.get_rows()
	assert_eq(rows["RESULTS_TIME"], "2:05")
	assert_eq(rows["RESULTS_LEVEL"], "12")
	assert_eq(rows["RESULTS_KILLS"], "340")
	assert_eq(rows["RESULTS_ELITE_KILLS"], "4")
	assert_eq(rows["RESULTS_GOLD"], "57")
	assert_eq(rows["RESULTS_DAMAGE"], "9876")
	assert_false(rows.has("RESULTS_RECORD_PLACE"), "sin puesto en los récords, no sale")


func test_shows_the_records_place() -> void:
	_recorder.place = 2
	_panel.open()
	assert_eq(_panel.get_rows()["RESULTS_RECORD_PLACE"], tr(&"RESULTS_RECORD_PLACE_VALUE") % 3)


func test_retry_has_focus_and_shows_its_key() -> void:
	_panel.open()
	var retry := _panel.get_node(^"%Retry") as Button
	assert_true(retry.has_focus())
	assert_string_contains(retry.text, KeyBindings.label(InputActions.RETRY))


func test_escape_does_not_close_it() -> void:
	_panel.open()
	var escape := InputEventAction.new()
	escape.action = InputActions.PAUSE
	escape.pressed = true
	_panel._input(escape)
	assert_true(_panel.is_open())


func test_shows_a_random_death_line() -> void:
	assert_gt(_panel.death_lines.size(), 1, "varias frases")
	var seen: Dictionary[String, bool] = {}
	for _death: int in 30:
		_panel.open()
		var title := (_panel.get_node(^"%Title") as Label).text
		assert_has(_panel.death_lines, StringName(title), "una de su lista")
		seen[title] = true
	assert_gt(seen.size(), 1, "no siempre la misma")


func test_every_death_line_is_translated() -> void:
	for line: StringName in _panel.death_lines:
		assert_ne(TranslationServer.translate(line), line, "«%s» sin traducir" % line)


func test_retry_and_quit_go_through_the_game_flow() -> void:
	var asked: Array[StringName] = []
	var on_retry := func() -> void: asked.append(&"retry")
	var on_menu := func() -> void: asked.append(&"menu")
	EventBus.retry_requested.connect(on_retry)
	EventBus.main_menu_requested.connect(on_menu)
	(_panel.get_node(^"%Retry") as Button).pressed.emit()
	(_panel.get_node(^"%Quit") as Button).pressed.emit()
	EventBus.retry_requested.disconnect(on_retry)
	EventBus.main_menu_requested.disconnect(on_menu)
	assert_eq(asked, [&"retry", &"menu"] as Array[StringName])


func test_winning_shows_the_victory() -> void:
	_panel.victory_delay = 0.1
	EventBus.run_won.emit(&"BROSQUE_VICTORY", 90.0, 2.5)
	assert_false(_panel.is_open(), "espera a ver caer al jefe")
	# Temporizador que corre en pausa: el panel pausa el árbol al abrirse.
	await get_tree().create_timer(0.3, true).timeout
	assert_true(_panel.is_victory())
	assert_eq((_panel.get_node(^"%Title") as Label).text, "BROSQUE_VICTORY")
	assert_eq(_panel.get_rows()["RESULTS_BOSS_BONUS"], tr(&"RESULTS_BOSS_BONUS_VALUE") % StatFormat.number(2.5))
	EventBus.player_died.emit()
	# Sin pausa, para que una muerte (si contara) abriera sus resultados.
	get_tree().paused = false
	await get_tree().create_timer(_panel.delay + 0.2, true).timeout
	assert_true(_panel.is_victory(), "morir después no la cambia")


func test_a_death_has_no_boss_bonus() -> void:
	_panel.open()
	assert_false(_panel.is_victory())
	assert_false(_panel.get_rows().has("RESULTS_BOSS_BONUS"))


func test_nothing_unlocked_means_no_popup() -> void:
	_panel.open()
	assert_false(_panel.get_unlock_popup().visible)


func test_what_was_unlocked_pops_up_over_the_results() -> void:
	var quests := preload("res://data/meta/quests.tres") as QuestCatalog
	var quest := quests.quests[0]
	_recorder.completed_quests.append(quest)
	watch_signals(EventBus)
	_panel.open()
	var popup := _panel.get_unlock_popup()
	assert_true(popup.visible, "el aviso sale encima")
	assert_eq(popup.get_names().size(), quest.rewards.size(), "una carta por cosa nueva")
	assert_eq(popup.get_names()[0], String(quest.rewards[0].get(&"name_key") as StringName))
	assert_signal_emitted(EventBus, "unlocks_shown", "con su sonido")
	var retry := InputEventAction.new()
	retry.action = InputActions.RETRY
	retry.pressed = true
	popup._input(retry)
	assert_false(popup.visible, "la tecla de reintentar solo cierra el aviso")
	assert_true(_panel.is_open(), "los resultados siguen")
