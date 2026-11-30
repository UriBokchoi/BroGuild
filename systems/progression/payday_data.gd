class_name PaydayData
extends Resource
## El Día de paga (un power-up): mientras dura, cuantos más enemigos derrotas, más oro dan, y más
## cuanto más alta es la dificultad. Cuántos hay que derrotar para cada nivel, el multiplicador de
## oro de cada uno y lo que suma la dificultad. Los valores viven en
## [code]data/progression/payday.tres[/code]; aquí todo vale 0 o vacío a propósito.

## Enemigos derrotados desde que empezó para llegar a cada nivel (el primero, 0: al empezar).
@export var kills: PackedInt32Array = PackedInt32Array()
## Multiplicador del oro de cada nivel, en el mismo orden.
@export var multipliers: PackedFloat32Array = PackedFloat32Array()
## Cuánto más da por cada punto de dificultad (0,05: con dificultad 10, un 50 % más).
@export_range(0.0, 1.0, 0.005) var per_difficulty: float = 0.0


## El nivel al que llega con [param kill_count] enemigos derrotados.
func level_for(kill_count: int) -> int:
	var level := 0
	for index: int in kills.size():
		if kill_count >= kills[index]:
			level = index
	return level


## El multiplicador del oro en el nivel [param level] con dificultad [param difficulty].
func multiplier_at(level: int, difficulty: float) -> float:
	return multipliers[level] * (1.0 + per_difficulty * maxf(difficulty, 0.0))
