extends GutTest
## Panel de depuración: F3 lo muestra y lo oculta, y sus secciones actúan sobre el jugador (los trucos
## de «tools», con sus campos aplicados a la vez al «actualizar»).

const PlayerScene := preload("res://entities/player/player.tscn")
const PanelScene := preload("res://ui/debug/debug_panel.tscn")

var _player: Player
var _panel: DebugPanel


func before_each() -> void:
	_player = PlayerScene.instantiate() as Player
	add_child_autofree(_player)
	_panel = PanelScene.instantiate() as DebugPanel
	_panel.player = _player
	add_child_autofree(_panel)


func test_starts_hidden_and_f3_toggles_it() -> void:
	assert_false(_panel.visible)
	_panel._unhandled_input(_press(InputActions.TOGGLE_DEBUG))
	assert_true(_panel.visible)
	_panel._unhandled_input(_press(InputActions.TOGGLE_DEBUG))
	assert_false(_panel.visible)


func test_refreshes_every_section_while_visible() -> void:
	_panel._unhandled_input(_press(InputActions.TOGGLE_DEBUG))
	await wait_process_frames(3)
	assert_true(_panel.visible, "sin errores al refrescar las secciones")


func test_stat_buttons_change_player_stats_like_an_upgrade() -> void:
	var section := _panel.get_node(^"%Sections/Stats") as StatsDebugSection
	var base := _player.stats.get_base(&"run_speed")
	section.nudge(&"run_speed", 1)
	section.nudge(&"run_speed", 1)
	var move := _player.stats.get_resolved(MovementData) as MovementData
	assert_almost_eq(move.run_speed, base * (1.0 + 2.0 * section.percent_step), 1e-6)
	section.reset()
	assert_almost_eq(move.run_speed, base, 1e-6, "reset quita los modificadores del panel")


func test_level_slider_moves_the_camera_level() -> void:
	var section := _panel.get_node(^"%Sections/Camera") as CameraDebugSection
	section.set_level(50)
	assert_eq(_player.input.camera.level, 50)


func _press(action: StringName) -> InputEventAction:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	return event


func test_god_mode_makes_the_player_immortal() -> void:
	var section := _panel.get_node(^"Panel/Scroll/Sections/Run") as RunDebugSection
	section.set_god_mode(true)
	assert_true(_player.health.immortal)
	_player.health.take_damage(DamageInfo.create(_player.health.get_maximum() * 10.0))
	assert_false(_player.health.is_dead(), "no muere")
	section.set_god_mode(false)
	assert_false(_player.health.immortal)


func test_without_tiers_the_stages_section_hides() -> void:
	var section := _panel.get_node(^"Panel/Scroll/Sections/Stages") as Control
	assert_false(section.visible)


func test_tools_apply_their_fields_at_once_and_give_what_is_picked() -> void:
	var section := _panel.get_node(^"%Sections/Tools") as ToolsDebugSection
	var gold := _player.wallet.get_gold()
	var level := _player.experience.get_level()
	section.get(&"_gold").value = 50.0
	section.get(&"_levels").value = 2.0
	section.get(&"_difficulty").value = 3.0
	assert_eq(_player.wallet.get_gold(), gold, "hasta «actualizar», nada")
	section.apply_fields()
	assert_eq(_player.wallet.get_gold(), gold + 50.0)
	assert_eq(_player.experience.get_level(), level + 2)
	assert_almost_eq(_player.stats.get_value(&"difficulty"), 3.0, 0.001)
	var weapons := _player.weapons.get_weapons().size()
	var pick := section.get(&"_weapon_pick") as OptionButton
	for index: int in pick.item_count:
		var data := (section.get(&"_weapons") as Array)[index] as WeaponData
		if not _player.weapons.has(data):
			pick.select(index)
			break
	section.give_weapon()
	assert_eq(_player.weapons.get_weapons().size(), weapons + 1, "da el arma elegida")
	_player.stats.remove_modifiers_from(section)
