extends GutTest
## InputActions y el InputMap de Project Settings deben coincidir en ambos sentidos. «Volver» en un
## menú es Esc o cancelar (B en el mando), y nada más.

const PROJECT_ACTION_PREFIX: String = "input/"
const BUILTIN_ACTION_PREFIX: String = "input/ui_"


func test_every_action_exists_in_input_map() -> void:
	for action: StringName in InputActions.ALL:
		assert_true(InputMap.has_action(action), "Falta «%s» en el InputMap" % action)


func test_every_action_has_at_least_one_event() -> void:
	for action: StringName in InputActions.ALL:
		assert_gt(InputMap.action_get_events(action).size(), 0, "«%s» no tiene tecla" % action)


func test_every_project_action_is_listed() -> void:
	for property: Dictionary in ProjectSettings.get_property_list():
		var setting: String = property["name"]
		if setting.begins_with(PROJECT_ACTION_PREFIX) and not setting.begins_with(BUILTIN_ACTION_PREFIX):
			var action := StringName(setting.trim_prefix(PROJECT_ACTION_PREFIX))
			assert_has(InputActions.ALL, action, "«%s» no está en InputActions.ALL" % action)


func test_back_is_escape_or_cancel() -> void:
	for action: StringName in [InputActions.PAUSE, InputActions.UI_CANCEL]:
		var event := InputEventAction.new()
		event.action = action
		event.pressed = true
		assert_true(InputActions.is_back(event), "%s vuelve" % action)
	var jump := InputEventAction.new()
	jump.action = InputActions.JUMP
	jump.pressed = true
	assert_false(InputActions.is_back(jump))
