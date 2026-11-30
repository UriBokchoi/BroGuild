class_name InteractionPrompt
extends PanelContainer
## Aviso de lo que hace «interactuar» ahora mismo: la tecla y el texto. Se entera por
## [signal EventBus.interaction_prompt_changed] (el texto) y [signal EventBus.interaction_target_changed]
## (de qué) y se oculta si no hay nada. En el HUD hay dos: el de abajo y el que flota encima de la
## cosa, siempre de frente a la cámara ([member floating]). Las opciones dicen cuál sale
## ([member GameSettings.prompt_above]); sin la cosa a la vista, sale el de abajo. Si cambian las
## teclas ([signal EventBus.key_bindings_changed]), enseña la nueva.
## Estilo: variaciones [code]PromptPanel[/code], [code]KeyCap[/code] y [code]PromptLabel[/code].

## Flota encima de lo que se usaría en vez de ir abajo.
@export var floating: bool = false

var _prompt_key: StringName = &""
var _target: Interactable

@onready var _key: Label = %PromptKey
@onready var _text: Label = %PromptText


func _enter_tree() -> void:
	if not EventBus.interaction_prompt_changed.is_connected(show_prompt):
		EventBus.interaction_prompt_changed.connect(show_prompt)
		EventBus.interaction_target_changed.connect(_on_target_changed)
		EventBus.key_bindings_changed.connect(_show_key)
		EventBus.interface_changed.connect(_refresh)


func _ready() -> void:
	if floating:
		# Fuera de los contenedores: se coloca solo, encima de la cosa.
		set_anchors_preset(Control.PRESET_TOP_LEFT)
	_show_key()
	_refresh()


func _process(_delta: float) -> void:
	_place()


## Muestra [param prompt_key] (clave de traducción); vacía, oculta el aviso.
func show_prompt(prompt_key: StringName) -> void:
	_prompt_key = prompt_key
	_refresh()


## ¿Le toca salir a este (y no al otro)?
func is_shown_here() -> bool:
	var above := Save.settings.prompt_above if Save.settings else true
	var target_seen := is_instance_valid(_target)
	return above and target_seen if floating else not (above and target_seen)


func _on_target_changed(target: Node3D) -> void:
	_target = target as Interactable
	_refresh()


func _refresh() -> void:
	if not is_node_ready():
		return
	_text.text = _prompt_key
	visible = not _prompt_key.is_empty() and is_shown_here()
	set_process(visible and floating)
	if visible and floating:
		_place()


## Encima de la cosa, centrado y de frente a la cámara (en la pantalla); si queda detrás de la
## cámara, no se ve.
func _place() -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null or not is_instance_valid(_target):
		return
	var point := _target.global_position + Vector3.UP * _target.prompt_height
	var behind := camera.is_position_behind(point)
	modulate.a = 0.0 if behind else 1.0
	if not behind:
		position = (camera.unproject_position(point) - size * Vector2(0.5, 1.0)).round()


func _show_key() -> void:
	if is_node_ready():
		_key.text = KeyBindings.label(InputActions.INTERACT)
