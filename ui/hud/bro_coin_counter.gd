class_name BroCoinCounter
extends HBoxContainer
## Bro-monedas ganadas en la partida, en el HUD, encima del oro: una moneda plateada y la cantidad.
## Se entera por [signal EventBus.bro_coins_changed]; al ganar una, la cantidad da un salto. Estilo:
## variaciones [code]BroCoinIcon[/code] y [code]BroCoinLabel[/code] del Theme global.

var _coins: int = 0


func _enter_tree() -> void:
	if not EventBus.bro_coins_changed.is_connected(show_coins):
		EventBus.bro_coins_changed.connect(show_coins)


func _ready() -> void:
	(%BroCoinLabel as Label).text = str(_coins)


## Muestra [param coins].
func show_coins(coins: int) -> void:
	var label := %BroCoinLabel as Label
	if coins > _coins and is_inside_tree():
		UiMotion.pop(label)
	_coins = coins
	label.text = str(coins)


## Las que enseña.
func get_coins() -> int:
	return _coins
