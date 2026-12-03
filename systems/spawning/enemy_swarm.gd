class_name EnemySwarm
extends Node3D
## Los enemigos en juego. Los saca de un pool por tipo (spawn), los mueve a todos en un solo bucle y
## los devuelve al pool al terminar de morir. Quien decide cuándo y dónde salen solo llama a spawn.
##
## Para que aguante cientos, cada enemigo recalcula su rumbo una vez cada steering_slices ticks (los
## jefes, en todos) y los vecinos se buscan con un SpatialHash en vez de comparar todos con todos.
## También puede parar el tiempo (freeze_for): todos quietos, disparos incluidos; y aturdir a uno
## (stun, también por EventBus.enemy_stun_requested): quieto un rato, salvo los jefes.

signal enemy_spawned(enemy: Enemy)
signal enemy_despawned(enemy: Enemy)

## Marca de un enemigo apoyado en el [SpatialHash] (sirve de apoyo para trepar).
const SETTLED_TAG: int = 1

## A quién persiguen (el jugador). Vacío: se quedan quietos.
@export var target: Node3D
## Lado de las celdas del [SpatialHash]; parecido al radio de separación de los enemigos.
@export_range(0.5, 10.0, 0.1, "suffix:m") var cell_size: float = 1.2
## Cada cuántos ticks recalcula su rumbo cada enemigo (1 = en todos; 3 = un tercio en cada tick).
@export_range(1, 8, 1) var steering_slices: int = 3
## Vecinos que mira cada enemigo como mucho (en una multitud bastan unos pocos).
@export_range(1, 64, 1) var max_neighbors: int = 8
## Un enemigo que cae por debajo de esta altura se retira (se cayó del mapa).
@export_range(-1000.0, 0.0, 1.0, "suffix:m") var kill_height: float = -50.0
## Proyectiles de enemigos en vuelo a la vez como mucho (con el máximo, los disparos nuevos no
## salen). 0 = sin máximo.
@export_range(0, 2000, 1, "or_greater") var projectile_limit: int = 80

## Proyectiles de los enemigos: viven aquí y no en quien dispara, así siguen volando aunque muera.
var projectiles: ProjectilePool

var _pools: Dictionary[StringName, NodePool] = {}
var _active: Array[Enemy] = []
## Enemigos vivos como estaban al empezar el tick, marcando los apoyados.
var _hash: SpatialHash
## Índice en [member _hash] de cada enemigo de [member _active] (−1 si no está apuntado).
var _slots: PackedInt32Array = PackedInt32Array()
var _tick: int = 0
## Segundos que le quedan al tiempo parado (0 = corre).
var _frozen_left: float = 0.0
## Enemigos aturdidos y los segundos que les quedan.
var _stunned: Dictionary[Enemy, float] = {}


func _ready() -> void:
	_hash = SpatialHash.new(cell_size)
	projectiles = ProjectilePool.new()
	projectiles.name = "Projectiles"
	projectiles.limit = projectile_limit
	add_child(projectiles)
	EventBus.enemy_stun_requested.connect(stun)


func _physics_process(delta: float) -> void:
	_tick += 1
	if _frozen_left > 0.0:
		_frozen_left -= delta
		if _frozen_left <= 0.0:
			_set_frozen(false)
	_tick_stuns(delta)
	_index_enemies()
	var has_target := target != null
	var goal := target.global_position if has_target else Vector3.ZERO
	var slice := _tick % steering_slices
	var slice_delta := delta * steering_slices
	# Hacia atrás: un enemigo que termina de morir sale de la lista en mitad del bucle.
	for index: int in range(_active.size() - 1, -1, -1):
		var enemy := _active[index]
		var at := enemy.global_position
		if at.y < kill_height:
			_retire(enemy)
			continue
		if not enemy.is_alive():
			enemy.physics_step(delta, goal, has_target, PackedVector3Array(), PackedVector3Array())
			continue
		if enemy.is_frozen():
			continue
		var every_tick := enemy.steer_every_tick
		if not every_tick and index % steering_slices != slice:
			continue
		var neighbors := PackedVector3Array()
		var footholds := PackedVector3Array()
		for near: int in _hash.indices_near(at, enemy.separation_radius(), _slots[index], max_neighbors):
			var spot := _hash.position_at(near)
			neighbors.append(spot)
			if _hash.tag_at(near) == SETTLED_TAG:
				footholds.append(spot)
		enemy.physics_step(delta if every_tick else slice_delta, goal, has_target, neighbors, footholds)


