extends GutTest
## Aturdir en el enjambre (el porrazo del Bárbaro, por EventBus.enemy_stun_requested): el aturdido se
## queda quieto y, al pasarse, vuelve a moverse, salvo que el tiempo siga parado; al volver el tiempo,
## los aturdidos siguen quietos hasta que se les pase. A los jefes no se les aturde.

const SWARMER := preload("res://data/enemies/swarmer.tres")
const ENT_TRAINER := preload("res://data/enemies/ent_trainer.tres")
const STUN := 0.2
const MARGIN := 0.2

var _swarm: EnemySwarm


func before_each() -> void:
	_swarm = EnemySwarm.new()
	add_child_autofree(_swarm)


func test_a_stunned_enemy_waits_and_then_moves_again() -> void:
	var enemy := _swarm.spawn(SWARMER, Vector3(5.0, 0.0, 0.0))
	EventBus.enemy_stun_requested.emit(enemy, STUN)
	assert_true(enemy.is_frozen())
	assert_true(_swarm.is_stunned(enemy))
	await wait_seconds(STUN + MARGIN)
	assert_false(enemy.is_frozen(), "se le pasó")
	assert_false(_swarm.is_stunned(enemy))


func test_the_stun_ending_does_not_beat_a_time_stop() -> void:
	var enemy := _swarm.spawn(SWARMER, Vector3(5.0, 0.0, 0.0))
	_swarm.stun(enemy, STUN)
	_swarm.freeze_for(STUN * 4.0)
	await wait_seconds(STUN + MARGIN)
	assert_true(enemy.is_frozen(), "el tiempo sigue parado")


func test_after_a_time_stop_the_stunned_stay_still() -> void:
	var enemy := _swarm.spawn(SWARMER, Vector3(5.0, 0.0, 0.0))
	_swarm.freeze_for(STUN)
	_swarm.stun(enemy, STUN * 4.0)
	await wait_seconds(STUN + MARGIN)
	assert_false(_swarm.is_frozen())
	assert_true(enemy.is_frozen(), "aún aturdido")


func test_bosses_are_not_stunned() -> void:
	var boss := _swarm.spawn(ENT_TRAINER, Vector3(5.0, 0.0, 0.0))
	_swarm.stun(boss, STUN)
	assert_false(_swarm.is_stunned(boss))
