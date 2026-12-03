class_name NovaAbility
extends CharacterAbility
## Nova arcana (el Mago): un anillo de energía sale de sus pies, quita una parte de la vida máxima a
## todo lo que alcanza (a los jefes, mucho menos) y lo empuja lejos. Crece con el área del jugador.
## Los números (radio, parte de la vida, empuje) van en su onda.

## La onda (una [Shockwave] con [member Shockwave.health_fraction]).
@export var wave: Shockwave
## Temblor de cámara al lanzarla.
@export_range(0.0, 1.0, 0.05) var trauma: float = 0.0


func _use() -> void:
	var offense := player.stats.find_resolved(OffenseData) as OffenseData
	var size := offense.area / 100.0 if offense else 1.0
	wave.start(player.global_position, 0.0, null, size)
	EventBus.player_blast.emit(trauma)
