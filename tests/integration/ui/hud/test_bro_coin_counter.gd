extends GutTest
## Contador de bro-monedas del HUD: encima del oro, plateado; enseña las ganadas en la partida.

const HudScene := preload("res://ui/hud/hud.tscn")

var _hud: Node


func before_each() -> void:
	_hud = HudScene.instantiate()
	add_child_autofree(_hud)


func test_starts_at_zero_and_follows_the_run() -> void:
	var label := _hud.get_node(^"%BroCoinLabel") as Label
	assert_eq(label.text, "0")
	EventBus.bro_coins_changed.emit(3)
	assert_eq(label.text, "3")
	assert_eq(label.theme_type_variation, &"BroCoinLabel", "plateado")


func test_sits_above_the_gold() -> void:
	var coins := _hud.get_node(^"%BroCoinCounter") as Control
	var gold := _hud.get_node(^"%GoldCounter") as Control
	assert_eq(coins.get_parent(), gold.get_parent())
	assert_lt(coins.get_index(), gold.get_index(), "encima")
