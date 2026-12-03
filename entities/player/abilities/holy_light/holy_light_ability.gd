class_name HolyLightAbility
extends CharacterAbility
## Luz sagrada (el Paladín): se cura del todo y no recibe daño durante unos segundos, dentro de una
## burbuja de luz dorada que se abre al lanzarla y se cierra al acabar.

## Segundos sin recibir daño.
@export_range(0.5, 30.0, 0.5, "suffix:s") var invulnerable_time: float = 0.0
## La burbuja que se ve mientras dura.
@export var bubble: Node3D
## Segundos que tarda la burbuja en abrirse y en cerrarse.
@export_range(0.05, 2.0, 0.05, "suffix:s") var fade_time: float = 0.2

var _left: float = 0.0


func _ready() -> void:
	bubble.visible = false
	set_process(false)


func _process(delta: float) -> void:
	_left = maxf(_left - delta, 0.0)
	var opening := minf(invulnerable_time - _left, _left) / fade_time
	bubble.scale = Vector3.ONE * clampf(opening, 0.0, 1.0)
	if _left <= 0.0:
		bubble.visible = false
		set_process(false)


## ¿Sigue la luz (y la invulnerabilidad)?
func is_active() -> bool:
	return _left > 0.0


func _use() -> void:
	player.health.heal(player.health.get_maximum())
	player.health.make_invulnerable(invulnerable_time)
	_left = invulnerable_time
	bubble.scale = Vector3.ZERO
	bubble.visible = true
	set_process(true)
