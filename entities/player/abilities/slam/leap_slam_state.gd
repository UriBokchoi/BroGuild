class_name LeapSlamState
extends MovementState
## Salto con porrazo (el del Bárbaro): sale hacia arriba a [member leap_speed] y, al empezar a caer,
## baja de golpe a [member slam_speed] hasta el suelo; entonces avisa con [signal slammed] y vuelve
## al suelo. Si en [member max_time] no ha tocado suelo, lo deja. No responde a ninguna acción: la
## lanza su habilidad.

## Tocó suelo con el porrazo, con los pies en [param at].
signal slammed(at: Vector3)

## Velocidad hacia arriba al saltar y hacia abajo al caer, y lo que dura como mucho.
@export_range(1.0, 50.0, 0.5, "suffix:m/s") var leap_speed: float = 0.0
@export_range(1.0, 100.0, 0.5, "suffix:m/s") var slam_speed: float = 0.0
@export_range(0.5, 10.0, 0.1, "suffix:s") var max_time: float = 0.0
## Cuánto conserva de la velocidad horizontal al saltar (0: sube recto).
@export_range(0.0, 1.0, 0.05) var keep_horizontal: float = 0.0

var _falling: bool = false
var _elapsed: float = 0.0


func enter(_previous: State) -> void:
	_falling = false
	_elapsed = 0.0
	var velocity := ctx.body.velocity
	ctx.body.velocity = Vector3(velocity.x * keep_horizontal, leap_speed, velocity.z * keep_horizontal)


func physics_update(delta: float) -> void:
	_elapsed += delta
	if _falling and ctx.body.is_on_floor():
		slammed.emit(ctx.body.global_position)
		touch_ground()
		settle()
		return
	if _elapsed >= max_time:
		settle()
		return
	if not _falling:
		apply_gravity(delta)
		_falling = ctx.body.velocity.y <= 0.0
	if _falling:
		ctx.body.velocity = Vector3(0.0, -slam_speed, 0.0)


func time_left() -> float:
	return maxf(max_time - _elapsed, 0.0)
