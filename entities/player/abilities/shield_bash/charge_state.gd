class_name ChargeState
extends MovementState
## Carga (el Escudazo del Guerrero): recta hacia donde se pide (o hacia la cámara), a [member speed]
## durante [member duration], sin gravedad. Al acabar frena a la velocidad de carrera. No responde a
## ninguna acción: la lanza su habilidad.

## Velocidad de la carga y cuánto dura.
@export_range(1.0, 100.0, 0.5, "suffix:m/s") var speed: float = 0.0
@export_range(0.05, 3.0, 0.05, "suffix:s") var duration: float = 0.0

## Hacia dónde va la carga en marcha (plano XZ, longitud 1).
var direction: Vector3 = Vector3.FORWARD

var _left: float = 0.0


func enter(_previous: State) -> void:
	var wish := ctx.wish_direction
	direction = wish.normalized() if wish != Vector3.ZERO else ctx.view_forward
	_left = duration
	_apply_velocity()


func physics_update(delta: float) -> void:
	_left -= delta
	if _left > 0.0:
		_apply_velocity()
		return
	var horizontal := (direction * speed).limit_length(ctx.ground_speed())
	ctx.body.velocity = Vector3(horizontal.x, 0.0, horizontal.z)
	settle()


func time_left() -> float:
	return maxf(_left, 0.0)


func _apply_velocity() -> void:
	ctx.body.velocity = direction * speed
