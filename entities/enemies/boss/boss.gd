class_name Boss
extends Enemy
## Un jefe (GDD §9): un Enemy grande que persigue al jugador y, cada poco, hace uno de sus ataques
## (sus hijos BossAttack), elegido al azar por peso. Mientras ataca no persigue: el ataque mueve el
## cuerpo.
##
## Con poca vida entra en rabia: va más rápido y ataca más a menudo. Pide refuerzos con
## summon_requested y el BossEncounter los saca. Una bomba no lo mata de golpe. Si se queda muy
## lejos del jugador, se hunde en el suelo y vuelve a salir cerca de él.

## Pide [param count] enemigos de [param enemy] alrededor de [param center], entre
## [param min_distance] y [param max_distance].
signal summon_requested(enemy: EnemyData, count: int, center: Vector3, min_distance: float, max_distance: float)

## Grupo de los jefes en juego (también los minibosses), para fijarlos como objetivo.
const GROUP := &"bosses"

## Segundos persiguiendo entre un ataque y el siguiente.
@export_range(0.1, 30.0, 0.1, "suffix:s") var attack_interval: float = 4.0
## Lo mismo con rabia.
@export_range(0.1, 30.0, 0.1, "suffix:s") var enraged_attack_interval: float = 2.5
## Parte de su vida por debajo de la cual entra en rabia (0 = nunca).
@export_range(0.0, 1.0, 0.05) var enrage_below: float = 0.5
## Mejoras de la rabia (hasta que vuelva a salir).
@export var enrage: StatModifierSet
## Material encima de sus mallas con rabia.
@export var enrage_overlay: Material
## Cuánto más ancho se pone al aplastarse, por cada parte de alto que pierde ([method squash]).
@export_range(0.0, 2.0, 0.05) var squash_widen: float = 0.5
## Tamaño respecto al de su escena (modelo, formas y masa), puesto al salir.
@export_range(0.25, 4.0, 0.05) var boss_size: float = 1.0

@export_group("teleport")
## Si se queda más lejos que esto del jugador (en el suelo, sin contar la altura), se hunde y vuelve a
## salir cerca (0: nunca).
@export_range(0.0, 300.0, 1.0, "suffix:m") var teleport_distance: float = 0.0
## A qué distancia del jugador vuelve a salir (por el lado por el que venía).
@export_range(1.0, 60.0, 0.5, "suffix:m") var teleport_reach: float = 12.0
## Segundos que tarda en hundirse; luego sale como al aparecer.
@export_range(0.05, 5.0, 0.05, "suffix:s") var teleport_time: float = 0.8
## Altura desde la que busca el suelo donde volver a salir, sobre el jugador (si el jugador está
## subido a algo, sale abajo).
@export_range(0.5, 20.0, 0.5, "suffix:m") var teleport_probe: float = 1.0

var _attacks: Array[BossAttack] = []
var _attack: BossAttack
var _until_attack: float = 0.0
var _enraged: bool = false
## Segundos que le quedan hundiéndose para volver a salir cerca (0: no se está moviendo así).
var _teleport_left: float = 0.0
var _teleport_to: Vector3 = Vector3.ZERO


func _ready() -> void:
	add_to_group(GROUP)
	for child: Node in get_children():
		var attack := child as BossAttack
		if attack:
			attack.boss = self
			_attacks.append(attack)
	super()
	health.health_changed.connect(_on_health_changed)
	health.died.connect(_stop_attack)


func spawn(feet: Vector3) -> void:
	super(feet)
	# Cada vez: al volver al pool el modelo vuelve a su escala de serie.
	_resize(boss_size)
	_enraged = false
	_teleport_left = 0.0
	_set_overlay(null)
	_until_attack = attack_interval


func deactivate() -> void:
	_stop_attack()
	super()


func is_boss() -> bool:
	return true


func is_enraged() -> bool:
	return _enraged


## Ataque que está haciendo ahora, o [code]null[/code] si persigue.
func get_attack() -> BossAttack:
	return _attack


## Daño al tocar con sus stats de ahora (con el escalado de la dificultad): la base del daño de sus
## ataques.
func get_contact_damage() -> float:
	return _stats.contact_damage


## Empuje al tocar: la base del de sus ataques.
func get_contact_knockback() -> float:
	return _stats.knockback


## Cambia su velocidad horizontal (la vertical es de la física).
func move_flat(velocity: Vector3) -> void:
	linear_velocity = Vector3(velocity.x, linear_velocity.y, velocity.z)


## Gira el modelo hacia [param point] con su rapidez de giro.
func face_toward(point: Vector3, delta: float) -> void:
	_face(point - global_position, delta)


