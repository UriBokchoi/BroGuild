class_name CurseAbility
extends CharacterAbility
## Maldición (el Brujo): los enemigos a su alrededor (hasta [member radius]) reciben un
## [member vulnerability] % más de daño durante [member duration] segundos, y se ven morados (una capa
## encima, como el destello de los golpes; al acabar, vuelve la que tenían, como el brillo de un
## élite). Lanzarla otra vez alarga la de los que ya la tenían.

## Hasta dónde llega, cuánto daño de más reciben y cuánto dura.
@export_range(1.0, 100.0, 0.5, "suffix:m") var radius: float = 0.0
@export_range(0.0, 500.0, 1.0, "suffix:%") var vulnerability: float = 0.0
@export_range(0.5, 60.0, 0.5, "suffix:s") var duration: float = 0.0
## La capa que tiñe a los malditos.
@export var overlay: Material
## A quién alcanza (capas de hurtbox) y cuántos mira como mucho.
@export_flags_3d_physics var hit_mask: int = 0
@export_range(1, 2048, 1) var max_results: int = 512
## Segundos que espera, como mucho, a que acabe el destello de un golpe para devolver la capa.
@export_range(0.05, 2.0, 0.05, "suffix:s") var restore_wait: float = 0.5

## Malditos y los segundos que les quedan.
var _cursed: Dictionary[Enemy, float] = {}
## Capa que tenía cada malla de un maldito (para devolvérsela).
var _saved: Dictionary[GeometryInstance3D, Material] = {}
## Mallas cuya maldición acabó en mitad de un destello: su capa y lo que queda por esperar (al
## acabar el destello vuelve la morada, y entonces se cambia por la suya).
var _pending: Dictionary[GeometryInstance3D, Material] = {}
var _pending_left: Dictionary[GeometryInstance3D, float] = {}
var _sphere := SphereShape3D.new()
var _query := PhysicsShapeQueryParameters3D.new()


func _ready() -> void:
	_query.shape = _sphere
	_query.collide_with_areas = true
	_query.collide_with_bodies = false
	set_physics_process(false)


func _physics_process(delta: float) -> void:
	for enemy: Enemy in _cursed.keys():
		var left: float = _cursed[enemy] - delta
		if left > 0.0 and is_instance_valid(enemy) and enemy.is_alive():
			_cursed[enemy] = left
		else:
			_lift(enemy)
	_restore_pending(delta)
	if _cursed.is_empty() and _pending.is_empty():
		set_physics_process(false)


func deactivate() -> void:
	for enemy: Enemy in _cursed.keys():
		_lift(enemy)
	super()


## ¿Está maldito [param enemy]?
func is_cursed(enemy: Enemy) -> bool:
	return _cursed.has(enemy)


func _use() -> void:
	_sphere.radius = radius
	_query.transform = Transform3D(Basis.IDENTITY, player.global_position)
	_query.collision_mask = hit_mask
	for result: Dictionary in get_world_3d().direct_space_state.intersect_shape(_query, max_results):
		var hurtbox := result["collider"] as HurtboxComponent
		var enemy := hurtbox.owner as Enemy if hurtbox else null
		if enemy and enemy.is_alive():
			_curse(enemy)
	if not _cursed.is_empty():
		set_physics_process(true)


func _curse(enemy: Enemy) -> void:
	if not _cursed.has(enemy):
		enemy.health.stats.add_modifier(StatModifier.create(&"vulnerability", StatModifier.Kind.FLAT, vulnerability), self)
		for node: Node in enemy.visual.find_children("*", "GeometryInstance3D", true, false):
			var mesh := node as GeometryInstance3D
			_saved[mesh] = mesh.material_overlay
			mesh.material_overlay = overlay
	_cursed[enemy] = duration


## Le quita la maldición a [param enemy]: el daño de más y el color.
func _lift(enemy: Enemy) -> void:
	_cursed.erase(enemy)
	if not is_instance_valid(enemy):
		return
	enemy.health.stats.remove_modifiers_from(self)
	for node: Node in enemy.visual.find_children("*", "GeometryInstance3D", true, false):
		var mesh := node as GeometryInstance3D
		if not _saved.has(mesh):
			continue
		if mesh.material_overlay == overlay:
			mesh.material_overlay = _saved[mesh]
		else:
			# Destellando: al acabar, el destello le devolverá la morada.
			_pending[mesh] = _saved[mesh]
			_pending_left[mesh] = restore_wait
		_saved.erase(mesh)


## Devuelve su capa a las mallas en espera cuando el destello les devuelve la morada.
func _restore_pending(delta: float) -> void:
	for mesh: GeometryInstance3D in _pending.keys():
		_pending_left[mesh] -= delta
		var done := not is_instance_valid(mesh) or _pending_left[mesh] <= 0.0
		if not done and mesh.material_overlay == overlay:
			mesh.material_overlay = _pending[mesh]
			done = true
		if done:
			_pending.erase(mesh)
			_pending_left.erase(mesh)
