class_name RetroStyleData
extends Resource
## Un estilo retro de los que se eligen en Opciones (desactivado, suave, PS1, fuerte): a cuántas
## líneas se pixela el mundo 3D, cuántos tonos tiene cada color, cuánto tramado lleva y si los
## objetos llevan el grano pixelado. Lo aplica [RetroStyle].

## Identificador estable (se guarda en las opciones).
@export var id: StringName = &""
## Clave de traducción del nombre.
@export var name_key: StringName = &""
## Alto de la imagen del mundo 3D en píxeles grandes (0: sin pixelar, a la resolución de la ventana).
@export_range(0, 2160, 1) var lines: int = 0
## Tonos de cada canal de color (32: los 15 bits de la PS1; 256: sin cambiar).
@export_range(2.0, 256.0, 1.0) var color_levels: float = 0.0
## Cuánto se nota el tramado entre tonos (0: nada; 1: un tono entero).
@export_range(0.0, 2.0, 0.05) var dither: float = 0.0
## Si los objetos llevan el grano pixelado ([member RetroData.grain_texture]).
@export var grain: bool = false


## ¿Pixela el mundo?
func is_pixelated() -> bool:
	return lines > 0
