class_name DaggerRainAbility
extends CharacterAbility
## Lluvia de dagas (el Pícaro): durante unos segundos lanza ráfagas de dagas en círculo a su
## alrededor, cada una algo girada respecto a la anterior (una espiral). Pegan con el daño % y el
## crítico del jugador. Sus dagas son un arma propia ([member weapon_data], que no sale al subir de
## nivel): su daño, velocidad y alcance van ahí.

## El arma de sus dagas.
@export var weapon_data: WeaponData
## Segundos que dura, cada cuánto sale una ráfaga y cuántas dagas lleva cada una.
@export_range(0.5, 20.0, 0.1, "suffix:s") var duration: float = 0.0
@export_range(0.02, 2.0, 0.01, "suffix:s") var interval: float = 0.0
@export_range(1, 64, 1) var daggers_per_volley: int = 0
## Lo que gira cada ráfaga respecto a la anterior.
@export_range(0.0, 180.0, 0.5, "suffix:°") var spin: float = 0.0

var _weapon: ProjectileWeapon
var _left: float = 0.0
var _next: float = 0.0
var _angle: float = 0.0


func _ready() -> void:
	set_physics_process(false)


func activate(owner_player: Player) -> void:
	super(owner_player)
	_weapon = weapon_data.scene.instantiate() as ProjectileWeapon
	_weapon.setup(weapon_data, player.stats)
	add_child(_weapon)
	# Solo dispara cuando lo pide la lluvia, no por su cuenta.
	_weapon.disarm()


func _physics_process(delta: float) -> void:
	_left -= delta
	_next -= delta
	while _next <= 0.0 and _left > 0.0:
		_volley()
		_next += interval
	if _left <= 0.0:
		set_physics_process(false)


## ¿Sigue lloviendo?
func is_raining() -> bool:
	return _left > 0.0


## Su arma (para los tests).
func get_weapon() -> ProjectileWeapon:
	return _weapon


func _use() -> void:
	_left = duration
	_next = 0.0
	set_physics_process(true)


## Una ráfaga: [member daggers_per_volley] dagas repartidas en círculo, girada [member spin].
func _volley() -> void:
	for index: int in daggers_per_volley:
		var angle := _angle + TAU * index / daggers_per_volley
		_weapon.fire_toward(Vector3(sin(angle), 0.0, cos(angle)))
	_angle = wrapf(_angle + deg_to_rad(spin), 0.0, TAU)
