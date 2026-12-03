class_name CameraRig
extends Node3D
## Cámara en tercera persona: orbita alrededor del jugador con el ratón o el stick derecho del mando
## y se aleja un poco con su nivel. El brazo solo choca con el mundo, para no meterse en paredes ni en
## el suelo.
##
## Va suelta (top_level) y sin interpolación de física: se mueve en _process siguiendo la posición
## interpolada del jugador, así va fluida a cualquier tasa de refresco.

## Parámetros de la cámara ([code]data/player/camera.tres[/code]).
@export var data: CameraData
## Nodo al que sigue (el jugador). Sin objetivo, orbita alrededor de donde esté.
@export var target: Node3D
## Nivel del personaje. Para probar la curva, cámbialo en vivo desde el inspector remoto.
@export_range(1, 100, 1, "or_greater") var level: int = 1:
	set(value):
		level = value
		if is_node_ready() and data != null:
			_apply_distance()

var _yaw: float = 0.0
var _pitch: float = 0.0
## Hasta dónde dibuja (0: lo de serie, [member CameraData.view_distance]).
var _view_distance: float = 0.0

@onready var _spring_arm: SpringArm3D = %SpringArm3D
@onready var _camera: Camera3D = %Camera3D


func _ready() -> void:
	if data == null:
		push_error("CameraRig: falta 'data' (CameraData).")
		set_process(false)
		set_process_unhandled_input(false)
		return
	_camera.fov = data.fov
	set_view_distance(_view_distance)
	_yaw = target.global_rotation.y if target else rotation.y
	_pitch = data.initial_pitch
	_apply_rotation()
	_apply_distance()
	_follow_target()


func _process(delta: float) -> void:
	_follow_target()
	_look_with_stick(delta)
	_update_fov(delta)


## Hasta dónde dibuja la cámara (lo de más allá no se dibuja: ahorra gráfica). 0: lo de serie. Se
## puede llamar antes de que esté lista (el primer mapa se pone antes que el jugador).
func set_view_distance(meters: float) -> void:
	_view_distance = meters
	if is_node_ready() and data:
		_camera.far = _view_distance if _view_distance > 0.0 else data.view_distance


## Hasta dónde dibuja ahora.
func get_view_distance() -> float:
	return _camera.far


func _unhandled_input(event: InputEvent) -> void:
	var motion := event as InputEventMouseMotion
	if motion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		# screen_relative no depende del escalado de la ventana: misma sensibilidad a cualquier resolución.
		rotate_view(motion.screen_relative)


## Gira la vista según un movimiento de ratón en píxeles (x: giro, y: inclinación), con la
## sensibilidad y el eje vertical de las opciones.
func rotate_view(pixels: Vector2) -> void:
	var settings := Save.settings
	var factor := settings.mouse_sensitivity if settings else 1.0
	_turn(pixels * deg_to_rad(data.mouse_sensitivity * factor))


## Giro horizontal de la cámara en radianes: define el «adelante» del movimiento.
func get_yaw() -> float:
	return _yaw


## Gira según el stick derecho en [param delta] segundos: lo empujado (con su curva) por la velocidad
## de la cámara y la sensibilidad del mando de las opciones.
func _look_with_stick(delta: float) -> void:
	var stick := Input.get_vector(InputActions.LOOK_LEFT, InputActions.LOOK_RIGHT, InputActions.LOOK_UP, InputActions.LOOK_DOWN)
	if stick == Vector2.ZERO:
		return
	var settings := Save.settings
	var factor := settings.stick_sensitivity if settings else 1.0
	var push := stick * pow(stick.length(), data.stick_curve - 1.0)
	_turn(Vector2(deg_to_rad(data.stick_speed.x), deg_to_rad(data.stick_speed.y)) * push * factor * delta)


## Gira [param radians] (x: hacia la derecha; y: hacia abajo), con el eje vertical de las opciones.
func _turn(radians: Vector2) -> void:
	var settings := Save.settings
	var vertical := -radians.y if settings and settings.invert_y else radians.y
	_yaw = wrapf(_yaw - radians.x, -PI, PI)
	_pitch = clampf(_pitch - vertical, data.pitch_min, data.pitch_max)
	_apply_rotation()


func _apply_rotation() -> void:
	rotation = Vector3(_pitch, _yaw, 0.0)


func _apply_distance() -> void:
	_spring_arm.spring_length = data.distance_at(level)


## Abre el FOV con la velocidad horizontal del objetivo (si es un cuerpo que se mueve), suavizado.
func _update_fov(delta: float) -> void:
	var body := target as CharacterBody3D
	var speed := Vector2(body.velocity.x, body.velocity.z).length() if body else 0.0
	var weight := 1.0 - exp(-data.fov_smoothing * delta)
	_camera.fov = lerpf(_camera.fov, data.fov_at(speed), weight)


func _follow_target() -> void:
	if target == null:
		return
	var feet := target.get_global_transform_interpolated().origin
	global_position = feet + Vector3.UP * data.pivot_height
