class_name ChargedOrbAttack
extends BossAttack
## Bola roja (lo que era el «Burpee» de los jefes): se planta y carga una bola roja que flota sobre
## el suelo donde va el jugador (donde está más lo que se mueve en [member lead_time] s, como mucho a
## [member max_distance], en el suelo de debajo). Mientras apunta ([member aim_time]) la bola le
## sigue; luego se queda quieta [member lock_time] s mientras crece y un aro interior se llena hasta
## el borde del área; al llenarse, revienta y daña lo que haya dentro (una [Shockwave] rápida de su
## radio, con su daño al tocar × [member damage_factor]). Da tiempo a salir.

enum Phase { AIM, LOCKED, RECOVERY }

## Segundos en que la bola sigue hacia dónde va el jugador.
@export_range(0.0, 5.0, 0.05, "suffix:s") var aim_time: float = 0.6
## Segundos con la bola quieta antes de reventar (para esquivarla).
@export_range(0.1, 5.0, 0.05, "suffix:s") var lock_time: float = 1.2
## Segundos quieto tras reventar.
@export_range(0.0, 5.0, 0.05, "suffix:s") var recovery: float = 0.6
## Cuánto se adelanta a hacia dónde va el jugador (segundos de su movimiento).
@export_range(0.0, 3.0, 0.05, "suffix:s") var lead_time: float = 0.8
## Distancia máxima del jefe a la bola.
@export_range(1.0, 100.0, 0.5, "suffix:m") var max_distance: float = 20.0
## Daño al reventar: su daño al tocar por esto.
@export_range(0.0, 20.0, 0.05) var damage_factor: float = 1.3
## Alto del modelo mientras carga (1 = normal).
@export_range(0.1, 1.0, 0.05) var crouch: float = 0.75
## Radio de la bola cargada del todo (el del área es el de la onda).
@export_range(0.1, 10.0, 0.05, "suffix:m") var orb_radius: float = 1.2
## Qué tamaño tiene la bola al empezar a cargar (parte de [member orb_radius]).
@export_range(0.0, 1.0, 0.05) var start_size: float = 0.25
## Altura de la bola sobre el suelo (entre el suelo y su parte de abajo).
@export_range(0.0, 10.0, 0.05, "suffix:m") var orb_height: float = 0.6
## Cuánto late la bola (parte de su tamaño) y cuántas veces por segundo; late más deprisa al final.
@export_range(0.0, 0.5, 0.01) var pulse: float = 0.08
@export_range(0.0, 20.0, 0.1, "suffix:Hz") var pulse_rate: float = 4.0
## Cuánto pesa cada tick nuevo al estimar cómo se mueve el objetivo (1: solo el último; menos, más
## suave).
@export_range(0.05, 1.0, 0.05) var velocity_smoothing: float = 0.5
## Desde qué altura sobre el objetivo se busca el suelo donde va la bola.
@export_range(0.5, 20.0, 0.5, "suffix:m") var ground_probe: float = 2.0
## La explosión: su radio es el del área.
@export var shockwave: Shockwave
## Aro en el suelo que marca hasta dónde llega (un plano de 2 × 2).
@export var marker: GeometryInstance3D
## Aro que se llena desde el centro hasta el borde mientras carga (vacío: ninguno; con
## [code]ground_ring.gdshader[/code]: su [code]progress[/code] es la carga).
@export var charge_marker: GeometryInstance3D
## La bola (una esfera de radio 1, que crece).
@export var orb: GeometryInstance3D

var _phase: Phase = Phase.AIM
var _left: float = 0.0
var _point: Vector3 = Vector3.ZERO
var _last_target: Vector3 = Vector3.ZERO
var _target_velocity: Vector3 = Vector3.ZERO
var _has_last: bool = false
var _time: float = 0.0


func _ready() -> void:
	_hide()


