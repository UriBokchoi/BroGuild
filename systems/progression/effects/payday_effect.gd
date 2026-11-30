class_name PaydayEffect
extends PickupEffect
## El Día de paga (un power-up): durante los segundos que vale, derrotar enemigos sube su nivel, que
## multiplica el oro que se gana; el multiplicador crece también con la dificultad. Coger otro
## mientras dura alarga el tiempo sin perder el nivel. Con el juego en pausa, el tiempo no corre.

## Niveles, multiplicadores y lo que suma la dificultad.
@export var data: PaydayData
## Las stats del jugador (la del oro y la dificultad).
@export var stats: StatsComponent

var _left: float = 0.0
var _kills: int = 0
var _level: int = 0
var _multiplier: float = 1.0


func _ready() -> void:
	set_process(false)
	EventBus.enemy_died.connect(_on_enemy_died)


func apply(amount: float) -> void:
	if not is_active():
		_kills = 0
		_level = 0
	_left = maxf(_left, amount)
	_apply_level()
	set_process(true)
	_announce()


## ¿Está en marcha?
func is_active() -> bool:
	return _left > 0.0


## El multiplicador del oro de ahora (1 sin Día de paga).
func get_multiplier() -> float:
	return _multiplier if is_active() else 1.0


## Segundos que le quedan.
func get_time_left() -> float:
	return _left


func _process(delta: float) -> void:
	_left -= delta
	if _left > 0.0:
		_announce()
		return
	_left = 0.0
	_level = 0
	_multiplier = 1.0
	stats.remove_modifiers_from(self)
	set_process(false)
	EventBus.payday_changed.emit(0.0, 0.0)


func _exit_tree() -> void:
	if is_active() and is_instance_valid(stats):
		stats.remove_modifiers_from(self)


func _on_enemy_died(_enemy: Enemy) -> void:
	if not is_active():
		return
	_kills += 1
	var level := data.level_for(_kills)
	if level != _level:
		_level = level
		_apply_level()
		_announce()


## Cambia el modificador del oro por el del nivel y la dificultad de ahora.
func _apply_level() -> void:
	stats.remove_modifiers_from(self)
	_multiplier = data.multiplier_at(_level, stats.get_value(&"difficulty"))
	if _multiplier > 1.0:
		stats.add_modifier(StatModifier.create(&"currency_gain", StatModifier.Kind.MULTIPLIER, _multiplier), self)


func _announce() -> void:
	EventBus.payday_changed.emit(get_multiplier(), _left)