## Aplasta el modelo: [param factor] veces su alto (y algo más ancho). 1 = normal.
func squash(factor: float) -> void:
	var widen := 1.0 + (1.0 - factor) * squash_widen
	visual.scale = _rest_scale * _size * Vector3(widen, factor, widen)


## Pide refuerzos (ver [signal summon_requested]).
func summon(enemy: EnemyData, count: int, min_distance: float, max_distance: float) -> void:
	summon_requested.emit(enemy, count, global_position, min_distance, max_distance)


func physics_step(
	delta: float,
	target: Vector3,
	has_target: bool,
	neighbors: PackedVector3Array,
	footholds: PackedVector3Array,
) -> void:
	if _teleport_left > 0.0 and not health.is_dead():
		_teleport_step(delta)
		return
	if _attack and not health.is_dead():
		if _attack.step(delta, target):
			_attack = null
			_until_attack = enraged_attack_interval if _enraged else attack_interval
		return
	super(delta, target, has_target, neighbors, footholds)
	if health.is_dead() or not has_target:
		return
	if is_too_far(target):
		_begin_teleport(target)
		return
	_until_attack -= delta
	if _until_attack <= 0.0:
		_start_attack(target)


## ¿Está tan lejos de [param target] que debería volver a salir cerca?
func is_too_far(target: Vector3) -> bool:
	if teleport_distance <= 0.0 or is_appearing():
		return false
	return Vector2(global_position.x - target.x, global_position.z - target.z).length() > teleport_distance


## ¿Se está hundiendo para volver a salir cerca del jugador?
func is_teleporting() -> bool:
	return _teleport_left > 0.0


## Empieza a hundirse (sin hacer ni recibir daño) para salir a [member teleport_reach] de
## [param target], por el lado por el que venía.
func _begin_teleport(target: Vector3) -> void:
	_stop_attack()
	var away := Vector3(global_position.x - target.x, 0.0, global_position.z - target.z)
	var side := away.normalized() if away.length_squared() > 0.0001 else Vector3.FORWARD
	_teleport_to = _ground_near(target + side * teleport_reach, target.y)
	_teleport_left = teleport_time
	linear_velocity = Vector3.ZERO
	hurtbox.set_deferred(&"monitorable", false)
	contact_hitbox.set_deferred(&"monitoring", false)


func _teleport_step(delta: float) -> void:
	move_flat(Vector3.ZERO)
	_teleport_left -= delta
	if _teleport_left > 0.0:
		_show_appearing(_teleport_left / teleport_time)
		return
	_teleport_left = 0.0
	global_position = _teleport_to
	linear_velocity = Vector3.ZERO
	reset_physics_interpolation()
	hurtbox.set_deferred(&"monitorable", true)
	contact_hitbox.set_deferred(&"monitoring", true)
	_start_appearing()


## El suelo bajo [param spot], buscado desde un poco por encima de [param height] (la del jugador);
## sin suelo, [param spot] a esa altura.
func _ground_near(spot: Vector3, height: float) -> Vector3:
	var from := Vector3(spot.x, height + teleport_probe, spot.z)
	var to := Vector3(spot.x, height - teleport_probe * 50.0, spot.z)
	var query := PhysicsRayQueryParameters3D.create(from, to, PhysicsLayers.mask(PhysicsLayers.WORLD))
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	return hit.position if not hit.is_empty() else Vector3(spot.x, height, spot.z)


func _start_attack(target: Vector3) -> void:
	var choices: Array[BossAttack] = []
	choices.assign(_attacks.filter(
		func(attack: BossAttack) -> bool: return attack.weight > 0.0 and (_enraged or not attack.enraged_only)
	))
	var total := 0.0
	for attack: BossAttack in choices:
		total += attack.weight
	var roll := rng.randf() * total
	for attack: BossAttack in choices:
		roll -= attack.weight
		if roll < 0.0:
			_attack = attack
			break
	if _attack == null:
		_until_attack = attack_interval
		return
	_attack.begin(target)


func _stop_attack() -> void:
	if _attack:
		_attack.cancel()
		_attack = null
	squash(1.0)


func _set_overlay(material: Material) -> void:
	for mesh: GeometryInstance3D in _meshes:
		mesh.material_overlay = material


func _on_health_changed(current: float, maximum: float) -> void:
	if _enraged or health.is_dead() or maximum <= 0.0 or current / maximum > enrage_below:
		return
	_enraged = true
	if enrage:
		_add_modifiers(enrage)
	_set_overlay(enrage_overlay)