func begin(target: Vector3) -> void:
	_last_target = target
	_has_last = true
	_target_velocity = Vector3.ZERO
	_time = 0.0
	_point = _aim_point(target)
	_phase = Phase.AIM
	_left = aim_time
	marker.visible = true
	orb.visible = true
	if charge_marker:
		charge_marker.visible = true
	_show(0.0)


func step(delta: float, target: Vector3) -> bool:
	_left -= delta
	_time += delta
	boss.move_flat(Vector3.ZERO)
	_track(delta, target)
	match _phase:
		Phase.AIM:
			_point = _aim_point(target)
			boss.face_toward(_point, delta)
			boss.squash(crouch)
			_show(0.0)
			if _left <= 0.0:
				_phase = Phase.LOCKED
				_left = lock_time
		Phase.LOCKED:
			_show(1.0 - maxf(_left, 0.0) / maxf(lock_time, 0.001))
			if _left <= 0.0:
				_burst()
		Phase.RECOVERY:
			boss.squash(lerpf(crouch, 1.0, 1.0 - maxf(_left, 0.0) / maxf(recovery, 0.001)))
			if _left <= 0.0:
				return true
	return false


func cancel() -> void:
	_hide()
	shockwave.stop()
	boss.squash(1.0)


## Dónde está (o estará) la bola ahora: el centro del área, en el suelo.
func get_point() -> Vector3:
	return _point


func get_phase() -> Phase:
	return _phase


## Hacia dónde va el jugador: su posición más su movimiento en [member lead_time], a lo sumo a
## [member max_distance] del jefe y en el suelo de debajo (aunque el jugador esté saltando).
func _aim_point(target: Vector3) -> Vector3:
	var ahead := target + Vector3(_target_velocity.x, 0.0, _target_velocity.z) * lead_time
	var reach := flat(boss.global_position, ahead).limit_length(max_distance)
	var spot := Vector3(boss.global_position.x + reach.x, target.y, boss.global_position.z + reach.z)
	return _ground_below(spot)


## El suelo bajo [param spot], buscado desde [member ground_probe] por encima (sin suelo, el mismo
## punto).
func _ground_below(spot: Vector3) -> Vector3:
	if not boss.is_inside_tree():
		return spot
	var from := spot + Vector3.UP * ground_probe
	var to := spot + Vector3.DOWN * ground_probe * 10.0
	var query := PhysicsRayQueryParameters3D.create(from, to, PhysicsLayers.mask(PhysicsLayers.WORLD))
	var hit := boss.get_world_3d().direct_space_state.intersect_ray(query)
	return hit.position if not hit.is_empty() else spot


## Lo que se mueve el objetivo (suavizado), de un tick al siguiente.
func _track(delta: float, target: Vector3) -> void:
	if _has_last and delta > 0.0:
		_target_velocity = _target_velocity.lerp((target - _last_target) / delta, velocity_smoothing)
	_last_target = target
	_has_last = true


## El área, la bola y el aro de carga en [member _point], con la carga en [param progress] (0–1):
## la bola crece y late más deprisa, y el aro se acerca al borde.
func _show(progress: float) -> void:
	marker.global_position = _point
	marker.scale = Vector3.ONE * shockwave.radius
	if charge_marker:
		charge_marker.global_position = _point
		charge_marker.scale = marker.scale
		charge_marker.set_instance_shader_parameter(&"progress", progress)
	var beat := 1.0 + pulse * sin(_time * TAU * pulse_rate * (1.0 + progress))
	var radius := orb_radius * lerpf(start_size, 1.0, progress) * beat
	orb.global_position = _point + Vector3.UP * (orb_height + radius)
	orb.scale = Vector3.ONE * radius


func _burst() -> void:
	_hide()
	shockwave.start(_point, boss.get_contact_damage() * damage_factor)
	_phase = Phase.RECOVERY
	_left = recovery


func _hide() -> void:
	if marker:
		marker.visible = false
	if orb:
		orb.visible = false
	if charge_marker:
		charge_marker.visible = false