## Apunta dónde está cada enemigo vivo y si está apoyado, como estaban al empezar el tick (así el
## resultado no depende del orden del bucle).
func _index_enemies() -> void:
	_hash.clear()
	_slots.resize(_active.size())
	for index: int in _active.size():
		var enemy := _active[index]
		_slots[index] = -1
		if enemy.is_alive():
			var tag := SETTLED_TAG if enemy.is_settled() else 0
			_slots[index] = _hash.insert(enemy, enemy.global_position, tag)


## Pone en juego un enemigo de [param enemy_data] con los pies en [param feet] y lo devuelve.
func spawn(enemy_data: EnemyData, feet: Vector3) -> Enemy:
	var enemy := _pool_for(enemy_data).acquire() as Enemy
	_active.append(enemy)
	enemy.spawn(feet)
	if is_frozen():
		enemy.set_frozen(true)
	enemy_spawned.emit(enemy)
	return enemy


## Retira a todos los enemigos en juego y sus proyectiles. Con [param keep_dying], los que están
## muriendo terminan de encoger (el jefe vencido).
func clear(keep_dying: bool = false) -> void:
	for index: int in range(_active.size() - 1, -1, -1):
		var enemy := _active[index]
		if keep_dying and not enemy.is_alive():
			continue
		_retire(enemy)
	projectiles.clear()


## Hace que todos los enemigos vivos se hundan en el suelo y desaparezcan en [param seconds] (al
## cambiar de mapa), y retira sus proyectiles. No mueren: ni sueltan botín ni cuentan.
func vanish_all(seconds: float) -> void:
	for enemy: Enemy in _active.duplicate():
		enemy.vanish(seconds)
	projectiles.clear()


## Para el tiempo [param seconds] segundos (o lo alarga): los enemigos, también los que salgan, se
## quedan quietos sin dañar ni atacar, y sus disparos se paran en el aire. Avisa al empezar y al
## acabar por [code]EventBus.time_stop_changed[/code].
func freeze_for(seconds: float) -> void:
	var was_frozen := is_frozen()
	_frozen_left = maxf(_frozen_left, seconds)
	if not was_frozen and is_frozen():
		_set_frozen(true)


func is_frozen() -> bool:
	return _frozen_left > 0.0


## Aturde a [param enemy] [param seconds] (o lo alarga): quieto y sin dañar, como con el tiempo
## parado. Al acabar vuelve, salvo que el tiempo siga parado. A los jefes y a los muertos, nada.
func stun(enemy: Enemy, seconds: float) -> void:
	if not is_instance_valid(enemy) or not enemy.is_alive() or enemy.is_boss():
		return
	var left: float = _stunned.get(enemy, 0.0)
	_stunned[enemy] = maxf(left, seconds)
	enemy.set_frozen(true)


func is_stunned(enemy: Enemy) -> bool:
	return _stunned.has(enemy)


## Descuenta los aturdidos; los que acaban (o mueren) vuelven a moverse si el tiempo corre.
func _tick_stuns(delta: float) -> void:
	for enemy: Enemy in _stunned.keys():
		var left: float = _stunned[enemy] - delta
		if left > 0.0 and enemy.is_alive():
			_stunned[enemy] = left
			continue
		_stunned.erase(enemy)
		if enemy.is_alive() and not is_frozen():
			enemy.set_frozen(false)


## Enemigos en juego ahora mismo (vivos o terminando de morir).
func active_count() -> int:
	return _active.size()


func get_active() -> Array[Enemy]:
	return _active.duplicate()


func _set_frozen(frozen: bool) -> void:
	for enemy: Enemy in _active:
		# Al volver el tiempo, los aturdidos siguen quietos hasta que se les pase.
		if enemy.is_alive() and (frozen or not _stunned.has(enemy)):
			enemy.set_frozen(frozen)
	projectiles.process_mode = Node.PROCESS_MODE_DISABLED if frozen else Node.PROCESS_MODE_INHERIT
	EventBus.time_stop_changed.emit(frozen)


func _pool_for(enemy_data: EnemyData) -> NodePool:
	if not _pools.has(enemy_data.id):
		_pools[enemy_data.id] = NodePool.new(_create.bind(enemy_data), self)
	return _pools[enemy_data.id]


func _create(enemy_data: EnemyData) -> Node:
	var enemy := enemy_data.scene.instantiate() as Enemy
	enemy.setup(enemy_data, projectiles)
	enemy.despawned.connect(_on_despawned)
	return enemy


func _retire(enemy: Enemy) -> void:
	enemy.deactivate()
	_on_despawned(enemy)


func _on_despawned(enemy: Enemy) -> void:
	_active.erase(enemy)
	_stunned.erase(enemy)
	_pools[enemy.data.id].release(enemy)
	enemy_despawned.emit(enemy)
