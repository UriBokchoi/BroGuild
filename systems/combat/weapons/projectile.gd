@abstract
class_name Projectile
extends Node3D
## Un proyectil. Vuela recto y cada tick traza un rayo por el tramo que recorre (o, con grosor,
## barre una esfera: [method ProjectileWeapon.hit_radius]), así no atraviesa nada aunque vaya muy
## rápido ni aunque salga desde dentro de un enemigo. Se reutiliza: al terminar se oculta y avisa
## con finished.

signal finished

## Capas que detiene: las hurtbox de sus objetivos ([code]enemy_hurtbox[/code] o
## [code]player_hurtbox[/code]) y el mundo.
@export_flags_3d_physics var hit_mask: int = 0

## Arma que lo lanzó (su daño, sus stats y las de quien la lleva).
var weapon: ProjectileWeapon
var velocity: Vector3 = Vector3.ZERO
## A quién se lanzó (para los que lo persiguen). Puede quedarse vacío o dejar de valer.
var chase_target: Node3D
## ¿Fue crítico su último golpe ([method strike])?
var last_critical: bool = false

var _life: float = 0.0
var _query := PhysicsRayQueryParameters3D.new()
## Con grosor: la esfera que barre su tramo.
var _sweep := PhysicsShapeQueryParameters3D.new()
var _sphere := SphereShape3D.new()
var _hit_radius: float = 0.0
var _exclude: Array[RID] = []
var _rng: RandomNumberGenerator


func _ready() -> void:
	# Vuela por el mundo, no pegado a quien lo lanza.
	top_level = true
	_query.collide_with_areas = true
	_query.collide_with_bodies = true
	# Si sale desde dentro de un enemigo (pegado a quien lo lanza), también le da.
	_query.hit_from_inside = true
	_sweep.shape = _sphere
	_sweep.collide_with_areas = true
	_sweep.collide_with_bodies = true
	_rng = Rng.stream(Rng.Stream.COMBAT)
	_stop()


func _physics_process(delta: float) -> void:
	_life -= delta
	if _life <= 0.0:
		_finish()
		return
	var from := global_position
	var motion := velocity * delta
	var hit := _sweep_hit(from, motion) if _hit_radius > 0.0 else _ray_hit(from, motion)
	if hit.is_empty():
		global_position = from + motion
		return
	var point: Vector3 = hit["position"]
	global_position = point
	var hurtbox := hit["collider"] as HurtboxComponent
	if hurtbox:
		_impact(hurtbox, point)
	else:
		_impact_world(point)


## Lo lanza [param from_weapon] desde [param origin] hacia [param direction] (normalizada).
func launch(from_weapon: ProjectileWeapon, origin: Vector3, direction: Vector3) -> void:
	weapon = from_weapon
	global_position = origin
	velocity = direction * weapon.projectile_speed()
	_life = weapon.duration()
	_hit_radius = weapon.hit_radius()
	if _hit_radius > 0.0:
		_sphere.radius = _hit_radius
	_exclude.clear()
	_face(direction)
	visible = true
	set_physics_process(true)
	reset_physics_interpolation()
	_launched()


## Golpea a [param hurtbox] con el daño del arma (y el daño %, el crítico y el empuje % de quien la
## lleva), empujándolo desde [param origin] (por defecto, desde donde está el proyectil).
func strike(hurtbox: HurtboxComponent, origin: Vector3 = Vector3.INF) -> float:
	var from := global_position if origin == Vector3.INF else origin
	var push := DamageCalc.push(from, hurtbox.get_center(), weapon.knockback())
	var info := DamageCalc.attack(weapon.damage(), weapon.offense(), _rng, self, push)
	last_critical = info.critical
	return hurtbox.receive(info)


## A partir de ahora, el rayo ya no se para en [param hurtbox] (ya le dio).
func ignore(hurtbox: HurtboxComponent) -> void:
	_exclude.append(hurtbox.get_rid())


## ¿Ya le dio a [param hurtbox]?
func ignores(hurtbox: HurtboxComponent) -> bool:
	return _exclude.has(hurtbox.get_rid())


## Olvida a quién le dio: puede volver a dar a todos (el hacha, al volver).
func clear_ignored() -> void:
	_exclude.clear()


## Cambia de rumbo hacia [param direction], a la misma velocidad.
func redirect(direction: Vector3) -> void:
	velocity = direction.normalized() * velocity.length()
	_face(direction)


## Vuelve a contar su vida desde el principio (al rebotar, por ejemplo).
func renew_life() -> void:
	_life = weapon.duration()


## Lo retira antes de tiempo (su arma dejó de atacar): termina sin hacer nada más.
func recall() -> void:
	_finish()


## El primer choque del rayo de [param from] a [param from] + [param motion] (vacío: ninguno).
func _ray_hit(from: Vector3, motion: Vector3) -> Dictionary:
	_query.from = from
	_query.to = from + motion
	_query.collision_mask = hit_mask
	_query.exclude = _exclude
	return get_world_3d().direct_space_state.intersect_ray(_query)


## El primer choque de la esfera que barre de [param from] a [param from] + [param motion], con el
## centro de la esfera al tocar como [code]position[/code] (vacío: ninguno). Si ya toca algo al
## salir, choca ahí mismo (el barrido de Jolt no ve lo que ya toca al empezar).
func _sweep_hit(from: Vector3, motion: Vector3) -> Dictionary:
	var space := get_world_3d().direct_space_state
	_sweep.collision_mask = hit_mask
	_sweep.exclude = _exclude
	_sweep.motion = Vector3.ZERO
	_sweep.transform = Transform3D(Basis.IDENTITY, from)
	var at := from
	var contact := space.get_rest_info(_sweep)
	if contact.is_empty():
		_sweep.motion = motion
		var fractions := space.cast_motion(_sweep)
		if fractions[1] >= 1.0:
			return {}
		# Con qué choca: lo más cercano a la esfera ya tocando.
		at = from + motion * fractions[0]
		_sweep.motion = Vector3.ZERO
		_sweep.transform = Transform3D(Basis.IDENTITY, from + motion * fractions[1])
		contact = space.get_rest_info(_sweep)
		if contact.is_empty():
			return {}
	var collider_id: int = contact["collider_id"]
	return {"position": at, "collider": instance_from_id(collider_id)}


## Termina: se oculta y vuelve al pool.
func _finish() -> void:
	_stop()
	finished.emit()


## Dio a [param hurtbox] en [param point].
@abstract func _impact(hurtbox: HurtboxComponent, point: Vector3) -> void


## Dio al mundo en [param point]. Por defecto, termina.
func _impact_world(_point: Vector3) -> void:
	_finish()


## Acaba de salir (para preparar lo propio de cada proyectil).
func _launched() -> void:
	pass


## Deja de volar y de animarse, y se oculta.
func _stop() -> void:
	set_physics_process(false)
	set_process(false)
	visible = false


func _face(direction: Vector3) -> void:
	var up := Vector3.UP if absf(direction.normalized().y) < 0.99 else Vector3.FORWARD
	global_basis = Basis.looking_at(direction, up)
