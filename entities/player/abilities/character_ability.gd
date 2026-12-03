@abstract
class_name CharacterAbility
extends Node3D
## Habilidad única de un personaje ([member CharacterData.ability]): una escena que el
## [AbilityComponent] pone en el jugador al elegirlo. [method use] la lanza (la recarga es cosa del
## componente) y avisa con [signal used], que en su escena encienden sus efectos. Sus números van en
## [code]@export[/code] de su escena.

## Se lanzó (para sus efectos).
signal used

## Identificador estable (su sonido, los tests).
@export var id: StringName = &""

## Jugador que la tiene.
var player: Player


## La pone en marcha en [param owner_player] (ya en el árbol).
func activate(owner_player: Player) -> void:
	player = owner_player


## ¿Se puede lanzar ahora? (Lista o no, lo dice el componente.)
func can_use() -> bool:
	return true


## La lanza.
func use() -> void:
	_use()
	used.emit()


## Lo que hace al lanzarse.
@abstract func _use() -> void
