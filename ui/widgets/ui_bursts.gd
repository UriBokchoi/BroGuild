class_name UiBursts
extends RefCounted
## Estallidos de partículas para la interfaz (2D): confeti que cae, monedas que saltan y chispas que
## salen hacia todos lados. Cada uno es un CPUParticles2D de un solo disparo que se borra solo al
## acabar; sigue con el juego en pausa (los resultados y los paneles que pausan también celebran).

const COIN_TEXTURE := preload("res://assets/textures/fx/coin.svg")
## Colores del confeti de serie.
const CONFETTI_COLORS: Array[Color] = [
	Color(1.0, 0.82, 0.25), Color(0.35, 0.85, 0.4), Color(0.3, 0.6, 1.0), Color(1.0, 0.3, 0.3),
]
## Cómo cae el confeti: segundos que dura cada trozo, gravedad (px/s²), velocidad al salir (mínima y
## máxima, px/s), tamaño (px), cuánto sale de golpe (1: todo a la vez), lo que se abre (grados) y lo
## que gira (grados/s).
const CONFETTI_LIFETIME := 2.5
const CONFETTI_GRAVITY := 420.0
const CONFETTI_SPEED := Vector2(80.0, 260.0)
const CONFETTI_SIZE := Vector2(4.0, 8.0)
const BURST := 0.85
const CONFETTI_SPREAD := 35.0
const SPIN := 360.0
## Monedas: lo que duran, la gravedad, la velocidad hacia arriba y su tamaño (partes de los 32 px de
## la moneda).
const COIN_LIFETIME := 1.4
const COIN_GRAVITY := 900.0
const COIN_SPEED := Vector2(260.0, 520.0)
const COIN_SIZE := Vector2(0.45, 0.8)
const COIN_SPREAD := 55.0
## Chispas: lo que duran, la velocidad, el tamaño y lo que frenan.
const SPARK_LIFETIME := 0.6
const SPARK_SPEED := Vector2(120.0, 380.0)
const SPARK_SIZE := Vector2(3.0, 7.0)
const SPARK_DAMPING := 380.0


## Confeti que cae desde [param at], a lo ancho de [param width] px, de [param colors].
static func confetti(parent: Node, at: Vector2, width: float, amount: int, colors: Array[Color] = CONFETTI_COLORS) -> CPUParticles2D:
	var particles := _make(parent, at, amount)
	particles.lifetime = CONFETTI_LIFETIME
	particles.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	particles.emission_rect_extents = Vector2(width / 2.0, 1.0)
	particles.direction = Vector2.DOWN
	particles.spread = CONFETTI_SPREAD
	particles.gravity = Vector2(0.0, CONFETTI_GRAVITY)
	particles.initial_velocity_min = CONFETTI_SPEED.x
	particles.initial_velocity_max = CONFETTI_SPEED.y
	particles.scale_amount_min = CONFETTI_SIZE.x
	particles.scale_amount_max = CONFETTI_SIZE.y
	particles.color_initial_ramp = palette(colors)
	return _fire(particles)


## Monedas de oro que saltan hacia arriba desde [param at] y caen. [param power] multiplica lo alto.
static func coins(parent: Node, at: Vector2, amount: int, power: float = 1.0) -> CPUParticles2D:
	var particles := _make(parent, at, amount)
	particles.texture = COIN_TEXTURE
	particles.lifetime = COIN_LIFETIME
	particles.direction = Vector2.UP
	particles.spread = COIN_SPREAD
	particles.gravity = Vector2(0.0, COIN_GRAVITY)
	particles.initial_velocity_min = COIN_SPEED.x * power
	particles.initial_velocity_max = COIN_SPEED.y * power
	particles.scale_amount_min = COIN_SIZE.x
	particles.scale_amount_max = COIN_SIZE.y
	return _fire(particles)


## Chispas de [param color] que salen hacia todos lados desde [param at] y se apagan.
static func sparks(parent: Node, at: Vector2, color: Color, amount: int, power: float = 1.0) -> CPUParticles2D:
	var particles := _make(parent, at, amount)
	particles.lifetime = SPARK_LIFETIME
	particles.spread = 180.0
	particles.gravity = Vector2.ZERO
	particles.initial_velocity_min = SPARK_SPEED.x * power
	particles.initial_velocity_max = SPARK_SPEED.y * power
	particles.damping_min = SPARK_DAMPING
	particles.damping_max = SPARK_DAMPING
	particles.scale_amount_min = SPARK_SIZE.x
	particles.scale_amount_max = SPARK_SIZE.y
	var fade := Gradient.new()
	fade.colors = PackedColorArray([Color(color.lightened(0.4), 1.0), Color(color, 0.0)])
	particles.color_ramp = fade
	return _fire(particles)


## Un estallido de [param amount] partículas en [param at] de [param parent], aún parado.
static func _make(parent: Node, at: Vector2, amount: int) -> CPUParticles2D:
	var particles := CPUParticles2D.new()
	particles.process_mode = Node.PROCESS_MODE_ALWAYS
	particles.emitting = false
	particles.one_shot = true
	particles.amount = maxi(amount, 1)
	particles.explosiveness = BURST
	particles.angular_velocity_min = -SPIN
	particles.angular_velocity_max = SPIN
	particles.position = at
	parent.add_child(particles)
	return particles


## Lo lanza y hace que se borre al acabar.
static func _fire(particles: CPUParticles2D) -> CPUParticles2D:
	particles.finished.connect(particles.queue_free)
	particles.restart()
	return particles


## Cada partícula de uno de [param colors], sin mezclarlos.
static func palette(colors: Array[Color]) -> Gradient:
	var offsets := PackedFloat32Array()
	for index: int in colors.size():
		offsets.append(float(index) / colors.size())
	var gradient := Gradient.new()
	gradient.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
	gradient.offsets = offsets
	gradient.colors = PackedColorArray(colors)
	return gradient
