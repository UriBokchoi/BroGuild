extends GutTest
## Lo que vuela por el HUD: en el Día de paga, la moneda de cada enemigo vuela hasta el oro (unas
## pocas a la vez; de detrás de la cámara, ninguna) y, al coger una mejora o un objeto, su icono vuela
## hasta su casilla, que destella de su color al llegar. Sin casilla, no vuela.

const HORSESHOE := preload("res://data/items/horseshoe.tres")
const COIN := preload("res://assets/textures/fx/coin.svg")
## Segundos de vuelo en los tests (cortos) y margen para que lleguen.
const FLIGHT_TIME := 0.1
const MARGIN := 0.15

var _flights: HudFlights
var _gold: Control
var _passives: PassiveBar


func before_each() -> void:
	var camera := Camera3D.new()
	add_child_autofree(camera)
	camera.make_current()
	_gold = Control.new()
	_gold.position = Vector2(20.0, 20.0)
	_gold.size = Vector2(18.0, 18.0)
	add_child_autofree(_gold)
	_passives = PassiveBar.new()
	add_child_autofree(_passives)
	_flights = HudFlights.new()
	_flights.gold_target = _gold
	_flights.passives = _passives
	_flights.coin_texture = COIN
	_flights.coin_time = FLIGHT_TIME
	_flights.upgrade_time = FLIGHT_TIME
	_flights.max_coins = 3
	add_child_autofree(_flights)


func test_banked_gold_flies_to_the_gold() -> void:
	EventBus.gold_banked.emit(Vector3(0.0, 0.0, -5.0), 4.0)
	assert_eq(_flights.coins_flying(), 1)
	await wait_seconds(FLIGHT_TIME + MARGIN)
	assert_eq(_flights.coins_flying(), 0, "llegó")


func test_only_a_few_coins_fly_at_once() -> void:
	for _kill: int in 5:
		EventBus.gold_banked.emit(Vector3(0.0, 0.0, -5.0), 1.0)
	assert_eq(_flights.coins_flying(), 3)


func test_no_coin_from_behind_the_camera() -> void:
	EventBus.gold_banked.emit(Vector3(0.0, 0.0, 5.0), 1.0)
	assert_eq(_flights.coins_flying(), 0)


func test_a_taken_item_flies_to_its_slot_and_lights_it() -> void:
	_passives.show_item(HORSESHOE, 1)
	var before := _flights.get_child_count()
	EventBus.upgrade_taken.emit(HORSESHOE, HORSESHOE.icon, Color.RED, Vector2(300.0, 300.0))
	assert_gt(_flights.get_child_count(), before, "vuela, con su estela")
	await wait_seconds(FLIGHT_TIME + MARGIN)
	var slot := _passives.slot_of(HORSESHOE)
	assert_gt(slot.modulate.r, 1.0, "la casilla destella de su color")
	assert_lt(slot.modulate.g, 1.0)


func test_nothing_flies_without_a_slot() -> void:
	var before := _flights.get_child_count()
	EventBus.upgrade_taken.emit(HORSESHOE, HORSESHOE.icon, Color.RED, Vector2(300.0, 300.0))
	assert_eq(_flights.get_child_count(), before)
