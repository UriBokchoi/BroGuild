class_name RetroStyle
extends Node
## El aspecto de PS1 remasterizada: el mundo 3D con píxeles grandes y un grano pixelado, mientras los
## personajes, enemigos, recogibles y proyectiles se ven nítidos, igual que lo transparente (partículas,
## números de daño) y la interfaz. Los píxeles grandes los pinta [member screen], un rectángulo que
## cubre la pantalla y se salta lo nítido (ver [RetroMaterials]). Sigue el estilo elegido en Opciones
## ([member GameSettings.retro_style]) y se rehace al cambiarlo o al cambiar el tamaño de la ventana.

@export var data: RetroData
## El rectángulo que pinta el mundo pixelado (con [code]retro_screen.gdshader[/code]).
@export var screen: GeometryInstance3D

var _style: RetroStyleData
var _materials: RetroMaterials
## Lo que ha aparecido y aún no está preparado (se mira al frame siguiente, cuando ya está montado).
var _pending: Array[Node] = []


func _ready() -> void:
	_materials = RetroMaterials.new(data)
	EventBus.retro_style_changed.connect(apply)
	get_window().size_changed.connect(apply)
	get_tree().node_added.connect(_on_node_added)
	apply()


func _process(_delta: float) -> void:
	var nodes := _pending
	_pending = []
	for node: Node in nodes:
		if is_instance_valid(node) and node.is_inside_tree() and is_pixelated():
			_materials.add(node, _style.grain)
	set_process(not _pending.is_empty())


func _exit_tree() -> void:
	_materials.clear()


## Aplica el estilo de las opciones.
func apply() -> void:
	_style = data.style(Save.settings.retro_style)
	var pixel := pixel_size()
	screen.visible = pixel > 1
	(screen.material_override as ShaderMaterial).set_shader_parameter(&"pixel_size", float(pixel))
	_materials.clear()
	if is_pixelated():
		_materials.add(get_tree().root, _style.grain)


## ¿Pixela el mundo el estilo de ahora?
func is_pixelated() -> bool:
	return _style != null and _style.is_pixelated()


## Lado de cada píxel grande en píxeles de la ventana (1: sin pixelar).
func pixel_size() -> int:
	if not is_pixelated():
		return 1
	return maxi(1, roundi(float(get_window().size.y) / _style.lines))


## ¿Lleva grano [param material]?
func has_grain(material: BaseMaterial3D) -> bool:
	return _materials.has_grain(material)


## ¿Se ve nítido [param material]?
func is_crisp(material: BaseMaterial3D) -> bool:
	return _materials.is_crisp(material)


func _on_node_added(node: Node) -> void:
	if not is_pixelated() or not node is GeometryInstance3D:
		return
	_pending.append(node)
	set_process(true)
