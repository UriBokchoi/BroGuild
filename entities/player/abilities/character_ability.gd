@abstract
class_name CharacterAbility
extends Node3D
## Habilidad única de un personaje ([member CharacterData.ability]): una escena que el
## [AbilityComponent] pone en el jugador al elegirlo. [method use] la lanza (la recarga es cosa del
## componente) y avisa con [signal used], que en su escena encienden sus efectos. Sus números van en
## [code]@export[/code] de su escena. Si mueve al jugador a su manera (la carga, el salto), trae su
## estado de movimiento, que se añade a la máquina del jugador al ponerla y se quita al quitarla.

## Se lanzó (para sus efectos).
signal used

## Identificador estable (su sonido, los tests).
@export var id: StringName = &""
## Estado de movimiento propio (vacío: no mueve al jugador).
@export var movement_state: State

## Jugador que la tiene.
var player: Player


## La pone en marcha en [param owner_player] (ya en el árbol).
func activate(owner_player: Player) -> void:
	player = owner_player
	if movement_state:
		player.movement.add_state(movement_state)


## La quita del jugador (al cambiar de personaje): saca su estado de la máquina.
func deactivate() -> void:
	if movement_state and is_instance_valid(movement_state):
		player.movement.remove_state(movement_state)
		movement_state.queue_free()


## ¿Se puede lanzar ahora? (Lista o no, lo dice el componente.)
func can_use() -> bool:
	return true


## La lanza.
func use() -> void:
	_use()
	used.emit()


## Lo que hace al lanzarse.
@abstract func _use() -> void
