class_name RetroStyle
extends CanvasLayer
## El aspecto de PS1 remasterizada, por debajo de la interfaz: pixela el mundo 3D (lo dibuja a menos
## resolución, que además va más rápido, y lo amplía sin suavizar), le quita tonos con tramado y pone
## el grano pixelado a los objetos que van apareciendo. Sigue el estilo elegido en Opciones
## ([member GameSettings.retro_style]) y se rehace al cambiarlo o al cambiar el tamaño de la ventana.

## El 3D no se puede dibujar a menos de esta parte de la ventana (límite de Godot).
const MIN_3D_SCALE := 0.25

@export var data: RetroData
## El rectángulo que pinta el mundo pixelado (con [code]retro_screen.gdshader[/code]).
@export var screen: ColorRect

var _style: RetroStyleData
var _grain: RetroGrain
## Lo que ha aparecido y aún no tiene grano (se mira al frame siguiente, cuando ya está montado).
var _pending: Array[Node] = []


func _ready() -> void:
	_grain = RetroGrain.new(data.grain_texture, data.grain_scale)
	EventBus.retro_style_changed.connect(apply)
	get_window().size_changed.connect(apply)
	get_tree().node_added.connect(_on_node_added)
	apply()


func _process(_delta: float) -> void:
	var nodes := _pending
	_pending = []
	for node: Node in nodes:
		if is_instance_valid(node) and node.is_inside_tree():
			_grain.add(node)
	set_process(not _pending.is_empty())


func _exit_tree() -> void:
	get_viewport().scaling_3d_scale = 1.0
	_grain.clear()


## Aplica el estilo de las opciones.
func apply() -> void:
	_style = data.style(Save.settings.retro_style)
	var pixel := pixel_size()
	visible = pixel > 1
	var viewport := get_viewport()
	viewport.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
	viewport.scaling_3d_scale = clampf(1.0 / pixel, MIN_3D_SCALE, 1.0)
	var material := screen.material as ShaderMaterial
	material.set_shader_parameter(&"pixel_size", float(pixel))
	material.set_shader_parameter(&"color_levels", _style.color_levels if _style else 256.0)
	material.set_shader_parameter(&"dither", _style.dither if _style else 0.0)
	if _style and _style.grain:
		_grain.add(get_tree().root)
	else:
		_grain.clear()


## Lado de cada píxel grande en píxeles de la ventana (1: sin pixelar).
func pixel_size() -> int:
	if _style == null or not _style.is_pixelated():
		return 1
	return maxi(1, roundi(float(get_window().size.y) / _style.lines))


## ¿Lleva grano [param material]?
func has_grain(material: StandardMaterial3D) -> bool:
	return _grain.has_grain(material)


func _on_node_added(node: Node) -> void:
	if _style == null or not _style.grain or not node is GeometryInstance3D:
		return
	_pending.append(node)
	set_process(true)
