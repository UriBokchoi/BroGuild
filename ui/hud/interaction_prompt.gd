class_name InteractionPrompt
extends PanelContainer
## Aviso del HUD de lo que hace «interactuar» ahora mismo: la tecla y el texto. Se entera por
## [signal EventBus.interaction_prompt_changed] y se oculta si no hay nada con lo que interactuar; si
## cambian las teclas ([signal EventBus.key_bindings_changed]), enseña la nueva.
## Estilo: variaciones [code]PromptPanel[/code], [code]KeyCap[/code] y [code]PromptLabel[/code].

@onready var _key: Label = %PromptKey
@onready var _text: Label = %PromptText


func _enter_tree() -> void:
	if not EventBus.interaction_prompt_changed.is_connected(show_prompt):
		EventBus.interaction_prompt_changed.connect(show_prompt)
	if not EventBus.key_bindings_changed.is_connected(_show_key):
		EventBus.key_bindings_changed.connect(_show_key)


func _ready() -> void:
	_show_key()
	if _text.text.is_empty():
		visible = false


## Muestra [param prompt_key] (clave de traducción); vacía, oculta el aviso.
func show_prompt(prompt_key: StringName) -> void:
	visible = not prompt_key.is_empty()
	if is_node_ready():
		_text.text = prompt_key


func _show_key() -> void:
	if is_node_ready():
		_key.text = KeyBindings.label(InputActions.INTERACT)
