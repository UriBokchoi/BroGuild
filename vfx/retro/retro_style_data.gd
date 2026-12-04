class_name RetroStyleData
extends Resource
## Un estilo retro de los que se eligen en Opciones (desactivado, suave, PS1, fuerte): a cuántas
## líneas se pixela el mundo 3D y si lleva el grano pixelado. Lo aplica [RetroStyle].

## Identificador estable (se guarda en las opciones).
@export var id: StringName = &""
## Clave de traducción del nombre.
@export var name_key: StringName = &""
## Alto de la imagen del mundo 3D en píxeles grandes (0: sin pixelar).
@export_range(0, 2160, 1) var lines: int = 0
## Si el mundo lleva el grano pixelado ([member RetroData.grain_texture]).
@export var grain: bool = false


## ¿Pixela el mundo?
func is_pixelated() -> bool:
	return lines > 0
