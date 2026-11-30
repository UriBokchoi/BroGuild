class_name PowerUpAura
extends Control
## Lo que se ve en toda la pantalla mientras dura un power-up: el borde teñido de su color, que late,
## y partículas por la pantalla (monedas que llueven en el Día de paga, brasas que suben en el modo
## diablo). Al empezar y al subir de nivel da un golpe: el borde se enciende de más y, si se dice,
## saltan monedas desde arriba. Detrás del resto del HUD; solo visual.

## De dónde se entera: el Día de paga ([signal EventBus.payday_changed]) o un power-up con tiempo
## ([signal EventBus.power_up_timer] de [member reward]).
enum Source { PAYDAY, POWER_UP }

const VIGNETTE_SHADER := preload("res://vfx/juice/damage_vignette/damage_vignette.gdshader")
## Cómo salen las partículas: lo que se abren (grados), lo que giran (grados/s), a cuántos píxeles
## fuera de la pantalla nacen y a qué parte de su vida empiezan a apagarse.
const PARTICLE_SPREAD := 12.0
const PARTICLE_SPIN := 180.0
const PARTICLE_MARGIN := 16.0
const PARTICLE_FADE_FROM := 0.7
## El latido doble: cuánto dura cada golpe y dónde y cuán fuerte va el segundo (partes del latido).
const BEAT_LENGTH := 0.18
const SECOND_BEAT_AT := 0.22
const SECOND_BEAT_STRENGTH := 0.7

@export var source: Source = Source.PAYDAY
## La recompensa del power-up (con [constant Source.POWER_UP]).
@export var reward: StringName = &""

@export_group("vignette")
## Color del borde, cuánto se ve de base y cuánto sube y baja al latir (en cada nivel, de más).
@export var vignette_color: Color = Color.WHITE
@export_range(0.0, 1.0, 0.01) var vignette_strength: float = 0.3
@export_range(0.0, 1.0, 0.01) var vignette_pulse: float = 0.1
@export_range(0.0, 1.0, 0.01) var strength_per_level: float = 0.05
## Latidos por segundo; con [member heartbeat], cada latido es doble (como un corazón).
@export_range(0.1, 10.0, 0.05, "suffix:Hz") var pulse_rate: float = 1.0
@export var heartbeat: bool = false
## Lo que sube el borde con cada golpe y lo que tarda en volver.
@export_range(0.0, 1.0, 0.01) var punch_strength: float = 0.35
@export_range(0.05, 3.0, 0.05, "suffix:s") var punch_time: float = 0.6
## Segundos que tarda en aparecer y en irse.
@export_range(0.05, 3.0, 0.05, "suffix:s") var fade_time: float = 0.4

@export_group("particles")
## Textura de cada partícula (vacía: un cuadrado) y sus colores.
@export var particle_texture: Texture2D
@export var particle_colors: Array[Color] = [Color.WHITE]
## Cuántas a la vez, más por cada nivel, y si llueven desde arriba (si no, suben desde abajo).
@export_range(0, 400, 1) var particle_amount: int = 24
@export_range(0, 200, 1) var particles_per_level: int = 12
@export var from_top: bool = true
## Segundos que dura cada una, velocidad (mínima y máxima, px/s), gravedad (px/s², hacia donde
## van) y tamaño (mínimo y máximo).
@export_range(0.1, 10.0, 0.1, "suffix:s") var particle_lifetime: float = 2.5
@export var particle_speed: Vector2 = Vector2(80.0, 200.0)
@export_range(0.0, 2000.0, 10.0) var particle_gravity: float = 300.0
@export var particle_size: Vector2 = Vector2(0.4, 0.8)

@export_group("level")
## Monedas que saltan con cada golpe desde arriba en el centro (0: ninguna).
@export_range(0, 200, 1) var burst_coins: int = 0
## Dónde, en partes de la pantalla.
@export var burst_at: Vector2 = Vector2(0.5, 0.14)

var _vignette: ColorRect
var _particles: CPUParticles2D
var _active: bool = false
var _level: int = 0
var _last_multiplier: float = 0.0
## De 0 a 1: aparece y se va.
var _presence: float = 0.0
## Lo que queda del último golpe (0–1).
var _punch: float = 0.0
var _time: float = 0.0


