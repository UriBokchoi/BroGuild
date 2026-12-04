extends GutTest
## El Día de paga (power-up): al cogerlo, el oro se multiplica por lo de su primer nivel; derrotar
## enemigos lo sube de nivel (más oro) y la dificultad lo sube aún más. Solo el oro: ni experiencia
## ni Suerte. Coger otro alarga el tiempo sin perder el nivel; al acabarse, todo vuelve a la
## normalidad. El HUD enseña «Día de paga: oro ×N».

const DATA := preload("res://data/progression/payday.tres")
const SWARMER := preload("res://data/enemies/swarmer.tres")

var _effect: PaydayEffect
var _stats: StatsComponent
var _swarm: EnemySwarm


func before_each() -> void:
	var progression := ProgressionData.new()
	progression.currency_gain = 100.0
	progression.xp_gain = 100.0
	_stats = StatsComponent.new()
	_stats.sources.append(progression)
	add_child_autofree(_stats)
	_effect = PaydayEffect.new()
	_effect.reward = &"payday"
	_effect.data = DATA
	_effect.stats = _stats
	add_child_autofree(_effect)
	_swarm = EnemySwarm.new()
	add_child_autofree(_swarm)


func test_kills_raise_the_gold_and_nothing_else() -> void:
	EventBus.pickup_collected.emit(&"payday", 30.0)
	assert_true(_effect.is_active())
	assert_almost_eq(_effect.get_multiplier(), DATA.multipliers[0], 0.001, "empieza en su primer nivel")
	_kill(DATA.kills[1])
	assert_almost_eq(_effect.get_multiplier(), DATA.multipliers[1], 0.001)
	assert_almost_eq(_stats.get_value(&"currency_gain"), 100.0 * DATA.multipliers[1], 0.01, "más oro")
	assert_almost_eq(_stats.get_value(&"xp_gain"), 100.0, 0.01, "la experiencia, igual")
	assert_almost_eq(_stats.get_value(&"luck"), 0.0, 0.01, "y la Suerte")


func test_difficulty_raises_it_further() -> void:
	_stats.add_modifier(StatModifier.create(&"difficulty", StatModifier.Kind.FLAT, 10.0), self)
	EventBus.pickup_collected.emit(&"payday", 30.0)
	var expected := DATA.multipliers[0] * (1.0 + DATA.per_difficulty * 10.0)
	assert_almost_eq(_effect.get_multiplier(), expected, 0.001, "con dificultad 10, más")
	assert_gt(_effect.get_multiplier(), DATA.multipliers[0])


func test_it_runs_out() -> void:
	EventBus.pickup_collected.emit(&"payday", 0.3)
	_kill(DATA.kills[1])
	await wait_seconds(0.4)
	assert_false(_effect.is_active())
	assert_almost_eq(_stats.get_value(&"currency_gain"), 100.0, 0.01, "todo vuelve a la normalidad")


func test_another_one_extends_it_without_losing_the_level() -> void:
	EventBus.pickup_collected.emit(&"payday", 5.0)
	_kill(DATA.kills[1])
	EventBus.pickup_collected.emit(&"payday", 30.0)
	assert_almost_eq(_effect.get_multiplier(), DATA.multipliers[1], 0.001)
	assert_almost_eq(_effect.get_time_left(), 30.0, 0.1)


func test_the_hud_shows_it() -> void:
	var meter := PaydayMeter.new()
	add_child_autofree(meter)
	EventBus.pickup_collected.emit(&"payday", 30.0)
	await wait_process_frames(1)
	assert_true(meter.visible)
	assert_string_contains(meter.get_text(), StatFormat.number(DATA.multipliers[0]))
	EventBus.payday_changed.emit(0.0, 0.0)
	assert_false(meter.visible)


## Derrota a [param count] enemigos.
func _kill(count: int) -> void:
	for index: int in count:
		var enemy := _swarm.spawn(SWARMER, Vector3(float(index % 10) * 2.0, 0.0, floorf(index / 10.0) * 2.0 + 5.0))
		enemy.health.take_damage(DamageInfo.create(1.0e6))
