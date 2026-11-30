extends GutTest
## Aviso de «interactuar» del HUD: aparece con la tecla y el texto que manda el EventBus y se oculta
## con un texto vacío. Con algo a la vista, flota encima de ello o, si la opción está quitada, abajo.

const HudScene := preload("res://ui/hud/hud.tscn")

var _hud: Node
var _prompt: InteractionPrompt


func before_each() -> void:
	_hud = HudScene.instantiate()
	add_child_autofree(_hud)
	_prompt = _hud.get_node(^"%InteractionPrompt") as InteractionPrompt


func test_starts_hidden() -> void:
	assert_false(_prompt.visible)


func test_shows_the_key_and_the_text() -> void:
	EventBus.interaction_prompt_changed.emit(&"INTERACT_ARMORY")
	assert_true(_prompt.visible)
	assert_eq((_prompt.get_node(^"%PromptText") as Label).text, "INTERACT_ARMORY")
	assert_eq((_prompt.get_node(^"%PromptKey") as Label).text, KeyBindings.label(InputActions.INTERACT))
	assert_false(KeyBindings.label(InputActions.INTERACT).is_empty(), "«interactuar» tiene tecla")


func test_empty_text_hides_it() -> void:
	EventBus.interaction_prompt_changed.emit(&"INTERACT_ARMORY")
	EventBus.interaction_prompt_changed.emit(&"")
	assert_false(_prompt.visible)


func test_with_a_target_it_floats_above_it_or_stays_below_by_option() -> void:
	var real_above := Save.settings.prompt_above
	var floating := _hud.get_node(^"%FloatingPrompt") as InteractionPrompt
	var target := Interactable.new()
	add_child_autofree(target)
	Save.settings.prompt_above = true
	EventBus.interaction_prompt_changed.emit(&"INTERACT_ARMORY")
	EventBus.interaction_target_changed.emit(target)
	assert_true(floating.visible, "encima de la cosa")
	assert_false(_prompt.visible, "y no abajo")
	Save.settings.prompt_above = false
	EventBus.interface_changed.emit()
	assert_false(floating.visible)
	assert_true(_prompt.visible, "con la opción quitada, abajo")
	Save.settings.prompt_above = real_above
	EventBus.interaction_target_changed.emit(null)
	EventBus.interaction_prompt_changed.emit(&"")
