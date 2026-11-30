class_name UiElementData
extends Resource
## Una parte de la interfaz que se puede ajustar en Opciones → Interfaz: en qué pantalla está, su
## nombre, su tamaño de serie y si se puede ocultar. La pone en su sitio un [UiElement] con el mismo
## [member id]. Los valores viven en [code]data/settings/ui_elements.tres[/code].

enum Screen { MENU, GAME, PAUSE }

## Identificador estable (lo que guardan los perfiles).
@export var id: StringName = &""
## Clave de traducción del nombre (en las opciones).
@export var name_key: StringName = &""
## En qué pantalla está.
@export var screen: Screen = Screen.GAME
## Tamaño de serie (1 = el de la escena).
@export_range(0.25, 2.0, 0.05) var default_scale: float = 1.0
## Si se puede ocultar (lo que hace falta para seguir, como los botones de los menús, no).
@export var can_hide: bool = true