func _enter_tree() -> void:
	if source == Source.PAYDAY and not EventBus.payday_changed.is_connected(_on_payday_changed):
		EventBus.payday_changed.connect(_on_payday_changed)
	elif source == Source.POWER_UP and not EventBus.power_up_timer.is_connected(_on_power_up_timer):
		EventBus.power_up_timer.connect(_on_power_up_timer)


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_vignette = ColorRect.new()
	_vignette.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var vignette_material := ShaderMaterial.new()
	vignette_material.shader = VIGNETTE_SHADER
	vignette_material.set_shader_parameter(&"color", vignette_color)
	vignette_material.set_shader_parameter(&"strength", 0.0)
	_vignette.material = vignette_material
	add_child(_vignette)
	_particles = _make_particles()
	add_child(_particles)
	visible = false
	set_process(false)


func _process(delta: float) -> void:
	_time += delta
	var target := 1.0 if _active else 0.0
	_presence = move_toward(_presence, target, delta / fade_time)
	_punch = move_toward(_punch, 0.0, delta / punch_time)
	var strength := (vignette_strength + strength_per_level * _level + vignette_pulse * _beat()) * _presence
	(_vignette.material as ShaderMaterial).set_shader_parameter(&"strength", clampf(strength + punch_strength * _punch, 0.0, 1.0))
	if not _active and _presence <= 0.0:
		visible = false
		set_process(false)


## ¿Está en marcha?
func is_active() -> bool:
	return _active


## Nivel de ahora (0: el primero; sube con el multiplicador del Día de paga).
func get_level() -> int:
	return _level


## Cuánto se ve el borde ahora (0–1).
func get_strength() -> float:
	return (_vignette.material as ShaderMaterial).get_shader_parameter(&"strength")


## Latido de 0 a 1 (doble, con [member heartbeat]).
func _beat() -> float:
	var phase := fmod(_time * pulse_rate, 1.0)
	if heartbeat:
		return maxf(_bump(phase, 0.0), _bump(phase, SECOND_BEAT_AT) * SECOND_BEAT_STRENGTH)
	return 0.5 + 0.5 * sin(phase * TAU)


## Un golpe corto que empieza en [param start] (partes del latido).
static func _bump(phase: float, start: float) -> float:
	var t := (phase - start) / BEAT_LENGTH
	return 0.0 if t < 0.0 or t > 1.0 else sin(t * PI)


func _start() -> void:
	_active = true
	_level = 0
	visible = true
	set_process(true)
	_particles.amount = maxi(particle_amount, 1)
	_particles.emitting = particle_amount > 0
	_hit()


func _stop() -> void:
	_active = false
	_last_multiplier = 0.0
	_particles.emitting = false


## Un golpe: el borde se enciende de más y saltan monedas (si se dice).
func _hit() -> void:
	_punch = 1.0
	if burst_coins > 0:
		UiBursts.coins(self, get_viewport_rect().size * burst_at, burst_coins)


func _level_up() -> void:
	_level += 1
	_particles.amount = maxi(particle_amount + particles_per_level * _level, 1)
	_hit()


func _on_payday_changed(multiplier: float, _seconds_left: float) -> void:
	if multiplier <= 0.0:
		if _active:
			_stop()
		return
	if not _active:
		_start()
	elif multiplier > _last_multiplier:
		_level_up()
	_last_multiplier = multiplier


func _on_power_up_timer(power_up: StringName, seconds_left: float, _total: float) -> void:
	if power_up != reward:
		return
	if seconds_left <= 0.0:
		if _active:
			_stop()
	elif not _active:
		_start()


func _make_particles() -> CPUParticles2D:
	var particles := CPUParticles2D.new()
	particles.emitting = false
	particles.amount = maxi(particle_amount, 1)
	particles.lifetime = particle_lifetime
	particles.texture = particle_texture
	particles.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	var screen := get_viewport_rect().size
	particles.position = Vector2(screen.x / 2.0, -PARTICLE_MARGIN if from_top else screen.y + PARTICLE_MARGIN)
	particles.emission_rect_extents = Vector2(screen.x / 2.0, 1.0)
	particles.direction = Vector2.DOWN if from_top else Vector2.UP
	particles.spread = PARTICLE_SPREAD
	particles.gravity = Vector2(0.0, particle_gravity * (1.0 if from_top else -1.0))
	particles.initial_velocity_min = particle_speed.x
	particles.initial_velocity_max = particle_speed.y
	particles.angular_velocity_min = -PARTICLE_SPIN
	particles.angular_velocity_max = PARTICLE_SPIN
	particles.scale_amount_min = particle_size.x
	particles.scale_amount_max = particle_size.y
	particles.color_initial_ramp = UiBursts.palette(particle_colors)
	# Se van apagando al final de su vida.
	var fade := Gradient.new()
	fade.colors = PackedColorArray([Color.WHITE, Color(1.0, 1.0, 1.0, 0.0)])
	fade.offsets = PackedFloat32Array([PARTICLE_FADE_FROM, 1.0])
	particles.color_ramp = fade
	return particles
