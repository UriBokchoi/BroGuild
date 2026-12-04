extends GutTest
## StageLabel: oculto hasta que empieza una fase de un nivel con tiers; entonces dice cuál, con el
## nivel elegido delante («Nivel 2 · Tier 1 · Verano»).


func after_each() -> void:
	RunState.tier = 1


func test_shows_the_stage_once_it_starts() -> void:
	RunState.tier = 2
	var label := StageLabel.new()
	add_child_autofree(label)
	assert_false(label.visible, "en un nivel sin tiers no sale")
	EventBus.stage_started.emit(&"BROSQUE_TIER_1", 0, 2)
	assert_true(label.visible)
	assert_eq(label.text, tr(&"STAGE_LABEL") % [2, tr(&"BROSQUE_TIER_1")], "el nivel 2, en su tier 1")
