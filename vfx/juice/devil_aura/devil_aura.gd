class_name DevilAura
extends Node3D
## Lo que se ve en el jugador en modo diablo (la bebida energética): un borde de luz roja que late
## por todo el modelo ([member overlay]), unos cuernos en la cabeza (crecen al empezar y encogen al
## acabar) y brasas que suben. Se entera por [signal EventBus.power_up_timer] de [member reward]. Solo
## visual.

## El jugador.
@export var player: Player
## La recompensa del power-up.
@export var reward: StringName = &"energy"
## Lo que se pone encima de cada malla del modelo mientras dura (el brillo rojo del borde).
@export var overlay: Material
## Los cuernos y el punto del modelo donde van.
@export var horns: PackedScene
@export var socket: StringName = &"Head"
## Segundos que tardan los cuernos en crecer o en encoger.
@export_range(0.05, 2.0, 0.05, "suffix:s") var horns_time: float = 0.3
## Las brasas (van con el jugador).
@export var embers: GPUParticles3D

var _horns: Node3D
## Lo que llevaba encima cada malla antes (para devolvérselo).
var _previous: Dictionary[GeometryInstance3D, Material] = {}


func _enter_tree() -> void:
	if not EventBus.power_up_timer.is_connected(_on_power_up_timer):
		EventBus.power_up_timer.connect(_on_power_up_timer)


func _ready() -> void:
	top_level = true
	if embers:
		embers.emitting = false
	set_process(false)


func _process(_delta: float) -> void:
	if is_instance_valid(player):
		global_position = player.global_position


## ¿Está en marcha?
func is_active() -> bool:
	return is_instance_valid(_horns)


## ¿Lleva el modelo el brillo encima?
func is_glowing() -> bool:
	return not _previous.is_empty()


func _on_power_up_timer(power_up: StringName, seconds_left: float, _total: float) -> void:
	if power_up != reward or not is_instance_valid(player) or player.model == null:
		return
	if seconds_left > 0.0 and not is_active():
		_start()
	elif seconds_left <= 0.0 and is_active():
		_stop()


func _start() -> void:
	if overlay:
		for node: Node in player.model.find_children("*", "GeometryInstance3D", true, false):
			var mesh := node as GeometryInstance3D
			_previous[mesh] = mesh.material_overlay
			mesh.material_overlay = overlay
	var head := player.model.sockets.get_node_or_null(NodePath(String(socket))) as Node3D if player.model.sockets else null
	if horns and head:
		_horns = horns.instantiate() as Node3D
		head.add_child(_horns)
		_horns.scale = Vector3.ONE * 0.01
		create_tween().tween_property(_horns, ^"scale", Vector3.ONE, horns_time).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if embers:
		embers.emitting = true
	set_process(true)


func _stop() -> void:
	for mesh: GeometryInstance3D in _previous:
		if is_instance_valid(mesh):
			mesh.material_overlay = _previous[mesh]
	_previous.clear()
	var gone := _horns
	_horns = null
	if is_instance_valid(gone):
		var tween := gone.create_tween()
		tween.tween_property(gone, ^"scale", Vector3.ONE * 0.01, horns_time).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
		tween.tween_callback(gone.queue_free)
	if embers:
		embers.emitting = false
	set_process(false)
