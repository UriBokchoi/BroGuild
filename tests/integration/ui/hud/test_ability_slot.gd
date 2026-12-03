extends GutTest
## AbilitySlot: sin habilidad no se ve; recargándose, el aro va por su carga y no late; lista, late;
## debajo, la tecla que la lanza.

const HudScene := preload("res://ui/hud/hud.tscn")
const ICON := preload("res://assets/textures/icons/abilities/nova.svg")

var _slot: AbilitySlot


func before_each() -> void:
	var hud := HudScene.instantiate()
	add_child_autofree(hud)
	_slot = hud.get_node(^"%AbilitySlot") as AbilitySlot


func test_hidden_without_an_ability() -> void:
	EventBus.ability_changed.emit(null, 0.0)
	assert_false(_slot.visible)


func test_charging_and_ready() -> void:
	EventBus.ability_changed.emit(ICON, 0.4)
	assert_true(_slot.visible)
	assert_almost_eq(_slot.get_charge(), 0.4, 0.001)
	assert_false(_slot.is_ready())
	assert_false(_slot.is_processing(), "recargándose no late")
	EventBus.ability_changed.emit(ICON, 1.0)
	assert_true(_slot.is_ready())
	assert_true(_slot.is_processing(), "lista, late")
	EventBus.ability_ready.emit()


func test_shows_its_key() -> void:
	assert_eq((_slot.get_node(^"%AbilityKey") as Label).text, KeyBindings.label(InputActions.ABILITY))
