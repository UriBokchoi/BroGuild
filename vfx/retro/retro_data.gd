class_name RetroData
extends Resource
## El aspecto retro (PS1 remasterizado): los estilos que se pueden elegir en Opciones, el grano
## pixelado que lleva el mundo (una textura pequeña, sin suavizar, pegada al mundo) y lo que se ve
## nítido, sin pixelar ni grano.

## Estilos, en el orden de la lista de Opciones.
@export var styles: Array[RetroStyleData] = []
## Grano de los objetos: textura en grises que oscurece un poco el color (blanco = igual).
@export var grain_texture: Texture2D
## Repeticiones del grano por metro (0,35: la textura cubre unos 3 m).
@export_range(0.01, 10.0, 0.01) var grain_scale: float = 0.0
## Lo que se ve nítido: lo que lleva uno de estos scripts (por su [code]class_name[/code], o uno que
## herede de él) y todo lo que cuelga de ello.
@export var crisp_classes: Array[StringName] = []


## El estilo [param id] (o el primero, si no existe; [code]null[/code] sin estilos).
func style(id: StringName) -> RetroStyleData:
	for candidate: RetroStyleData in styles:
		if candidate.id == id:
			return candidate
	return styles[0] if not styles.is_empty() else null


## Posición de [param id] en la lista (0 si no existe).
func index_of(id: StringName) -> int:
	for index: int in styles.size():
		if styles[index].id == id:
			return index
	return 0
