extends GutTest
## Robo de vida: cada golpe a un enemigo cura al jugador su tanto por ciento de la vida que le quitó
## de verdad (lo que sobra al matarlo no cuenta); sin robo de vida, nada.

var _data: HealthData
var _health: HealthComponent
var _lifesteal: Lifesteal


func before_each() -> void:
	_data = HealthData.new()
	_data.max_health = 100.0
	_data.lifesteal = 10.0
	var stats := StatsComponent.new()
	stats.sources.append(_data)
	add_child_autofree(stats)
	_health = HealthComponent.new()
	_health.stats = stats
	_health.rules = CombatRules.new()
	_health.rules.armor_for_half_damage = 100.0
	_health.rng = RandomNumberGenerator.new()
	add_child_autofree(_health)
	_lifesteal = Lifesteal.new()
	_lifesteal.health = _health
	_lifesteal.stats = stats
	add_child_autofree(_lifesteal)
	_health.take_damage(DamageInfo.create(50.0))


func test_hitting_an_enemy_heals_part_of_the_damage() -> void:
	var before := _health.get_current()
	var info := DamageInfo.create(200.0)
	info.dealt = 200.0
	EventBus.enemy_hit.emit(null, null, info, 200.0)
	assert_almost_eq(_health.get_current(), before + 20.0, 0.01, "el 10 % de 200")


func test_the_damage_left_over_when_killing_does_not_heal() -> void:
	var enemy_data := HealthData.new()
	enemy_data.max_health = 30.0
	var enemy_stats := StatsComponent.new()
	enemy_stats.sources.append(enemy_data)
	add_child_autofree(enemy_stats)
	var enemy := HealthComponent.new()
	enemy.stats = enemy_stats
	enemy.rules = _health.rules
	enemy.rng = RandomNumberGenerator.new()
	add_child_autofree(enemy)
	var info := DamageInfo.create(200.0)
	assert_almost_eq(enemy.take_damage(info), 30.0, 0.01)
	assert_almost_eq(info.dealt, 30.0, 0.01, "la vida que le quedaba")
	var before := _health.get_current()
	EventBus.enemy_hit.emit(null, enemy, info, 200.0)
	assert_almost_eq(_health.get_current(), before + 3.0, 0.01, "el 10 % de 30, no de 200")


