extends GutTest
## Rumble: con mando, vibra al recibir daño (no al curarse ni con el primer aviso), al subir de nivel,
## con la bomba y con el premio gordo (no con otro premio); con teclado o con la vibración a 0, nada.

const DATA := preload("res://data/vfx/rumble.tres")

var _rumble: Rumble
var _vibration: float


func before_each() -> void:
	_vibration = Save.settings.vibration
	Save.settings.vibration = 1.0
	InputDevice.use(true)
	_rumble = Rumble.new()
	_rumble.data = DATA
	add_child_autofree(_rumble)


func after_each() -> void:
	Save.settings.vibration = _vibration
	InputDevice.use(false)


func test_taking_damage_rumbles_but_healing_does_not() -> void:
	EventBus.player_health_changed.emit(100.0, 100.0)
	assert_null(_rumble.last_cue, "el primer aviso es la vida de partida")
	EventBus.player_health_changed.emit(80.0, 100.0)
	assert_eq(_rumble.last_cue, DATA.hurt)
	_rumble.last_cue = null
	EventBus.player_health_changed.emit(90.0, 100.0)
	assert_null(_rumble.last_cue, "curarse, no")


func test_the_big_moments_rumble() -> void:
	EventBus.player_leveled_up.emit(2)
	assert_eq(_rumble.last_cue, DATA.level_up)
	EventBus.pickup_collected.emit(&"bomb", 0.5)
	assert_eq(_rumble.last_cue, DATA.pickups[&"bomb"])
	_rumble.last_cue = null
	EventBus.pickup_collected.emit(&"gold", 5.0)
	assert_null(_rumble.last_cue, "el oro, no")
	EventBus.slot_resolved.emit(&"SLOT_PAIR", 10.0, false)
	assert_null(_rumble.last_cue, "un premio normal, no")
	EventBus.slot_resolved.emit(&"SLOT_JACKPOT", 100.0, true)
	assert_eq(_rumble.last_cue, DATA.jackpot)


func test_nothing_with_the_keyboard_or_without_vibration() -> void:
	InputDevice.use(false)
	assert_false(_rumble.play(DATA.level_up), "con teclado, no")
	InputDevice.use(true)
	Save.settings.vibration = 0.0
	assert_false(_rumble.play(DATA.level_up), "a 0, no")
	Save.settings.vibration = 0.5
	assert_true(_rumble.play(DATA.level_up))
