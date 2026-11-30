class_name UiStyleData
extends Resource
## Un estilo de la interfaz que se elige en Opciones → Interfaz: su tema (lo genera
## [code]tools/gen_themes.gd[/code]) y su nombre. Lo pone [method Save.apply_style] a toda la
## ventana.

## Identificador estable (lo que guardan las opciones).
@export var id: StringName = &""
## Clave de traducción del nombre.
@export var name_key: StringName = &""
@export var theme: Theme
