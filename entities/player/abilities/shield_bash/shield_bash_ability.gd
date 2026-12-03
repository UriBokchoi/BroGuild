class_name ShieldBashAbility
extends CharacterAbility
## Escudazo (el Guerrero): carga recta ([ChargeState], su estado) sin recibir daño y arrolla lo que
## pilla por el camino: le quita una parte de su vida máxima (a los jefes, mucho menos) y lo aparta
## hacia delante y a los lados. Cada uno, una vez por carga.

## Parte de la vida máxima que quita (a los jefes, la suya).
@export_range(0.0, 1.0, 0.01) var health_fraction: float = 0.0
@export_range(0.0, 1.0, 0.005) var boss_health_fraction: float = 0.0
## Hasta dónde alcanza desde el centro del jugador, a qué altura está ese centro y el empuje.
@export_range(0.5, 10.0, 0.1, "suffix:m") var reach: float = 1.5
@export_range(0.0, 3.0, 0.05, "suffix:m") var center_height: float = 0.9
@export_range(0.0, 50.0, 0.5, "suffix:m/s") var knockback: float = 0.0
## Segundos de más sin recibir daño al acabar la carga.
@export_range(0.0, 2.0, 0.05, "suffix:s") var grace_time: float = 0.2
## A quién golpea (capas de hurtbox) y cuántos mira como mucho en cada tick.
@export_flags_3d_physics var hit_mask: int = 0
@export_range(1, 512, 1) var max_results: int = 64

## Hurtbox ya golpeadas en esta carga (por id de instancia).
var _hit: Dictionary[int, bool] = {}
var _sphere := SphereShape3D.new()
var _query := PhysicsShapeQueryParameters3D.new()


func _ready() -> void:
	_query.shape = _sphere
	_query.collide_with_areas = true
	_query.collide_with_bodies = false
	set_physics_process(false)


func _physics_process(_delta: float) -> void:
	if player.movement.current != movement_state:
		set_physics_process(false)
		return
	_ram()


## ¿Está cargando ahora?
func is_charging() -> bool:
	return player != null and player.movement.current == movement_state


func _use() -> void:
	_hit.clear()
	var charge := movement_state as ChargeState
	player.health.make_invulnerable(charge.duration + grace_time)
	player.movement.transition_to(charge)
	set_physics_process(true)
	_ram()


## Golpea a lo que tiene delante y aún no ha golpeado en esta carga.
func _ram() -> void:
	var charge := movement_state as ChargeState
	var center := player.global_position + Vector3.UP * center_height
	_sphere.radius = reach
	_query.transform = Transform3D(Basis.IDENTITY, center)
	_query.collision_mask = hit_mask
	for result: Dictionary in get_world_3d().direct_space_state.intersect_shape(_query, max_results):
		var hurtbox := result["collider"] as HurtboxComponent
		if hurtbox == null or _hit.has(hurtbox.get_instance_id()):
			continue
		_hit[hurtbox.get_instance_id()] = true
		var boss := hurtbox.owner != null and hurtbox.owner.is_in_group(Boss.GROUP)
		var damage := hurtbox.health.get_maximum() * (boss_health_fraction if boss else health_fraction)
		var aside := DamageCalc.push(center, hurtbox.get_center(), 1.0)
		var push := (charge.direction + aside).normalized() * knockback
		hurtbox.receive(DamageInfo.create(damage, false, self, push))
