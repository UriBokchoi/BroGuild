class_name VersionLabel
extends Label
## La versión del juego («v0.6.0 · alfa»), de [code]application/config/version[/code]: para que quien
## juegue pueda decir con cuál ha encontrado un fallo.

## Lo que se dice con la versión (clave de traducción con un %s).
@export var format_key: StringName = &"MENU_VERSION"


func _ready() -> void:
	text = tr(format_key) % version()


## La versión del proyecto.
static func version() -> String:
	return str(ProjectSettings.get_setting("application/config/version", ""))
