class_name AbilityComponent
extends Node3D
## La habilidad única del personaje del jugador: se lanza con «Habilidad» (Q; LB en el mando) si está
## lista y luego se recarga lo que diga su stat [code]ability_cooldown[/code] (3 min; menos con la
## bro-mejora). Empieza lista. Avisa al HUD y a los efectos por el EventBus. Es un Node3D: la habilidad
## (y sus efectos) van con el jugador.

## Jugador que la lanza (sus stats y su vida).
@export var player: Player

## La habilidad puesta (o [code]null[/code]).
var ability: CharacterAbility

var _icon: Texture2D
## Segundos de recarga que quedan (0: lista).
var _left: float = 0.0


func _ready() -> void:
	set_process(false)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(InputActions.ABILITY) and try_use():
		get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	_left = maxf(_left - delta, 0.0)
	_announce()
	if _left <= 0.0:
		set_process(false)
		EventBus.ability_ready.emit()


## Pone la habilidad de [param data] (quita la que hubiera), lista para usar.
func equip(data: CharacterData) -> void:
	unequip()
	if data == null or data.ability == null:
		return
	ability = data.ability.instantiate() as CharacterAbility
	_icon = data.ability_icon
	add_child(ability)
	ability.activate(player)
	recharge()


## Quita la habilidad.
func unequip() -> void:
	if ability:
		ability.deactivate()
		remove_child(ability)
		ability.queue_free()
		ability = null
	_icon = null
	_left = 0.0
	set_process(false)
	_announce()


## La lanza si está lista y se puede (vivo); empieza a recargarse. Devuelve si se lanzó.
func try_use() -> bool:
	if not is_ready() or player.health.is_dead() or not ability.can_use():
		return false
	ability.use()
	_left = cooldown()
	set_process(true)
	EventBus.ability_used.emit(ability.id)
	_announce()
	return true


## La deja lista ya (al empezar; también la depuración).
func recharge() -> void:
	_left = 0.0
	set_process(false)
	_announce()


## ¿Hay habilidad y está lista?
func is_ready() -> bool:
	return ability != null and _left <= 0.0


## Lo que lleva de recarga, de 0 (recién lanzada) a 1 (lista).
func get_charge() -> float:
	var total := cooldown()
	return 1.0 if total <= 0.0 else clampf(1.0 - _left / total, 0.0, 1.0)


## Segundos que tarda en recargarse ahora (su stat).
func cooldown() -> float:
	return player.stats.get_value(&"ability_cooldown")


func _announce() -> void:
	EventBus.ability_changed.emit(_icon, get_charge() if ability else 0.0)
