extends SceneTree
## Base de las simulaciones de equilibrio (tools/sim_*.gd). Monta cada escenario en un suelo plano
## con esbirros inmortales que persiguen al personaje (una horda en anillos o uno solo, el «jefe»),
## mide el daño por segundo y, al acabar todos, llama a [method _report] y sale. Cada simulación
## dice sus escenarios ([method _make_scenarios]) y qué lleva el personaje ([method _prepare]).
## No nombra tipos del juego porque se compila antes que los autoloads.

const CHARACTERS_DIR := "res://data/characters"
## Ticks de calentamiento y de medida (a 60 por segundo).
const WARMUP: int = 60
const MEASURE: int = 900
## Anillos de la horda (radio) y separación entre esbirros de un anillo.
const CROWD_RINGS: Array[float] = [2.5, 3.8, 5.1, 6.4, 7.7]
const CROWD_SPACING: float = 1.5
## Dónde está el enemigo solo (al alcance de un arma cuerpo a cuerpo).
const LONE_TARGET := Vector3(0.0, 0.0, -2.2)
const GROUND_SIZE := 120.0
const SWARMER := "res://data/enemies/swarmer.tres"

## Cada escenario: [code]key[/code] (dónde se apunta el resultado), [code]character[/code] (nombre
## en data/characters/), [code]crowd[/code] (horda o uno solo) y lo que use [method _prepare].
var _scenarios: Array[Dictionary] = []
var _index: int = -1
var _frame: int = 0
var _world: Node3D
var _swarm: Node3D
var _damage: float = 0.0
## Daño por segundo de cada tirada, por clave.
var _results: Dictionary[String, Array] = {}


func _initialize() -> void:
	_scenarios = _make_scenarios()


func _process(_delta: float) -> bool:
	if _index < 0:
		_next()
		return false
	_frame += 1
	var bus: Node = root.get_node(^"EventBus")
	if not bus.is_connected(&"enemy_damaged", _on_damaged):
		bus.connect(&"enemy_damaged", _on_damaged)
	if _frame == WARMUP + MEASURE:
		var key: String = _scenarios[_index]["key"]
		if not _results.has(key):
			_results[key] = []
		_results[key].append(_damage / (MEASURE / 60.0))
		_next()
	return false


## Los escenarios de la simulación.
func _make_scenarios() -> Array[Dictionary]:
	return []


## Prepara al personaje de [param player] para [param scenario] (armas, runas, objetos, nivel).
func _prepare(_player: Node3D, _scenario: Dictionary) -> void:
	pass


## Escribe los resultados ([member _results]).
func _report() -> void:
	pass


## Media de los daños por segundo de [param key].
func _mean(key: String) -> float:
	var values: Array = _results.get(key, [])
	if values.is_empty():
		return 0.0
	var sum := 0.0
	for value: float in values:
		sum += value
	return sum / values.size()


## Sube [param weapon] (un Weapon) a [param level] con mejoras tiradas con [param rng].
func _level_weapon(weapon: Node, level: int, rng: RandomNumberGenerator) -> void:
	var rarities: Resource = load("res://data/rarities/rarities.tres")
	var weapon_data: Resource = weapon.get(&"data")
	for _level: int in level - 1:
		weapon.call(&"add_upgrade", weapon_data.call(&"roll_upgrade", rarities.call(&"pick", rng), rng))


## Da a [param player] la runa [param rune_path] y la sube a [param level] con mejoras tiradas.
func _add_rune(player: Node3D, rune_path: String, level: int, rng: RandomNumberGenerator) -> void:
	var rarities: Resource = load("res://data/rarities/rarities.tres")
	var runes: Node = player.get(&"runes")
	var rune: Resource = load(rune_path)
	runes.call(&"add", rune)
	for _level: int in level - 1:
		runes.call(&"upgrade", rune, rune.call(&"roll_upgrade", rarities.call(&"pick", rng), rng))


## Lista de los .tres de [param dir], ordenada.
static func _resources_in(dir: String) -> PackedStringArray:
	var files := PackedStringArray()
	for file_name: String in ResourceLoader.list_directory(dir):
		if file_name.ends_with(".tres"):
			files.append("%s/%s" % [dir, file_name])
	files.sort()
	return files


func _on_damaged(_at: Vector3, amount: float, _info: RefCounted) -> void:
	if _frame > WARMUP:
		_damage += amount


func _next() -> void:
	if _world:
		_world.free()
		_world = null
	_index += 1
	if _index >= _scenarios.size():
		_report()
		quit()
		return
	_frame = 0
	_damage = 0.0
	var scenario := _scenarios[_index]
	var crowd: bool = scenario["crowd"]
	_build_world(crowd)
	var player := (load("res://entities/player/player.tscn") as PackedScene).instantiate() as Node3D
	player.set(&"character", load("%s/%s.tres" % [CHARACTERS_DIR, scenario["character"]]))
	_world.add_child(player)
	var health: Object = player.get(&"health")
	health.set(&"immortal", true)
	# Persiguen al personaje, como en la partida: los golpes los empujan y vuelven.
	_swarm.set(&"target", player)
	_prepare(player, scenario)


func _build_world(crowd: bool) -> void:
	_world = Node3D.new()
	root.add_child(_world)
	var ground := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(GROUND_SIZE, 1.0, GROUND_SIZE)
	shape.shape = box
	shape.position = Vector3(0.0, -0.5, 0.0)
	ground.add_child(shape)
	_world.add_child(ground)
	var swarm: Node3D = (load("res://systems/spawning/enemy_swarm.gd") as GDScript).new()
	_world.add_child(swarm)
	_swarm = swarm
	if not crowd:
		_dummy(LONE_TARGET)
		return
	for radius: float in CROWD_RINGS:
		var count := int(TAU * radius / CROWD_SPACING)
		for index: int in count:
			var angle := TAU * index / count
			_dummy(Vector3(cos(angle) * radius, 0.0, sin(angle) * radius))


## Un esbirro inmortal que persigue al personaje.
func _dummy(at: Vector3) -> void:
	var enemy: Node = _swarm.call(&"spawn", load(SWARMER), at)
	var health: Object = enemy.get(&"health")
	health.set(&"immortal", true)
