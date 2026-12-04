extends GutTest
## Lo que se ve con los power-ups con tiempo: el Día de paga enciende su aura (borde dorado y lluvia de
## monedas), que sube de nivel con el multiplicador, y su contador; el modo diablo, su contador, su
## aura roja y, en el jugador, el brillo y los cuernos. La bebida avisa de lo que le queda. Al
## acabarse, todo se va.

const HudScene := preload("res://ui/hud/hud.tscn")
const PlayerScene := preload("res://entities/player/player.tscn")
const AuraScene := preload("res://vfx/juice/devil_aura/devil_aura.tscn")

var _hud: Node


func before_each() -> void:
	_hud = HudScene.instantiate()
	add_child_autofree(_hud)


func test_payday_lights_its_aura_and_meter_and_levels_up() -> void:
	var aura := _hud.get_node(^"%PaydayAura") as PowerUpAura
	var meter := _hud.get_node(^"%PaydayMeter") as PaydayMeter
	EventBus.payday_changed.emit(1.5, 30.0)
	assert_true(aura.is_active())
	assert_true(meter.visible)
	await wait_process_frames(10)
	assert_gt(aura.get_strength(), 0.0, "el borde se enciende")
	EventBus.payday_changed.emit(2.5, 25.0)
	assert_eq(aura.get_level(), 1, "sube con el multiplicador")
	EventBus.payday_changed.emit(0.0, 0.0)
	assert_false(aura.is_active())
	assert_false(meter.visible)


func test_devil_mode_shows_its_meter_and_aura() -> void:
	var aura := _hud.get_node(^"%DevilAura") as PowerUpAura
	var meter := _hud.get_node(^"%DevilModeMeter") as DevilModeMeter
	EventBus.power_up_timer.emit(&"energy", 8.0, 10.0)
	assert_true(aura.is_active())
	assert_true(meter.visible)
	assert_eq(meter.get_text(), tr(&"HUD_DEVIL_MODE"))
	EventBus.power_up_timer.emit(&"other", 0.0, 10.0)
	assert_true(meter.visible, "otro power-up no lo apaga")
	EventBus.power_up_timer.emit(&"energy", 0.0, 10.0)
	assert_false(aura.is_active())
	assert_false(meter.visible)


func test_the_player_glows_and_grows_horns_in_devil_mode() -> void:
	var player := PlayerScene.instantiate() as Player
	add_child_autofree(player)
	var aura := AuraScene.instantiate() as DevilAura
	aura.player = player
	add_child_autofree(aura)
	EventBus.power_up_timer.emit(&"energy", 8.0, 10.0)
	assert_true(aura.is_active(), "le salen los cuernos")
	assert_true(aura.is_glowing(), "brilla en rojo")
	EventBus.power_up_timer.emit(&"energy", 0.0, 10.0)
	assert_false(aura.is_active())
	assert_false(aura.is_glowing())


func test_the_energy_drink_reports_its_time() -> void:
	var stats := StatsComponent.new()
	stats.sources.append(MovementData.new())
	add_child_autofree(stats)
	var buff := BuffEffect.new()
	buff.reward = &"energy"
	buff.stats = stats
	buff.buff = StatModifierSet.new()
	add_child_autofree(buff)
	watch_signals(EventBus)
	EventBus.pickup_collected.emit(&"energy", 0.2)
	assert_signal_emitted_with_parameters(EventBus, "power_up_timer", [&"energy", 0.2, 0.2])
	await wait_seconds(0.3)
	assert_false(buff.is_active())
	var last: Array = get_signal_parameters(EventBus, "power_up_timer")
	var left: float = last[1]
	assert_eq(left, 0.0, "al acabar, avisa con 0")
